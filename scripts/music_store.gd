# The music store (Ted, Dec 1: "We have all these amazing instruments now, can we make an enterable music/instrument
# store? We would add the instruments, but having the base would be nice"). A corner shop for instruments with
# nothing in it that could be taken for a prop: raised display windows either side of the door, a stage with
# steps at the back, tiered stands in the middle of the floor, shelves, a slatted wall with rails to hang things
# on (Creative's hooks fit it), a counter. build() is the part you bump into, drawn with HollowBuildings' Bld;
# dress() adds what is too fine or too round for boxes: the treble clef over the door, the awning that is a
# piano's keyboard, a neon note, gold records, a stave running round the walls, the lamps.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const MSP = preload("res://scripts/music_store_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const DK = preload("res://scripts/door_kit.gd")
const HK = preload("res://scripts/house_kit.gd")

const W := 11.0
const D := 9.0
const H := 4.4
const T := 0.25
const FLOOR := 0.15
const WALL := ["#7d3f36", "#34506a", "#5d4778", "#41604c"]
const CREAM := Color(0.92, 0.88, 0.78)
const GOLD := Color(0.94, 0.73, 0.28)
const EBONY := Color(0.045, 0.045, 0.05)
const IVORY := Color(0.95, 0.94, 0.89)
const DOOR_X := 0.4
const STAGE := 0.6      # the stage's top
const SHOW := 0.64      # the display windows' floors

# The store's own Bld materials (HollowBuildings._mat sends 300 and up here; Ted, Dec 1: "a pretty clean look, but at
# least some variability... an appropriate amount for a slightly aging building that has still been pretty well
# maintained"): brick that differs brick to brick, a cast concrete roof, plaster, painted woodwork, velvet.
enum { BRICKW = 300, SCREED = 301, PLASTERW = 302, PAINT = 303, VELVET = 304, WOOD = 305, PLINTH = 306, PAINT_CLEAN = 307, BRICK_CLEAN = 308 }
# PAINT_CLEAN, BRICK_CLEAN: the same paint and brick kept spotless, no chips, cracks, stains or blown faces (the bakery,
# Dec 7: its owner "is a clean woman").
# WOOD (Ted, Dec 6: "real wood grain on all wood"): the AI oak picture (assets/textures/music_store/wood.png) laid
# along each piece. Its colour's ALPHA says which way the grain runs and whether it is boards: see wd(). PLINTH: the
# AI picture of the base course's stones (plinth.png, plinth_h.png).
const FRAME := ["#2f4d42", "#7c3a2e", "#40345a", "#70492b"]      # the window and door woodwork, by look
const G = preload("res://scripts/stone_glsl.gd")
const Graphics = preload("res://scripts/graphics.gd")

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
uniform bool clean = false;
uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plinth_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plinth_h : filter_linear_mipmap, repeat_enable;
uniform vec2 plinth_tile = vec2(1.1, 0.55);
uniform float plinth_y0 = 0.0;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
""" + G.LIB + """
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	float rough = 0.88;
	float height = 0.0;
	float px = max(fwidth(UV.x), fwidth(UV.y));
	if (detail) {
		vec2 q = UV;
		float n = vn(q * 1.3) * 0.6 + vn(q * 5.0) * 0.4;
		float fine = vn(q * 60.0) * 0.6 + vn(q * 140.0) * 0.4;
		if (mode == 0) {
			// brick: each one its own firing: most red, some darker, a few nearly black or pale, small chips, here and
			// there one cracked across, one with its face blown off; tooled mortar; a little soot under the cornice
			vec2 b = q / vec2(0.3, 0.1);
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0);
			vec2 id = vec2(floor(b.x), row);
			vec2 fr = fract(b);
			float wob = (vn(q * 30.0) - 0.5) * 0.0035;
			float d = min(min(fr.x, 1.0 - fr.x) * 0.3, min(fr.y, 1.0 - fr.y) * 0.1) + wob;
			float h = h21(id);
			float g = h21(id + 41.0);
			float k = h21(id + 87.0);
			vec3 br = col * (0.78 + 0.4 * h);
			br = mix(br, br * vec3(0.68, 0.62, 0.65), step(0.8, g) * (0.3 + 0.6 * k));
			br = mix(br, br * vec3(1.16, 1.04, 0.86), step(0.82, k) * 0.8);
			br = mix(br, br * vec3(0.9, 1.0, 1.06), step(g, 0.1) * 0.5);
			br *= 0.84 + 0.18 * vn(q * vec2(26.0, 40.0)) + 0.16 * fine;
			float pit = smoothstep(0.74, 0.84, vn(q * 75.0));
			br *= 1.0 - 0.12 * pit;
			float face = smoothstep(0.0045, 0.0075 + px, d);
			// a corner chipped
			vec2 cr = vec2(min(fr.x, 1.0 - fr.x) * 0.3, min(fr.y, 1.0 - fr.y) * 0.1);
			float cut = 0.03 * step(0.9, fract(k * 5.3 + (fr.x > 0.5 ? 0.5 : 0.0) + (fr.y > 0.5 ? 0.27 : 0.0))) - cr.x - cr.y + (fine - 0.5) * 0.01;
			float nb = clean ? 0.0 : smoothstep(0.0, 0.003, cut);
			br = mix(br, col * vec3(1.1, 0.9, 0.78) * 0.85, nb * 0.7);
			height = face * 0.004 - pit * 0.0012 - nb * 0.004 + fine * 0.001;
			if (h > 0.955 && px < 0.02 && !clean) {
				float c = st_crack(q + id * 3.1, 7.0, 0.5, 0.004 + px * 0.4);
				br *= 1.0 - 0.6 * c * face;
				height -= c * 0.004;
			}
			float spall = (clean ? 0.0 : 1.0) * step(0.975, g) * smoothstep(0.35, 0.5, vn(q * 22.0)) * face;
			br = mix(br, col * vec3(1.12, 0.86, 0.72) * (0.6 + 0.5 * vn(q * 45.0)), spall);
			height -= spall * 0.004;
			vec3 mortar = vec3(0.7, 0.67, 0.61) * (0.72 + 0.32 * fine) * (0.85 + 0.2 * n);
			mortar *= 0.72 + 0.28 * smoothstep(0.0, 0.005, abs(d));
			col = mix(mortar, br, face);
			col *= 0.88 + 0.16 * n;
			float run = (clean ? 0.0 : 1.0) * smoothstep(0.55, 0.85, vn(vec2(q.x * 3.1, q.y * 0.35))) * smoothstep(2.6, 4.2, lp.y);
			col *= 1.0 - 0.2 * run;
			if (!clean) {
				col = mix(col, col * vec3(0.8, 0.82, 0.76), smoothstep(1.1, 0.5, lp.y + 0.3 * n) * 0.6);
				// a bloom of salts, faint
				col = mix(col, vec3(0.75, 0.72, 0.68), smoothstep(0.7, 0.85, vn(q * 0.8 + 17.0)) * smoothstep(0.4, 0.7, fine) * 0.25 * face);
			}
		} else if (mode == 1) {
			// the roof: cast concrete in bays, trowelled, stained where water stands, with cracks and tarred repairs
			vec2 bay = abs(fract(q / 2.6 + vec2(0.0, 0.5)) - 0.5);
			float jn = min(0.5 - bay.x, 0.5 - bay.y) * 2.6;
			float bid = h21(floor(q / 2.6 + vec2(0.0, 0.5)));
			float agg = smoothstep(0.68, 0.78, vn(q * 48.0));
			col *= (0.86 + 0.1 * bid) * (0.82 + 0.28 * n) * (0.92 + 0.12 * fine);
			col = mix(col, col * 1.18, agg * 0.4);
			float pond = smoothstep(0.52, 0.72, vn(q * 0.55 + 5.0) + 0.12 * (n - 0.5));
			float rim = pond * (1.0 - smoothstep(0.72, 0.95, vn(q * 0.55 + 5.0) + 0.12 * (n - 0.5) + 0.1));
			col *= mix(vec3(1.0), vec3(0.74, 0.73, 0.7), pond * 0.7);
			col = mix(col, vec3(0.42, 0.42, 0.34), rim * 0.15);
			col = mix(col, vec3(0.3, 0.33, 0.2), smoothstep(0.62, 0.8, vn(q * 2.3 + 40.0)) * smoothstep(0.25, 0.02, jn) * 0.5);
			float c = st_crack(q, 0.55, 0.3, 0.008 + px * 0.5);
			float tar = step(0.55, vn(q * 0.35 + 70.0));
			float tarred = st_crack(q, 0.55, 0.3, 0.03 + 0.012 * fine) * tar;
			col *= 1.0 - 0.55 * c;
			col = mix(col, vec3(0.13, 0.13, 0.135) * (0.8 + 0.4 * fine), tarred * 0.85);
			rough = mix(0.93, 0.5, tarred);
			float j = 1.0 - smoothstep(0.008, 0.014 + px, jn);
			col = mix(col, vec3(0.16, 0.155, 0.15), j);
			height = fine * 0.0016 + agg * 0.0015 - c * 0.006 - j * 0.008 + tarred * 0.003;
		} else if (mode == 2) {
			// plaster: trowel marks, hair cracks from the corners, a scuffed band where shoulders and cases rub, faint damp
			float tr = vn(q * vec2(3.0, 7.0) + vn(q * 2.0) * 2.0);
			col *= 0.95 + 0.05 * tr + 0.03 * n;
			float c = st_crack(q + 3.0, 0.8, 0.28, 0.0025 + px * 0.45) * smoothstep(0.5, 0.62, vn(q * 0.6 + 12.0));
			col *= 1.0 - 0.4 * c;
			float scuff = (clean ? 0.0 : 1.0) * smoothstep(1.75, 1.0, lp.y) * smoothstep(0.55, 0.75, vn(vec2(q.x * 2.0, q.y * 7.0) + 3.0));
			col *= 1.0 - 0.09 * scuff;
			float damp = (clean ? 0.0 : 1.0) * smoothstep(0.6, 0.8, vn(q * vec2(0.8, 0.5) + 30.0)) * smoothstep(2.6, 4.0, lp.y);
			float tide = damp * (1.0 - smoothstep(0.0, 0.5, damp)) * 1.6;
			col = mix(col, col * vec3(0.9, 0.84, 0.7), damp * 0.35 + tide * 0.3);
			// the odd patch, a shade off
			vec2 pc = floor(q / 1.7);
			vec2 pl = (fract(q / 1.7) - 0.25 - 0.5 * st_h2(pc)) * 1.7;
			float pr = 0.16 + 0.08 * h21(pc + 5.0);
			col *= 1.0 + 0.035 * step(0.72, h21(pc)) * (1.0 - smoothstep(pr - 0.03, pr, length(pl) + 0.05 * (n - 0.5)));
			height = tr * 0.0012 + fine * 0.0004 - c * 0.002;
			rough = 0.95;
		} else if (mode == 3) {
			// painted woodwork: the grain telegraphs through, brush marks along it, worn through at a few spots
			float gr = vn(vec2(q.x * 1.6, q.y * 70.0)) * 0.6 + vn(vec2(q.x * 5.0, q.y * 190.0)) * 0.4;
			float chip = (clean ? 0.0 : 1.0) * smoothstep(0.78, 0.81, vn(q * vec2(7.0, 19.0)) * 0.75 + fine * 0.25) * smoothstep(0.58, 0.74, vn(q * 1.3 + 8.0));
			float line = (clean ? 0.3 : 1.0) * smoothstep(0.03, 0.0, abs(vn(vec2(q.x * 0.8, q.y * 24.0) + 5.0) - 0.5)) * smoothstep(0.55, 0.7, vn(q * vec2(0.7, 5.0) + 2.0));
			col *= (0.9 + 0.14 * gr) * (0.92 + 0.12 * n);
			col *= 1.0 - 0.28 * line;
			col = mix(col, vec3(0.42, 0.33, 0.24) * (0.7 + 0.5 * gr), chip * 0.85);
			col = mix(col, col * vec3(0.85, 0.83, 0.78), smoothstep(0.55, 0.85, vn(q * vec2(0.8, 3.0) + 21.0)) * (clean ? 0.1 : 0.4));
			rough = mix(0.55, 0.9, chip);
			height = gr * 0.0011 - chip * 0.0012 - line * 0.0018;
		} else if (mode == 5) {
			// wood: the picture laid along the grain (COLOR.a: (axis + 4 if boards) / 8; axis 0 x, 1 y, 2 z), each
			// piece (and each board) starting somewhere of its own in it; boards with their joints and butt ends
			int code = int(floor(COLOR.a * 8.0 + 0.5));
			int axis = code % 4;
			bool boards = code >= 4 && code < 8;
			vec3 an = abs(normalize(ln));
			int na = an.x > an.y && an.x > an.z ? 0 : (an.y > an.z ? 1 : 2);
			float along = axis == 0 ? lp.x : (axis == 1 ? lp.y : lp.z);
			int oa = 3 - min(axis, 2) - na;
			float across = oa == 0 ? lp.x : (oa == 1 ? lp.y : lp.z);
			float s0 = h21(floor(COLOR.rg * 255.0) + floor(COLOR.b * 255.0) * 0.37 + float(na) * 3.1);
			// (the picture's slope from the unbroken coordinates: each board's own offset jumps at its edges, and
			// mipmapping from those jumps drew a grey line round every board, a plaid far off)
			vec2 wuv = vec2(across / 0.32, along / 1.3);
			vec2 wdx = dFdx(wuv);
			vec2 wdy = dFdy(wuv);
			float seam = 1.0;
			float tone = 1.0;
			if (boards) {
				float bw = 0.135;
				float bi = floor(across / bw);
				float run = 2.4 + 1.2 * h21(vec2(bi, 9.0));
				float al = along + h21(vec2(bi, 3.0)) * run;
				float seg = floor(al / run);
				float ax = fract(across / bw) * bw;
				float jx = fract(al / run) * run;
				float e = min(min(ax, bw - ax), min(jx, run - jx));
				seam = smoothstep(0.0006, 0.0022 + px * 0.6, e);
				s0 += h21(vec2(bi, seg) + 0.5) * 5.0;
				tone = 0.86 + 0.26 * h21(vec2(bi, seg) + 11.0);
			}
			if (na == axis && !boards) {
				// the sawn end: growth rings round a heart off to one side
				vec2 e2 = vec2(across, axis == 1 ? lp.x + lp.z : lp.y) + vec2(0.31, 0.17) * (s0 - 0.5) * 4.0;
				float ring = 0.5 + 0.5 * sin(length(e2) * 260.0 + vn(e2 * 40.0) * 3.0);
				col *= 0.72 + 0.16 * ring;
				height = ring * 0.0004;
			} else {
				// (the level picked by hand from the larger slope: the card's own anisotropic choice left the fine grain
				// lines to shimmer into a plaid across the floor at a few metres)
				float wl = log2(max(max(length(wdx), length(wdy)) * 1024.0, 1.0)) + 0.3;
				vec3 w = textureLod(wood_tex, wuv + vec2(s0 * 7.3, s0 * 3.1), wl).rgb;
				// (a source_color picture arrives linear: back to as-seen, so its middle grey multiplies by one, and
				// the hair-fine lines softened: the floor read dark and noisy)
				w = mix(vec3(0.5), pow(w, vec3(1.0 / 2.2)), 0.7);
				col *= w * 2.0 * tone;
				height = dot(w, vec3(0.333)) * 0.0012 * (1.0 - smoothstep(0.002, 0.008, px));   // (grain relief fades off far away: it shimmered)
			}
			col *= 0.35 + 0.65 * seam;
			height -= (1.0 - seam) * 0.002;
			rough = boards ? 0.62 : 0.5;
		} else if (mode == 6) {
			// the base course: the AI picture of its stones, tinted by the colour, its relief from the height picture
			vec2 tq = vec2(q.x / plinth_tile.x, (plinth_y0 - q.y) / plinth_tile.y);
			if (abs(normalize(ln).y) > 0.7) { tq = vec2(lp.x + lp.z, lp.z - lp.x) / plinth_tile.x; }
			vec3 t = texture(plinth_tex, tq).rgb;
			float hh = texture(plinth_h, tq).r;
			col *= t * 2.0;
			col = mix(col, col * vec3(0.82, 0.84, 0.8), smoothstep(0.35, 0.05, lp.y) * 0.5);   // splashed up from the ground
			height = hh * 0.012;
			rough = 0.92;
		} else {
			// velvet: dark seen straight on, a soft bright bloom where it turns away; brushed patches; a fine nap
			vec3 p3 = lp * 1.0;
			float nap = vn(q * 5.0 + vn(q * 2.1) * 1.6);
			float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			float sheen = pow(1.0 - facing, 2.2);
			col *= 0.72 + 0.34 * nap + 0.16 * (fine - 0.5);
			col += col * sheen * 1.5 + vec3(0.22, 0.05, 0.06) * sheen;
			col *= 1.0 + 0.16 * smoothstep(0.55, 0.65, vn(q * vec2(1.6, 3.4) + 9.0));
			rough = 1.0;
			height = fine * 0.0008;
		}
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)));
	}
}
"""

# A gold (silver, platinum) record on black velvet behind glass: UV -1..1 on the mount, the metal in the colour.
# Grooves in bands, each turning the light round with your head: that is what makes a pressed disc flash.
const DISC := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	vec2 p = UV;
	float r = length(p);
	float px = fwidth(r);
	vec3 metal = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec3 col = vec3(0.035, 0.03, 0.04);
	float shine = 0.0;
	vec3 glow = vec3(0.0);
	if (r > 1.0) { discard; }
	if (r < 1.0) {
		// where the light would streak across concentric grooves: along the line of your reflected view
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		vec2 dir = normalize(vec2(rv.x + 0.35, rv.y + 0.6) + 0.001);
		vec2 pd = p / max(r, 0.001);
		float s1 = pow(abs(dot(pd, dir)), 26.0);
		vec2 d2 = vec2(dir.x * 0.6 - dir.y * 0.8, dir.x * 0.8 + dir.y * 0.6);
		float s2 = pow(abs(dot(pd, d2)), 40.0);
		float groove = 0.5 + 0.5 * sin(r * 330.0);
		groove = mix(0.5, groove, 1.0 - smoothstep(0.004, 0.012, px));
		float band = smoothstep(0.012, 0.0, abs(fract(r * 7.0 + 0.1) - 0.5) / 7.0 - 0.001);   // the gaps between tracks
		col = metal * (0.42 + 0.16 * groove + 0.2 * band);
		shine = (0.75 * s1 + 0.4 * s2) * (0.55 + 0.45 * groove) + 0.12 * band;
		col += metal * shine * 0.6;
		glow = (metal * 0.75 + 0.25) * shine * 0.95;
		if (r > 0.965) { col = metal * 0.8; glow += metal * 0.1; }
		if (r < 0.4) {
			float a = atan(p.y, p.x);
			vec3 lab = r > 0.36 ? metal * 0.9 : (mod(COLOR.a * 10.0, 2.0) < 1.0 ? vec3(0.55, 0.07, 0.09) : vec3(0.07, 0.14, 0.4));
			// a five-line stave and a star on the label
			float st = abs(fract(p.y * 22.0) - 0.5) * step(abs(p.y), 0.115) ;
			lab = mix(lab, metal, step(0.4, st) * step(abs(p.x), 0.3) * step(0.09, r));
			float lim = 0.12 * (0.45 + 0.55 * pow(abs(cos(a * 2.5 + 0.8)), 3.0));
			lab = mix(lab, vec3(0.97, 0.9, 0.6), 1.0 - smoothstep(lim - 0.02, lim, length(p - vec2(0.0, 0.23))));
			col = lab * (0.8 + 0.5 * s1);
			glow = lab * s1 * 0.3;
		}
		if (r < 0.03) { col = vec3(0.02); glow = vec3(0.0); }
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(2.2)) + pow(max(col, vec3(0.0)), vec3(2.2)) * 0.12;
	ROUGHNESS = 0.3;
	METALLIC = r < 1.0 ? 0.35 : 0.0;
	SPECULAR = 0.5;
}
"""

