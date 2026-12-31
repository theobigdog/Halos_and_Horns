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
const BK = preload("res://scripts/bakery_kitchen.gd")   # (its tube_caps)
const RM = preload("res://scripts/refined_models.gd")
const DK = preload("res://scripts/door_kit.gd")
const HK = preload("res://scripts/house_kit.gd")
const SR = preload("res://scripts/shop_roofs.gd")
const AwningPiano = preload("res://scripts/awning_piano.gd")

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
# The roof (Dec 14: each shop a roof of its own): a sawtooth of SAW_N slated teeth behind the stepped front, each
# slope rising toward the back and dropping down a glazed face that looks back (a north light, as over a workshop).
# The flat slab under them stays as the room's ceiling. First guesses: each tooth rises SAW_RISE.
const SAW_N := 3
const SAW_Y0 := H + 0.12     # a slope's top surface at its foot
const SAW_RISE := 1.3
const SAW_OH := 0.2
const SAW_TH := 0.12
const SAW_COL := [Color("#4a4d55"), Color("#3a4048"), Color("#575069"), Color("#4d5a50")]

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
			// (Dec 14: the joints are filtered round their true width. They used to widen by a pixel's width with
			// distance, so past ~15 m most of a wall was drawn in the pale mortar and dark brick went grey-pink: the
			// laundromat, computer shop, halo café, pawn shop, bakery, townhouse and corner shop. Up close it is the
			// same; far off the joints average out to their real share of the wall, about a sixth.)
			float jw = max(px, 0.003);
			float face = smoothstep(0.006 - jw * 0.5, 0.006 + jw * 0.5, d);
			face = mix(face, 0.84, smoothstep(0.03, 0.08, px));   // (past a brick's height a pixel: the joints' share)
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
			int na = an.x > an.y + 0.002 && an.x > an.z + 0.002 ? 0 : (an.y > an.z + 0.002 ? 1 : 2);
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
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	if (detail) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		vec3 bent = abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px));
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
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
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/kitchen_light.gd").into(SHADER))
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
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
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
	b.ab(BRICKW, Vector3(-hw, H + 0.05, hd - T), Vector3(hw, H + 0.55, hd), wall)
	b.ab(PAINT, Vector3(-hw - 0.06, H + 0.55, hd - T - 0.06), Vector3(hw + 0.06, H + 0.67, hd + 0.06), trim)
	_saw(b, look, wall)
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
	# the awning: the keys are dress()'s; this is what they lie on, and what you land on (as high as the white ones' tops)
	var out := AWNING_OUT
	var hi := AWNING_HI
	var lo := AWNING_LO
	var slope := Vector3(0, lo - hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	var bas := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
	b.box(HB.TRIM, Vector3(0, (hi + lo) * 0.5, hd + out * 0.5), Vector3(W - 0.3, 0.05, slope.length()), EBONY, false, bas)
	var thick := 0.025 + AWNING_LIFT + AwningPiano.TOP
	b.cbox(Vector3(0, (hi + lo) * 0.5, hd + out * 0.5) + nrm * (thick * 0.5 - 0.025), Vector3(W - 0.3, thick, slope.length()), bas)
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
	# the DJ booth (dress() draws it): its desk (and a hand's breadth over the desk for what stands on it), and a column
	# for each speaker on its tripod (you step over the legs). (Sara, Dec 13: "so an angel or demon can fit behind": the
	# booth stands 1.0 m clear of the slats now, 0.92 under the neon, reached from the stage's open right-hand side.)
	var dj_back := DJ_AT.z - DJ_SIZE.z * 0.5
	var dj_front := DJ_AT.z + DJ_SIZE.z * 0.5
	b.cbox(Vector3(DJ_AT.x, STAGE + (DJ_SIZE.y + 0.12) * 0.5, (dj_back + dj_front) * 0.5), Vector3(DJ_SIZE.x + 0.06, DJ_SIZE.y + 0.12, dj_front - dj_back))
	for e: Array in DJ_STANDS:
		b.cbox((e[0] as Vector3) + Vector3(0, 0.89, 0), Vector3(0.3, 1.78, 0.3))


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
const AMPS := [[Vector3(-4.3, STAGE, -3.55), 0.32, Vector3(0.78, 1.03, 0.38)], [Vector3(-4.85, STAGE, -2.85), 0.38, Vector3(0.62, 0.5, 0.27)]]
# The neon over the stage, in its frame on chains, and the OPEN sign hung in the right-hand window.
const NEON_AT := Vector3(-2.85, 2.8, -4.1)   # (raised 25 cm, Dec 9, to clear the DJ booth under it)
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

# The sawtooth's teeth, front to back: [z at the foot, z at the top].
static func saw_teeth() -> Array:
	var z0 := D * 0.5 - T
	var ln := (z0 + D * 0.5) / SAW_N
	var out := []
	for i in SAW_N:
		out.append([z0 - i * ln, z0 - (i + 1) * ln])
	return out


# Each tooth: the slated slope (its first one starting inside the front parapet), the side walls carried up under it,
# the glazed face under its top edge (a pane to bump into; the glass and its bars are dress()'s). Behind the last
# tooth's glass the back wall comes up to its sill.
static func _saw(b, look: int, wall: Color) -> void:
	var hw := W * 0.5
	var x0 := -hw - SAW_OH
	var x1 := hw + SAW_OH
	var yt := SAW_Y0 + SAW_RISE
	var teeth := saw_teeth()
	for i in teeth.size():
		var zf: float = teeth[i][0] + (0.06 if i == 0 else 0.0)
		var zb: float = teeth[i][1]
		HK.prism(b, HK.SLATE, [Vector3(x0, SAW_Y0, zf), Vector3(x1, SAW_Y0, zf), Vector3(x1, yt, zb), Vector3(x0, yt, zb)], SAW_TH, SAW_COL[look])
		var zi: float = teeth[i][0]
		for side: String in ["left", "right"]:
			SR.infill(b, BRICKW, side, W, D, [Vector2(zi, H), Vector2(zb, H), Vector2(zb, yt - 0.06), Vector2(zi, SAW_Y0 - 0.06)], T, wall)
		var g0 := SAW_Y0 if i < teeth.size() - 1 else H + 0.3
		b.cbox(Vector3(0.0, (g0 + yt - 0.14) * 0.5, zb + 0.06), Vector3(W - T * 2.0, yt - 0.14 - g0, 0.05))
	b.ab(BRICKW, Vector3(-hw + T, H, -D * 0.5), Vector3(hw - T, H + 0.3, -D * 0.5 + T), wall)


# The north lights' glass and bars, under each tooth's top edge, looking back.
static func _north_lights(k: Dictionary) -> void:
	var hw := W * 0.5
	var yt := SAW_Y0 + SAW_RISE
	var teeth := saw_teeth()
	var bar := Color(0.16, 0.17, 0.18)
	for i in teeth.size():
		var zb: float = teeth[i][1] + 0.06
		var g0 := SAW_Y0 if i < teeth.size() - 1 else H + 0.3
		var g1 := yt - 0.14
		P.hbox(_s(k, "kglass"), Vector3(0.0, (g0 + g1) * 0.5, zb), Vector3(W - T * 2.0, g1 - g0, 0.012), Color.WHITE)
		P.hbox(_s(k, "iron"), Vector3(0.0, g0 + 0.03, zb - 0.01), Vector3(W - T * 2.0, 0.06, 0.06), bar)
		P.hbox(_s(k, "iron"), Vector3(0.0, g1 - 0.03, zb - 0.012), Vector3(W - T * 2.0 + 0.004, 0.06, 0.064), bar)
		for j in 11:
			var x := lerpf(-hw + T + 0.03, hw - T - 0.03, j / 10.0)
			P.hbox(_s(k, "iron"), Vector3(x, (g0 + g1) * 0.5, zb - 0.016), Vector3(0.045, g1 - g0 - 0.12, 0.05), bar)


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
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("void vertex() { lp = VERTEX; ln = NORMAL; }", DOOR_PAINT_VERTEX))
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
		_north_lights(k)
		var q := {}
		_stave(q)
		_lamps(q)
		_neon(q)
		_open_sign(q)
		_records(q)
		_amps(q)
		_hardware(q)
		_glazing(q)
		_dj_booth(q)
		var mesh := ArrayMesh.new()
		var glass := ArrayMesh.new()
		for m: String in k:
			var st: SurfaceTool = k[m]
			st.generate_normals()
			st.index()
			var into := glass if m == "kglass" else mesh
			st.commit(into)
			into.surface_set_material(into.get_surface_count() - 1, _mat(m))
			into.surface_set_name(into.get_surface_count() - 1, str(m))
		for m: String in q:
			var st: SurfaceTool = q[m]
			st.index()
			var into := glass if m == "glass" else mesh
			st.commit(into)
			into.surface_set_material(into.get_surface_count() - 1, _mat(m))
			into.surface_set_name(into.get_surface_count() - 1, str(m))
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
	root.add_child(AwningPiano.make(_awning_at(), W - 0.36, Vector2(AWNING_OUT, AWNING_HI - AWNING_LO).length(), IVORY, EBONY))
	for at: Vector3 in [Vector3(-2.6, 3.0, 0.0), Vector3(3.7, 3.0, 0.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.64)
		l.light_energy = 0.8
		l.omni_range = 5.0
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)
	# the DJ booth's two small coloured lights: orange on its front, blue on the slats behind it (dim, no specular, no fog)
	for e: Array in [[DJ_AT + Vector3(0, 1.45, 0.95), Color(1.0, 0.55, 0.25), 0.3, 2.4], [DJ_AT + Vector3(0, 1.3, -0.56), Color(0.4, 0.55, 1.0), 0.45, 1.8]]:
		var dl := OmniLight3D.new()
		dl.name = "DJLight"
		dl.light_color = e[1]
		dl.light_energy = e[2]
		dl.omni_range = e[3]
		dl.light_specular = 0.0
		dl.light_volumetric_fog_energy = 0.0
		dl.position = e[0]
		root.add_child(dl)
	root.add_child(_squirrel_node())   # (the DJ squirrel figurine on the booth: his own nodes, he moves now and then)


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
		P.lathe(st, [[0.056, h - 0.38, col], [0.06, h - 0.25], [0.078, h - 0.12], [0.115, h - 0.05], [0.12, h - 0.035], [0.0, h - 0.035]], c, 18)   # (its top closed: it showed past the pad, Dec 9 sweep)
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
		MSP.lathe(_q(q, "enamel"), xf, [[0.222, -0.787], [0.198, -0.785], [0.153, -0.765], [0.108, -0.736], [0.073, -0.696], [0.049, -0.65], [0.036, -0.6], [0.027, -0.565], [0.022, -0.555], [0.028, -0.53]], Color(0.95, 0.92, 0.82), 22)   # (from the brass's own rim back up to its own top: the two were open shells, Dec 9 sweep)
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
	var path := [c + Vector2(0.068, 0.02) * s, c + Vector2(0.068, 0.34) * s, c + Vector2(0.068, 0.37) * s]   # (a point just under the corner: with the long stem alone its ring there lay flat and the tube folded)
	if flag:
		for i in range(1, 9):
			path.append(c + MSP._bez(Vector2(0.068, 0.37), Vector2(0.14, 0.37), Vector2(0.2, 0.26), Vector2(0.16, 0.13), i / 8.0) * s)   # (the flag leaves the stem level: turned straight back down, the tube folded through itself, Dec 9 sweep)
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
	for p: Vector3 in [sxf * Vector3(-0.22, 0, 0.38), sxf * Vector3(0.1, 0, 0.55), cxf * Vector3(0.25, 0, 0.6), cxf * Vector3(-0.3, 0, 0.32)]:
		path.append(Vector3(p.x, fy, p.z))
	path += [cxf * Vector3(-0.22, 0.2, 0.26), cxf * Vector3(-0.22, 0.44, 0.225), cxf * Vector3(-0.22, 0.44, 0.18)]   # (its last bend not tighter than the lead is thick: it folded through itself, Dec 9 sweep)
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
# (The keys go down and light up as somebody runs along them, and play: awning_piano.gd. The felt is here.)
const AWNING_HI := 3.62
const AWNING_LO := 3.2
const AWNING_OUT := 1.35
const AWNING_LIFT := 0.028   # the keyboard over the board it lies on, from the board's middle