# The awning's valance: heavy cotton, its folds in the mesh, the weave here. Lit from both sides.
const CLOTH := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec3 lp;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { lp = VERTEX; VERTEX.z += 0.012 * COLOR.a * sin(TIME * 1.3 + VERTEX.x * 2.1) ; }
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec2 q = vec2(lp.x + lp.z, lp.y);
	float px = fwidth(q.x) + fwidth(q.y);
	float weave = (0.5 + 0.5 * sin(q.x * 900.0)) * (0.5 + 0.5 * sin(q.y * 900.0));
	weave = mix(weave, 0.25, smoothstep(0.001, 0.004, px));
	col *= 0.84 + 0.2 * weave + 0.14 * vn(q * vec2(18.0, 60.0));
	col *= 0.9 + 0.16 * vn(q * 1.4);
	// sun-faded toward the top, a little dirt along the hem
	col = mix(col, col * 1.12 + 0.03, smoothstep(3.0, 3.22, lp.y) * 0.5);
	col *= 1.0 - 0.14 * smoothstep(2.96, 2.86, lp.y + 0.05 * vn(q * 9.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = ALBEDO * 0.25;
}
"""

static var _cache := {}
static var _mats := {}


static func material(m: int, low: bool) -> ShaderMaterial:
	var key := m * 2 + int(low)
	if not _mats.has(key):
		if not _mats.has("sh"):
			var sh := Shader.new()
			sh.code = SHADER
			_mats["sh"] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats["sh"]
		sm.set_shader_parameter("mode", {PAINT_CLEAN: PAINT, BRICK_CLEAN: BRICKW}.get(m, m) - BRICKW)
		sm.set_shader_parameter("clean", m in [PAINT_CLEAN, BRICK_CLEAN])
		sm.set_shader_parameter("detail", not low)
		if m == WOOD and not low:
			sm.set_shader_parameter("wood_tex", load(MSP.TEX + "wood.png"))
		if m == PLINTH and not low:
			sm.set_shader_parameter("plinth_tex", load(MSP.TEX + "plinth.png"))
			sm.set_shader_parameter("plinth_h", load(MSP.TEX + "plinth_h.png"))
			sm.set_shader_parameter("plinth_tile", PLINTH_TILE)
			sm.set_shader_parameter("plinth_y0", PLINTH_Y0)
		_mats[key] = sm
	return _mats[key]


# A wood colour with its grain: axis 0 runs along x, 1 up, 2 along z; boards = drawn as boards side by side.
static func wd(col: Color, axis: int, boards := false) -> Color:
	return Color(col.r, col.g, col.b, (axis + (4 if boards else 0)) / 8.0)


static func _own(code: String, key: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = code
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats[key] = sm
	return _mats[key]


static func build(b, look: int, HB) -> void:
	var wall := Color(WALL[look])
	var trim := CREAM
	var wood := Color("#8a5a34")
	var dark := Color("#4a2f1e")
	var paint := Color(FRAME[look])
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := _ops(HB)
	var holes := {}
	for side: String in ops:
		holes[side] = (ops[side] as Array).map(func(o: Dictionary) -> Dictionary:
			var o2 := o.duplicate()
			o2["k"] = "hole"
			return o2)
	b.shell(BRICKW, W, D, 0.0, H, holes, wall, trim, null, true, T, true, HB.TRIM)
	_frames(b, ops, paint)
	# the doors are DoorKit's (Ted, Dec 7, note 2): frames, leaves, hinges and hardware in dress(), what you bump into here
	var doors := _doors(look)
	for dd: Dictionary in doors:
		DK.collide(b, dd)
	# the base course (Ted, Dec 6: the stones in the same AI-made style as the newest buildings'); at the doors it
	# runs 2 mm into the plinth blocks at the casings' feet (Ted, Dec 7, note 5A)
	b.shell(PLINTH, W + 0.12, D + 0.12, 0.0, 0.55, HK.bands(ops, 0.0, doors, 1, DK), Color("#9a958c"), trim, null, false, T + 0.02, false)   # (it stops inside the wall: it came through and showed under the wainscot)
	# flat roof, cornice, parapet, and a stepped front to carry the clef
	var stone := Color("#a29f98")
	b.ab(SCREED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), stone)
	b.shell(PAINT, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	b.shell(BRICKW, W, D, H + 0.05, H + 0.55, {}, wall, trim)
	b.shell(PAINT, W + 0.12, D + 0.12, H + 0.55, H + 0.67, {}, trim, trim, null, false, T + 0.12, false)
	b.ab(BRICKW, Vector3(DOOR_X - 1.78, H + 0.67, hd - T - 0.02), Vector3(DOOR_X + 1.78, H + 1.62, hd + 0.02), wall)
	b.ab(PAINT, Vector3(DOOR_X - 1.87, H + 1.62, hd - T - 0.1), Vector3(DOOR_X + 1.87, H + 1.74, hd + 0.1), trim, false)
	for sx: float in [-1.0, 1.0]:
		b.ab(PAINT, Vector3(DOOR_X + sx * 1.87, H + 0.68, hd - T - 0.06), Vector3(DOOR_X + sx * 1.7, H + 1.6, hd + 0.07), trim, false)
	# brick piers between the openings, stone-capped
	for px: float in [-hw + 0.22, -0.88, 1.72, hw - 0.22]:
		b.ab(BRICKW, Vector3(px - 0.2, 0.56, hd + 0.005), Vector3(px + 0.2, H - 0.42, hd + 0.11), wall.darkened(0.14), false)
		b.ab(PAINT, Vector3(px - 0.25, H - 0.42, hd), Vector3(px + 0.25, H - 0.31, hd + 0.17), trim, false)
		b.ab(PLINTH, Vector3(px - 0.24, 0.0, hd + 0.02), Vector3(px + 0.24, 0.56, hd + 0.15), Color("#a39e95"), false)
	# the floor: oak boards running in from the door
	b.ab(WOOD, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), wd(Color("#8f6238"), 2, true))
	HB._step(b, DOOR_X, hd, 2.4, stone)
	# the awning: the keys are dress()'s; this is what they lie on, and what you land on
	var out := 1.35
	var hi := 3.62
	var lo := 3.2
	var slope := Vector3(0, lo - hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	var bas := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
	b.box(HB.TRIM, Vector3(0, (hi + lo) * 0.5, hd + out * 0.5), Vector3(W - 0.3, 0.05, slope.length()), EBONY, true, bas)
	b.ab(PAINT, Vector3(-hw + 0.16, lo - 0.03, hd + out - 0.02), Vector3(hw - 0.16, lo + 0.02, hd + out + 0.02), paint, false)   # (the rail the valance hangs from: the cloth is dress()'s)
	# the raised floors in the two display windows
	for sh: Array in [[-hw + T, -1.12], [2.02, hw - T]]:
		b.ab(WOOD, Vector3(sh[0], FLOOR, hd - T - 1.15), Vector3(sh[1], SHOW, hd - T), wd(wood.lightened(0.12), 0, true))
		b.ab(WOOD, Vector3(float(sh[0]) + 0.01, SHOW - 0.1, hd - T - 1.19), Vector3(float(sh[1]) - 0.01, SHOW + 0.008, hd - T - 1.13), wd(dark, 0), false)
	# the stage at the back left: boards, a nosing, two steps, a slatted wall behind
	b.ab(WOOD, Vector3(-hw + T, FLOOR, -hd + T), Vector3(-0.2, STAGE, -1.25), wd(wood, 0, true))
	b.ab(WOOD, Vector3(-hw + T + 0.01, STAGE - 0.09, -1.28), Vector3(-0.21, STAGE + 0.008, -1.2), wd(dark, 0), false)
	b.ab(WOOD, Vector3(-0.23, STAGE - 0.09, -hd + T + 0.01), Vector3(-0.15, STAGE + 0.0085, -1.29), wd(dark.lightened(0.03), 2), false)
	b.ab(WOOD, Vector3(-3.4, FLOOR, -1.25), Vector3(-2.0, 0.38, -0.85), wd(wood.darkened(0.1), 0, true))
	var n := 26
	for i in n:
		var x := lerpf(-hw + T + 0.16, -0.36, float(i) / (n - 1))
		b.ab(WOOD, Vector3(x - 0.055, STAGE, -hd + T - 0.05), Vector3(x + 0.055, 3.55, -hd + T + 0.075 + 0.03 * (i % 2)), wd(dark.lightened(0.08 * (i % 3)), 1), false)
	# tiered stands in the middle of the floor, carpeted
	for s: Array in [[Vector3(-1.75, 0, 0.75), Vector2(1.5, 1.0)], [Vector3(1.75, 0, 0.75), Vector2(1.3, 1.0)]]:
		var c: Vector3 = s[0]
		var e: Vector2 = s[1]
		b.ab(VELVET, Vector3(c.x - e.x * 0.5, FLOOR, c.z - e.y * 0.5), Vector3(c.x + e.x * 0.5, 0.55, c.z + e.y * 0.5), Color("#6e1d22"))
		b.ab(VELVET, Vector3(c.x - e.x * 0.28, 0.55, c.z - e.y * 0.28), Vector3(c.x + e.x * 0.28, 0.92, c.z + e.y * 0.28), Color("#57161b"))
		b.ab(WOOD, Vector3(c.x - e.x * 0.5 - 0.02, 0.5, c.z - e.y * 0.5 - 0.02), Vector3(c.x + e.x * 0.5 + 0.02, 0.525, c.z + e.y * 0.5 + 0.02), wd(dark, 0), false)
	# the counter, at the back right
	b.ab(WOOD, Vector3(1.3, FLOOR, -1.95), Vector3(3.0, 1.08, -1.35), wd(wood, 1, true))
	b.ab(WOOD, Vector3(1.3, FLOOR, -3.2), Vector3(1.85, 1.08, -1.95), wd(wood, 1, true))
	b.ab(WOOD, Vector3(1.22, 1.08, -2.02), Vector3(3.08, 1.15, -1.27), wd(dark, 0), false)
	b.ab(WOOD, Vector3(1.23, 1.08, -3.24), Vector3(1.93, 1.142, -2.03), wd(dark, 2), false)
	# shelves along the right wall
	var rx := hw - T
	for y: float in [0.5, 1.15, 1.85, 2.5]:
		b.ab(WOOD, Vector3(rx - 0.44, y - 0.05, -1.57), Vector3(rx, y, 2.93), wd(dark.lightened(0.12), 2), false)
	for z: float in [-1.55, 0.65, 2.84]:
		b.ab(WOOD, Vector3(rx - 0.42, FLOOR, z), Vector3(rx - 0.005, 2.54, z + 0.07), wd(dark, 1), false)
	for y: float in [0.5, 1.15, 1.85, 2.5]:
		b.cbox(Vector3(rx - 0.22, y - 0.025, 0.68), Vector3(0.44, 0.05, 4.46))
	# the slatted wall on the left, with two rails to hang things from
	for i in 13:
		b.ab(WOOD, Vector3(-hw + T - 0.03, 1.02 + i * 0.165, -1.1), Vector3(-hw + T + 0.065, 1.02 + i * 0.165 + 0.12, 2.15), wd(wood.darkened(0.12 + 0.07 * (i % 3)), 2), false)
	for y: float in [1.5, 2.7]:
		b.ab(HB.IRON, Vector3(-hw + T + 0.075, y, -1.15), Vector3(-hw + T + 0.11, y + 0.045, 2.2), Color(0.16, 0.16, 0.17), false)
	# inside: cream plaster over a dark wainscot, a boarded ceiling
	# (each lining is cut back a little further round the openings than the last: no two edges in one plane; at a door
	# each runs 2 mm into its casing, a little less far than the one before)
	b.shell(PLASTERW, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, HK.bands(ops, 0.06, doors, -1, DK, 1), Color("#e6d9ba"), trim, null, false, 0.012, false)
	b.shell(WOOD, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.98, HK.bands(ops, 0.1, doors, -1, DK, 2), wd(dark.lightened(0.1), 1, true), trim, null, false, 0.036, false)
	b.ab(WOOD, Vector3(-hw + T + 0.05, H - 0.29, -hd + T + 0.05), Vector3(hw - T - 0.05, H - 0.255, hd - T - 0.05), wd(wood.lightened(0.25), 2, true), false)
	# ceiling beams. (Ted, Dec 1: "a little more support for the ceiling beams, where they meet the walls. Would a place
	# like this need any internal support?" It would: ten and a half metres is a long way for timber. Each end sits
	# on a stone corbel and a knee brace; cast-iron columns (dress()) stand under them, on either side of the way in,
	# and a timber pad spreads each column's load.)
	for z: float in [-2.3, 0.0, 2.3]:
		b.ab(WOOD, Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.24, z + 0.1), wd(dark, 0), false)
		b.solid(Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.24, z + 0.1))   # (Dec 3: props hide up there)
		for sx: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(sx * (hw - T), H - 0.474, z), Vector3(-sx, 0, 0), dark.lightened(0.04), Color("#b3ab9b"), 0.5, 0, HB.CARVED)
	# (two girders run front to back under the beams, each on a column in the middle of the floor)
	for c: Vector3 in COLUMNS:
		b.ab(WOOD, Vector3(c.x - 0.085, H - GIRDER, -hd + T), Vector3(c.x + 0.085, H - 0.474, hd - T), wd(dark.darkened(0.12), 2), false)
		b.solid(Vector3(c.x - 0.085, H - GIRDER, -hd + T), Vector3(c.x + 0.085, H - 0.474, hd - T))
		for sz: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(c.x, H - GIRDER - 0.004, sz * (hd - T)), Vector3(0, 0, -sz), dark.lightened(0.02), Color("#b3ab9b"), 0.34, 0, HB.CARVED)
		b.ab(WOOD, Vector3(c.x - 0.1, H - GIRDER - 0.09, c.z - 0.36), Vector3(c.x + 0.1, H - GIRDER - 0.004, c.z + 0.36), wd(dark.darkened(0.2), 2), false)
		b.cbox(Vector3(c.x, (c.y + H - GIRDER) * 0.5, c.z), Vector3(0.12, H - GIRDER - c.y, 0.12))
	_joinery(b, HB, paint)
	# what stands on the stage and hangs over it (dress() draws them)
	for a: Array in AMPS:
		var xf := _amp_xf(a)
		var sz: Vector3 = a[2]
		b.cbox(xf * Vector3(0, sz.y * 0.5, 0), sz, xf.basis)
	b.cbox(NEON_AT, Vector3(NEON_SIZE.x, NEON_SIZE.y, 0.06))
	b.cbox(OPEN_AT, Vector3(OPEN_SIZE.x, OPEN_SIZE.y, 0.04))


# The openings (Bld's _op dictionaries), by side.
static func _ops(HB) -> Dictionary:
	return {
		"front": [HB._op(-3.05, 3.7, 0.72, 3.05, "win"), HB._op(DOOR_X, 1.9, FLOOR, 2.9, "door"), HB._op(3.45, 2.7, 0.72, 3.05, "win")],
		"right": [HB._op(-2.6, 1.5, 1.0, 2.6, "win")],
		"left": [HB._op(3.0, 1.3, 1.0, 2.6, "win")],
		"back": [HB._op(3.9, 1.6, FLOOR, 2.65, "door")],
	}


# Where the columns stand.
const COLUMNS := [Vector3(-0.905, FLOOR, -0.02), Vector3(2.42, FLOOR, -0.02)]
const GIRDER := 0.67   # how far down from the top the girders' undersides are


# The plinth picture: how much wall one copy covers (it holds two courses of stones), and where a course starts.
const PLINTH_TILE := Vector2(1.1, 1.1)
const PLINTH_Y0 := 0.112

# The shop windows' plate glass: [x from, x to] between the linings, the bottom and top of the glass, the transom.
const SHOP_GLASS := [[-4.862, -1.238], [2.138, 4.762]]
const GLASS_Y0 := 0.758
const GLASS_Y1 := 3.012
const TRANSOM := 2.42
# The amps on the stage (Ted, Dec 6: "an amp or two"): [where it stands, turned (radians), size to bump into].
const AMPS := [[Vector3(-4.3, STAGE, -3.55), 0.32, Vector3(0.78, 1.03, 0.38)], [Vector3(-1.1, STAGE, -3.62), -0.38, Vector3(0.62, 0.5, 0.27)]]
# The neon over the stage, in its frame on chains, and the OPEN sign hung in the right-hand window.
const NEON_AT := Vector3(-2.85, 2.55, -4.1)
const NEON_SIZE := Vector2(3.3, 1.8)
const OPEN_AT := Vector3(3.45, 2.0, 4.335)
const OPEN_SIZE := Vector2(0.9, 0.42)
const LEAF_T := 0.05


static func _amp_xf(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(a[1])), a[0])


# The two doors (Ted, Dec 6: "a few building-matching doors propped fully open outward", "a back door"; Dec 7, note
# 2: hinges where hinges go, leaves that fit their frames): DoorKit specs, the same in build() and dress().
# The shop door is a glazed pair under a transom light level with the display windows' transoms, propped open
# outward as far as the brick piers either side let it (DoorKit finds the angle); the back door is a panelled pair,
# shut. Casings both faces; outside, plinth blocks at their feet take the base course (which stands prouder).
static func _doors(look: int) -> Array:
	var paint := Color(FRAME[look]).srgb_to_linear()   # (the paint shader takes linear colours, as Bld writes them)
	var mats := {"leaf": "dpaint", "frame": "dpaint", "brass": "kbrass", "glass": "kglass"}
	var common := {"z_in": -T * 0.5 - 0.026, "exterior": true, "casing_in": [0.1, 0.04], "casing_out": [0.11, 0.045],
		"plinth_out": [0.45, 0.075], "col": paint, "frame_col": paint.darkened(0.06), "casing_col": paint, "mats": mats}
	var front := DK.on_wall("front", W, D, DOOR_X, FLOOR, T)
	var avoid := []
	for px: float in [-0.88, 1.72]:   # (the piers' stone feet, door space)
		avoid.append([px - 0.245 - DOOR_X, px + 0.245 - DOOR_X, T * 0.5, T * 0.5 + 0.16])
	front.merge(common, true)
	front.merge({"side": "front", "u": DOOR_X, "w": 1.9, "h": 2.9 - FLOOR, "style": "glazed", "leaves": 2, "swing": 1.0,
		"open": -1.0, "transom": TRANSOM - FLOOR, "avoid": avoid}, true)
	var back := DK.on_wall("back", W, D, 3.9, FLOOR, T)
	back.merge(common, true)
	back.merge({"side": "back", "u": 3.9, "w": 1.6, "h": 2.65 - FLOOR, "style": "panel", "leaves": 2, "swing": -1.0, "open": 0.0}, true)
	return [DK.make(front), DK.make(back)]


# The open side windows (Ted, Dec 7, note 3): [the middle of the clear opening on its sill board, out], building space.
# The casements are thrown right back, so the whole opening is clear: a crouched demon gets out, an angel too.
static func open_windows(_look: int) -> Array:
	var x := W * 0.5 - T * 0.5
	return [[Vector3(x, 1.034, -2.6), Vector3.RIGHT], [Vector3(-x, 1.034, 3.0), Vector3.LEFT]]


# The casements (Ted, Dec 6: "side window panes but open"): [its hinge frame (x along the leaf from the hinge, y up,
# z through it), width, height, kind]. They are thrown right back, beyond the casings, so the openings are clear.
static func _leaves() -> Array:
	var out := []
	for e: Array in [[1.0, -2.6, 1.5], [-1.0, 3.0, 1.3]]:
		var sx: float = e[0]
		var u0: float = float(e[1]) - float(e[2]) * 0.5
		var u1: float = float(e[1]) + float(e[2]) * 0.5
		var x := Vector3(sx, 0, 0)
		var bas := Basis(x, Vector3.UP, x.cross(Vector3.UP))
		for u: float in [u0 - 0.0025, u1 + 0.0025]:
			out.append([Transform3D(bas, Vector3(sx * (W * 0.5 + 0.055), 1.03, u)), float(e[2]) * 0.5 - 0.02, 1.54, "sash"])
	return out


# A leaf's pieces in its own frame: [[[centre, size, shade], ...], [[glass x0, y0, x1, y1], ...], thickness].
static func _leaf_parts(w: float, h: float, kind: String) -> Array:
	var sash := kind == "sash"
	var t := 0.045 if sash else LEAF_T
	var st := 0.055 if sash else 0.12
	var top := 0.06 if sash else 0.13
	var bot := 0.075 if sash else 0.24
	var parts := []
	var glass := []
	var rail := func(y0: float, y1: float, depth: float) -> void:
		parts.append([Vector3(w * 0.5, (y0 + y1) * 0.5, 0), Vector3(w - st * 2.0, y1 - y0, depth), 0.0])
	parts.append([Vector3(st * 0.5, h * 0.5, 0), Vector3(st, h, t), 0.0])
	parts.append([Vector3(w - st * 0.5, h * 0.5, 0), Vector3(st, h, t), 0.0])
	rail.call(h - top, h, t - 0.006)
	rail.call(0.0, bot, t - 0.006)
	if sash:
		var m := h * 0.5
		rail.call(m - 0.016, m + 0.016, 0.03)
		glass.append([st, bot, w - st, m - 0.016])
		glass.append([st, m + 0.016, w - st, h - top])
	elif kind == "glazed":
		rail.call(0.95, 1.13, t - 0.006)
		_panel(parts, st, bot, w - st, 0.95)
		glass.append([st, 1.13, w - st, h - top])
	else:
		rail.call(1.0, 1.18, t - 0.006)
		_panel(parts, st, bot, w - st, 1.0)
		_panel(parts, st, 1.18, w - st, h - top)
	# glazing beads round every pane, both faces
	var bw := 0.016
	for g: Array in glass:
		var x0: float = g[0]
		var y0: float = g[1]
		var x1: float = g[2]
		var y1: float = g[3]
		for f: float in [-1.0, 1.0]:
			var zc := f * (0.004 + (t * 0.5 - 0.011) * 0.5)
			var bd := t * 0.5 - 0.011
			parts.append([Vector3((x0 + x1) * 0.5, y0 + bw * 0.5, zc), Vector3(x1 - x0, bw, bd), 0.04])
			parts.append([Vector3((x0 + x1) * 0.5, y1 - bw * 0.5, zc), Vector3(x1 - x0, bw, bd), 0.04])
			parts.append([Vector3(x0 + bw * 0.5, (y0 + y1) * 0.5, zc), Vector3(bw, y1 - y0 - bw * 2.0, bd), 0.04])
			parts.append([Vector3(x1 - bw * 0.5, (y0 + y1) * 0.5, zc), Vector3(bw, y1 - y0 - bw * 2.0, bd), 0.04])
	return [parts, glass, t]


# A fielded panel between x0..x1, y0..y1: the thin board and its raised middle.
static func _panel(parts: Array, x0: float, y0: float, x1: float, y1: float) -> void:
	parts.append([Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0), Vector3(x1 - x0, y1 - y0, 0.024), -0.05])
	parts.append([Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0), Vector3(x1 - x0 - 0.09, y1 - y0 - 0.09, 0.034), 0.04])


static func _joinery(b, HB, paint: Color) -> void:
	for e: Array in _leaves():
		var xf: Transform3D = e[0]
		var w: float = e[1]
		var h: float = e[2]
		var lp: Array = _leaf_parts(w, h, e[3])
		for p: Array in lp[0]:
			var sh: float = p[2]
			b.box(PAINT, xf * (p[0] as Vector3), p[1], paint.lightened(sh) if sh > 0.0 else paint.darkened(-sh), false, xf.basis)
		b.cbox(xf * Vector3(w * 0.5, h * 0.5, 0), Vector3(w, h, float(lp[2])), xf.basis)
	var zc := D * 0.5 - T * 0.5
	for g: Array in SHOP_GLASS:
		var x0: float = g[0]
		var x1: float = g[1]
		b.ab(PAINT, Vector3(x0, TRANSOM, zc - 0.04), Vector3(x1, TRANSOM + 0.08, zc + 0.04), paint, false)
		b.cbox(Vector3((x0 + x1) * 0.5, (GLASS_Y0 + GLASS_Y1) * 0.5, zc), Vector3(x1 - x0, GLASS_Y1 - GLASS_Y0, 0.04))


# The windows' and doors' woodwork (Ted, Dec 1: the insides of the frames were "a little funky where the 2 x 4's...
# meet up"). Joined as a carpenter would: a lining through the wall; on each face two uprights, a head lying across
# the top of both, a stool they stand on, an apron under it. Nothing crosses anything.
static func _frames(b, ops: Dictionary, col: Color) -> void:
	for side: String in ops:
		var axis := 0 if side in ["front", "back"] else 1
		var sg := 1.0 if side in ["front", "right"] else -1.0
		var c := sg * ((D if axis == 0 else W) * 0.5 - T * 0.5)
		var put := func(off0: float, off1: float, u0: float, u1: float, y0: float, y1: float, tone: Color) -> void:
			var p0 := c + sg * off0
			var p1 := c + sg * off1
			if axis == 0:
				b.ab(PAINT, Vector3(u0, y0, p0), Vector3(u1, y1, p1), tone, false, Vector3.ZERO)
			else:
				b.ab(PAINT, Vector3(p0, y0, u0), Vector3(p1, y1, u1), tone, false, Vector3.ZERO)
		for o: Dictionary in ops[side]:
			if o["k"] == "door":   # (DoorKit frames the doors: _doors())
				continue
			var u0: float = float(o["u"]) - float(o["w"]) * 0.5
			var u1: float = float(o["u"]) + float(o["w"]) * 0.5
			var y0: float = o["b"]
			var y1: float = o["t"]
			var win: bool = o["k"] == "win"
			var th := T * 0.5 + 0.012
			# the lining: head over the jambs, the jambs down to the sill board
			put.call(-th, th, u0 - 0.01, u1 + 0.01, y1 - 0.034, y1 + 0.01, col.darkened(0.06))
			var foot := y0 + (0.034 if win else -0.007)
			if not win:   # a worn stone threshold
				var d0 := c - sg * (T * 0.5 + 0.02)
				var d1 := c + sg * (T * 0.5 + 0.02)
				b.ab(SCREED, Vector3(u0 + 0.006, y0 - 0.06, d0) if axis == 0 else Vector3(d0, y0 - 0.06, u0 + 0.006), Vector3(u1 - 0.006, y0 + 0.011, d1) if axis == 0 else Vector3(d1, y0 + 0.011, u1 - 0.006), Color("#8f8b83"), false, Vector3.ZERO)
			put.call(-th, th, u0 - 0.01, u0 + 0.034, foot, y1 - 0.034, col.darkened(0.06))
			put.call(-th, th, u1 - 0.034, u1 + 0.01, foot, y1 - 0.034, col.darkened(0.06))
			if win:
				put.call(-th, th, u0 - 0.01, u1 + 0.01, y0 - 0.01, foot, col.darkened(0.1))
			for f: float in [1.0, -1.0]:
				var a0 := f * T * 0.5 - f * 0.034
				var wide := 0.13
				var cf := u0 + 0.018
				var cg := u1 - 0.018
				var thick := 0.045 if f > 0.0 else 0.055
				put.call(a0, f * (T * 0.5 + thick), cf - wide, cf, y0 + 0.016 if win else y0, y1 - 0.018, col)
				put.call(a0, f * (T * 0.5 + thick), cg, cg + wide, y0 + 0.016 if win else y0, y1 - 0.018, col)
				put.call(a0, f * (T * 0.5 + thick + 0.014), cf - wide - 0.03, cg + wide + 0.03, y1 - 0.018, y1 + 0.13, col)
				put.call(a0, f * (T * 0.5 + thick + 0.034), cf - wide - 0.05, cg + wide + 0.05, y1 + 0.13, y1 + 0.165, col.lightened(0.06))   # its cap
				if win:
					put.call(a0, f * (T * 0.5 + thick + 0.08), cf - wide - 0.05, cg + wide + 0.05, y0 - 0.04, y0 + 0.016, col.lightened(0.06))
					put.call(a0, f * (T * 0.5 + thick + 0.0155), cf - wide, cg + wide, y0 - 0.15, y0 - 0.04, col.darkened(0.04))


static func _wider(ops: Dictionary, by: float) -> Dictionary:
	var res := {}
	for side: String in ops:
		var list := []
		for o: Dictionary in ops[side]:
			var o2 := o.duplicate()
			o2["w"] += by
			o2["t"] += by * 0.5
			if o2["k"] == "door":   # (a band is cut back further still from a door's frame: Bld.shell)
				o2["k"] = "hole"
			if o2["k"] == "win":
				o2["b"] -= by * 0.5
			list.append(o2)
		res[side] = list
	return res


# ---------------------------------------------------------------- the fine work

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	match m:
		"gold": return RM._paint(Color.WHITE, 0.24, 0.75)
		"key": return RM._paint(Color.WHITE, 0.2, 0.0)
		"paint": return RM._paint(Color.WHITE, 0.6, 0.0)
		"iron": return RM._paint(Color.WHITE, 0.45, 0.5)
		"neon": return RM._glow(Color(1.0, 0.32, 0.6), 2.4)
		"neon2": return RM._glow(Color(0.35, 0.8, 1.0), 2.4)
		"bulb": return RM._glow(Color(1.0, 0.86, 0.6), 2.0)
		"velvet": return material(VELVET, false)
		"ink": return RM._paint(Color.WHITE, 0.85, 0.0)
		"dpaint": return door_paint(Graphics.quality <= 0)
		"kbrass": return RM._paint(Color.WHITE, 0.3, 0.6)
		"kglass": return _own(MSP.GLASS_SHADER.replace("float which = floor(COLOR.a * 4.0 + 0.5);", "float which = 0.0;"), "kglass")
	return MSP.mat(m)


# The building's painted woodwork (PAINT: grain under the paint, brush marks, a few chips) for things drawn without
# UVs (DoorKit's doors): the shader's pattern laid on from the faces' own positions, its grain running up.
const DOOR_PAINT_VERTEX := "void vertex() { lp = VERTEX; ln = NORMAL; vec3 an = abs(NORMAL); UV = an.y > max(an.x, an.z) ? VERTEX.xz : vec2(VERTEX.y, VERTEX.x + VERTEX.z); }"


static func door_paint(low: bool) -> ShaderMaterial:
	var key := "door_paint_%d" % int(low)
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = SHADER.replace("void vertex() { lp = VERTEX; ln = NORMAL; }", DOOR_PAINT_VERTEX)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("mode", PAINT - BRICKW)
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


# The kit's buckets (music_store_parts.gd: every vertex with its own normal and UV).
static func _q(q: Dictionary, m: String) -> SurfaceTool:
	if not q.has(m):
		q[m] = MSP.begin()
	return q[m]


const BRASS := Color(0.86, 0.66, 0.34)
const INK := Color(0.24, 0.1, 0.1)
# Where the lamps hang, under the beams (Ted, Dec 6: one hung right round a column; it hangs clear of it now).
const LAMPS := [Vector3(-2.6, H - 0.474, 0.0), Vector3(3.85, H - 0.474, 0.0), Vector3(DOOR_X, H - 0.474, 2.3), Vector3(-2.85, H - 0.474, -2.3)]


# Which look a built store is, from its mesh (HollowBuildings caches one per kind and look; make() calls dress()
# without one).
static func _look_of(root: Node3D) -> int:
	var mi := root.get_node_or_null("Mesh") as MeshInstance3D
	if mi != null:
		var cache: Dictionary = load("res://scripts/hollow_buildings.gd")._cache
		for key: String in cache:
			if key.begins_with("music_") and (cache[key] as Dictionary).get("mesh") == mi.mesh:
				return int(key.split("_")[1])
	return 0


# look: the building's look (the doors are painted in its colour); -1 = find it from the building's own mesh.
static func dress(root: Node3D, look := -1) -> void:
	if look < 0:
		look = _look_of(root)
	look = clampi(look, 0, 3)
	if not _cache.has("mesh%d" % look):
		var k := {}
		for dd: Dictionary in _doors(look):
			DK.draw(k, dd)
		_awning(k)
		_clef(k, Vector3(DOOR_X, H + 1.16, D * 0.5 + 0.12), 1.0)
		_columns(k)
		var q := {}
		_stave(q)
		_lamps(q)
		_neon(q)
		_open_sign(q)
		_records(q)
		_amps(q)
		_hardware(q)
		_glazing(q)
		var mesh := ArrayMesh.new()
		var glass := ArrayMesh.new()
		for m: String in k:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			var into := glass if m == "kglass" else mesh
			st.commit(into)
			into.surface_set_material(into.get_surface_count() - 1, _mat(m))
		for m: String in q:
			var st: SurfaceTool = q[m]
			st.index()
			var into := glass if m == "glass" else mesh
			st.commit(into)
			into.surface_set_material(into.get_surface_count() - 1, _mat(m))
		_cache["mesh%d" % look] = mesh
		_cache["glass%d" % look] = glass
		if not _cache.has("discs"):
			_cache["discs"] = _discs()
			_cache["cloth"] = _valance()
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache["mesh%d" % look]
	root.add_child(mi)
	var gl := MeshInstance3D.new()
	gl.name = "Glazing"
	gl.mesh = _cache["glass%d" % look]
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gl)
	var discs := MeshInstance3D.new()
	discs.name = "Records"
	discs.mesh = _cache["discs"]
	discs.material_override = _own(DISC, "disc")
	root.add_child(discs)
	var cloth := MeshInstance3D.new()
	cloth.name = "Valance"
	cloth.mesh = _cache["cloth"]
	cloth.material_override = _own(CLOTH, "cloth")
	root.add_child(cloth)
	for at: Vector3 in [Vector3(-2.6, 3.0, 0.0), Vector3(3.7, 3.0, 0.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.64)
		l.light_energy = 0.8
		l.omni_range = 5.0
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)


static func _ring(c: Vector3, r: float, n: int, axis := Vector3.UP) -> Array:
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.BACK).normalized()
	var v := axis.cross(u)
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append(c + (u * cos(a) + v * sin(a)) * r)
	return out


# Cast-iron columns (Ted, Dec 6: "too shiny": a matt painted iron now): a moulded foot, a ribbed shaft with a gilt
# collar, a bell capital under the timber pad.
static func _columns(k: Dictionary) -> void:
	var st := _s(k, "castiron")
	var col := Color(0.24, 0.27, 0.25)
	for c: Vector3 in COLUMNS:
		var h := H - GIRDER - 0.094 - c.y
		P.sb(st, c + Vector3(0, 0.03, 0), Vector3(0.24, 0.06, 0.24), 0.012, col, Basis(), 2)
		P.lathe(st, [[0.11, 0.06, col], [0.112, 0.1], [0.085, 0.13], [0.09, 0.16], [0.054, 0.2], [0.05, 0.9], [0.046, h - 0.62], [0.046, h - 0.4]], c, 18)
		P.lathe(_s(k, "satin"), [[0.046, h - 0.43, GOLD.darkened(0.25)], [0.075, h - 0.42], [0.08, h - 0.4], [0.075, h - 0.38], [0.056, h - 0.37]], c, 18)
		P.lathe(st, [[0.056, h - 0.38, col], [0.06, h - 0.25], [0.078, h - 0.12], [0.115, h - 0.05], [0.12, h - 0.035]], c, 18)
		P.sb(st, c + Vector3(0, h - 0.018, 0), Vector3(0.2, 0.036, 0.26), 0.008, col, Basis(), 2)
		for j in 8:   # ribs up the shaft
			var a := TAU * j / 8.0
			P.tube(st, [c + Vector3(cos(a) * 0.051, 0.24, sin(a) * 0.051), c + Vector3(cos(a) * 0.045, h - 0.45, sin(a) * 0.045)], 0.0075, col.lightened(0.05), 5)


# Five lines of music painted round the top of the side walls, flat on the plaster (Ted, Dec 6: better note shapes):
# a treble clef, notes drawn the way a printer draws them (stems up below the middle line, down from it), quavers
# beamed in pairs, bar lines, a double bar at the end.
static func _stave(q: Dictionary) -> void:
	var st := _q(q, "ink")
	var sp := 0.085
	var L := D - 2.0 * T - 0.1
	var tune := [0, 2, 4, 5, 4, 2, 3, 1, 0, 4, 6, 5, 3, 4, 2, 0]
	var face := W * 0.5 - T - 0.0302   # (the plaster lining's face: a looks-only shell is 2 cm thicker, and grows 4 mm)
	var z0 := 0.0025
	var z1 := 0.004
	for sx: float in [-1.0, 1.0]:
		var u := Vector3(0, 0, -1) if sx < 0.0 else Vector3(0, 0, 1)
		var xf := Transform3D(Basis(u, Vector3.UP, Vector3(-sx, 0, 0)), Vector3(sx * face, 3.4, 0))
		for j in 5:
			MSP.prism(st, xf, MSP.rect(-L * 0.5, (j - 2) * sp - 0.0042, L * 0.5, (j - 2) * sp + 0.0042), z0, z1, INK, false, false)
		var cx := -L * 0.5 + 0.28
		var cp := []
		var cw := []
		for i in MSP.CLEF.size():
			cp.append(Vector2(cx, -sp) + (MSP.CLEF[i] as Vector2) * sp)
			cw.append(float(MSP.CLEF_W[i]) * sp)
		MSP.stroke(st, xf, cp, cw, z0, z1 + 0.0006, INK, 3)
		MSP.prism(st, xf, MSP.ellipse(Vector2(cx - 0.6 * sp, -3.5 * sp), 0.3 * sp, 0.3 * sp, 0.0, 12), z0, z1 + 0.0006, INK, false, false)
		var x0 := -L * 0.5 + 0.75
		var x1 := L * 0.5 - 0.45
		var n := tune.size()
		var gap := (x1 - x0) / (n - 1)
		for i in n:
			var at := x0 + gap * i
			if i % 4 == 0 and i > 0:   # a bar line before every fourth note
				var bx := at - gap * 0.5
				if absf(bx) > 0.32 and absf(absf(bx) - 2.3) > 0.32:
					MSP.prism(st, xf, MSP.rect(bx - 0.004, -2.0 * sp, bx + 0.004, 2.0 * sp), z0, z1, INK, false, false)
			if absf(at) < 0.32 or absf(absf(at) - 2.3) < 0.32:   # (a ceiling beam's corbel and brace stand here)
				continue
			var y := (int(tune[i]) - 4) * sp * 0.5
			var shapes: Array
			if i % 4 == 1 and i + 1 < n:
				shapes = MSP.beamed_shapes(sp, gap * 0.55, (int(tune[i + 1]) - int(tune[i])) * sp * 0.5)
			else:
				shapes = MSP.note_shapes(sp, [0, 1, 0, 2][i % 4], int(tune[i]) >= 4)
			for poly: PackedVector2Array in shapes:
				var moved := PackedVector2Array()
				for p: Vector2 in poly:
					moved.append(p + Vector2(at, y))
				MSP.prism(st, xf, moved, z0, z1 + 0.0003, INK, false, false)
		for e: Array in [[x1 + 0.22, 0.004], [x1 + 0.27, 0.014]]:   # the double bar
			MSP.prism(st, xf, MSP.rect(float(e[0]) - float(e[1]), -2.0 * sp, float(e[0]) + float(e[1]), 2.0 * sp), z0, z1, INK, false, false)


# Hanging lamps: a brass canopy on the beam, a cloth flex, a ribbed socket, a shade like a trumpet's bell (brass
# outside, cream enamel inside, the rim rolled), the bulb inside it.
static func _lamps(q: Dictionary) -> void:
	for at: Vector3 in LAMPS:
		var xf := Transform3D(Basis(), at)
		MSP.lathe(_q(q, "satin"), xf, [[0.0, 0.0], [0.05, 0.0], [0.05, -0.014], [0.034, -0.032], [0.01, -0.04], [0.0, -0.041]], BRASS, 12)
		MSP.tube(_q(q, "black"), [at + Vector3(0, -0.035, 0), at + Vector3(0, -0.45, 0)], 0.0045, Color(0.2, 0.15, 0.1), 6, false, false)
		MSP.lathe(_q(q, "satin"), xf, [[0.0, -0.44], [0.018, -0.44], [0.022, -0.447], [0.022, -0.53], [0.027, -0.536], [0.027, -0.55], [0.0, -0.551]], BRASS, 12)
		for y: float in [-0.485]:
			MSP.tube(_q(q, "satin"), _ring(at + Vector3(0, y, 0), 0.0225, 10), 0.0028, BRASS, 4, true)
		MSP.lathe(_q(q, "satin"), xf, [[0.028, -0.53], [0.032, -0.56], [0.04, -0.6], [0.052, -0.645], [0.075, -0.69], [0.11, -0.73], [0.155, -0.76], [0.2, -0.78], [0.222, -0.787]], BRASS, 22)
		MSP.lathe(_q(q, "enamel"), xf, [[0.217, -0.791], [0.198, -0.785], [0.153, -0.765], [0.108, -0.736], [0.073, -0.696], [0.049, -0.65], [0.036, -0.6], [0.027, -0.565], [0.022, -0.555]], Color(0.95, 0.92, 0.82), 22)
		MSP.tube(_q(q, "satin"), _ring(at + Vector3(0, -0.789, 0), 0.22, 22), 0.0045, BRASS, 4, true)
		MSP.lathe(_q(q, "satin"), xf, [[0.0, -0.55], [0.013, -0.55], [0.013, -0.62], [0.0, -0.621]], BRASS.darkened(0.2), 10)
		MSP.sphere(_q(q, "bulb"), at + Vector3(0, -0.665, 0), Vector3(0.04, 0.048, 0.04), Color.WHITE, 6, 10)


# A chain from a down to b: oval links, each turned a quarter to the last.
static func _chain(st: SurfaceTool, a: Vector3, b: Vector3, col: Color, pitch := 0.026) -> void:
	var dir := (b - a).normalized()
	var n := maxi(1, int((b - a).length() / pitch))
	var s1 := dir.cross(Vector3.BACK if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
	var s2 := dir.cross(s1)
	for i in n:
		var c := a + (b - a) * ((i + 0.5) / n)
		var side := s1 if i % 2 == 0 else s2
		var pts := []
		for j in 6:
			var t := TAU * j / 6.0
			pts.append(c + dir * cos(t) * pitch * 0.62 + side * sin(t) * 0.0085)
		MSP.tube(st, pts, 0.0024, col, 3, true)


# A neon tube along pts (in xf's x-y plane, `nz` out from the backer): glowing glass, a clear post holding it off
# the backer every 30 cm or so, and where it ends it bends back through the backer in a black rubber boot.
static func _tube_sign(q: Dictionary, glow: String, xf: Transform3D, pts: Array, closed: bool, nz: float, r := 0.011, backer := -0.009) -> void:
	var world := []
	for p: Vector2 in pts:
		world.append(xf * Vector3(p.x, p.y, nz))
	if not closed:
		for e: Array in [[0, true], [pts.size() - 1, false]]:
			var p: Vector2 = pts[e[0]]
			var leg := xf * Vector3(p.x, p.y, backer + 0.012)
			if e[1]:
				world.push_front(leg)
			else:
				world.push_back(leg)
			MSP.tube(_q(q, "rubber"), [xf * Vector3(p.x, p.y, backer), xf * Vector3(p.x, p.y, backer + 0.034)], r * 1.35, Color(0.08, 0.08, 0.085), 6, false, true)
	MSP.tube(_q(q, glow), world, r, Color.WHITE, 6, closed, true)
	var run := 0.0
	for i in range(1, pts.size() - 1):
		run += ((pts[i] as Vector2) - pts[i - 1]).length()
		if run > 0.38:
			run = 0.0
			var p: Vector2 = pts[i]
			var tdir: Vector2 = ((pts[i + 1] as Vector2) - pts[i - 1]).normalized()
			MSP.tube(_q(q, "chrome"), [xf * Vector3(p.x, p.y, backer), xf * Vector3(p.x, p.y, nz - r * 0.6)], 0.0042, Color(0.7, 0.72, 0.75), 5, false, false)
			MSP.tube(_q(q, "chrome"), _ring(xf * Vector3(p.x, p.y, nz), r + 0.0022, 6, xf.basis * Vector3(tdir.x, tdir.y, 0.0)), 0.0018, Color(0.7, 0.72, 0.75), 3, true)


# A neon note: an oval head loop, and a stem (with a flag) as one tube; c = the head's middle.
static func _neon_note(q: Dictionary, glow: String, xf: Transform3D, c: Vector2, s: float, nz: float, flag := true) -> void:
	_tube_sign(q, glow, xf, Array(MSP.ellipse(c, s * 0.075, s * 0.052, 0.36, 18)), true, nz, 0.009)
	var path := [c + Vector2(0.068, 0.02) * s, c + Vector2(0.068, 0.37) * s]
	if flag:
		for i in range(1, 9):
			path.append(c + MSP._bez(Vector2(0.068, 0.37), Vector2(0.09, 0.28), Vector2(0.2, 0.26), Vector2(0.16, 0.13), i / 8.0) * s)
	_tube_sign(q, glow, xf, path, false, nz, 0.009)


# Neon over the stage (Ted, Dec 6: "more resolved", and not floating): a guitar in pink, its sound hole and strings
# in blue, a note either side, all on a black backer in a steel frame that hangs from the ceiling on two chains.
static func _neon(q: Dictionary) -> void:
	var xf := Transform3D(Basis(), NEON_AT)
	var blk := Color(0.07, 0.07, 0.075)
	MSP.frame(_q(q, "black"), xf, NEON_SIZE, 0.04, -0.025, 0.025, blk)
	MSP.box(_q(q, "black"), Transform3D(Basis(), NEON_AT + Vector3(0, 0, -0.012)), Vector3(NEON_SIZE.x - 0.07, NEON_SIZE.y - 0.07, 0.006), Color(0.03, 0.03, 0.035))
	var ceil_y := H - 0.29 - 0.004
	for sx: float in [-1.0, 1.0]:
		var top := NEON_AT + Vector3(sx * 1.3, NEON_SIZE.y * 0.5, 0)
		MSP.tube(_q(q, "chrome"), _ring(top + Vector3(0, 0.016, 0), 0.013, 8, Vector3.BACK), 0.003, Color(0.7, 0.7, 0.72), 4, true)
		_chain(_q(q, "chrome"), top + Vector3(0, 0.028, 0), Vector3(top.x, ceil_y - 0.026, top.z), Color(0.62, 0.62, 0.64), 0.036)
		MSP.tube(_q(q, "chrome"), _ring(Vector3(top.x, ceil_y - 0.016, top.z), 0.011, 8, Vector3.RIGHT), 0.003, Color(0.7, 0.7, 0.72), 4, true)
		MSP.lathe(_q(q, "chrome"), Transform3D(Basis(), Vector3(top.x, ceil_y, top.z)), [[0.0, 0.0], [0.03, 0.0], [0.03, -0.004], [0.006, -0.007], [0.0, -0.007]], Color(0.6, 0.6, 0.62), 12)
	var nz := 0.055
	var turn := Transform2D(PI * 0.25, Vector2.ZERO)
	var body := []
	for i in 56:
		var a := TAU * i / 56.0
		var r := 0.34 + 0.07 * cos(2.0 * a) - 0.06 * cos(a) - 0.05 * exp(-pow(wrapf(a - 1.45, -PI, PI) / 0.4, 2.0)) - 0.05 * exp(-pow(wrapf(a + 1.45, -PI, PI) / 0.4, 2.0))
		body.append(turn * Vector2(cos(a) * r - 0.5, sin(a) * r))
	_tube_sign(q, "neon_pink", xf, body, true, nz)
	var neck := []
	for p: Vector2 in [Vector2(-0.16, 0.036), Vector2(0.6, 0.036), Vector2(0.64, 0.05), Vector2(0.69, 0.086), Vector2(0.88, 0.078), Vector2(0.91, 0.06),
			Vector2(0.91, -0.06), Vector2(0.88, -0.078), Vector2(0.69, -0.086), Vector2(0.64, -0.05), Vector2(0.6, -0.036), Vector2(-0.16, -0.036)]:
		neck.append(turn * p)
	_tube_sign(q, "neon_pink", xf, neck, false, nz)
	_tube_sign(q, "neon_pink", xf, [turn * Vector2(-0.72, -0.075), turn * Vector2(-0.72, 0.075)], false, nz, 0.009)
	var hole := []
	for p: Vector2 in MSP.ellipse(Vector2(-0.4, 0), 0.1, 0.1, 0.0, 22):
		hole.append(turn * p)
	_tube_sign(q, "neon_blue", xf, hole, true, nz)
	for y: float in [-0.012, 0.012]:
		_tube_sign(q, "neon_blue", xf, [turn * Vector2(-0.7, y), turn * Vector2(0.86, y)], false, nz + 0.014, 0.005)
	_neon_note(q, "neon_pink", xf, Vector2(-1.32, -0.12), 1.15, nz)
	_neon_note(q, "neon_blue", xf, Vector2(1.08, -0.18), 1.15, nz, false)
	_neon_note(q, "neon_blue", xf, Vector2(1.34, -0.08), 1.15, nz, false)
	_tube_sign(q, "neon_blue", xf, [Vector2(1.08, -0.18) + Vector2(0.078, 0.425), Vector2(1.34, -0.08) + Vector2(0.078, 0.425)], false, nz, 0.009)
	MSP.box(_q(q, "black"), Transform3D(Basis(), NEON_AT + Vector3(1.42, -0.74, 0.02)), Vector3(0.22, 0.12, 0.06), Color(0.2, 0.2, 0.21))   # the transformer


# OPEN, hung in the right-hand shop window on two short chains from the transom, facing the street.
static func _open_sign(q: Dictionary) -> void:
	var xf := Transform3D(Basis(), OPEN_AT)
	MSP.frame(_q(q, "black"), xf, OPEN_SIZE, 0.022, -0.012, 0.012, Color(0.07, 0.07, 0.075))
	MSP.box(_q(q, "black"), Transform3D(Basis(), OPEN_AT + Vector3(0, 0, -0.006)), Vector3(OPEN_SIZE.x - 0.04, OPEN_SIZE.y - 0.04, 0.004), Color(0.03, 0.03, 0.035))
	for sx: float in [-1.0, 1.0]:
		var top := OPEN_AT + Vector3(sx * 0.35, OPEN_SIZE.y * 0.5, 0)
		MSP.tube(_q(q, "chrome"), _ring(top + Vector3(0, 0.012, 0), 0.01, 8, Vector3.BACK), 0.0025, Color(0.7, 0.7, 0.72), 4, true)
		_chain(_q(q, "chrome"), top + Vector3(0, 0.022, 0), Vector3(top.x, TRANSOM - 0.006, top.z), Color(0.62, 0.62, 0.64), 0.022)
	var nz := 0.022
	var r := 0.0075
	_tube_sign(q, "neon_red", xf, Array(MSP.ellipse(Vector2(-0.24, 0), 0.07, 0.1, 0.0, 20)), true, nz, r, -0.004)
	var p := [Vector2(-0.12, -0.1), Vector2(-0.12, 0.1), Vector2(-0.07, 0.1)]
	for i in range(1, 9):
		var a := PI * 0.5 - PI * i / 8.0
		p.append(Vector2(-0.07, 0.048) + Vector2(cos(a), sin(a)) * 0.052)
	p.append(Vector2(-0.12, -0.004))
	_tube_sign(q, "neon_red", xf, p, false, nz, r, -0.004)
	_tube_sign(q, "neon_red", xf, [Vector2(0.1, 0.1), Vector2(0.02, 0.1), Vector2(0.02, -0.1), Vector2(0.1, -0.1)], false, nz, r, -0.004)
	_tube_sign(q, "neon_red", xf, [Vector2(0.02, 0.0), Vector2(0.085, 0.0)], false, nz + 0.012, r, -0.004)
	_tube_sign(q, "neon_red", xf, [Vector2(0.15, -0.1), Vector2(0.15, 0.1), Vector2(0.27, -0.1), Vector2(0.27, 0.1)], false, nz, r, -0.004)
	var border := []
	for i in 4:
		var cx := 0.37 * (1.0 if i == 0 or i == 3 else -1.0)
		var cy := 0.14 * (1.0 if i < 2 else -1.0)
		for j in 4:
			var a := PI * 0.5 * i + PI * 0.5 * j / 3.0
			border.append(Vector2(cx, cy) + Vector2(cos(a), sin(a)) * 0.03)
	_tube_sign(q, "neon_blue", xf, border, true, nz, 0.006, -0.004)


# The framed records (Ted, Dec 6: the frames and plates clipped, and had no texture): a mitred frame of dark
# polished wood, a gilt slip inside it, black velvet behind the disc, glass over the lot, and a brushed plate
# engraved with what it was for (plates.png), on two screws.
static func _records(q: Dictionary) -> void:
	var i := 0
	for e: Array in _discs_at():
		var c: Vector3 = e[0]
		var metal: Color = e[1]
		var xf := Transform3D(Basis(), c)
		MSP.frame(_q(q, "wood_dark"), xf, Vector2(0.74, 0.82), 0.055, -0.034, 0.026, Color(0.22, 0.14, 0.09))
		MSP.frame(_q(q, "satin"), xf, Vector2(0.634, 0.714), 0.013, -0.006, 0.012, GOLD)
		MSP.box(_q(q, "velvet"), Transform3D(Basis(), c + Vector3(0, 0, -0.016)), Vector3(0.66, 0.74, 0.024), Color(0.05, 0.045, 0.07).srgb_to_linear(), [Vector3.FORWARD])
		var pc := c + Vector3(0, -0.262, 0)
		var hw := 0.135
		var hh := 0.035
		var pcol := Color(metal.r, metal.g, metal.b, i / 8.0)
		var st := _q(q, "plate")
		MSP.quad(st, pc + Vector3(-hw, hh, 0.004), pc + Vector3(hw, hh, 0.004), pc + Vector3(hw, -hh, 0.004), pc + Vector3(-hw, -hh, 0.004), Vector3.BACK, pcol,
				Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		for s: Array in [[Vector3(-hw, hh, 0), Vector3(hw, hh, 0), Vector3.UP], [Vector3(hw, -hh, 0), Vector3(-hw, -hh, 0), Vector3.DOWN],
				[Vector3(-hw, -hh, 0), Vector3(-hw, hh, 0), Vector3.LEFT], [Vector3(hw, hh, 0), Vector3(hw, -hh, 0), Vector3.RIGHT]]:
			var a: Vector3 = pc + s[0]
			var b: Vector3 = pc + s[1]
			MSP.quad(st, a + Vector3(0, 0, -0.004), b + Vector3(0, 0, -0.004), b + Vector3(0, 0, 0.004), a + Vector3(0, 0, 0.004), s[2], pcol,
					Vector2(-0.1, -0.1), Vector2(-0.1, -0.1), Vector2(-0.1, -0.1), Vector2(-0.1, -0.1))
		for sx: float in [-1.0, 1.0]:
			MSP.sphere(_q(q, "satin"), pc + Vector3(sx * 0.122, 0, 0.004), Vector3(0.0055, 0.0055, 0.0022), metal.darkened(0.25), 3, 8)
		MSP.quad(_q(q, "glass"), c + Vector3(-0.317, 0.357, 0.018), c + Vector3(0.317, 0.357, 0.018), c + Vector3(0.317, -0.357, 0.018), c + Vector3(-0.317, -0.357, 0.018), Vector3.BACK, Color(1, 1, 1, 0))
		i += 1


# The amps on the stage: a stack (a closed-back cabinet with a head on it) and a little combo in cream.
static func _amps(q: Dictionary) -> void:
	var sxf := _amp_xf(AMPS[0])
	var cxf := _amp_xf(AMPS[1])
	var tolex := Color(0.07, 0.07, 0.075, 0.25)
	var silver := Color(0.42, 0.4, 0.37, 0.75)
	var cream := Color(0.86, 0.8, 0.66, 0.25)
	var oxblood := Color(0.34, 0.1, 0.09, 0.75)
	_cabinet(q, sxf, Vector3(0.76, 0.76, 0.36), 0.04, tolex, silver, Color(0.86, 0.84, 0.76), true)
	# the head
	var hxf := sxf * Transform3D(Basis(), Vector3(0, 0.76, 0.03))
	MSP.box(_q(q, "amp"), hxf * Transform3D(Basis(), Vector3(0, 0.135, 0)), Vector3(0.74, 0.27, 0.26), tolex, [Vector3.DOWN])
	MSP.box(_q(q, "amp"), hxf * Transform3D(Basis(), Vector3(0, 0.195, 0.134)), Vector3(0.66, 0.11, 0.012), silver, [Vector3.FORWARD])
	MSP.box(_q(q, "satin"), hxf * Transform3D(Basis(), Vector3(0, 0.075, 0.133)), Vector3(0.66, 0.085, 0.008), GOLD.darkened(0.1), [Vector3.FORWARD])
	_corners(q, hxf * Transform3D(Basis(), Vector3(0, 0.135, 0)), Vector3(0.74, 0.27, 0.26))
	_controls(q, hxf * Transform3D(Basis(), Vector3(0, 0.075, 0.137)), 6, Color(0.05, 0.05, 0.05))
	_strap(q, hxf * Transform3D(Basis(), Vector3(0, 0.27, 0)), 0.3, Vector3.UP)
	_badge(q, hxf * Transform3D(Basis(), Vector3(-0.27, 0.165, 0.1405)))
	_badge(q, sxf * Transform3D(Basis(), Vector3(-0.27, 0.6, 0.171)))
	for sx: float in [-1.0, 1.0]:
		_strap(q, sxf * Transform3D(Basis(), Vector3(sx * 0.38, 0.52, 0)), 0.2, Vector3.RIGHT * sx)
	# the combo
	_cabinet(q, cxf, Vector3(0.62, 0.5, 0.27), 0.03, cream, oxblood, Color(0.82, 0.66, 0.34), false, 0.1)
	MSP.box(_q(q, "chrome"), cxf * Transform3D(Basis(), Vector3(0, 0.44, 0.1345)), Vector3(0.56, 0.07, 0.006), Color(0.78, 0.78, 0.8), [Vector3.FORWARD])
	_controls(q, cxf * Transform3D(Basis(), Vector3(0, 0.44, 0.1375)), 4, Color(0.92, 0.9, 0.85))
	_strap(q, cxf * Transform3D(Basis(), Vector3(0, 0.5, -0.01)), 0.22, Vector3.UP)
	_badge(q, cxf * Transform3D(Basis(), Vector3(0.2, 0.3, 0.126)))
	# a lead from the head's input, down and across the boards to the combo
	var fy := STAGE + 0.006
	var path := [sxf * Vector3(-0.29, 0.835, 0.18), sxf * Vector3(-0.29, 0.835, 0.215), sxf * Vector3(-0.3, 0.7, 0.26), sxf * Vector3(-0.28, 0.35, 0.3)]
	for p: Vector3 in [sxf * Vector3(-0.22, 0, 0.38), sxf * Vector3(0.1, 0, 0.55), Vector3(-3.2, 0, -3.0), Vector3(-2.4, 0, -2.75), Vector3(-1.8, 0, -3.05), cxf * Vector3(-0.3, 0, 0.32)]:
		path.append(Vector3(p.x, fy, p.z))
	path += [cxf * Vector3(-0.22, 0.2, 0.24), cxf * Vector3(-0.22, 0.44, 0.19), cxf * Vector3(-0.22, 0.44, 0.18)]
	var smooth := []
	for i in path.size() - 1:
		for j in 3:
			smooth.append((path[i] as Vector3).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], j / 3.0))
	smooth.append(path[-1])
	for i in smooth.size():   # (never through the boards)
		smooth[i] = Vector3(smooth[i].x, maxf(smooth[i].y, fy), smooth[i].z)
	MSP.tube(_q(q, "rubber"), smooth, 0.005, Color(0.06, 0.06, 0.065), 5, false, true)
	for e: Array in [[hxf, Vector3(-0.29, 0.075, 0.137)], [cxf, Vector3(-0.22, 0.44, 0.1375)]]:
		var x: Transform3D = e[0]
		var p: Vector3 = e[1]
		MSP.tube(_q(q, "chrome"), [x * p, x * (p + Vector3(0, 0, 0.045))], 0.0068, Color(0.8, 0.8, 0.82), 6, false, true)


# A speaker cabinet standing on xf's origin: tolex all round, a front frame, the grille cloth set back inside it,
# piping round the cloth, chrome corners (or not), `top` = the panel strip left at the top for controls.
static func _cabinet(q: Dictionary, xf: Transform3D, s: Vector3, rim: float, tolex: Color, cloth: Color, piping: Color, corners: bool, top := 0.0) -> void:
	var hz := s.z * 0.5
	MSP.box(_q(q, "amp"), xf * Transform3D(Basis(), Vector3(0, s.y * 0.5, -0.03)), Vector3(s.x, s.y, s.z - 0.06), tolex, [Vector3.DOWN])
	var fz := hz - 0.03
	var ty := rim + top
	for b: Array in [[Vector3(0, s.y - ty * 0.5, fz), Vector3(s.x, ty, 0.06)], [Vector3(0, rim * 0.5, fz), Vector3(s.x, rim, 0.06)],
			[Vector3(-s.x * 0.5 + rim * 0.5, rim + (s.y - rim - ty) * 0.5, fz), Vector3(rim, s.y - rim - ty, 0.06)],
			[Vector3(s.x * 0.5 - rim * 0.5, rim + (s.y - rim - ty) * 0.5, fz), Vector3(rim, s.y - rim - ty, 0.06)]]:
		MSP.box(_q(q, "amp"), xf * Transform3D(Basis(), b[0]), b[1], tolex, [Vector3.FORWARD, Vector3.DOWN])
	var gw := s.x - rim * 2.0
	var gh := s.y - rim - ty
	var gy := rim + gh * 0.5
	MSP.box(_q(q, "amp"), xf * Transform3D(Basis(), Vector3(0, gy, hz - 0.035)), Vector3(gw, gh, 0.05), cloth, [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN])
	var pip := []
	var pw := gw * 0.5 - 0.004
	var ph := gh * 0.5 - 0.004
	for i in 4:
		var cx := pw * (1.0 if i == 0 or i == 3 else -1.0)
		var cy := ph * (1.0 if i < 2 else -1.0)
		for j in 4:
			var a := PI * 0.5 * i + PI * 0.5 * j / 3.0
			pip.append(xf * Vector3(cx - signf(cx) * 0.008 + cos(a) * 0.008, gy + cy - signf(cy) * 0.008 + sin(a) * 0.008, hz - 0.008))
	MSP.tube(_q(q, "enamel"), pip, 0.0035, piping, 5, true)
	if corners:
		_corners(q, xf * Transform3D(Basis(), Vector3(0, s.y * 0.5, 0)), s)


# Chrome corner protectors on a box of size s centred on xf.
static func _corners(q: Dictionary, xf: Transform3D, s: Vector3) -> void:
	var c := 0.05
	for ix: float in [-1.0, 1.0]:
		for iy: float in [-1.0, 1.0]:
			for iz: float in [-1.0, 1.0]:
				var at := Vector3(ix * (s.x * 0.5 - c * 0.5 + 0.003), iy * (s.y * 0.5 - c * 0.5 + 0.003), iz * (s.z * 0.5 - c * 0.5 + 0.003))
				MSP.box(_q(q, "chrome"), xf * Transform3D(Basis(), at), Vector3(c, c, c), Color(0.78, 0.78, 0.8))


# A row of knobs on a panel (xf: the panel's front middle, z out), then jacks on the left, a jewel lamp and two
# switches on the right.
static func _controls(q: Dictionary, xf: Transform3D, n: int, knob: Color) -> void:
	var span := 0.064 * (n - 1)
	for i in n:
		var x := -span * 0.5 + 0.064 * i - 0.02
		var kx := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0))
		MSP.lathe(_q(q, "black"), kx, [[0.0, 0.022], [0.0105, 0.022], [0.012, 0.019], [0.012, 0.006], [0.015, 0.003], [0.015, 0.0]], knob, 8)
		MSP.lathe(_q(q, "satin"), kx, [[0.0, 0.0226], [0.0075, 0.0226], [0.0085, 0.0215]], GOLD, 8)
		MSP.box(_q(q, "enamel"), kx * Transform3D(Basis(), Vector3(0, 0.0229, 0.0045)), Vector3(0.0016, 0.0008, 0.006), Color(0.95, 0.95, 0.92))
	for x: float in [-0.29, -0.255]:
		MSP.tube(_q(q, "chrome"), _ring(xf * Vector3(x, 0, 0.002), 0.0065, 8, xf.basis * Vector3.BACK), 0.0018, Color(0.8, 0.8, 0.82), 3, true)
		MSP.lathe(_q(q, "black"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0)), [[0.0, 0.0015], [0.0048, 0.0015], [0.0048, 0.0]], Color(0.02, 0.02, 0.02), 8)
	for x: float in [0.2, 0.235]:
		MSP.tube(_q(q, "chrome"), _ring(xf * Vector3(x, 0, 0.002), 0.006, 8, xf.basis * Vector3.BACK), 0.0022, Color(0.8, 0.8, 0.82), 3, true)
		MSP.tube(_q(q, "chrome"), [xf * Vector3(x, 0, 0.002), xf * Vector3(x, 0.008, 0.024)], 0.0028, Color(0.85, 0.85, 0.87), 5, false, true)
	MSP.sphere(_q(q, "jewel"), xf * Vector3(0.275, 0, 0.004), Vector3(0.0085, 0.0085, 0.0085), Color.WHITE, 4, 8)
	MSP.tube(_q(q, "chrome"), _ring(xf * Vector3(0.275, 0, 0.004), 0.0105, 10, xf.basis * Vector3.BACK), 0.0025, Color(0.8, 0.8, 0.82), 3, true)


# A leather carrying strap on a face (xf at the face's middle, `out` the face's normal in xf's own frame): a strap
# bowed out between two chrome end caps.
static func _strap(q: Dictionary, xf: Transform3D, length: float, out: Vector3) -> void:
	var lift := out.normalized()
	var along := Vector3.BACK if absf(lift.x) > 0.5 else Vector3.RIGHT
	var pts := []
	for i in 9:
		var t := float(i) / 8.0
		pts.append(xf * (along * (t - 0.5) * length + lift * (0.012 + 0.022 * sin(t * PI))))
	var leather := Color(0.12, 0.08, 0.06)
	var nrm := (xf.basis * lift).normalized()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dirv := (b - a)
		var side := dirv.cross(nrm).normalized()
		var bas := Basis(dirv.normalized(), side.cross(dirv.normalized()), side).orthonormalized()
		MSP.box(_q(q, "black"), Transform3D(bas, (a + b) * 0.5), Vector3(dirv.length() + 0.003, 0.008, 0.03), leather)
	for sgn: float in [-1.0, 1.0]:
		MSP.box(_q(q, "chrome"), xf * Transform3D(Basis(), along * sgn * length * 0.5 + lift * 0.007), Vector3.ONE * 0.034 - lift.abs() * 0.02, Color(0.78, 0.78, 0.8))


# A little gold badge: a note with a halo over it (the shop's own mark).
static func _badge(q: Dictionary, xf: Transform3D) -> void:
	for poly: PackedVector2Array in MSP.note_shapes(0.016, 1):
		MSP.prism(_q(q, "satin"), xf, poly, 0.0, 0.004, GOLD)
	MSP.tube(_q(q, "satin"), _ring(xf * Vector3(0.002, 0.07, 0.003), 0.014, 10, xf.basis * Vector3.UP), 0.0018, GOLD, 3, true)


# Handles, hinges and kick plates on the door leaves and casements.
static func _hardware(q: Dictionary) -> void:
	for e: Array in _leaves():
		var xf: Transform3D = e[0]
		var w: float = e[1]
		var h: float = e[2]
		var kind: String = e[3]
		var t: float = 0.045 if kind == "sash" else LEAF_T
		var st := _q(q, "satin")
		for y: float in ([0.22, h - 0.22] if kind == "sash" else [0.28, h * 0.5 + 0.1, h - 0.28]):
			MSP.tube(st, [xf * Vector3(-0.006, y - 0.05, 0), xf * Vector3(-0.006, y + 0.05, 0)], 0.0075, BRASS.darkened(0.15), 6, false, true)
			if kind == "sash":   # (the casement's hinge arm, back to the casing)
				MSP.box(st, xf * Transform3D(Basis(), Vector3(-0.03, y, 0)), Vector3(0.05, 0.06, 0.004), BRASS.darkened(0.2))
		match kind:
			"sash":
				for f: float in [-1.0, 1.0]:
					MSP.sphere(st, xf * Vector3(w - 0.028, h * 0.5 - 0.08, f * (t * 0.5 + 0.008)), Vector3(0.009, 0.009, 0.009), BRASS, 4, 8)


# Glass: the shop windows (their lower panes painted, Ted, Dec 6: "front window panes with fun decals"), the shop
# doors' lights and the casements' panes.
static func _glazing(q: Dictionary) -> void:
	var st := _q(q, "glass")
	var zc := D * 0.5 - T * 0.5
	for i in SHOP_GLASS.size():
		var x0: float = SHOP_GLASS[i][0]
		var x1: float = SHOP_GLASS[i][1]
		var pic := Color(1, 1, 1, (i + 1) / 4.0)
		MSP.quad(st, Vector3(x0, TRANSOM, zc), Vector3(x1, TRANSOM, zc), Vector3(x1, GLASS_Y0, zc), Vector3(x0, GLASS_Y0, zc), Vector3.BACK, pic,
				Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		MSP.quad(st, Vector3(x0, GLASS_Y1, zc), Vector3(x1, GLASS_Y1, zc), Vector3(x1, TRANSOM + 0.08, zc), Vector3(x0, TRANSOM + 0.08, zc), Vector3.BACK, Color(1, 1, 1, 0))
	for e: Array in _leaves():
		var xf: Transform3D = e[0]
		var lp: Array = _leaf_parts(e[1], e[2], e[3])
		for g: Array in lp[1]:
			MSP.quad(st, xf * Vector3(g[0], g[1], 0), xf * Vector3(g[2], g[1], 0), xf * Vector3(g[2], g[3], 0), xf * Vector3(g[0], g[3], 0), xf.basis * Vector3.BACK, Color(1, 1, 1, 0))


# The awning is a keyboard: white keys with gaps between them, the black ones in their twos and threes, a red felt.
static func _awning(k: Dictionary) -> void:
	var st := _s(k, "key")
	var z0 := D * 0.5
	var hi := 3.62
	var lo := 3.2
	var out := 1.35
	var ang := atan2(hi - lo, out)
	var bas := Basis(Vector3.RIGHT, ang)
	var L := sqrt(out * out + (hi - lo) * (hi - lo))
	var n := 35
	var kw := (W - 0.36) / n
	var top := bas * Vector3.UP
	var along := bas * Vector3.BACK
	var root := Vector3(0, hi, z0) + top * 0.028
	for i in n:
		var x := -(W - 0.36) * 0.5 + kw * (i + 0.5)
		P.sb(st, root + Vector3(x, 0, 0) + along * (L * 0.5 + 0.05) + top * 0.024, Vector3(kw - 0.016, 0.05, L - 0.06), 0.012, IVORY, bas, 2)
		if i % 7 in [0, 1, 3, 4, 5] and i < n - 1:
			P.sb(st, root + Vector3(x + kw * 0.5, 0, 0) + along * (L * 0.33 + 0.05) + top * 0.075, Vector3(kw * 0.56, 0.075, L * 0.6), 0.016, EBONY, bas, 2)
	P.sb(_s(k, "paint"), root + along * 0.035 + top * 0.03, Vector3(W - 0.34, 0.07, 0.06), 0.02, Color(0.62, 0.08, 0.1), bas, 2)


# A treble clef, `s` tall-ish, its middle at c, standing off the wall on two pins: one drawn line thick and thin.
static func _clef(k: Dictionary, c: Vector3, s: float) -> void:
	var st := _s(k, "gold")
	var pts := [Vector2(0.02, -0.06), Vector2(0.1, 0.0), Vector2(0.13, -0.11), Vector2(0.03, -0.2), Vector2(-0.12, -0.15), Vector2(-0.18, 0.0), Vector2(-0.1, 0.18), Vector2(0.06, 0.36),
			Vector2(0.14, 0.54), Vector2(0.1, 0.68), Vector2(0.02, 0.62), Vector2(-0.03, 0.44), Vector2(0.0, 0.1), Vector2(0.06, -0.3), Vector2(0.06, -0.46), Vector2(-0.03, -0.55), Vector2(-0.12, -0.48)]
	var rad := [0.012, 0.022, 0.03, 0.034, 0.036, 0.036, 0.032, 0.028, 0.026, 0.02, 0.022, 0.026, 0.026, 0.024, 0.022, 0.022, 0.034]
	var line := []
	var r := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var d: Vector2 = pts[i + 1]
		var e: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for j in 5:
			var q := b.cubic_interpolate(d, a, e, j / 5.0)
			line.append(c + Vector3(q.x, q.y - 0.06, 0.0) * s)
			r.append(lerpf(rad[i], rad[i + 1], j / 5.0) * s)
	line.append(c + Vector3(pts[-1].x, (pts[-1] as Vector2).y - 0.06, 0.0) * s)
	r.append(0.03 * s)
	CP._tube(st, line, r, GOLD, 10)
	P.blob(st, (line[-1] as Vector3) - Vector3(0, 0.045, 0) * s, Vector3(0.05, 0.045, 0.034) * s, GOLD, 0.0, 0.0, Color(-1, 0, 0), 7)
	# a note either side of it, on the same stone
	for sx: float in [-1.0, 1.0]:
		_note(st, c + Vector3(sx * 0.92, -0.2, 0), 0.62 * s, GOLD, sx > 0.0, 0.034)
	for p: Vector3 in [Vector3(0, 0.3, -0.06), Vector3(0.03, -0.3, -0.06)]:
		CP._tube(st, [c + p, c + p + Vector3(0, 0, -0.07)], [0.014, 0.014], GOLD.darkened(0.3), 6)


# A note (or two joined): its head's middle at c, `h` tall.
static func _note(st: SurfaceTool, c: Vector3, h: float, col: Color, pair: bool, deep: float) -> void:
	var heads := [Vector3.ZERO] if not pair else [Vector3(-h * 0.22, 0, 0), Vector3(h * 0.26, h * 0.06, 0)]
	for p: Vector3 in heads:
		P.into(st, Transform3D(Basis(Vector3.BACK, 0.42), c + p), func(t: SurfaceTool):
			P.blob(t, Vector3(0, -h * 0.11, 0), Vector3(h * 0.17, h * 0.11, deep), col, 0.0, 0.0, Color(-1, 0, 0), 7))
		P.sb(st, c + p + Vector3(h * 0.145, h * 0.42, 0), Vector3(h * 0.05, h * 0.84, deep * 1.1), 0.006, col, Basis(), 1)
	if pair:
		var a: Vector3 = heads[0] + Vector3(h * 0.145, h * 0.79, 0)
		var b: Vector3 = heads[1] + Vector3(h * 0.145, h * 0.79, 0)
		P.sb(st, c + (a + b) * 0.5, Vector3(a.distance_to(b) + h * 0.05, h * 0.13, deep * 1.15), 0.008, col, Basis(Vector3.BACK, (b - a).angle_to(Vector3.RIGHT)), 1)
	else:
		CP._tube(st, [c + Vector3(h * 0.16, h * 0.83, 0), c + Vector3(h * 0.26, h * 0.66, 0), c + Vector3(h * 0.4, h * 0.52, 0), c + Vector3(h * 0.36, h * 0.28, 0)],
				[h * 0.05, h * 0.055, h * 0.04, h * 0.008], col, 8)


# Where the six framed records hang, up on the back wall behind the counter: [middle, metal].
static func _discs_at() -> Array:
	var out := []
	var plat := Color(0.82, 0.86, 0.92)
	var silver := Color(0.72, 0.73, 0.75)
	var metals := [GOLD, plat, GOLD, silver, GOLD, plat]
	for i in 6:
		out.append([Vector3(0.34 + (i % 3) * 0.78, 2.2 + (i / 3) * 0.84, -D * 0.5 + T + 0.05), metals[i]])
	return out


static func _discs() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i := 0
	for e: Array in _discs_at():
		var c: Vector3 = (e[0] as Vector3) + Vector3(0, 0.045, 0.004)
		var r := 0.225
		var col: Color = (e[1] as Color).srgb_to_linear()
		col.a = (i % 2) * 0.1 + 0.05
		for v: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(v * 1.06)
			st.set_color(col)
			st.add_vertex(c + Vector3(v.x, v.y, 0) * r * 1.06)
		i += 1
	return st.commit()


# The cloth along the front of the awning (Ted, Dec 1: "more like fabric. It's super thick now"): one thin sheet gathered
# in soft folds, its hem cut in scallops, a braid and a fringe in gold; short returns at both ends.
static func _valance() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color(0.6, 0.085, 0.1)
	var z := D * 0.5 + 1.35 + 0.035
	var hw := W * 0.5 - 0.17
	var n := 192
	var scal := 24.0
	var at := func(i: int, v: float) -> Vector3:
		var t := float(i) / n
		var x := lerpf(-hw, hw, t)
		var s := absf(sin(PI * t * scal))
		var drop := 0.215 + 0.062 * pow(s, 0.65)
		var fold := (sin(x * 17.0) * 0.5 + sin(x * 7.3 + 1.0) * 0.35) * 0.042 * v + 0.02 * v
		return Vector3(x, 3.19 - drop * v, z + fold)
	var bands := [[0.0, 0.04, GOLD], [0.04, 0.78, red], [0.78, 0.85, GOLD], [0.85, 0.94, red], [0.94, 1.0, GOLD.darkened(0.1)]]
	for i in n:
		for e: Array in bands:
			var cuts := 2 if e[1] - e[0] > 0.5 else 1
			for j in cuts:
				var v0 := lerpf(e[0], e[1], float(j) / cuts)
				var v1 := lerpf(e[0], e[1], float(j + 1) / cuts)
				var tone: Color = e[2]
				if e[0] > 0.9 and i % 2 == 0:
					tone = tone.darkened(0.25)
				for p: Array in [[i, v0], [i + 1, v0], [i + 1, v1], [i, v0], [i + 1, v1], [i, v1]]:
					var px := lerpf(-hw, hw, float(p[0]) / n)
					var c := tone.darkened(0.26 * (0.5 - 0.5 * sin(px * 17.0)) * float(p[1])).srgb_to_linear()
					c.a = p[1]
					st.set_color(c)
					st.add_vertex(at.call(p[0], p[1]))
	for sx: float in [-1.0, 1.0]:   # (the ends: a tapering piece down the awning's edge)
		var m := 10
		for i in m:
			var zz := func(k2: int) -> float: return lerpf(D * 0.5 + 0.1, z, float(k2) / m)
			var yy := func(k2: int) -> float: return lerpf(3.57, 3.19, float(k2) / m)
			var dr := func(k2: int) -> float: return lerpf(0.16, 0.24, float(k2) / m) + 0.03 * absf(sin(PI * k2 / m * 3.0))
			var xx := func(k2: int, v: float) -> float: return sx * (hw + 0.012 + 0.008 * v * sin(k2 * 1.9))
			for e: Array in [[0.0, 0.8, red], [0.8, 0.88, GOLD], [0.88, 1.0, red]]:
				for p: Array in [[i, e[0]], [i + 1, e[0]], [i + 1, e[1]], [i, e[0]], [i + 1, e[1]], [i, e[1]]]:
					var c := (e[2] as Color).srgb_to_linear()
					c.a = 0.0
					st.set_color(c)
					st.add_vertex(Vector3(xx.call(p[0], p[1]), yy.call(p[0]) - dr.call(p[0]) * float(p[1]), zz.call(p[0])))
	st.index()
	st.generate_normals()
	return st.commit()