static func _awning_at() -> Transform3D:
	var bas := Basis(Vector3.RIGHT, atan2(AWNING_HI - AWNING_LO, AWNING_OUT))
	return Transform3D(bas, Vector3(0, AWNING_HI, D * 0.5) + bas.y * AWNING_LIFT)


static func _awning(k: Dictionary) -> void:
	var at := _awning_at()
	P.sb(_s(k, "paint"), at * Vector3(0, 0.03, 0.035), Vector3(W - 0.34, 0.07, 0.06), 0.02, Color(0.62, 0.08, 0.1), at.basis, 2)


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
	BK.tube_caps(st, line, r[0], GOLD, 10, 1)   # (both ends capped: they stood open, Dec 9 sweep)
	BK.tube_caps(st, line, r[-1], GOLD, 10, 2)
	P.blob(st, (line[-1] as Vector3) - Vector3(0, 0.045, 0) * s, Vector3(0.05, 0.045, 0.034) * s, GOLD, 0.0, 0.0, Color(-1, 0, 0), 7)
	# a note either side of it, on the same stone
	for sx: float in [-1.0, 1.0]:
		_note(st, c + Vector3(sx * 0.92, -0.2, 0), 0.62 * s, GOLD, sx > 0.0, 0.034)
	for p: Vector3 in [Vector3(0, 0.3, -0.06), Vector3(0.03, -0.3, -0.06)]:
		CP._tube(st, [c + p, c + p + Vector3(0, 0, -0.07)], [0.014, 0.014], GOLD.darkened(0.3), 6)
		BK.tube_caps(st, [c + p, c + p + Vector3(0, 0, -0.07)], 0.014, GOLD.darkened(0.3), 6, 1)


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
		var flag := [c + Vector3(h * 0.16, h * 0.83, 0), c + Vector3(h * 0.26, h * 0.66, 0), c + Vector3(h * 0.4, h * 0.52, 0), c + Vector3(h * 0.36, h * 0.28, 0)]
		BK.tube_caps(st, flag, h * 0.05, col, 8, 1)
		BK.tube_caps(st, flag, h * 0.008, col, 8, 2)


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
	st.generate_normals()
	st.index()
	return st.commit()


# ---------------------------------------------------------------- the DJ booth

# A DJ booth on the stage under the neon, its front to the room: a flight-case desk (black tolex, aluminium angle on
# every edge, ball corners, a Dutch-orange bumper along the front, an orange pinstripe and an orange light under the
# lip), two turntables with a mixer between them, headphones, a laptop on its stand, a monitor speaker on a tripod
# either side, and the leads between them. Its mascot is a cartoon squirrel in glasses and headphones: painted in a
# badge on the front, and as a figurine on the desk, under "DJ Sqrltail" in orange neon. Tulips in a pot, a pair of
# little clogs, a flag sticker on a speaker and on the laptop. The platters (and the slipmat on the right-hand deck,
# whose record is a single) and the level meters move in MSP.DJ_SHADER, on TIME only.
const DJ_AT := Vector3(-2.75, STAGE, -2.8)   # the middle of the desk's footprint, on the stage boards (front: +z)
const DJ_SIZE := Vector3(2.0, 1.0, 0.7)
const DJ_STANDS := [[Vector3(-4.15, STAGE, -2.1), 0.35], [Vector3(-1.4, STAGE, -2.1), -0.05]]   # [foot, turned]
const DJ_SPEAKER_Y := 1.32   # the speakers' feet above the stage
const ORANGE := Color("#ff6a13")
const DJ_TOP := 1.004        # the desk's mat, above the stage
const DJ_FIGURE := Transform3D(Basis(Vector3.UP, 0.3), DJ_AT + Vector3(-0.83, DJ_TOP, 0.02))   # the figurine's foot (building space)
const DJ_FIGURE_K := 1.15     # ...and its size


static func _dj_booth(q: Dictionary) -> void:
	var xf := Transform3D(Basis(), DJ_AT)
	var s := DJ_SIZE - Vector3.ONE * 0.01
	var tolex := Color(0.06, 0.06, 0.065, 0.25)
	var alu := Color(0.74, 0.75, 0.77)
	var mid := xf * Transform3D(Basis(), Vector3(0, s.y * 0.5 + 0.005, 0))
	MSP.box(_q(q, "amp"), mid, s, tolex, [Vector3.DOWN])
	# aluminium angle along every edge (stopping short of the corners), a ball corner on each
	var h := s * 0.5
	var t := 0.024
	for i in 3:
		var i1 := (i + 1) % 3
		var i2 := (i + 2) % 3
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				var c := Vector3.ZERO
				c[i1] = h[i1] * a
				c[i2] = h[i2] * b
				var sz := Vector3.ONE * t
				sz[i] = s[i] - 0.05
				MSP.box(_q(q, "satin"), mid * Transform3D(Basis(), c), sz, alu)
	for c: Vector3 in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(-1, 1, 1), Vector3(1, 1, 1)]:
		MSP.sphere(_q(q, "chrome"), mid * (c * h), Vector3.ONE * 0.021, alu.lightened(0.1), 4, 8)
	# a recessed handle in each end
	for sx: float in [-1.0, 1.0]:
		var hx := xf * Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * (h.x + 0.005), 0.72, 0))
		MSP.box(_q(q, "satin"), hx * Transform3D(Basis(), Vector3(0, 0, 0.002)), Vector3(0.22, 0.1, 0.004), alu.darkened(0.15))
		var grip := [hx * Vector3(-0.07, 0.015, 0.003)]
		for g: Vector2 in [Vector2(-0.07, 0.009), Vector2(-0.0665, 0.0165), Vector2(-0.059, 0.021), Vector2(0.059, 0.021), Vector2(0.0665, 0.0165), Vector2(0.07, 0.009), Vector2(0.07, 0.003)]:
			grip.append(hx * Vector3(g.x, 0.015, g.y))
		MSP.tube(_q(q, "chrome"), grip, 0.006, alu, 8, false, true)
	# the desk's rubber mat, the orange bumper along its front, the light under the lip, the kick strip
	MSP.box(_q(q, "rubber"), xf * Transform3D(Basis(), Vector3(0, DJ_TOP - 0.002, -0.01)), Vector3(1.9, 0.004, 0.6), Color(0.09, 0.09, 0.1))
	MSP.tube(_q(q, "enamel"), [xf * Vector3(-0.955, DJ_TOP + 0.017, 0.336), xf * Vector3(0.955, DJ_TOP + 0.017, 0.336)], 0.014, ORANGE, 12, false, true)
	MSP.box(_q(q, "neon_orange"), xf * Transform3D(Basis(), Vector3(0, 0.955, h.z + 0.004)), Vector3(1.82, 0.007, 0.004), Color.WHITE)
	MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(0, 0.045, h.z + 0.004)), Vector3(1.9, 0.05, 0.004), alu)
	# the front: an orange pinstripe round it, the mascot's badge, the name in neon
	var face := xf * Transform3D(Basis(), Vector3(0, 0, h.z))
	MSP.frame(_q(q, "enamel"), face * Transform3D(Basis(), Vector3(0, 0.49, 0)), Vector2(1.86, 0.84), 0.014, 0.0005, 0.0025, ORANGE)
	_dj_badge(q, face * Transform3D(Basis(), Vector3(0, 0.385, 0)))
	_dj_name(q, face * Transform3D(Basis(), Vector3(0, 0.76, 0)), 0.12)
	# what stands on the desk (the decks and mixer turned to face the DJ, behind the booth)
	var back := Basis(Vector3.UP, PI)
	_dj_deck(q, xf * Transform3D(back, Vector3(-0.44, DJ_TOP, -0.12)), 0.1505, Color("#ff7a1a"), 0.25)
	_dj_deck(q, xf * Transform3D(back, Vector3(0.44, DJ_TOP, -0.12)), 0.0875, Color("#1d4f9c"), 0.5)
	_dj_mixer(q, xf * Transform3D(back, Vector3(0, DJ_TOP, -0.12)))
	_dj_phones(q, xf * Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.0, DJ_TOP, 0.2)), xf * Vector3(-0.11, DJ_TOP + 0.055, 0.0605))
	_dj_laptop(q, xf * Transform3D(Basis(), Vector3(0.83, DJ_TOP, -0.13)), xf * Vector3(0.162, DJ_TOP + 0.05, -0.2))
	_dj_plinth(q, DJ_FIGURE)   # (the squirrel himself is DJSquirrel: dress() adds him, in parts that move)
	_dj_tulips(q, xf * Transform3D(Basis(), Vector3(0.84, DJ_TOP, 0.22)))
	_dj_clogs(q, xf * Transform3D(Basis(Vector3.UP, -0.35), Vector3(-0.6, DJ_TOP, 0.25)))
	for i in DJ_STANDS.size():
		_dj_stand(q, DJ_STANDS[i][0], DJ_STANDS[i][1], i == 0)
	_dj_leads(q)


# A flat, painted shape on a face (xf: x right, y up, z out), `layer` steps of 1.1 mm out from it.
static func _decal(st: SurfaceTool, xf: Transform3D, poly: PackedVector2Array, layer: int, col: Color) -> void:
	var z := 0.0008 + layer * 0.0011
	MSP.prism(st, xf, poly, z - 0.0009, z, col, false, true)


# A flat ring (from r0 to r1 round c) on a face, as _decal.
static func _decal_ring(st: SurfaceTool, xf: Transform3D, c: Vector2, r0: float, r1: float, layer: int, col: Color, n := 24) -> void:
	var z1 := 0.0008 + layer * 0.0011
	var z0 := z1 - 0.0009
	var nz := xf.basis * Vector3.BACK
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var p := [c + d0 * r0, c + d0 * r1, c + d1 * r1, c + d1 * r0]
		var w := func(v: Vector2, z: float) -> Vector3: return xf * Vector3(v.x, v.y, z)
		MSP.quad(st, w.call(p[0], z1), w.call(p[1], z1), w.call(p[2], z1), w.call(p[3], z1), nz, col)
		var o := (d0 + d1).normalized()
		MSP.quad(st, w.call(p[1], z0), w.call(p[2], z0), w.call(p[2], z1), w.call(p[1], z1), xf.basis * Vector3(o.x, o.y, 0), col)
		MSP.quad(st, w.call(p[0], z0), w.call(p[3], z0), w.call(p[3], z1), w.call(p[0], z1), xf.basis * Vector3(-o.x, -o.y, 0), col)


# Unit shapes moved into place: scaled by k, then put at `off`.
static func _sc(poly: PackedVector2Array, k: float, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in poly:
		out.append(p * k + off)
	return out


# The mascot on the booth's front, painted in a badge like a record (xf: the badge's middle on the face): a cartoon
# squirrel in an orange shirt, round glasses and big headphones, his tail curling up behind him and one paw holding a
# record up high. Drawn in units of his head's radius (U metres), the head's middle HC above the badge's.
static func _dj_badge(q: Dictionary, xf: Transform3D) -> void:
	var U := 0.075
	var R := 3.45
	var HC := Vector2(0.0, 0.55)
	var st := _q(q, "paint")
	var fur := Color(0.64, 0.33, 0.15)
	var fur_d := Color(0.36, 0.17, 0.07)
	var cream := Color(0.98, 0.9, 0.74)
	var ink := Color(0.06, 0.045, 0.04)
	var cup := Color(0.16, 0.16, 0.18)
	var rim_col := Color(0.1, 0.07, 0.06)
	var at := func(poly: PackedVector2Array) -> PackedVector2Array: return _sc(poly, U, Vector2.ZERO)
	var zl := func(layer: int) -> float: return 0.0008 + layer * 0.0011
	# the record he is painted on: black, two grooves, the orange rim
	_decal(st, xf, at.call(MSP.ellipse(Vector2.ZERO, R, R, 0.0, 40)), 0, Color(0.05, 0.05, 0.055))
	for r: float in [2.75, 3.1]:
		_decal_ring(st, xf, Vector2.ZERO, (r - 0.03) * U, (r + 0.03) * U, 1, Color(0.2, 0.2, 0.22), 32)
	_decal_ring(st, xf, Vector2.ZERO, R * U, (R + 0.28) * U, 1, ORANGE, 40)
	# his tail, curling up behind him on the right, paler along its curl
	var tail := [Vector2(0.9, -2.4), Vector2(1.75, -1.75), Vector2(2.3, -0.6), Vector2(2.25, 0.7), Vector2(1.8, 1.75), Vector2(1.15, 2.25), Vector2(0.7, 2.0), Vector2(0.85, 1.55)]
	var tw := [1.0, 1.35, 1.55, 1.5, 1.25, 0.95, 0.7, 0.45]
	var tp := []
	var tws := []
	var tws2 := []
	for i in tail.size():
		tp.append((tail[i] as Vector2) * U)
		tws.append(float(tw[i]) * U)
		tws2.append(float(tw[i]) * U * 0.45)
	MSP.stroke(st, xf, tp, tws, zl.call(2) - 0.0009, zl.call(2), Color(0.72, 0.38, 0.17), 4)
	MSP.stroke(st, xf, tp.slice(3), tws2.slice(3), zl.call(3) - 0.0009, zl.call(3), Color(0.86, 0.55, 0.28), 4)
	# the headphones' band, behind his head and ears
	var band := []
	var bw := []
	for i in 9:
		var a := deg_to_rad(195.0 - 210.0 * i / 8.0)
		band.append((HC + Vector2(cos(a), sin(a)) * 1.13) * U)
		bw.append(0.2 * U)
	MSP.stroke(st, xf, band, bw, zl.call(3) - 0.0009, zl.call(3), cup, 2)
	# the record held up, the arm holding it, the shirt (kept inside the badge)
	_decal(st, xf, at.call(MSP.ellipse(Vector2(-2.25, 0.95), 0.62, 0.62, 0.0, 24)), 3, Color(0.03, 0.03, 0.035))
	_decal(st, xf, at.call(MSP.ellipse(Vector2(-2.25, 0.95), 0.22, 0.22, 0.0, 16)), 4, ORANGE)
	_decal_ring(st, xf, Vector2(-2.25, 0.95) * U, 0.56 * U, 0.62 * U, 4, Color(0.42, 0.42, 0.45), 20)
	MSP.stroke(st, xf, [Vector2(-1.25, -1.6) * U, Vector2(-1.85, -0.95) * U, Vector2(-2.05, -0.1) * U, Vector2(-2.08, 0.35) * U], [0.6 * U, 0.5 * U, 0.44 * U, 0.42 * U], zl.call(5) - 0.0009, zl.call(5), fur, 4)
	_decal(st, xf, at.call(MSP.ellipse(Vector2(-2.05, 0.42), 0.34, 0.38, 0.2, 16)), 6, fur)
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(MSP.ellipse(Vector2(0, -2.45), 1.6, 1.25, 0.0, 28), MSP.ellipse(Vector2.ZERO, R - 0.02, R - 0.02, 0.0, 40)):
		_decal(st, xf, at.call(poly), 4, ORANGE)
	_decal(st, xf, at.call(MSP.ellipse(Vector2(-1.25, -1.62), 0.5, 0.44, 0.5, 16)), 6, ORANGE.darkened(0.08))
	# head, cheeks and ears in one outline; tufts on the ears, their insides
	var head: Array = MSP.merged([_oval(HC + Vector2.ZERO, 1.0, 0.9, 0.0, 28), _oval(HC + Vector2(-0.6, -0.42), 0.56, 0.46), _oval(HC + Vector2(0.6, -0.42), 0.56, 0.46),
			_oval(HC + Vector2(-0.62, 0.82), 0.28, 0.5, 0.35), _oval(HC + Vector2(0.62, 0.82), 0.28, 0.5, -0.35)])
	for poly: PackedVector2Array in head:
		_decal(st, xf, at.call(poly), 6, fur)
	for sx: float in [-1.0, 1.0]:
		var tip := HC + Vector2(sx * 0.62, 0.82) + Vector2(sx * sin(0.35), cos(0.35)) * 0.45
		var tuft := PackedVector2Array([tip + Vector2(-0.14 * sx, -0.16), tip + Vector2(0.06 * sx, 0.5), tip + Vector2(0.1 * sx, 0.12), tip + Vector2(0.3 * sx, 0.38), tip + Vector2(0.2 * sx, -0.12)])
		if sx < 0.0:
			tuft.reverse()
		_decal(st, xf, at.call(tuft), 7, fur_d)
		_decal(st, xf, at.call(_oval(HC + Vector2(sx * 0.6, 0.8), 0.14, 0.3, -sx * 0.35, 14)), 7, Color(0.93, 0.68, 0.58))
	# a cream muzzle and cheeks
	for poly: PackedVector2Array in MSP.merged([_oval(HC + Vector2(0, -0.42), 0.56, 0.4), _oval(HC + Vector2(-0.46, -0.38), 0.36, 0.3), _oval(HC + Vector2(0.46, -0.38), 0.36, 0.3)]):
		_decal(st, xf, at.call(poly), 7, cream)
	# eyes, behind round glasses
	for sx: float in [-1.0, 1.0]:
		_decal(st, xf, at.call(_oval(HC + Vector2(sx * 0.37, 0.1), 0.22, 0.25, 0.0, 16)), 8, Color(0.99, 0.98, 0.95))
		_decal(st, xf, at.call(_oval(HC + Vector2(sx * 0.33, 0.06), 0.11, 0.14, 0.0, 12)), 9, ink)
		_decal(st, xf, at.call(_oval(HC + Vector2(sx * 0.29, 0.12), 0.045, 0.045, 0.0, 8)), 10, Color.WHITE)
		_decal_ring(st, xf, (HC + Vector2(sx * 0.38, 0.1)) * U, 0.27 * U, 0.34 * U, 10, rim_col, 24)
		_decal(st, xf, at.call(MSP.rect(minf(sx * 0.71, sx * 0.97), HC.y + 0.1, maxf(sx * 0.71, sx * 0.97), HC.y + 0.17)), 10, rim_col)
	_decal(st, xf, at.call(MSP.rect(-0.12, HC.y + 0.1, 0.12, HC.y + 0.17)), 10, rim_col)
	# nose, teeth, smile
	_decal(st, xf, at.call(_oval(HC + Vector2(0, -0.18), 0.15, 0.1, 0.0, 14)), 9, Color(0.24, 0.11, 0.08))
	_decal(st, xf, at.call(MSP.rect(-0.105, HC.y - 0.62, -0.01, HC.y - 0.44)), 8, Color.WHITE)
	_decal(st, xf, at.call(MSP.rect(0.01, HC.y - 0.62, 0.105, HC.y - 0.44)), 8, Color.WHITE)
	var smile := []
	var sw := []
	for p: Vector2 in [Vector2(-0.3, -0.36), Vector2(-0.15, -0.47), Vector2(0.0, -0.38), Vector2(0.15, -0.47), Vector2(0.3, -0.36)]:
		smile.append((HC + p) * U)
		sw.append(0.055 * U)
	MSP.stroke(st, xf, smile, sw, zl.call(9) - 0.0009, zl.call(9), Color(0.24, 0.11, 0.08), 3)
	_decal(st, xf, at.call(MSP.rect(-0.025, HC.y - 0.38, 0.025, HC.y - 0.22)), 9, Color(0.24, 0.11, 0.08))
	# the headphones' cups, over where his ears would be, with orange caps
	for sx: float in [-1.0, 1.0]:
		_decal(st, xf, at.call(MSP.rect(sx * 0.95 - 0.06, HC.y + 0.2, sx * 0.95 + 0.06, HC.y + 0.5)), 9, cup)
		_decal(st, xf, at.call(_oval(HC + Vector2(sx * 1.02, -0.05), 0.3, 0.4, 0.0, 20)), 10, cup)
		_decal(st, xf, at.call(_oval(HC + Vector2(sx * 1.05, -0.05), 0.18, 0.26, 0.0, 16)), 11, ORANGE)


# "DJ Sqrltail" in orange neon on the booth's front (xf: the middle of the line's foot; capitals h tall, the small
# letters 0.62 of that, the q's tail 0.3 under the line). Ted, Dec 10: the name is "DJ Sqrltail", exactly so.
const DJ_NAME := "DJ Sqrltail"


static func _dj_name(q: Dictionary, xf: Transform3D, h: float) -> void:
	var text := DJ_NAME
	var gap := 0.2
	var width := 0.0
	for ch in text:
		width += (0.45 if ch == " " else float(_glyph(ch)[0])) + gap
	width -= gap
	var x := -width * 0.5
	for ch in text:
		if ch == " ":
			x += 0.45 + gap
			continue
		var g: Array = _glyph(ch)
		for stroke: Array in g[1]:
			var pts := []
			for p: Vector2 in stroke[0]:
				pts.append(Vector2(x + p.x, p.y) * h)
			_tube_sign(q, "neon_orange", xf, pts, stroke[1], 0.026, 0.0055, -0.003)
		x += float(g[0]) + gap


static func _arc(c: Vector2, rx: float, ry: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


# A neon letter, one unit tall: [its width, [[points, closed], ...]].
static func _glyph(ch: String) -> Array:
	match ch:
		"D": return [0.62, [[[Vector2(0, 0), Vector2(0, 1)] + _arc(Vector2(0.28, 0.5), 0.34, 0.5, 90.0, -90.0, 7), true]]]
		"J": return [0.55, [[[Vector2(0.55, 1)] + _arc(Vector2(0.28, 0.3), 0.27, 0.3, 0.0, -180.0, 6) + [Vector2(0.01, 0.38)], false]]]
		"S": return [0.58, [[_arc(Vector2(0.29, 0.745), 0.28, 0.255, 25.0, 270.0, 8) + _arc(Vector2(0.29, 0.245), 0.29, 0.245, 90.0, -155.0, 8).slice(1), false]]]
		"Q": return [0.66, [[_arc(Vector2(0.33, 0.5), 0.33, 0.5, 0.0, 360.0, 14).slice(1), true], [[Vector2(0.4, 0.24), Vector2(0.7, -0.06)], false]]]
		"U": return [0.6, [[[Vector2(0, 1)] + _arc(Vector2(0.3, 0.3), 0.3, 0.3, 180.0, 360.0, 7) + [Vector2(0.6, 1)], false]]]
		# small letters (x-height 0.62): one bowl and a stem for q and a, the r's arm, a t with a turned-up foot
		"q": return [0.5, [[_arc(Vector2(0.24, 0.31), 0.24, 0.31, 0.0, 360.0, 12).slice(1), true], [[Vector2(0.5, 0.62), Vector2(0.5, -0.22)] + _arc(Vector2(0.6, -0.22), 0.1, 0.08, 180.0, 270.0, 2).slice(1), false]]]
		"r": return [0.36, [[[Vector2(0.0, 0.0), Vector2(0.0, 0.62)], false], [_arc(Vector2(0.22, 0.34), 0.22, 0.24, 180.0, 50.0, 5), false]]]
		"l": return [0.1, [[[Vector2(0.05, 0), Vector2(0.05, 1)], false]]]
		"t": return [0.36, [[[Vector2(0.13, 0.9)] + _arc(Vector2(0.29, 0.14), 0.16, 0.14, 180.0, 300.0, 4), false], [[Vector2(0.0, 0.62), Vector2(0.34, 0.62)], false]]]
		"a": return [0.5, [[_arc(Vector2(0.24, 0.31), 0.24, 0.31, 0.0, 360.0, 12).slice(1), true], [[Vector2(0.5, 0.62), Vector2(0.5, 0.0)], false]]]
		"i": return [0.1, [[[Vector2(0.05, 0), Vector2(0.05, 0.62)], false], [[Vector2(0.05, 0.8), Vector2(0.05, 0.87)], false]]]
		"I": return [0.1, [[[Vector2(0.05, 0), Vector2(0.05, 1)], false]]]
		"R": return [0.58, [[[Vector2(0, 0), Vector2(0, 1)] + _arc(Vector2(0.3, 0.75), 0.26, 0.25, 90.0, -90.0, 6) + [Vector2(0.0, 0.5)], false], [[Vector2(0.24, 0.5), Vector2(0.58, 0)], false]]]
		"E": return [0.52, [[[Vector2(0.52, 1), Vector2(0, 1), Vector2(0, 0), Vector2(0.52, 0)], false], [[Vector2(0, 0.52), Vector2(0.4, 0.52)], false]]]
		"L": return [0.5, [[[Vector2(0, 1), Vector2(0, 0), Vector2(0.5, 0)], false]]]
	return [0.5, []]


# A round, flat-topped thing turned on xf's y (a knob, a foot): radius r, height h.
static func _knob(st: SurfaceTool, xf: Transform3D, r: float, h: float, col: Color, n := 10) -> void:
	MSP.lathe(st, xf, [[0.0, h], [r * 0.82, h], [r, h - r * 0.25], [r, 0.0]], col, n)


# A transform whose y axis is `axis` (for lathes turned along it).
static func _along(at: Vector3, axis: Vector3) -> Transform3D:
	var y := axis.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


# Where a circle of radius r0 round c0 meets one of r1 round c1: the meeting point nearer `near`.
static func _meet(c0: Vector2, r0: float, c1: Vector2, r1: float, near: Vector2) -> Vector2:
	var d := c0.distance_to(c1)
	var a := (r0 * r0 - r1 * r1 + d * d) / (2.0 * d)
	var hh := sqrt(maxf(r0 * r0 - a * a, 0.0))
	var m := c0 + (c1 - c0) * a / d
	var perp := Vector2(-(c1 - c0).y, (c1 - c0).x) / d
	var p1 := m + perp * hh
	var p2 := m - perp * hh
	return p1 if p1.distance_to(near) < p2.distance_to(near) else p2


# A turntable (xf: its middle on the desk, +z its front, toward the DJ): a plinth on four feet, the platter with its
# strobe dots, a slipmat, the record (radius rec; the colour of its label, its design), the tonearm playing it, the
# pitch fader, start/stop and the speed buttons.
static func _dj_deck(q: Dictionary, xf: Transform3D, rec: float, label: Color, design: float) -> void:
	var body := Color(0.13, 0.13, 0.14)
	var alu := Color(0.72, 0.73, 0.75)
	var fh := 0.022
	var ptop := fh + 0.085
	for c: Vector2 in [Vector2(-0.18, -0.13), Vector2(0.18, -0.13), Vector2(-0.18, 0.13), Vector2(0.18, 0.13)]:
		_knob(_q(q, "rubber"), xf * Transform3D(Basis(), Vector3(c.x, 0, c.y)), 0.03, fh + 0.003, Color(0.06, 0.06, 0.065), 12)
	MSP.box(_q(q, "enamel"), xf * Transform3D(Basis(), Vector3(0, fh + 0.0425, 0)), Vector3(0.45, 0.085, 0.355), body)
	# the platter: an aluminium top edge, the strobe band round it, a short skirt under
	var R := 0.166
	var pc := Vector3(-0.045, ptop, 0.0)
	var pxf := xf * Transform3D(Basis(), pc)
	MSP.lathe(_q(q, "satin"), pxf, [[0.0, 0.028], [R - 0.004, 0.028], [R, 0.025]], alu, 28)
	MSP.lathe(_q(q, "dj_strobe"), pxf, [[R, 0.025], [R, 0.006]], Color.WHITE, 28)
	MSP.lathe(_q(q, "black"), pxf, [[R, 0.006], [R - 0.012, 0.002]], Color(0.1, 0.1, 0.1), 28)
	# slipmat and record: unit discs, so UV runs -1..1 over them
	var slip := 0.152
	var sb := Basis(Vector3.RIGHT * slip, Vector3.FORWARD * slip, Vector3.UP * slip)
	MSP.prism(_q(q, "dj_slip"), xf * Transform3D(sb, pc + Vector3(0, 0.028, 0)), MSP.ellipse(Vector2.ZERO, 1.0, 1.0, 0.0, 28), 0.0, 0.003 / slip, Color(ORANGE.r, ORANGE.g, ORANGE.b, design), false, true)
	var rb := Basis(Vector3.RIGHT * rec, Vector3.FORWARD * rec, Vector3.UP * rec)
	MSP.prism(_q(q, "dj_vinyl"), xf * Transform3D(rb, pc + Vector3(0, 0.031, 0)), MSP.ellipse(Vector2.ZERO, 1.0, 1.0, 0.0, 28 if rec > 0.12 else 22), 0.0, 0.0018 / rec, Color(label.r, label.g, label.b, design), false, true)
	var ry := 0.0328
	MSP.lathe(_q(q, "chrome"), pxf, [[0.0, ry + 0.012], [0.0025, ry + 0.0115], [0.0036, ry + 0.009], [0.0036, ry]], alu, 10)
	# the tonearm: base, gimbal post, the arm (a gentle S) from its counterweight to the headshell on the record
	var piv := Vector3(0.165, ptop, -0.105)
	MSP.lathe(_q(q, "satin"), xf * Transform3D(Basis(), piv), [[0.0, 0.012], [0.032, 0.012], [0.036, 0.008], [0.036, 0.0]], alu.darkened(0.1), 20)
	_knob(_q(q, "black"), xf * Transform3D(Basis(), piv + Vector3(0, 0.012, 0)), 0.013, 0.036, Color(0.1, 0.1, 0.11), 12)
	var ya := ptop + 0.052
	var stylus := _meet(Vector2(pc.x, pc.z), rec * 0.66, Vector2(piv.x, piv.z), 0.235, Vector2(pc.x, pc.z + 0.3))
	var top_y := ptop + 0.031 + 0.0018
	var head := Vector3(stylus.x, top_y + 0.017, stylus.y)
	var pa := Vector3(piv.x, ya, piv.z)
	var dir := Vector3(head.x - pa.x, 0, head.z - pa.z).normalized()
	var side := dir.cross(Vector3.UP)
	var join := head - dir * 0.045 + side * 0.012
	var arm := [xf * (pa - dir * 0.05)]
	for i in 9:
		var f := i / 8.0
		var p := pa.lerp(join, f) + side * 0.014 * sin(TAU * f) * (1.0 - f)
		p.y = lerpf(ya, join.y, f * f)
		arm.append(xf * p)
	MSP.tube(_q(q, "chrome"), arm, 0.0042, alu.lightened(0.15), 8, false, true)
	var wxf := _along(xf * (pa - dir * 0.045), xf.basis * -dir)
	MSP.lathe(_q(q, "satin"), wxf, [[0.0, 0.034], [0.015, 0.034], [0.018, 0.03], [0.018, 0.004], [0.015, 0.0], [0.0, 0.0]], alu.darkened(0.25), 14)
	var hs := head - join
	var hz := hs.normalized()
	var hx := Vector3.UP.cross(hz).normalized()
	var hb := Basis(hx, hz.cross(hx), hz)
	MSP.box(_q(q, "black"), xf * Transform3D(hb, (join + head) * 0.5), Vector3(0.017, 0.005, hs.length() + 0.012), Color(0.08, 0.08, 0.085))
	MSP.box(_q(q, "enamel"), xf * Transform3D(hb, head + hz * 0.004 + Vector3(0, -0.009, 0)), Vector3(0.013, 0.012, 0.02), ORANGE)
	MSP.tube(_q(q, "chrome"), [xf * (head + hz * 0.008 + Vector3(0, 0.001, 0)), xf * (head + hz * 0.008 + hx * 0.016 + Vector3(0, 0.006, 0))], 0.0015, alu, 5, false, true)
	# the arm rest, the pitch fader, start/stop and the speed buttons, a little orange light
	_knob(_q(q, "black"), xf * Transform3D(Basis(), Vector3(0.195, ptop, 0.045)), 0.006, 0.05, Color(0.1, 0.1, 0.11), 8)
	MSP.box(_q(q, "black"), xf * Transform3D(Basis(), Vector3(0.185, ptop + 0.0012, 0.075)), Vector3(0.012, 0.0024, 0.11), Color(0.02, 0.02, 0.02))
	MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(0.185, ptop + 0.007, 0.088)), Vector3(0.03, 0.012, 0.016), alu)
	MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(-0.17, ptop + 0.004, 0.15)), Vector3(0.055, 0.008, 0.032), alu)
	for i in 2:
		MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(-0.105 + i * 0.03, ptop + 0.003, 0.155)), Vector3(0.022, 0.006, 0.014), alu.darkened(0.1))
	MSP.sphere(_q(q, "neon_orange"), xf * Vector3(-0.07, ptop + 0.0015, 0.158), Vector3(0.003, 0.003, 0.003), Color.WHITE, 3, 6)


# The mixer between the decks (xf as a deck's): two channels of gain and three-band EQ, master and booth knobs, a
# level meter per channel and two for the master, channel faders, cue buttons lit orange, the crossfader.
static func _dj_mixer(q: Dictionary, xf: Transform3D) -> void:
	var mt := 0.105
	MSP.box(_q(q, "enamel"), xf * Transform3D(Basis(), Vector3(0, mt * 0.5, 0)), Vector3(0.32, mt, 0.36), Color(0.1, 0.1, 0.11))
	MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(0, mt + 0.0015, 0)), Vector3(0.305, 0.003, 0.345), Color(0.26, 0.26, 0.28))
	var pt := mt + 0.003
	var white := Color(0.95, 0.95, 0.92)
	var knobs := []
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.145, -0.11, -0.075, -0.04]:
			knobs.append(Vector3(sx * 0.085, pt, z))
	for z: float in [-0.145, -0.11]:
		knobs.append(Vector3(0, pt, z))
	var i := 0
	for k: Vector3 in knobs:
		var col := Color(0.55, 0.56, 0.58) if i % 4 == 0 and i < 8 else Color(0.08, 0.08, 0.085)
		_knob(_q(q, "black"), xf * Transform3D(Basis(), k), 0.0095, 0.016, col, 8)
		var turn := Basis(Vector3.UP, -1.2 + 0.6 * ((i * 7) % 5))
		MSP.box(_q(q, "enamel"), xf * Transform3D(turn, k + Vector3(0, 0.0163, 0) + turn * Vector3(0, 0, -0.0045)), Vector3(0.0018, 0.0008, 0.0075), white)
		i += 1
	# the meters: one per channel either side of two for the master (UV.y up the meter, away from the DJ)
	for m in 4:
		var x := -0.033 + m * 0.022
		var a := xf * Vector3(x - 0.006, pt + 0.0006, 0.02)
		var b := xf * Vector3(x + 0.006, pt + 0.0006, 0.02)
		var c := xf * Vector3(x + 0.006, pt + 0.0006, -0.075)
		var d := xf * Vector3(x - 0.006, pt + 0.0006, -0.075)
		MSP.quad(_q(q, "dj_led"), a, b, c, d, xf.basis * Vector3.UP, Color(1, 1, 1, m / 8.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	for sx: float in [-1.0, 1.0]:
		MSP.box(_q(q, "black"), xf * Transform3D(Basis(), Vector3(sx * 0.085, pt + 0.0008, 0.06)), Vector3(0.006, 0.0016, 0.1), Color(0.02, 0.02, 0.02))
		MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(sx * 0.085, pt + 0.007, 0.035 if sx < 0.0 else 0.06)), Vector3(0.024, 0.014, 0.012), Color(0.75, 0.75, 0.77))
		MSP.box(_q(q, "neon_orange"), xf * Transform3D(Basis(), Vector3(sx * 0.085, pt + 0.0025, -0.012)), Vector3(0.018, 0.005, 0.012), Color.WHITE)
	MSP.box(_q(q, "black"), xf * Transform3D(Basis(), Vector3(0, pt + 0.0008, 0.148)), Vector3(0.1, 0.0016, 0.006), Color(0.02, 0.02, 0.02))
	MSP.box(_q(q, "satin"), xf * Transform3D(Basis(), Vector3(0.014, pt + 0.007, 0.148)), Vector3(0.014, 0.014, 0.024), Color(0.75, 0.75, 0.77))
	# the headphone socket, round the back (toward the room): where their lead goes in
	MSP.tube(_q(q, "chrome"), _ring(xf * Vector3(0.11, 0.055, -0.1805), 0.007, 10, xf.basis * Vector3.BACK), 0.002, Color(0.8, 0.8, 0.82), 4, true)


# Headphones lying on the desk (xf: between the cups, on the desk), their curly lead to `jack`.
static func _dj_phones(q: Dictionary, xf: Transform3D, jack: Vector3) -> void:
	var blk := Color(0.08, 0.08, 0.085)
	var cr := 0.042
	for sx: float in [-1.0, 1.0]:
		var cxf := _along(xf * Vector3(sx * 0.085, cr, 0), xf.basis * Vector3(sx, 0, 0))
		MSP.lathe(_q(q, "enamel"), cxf, [[0.0, 0.034], [0.03, 0.033], [0.038, 0.027], [0.04, 0.014], [0.038, 0.006], [0.036, 0.004]], blk, 16)
		MSP.lathe(_q(q, "rubber"), cxf, [[0.036, 0.004], [0.039, -0.004], [0.035, -0.012], [0.026, -0.014], [0.017, -0.01], [0.015, -0.002], [0.0, -0.002]], Color(0.05, 0.05, 0.05), 16)
		MSP.lathe(_q(q, "enamel"), cxf, [[0.0, 0.037], [0.021, 0.037], [0.023, 0.0335]], ORANGE, 16)
	var band := []
	var pad := []
	for i in 13:
		var a := PI + PI * i / 12.0
		var p := xf * Vector3(cos(a) * 0.098, cr + 0.004, sin(a) * 0.098 - 0.005)
		band.append(p)
		if i >= 3 and i <= 9:
			pad.append(p)
	MSP.tube(_q(q, "satin"), band, 0.0055, Color(0.5, 0.5, 0.52), 8, false, true)
	MSP.tube(_q(q, "rubber"), pad, 0.011, blk, 10, false, true)
	# the lead: out of the left cup, a coil, then to the mixer
	var start := xf * Vector3(-0.13, 0.012, 0.012)
	var mid := xf * Vector3(-0.21, 0.006, -0.03)
	var lead := [start]
	var s1 := (mid - start).normalized().cross(Vector3.UP).normalized()
	for i in 37:
		var f := i / 36.0
		var a := TAU * 6.0 * f
		lead.append(start.lerp(mid, f) + s1 * cos(a) * 0.006 + Vector3.UP * (0.007 + sin(a) * 0.006))
	lead += [mid.lerp(jack, 0.35) + Vector3(0, 0.01, 0), jack + (jack - mid).normalized() * -0.02 + Vector3(0, 0.0, 0), jack]
	MSP.tube(_q(q, "black"), lead, 0.0018, blk, 4, false, true)


# The laptop on its stand at the right-hand end (xf: the stand's middle on the desk; the DJ at -z): an aluminium
# tray tilted up away from the DJ on crossed legs, the laptop open on it, its screen to the DJ, stickers on the lid.
static func _dj_laptop(q: Dictionary, xf: Transform3D, mixer: Vector3) -> void:
	var alu := Color(0.7, 0.71, 0.73)
	var tray := xf * Transform3D(Basis(Vector3.RIGHT, -0.31), Vector3(0, 0.16, 0))
	MSP.box(_q(q, "satin"), tray, Vector3(0.24, 0.006, 0.25), alu)
	MSP.box(_q(q, "satin"), tray * Transform3D(Basis(), Vector3(0, 0.012, -0.122)), Vector3(0.24, 0.02, 0.006), alu)
	for sx: float in [-1.0, 1.0]:
		var f := tray * Vector3(sx * 0.1, -0.004, -0.11)
		var b := tray * Vector3(sx * 0.1, -0.004, 0.11)
		MSP.tube(_q(q, "satin"), [f, xf * Vector3(sx * 0.1, 0.004, 0.1)], 0.006, alu, 8, false, true)
		MSP.tube(_q(q, "satin"), [b, xf * Vector3(sx * 0.1, 0.004, -0.1)], 0.006, alu, 8, false, true)
		for z: float in [-0.1, 0.1]:
			MSP.sphere(_q(q, "rubber"), xf * Vector3(sx * 0.1, 0.004, z), Vector3(0.008, 0.004, 0.008), Color(0.06, 0.06, 0.06), 3, 8)
	var shell := Color(0.5, 0.51, 0.54)
	var base := tray * Transform3D(Basis(), Vector3(0, 0.011, 0.005))
	MSP.box(_q(q, "satin"), base, Vector3(0.25, 0.016, 0.175), shell)
	MSP.box(_q(q, "black"), base * Transform3D(Basis(), Vector3(0, 0.0085, -0.02)), Vector3(0.22, 0.0015, 0.09), Color(0.06, 0.06, 0.07))
	var lid := base * Transform3D(Basis(Vector3.RIGHT, 0.31 + 0.28), Vector3(0, 0.008, 0.0875)) * Transform3D(Basis(), Vector3(0, 0.088, 0))
	MSP.box(_q(q, "satin"), lid, Vector3(0.25, 0.176, 0.006), shell)
	# its screen (to the DJ) and, on the lid's back (to the room), stickers: the flag, an acorn, a record
	var scr := lid * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.004, -0.0032))
	MSP.quad(_q(q, "dj_screen"), scr * Vector3(-0.112, -0.074, 0), scr * Vector3(0.112, -0.074, 0), scr * Vector3(0.112, 0.074, 0), scr * Vector3(-0.112, 0.074, 0), scr.basis * Vector3.BACK, Color.WHITE,
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var back := lid * Transform3D(Basis(), Vector3(0, 0, 0.003))
	_dj_flag(_q(q, "paint"), back * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.06, 0.035, 0)), Vector2(0.07, 0.046))
	_decal(_q(q, "paint"), back, MSP.ellipse(Vector2(0.065, -0.03), 0.032, 0.032, 0.0, 18), 0, ORANGE)
	_decal(_q(q, "paint"), back, MSP.ellipse(Vector2(0.065, -0.038), 0.013, 0.017, 0.0, 12), 1, Color(0.42, 0.24, 0.1))
	_decal(_q(q, "paint"), back, MSP.ellipse(Vector2(0.065, -0.02), 0.017, 0.008, 0.0, 12), 1, Color(0.26, 0.14, 0.06))
	_decal(_q(q, "paint"), back, MSP.ellipse(Vector2(0.02, 0.05), 0.024, 0.024, 0.0, 16), 0, Color(0.05, 0.05, 0.06))
	_decal(_q(q, "paint"), back, MSP.ellipse(Vector2(0.02, 0.05), 0.009, 0.009, 0.0, 10), 1, Color(0.92, 0.2, 0.25))
	# its lead to the mixer
	var plug := base * Vector3(-0.125, 0.0, 0.03)
	MSP.tube(_q(q, "black"), [plug, plug + Vector3(-0.03, -0.01, 0), (plug + mixer) * 0.5 + Vector3(0, -0.05, 0), mixer + Vector3(0.02, 0, 0), mixer], 0.0022, Color(0.06, 0.06, 0.06), 5, false, true)


# A little flag sticker (xf: its middle on a face): three bands, red, white and blue.
static func _dj_flag(st: SurfaceTool, xf: Transform3D, size: Vector2) -> void:
	var cols := [Color("#ae1c28"), Color("#f4f4f0"), Color("#21468b")]
	for i in 3:
		var y1 := size.y * 0.5 - size.y * i / 3.0
		_decal(st, xf, MSP.rect(-size.x * 0.5, y1 - size.y / 3.0, size.x * 0.5, y1), 0, cols[i])


# An ellipsoid of radii r round xf's origin (xf only turns and moves it).
static func _el(st: SurfaceTool, xf: Transform3D, r: Vector3, col: Color, lat := 6, lon := 10) -> void:
	for i in lat:
		for j in lon:
			var pts := []
			var nrm := []
			for g: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var t := PI * g.x / lat
				var a := TAU * g.y / lon
				var d := Vector3(cos(a) * sin(t), -cos(t), sin(a) * sin(t))
				pts.append(xf * (d * r))
				nrm.append(xf.basis * Vector3(d.x / r.x, d.y / r.y, d.z / r.z).normalized())
			var z := Vector2.ZERO
			if i > 0:
				MSP.tri_n(st, [pts[0], pts[2], pts[3]], [nrm[0], nrm[2], nrm[3]], col, [z, z, z])
			if i < lat - 1:
				MSP.tri_n(st, [pts[0], pts[1], pts[2]], [nrm[0], nrm[1], nrm[2]], col, [z, z, z])


# A tube whose radius changes along it (radii, one a point), its ends rounded off.
static func _taper(st: SurfaceTool, pts: Array, radii: Array, col: Color, sides := 8) -> void:
	var n := pts.size()
	var rings := []
	var tans := []
	var side := Vector3.ZERO
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(side * cos(a) + up * sin(a))
		rings.append(ring)
		tans.append(t)
	var z := Vector2.ZERO
	for i in n - 1:
		var o0: Array = rings[i]
		var o1: Array = rings[i + 1]
		var r0: float = radii[i]
		var r1: float = radii[i + 1]
		for j in sides:
			var j2 := (j + 1) % sides
			var p0: Vector3 = (pts[i] as Vector3) + (o0[j] as Vector3) * r0
			var p1: Vector3 = (pts[i + 1] as Vector3) + (o1[j] as Vector3) * r1
			var p2: Vector3 = (pts[i + 1] as Vector3) + (o1[j2] as Vector3) * r1
			var p3: Vector3 = (pts[i] as Vector3) + (o0[j2] as Vector3) * r0
			MSP.tri_n(st, [p0, p1, p2], [o0[j], o1[j], o1[j2]], col, [z, z, z])
			MSP.tri_n(st, [p0, p2, p3], [o0[j], o1[j2], o0[j2]], col, [z, z, z])
	for e: Array in [[0, -1.0], [n - 1, 1.0]]:
		var i: int = e[0]
		var t: Vector3 = (tans[i] as Vector3) * float(e[1])
		var o: Array = rings[i]
		var r: float = radii[i]
		var c: Vector3 = pts[i]
		var m := c + t * r * 0.45
		var tip := c + t * r * 0.75
		for j in sides:
			var j2 := (j + 1) % sides
			var a0: Vector3 = c + (o[j] as Vector3) * r
			var a1: Vector3 = c + (o[j2] as Vector3) * r
			var b0: Vector3 = m + (o[j] as Vector3) * r * 0.72
			var b1: Vector3 = m + (o[j2] as Vector3) * r * 0.72
			var n0: Vector3 = ((o[j] as Vector3) + t).normalized()
			var n1: Vector3 = ((o[j2] as Vector3) + t).normalized()
			MSP.tri_n(st, [a0, a1, b1], [o[j], o[j2], n1], col, [z, z, z])
			MSP.tri_n(st, [a0, b1, b0], [o[j], n1, n0], col, [z, z, z])
			MSP.tri_n(st, [b0, b1, tip], [n0, n1, t], col, [z, z, z])


# The figurine's round black plinth (xf: its foot; DJ_FIGURE), part of the booth's own mesh: only the squirrel moves.
static func _dj_plinth(q: Dictionary, xf: Transform3D) -> void:
	MSP.lathe(_q(q, "enamel"), xf, [[0.0, 0.024], [0.088, 0.024], [0.094, 0.019], [0.094, 0.0]], Color(0.06, 0.06, 0.065), 24)
	MSP.lathe(_q(q, "enamel"), xf, [[0.0945, 0.0155], [0.0945, 0.0075]], ORANGE, 24)


# Where the figurine's moving parts turn, in his own units (as _dj_figure draws him, before y0 and k): the body on
# its feet, the head on its neck (the right arm, holding a headphone cup to his head, and its sleeve go with it), the
# raised left arm at its shoulder, the tail at its root.
const SQ_PIVOTS := {"body": Vector3(0.0, 0.0, 0.0), "head": Vector3(0.0, 0.18, 0.0), "arm": Vector3(-0.046, 0.165, 0.0), "tail": Vector3(0.0, 0.05, -0.04)}


# The mascot as a figurine on the desk (xf: its foot, facing +z; k its size): a squirrel standing on his hind paws in
# an orange shirt, round glasses, headphones with orange caps, one paw holding a cup to his head, the other punched up
# in the air, ear tufts and a big tail curling up behind him. Drawn into four parts, each its own bucket dictionary
# (parts["body"], ["head"], ["arm"], ["tail"]: see SQ_PIVOTS), so DJSquirrel can move them (RL #26, Dec 18).
static func _dj_figure(parts: Dictionary, xf: Transform3D, k: float) -> void:
	var fur := Color(0.64, 0.33, 0.15)
	var fur_d := Color(0.38, 0.18, 0.08)
	var cream := Color(0.98, 0.9, 0.74)
	var ink := Color(0.04, 0.035, 0.03)
	var frame := Color(0.12, 0.08, 0.06)
	var cupc := Color(0.12, 0.12, 0.13)
	var qb: Dictionary = parts["body"]
	var qh: Dictionary = parts["head"]
	var qa: Dictionary = parts["arm"]
	var qt: Dictionary = parts["tail"]
	var st := _q(qb, "fur")
	var sh := _q(qh, "fur")
	var L := func(v: Vector3) -> Vector3: return xf * (v * k)
	var at := func(v: Vector3) -> Transform3D: return Transform3D(xf.basis, xf * (v * k))
	var atb := func(v: Vector3, b: Basis) -> Transform3D: return Transform3D(xf.basis * b, xf * (v * k))
	var y0 := 0.024 / k
	for sx: float in [-1.0, 1.0]:
		_el(st, at.call(Vector3(sx * 0.034, y0 + 0.012, 0.03)), Vector3(0.024, 0.012, 0.04) * k, fur_d, 5, 10)
		_el(st, at.call(Vector3(sx * 0.034, y0 + 0.045, 0.0)), Vector3(0.032, 0.038, 0.04) * k, fur, 6, 10)
	_el(st, at.call(Vector3(0, y0 + 0.115, 0)), Vector3(0.056, 0.072, 0.049) * k, ORANGE, 7, 12)
	_el(sh, at.call(Vector3(0, y0 + 0.225, 0.006)), Vector3(0.06, 0.055, 0.055) * k, fur, 8, 14)
	for sx: float in [-1.0, 1.0]:
		_el(sh, at.call(Vector3(sx * 0.03, y0 + 0.208, 0.036)), Vector3(0.026, 0.022, 0.022) * k, cream, 5, 9)
	_el(sh, at.call(Vector3(0, y0 + 0.204, 0.043)), Vector3(0.026, 0.02, 0.02) * k, cream, 5, 9)
	_el(_q(qh, "enamel"), at.call(Vector3(0, y0 + 0.216, 0.0625)), Vector3(0.0085, 0.0065, 0.006) * k, Color(0.18, 0.08, 0.07), 4, 8)
	for sx: float in [-1.0, 1.0]:
		MSP.box(_q(qh, "enamel"), at.call(Vector3(sx * 0.0045, y0 + 0.19, 0.0565)), Vector3(0.008, 0.011, 0.003) * k, IVORY)
	MSP.tube(_q(qh, "black"), [L.call(Vector3(-0.012, y0 + 0.199, 0.0585)), L.call(Vector3(0, y0 + 0.196, 0.0615)), L.call(Vector3(0.012, y0 + 0.199, 0.0585))], 0.0012 * k, ink, 4, false, true)
	# eyes and round glasses
	var fwd := (xf.basis * Vector3.BACK).normalized()
	for sx: float in [-1.0, 1.0]:
		_el(_q(qh, "enamel"), at.call(Vector3(sx * 0.022, y0 + 0.236, 0.05)), Vector3(0.009, 0.012, 0.006) * k, ink, 4, 8)
		_el(_q(qh, "enamel"), at.call(Vector3(sx * 0.022 - 0.003, y0 + 0.24, 0.0555)), Vector3(0.0025, 0.0025, 0.0015) * k, Color.WHITE, 3, 6)
		MSP.tube(_q(qh, "enamel"), _ring(L.call(Vector3(sx * 0.023, y0 + 0.236, 0.061)), 0.017 * k, 14, fwd), 0.0022 * k, frame, 5, true)
		MSP.tube(_q(qh, "enamel"), [L.call(Vector3(sx * 0.04, y0 + 0.238, 0.059)), L.call(Vector3(sx * 0.056, y0 + 0.236, 0.035)), L.call(Vector3(sx * 0.062, y0 + 0.232, 0.008))], 0.0016 * k, frame, 4, false, true)
	MSP.tube(_q(qh, "enamel"), [L.call(Vector3(-0.0065, y0 + 0.238, 0.063)), L.call(Vector3(0, y0 + 0.241, 0.066)), L.call(Vector3(0.0065, y0 + 0.238, 0.063))], 0.0018 * k, frame, 4, false, true)
	# ears (tilted out), their insides and tufts
	for sx: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, -sx * 0.32)
		_el(sh, atb.call(Vector3(sx * 0.034, y0 + 0.274, -0.004), tilt), Vector3(0.0145, 0.022, 0.009) * k, fur, 5, 9)
		_el(_q(qh, "paint"), atb.call(Vector3(sx * 0.0345, y0 + 0.273, 0.0035), tilt), Vector3(0.008, 0.014, 0.003) * k, Color(0.93, 0.66, 0.56), 4, 8)
		var tip := Vector3(sx * (0.034 + 0.019 * sin(0.32)), y0 + 0.274 + 0.019 * cos(0.32), -0.004)
		_taper(sh, [L.call(tip), L.call(tip + Vector3(sx * 0.006, 0.02, 0)), L.call(tip + Vector3(sx * 0.014, 0.038, -0.002))], [0.007 * k, 0.004 * k, 0.0008 * k], fur_d, 6)
	# headphones: the band over his head (behind the ears), the cups on the sides of his head
	var band := []
	for i in 11:
		var a := deg_to_rad(8.0 + 164.0 * i / 10.0)
		band.append(L.call(Vector3(cos(a) * 0.068, y0 + 0.225 + sin(a) * 0.068, -0.022)))
	MSP.tube(_q(qh, "enamel"), band, 0.0045 * k, cupc, 6, false, true)
	for sx: float in [-1.0, 1.0]:
		var cx := _along(L.call(Vector3(sx * 0.058, y0 + 0.225, -0.006)), xf.basis * Vector3(sx, 0, 0))
		cx.basis = cx.basis.scaled(Vector3.ONE * k)
		MSP.lathe(_q(qh, "enamel"), cx, [[0.0, 0.024], [0.021, 0.023], [0.026, 0.018], [0.027, 0.006], [0.024, 0.0], [0.0, 0.0]], cupc, 14)
		MSP.lathe(_q(qh, "enamel"), cx, [[0.0, 0.0258], [0.015, 0.0258], [0.016, 0.0232]], ORANGE, 14)
		MSP.tube(_q(qh, "enamel"), [L.call(Vector3(sx * 0.066, y0 + 0.25, -0.012)), L.call(Vector3(sx * 0.068, y0 + 0.27, -0.02))], 0.003 * k, cupc, 5, false, true)
	# arms: the left punched up (a sleeve, the arm, a fist), the right holding a cup to his head. The left sleeve stays
	# on the body and the arm turns in it; the right arm, sleeve and all, goes with the head.
	for e: Array in [[-1.0, [Vector3(-0.048, 0.165, 0.0), Vector3(-0.085, 0.205, 0.02), Vector3(-0.08, 0.275, 0.032)], Vector3(-0.078, 0.29, 0.034)],
			[1.0, [Vector3(0.048, 0.165, 0.0), Vector3(0.095, 0.17, 0.03), Vector3(0.098, 0.22, 0.012)], Vector3(0.092, 0.228, 0.004)]]:
		var sx: float = e[0]
		var arm := []
		for p: Vector3 in e[1]:
			arm.append(L.call(p + Vector3(0, y0, 0)))
		var sa := _q(qa, "fur") if sx < 0.0 else sh
		_el(st if sx < 0.0 else sh, at.call(Vector3(sx * 0.046, y0 + 0.165, 0)), Vector3(0.022, 0.021, 0.021) * k, ORANGE, 5, 10)
		_taper(sa, arm, [0.0145 * k, 0.012 * k, 0.011 * k], fur, 8)
		_el(sa, at.call((e[2] as Vector3) + Vector3(0, y0, 0)), Vector3(0.014, 0.015, 0.013) * k, fur, 5, 9)
	# the tail: up behind him, curling over at the top, a paler tip
	var tail := [Vector3(0, 0.04, -0.03), Vector3(0, 0.06, -0.075), Vector3(0, 0.12, -0.11), Vector3(0, 0.2, -0.118), Vector3(0, 0.28, -0.103), Vector3(0, 0.335, -0.074), Vector3(0, 0.355, -0.04), Vector3(0, 0.343, -0.016)]
	var tr := [0.022, 0.034, 0.044, 0.049, 0.047, 0.04, 0.03, 0.019]
	var tp := []
	var trs := []
	for i in tail.size():
		tp.append(L.call((tail[i] as Vector3) + Vector3(0, y0, 0)))
		trs.append(float(tr[i]) * k)
	_taper(_q(qt, "fur"), tp, trs, Color(0.7, 0.37, 0.16), 12)
	_el(_q(qt, "fur"), at.call(Vector3(0, y0 + 0.347, -0.02)), Vector3(0.027, 0.026, 0.032) * k, Color(0.84, 0.56, 0.3), 5, 10)


# The figurine's parts as meshes (cached), each drawn in the figurine's own space (metres, its foot at the origin).
static func _squirrel_meshes() -> Dictionary:
	if _cache.has("squirrel"):
		return _cache["squirrel"]
	var parts := {"body": {}, "head": {}, "arm": {}, "tail": {}}
	_dj_figure(parts, Transform3D.IDENTITY, DJ_FIGURE_K)
	var out := {}
	for p: String in parts:
		var mesh := ArrayMesh.new()
		for m: String in parts[p]:
			var st: SurfaceTool = parts[p][m]
			st.index()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
			mesh.surface_set_name(mesh.get_surface_count() - 1, str(m))
		out[p] = mesh
	_cache["squirrel"] = out
	return out


# Where part p turns, in the figurine's own space (metres).
static func squirrel_pivot(p: String) -> Vector3:
	return (SQ_PIVOTS[p] as Vector3) * DJ_FIGURE_K + Vector3(0, 0.024, 0)


# The figurine as nodes, standing on his plinth (dress() adds it to the store): DJSquirrel > Body > Head / Arm / Tail,
# each a pivot with its mesh under it, set back so that at rest he is exactly as drawn.
static func _squirrel_node() -> Node3D:
	var meshes := _squirrel_meshes()
	var root := DJSquirrel.new()
	root.name = "DJSquirrel"
	root.transform = DJ_FIGURE
	var made := {}
	for p: String in ["body", "head", "arm", "tail"]:
		var pivot := Node3D.new()
		pivot.name = p.capitalize()
		var at := squirrel_pivot(p)
		var parent: Node3D = root if p == "body" else made["body"]
		pivot.position = at - (Vector3.ZERO if p == "body" else squirrel_pivot("body"))
		parent.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = meshes[p]
		mi.position = -at
		pivot.add_child(mi)
		made[p] = pivot
	var seen := VisibleOnScreenNotifier3D.new()
	seen.name = "Seen"
	seen.aabb = AABB(Vector3(-0.16, -0.02, -0.2), Vector3(0.32, 0.52, 0.34))
	root.add_child(seen)
	return root


# The figurine's little idle animations (RL #26, Ted, Dec 17: "can you make the little squirrel on the DJ table do
# little animations once in a while?"). Every few seconds (GAP, at random) one of ANIMS: grooving to the beat, a fist
# pump, an air scratch, a tail flick, a look round, a couple of hops. Looks only, on each screen's own clock and its
# own RandomNumberGenerator (never the global one): nothing is sent, nothing decided, and screens needn't agree.
# Cheap: idle, a timer; in an animation, a handful of floats and four pivots' transforms a frame; nothing allocated.
# Only while on screen (the "Seen" notifier); off screen he finishes nothing and stands at rest.
# Every number here is a first guess.
class DJSquirrel extends Node3D:
	const ANIMS := ["groove", "pump", "scratch", "flick", "look", "hop"]
	const LENGTH := {"groove": 4.0, "pump": 2.4, "scratch": 2.6, "flick": 1.4, "look": 2.8, "hop": 1.0}
	const GAP := [3.0, 8.0]   # seconds between two animations
	const BEAT := 0.5         # 120 bpm
	var _rng := RandomNumberGenerator.new()
	var _anim := -1
	var _last := -1
	var _t := 0.0
	var _wait := 0.0
	var _body: Node3D
	var _head: Node3D
	var _arm: Node3D
	var _tail: Node3D
	var _body_at := Vector3.ZERO

	func _ready() -> void:
		_body = get_node("Body")
		_head = get_node("Body/Head")
		_arm = get_node("Body/Arm")
		_tail = get_node("Body/Tail")
		_body_at = _body.position
		_rng.seed = 26171 + get_instance_id()
		_wait = _rng.randf_range(1.5, GAP[1])
		set_process(false)
		var seen := get_node_or_null("Seen") as VisibleOnScreenNotifier3D
		if seen != null:
			seen.screen_entered.connect(set_process.bind(true))
			seen.screen_exited.connect(_off_screen)

	func _off_screen() -> void:
		set_process(false)
		if _anim >= 0:
			_anim = -1
			_wait = _rng.randf_range(GAP[0], GAP[1])
			pose("rest", 0.0)

	func _process(delta: float) -> void:
		if _anim < 0:
			_wait -= delta
			if _wait > 0.0:
				return
			var n := _rng.randi_range(0, ANIMS.size() - 2)
			_anim = n if n < _last or _last < 0 else n + 1   # (never the same one twice running)
			_last = _anim
			_t = 0.0
		_t += minf(delta, 0.1)
		var name: String = ANIMS[_anim]
		if _t >= float(LENGTH[name]):
			_anim = -1
			_wait = _rng.randf_range(GAP[0], GAP[1])
			pose("rest", 0.0)
			return
		pose(name, _t)

	# The figurine `t` seconds into animation `name` ("rest": as drawn). Also for preview tools.
	func pose(name: String, t: float) -> void:
		var e := 1.0   # (eases each animation in and out)
		if LENGTH.has(name):
			e = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(float(LENGTH[name]) - 0.35, float(LENGTH[name]), t))
		var b_rot := Vector3.ZERO
		var b_up := 0.0
		var b_squash := 0.0
		var h_rot := Vector3.ZERO
		var a_rot := Vector3.ZERO
		var t_rot := Vector3.ZERO
		var beat := fposmod(t / BEAT, 1.0)
		match name:
			"groove":   # nodding on every beat, bobbing at the knees, the tail swaying over two
				var dip := 0.5 - 0.5 * cos(TAU * beat)
				h_rot.x = 0.2 * dip * e
				b_up = -0.004 * dip * e
				b_squash = 0.03 * dip * e
				b_rot.z = 0.05 * sin(PI * t / BEAT) * e
				t_rot.z = 0.14 * sin(PI * t / BEAT) * e
			"pump":   # four fist pumps, nodding with them
				var p := pow(sin(PI * fposmod(t / 0.6, 1.0)), 2.0)
				a_rot.x = 0.95 * p * e
				h_rot.x = 0.12 * p * e
				b_up = 0.004 * p * e
				t_rot.x = -0.08 * p * e
			"scratch":   # the raised paw comes down in front of him and scratches an imaginary record, head bobbing
				var down := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(float(LENGTH[name]) - 0.5, float(LENGTH[name]) - 0.05, t))
				a_rot.x = 1.45 * down
				a_rot.y = 0.32 * sin(TAU * t * 3.2) * smoothstep(0.4, 0.6, t) * down
				h_rot.x = (0.1 + 0.1 * (0.5 - 0.5 * cos(TAU * t * 3.2))) * down
				b_rot.x = 0.07 * down
			"flick":   # the tail flicks side to side, quick and dying away, lifting a little
				t_rot.z = 0.4 * sin(TAU * t * 2.6) * exp(-2.2 * t) * smoothstep(0.0, 0.08, t)
				t_rot.x = -0.12 * sin(PI * t / float(LENGTH[name]))
			"look":   # a look over at the decks (his body turning with it), a glance at the room, then back
				var y := 0.45 * smoothstep(0.1, 0.55, t) - 0.7 * smoothstep(1.3, 1.7, t) + 0.25 * smoothstep(2.1, 2.6, t)
				b_rot.y = y * 0.55
				h_rot.y = y * 0.45
				h_rot.z = -0.12 * y
			"hop":   # two little hops, squashing as he lands
				var u := fposmod(t / 0.5, 1.0)
				b_up = 0.022 * sin(PI * u) * e
				b_squash = -0.06 * exp(-pow((u - 0.02) / 0.08, 2.0)) * e
				t_rot.x = 0.18 * sin(PI * u) * e
				a_rot.x = 0.25 * sin(PI * u) * e
		_body.position = _body_at + Vector3(0, b_up, 0)
		_body.rotation = b_rot
		_body.scale = Vector3(1.0 - b_squash * 0.5, 1.0 + b_squash * -1.0, 1.0 - b_squash * 0.5) if b_squash != 0.0 else Vector3.ONE
		_head.rotation = h_rot
		_arm.rotation = a_rot
		_tail.rotation = t_rot


# A pot of tulips (xf: the pot's foot): a terracotta pot, earth, five tulips in Dutch colours with their leaves.
static func _dj_tulips(q: Dictionary, xf: Transform3D) -> void:
	MSP.lathe(_q(q, "paint"), xf, [[0.0, 0.075], [0.05, 0.075]], Color(0.24, 0.15, 0.09), 16)
	MSP.lathe(_q(q, "paint"), xf, [[0.05, 0.075], [0.05, 0.086], [0.058, 0.086], [0.059, 0.074], [0.052, 0.071], [0.042, 0.0], [0.0, 0.0]], Color(0.74, 0.4, 0.25), 16)
	var green := Color(0.3, 0.52, 0.2)
	var cols := [Color(0.86, 0.1, 0.12), Color(0.98, 0.8, 0.16), ORANGE, Color(0.95, 0.45, 0.62), Color(0.97, 0.94, 0.88)]
	var spots := [Vector3(0.0, 0.0, 0.0), Vector3(0.022, 0, 0.012), Vector3(-0.02, 0, 0.016), Vector3(0.012, 0, -0.022), Vector3(-0.016, 0, -0.016)]
	var tall := [0.25, 0.21, 0.22, 0.2, 0.19]
	for i in 5:
		var s: Vector3 = spots[i]
		var out := Vector3(s.x, 0, s.z).normalized() if s.length() > 0.001 else Vector3(0.2, 0, 0.3).normalized()
		var lean := 0.25 if i > 0 else 0.05
		var top: Vector3 = s + Vector3(0, float(tall[i]), 0) + out * float(tall[i]) * lean
		MSP.tube(_q(q, "paint"), [xf * (s + Vector3(0, 0.07, 0)), xf * (s.lerp(top, 0.5) + out * 0.004), xf * top], 0.0032, green, 6, false, true)
		# six petals in a cup, three inside three
		var up := (top - s.lerp(top, 0.6)).normalized()
		for p in 6:
			var a := TAU * p / 6.0 + i
			var radial := Vector3(cos(a), 0, sin(a))
			radial = (radial - up * radial.dot(up)).normalized()
			var inner := p % 2 == 1
			var tilt := 0.18 if inner else 0.32
			var py := (up * cos(tilt) + radial * sin(tilt)).normalized()
			var pz := (radial - py * radial.dot(py)).normalized()
			var b := Basis(py.cross(pz), py, pz)
			var c := top + py * 0.022 + radial * (0.007 if inner else 0.01)
			_el(_q(q, "paint"), Transform3D(xf.basis * b, xf * c), Vector3(0.0115 if inner else 0.013, 0.026, 0.0045), cols[i], 3, 6)
	for j in 4:
		var a := TAU * j / 4.0 + 0.4
		var o := Vector3(cos(a), 0, sin(a))
		var py := (Vector3.UP + o * 0.35).normalized()
		var px := o.cross(py).normalized()
		var b := Basis(px, py, px.cross(py))
		var leaf := PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0.04), Vector2(0.013, 0.09), Vector2(0.0, 0.135), Vector2(-0.013, 0.09), Vector2(-0.017, 0.04)])
		MSP.prism(_q(q, "paint"), Transform3D(xf.basis * b, xf * (o * 0.018 + Vector3(0, 0.072, 0))), leaf, -0.001, 0.001, green.darkened(0.08))


# A pair of little Dutch clogs (klompen) on the desk (xf: between them, toes to +z), splayed a touch. RL #26 (Ted,
# Dec 17: the "clogs" need reshaping: they were two yellow lumps with a red ring round each). Each is now one lofted
# wooden shell (_clog): a rounded heel, a hollow foot opening with a red-painted rim and a raw-wood inside, the vamp
# rising over the instep and running down to a pointed, upturned toe, a flat sole. ~395 triangles each (the store is
# at 59,838 of its 60,000 after them).
static func _dj_clogs(q: Dictionary, xf: Transform3D) -> void:
	for sx: float in [-1.0, 1.0]:
		_clog(q, xf * Transform3D(Basis(Vector3.UP, sx * 0.1), Vector3(sx * 0.0245, 0, sx * 0.004)))


const CLOG_LEN := 0.096
const CLOG_W := 0.0185        # half its width at the widest
const CLOG_S := [0.0, 0.035, 0.09, 0.15, 0.23, 0.33, 0.43, 0.52, 0.59, 0.645, 0.72, 0.81, 0.9, 0.96, 1.0]   # stations, heel to toe
const CLOG_OUT := 14          # points round the outside of a station, rim to rim
const CLOG_IN := 4            # ...and down into the foot opening and up again
const CLOG_N := 2.5           # the outside's squareness (a superellipse)


# One clog (xf: the middle of its sole, toe to +z). A loft of stations: each the outside (a superellipse from the
# right rim of the opening, round under the sole, up to the left rim) and then the opening's inside (a U down to the
# insole and back), which closes to nothing where there is no opening; the heel and toe close to a point.
static func _clog(q: Dictionary, xf: Transform3D) -> void:
	var yellow := Color(0.97, 0.79, 0.22)
	var red := Color(0.84, 0.1, 0.09)
	var wood := Color(0.36, 0.22, 0.1)
	var rings := []
	var open := []
	for s: float in CLOG_S:
		var r := _clog_ring(s)
		rings.append(r[0])
		open.append(r[1])
	var ns := rings.size()
	var m: int = (rings[0] as Array).size()
	# normals from the neighbours (across the stations and round each), turned to face out
	var nrm := []
	for i in ns:
		var row := []
		for j in m:
			var dz: Vector3 = (rings[mini(i + 1, ns - 1)] as Array)[j] - (rings[maxi(i - 1, 0)] as Array)[j]
			var dj: Vector3 = (rings[i] as Array)[(j + 1) % m] - (rings[i] as Array)[(j + m - 1) % m]
			var n := dj.cross(dz)
			if n.length() < 1e-9:
				n = Vector3.BACK if i == ns - 1 else (Vector3.FORWARD if i == 0 else Vector3.UP)
			row.append(n.normalized())
		nrm.append(row)
	var mid: int = ns / 2   # (the bottom of the middle station faces down: if not, every normal is the wrong way round)
	var flip := -1.0 if ((nrm[mid] as Array)[CLOG_OUT / 2] as Vector3).y > 0.0 else 1.0
	var z := Vector2.ZERO
	for i in ns - 1:
		for j in m:
			var j1 := (j + 1) % m
			var p := [xf * ((rings[i] as Array)[j] as Vector3), xf * ((rings[i + 1] as Array)[j] as Vector3), xf * ((rings[i + 1] as Array)[j1] as Vector3), xf * ((rings[i] as Array)[j1] as Vector3)]
			var n := []
			for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j1), Vector2i(i, j1)]:
				n.append(xf.basis * (((nrm[e.x] as Array)[e.y] as Vector3) * flip))
			var inside := j >= CLOG_OUT - 1
			var rim: bool = (j == 0 or j == CLOG_OUT - 2) and (open[i] or open[i + 1])
			var st := _q(q, "paint") if inside else _q(q, "enamel")
			var col := wood if inside else (red if rim else yellow)
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = p[tri[0]]
				var b: Vector3 = p[tri[1]]
				var c: Vector3 = p[tri[2]]
				if (b - a).cross(c - a).length() < 1e-10:
					continue   # (where a station closes up)
				MSP.tri_n(st, [a, b, c], [n[tri[0]], n[tri[1]], n[tri[2]]], col, [z, z, z])


# One station of a clog, s from the heel (0) to the toe (1): [its points, whether the opening is there].
static func _clog_ring(s: float) -> Array:
	var zz := (s - 0.5) * CLOG_LEN
	var heel := sqrt(clampf(1.0 - pow((0.13 - minf(s, 0.13)) / 0.13, 2.0), 0.0, 1.0))
	var toe := pow(cos(clampf((s - 0.5) / 0.5, 0.0, 1.0) * PI * 0.5), 0.75)
	var a := CLOG_W * heel * toe * (0.9 + 0.1 * sin(PI * clampf(s / 0.8, 0.0, 1.0)))
	var bot := 0.011 * pow(clampf((s - 0.6) / 0.4, 0.0, 1.0), 2.0)   # the toe turns up
	var rim := 0.0235 + 0.003 * s
	var vamp := 0.033 - 0.02 * smoothstep(0.66, 1.0, s)
	var top := maxf(lerpf(rim, vamp, smoothstep(0.5, 0.63, s)), bot + 0.006)
	var hb := (top - bot) * 0.5 * pow(heel, 0.5) * pow(toe, 0.35)
	var yc := (top + bot) * 0.5
	var ell := 1.0 - pow((s - 0.33) / 0.235, 2.0)
	var c := clampf(0.0118 * pow(maxf(ell, 0.0), 0.4), 0.0, maxf(a - 0.0035, 0.0))
	var tr := PI * 0.5 if a <= 0.0 else acos(clampf(pow(c / a, CLOG_N * 0.5), 0.0, 1.0))
	var e := 2.0 / CLOG_N
	var y_rim := yc + hb * pow(sin(tr), e)
	var floor_y := bot + 0.0055
	var d := maxf(y_rim - floor_y, 0.0) * pow(maxf(ell, 0.0), 0.3) if c > 0.0 else 0.0
	var pts := []
	var span := PI + 2.0 * tr
	for k in CLOG_OUT:
		var t := tr - span * k / (CLOG_OUT - 1)
		pts.append(Vector3(a * _spow(cos(t), e), yc + hb * _spow(sin(t), e), zz))
	for k in range(1, CLOG_IN + 1):
		var u := PI * k / (CLOG_IN + 1)
		pts.append(Vector3(-c * _spow(cos(u), 2.0 / 3.0), y_rim - d * pow(sin(u), 2.0 / 3.0), zz))
	return [pts, c > 0.0 and d > 0.0]


static func _spow(v: float, e: float) -> float:
	return signf(v) * pow(absf(v), e)


# A monitor speaker on a tripod (at: the tripod's foot on the stage; yaw: which way the speaker faces).
static func _dj_stand(q: Dictionary, at: Vector3, yaw: float, flag: bool) -> void:
	var blk := Color(0.07, 0.07, 0.075)
	var alu := Color(0.6, 0.61, 0.63)
	var hub := at + Vector3(0, 0.62, 0)
	MSP.tube(_q(q, "black"), [at + Vector3(0, 0.3, 0), at + Vector3(0, 1.2, 0)], 0.018, blk, 10, false, true)
	MSP.tube(_q(q, "satin"), [at + Vector3(0, 1.17, 0), at + Vector3(0, DJ_SPEAKER_Y - 0.04, 0)], 0.0135, alu, 10, false, true)
	_knob(_q(q, "black"), Transform3D(Basis(), hub - Vector3(0, 0.03, 0)), 0.03, 0.06, blk, 14)
	_knob(_q(q, "black"), Transform3D(Basis(), at + Vector3(0, 0.34, 0)), 0.026, 0.04, blk, 14)
	_knob(_q(q, "black"), Transform3D(Basis(), at + Vector3(0, 1.16, 0)), 0.026, 0.045, blk, 14)
	MSP.tube(_q(q, "black"), [at + Vector3(0.026, 1.18, 0), at + Vector3(0.06, 1.18, 0)], 0.005, blk, 6, false, true)
	MSP.sphere(_q(q, "black"), at + Vector3(0.064, 1.18, 0), Vector3(0.012, 0.012, 0.012), blk, 4, 8)
	for i in 3:
		var a := TAU * i / 3.0
		var d := Vector3(sin(a), 0, cos(a))
		var foot := at + d * 0.34 + Vector3(0, 0.014, 0)
		MSP.tube(_q(q, "black"), [hub + d * 0.03 - Vector3(0, 0.01, 0), foot], 0.011, blk, 8, false, true)
		MSP.tube(_q(q, "black"), [at + Vector3(0, 0.36, 0) + d * 0.026, (hub + d * 0.03).lerp(foot, 0.55)], 0.006, blk, 6, false, true)
		MSP.sphere(_q(q, "rubber"), at + d * 0.345 + Vector3(0, 0.012, 0), Vector3(0.02, 0.012, 0.02), Color(0.05, 0.05, 0.05), 3, 8)
	# the speaker: a black cabinet, a satin-black baffle, the woofer (an orange dust cap), tweeter, port, a power light
	var sxf := Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, DJ_SPEAKER_Y, 0))
	MSP.lathe(_q(q, "black"), sxf, [[0.0, 0.0], [0.03, 0.0], [0.03, -0.05], [0.016, -0.05]], blk, 14)
	MSP.box(_q(q, "black"), sxf * Transform3D(Basis(), Vector3(0, 0.2, -0.003)), Vector3(0.26, 0.4, 0.28), Color(0.09, 0.09, 0.1))
	MSP.box(_q(q, "enamel"), sxf * Transform3D(Basis(), Vector3(0, 0.2, 0.14)), Vector3(0.25, 0.39, 0.006), Color(0.05, 0.05, 0.055))
	var face := sxf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.15, 0.143))
	MSP.lathe(_q(q, "rubber"), face, [[0.028, 0.004], [0.07, 0.015], [0.074, 0.019], [0.08, 0.021], [0.086, 0.019], [0.09, 0.012], [0.092, 0.0]], Color(0.13, 0.13, 0.14), 20)
	MSP.lathe(_q(q, "enamel"), face, [[0.0, 0.013], [0.012, 0.012], [0.024, 0.007], [0.028, 0.004]], ORANGE, 20)
	MSP.tube(_q(q, "satin"), _ring(sxf * Vector3(0, 0.15, 0.146), 0.095, 20, sxf.basis * Vector3.BACK), 0.004, Color(0.3, 0.3, 0.32), 4, true)
	var tw := sxf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.318, 0.143))
	MSP.lathe(_q(q, "chrome"), tw, [[0.0, 0.013], [0.008, 0.012], [0.016, 0.007], [0.02, 0.004]], Color(0.7, 0.7, 0.72), 16)
	MSP.lathe(_q(q, "rubber"), tw, [[0.02, 0.004], [0.032, 0.004], [0.035, 0.0]], Color(0.08, 0.08, 0.085), 16)
	var front := sxf * Transform3D(Basis(), Vector3(0, 0, 0.143))
	_decal(_q(q, "black"), front, MSP.ellipse(Vector2(0, 0.04), 0.045, 0.013, 0.0, 16), 0, Color(0.0, 0.0, 0.0))
	_decal(_q(q, "enamel"), front, MSP.rect(-0.105, 0.02, -0.06, 0.028), 0, ORANGE)
	MSP.sphere(_q(q, "neon_orange"), sxf * Vector3(0.095, 0.03, 0.1455), Vector3(0.0035, 0.0035, 0.002), Color.WHITE, 3, 8)
	if flag:
		_dj_flag(_q(q, "paint"), front * Transform3D(Basis(Vector3.BACK, -0.14), Vector3(0.078, 0.355, 0.0)), Vector2(0.052, 0.035))


# The leads: each speaker's, from its back down its pole and over the boards (taped down) to the booth's end.
static func _dj_leads(q: Dictionary) -> void:
	var blk := Color(0.05, 0.05, 0.055)
	var fy := STAGE + 0.006
	for i in DJ_STANDS.size():
		var at: Vector3 = DJ_STANDS[i][0]
		var yaw: float = DJ_STANDS[i][1]
		var sxf := Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, DJ_SPEAKER_Y, 0))
		var sx := -1.0 if i == 0 else 1.0
		var exit := DJ_AT + Vector3(sx * (DJ_SIZE.x * 0.5 - 0.005), 0.08, 0.12)
		var off := (Vector3(exit.x, 0, exit.z) - Vector3(at.x, 0, at.z)).normalized()
		var pts := [sxf * Vector3(0.0, 0.12, -0.143), sxf * Vector3(0.0, 0.06, -0.165), at + Vector3(0, DJ_SPEAKER_Y - 0.08, 0) + off * 0.03,
				at + Vector3(0, 0.75, 0) + off * 0.024, at + Vector3(0, 0.42, 0) + off * 0.03, at + Vector3(0, 0.12, 0) + off * 0.07]
		var floor_a := at + off * 0.2
		var floor_b := exit.lerp(floor_a, 0.4)
		var near := exit + Vector3(sx * 0.07, 0, 0)
		for p: Vector3 in [floor_a, floor_b, near]:
			pts.append(Vector3(p.x, fy, p.z))
		pts += [exit + Vector3(sx * 0.02, -0.04, 0), exit + Vector3(sx * 0.004, 0, 0)]
		var smooth := []
		for j in pts.size() - 1:
			for f in 2:
				smooth.append((pts[j] as Vector3).cubic_interpolate(pts[j + 1], pts[maxi(j - 1, 0)], pts[mini(j + 2, pts.size() - 1)], f / 2.0))
		smooth.append(pts[-1])
		for j in smooth.size():
			smooth[j] = Vector3(smooth[j].x, maxf(smooth[j].y, fy), smooth[j].z)
		MSP.tube(_q(q, "rubber"), smooth, 0.0045, blk, 5, false, true)
		_dj_tape(q, (floor_a + floor_b) * 0.5, floor_b - floor_a)


# Gaffer tape over a lead on the boards (at: the lead's place, along: its way).
static func _dj_tape(q: Dictionary, at: Vector3, along: Vector3) -> void:
	var z := Vector3(along.x, 0, along.z).normalized()
	var x := Vector3.UP.cross(z)
	var xf := Transform3D(Basis(x, Vector3.UP, z), Vector3(at.x, STAGE, at.z))
	var poly := PackedVector2Array([Vector2(-0.06, 0.001), Vector2(-0.014, 0.001), Vector2(-0.006, 0.0115), Vector2(0.006, 0.0115), Vector2(0.014, 0.001), Vector2(0.06, 0.001),
			Vector2(0.06, 0.0017), Vector2(0.014, 0.0017), Vector2(0.006, 0.0122), Vector2(-0.006, 0.0122), Vector2(-0.014, 0.0017), Vector2(-0.06, 0.0017)])
	MSP.prism(_q(q, "rubber"), xf, poly, -0.024, 0.024, Color(0.26, 0.26, 0.28))


static func _oval(c: Vector2, rx: float, ry: float, ang := 0.0, n := 20) -> PackedVector2Array:
	return MSP.ellipse(c, rx, ry, ang, n)
