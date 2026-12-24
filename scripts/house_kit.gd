# What the four first walk-in buildings share since their detail pass (Ted, Dec 6, notes 25 and 42-45): the corner shop
# (house_shop.gd), the cottage (house_cottage.gd), the townhouse (house_townhouse.gd) and the barn (house_barn.gd).
#   - Bld surfaces of their own (HollowBuildings._mat sends 400..499 here), each a mode of one shader: four roofs of
#     different stuff (thatch, corrugated tin, cedar shakes, mixed slate: note 25, no two of them alike), floor tiles,
#     a pressed-tin ceiling, lime render, fieldstone, weathered barn boards, beadboard and wallpaper.
#     The pattern is laid out from where a face is in the building and which way it looks (`lp`, `on`), not from UV,
#     so a roof's courses run along its slope whatever its pitch.
#   - `prism`: a solid from a flat outline (roof planes, gable ends) with its own convex box to bump into.
#   - The dressing's kit (one cached mesh per look, buckets by material, as the bakery and the music store do):
#     glazed casement windows (thrown wide, open square or shut; each leaf turns about its outer face's corner on two
#     butts: `casement`; collision `window_collide`, the escape test's `open_list`), board shutters on pintles, framed
#     pictures, a shiny material for things that should gleam.
#   - Doors are DoorKit's (door_kit.gd): `holes` leaves a wall's door trim off, `bands` cuts linings, skirtings and
#     footings so each runs 2 mm into the door's casing or frame.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const G = preload("res://scripts/stone_glsl.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss on the roofs)
const DK = preload("res://scripts/door_kit.gd")

enum { THATCH = 400, TIN = 401, SHAKES = 402, SLATE = 403, TILE = 404, PRESSED = 405, RENDER = 406, FIELD = 407,
		BARNWOOD = 408, BEAD = 409, PAPER = 410, LINO = 411, SEAM = 412, PANTILE = 413 }
# (Dec 14, Ted: "The Halo Cafe, Music Store and Computer shop all have the same roof... Same goes for Infernal
# Laundromat and the Pawn Shop": each has a roof of its own now, shop_roofs.gd.) SEAM: metal roofing (standing seams,
# or box-profile sheet when the vertex alpha is under 0.5); PANTILE: clay S-tiles (glazed when the alpha is under
# 0.5). TIN's rust follows the vertex alpha (1 as before; 0 a painted, kept roof).

const T := 0.25
const FLOOR := 0.15

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 lp;
varying vec3 on;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
""" + G.LIB + WoodGrain.GLSL + MossGL.LIB + """
void vertex() { lp = VERTEX; on = NORMAL; }

// courses of shingle-like pieces: (piece id, x 0..1 across it, y 0..1 up its exposed part)
vec4 courses(vec2 q, float expose, float wmin, float wmax, float stag) {
	float row = floor(q.y / expose);
	float fy = fract(q.y / expose);
	float w = mix(wmin, wmax, h21(vec2(row, 3.7)));
	float x = q.x / w + row * stag + h21(vec2(row, 9.1)) * 3.0;
	// pieces of varied width: split each cell at its own point
	float cell = floor(x);
	float fx = fract(x);
	float cut = 0.35 + 0.3 * h21(vec2(cell, row));
	float id = cell * 2.0 + step(cut, fx);
	float lx = fx < cut ? fx / cut : (fx - cut) / (1.0 - cut);
	float pw = fx < cut ? cut * w : (1.0 - cut) * w;
	return vec4(id + row * 131.0, lx, fy, pw);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float rough = 0.85;
	float metal = 0.0;
	float height = 0.0;
	vec3 n0 = normalize(on);
	vec3 t = abs(n0.y) > 0.995 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t), dot(lp, cross(n0, t)));   // along the face (level), and up it
	float px = max(fwidth(q.x), fwidth(q.y));
	bool under = n0.y < -0.2;
	bool edge = abs(n0.y) < 0.2;
	if (detail) {
		float n = vn(q * 1.3) * 0.6 + vn(q * 5.0) * 0.4;
		float fine = vn(q * 60.0) * 0.6 + vn(q * 150.0) * 0.4;
		if (mode == 0) {
			// THATCH: water reed laid in courses down the slope; each course's butts a rough band, the stems running
			// up and down the roof; the cut eaves and verges show the stems' ends. Underneath: the battens it is tied to.
			if (under) {
				float bat = fract(q.y / 0.3);
				float lath = smoothstep(0.0, 0.02, bat) * (1.0 - smoothstep(0.16, 0.18, bat));
				vec3 straw = col * (0.45 + 0.25 * vn(vec2(q.x * 3.0, q.y * 80.0)));
				vec3 wg = wood_grain(vec2(q.x, q.y * 4.0), 0.6);
				col = mix(straw, vec3(0.28, 0.19, 0.11) * wg.x, lath);
				height = lath * 0.006;
			} else if (edge) {
				float s = vn(q * vec2(90.0, 90.0)) * 0.6 + vn(q * 30.0) * 0.4;
				col *= 0.55 + 0.45 * s;
				col *= 0.75 + 0.25 * smoothstep(0.0, 0.3, fract(q.y / 0.32));
				height = s * 0.006;
			} else {
				float row = floor(q.y / 0.32);
				float fy = fract(q.y / 0.32);
				float stem = vn(vec2(q.x * 140.0 + row * 17.0, q.y * 6.0)) * 0.55 + vn(vec2(q.x * 380.0, q.y * 14.0)) * 0.45;
				float clump = vn(vec2(q.x * 9.0 + row * 3.0, row * 1.7));
				float butt = smoothstep(0.0, 0.16 + 0.08 * clump, fy);
				col *= (0.62 + 0.5 * stem) * (0.85 + 0.25 * clump) * (0.72 + 0.28 * butt);
				// weathered silver-grey on top, moss in the wet places low down
				col = mix(col, vec3(0.42, 0.4, 0.36) * (0.8 + 0.3 * stem), 0.35 * smoothstep(0.35, 0.75, vn(q * 0.7 + 9.0)));
				col = mix(col, vec3(0.2, 0.26, 0.11) * (0.7 + 0.5 * stem), smoothstep(0.62, 0.82, vn(q * 1.1 + 31.0)) * smoothstep(1.2, -0.5, q.y - lp.y) * 0.0 + smoothstep(0.7, 0.9, vn(q * 0.9 + 3.0)) * 0.45);
				height = stem * 0.01 + butt * 0.02 - (1.0 - butt) * 0.015;
				rough = 0.95;
			}
		} else if (mode == 1) {
			// TIN: corrugated sheets, the ridges running down the slope, lapped every 2.4 m down and every 0.76 m across,
			// nailed on the ridges along the purlins; galvanised spangle, rust where water runs and at the laps.
			float k = q.x / 0.076;
			float corr = cos(k * 6.28318);
			if (edge) {
				col *= 0.6;
				metal = 0.4;
				rough = 0.5;
			} else {
				float sheet = floor(q.x / 0.76);
				float lapx = 1.0 - smoothstep(0.0, 0.012 + px, fract(q.x / 0.76) * 0.76);
				float down = fract(q.y / 2.4) * 2.4;
				float lapy = 1.0 - smoothstep(0.0, 0.015 + px, down);
				float sid = h21(vec2(sheet, floor(q.y / 2.4)));
				col *= 0.93 + 0.07 * sid;
				float tfar = smoothstep(0.002, 0.012, px);
				col *= mix(0.86 + 0.14 * (0.5 + 0.5 * corr), 0.93, tfar);   // (each ridge lit, each trough a little shaded)
				col *= 0.95 + 0.06 * vn(q * vec2(30.0, 4.0));
				float spangle = mix(vn(q * 90.0), 0.5, tfar);
				col *= 0.94 + 0.1 * spangle;
				float runs = smoothstep(0.45, 0.85, vn(vec2(q.x * 5.0, q.y * 0.6) + sheet)) * (0.6 + 0.4 * n);
				float rust = max(runs * 0.6, smoothstep(0.55, 0.8, vn(q * 3.0 + 7.0)) * 0.5);
				rust = max(rust, lapy * 0.7 + lapx * 0.4) * COLOR.a;
				vec3 rc = vec3(0.42, 0.2, 0.09) * (0.7 + 0.6 * fine);
				col = mix(col, rc, clamp(rust, 0.0, 1.0) * (under ? 0.3 : 0.75));
				float nail = (1.0 - smoothstep(0.004, 0.008, length(vec2(fract(k + 0.5) - 0.5, (fract(q.y / 0.9) - 0.5) * 0.9 / 0.076) * 0.076)))
						* step(0.5, fract(k * 0.25)) * (1.0 - tfar);
				col = mix(col, vec3(0.2, 0.2, 0.21), nail);
				metal = mix(0.45, 0.05, rust);
				rough = mix(0.42, 0.9, rust);
				height = corr * 0.009 * (1.0 - tfar) - lapy * 0.003 + nail * 0.002;
				if (under) { col *= 0.55; }
			}
		} else if (mode == 2) {
			// SHAKES: split cedar in courses, no two one width, each with a butt that throws a shadow, the grain running
			// down the slope; greying, a little moss. Underneath and at the cut ends: plain sheathing boards.
			if (under || edge) {
				float rowb = floor(q.y / 0.18);
				float fyb = fract(q.y / 0.18);
				vec3 wg = wood_grain(vec2(q.x + h21(vec2(rowb, 2.0)) * 30.0, q.y * 2.0), 0.6);
				col = vec3(0.32, 0.22, 0.14) * (0.8 + 0.3 * h21(vec2(rowb, 5.0))) * wg.x;
				col = mix(col, col * 0.3, (1.0 - smoothstep(0.0, 0.06, min(fyb, 1.0 - fyb))) * 0.8);
				if (edge) { col = vec3(0.24, 0.16, 0.1) * wg.x; }
			} else {
				vec4 c = courses(q, 0.2, 0.22, 0.34, 0.5);
				float id = c.x;
				float gap = 1.0 - smoothstep(0.0, 0.012 / max(c.w, 0.05), min(c.y, 1.0 - c.y));
				vec3 wg = wood_grain(vec2(q.y * 0.6 + h21(vec2(id, 1.0)) * 20.0, q.x * 1.5), 0.75);
				float tone = h21(vec2(id, 4.0));
				col *= (0.78 + 0.35 * tone) * wg.x;
				float butt = smoothstep(0.0, 0.08, c.z);
				col *= 0.55 + 0.45 * butt;
				// moss: soft, ragged clumps (warped noise, no hard edge) that sit in the courses' lower edges, where
				// water lingers under each butt, broken up per shingle and by a fine speckle; more on the shady slope.
				vec2 mw = q + vec2(vn(q * 1.7 + 5.0), vn(q * 1.7 + 9.0)) * 0.6;
				float clump = vn(mw * 1.1 + 3.0) * 0.6 + vn(mw * 3.3 + 7.0) * 0.3 + vn(q * 9.0) * 0.1;
				float shady = clamp(0.5 - 0.5 * (n0.x + n0.z) * 0.7071 / max(length(n0.xz), 0.2), 0.0, 1.0);
				float mlow = 1.0 - smoothstep(0.05, 0.4 + 0.25 * h21(vec2(id, 9.0)), c.z);
				float moss = smoothstep(0.6 - 0.07 * shady, 0.82, clump) * (0.35 + 0.65 * mlow) * (0.6 + 0.4 * h21(vec2(id, 7.0)));
				moss *= smoothstep(0.25, 0.65, vn(q * 22.0 + 1.0) * 0.7 + fine * 0.3 + moss * 0.4);
				vec3 mc = mix(vec3(0.15, 0.2, 0.08), vec3(0.3, 0.33, 0.12), vn(q * 6.0 + 2.0)) * (0.75 + 0.4 * fine);
				float mzh;   // (Dec 14: fuzzy, moss_glsl.gd; the moss agent's change, only these lines)
				vec4 mzf = moss_fuzz(q, clamp(moss, 0.0, 1.0), px, vec3(0.15, 0.2, 0.08), vec3(0.3, 0.33, 0.12), mzh);
				col = mix(col, mix(mc, mzf.rgb, 0.7), mzf.a * 0.75);
				col = mix(col, col * 0.25, gap);
				height = c.z * 0.012 - gap * 0.008 + wg.y + mzh * 0.75;
				rough = 0.9;
			}
		} else if (mode == 3) {
			// SLATE: graded mixed slates (blue-grey, heather, a few green) in courses, a band of fish scales every few
			// rows, the tails' shadows, the riven face. Underneath: boards.
			if (under || edge) {
				vec3 wg = wood_grain(vec2(q.y * 1.3 + q.x, q.x * 0.8 - q.y * 0.5), 0.5);
				col = vec3(0.2, 0.13, 0.08) * wg.x;
			} else {
				float row = floor(q.y / 0.23);
				float fy = fract(q.y / 0.23);
				float x = q.x / 0.3 + 0.5 * mod(row, 2.0);
				float cell = floor(x);
				float fx = fract(x);
				float id = h21(vec2(cell, row));
				vec3 tint = id < 0.6 ? vec3(0.86, 0.92, 1.05) : (id < 0.88 ? vec3(1.0, 0.86, 0.98) : vec3(0.86, 1.02, 0.9));
				float scale = step(2.5, mod(row, 7.0)) * step(mod(row, 7.0), 3.5);
				float lip = 0.0;
				if (scale > 0.5) {
					vec2 d = vec2(fx - 0.5, fy * 0.23 / 0.3);
					lip = smoothstep(0.47, 0.5, length(d - vec2(0.0, 0.25)));
					lip *= step(fy, 0.5);
				}
				float gapx = 1.0 - smoothstep(0.0, 0.012 + px * 4.0, min(fx, 1.0 - fx) * 0.3);
				float riven = vn(q * vec2(40.0, 25.0) + id * 9.0);
				col *= tint * (0.82 + 0.3 * h21(vec2(cell, row) + 4.0)) * (0.88 + 0.2 * riven);
				float butt = smoothstep(0.0, 0.1, fy);
				col *= 0.5 + 0.5 * butt;
				col = mix(col, col * 0.2, max(gapx, lip));
				col = mix(col, col * vec3(1.05, 1.08, 0.82), smoothstep(0.7, 0.95, vn(q * 1.5 + 11.0)) * 0.5);   // (a few lichen-warmed patches)
				rough = 0.62 + 0.2 * riven;
				height = fy * 0.008 + riven * 0.0015 - gapx * 0.005 - lip * 0.004;
			}
		} else if (mode == 4) {
			// TILE: glazed floor tiles 30 cm, chequered (the vertex alpha is how dark the second colour is), grout lines,
			// chips at a few corners, a worn path where people walk, the glaze's sheen.
			vec2 c = floor(q / 0.3);
			vec2 f = fract(q / 0.3);
			// (a joint thinner than a pixel is drawn a pixel wide and fainter by its share, or it breaks into dashes; the
			// joints of either direction by their own width on the screen)
			vec2 pw = fwidth(q);
			vec2 joints = (1.0 - smoothstep(vec2(0.002), 0.004 + pw, min(f, 1.0 - f) * 0.3)) * clamp(0.0095 / (0.006 + pw), 0.0, 1.0);
			float grout = max(joints.x, joints.y);
			float chk = mod(c.x + c.y, 2.0);
			vec3 tc = mix(col, col * COLOR.a, chk);
			tc *= 0.92 + 0.1 * h21(c) + 0.04 * n;
			float wear = smoothstep(0.55, 0.8, vn(q * 0.6 + 2.0));
			tc *= 1.0 - 0.08 * wear * fine;
			float chip = step(0.93, h21(c + 7.0)) * (1.0 - smoothstep(0.0, 0.03, length(f - vec2(step(0.5, h21(c + 1.0)), step(0.5, h21(c + 2.0)))) * 0.3));
			tc = mix(tc, vec3(0.55, 0.5, 0.45), chip);
			col = mix(tc, vec3(0.42, 0.4, 0.37), grout);
			rough = mix(0.28 + 0.3 * wear, 0.9, max(grout, chip));
			joints *= 1.0 - smoothstep(vec2(0.002), vec2(0.008), pw);
			height = -(max(joints.x, joints.y) + chip * (1.0 - smoothstep(0.002, 0.008, px))) * 0.002;
		} else if (mode == 5) {
			// PRESSED: a pressed-tin ceiling, 61 cm squares: a bead round each, a raised field, a rosette in the middle
			// and fans in the corners; painted, the paint worn through to tin in places.
			vec2 c = floor(q / 0.61);
			vec2 f = fract(q / 0.61) - 0.5;
			float r = length(f);
			float a = atan(f.y, f.x);
			float m = max(abs(f.x), abs(f.y));
			float rc = length(abs(f) - 0.5);
			// (each line at least a pixel wide, and lower by its share: far off the squares soften, and don't break into dashes)
			float wm = fwidth(m);
			float wr = fwidth(r);
			float wc = fwidth(rc);
			float bead = (1.0 - smoothstep(0.0, 0.02 + wm, abs(m - 0.46))) * 0.02 / (0.02 + wm);
			float field = smoothstep(0.43 + wm, 0.41 - wm, m) - smoothstep(0.37 + wm, 0.35 - wm, m);
			float petals = smoothstep(0.02 + wr, 0.0, abs(r - (0.12 + 0.05 * abs(cos(a * 4.0))))) * 0.02 / (0.02 + wr) + (1.0 - smoothstep(0.04 - wr, 0.06 + wr, r));
			float ring = (1.0 - smoothstep(0.0, 0.012 + wr, abs(r - 0.25))) * 0.012 / (0.012 + wr);
			float fan = (1.0 - smoothstep(0.0, 0.015 + wc, abs(rc - 0.12))) * 0.015 / (0.015 + wc) * step(rc, 0.2);
			float relief = bead * 0.6 + field * 0.4 + petals * 0.8 + ring * 0.5 + fan * 0.5;
			col *= 0.88 + 0.1 * vn(q * 2.0) + mix(0.1, 0.19, smoothstep(0.003, 0.012, px)) * (relief - 0.3);   // (where the light no longer tells the relief, its shade does)
			float worn = smoothstep(0.7, 0.85, vn(q * 4.0 + 5.0)) * relief;
			col = mix(col, vec3(0.6, 0.6, 0.62), min(worn, 1.0) * 0.4);
			metal = worn * 0.5;
			rough = 0.55;
			height = relief * 0.004 * (1.0 - smoothstep(0.015, 0.05, px));
		} else if (mode == 6) {
			// RENDER: lime render, limewashed: soft undulations, brush marks, a hairline crack or two, green damp and
			// splash dirt at the foot.
			float und = vn(q * vec2(1.6, 2.2)) * 0.6 + vn(q * 6.0) * 0.4;
			float brush = vn(vec2(q.x * 3.0 + q.y * 1.5, q.y * 40.0 - q.x * 9.0));
			col *= 0.92 + 0.08 * und + 0.04 * brush + 0.03 * fine;
			float c = st_crack(q + 7.0, 0.9, 0.22, 0.002 + px * 0.4) * smoothstep(0.55, 0.65, vn(q * 0.5 + 2.0));
			col *= 1.0 - 0.35 * c;
			float foot = smoothstep(0.9, 0.2, lp.y + 0.4 * n) * (under ? 0.0 : 1.0);
			col = mix(col, col * vec3(0.78, 0.8, 0.7), foot * 0.5);
			col = mix(col, vec3(0.32, 0.36, 0.22), foot * smoothstep(0.55, 0.8, vn(q * 3.0)) * 0.35);
			height = und * 0.003 + brush * 0.0008 - c * 0.0015;
			rough = 0.93;
		} else if (mode == 7) {
			// FIELD: field stones laid in lime: round-shouldered stones of many sizes and colours, deep joints.
			vec2 p = q * 3.2;
			p.y *= 1.35;
			vec2 i0 = floor(p);
			vec2 f0 = fract(p);
			float d1 = 9.0;
			float d2 = 9.0;
			vec2 best = vec2(0.0);
			for (int j = -1; j <= 1; j++) {
				for (int i = -1; i <= 1; i++) {
					vec2 g = vec2(float(i), float(j));
					vec2 o = st_h2(i0 + g) * 0.8 + 0.1;
					float d = length(g + o - f0);
					if (d < d1) { d2 = d1; d1 = d; best = i0 + g; } else if (d < d2) { d2 = d; }
				}
			}
			float joint = 1.0 - smoothstep(0.04, 0.14, d2 - d1);
			float sid = h21(best);
			vec3 sc = col * (0.7 + 0.45 * sid);
			sc = mix(sc, sc * vec3(1.12, 1.0, 0.82), step(0.7, h21(best + 3.0)) * 0.6);
			sc = mix(sc, sc * vec3(0.85, 0.92, 1.05), step(h21(best + 5.0), 0.2) * 0.6);
			sc *= 0.85 + 0.2 * fine + 0.1 * n;
			col = mix(sc, vec3(0.5, 0.48, 0.44) * (0.6 + 0.3 * fine), joint);
			col = mix(col, vec3(0.28, 0.34, 0.16), smoothstep(0.68, 0.85, vn(q * 2.0 + 8.0)) * joint * 0.6);
			height = (1.0 - joint) * (0.01 + 0.006 * smoothstep(0.0, 0.3, d2 - d1)) + fine * 0.002;
			rough = 0.9;
		} else if (mode == 8) {
			// BARNWOOD: upright boards 25 cm wide, battens over the seams (geometry), the paint weathered. The red fades and
			// chalks unevenly (paler and pinker high up and on the side facing +x/+z, in vertical streaks); where it has
			// gone it peels in narrow strips ALONG each board's grain, mostly at the board edges, along the nail rows and
			// at the boards' feet, showing silvered grey wood. Nail heads in pairs.
			float bx = q.x / 0.25;
			float board = floor(bx);
			float fx = fract(bx);
			float bid = h21(vec2(board, 1.0));
			vec3 wg = wood_grain(vec2(q.y + h21(vec2(board, 2.0)) * 30.0, q.x), 0.9);
			vec3 wood = vec3(0.46, 0.45, 0.42) * (0.7 + 0.35 * wg.x) * (0.88 + 0.2 * h21(vec2(board, 6.0)));
			float sunny = clamp(0.5 + 0.5 * (n0.x + n0.z) * 0.7071, 0.0, 1.0);
			float hi = smoothstep(0.6, 4.6, lp.y);
			float streak = vn(vec2(q.x * 9.0, q.y * 0.35 + board * 0.7));          // long vertical streaks
			float chalk = clamp(hi * 0.5 + sunny * 0.25 + (streak - 0.5) * 0.6 + (bid - 0.5) * 0.2, 0.0, 1.0);
			vec3 paint = col * (0.9 + 0.12 * bid) * (0.92 + 0.08 * wg.x);
			paint = mix(paint, paint * vec3(1.18, 1.06, 1.06) + vec3(0.05, 0.03, 0.035), chalk * 0.55);
			paint *= 0.95 + 0.07 * vn(vec2(q.x * 45.0, q.y * 1.5));                 // brush drag along the board
			// where it peels: board edges, the nail rows, the splash zone at the foot
			float edgez = 1.0 - smoothstep(0.03, 0.12, min(fx, 1.0 - fx));
			float nrow = 1.0 - smoothstep(0.02, 0.09, abs(fract(q.y / 0.6) - 0.5) * 0.6);
			float foot = smoothstep(0.75, 0.15, lp.y) * (under ? 0.0 : 1.0);
			float zone = smoothstep(0.45, 0.8, vn(vec2(board * 1.7, q.y * 0.4)));   // whole stretches of some boards
			float strip = vn(vec2(q.x * 55.0, q.y * 0.9 + board * 5.3)) * 0.75 + vn(vec2(q.x * 160.0, q.y * 2.5)) * 0.25;
			float lift = (edgez * 0.13 + nrow * 0.06 + foot * 0.2 + zone * 0.08) * (n0.y > 0.5 ? 0.0 : 1.0);
			float peel = smoothstep(0.87, 0.9, strip + lift) * (n0.y > 0.5 ? 0.0 : 1.0);
			float lip = smoothstep(0.84, 0.87, strip + lift) * (1.0 - peel) * (n0.y > 0.5 ? 0.0 : 1.0);         // the curled edge round a strip
			col = mix(paint, paint * 0.72, lip * 0.6);
			col = mix(col, wood, peel);
			float seam = 1.0 - smoothstep(0.0, 0.03 + px * 4.0, min(fx, 1.0 - fx));
			col *= 1.0 - 0.6 * seam;
			float nail = 1.0 - smoothstep(0.003, 0.006, length(vec2((fract(bx) - 0.5) * 0.25 + 0.06 * sign(fract(bx) - 0.5), (fract(q.y / 0.6) - 0.5) * 0.6)));
			col = mix(col, vec3(0.16, 0.12, 0.1), nail * 0.8);
			col = mix(col, col * vec3(0.7, 0.66, 0.6), foot * 0.45);                // splash dirt
			height = -seam * 0.004 + wg.y * 1.5 * (0.4 + 0.6 * peel) + (1.0 - peel) * 0.0008 + lip * 0.0004;
			rough = mix(0.72 + 0.2 * chalk, 0.95, peel);
		} else if (mode == 9) {
			// BEAD: beadboard (tongue-and-groove boards 10 cm with a bead each), painted, scuffed toward the floor.
			float bx = q.x / 0.1;
			float fx = fract(bx);
			// (a groove thinner than a pixel is drawn a pixel wide and fainter by its share, or it breaks into dashes)
			float pg = fwidth(bx);
			float groove = (1.0 - smoothstep(0.0, 0.05 + pg, min(fx, 1.0 - fx))) * clamp(0.07 / (0.05 + pg), 0.0, 1.0);
			float bead = 1.0 - smoothstep(0.0, 0.06, abs(fx - 0.5));
			col *= 0.94 + 0.06 * vn(vec2(q.x * 2.0, q.y * 6.0));
			col *= 1.0 - 0.35 * groove;
			col *= 1.0 - 0.1 * smoothstep(0.45, 0.2, lp.y) * vn(q * 20.0);
			height = (bead * 0.0015 - groove * 0.003) * (1.0 - smoothstep(0.02, 0.07, pg));
			rough = 0.5;
		} else if (mode == 10) {
			// PAPER: wallpaper, the alpha says which: under 0.5 stripes with a sprig in each, above a damask lattice.
			// Faded a little high up (no, where the sun reached), a seam every 53 cm.
			float seam = 1.0 - smoothstep(0.0, 0.001 + px, abs(fract(q.x / 0.53) - 0.5) * 0.53 - 0.2645);
			vec3 ink = col * 0.72;
			if (COLOR.a < 0.5) {
				float s = abs(fract(q.x / 0.106) - 0.5);
				float stripe = smoothstep(0.2, 0.19, s) - smoothstep(0.07, 0.06, s);
				vec2 sp = vec2(fract(q.x / 0.106) - 0.5, fract(q.y / 0.16) - 0.5) * vec2(0.106, 0.16);
				float sprig = 1.0 - smoothstep(0.006, 0.01, length(sp * vec2(2.4, 1.0)));
				col = mix(col, ink, stripe * 0.55);
				col = mix(col, vec3(0.55, 0.62, 0.42), sprig * step(s, 0.06));
			} else {
				vec2 d = vec2(fract(q.x / 0.18 + 0.5 * floor(q.y / 0.26)), fract(q.y / 0.26)) - 0.5;
				float lat = abs(abs(d.x) * 1.4 + abs(d.y) - 0.45);
				float motif = smoothstep(0.03, 0.015, lat) + (1.0 - smoothstep(0.08, 0.1, length(d * vec2(1.2, 0.9))));
				col = mix(col, ink, clamp(motif, 0.0, 1.0) * 0.5);
			}
			col *= 0.95 + 0.06 * vn(q * 3.0);
			col = mix(col, col * 0.85, seam);
			col = mix(col, col * vec3(0.92, 0.88, 0.78), smoothstep(0.6, 0.85, vn(q * vec2(0.8, 0.4) + 20.0)) * 0.3);
			rough = 0.8;
		} else if (mode == 11) {
			// LINO: plain boards painted round a floor's edge, or plank floors with a varnish worn off: here wide
			// scrubbed pine boards (tavern floors), knots and gaps, the vertex alpha = how worn.
			float row = floor(q.y / 0.24);
			float len = 3.1;
			float x = q.x + h21(vec2(row, 7.0)) * len;
			float seg = floor(x / len);
			float fy = fract(q.y / 0.24);
			float fx = fract(x / len);
			float gap = max(1.0 - smoothstep(0.0, 0.03, min(fy, 1.0 - fy)), 1.0 - smoothstep(0.0, 0.004, min(fx, 1.0 - fx)));
			vec3 wg = wood_grain(vec2(x + h21(vec2(row, seg)) * 40.0, q.y + h21(vec2(seg, row)) * 3.0), 0.55);
			col *= (0.84 + 0.24 * h21(vec2(row, seg))) * wg.x;
			float worn = smoothstep(0.45, 0.8, vn(q * 0.45 + 4.0)) * COLOR.a;
			col = mix(col, col * vec3(1.18, 1.12, 1.02), worn * 0.5);
			col = mix(col, col * 0.3, gap * 0.85);
			rough = mix(0.5, 0.85, worn);
			height = wg.y - gap * 0.003;
		} else if (mode == 12) {
			// SEAM: metal roofing laid in pans up the slope. Alpha over 0.5: standing seams, a folded rib 2.5 cm tall every
			// 45 cm (the cafe's vault); under: box-profile sheet, a trapezoid rib every 25 cm (the computer shop). Satin;
			// each pan a shade of its own and a hair uneven (oil-canning); plain metal at cut ends and underneath.
			if (under || edge) {
				col *= 0.55;
				metal = 0.3;
				rough = 0.6;
			} else {
				bool standing = COLOR.a > 0.5;
				float pitch = standing ? 0.45 : 0.25;
				// (its own "along": a vault's pans next to the crown lean only a few degrees, and q's rule calls those level)
				vec3 ts = abs(n0.y) > 0.99999 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
				q = vec2(dot(lp, ts), dot(lp, cross(n0, ts)));
				float u = q.x / pitch;
				float pan = floor(u);
				float fu = fract(u);
				float far = smoothstep(0.004, 0.02, px);
				float rib;
				float shade;   // the rib's shadow side
				if (standing) {
					float d = min(fu, 1.0 - fu) * pitch;
					rib = 1.0 - smoothstep(0.007, 0.012 + px, d);
					shade = (1.0 - smoothstep(0.012, 0.03 + px, fu * pitch)) * (1.0 - rib);
				} else {
					float d = (fu - 0.5) * pitch;
					rib = 1.0 - smoothstep(0.025, 0.035 + px, abs(d));
					shade = smoothstep(0.02, 0.03, d) * (1.0 - smoothstep(0.045, 0.055 + px, d));
				}
				float oil = vn(vec2(fu * 2.0 + pan * 7.0, q.y * 0.7));
				float tone = h21(vec2(pan, 3.0));
				col *= (0.92 + 0.1 * tone) * (0.97 + 0.04 * oil);
				col *= mix(1.0 + 0.18 * rib - 0.32 * shade, standing ? 0.99 : 0.97, far);
				col = mix(col, col * vec3(0.86, 0.85, 0.83), smoothstep(0.6, 0.9, vn(vec2(q.x * 0.6, q.y * 2.0) + 21.0)) * 0.25);
				metal = standing ? 0.55 : 0.45;
				rough = 0.36 + 0.14 * oil;
				height = (rib * (standing ? 0.02 : 0.03) + oil * 0.002) * (1.0 - far);
			}
		} else if (mode == 13) {
			// PANTILE: clay S-tiles in courses up the slope: each tile's roll and pan a wave across it, each course lapped
			// over the one below and throwing a little shadow on it; a shade per tile, one in ten overfired dark. Alpha
			// under 0.5: glazed (a sheen). Underneath: boards; at cut ends the tiles' dark edge.
			if (under) {
				vec3 wg = wood_grain(vec2(q.y * 1.3 + q.x, q.x * 0.8 - q.y * 0.5), 0.5);
				col = vec3(0.2, 0.13, 0.08) * wg.x;
			} else if (edge) {
				col *= 0.45;
			} else {
				float tw = 0.26;
				float tc = 0.3;
				float row = floor(q.y / tc);
				float fy = fract(q.y / tc);
				float x = q.x / tw + h21(vec2(row, 1.7)) * 0.08;
				float cell = floor(x);
				float fx = fract(x);
				float far = smoothstep(0.015, 0.06, px);
				float wave = mix(sin(fx * 6.28318), 0.0, far);
				float id = h21(vec2(cell, row));
				col *= (0.9 + 0.14 * id) * mix(0.74 + 0.36 * (0.5 + 0.5 * wave), 0.92, far);
				col = mix(col, col * vec3(0.7, 0.66, 0.64), step(0.93, h21(vec2(cell, row) + 3.0)) * 0.6);
				float lap = smoothstep(0.8, 1.0, fy);   // under the lip of the course above
				col *= 1.0 - 0.4 * mix(lap, 0.1, far);
				col = mix(col, col * vec3(0.9, 0.92, 0.85), smoothstep(0.65, 0.9, vn(q * 0.9 + 4.0)) * 0.3);
				bool glazed = COLOR.a < 0.5;
				rough = glazed ? 0.28 + 0.1 * id : 0.72;
				height = ((1.0 - fy) * 0.014 + wave * 0.02) * (1.0 - far);
			}
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.35;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes. So never move these four into the branch.)
	float hgx = dFdx(height);
	float hgy = dFdy(height);
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	if (detail && (hgx != 0.0 || hgy != 0.0)) {
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (hgx * r1 + hgy * r2);
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

static var _shader: Shader
static var _mats := {}


static func material(m: int, low: bool) -> ShaderMaterial:
	var key := m * 2 + int(low)
	if not _mats.has(key):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		var sm := ShaderMaterial.new()
		sm.shader = _shader
		sm.set_shader_parameter("mode", m - THATCH)
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


# ---------------------------------------------------------------- Bld helpers

# A solid slab from a flat outline `pts` (its top face, in order round it), `th` thick down its own normal (the side
# of the outline that faces up, or `out` if given), with one convex shape to bump into. Roof planes, gable ends.
static func prism(b, m: int, pts: Array, th: float, col: Color, collide := true, out := Vector3.ZERO) -> void:
	var nrm := Vector3.ZERO
	for i in pts.size():   # (Newell's normal: any outline, any winding)
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % pts.size()]
		nrm += Vector3((a.y - c.y) * (a.z + c.z), (a.z - c.z) * (a.x + c.x), (a.x - c.x) * (a.y + c.y))
	nrm = nrm.normalized()
	var want := out if out != Vector3.ZERO else Vector3.UP
	if nrm.dot(want) < 0.0:
		nrm = -nrm
	var bot := []
	for p: Vector3 in pts:
		bot.append(p - nrm * th)
	var mid := Vector3.ZERO
	for p: Vector3 in pts:
		mid += p
	mid /= pts.size()
	var n := pts.size()
	b._face += 1
	b._in_quad = true
	for i in range(1, n - 1):
		b.tri(m, pts[0], pts[i], pts[i + 1], nrm, col)
	b._in_quad = false
	b._face += 1
	b._in_quad = true
	for i in range(1, n - 1):
		b.tri(m, bot[0], bot[i], bot[i + 1], -nrm, col)
	b._in_quad = false
	for i in n:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % n]
		var side := (c - a).cross(nrm).normalized()
		if side.dot((a + c) * 0.5 - mid) < 0.0:
			side = -side
		b.quad(m, a, c, bot[(i + 1) % n], bot[i], side, col)
	if collide:
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array(pts + bot)
		b.shapes.append([sh, Transform3D()])


# Where a wall's opening is: [origin at the opening's foot in the wall's middle, along (u grows), out of the building].
static func wall_frame(side: String, w: float, d: float, u: float, y: float) -> Array:
	match side:
		"front": return [Vector3(u, y, d * 0.5 - T * 0.5), Vector3.RIGHT, Vector3.BACK]
		"back": return [Vector3(u, y, -d * 0.5 + T * 0.5), Vector3.RIGHT, Vector3.FORWARD]
		"right": return [Vector3(w * 0.5 - T * 0.5, y, u), Vector3.BACK, Vector3.RIGHT]
	return [Vector3(-w * 0.5 + T * 0.5, y, u), Vector3.BACK, Vector3.LEFT]


# A shut window or shutter: a pane to bump into, where the glass is. win = [side, u, w, bottom, top, state].
static func shut_window(b, w: float, d: float, win: Array, depth := 0.07) -> void:
	var f := wall_frame(win[0], w, d, win[1], win[3])
	var o: Vector3 = f[0] + (f[2] as Vector3) * (T * 0.5 - depth)
	var c := o + Vector3.UP * (float(win[4]) - float(win[3])) * 0.5
	var s: Vector3 = (f[1] as Vector3).abs() * float(win[2]) + Vector3.UP * (float(win[4]) - float(win[3])) + (f[2] as Vector3).abs() * 0.06
	b.cbox(c, s)


# ---------------------------------------------------------------- the dressing's kit

static func s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static var _dmats := {}


static func dmat(m: String) -> Material:
	if _dmats.has(m):
		return _dmats[m]
	var out: Material
	match m:
		"show_glass":   # (clear panes round what is on show, and small treasures: Dec 23)
			out = load("res://scripts/display_goods.gd").material(m)
		"curios":
			out = load("res://scripts/display_curios.gd").material()
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.82, 0.9, 0.95, 0.16)
			g.roughness = 0.05
			g.metallic_specular = 0.8
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = g
		"frost":   # (ribbed, frosted lamp glass with the bulb's warmth in it: the shop's bulkhead lamp)
			var f := StandardMaterial3D.new()
			f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			f.albedo_color = Color(1.0, 0.96, 0.88, 0.6)
			f.roughness = 0.3
			f.metallic_specular = 0.7
			f.emission_enabled = true
			f.emission = Color(1.0, 0.82, 0.55)
			f.emission_energy_multiplier = 0.35
			f.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = f
		"paint": out = RM._paint(Color.WHITE, 0.62, 0.0)
		"gloss": out = RM._paint(Color.WHITE, 0.3, 0.0)
		"iron": out = RM._paint(Color.WHITE, 0.6, 0.35)
		"steel": out = RM._paint(Color.WHITE, 0.35, 0.65)
		"brass": out = RM._paint(Color.WHITE, 0.3, 0.6)
		"bulb": out = RM._glow(Color(1.0, 0.86, 0.6), 2.2)
		"cloth":
			var c := RM._paint(Color.WHITE, 0.92, 0.0)
			c.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = c
		"gilt":
			var sh := Shader.new()
			sh.code = GILT
			var sm := ShaderMaterial.new()
			sm.shader = sh
			out = sm
		"art":
			var sh2 := Shader.new()
			sh2.code = ART
			var sm2 := ShaderMaterial.new()
			sm2.shader = sh2
			out = sm2
		_:
			out = RM._paint(Color.WHITE, 0.6, 0.0)
	_dmats[m] = out
	return out


# Commits a dressing's buckets into one mesh (each bucket one surface).
static func commit(k: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, dmat(m))
	return mesh


static func light(root: Node3D, at: Vector3, col := Color(1.0, 0.88, 0.7), energy := 0.7, reach := 5.5) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = at
	root.add_child(l)


# Something that should gleam outdoors and in (a weathervane, brass): polished metal whose reflection is faked from
# the way it faces (sky above, ground below), as the chapel's gilt does, so it never goes black under a plain sky.
const GILT := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.6, r.y);
	vec3 env = mix(vec3(0.25, 0.22, 0.16), vec3(1.25, 1.2, 1.1), sky) + vec3(1.6) * pow(max(dot(normalize(r), normalize(vec3(0.4, 0.8, 0.3))), 0.0), 40.0);
	ALBEDO = col * 0.55;
	METALLIC = 0.35;
	ROUGHNESS = 0.22;
	SPECULAR = 0.8;
	EMISSION = col * env * 0.38;
}
"""

# Framed paintings (no lettering: a picture tells its story without words). Ted, Dec 7 (note 14): the walk-in
# buildings' paintings repeated from one building to the next, so there are 36 designs now and each kind of building
# hangs its own (ART_POOLS): a building's pictures are dealt from its kind's pool by a fixed-seed RNG (kind and look),
# so no two pictures in one building are the same and no design hangs in two kinds of building. Call hang() for that;
# picture() hangs one design by number. The vertex colour carries the design (red: (n + 0.5) / 64), the frame's
# shape (green: wide / tall / 4, so round things stay round in any frame) and a mirror flag (blue).
#  0 summer hills and a sun      1 fruit in a pewter bowl       2 a red apple on stripes      3 a sailing boat
#  4 a jug of flowers            5 a farm with a red barn       6 three pears                 7 a lighthouse
#  8 a winter evening, a cottage 9 an autumn wood and a path   10 a spring orchard in bloom  11 a town by moonlight
# 12 sunset over the sea        13 a storm and a little boat   14 a mountain lake at dawn    15 a lady's silhouette
# 16 a gentleman in a top hat   17 sunflowers in a pot         18 roses                      19 a bridge over a river
# 20 bands of colour, a sun     21 circles and lines           22 an angel in the clouds     23 a dove with a sprig
# 24 a lava river under crags   25 a skull and a candle        26 a windmill in tulip fields 27 a harbour at dusk
# 28 a cat asleep on a cushion  29 a horned silhouette         30 lemons in a blue bowl      31 a bee skep in a meadow
# 32 a rainbow over the hills   33 a golden harp               34 a golden gate on clouds    35 white lilies in a vase
# Painted the same way: shapes whose edges the brush wobbles, strokes laid at turning angles (colour and a little
# relief), canvas weave close up, a warm varnish darker toward the edges. Everything fine fades out with distance.
const ART := """
shader_type spatial;
render_mode diffuse_burley;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.1 + 5.3) * 0.3 + n2(p * 4.7 + 1.9) * 0.15; }
float fill(float d, float e) { return 1.0 - smoothstep(-e, e, d); }
float under(float y, float line) { return 1.0 - smoothstep(line - 0.004, line + 0.004, y); }
float disc(vec2 p, vec2 c, vec2 r) { return 1.0 - smoothstep(0.94, 1.06, length((p - c) / r)); }
float sdE(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float sdB(vec2 p, vec2 c, vec2 b) { vec2 d = abs(p - c) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sdS(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * t); }
vec2 rot(vec2 p, float a) { float s = sin(a); float k = cos(a); return vec2(k * p.x - s * p.y, s * p.x + k * p.y); }
float cloud(vec2 p, vec2 c, vec2 r) { return smoothstep(1.0, 0.55, length((p - c) / r) + (fbm(p * 14.0) - 0.5) * 0.7); }
float rays(vec2 p, vec2 c, float n) { vec2 d = p - c; return smoothstep(0.3, 0.9, sin(atan(d.y, d.x) * n) * 0.5 + 0.5); }
vec3 hue(float x) { return clamp(abs(fract(x + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
// a round thing lit from the upper left: shaded, with a soft highlight
vec3 ball(vec3 base, vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	vec3 o = base * (0.78 - 0.28 * (q.x - q.y) * 0.7 - 0.12 * dot(q, q));
	return o + vec3(0.3) * smoothstep(0.32, 0.05, length(q - vec2(-0.38, 0.4)));
}

vec3 art0(vec2 p) {   // summer hills and a sun
	vec3 c = mix(vec3(0.99, 0.88, 0.64), vec3(0.5, 0.7, 0.92), smoothstep(0.42, 1.0, p.y));
	c = mix(c, vec3(1.0, 0.97, 0.9), cloud(p, vec2(0.28, 0.84), vec2(0.18, 0.045)) * 0.85);
	c += vec3(0.25, 0.18, 0.05) * exp(-length(p - vec2(0.72, 0.72)) * 9.0);
	c = mix(c, vec3(1.0, 0.93, 0.62), disc(p, vec2(0.72, 0.72), vec2(0.06, 0.06)));
	c = mix(c, vec3(0.56, 0.66, 0.74), under(p.y, 0.5 + 0.04 * sin(p.x * 6.0 + 2.0)));
	float hill1 = 0.42 + 0.08 * sin(p.x * 5.0 + 1.0);
	c = mix(c, vec3(0.52, 0.64, 0.34), under(p.y, hill1));
	c *= 1.0 - 0.09 * step(0.5, fract((p.x + p.y * 2.0) * 9.0)) * step(p.y, hill1 - 0.02) * step(hill1 - 0.13, p.y);
	float hill2 = 0.26 + 0.06 * sin(p.x * 7.0 + 3.0);
	c = mix(c, vec3(0.32, 0.47, 0.24), under(p.y, hill2));
	c = mix(c, vec3(0.18, 0.3, 0.14), under(abs(p.y - hill2), 0.01 + 0.01 * n2(p * vec2(60.0, 10.0))));
	c = mix(c, vec3(0.3, 0.2, 0.12), fill(sdB(p, vec2(0.25, hill2 + 0.05), vec2(0.008, 0.05)), 0.003));
	c = mix(c, vec3(0.2, 0.33, 0.16), fill(sdE(p, vec2(0.25, hill2 + 0.13), vec2(0.07, 0.08)) + (n2(p * 50.0) - 0.5) * 0.02, 0.004));
	c = mix(c, vec3(0.34, 0.48, 0.22), fill(sdE(p, vec2(0.23, hill2 + 0.15), vec2(0.04, 0.045)) + (n2(p * 50.0) - 0.5) * 0.02, 0.004) * 0.7);
	c = mix(c, vec3(0.86, 0.16, 0.1), step(0.8, n2(p * 70.0)) * under(p.y, 0.16));
	return c;
}

vec3 art1(vec2 p) {   // fruit in a pewter bowl on a dark green drape
	vec3 c = mix(vec3(0.12, 0.19, 0.15), vec3(0.22, 0.3, 0.22), p.y);
	c *= 0.85 + 0.2 * sin(p.x * 16.0 + sin(p.y * 5.0) * 1.6);
	c = mix(c, vec3(0.48, 0.3, 0.17) * (0.85 + 0.2 * n2(p * vec2(3.0, 40.0))), under(p.y, 0.3));
	c = mix(c, c * 0.6, fill(sdE(p, vec2(0.55, 0.27), vec2(0.36, 0.035)), 0.02));
	c = mix(c, ball(vec3(0.95, 0.55, 0.12), p, vec2(0.6, 0.48), vec2(0.12, 0.13)), disc(p, vec2(0.6, 0.48), vec2(0.12, 0.13)));
	c = mix(c, ball(vec3(0.62, 0.78, 0.25), p, vec2(0.5, 0.58), vec2(0.11, 0.12)), disc(p, vec2(0.5, 0.58), vec2(0.11, 0.12)));
	c = mix(c, ball(vec3(0.85, 0.15, 0.1), p, vec2(0.37, 0.48), vec2(0.13, 0.14)), disc(p, vec2(0.37, 0.48), vec2(0.13, 0.14)));
	for (int i = 0; i < 7; i++) {
		vec2 g = vec2(0.7 + 0.05 * float(i % 3) + 0.02 * float(i / 3), 0.56 - 0.045 * float(i / 3) - 0.02 * float(i % 2));
		c = mix(c, ball(vec3(0.42, 0.18, 0.42), p, g, vec2(0.035)), disc(p, g, vec2(0.035)));
	}
	c = mix(c, vec3(0.3, 0.2, 0.1), fill(sdS(p, vec2(0.37, 0.61), vec2(0.39, 0.66)) - 0.006, 0.002));
	float bowl = max(abs(p.x - 0.52) - 0.3 + (0.43 - p.y) * 0.25, abs(p.y - 0.36) - 0.07);
	vec3 pew = mix(vec3(0.42, 0.46, 0.52), vec3(0.75, 0.78, 0.82), smoothstep(0.7, 0.35, p.x) * smoothstep(0.29, 0.42, p.y));
	c = mix(c, pew, fill(bowl, 0.003));
	c = mix(c, vec3(0.85, 0.87, 0.9), fill(sdB(p, vec2(0.52, 0.425), vec2(0.3, 0.008)), 0.002));
	return c;
}

vec3 art2(vec2 p) {   // a red apple on stripes
	float st = step(0.5, fract(p.x * 6.0));
	vec3 c = mix(vec3(0.97, 0.93, 0.82), vec3(0.2, 0.48, 0.36), st);
	c = mix(c, vec3(0.97, 0.93, 0.82), step(abs(p.y - 0.5), 0.36) * step(abs(p.x - 0.5), 0.4));
	c = mix(c, c * 0.75, fill(sdE(p, vec2(0.52, 0.28), vec2(0.22, 0.035)), 0.02));
	float apple = max(disc(p, vec2(0.43, 0.5), vec2(0.17, 0.22)), disc(p, vec2(0.57, 0.5), vec2(0.17, 0.22)));
	c = mix(c, ball(vec3(0.85, 0.12, 0.08), p, vec2(0.5, 0.5), vec2(0.3, 0.24)), apple);
	c = mix(c, vec3(0.35, 0.22, 0.1), step(abs(p.x - 0.5 - (p.y - 0.7) * 0.3), 0.012) * step(0.68, p.y) * step(p.y, 0.8));
	c = mix(c, vec3(0.3, 0.6, 0.2), disc(p, vec2(0.57, 0.77), vec2(0.07, 0.03)));
	return c;
}

vec3 art3(vec2 p) {   // a sailing boat on a calm sea
	vec3 c = mix(vec3(0.95, 0.88, 0.78), vec3(0.6, 0.75, 0.88), p.y);
	c = mix(c, vec3(1.0, 0.97, 0.93), cloud(p, vec2(0.25, 0.8), vec2(0.17, 0.045)) * 0.8);
	float sea = 0.42 + 0.015 * sin(p.x * 40.0);
	c = mix(c, vec3(0.18, 0.36, 0.52) * (0.8 + 0.3 * n2(p * vec2(30.0, 80.0))), step(p.y, sea));
	c = mix(c, vec3(0.75, 0.8, 0.82), step(abs(p.x - 0.53), 0.08) * step(0.3, p.y) * step(p.y, 0.39) * step(0.6, n2(vec2(p.x * 40.0, p.y * 150.0))));
	c = mix(c, vec3(0.35, 0.2, 0.12), step(abs(p.x - 0.5), 0.15 - (0.44 - p.y) * 0.6) * step(p.y, 0.47) * step(0.39, p.y));
	c = mix(c, vec3(0.3, 0.2, 0.15), fill(sdS(p, vec2(0.5, 0.47), vec2(0.5, 0.84)) - 0.003, 0.001));
	c = mix(c, vec3(0.97, 0.95, 0.9), step(abs(p.x - 0.52 + (p.y - 0.47) * 0.4), 0.11 * (0.8 - p.y) / 0.33) * step(0.47, p.y) * step(p.y, 0.8));
	c = mix(c, vec3(0.8, 0.2, 0.15), fill(max(p.x - 0.5 - (0.85 - p.y) * 1.5, abs(p.y - 0.83) - 0.015), 0.002) * step(0.5, p.x));
	return c;
}

vec3 art4(vec2 p) {   // a jug of flowers
	vec3 c = mix(vec3(0.78, 0.72, 0.58), vec3(0.6, 0.55, 0.45), p.y);
	c = mix(c, vec3(0.5, 0.4, 0.3), under(p.y, 0.1));
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		vec2 fc = vec2(0.5 + 0.22 * sin(fi * 2.4), 0.55 + 0.15 * cos(fi * 1.7) + 0.05);
		vec3 fcol = i % 3 == 0 ? vec3(0.9, 0.2, 0.3) : (i % 3 == 1 ? vec3(0.98, 0.8, 0.2) : vec3(0.95, 0.95, 0.9));
		c = mix(c, vec3(0.2, 0.45, 0.2), step(abs(p.x - mix(0.5, fc.x, (p.y - 0.35) / 0.25)), 0.006) * step(0.35, p.y) * step(p.y, fc.y));
		c = mix(c, ball(fcol, p, fc, vec2(0.06)), disc(p, fc, vec2(0.06, 0.06)));
		c = mix(c, vec3(0.45, 0.3, 0.1), disc(p, fc, vec2(0.015, 0.015)));
	}
	c = mix(c, ball(vec3(0.3, 0.42, 0.6), p, vec2(0.5, 0.25), vec2(0.13, 0.17)), disc(p, vec2(0.5, 0.25), vec2(0.13, 0.17)));
	c = mix(c, vec3(0.92, 0.9, 0.85), fill(abs(p.y - 0.26) - 0.008, 0.002) * disc(p, vec2(0.5, 0.25), vec2(0.13, 0.17)));
	return c;
}

vec3 art5(vec2 p) {   // a farm with a red barn
	vec3 c = mix(vec3(0.95, 0.9, 0.75), vec3(0.62, 0.78, 0.92), smoothstep(0.5, 1.0, p.y));
	c = mix(c, vec3(1.0), cloud(p, vec2(0.7, 0.85), vec2(0.15, 0.04)) * 0.8);
	c = mix(c, vec3(0.72, 0.64, 0.3), step(p.y, 0.45 + 0.03 * sin(p.x * 9.0)));
	c = mix(c, vec3(0.5, 0.6, 0.3) * (0.8 + 0.3 * step(0.5, fract(p.x * 14.0 + p.y * 6.0))), step(p.y, 0.3));
	float barn = step(abs(p.x - 0.62), 0.12) * step(0.4, p.y) * step(p.y, 0.58);
	float roof = step(abs(p.x - 0.62), 0.14 - (p.y - 0.58)) * step(0.58, p.y);
	c = mix(c, vec3(0.7, 0.16, 0.12) * (0.9 + 0.15 * step(0.5, fract(p.x * 40.0))), barn);
	c = mix(c, vec3(0.92, 0.9, 0.85), fill(sdB(p, vec2(0.62, 0.46), vec2(0.04, 0.06)), 0.002) * barn);
	c = mix(c, vec3(0.3, 0.28, 0.27), roof);
	c = mix(c, vec3(0.2, 0.32, 0.18), disc(p, vec2(0.25, 0.52), vec2(0.08, 0.1)));
	c = mix(c, vec3(0.3, 0.22, 0.14), fill(sdB(p, vec2(0.25, 0.42), vec2(0.008, 0.03)), 0.002));
	return c;
}

vec3 art6(vec2 p) {   // three pears
	vec3 c = mix(vec3(0.35, 0.3, 0.42), vec3(0.5, 0.45, 0.55), p.y);
	c = mix(c, vec3(0.6, 0.45, 0.3), step(p.y, 0.3));
	for (int i = 0; i < 3; i++) {
		vec2 pc = vec2(0.32 + 0.18 * float(i), 0.42 + 0.03 * float(i % 2));
		c = mix(c, c * 0.7, fill(sdE(p, vec2(pc.x + 0.03, 0.31), vec2(0.09, 0.02)), 0.015));
		float pear = max(disc(p, pc, vec2(0.08, 0.09)), disc(p, pc + vec2(0.0, 0.09), vec2(0.05, 0.07)));
		c = mix(c, ball(vec3(0.8, 0.75, 0.22), p, pc + vec2(0.0, 0.04), vec2(0.09, 0.14)), pear);
		c = mix(c, vec3(0.3, 0.2, 0.1), fill(sdS(p, pc + vec2(0.0, 0.15), pc + vec2(0.015, 0.19)) - 0.004, 0.001));
	}
	return c;
}

vec3 art7(vec2 p) {   // a lighthouse on its rocks
	vec3 c = mix(vec3(0.98, 0.82, 0.6), vec3(0.4, 0.5, 0.75), p.y);
	c = mix(c, vec3(1.0, 0.95, 0.7), step(abs(p.y - 0.8 - (p.x - 0.5) * 0.15), (p.x - 0.5) * 0.18) * step(0.5, p.x) * 0.35);
	c = mix(c, vec3(0.2, 0.3, 0.45) * (0.85 + 0.25 * n2(vec2(p.x * 20.0, p.y * 90.0))), step(p.y, 0.3));
	float tower = step(abs(p.x - 0.5), 0.05 + (0.75 - p.y) * 0.06) * step(0.3, p.y) * step(p.y, 0.75);
	float band = step(0.5, fract(p.y * 8.0));
	c = mix(c, mix(vec3(0.95, 0.94, 0.9), vec3(0.8, 0.15, 0.12), band) * (0.85 + 0.25 * smoothstep(0.52, 0.46, p.x)), tower);
	c = mix(c, vec3(1.0, 0.95, 0.6), disc(p, vec2(0.5, 0.8), vec2(0.04, 0.05)));
	c = mix(c, vec3(0.2, 0.2, 0.22), fill(sdB(p, vec2(0.5, 0.86), vec2(0.045, 0.012)), 0.002));
	c = mix(c, vec3(0.3, 0.28, 0.27), step(abs(p.x - 0.5), 0.12 - (p.y - 0.2) * 0.5) * step(0.2, p.y) * step(p.y, 0.32));
	c = mix(c, vec3(0.9, 0.93, 0.95), step(0.75, n2(vec2(p.x * 30.0, p.y * 60.0))) * step(abs(p.y - 0.3), 0.02));
	return c;
}

vec3 art8(vec2 p) {   // a winter evening: snow, bare trees, a cottage with its lamps lit
	vec3 c = mix(vec3(0.98, 0.74, 0.62), vec3(0.36, 0.4, 0.66), smoothstep(0.4, 1.0, p.y));
	c += vec3(0.3, 0.16, 0.05) * exp(-length((p - vec2(0.22, 0.5)) * vec2(1.0, 2.2)) * 5.0);
	for (int i = 0; i < 14; i++) {
		vec2 s = vec2(h(vec2(float(i), 3.0)), 0.75 + 0.25 * h(vec2(float(i), 4.0)));
		c = mix(c, vec3(1.0, 0.97, 0.9), fill(length(p - s) - 0.004, 0.002) * smoothstep(0.7, 0.9, p.y));
	}
	float far = 0.5 + 0.05 * sin(p.x * 6.0 + 1.0) + 0.015 * sin(p.x * 19.0);
	c = mix(c, vec3(0.7, 0.72, 0.86), under(p.y, far));
	c = mix(c, vec3(0.25, 0.27, 0.38), under(abs(p.y - far + 0.025), 0.012 + 0.012 * n2(p * vec2(50.0, 6.0))) * step(0.55, p.x));
	float near = 0.32 + 0.07 * sin(p.x * 4.0 + 2.5);
	vec3 snow = mix(vec3(0.72, 0.76, 0.92), vec3(0.97, 0.95, 0.96), smoothstep(0.0, 0.3, p.x) * (0.6 + 0.4 * n2(p * vec2(6.0, 18.0))));
	c = mix(c, snow, under(p.y, near));
	float cx = 0.64;
	float base = 0.32 + 0.07 * sin(cx * 4.0 + 2.5) - 0.015;
	c = mix(c, vec3(0.42, 0.28, 0.24), fill(sdB(p, vec2(cx, base + 0.055), vec2(0.075, 0.055)), 0.002));
	float roof = max(abs(p.x - cx) - (0.1 - (p.y - base - 0.11) * 1.2), base + 0.105 - p.y);
	c = mix(c, vec3(0.3, 0.22, 0.2), fill(sdB(p, vec2(cx + 0.05, base + 0.17), vec2(0.01, 0.03)), 0.002));
	c = mix(c, vec3(0.93, 0.93, 0.99), fill(roof, 0.002));
	c = mix(c, vec3(1.0, 0.78, 0.32), fill(sdB(p, vec2(cx + 0.035, base + 0.06), vec2(0.016, 0.02)), 0.002));
	c = mix(c, vec3(1.0, 0.78, 0.32), fill(sdB(p, vec2(cx - 0.035, base + 0.06), vec2(0.016, 0.02)), 0.002));
	c += vec3(0.35, 0.22, 0.05) * exp(-length((p - vec2(cx, base)) * vec2(5.0, 10.0)) * 2.5) * 0.5;
	float sy = p.y - base - 0.2;
	c = mix(c, vec3(0.82, 0.8, 0.88), smoothstep(0.012, 0.0, abs(p.x - cx - 0.05 - 0.04 * sin(p.y * 30.0) * sy * 6.0) - sy * 0.08) * step(0.0, sy) * step(sy, 0.18) * 0.6);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 b = vec2(0.1 + 0.14 * fi, 0.0);
		b.y = 0.32 + 0.07 * sin(b.x * 4.0 + 2.5) - 0.01;
		float ht = 0.3 - 0.06 * fi;
		float t = sdS(p, b, b + vec2(0.0, ht)) - 0.007 * (1.0 - clamp((p.y - b.y) / ht, 0.0, 1.0));
		for (int j = 0; j < 5; j++) {
			float fj = float(j);
			vec2 a = b + vec2(0.0, ht * (0.35 + 0.13 * fj));
			float side = mod(fj + fi, 2.0) * 2.0 - 1.0;
			t = min(t, sdS(p, a, a + vec2(side * ht * (0.35 - 0.05 * fj), ht * 0.22)) - 0.002);
		}
		c = mix(c, vec3(0.2, 0.17, 0.2), fill(t, 0.002));
	}
	return c;
}

vec3 art9(vec2 p) {   // an autumn wood and a path through it
	vec3 c = mix(vec3(0.98, 0.86, 0.6), vec3(0.78, 0.82, 0.82), smoothstep(0.5, 1.0, p.y));
	for (int i = 0; i < 7; i++) {
		float x = 0.06 + float(i) * 0.145 + 0.03 * h(vec2(float(i), 9.0));
		float w = 0.005 + 0.008 * h(vec2(float(i), 2.0));
		c = mix(c, vec3(0.35, 0.24, 0.18), fill(abs(p.x - x + 0.01 * sin(p.y * 9.0 + float(i))) - w, 0.002) * step(0.3, p.y));
	}
	vec3 leaf[4] = vec3[](vec3(0.9, 0.45, 0.12), vec3(0.76, 0.2, 0.1), vec3(0.96, 0.74, 0.22), vec3(0.62, 0.36, 0.12));
	for (int i = 0; i < 16; i++) {
		float fi = float(i);
		vec2 cc = vec2(h(vec2(fi, 1.0)), 0.6 + 0.38 * h(vec2(fi, 2.0)));
		vec2 rr = vec2(0.1, 0.075) * (0.7 + 0.6 * h(vec2(fi, 3.0)));
		float m = fill(sdE(p, cc, rr) + (n2(p * 40.0 + fi) - 0.5) * 0.03, 0.004);
		c = mix(c, leaf[i % 4] * (0.85 + 0.25 * (p.y - cc.y) / rr.y), m);
	}
	float g = 0.3 + 0.02 * sin(p.x * 7.0);
	vec3 gr = mix(vec3(0.55, 0.32, 0.14), vec3(0.78, 0.46, 0.16), n2(p * vec2(30.0, 60.0)));
	c = mix(c, gr, under(p.y, g));
	float path = abs(p.x - 0.5 - 0.06 * sin(p.y * 10.0)) - (0.03 + (g - p.y) * 0.9);
	c = mix(c, vec3(0.88, 0.74, 0.52), fill(path, 0.005) * under(p.y, g));
	c = mix(c, vec3(0.22, 0.15, 0.11), fill(abs(p.x - 0.09 - 0.01 * sin(p.y * 6.0)) - 0.025, 0.003));
	c = mix(c, vec3(0.25, 0.17, 0.12), fill(abs(p.x - 0.9) - 0.02, 0.003) * step(0.2, p.y));
	for (int i = 0; i < 12; i++) {
		vec2 lc = vec2(h(vec2(float(i), 7.0)), 0.15 + 0.6 * h(vec2(float(i), 8.0)));
		c = mix(c, leaf[i % 4], fill(sdE(rot(p - lc, float(i)), vec2(0.0), vec2(0.009, 0.005)), 0.002));
	}
	return c;
}

vec3 art10(vec2 p) {   // a spring orchard in blossom
	vec3 c = mix(vec3(0.93, 0.94, 0.88), vec3(0.6, 0.77, 0.92), smoothstep(0.45, 1.0, p.y));
	c = mix(c, vec3(1.0), cloud(p, vec2(0.7, 0.86), vec2(0.22, 0.05)) * 0.7);
	float far = 0.46 + 0.03 * sin(p.x * 5.0 + 0.5);
	c = mix(c, vec3(0.68, 0.79, 0.52), under(p.y, far));
	float near = 0.3 + 0.03 * sin(p.x * 3.0 + 2.0);
	c = mix(c, mix(vec3(0.42, 0.62, 0.28), vec3(0.56, 0.73, 0.33), n2(p * vec2(20.0, 50.0))), under(p.y, near));
	c = mix(c, vec3(0.98, 0.95, 0.96), step(0.86, n2(p * 110.0)) * under(p.y, near - 0.02));
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float x = 0.14 + fi * 0.24 + 0.03 * sin(fi * 3.0);
		float s = i % 2 == 0 ? 1.0 : 0.62;
		float by = i % 2 == 0 ? near - 0.04 : far - 0.015;
		float t = sdS(p, vec2(x, by), vec2(x, by + 0.15 * s)) - 0.011 * s;
		t = min(t, sdS(p, vec2(x, by + 0.11 * s), vec2(x - 0.06 * s, by + 0.2 * s)) - 0.006 * s);
		t = min(t, sdS(p, vec2(x, by + 0.12 * s), vec2(x + 0.07 * s, by + 0.21 * s)) - 0.006 * s);
		c = mix(c, vec3(0.32, 0.22, 0.18), fill(t, 0.002));
		for (int j = 0; j < 5; j++) {
			float fj = float(j);
			vec2 bc = vec2(x + (fj - 2.0) * 0.045 * s, by + (0.22 + 0.04 * sin(fj * 2.1)) * s);
			float m = fill(sdE(p, bc, vec2(0.065, 0.055) * s) + (n2(p * 60.0 + fi) - 0.5) * 0.025, 0.003);
			vec3 bl = mix(vec3(0.95, 0.7, 0.78), vec3(1.0, 0.95, 0.96), step(0.5, n2(p * 90.0 + fj)));
			c = mix(c, bl * (0.85 + 0.2 * (p.y - bc.y) / (0.055 * s)), m);
		}
	}
	return c;
}

vec3 art11(vec2 p) {   // a town by moonlight
	vec3 c = mix(vec3(0.16, 0.2, 0.38), vec3(0.04, 0.05, 0.15), smoothstep(0.3, 1.0, p.y));
	vec2 g = floor(p * 50.0);
	vec2 f = fract(p * 50.0) - 0.5;
	c = mix(c, vec3(1.0, 0.95, 0.8), step(0.94, h(g)) * fill(length(f) - 0.1 - 0.1 * h(g + 3.0), 0.05) * step(0.5, p.y));
	c += vec3(0.2, 0.2, 0.15) * exp(-length(p - vec2(0.75, 0.8)) * 10.0);
	float moon = fill(length(p - vec2(0.75, 0.8)) - 0.06, 0.003) * (1.0 - fill(length(p - vec2(0.778, 0.818)) - 0.055, 0.003));
	c = mix(c, vec3(1.0, 0.95, 0.75), moon);
	float hx = p.x * 7.0;
	float id = floor(hx);
	float fx = fract(hx);
	float top = 0.3 + 0.2 * h(vec2(id, 5.0));
	float gable = top + 0.07 - abs(fx - 0.5) * 0.14;
	float flt = step(0.65, h(vec2(id, 6.0)));
	float roofline = mix(gable, top + 0.02, flt);
	float chim = step(abs(fx - 0.3), 0.04) * step(0.5, h(vec2(id, 7.0)));
	roofline = max(roofline, (top + 0.1) * chim);
	vec3 house = mix(vec3(0.1, 0.1, 0.18), vec3(0.17, 0.15, 0.24), h(vec2(id, 8.0)));
	c = mix(c, house, under(p.y, roofline));
	c = mix(c, house * 0.7, step(0.97, fx) * under(p.y, roofline));
	vec2 wq = vec2(fx * 4.0, p.y * 18.0);
	vec2 wi = floor(wq);
	vec2 wf = fract(wq);
	float win = step(0.3, wf.x) * step(wf.x, 0.7) * step(0.25, wf.y) * step(wf.y, 0.75) * step(0.55, h(wi + vec2(id * 7.0, 1.0))) * step(p.y, top - 0.03) * step(0.06, p.y);
	c = mix(c, vec3(1.0, 0.8, 0.4), win);
	c = mix(c, vec3(0.12, 0.1, 0.14), under(p.y, 0.05));
	return c;
}

vec3 art12(vec2 p) {   // sunset over the sea
	float hz = 0.42;
	vec3 c = mix(vec3(1.0, 0.62, 0.3), vec3(0.45, 0.3, 0.55), smoothstep(hz, 1.0, p.y));
	c = mix(c, vec3(1.0, 0.85, 0.5), exp(-abs(p.y - hz) * 12.0) * 0.6);
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 cc = vec2(0.2 + 0.22 * fi + 0.1 * h(vec2(fi, 1.0)), 0.6 + 0.08 * fi);
		c = mix(c, mix(vec3(0.97, 0.52, 0.45), vec3(0.55, 0.3, 0.45), fi / 3.0), cloud(p, cc, vec2(0.16, 0.018)) * 0.85);
	}
	c = mix(c, vec3(1.0, 0.92, 0.62), fill(length(p - vec2(0.5, hz)) - 0.07, 0.003) * step(hz, p.y));
	vec3 sea = mix(vec3(0.2, 0.14, 0.3), vec3(0.44, 0.26, 0.36), smoothstep(0.0, hz, p.y));
	sea *= 0.85 + 0.3 * n2(vec2(p.x * 25.0, p.y * 140.0));
	float glit = step(abs(p.x - 0.5), 0.03 + (hz - p.y) * 0.35) * smoothstep(0.55, 0.75, n2(vec2(p.x * 40.0, p.y * 160.0)));
	sea = mix(sea, vec3(1.0, 0.8, 0.45), glit);
	c = mix(c, sea, under(p.y, hz));
	float sail = max(max(abs(p.x - 0.22) - (hz + 0.06 - p.y) * 0.25, hz - 0.004 - p.y), p.y - hz - 0.06);
	c = mix(c, vec3(0.25, 0.15, 0.25), fill(sail, 0.002));
	return c;
}

vec3 art13(vec2 p) {   // a storm at sea, a little boat on the crest
	vec3 c = mix(vec3(0.55, 0.58, 0.56), vec3(0.22, 0.24, 0.28), smoothstep(0.4, 1.0, p.y));
	c = mix(c, vec3(0.13, 0.14, 0.18), smoothstep(0.45, 0.7, fbm(p * vec2(4.0, 7.0) + 2.0)) * smoothstep(0.5, 0.8, p.y));
	c = mix(c, vec3(0.82, 0.84, 0.8), smoothstep(0.62, 0.8, fbm(p * vec2(5.0, 9.0))) * 0.45 * smoothstep(0.45, 0.6, p.y));
	float hz = 0.5;
	vec3 sea = mix(vec3(0.16, 0.26, 0.26), vec3(0.3, 0.4, 0.38), smoothstep(0.0, hz, p.y));
	c = mix(c, sea * (0.85 + 0.25 * n2(vec2(p.x * 20.0, p.y * 90.0))), under(p.y, hz));
	float crest = 0.36 + 0.09 * sin(p.x * 7.0 + 0.8) + 0.03 * sin(p.x * 19.0 + 2.0);
	float body = under(p.y, crest);
	c = mix(c, mix(vec3(0.08, 0.2, 0.2), vec3(0.27, 0.47, 0.43), smoothstep(crest - 0.2, crest, p.y)), body);
	float foam = smoothstep(0.03, 0.0, abs(p.y - crest)) * smoothstep(0.35, 0.6, n2(p * vec2(40.0, 30.0)));
	foam += step(0.78, n2(p * vec2(30.0, 50.0))) * body * smoothstep(crest - 0.15, crest, p.y) * 0.8;
	c = mix(c, vec3(0.92, 0.94, 0.9), clamp(foam, 0.0, 1.0));
	float bx = 0.68;
	float by = 0.36 + 0.09 * sin(bx * 7.0 + 0.8) + 0.03 * sin(bx * 19.0 + 2.0) + 0.012;
	vec2 bp = rot(p - vec2(bx, by), 0.35);
	c = mix(c, vec3(0.25, 0.15, 0.1), fill(max(abs(bp.x) - (0.045 + bp.y * 0.6), abs(bp.y) - 0.015), 0.002));
	c = mix(c, vec3(0.2, 0.15, 0.12), fill(sdS(bp, vec2(0.0, 0.015), vec2(0.0, 0.12)) - 0.002, 0.001));
	c = mix(c, vec3(0.75, 0.28, 0.2), step(0.004, bp.x) * step(0.03, bp.y) * step(bp.x, (0.12 - bp.y) / 0.09 * 0.05));
	return c;
}

float ridge(float x, float f, float o) { return pow(1.0 - abs(fract(x * f + o) * 2.0 - 1.0), 1.4) + 0.12 * (n2(vec2(x * 18.0, o)) - 0.5); }
vec3 mtn(vec2 p) {
	vec3 c = mix(vec3(1.0, 0.8, 0.64), vec3(0.52, 0.66, 0.88), smoothstep(0.45, 1.0, p.y));
	c += vec3(0.25, 0.12, 0.0) * exp(-length((p - vec2(0.3, 0.55)) * vec2(1.0, 3.0)) * 4.0);
	float rf = 0.56 + 0.12 * ridge(p.x, 2.3, 0.6);
	c = mix(c, mix(vec3(0.62, 0.62, 0.76), vec3(0.86, 0.82, 0.88), smoothstep(rf - 0.05, rf - 0.02, p.y)), under(p.y, rf));
	float r = 0.5 + 0.2 * ridge(p.x, 1.5, 0.15);
	float lit = step(fract(p.x * 1.5 + 0.15 + (r - p.y) * 0.5), 0.5);
	vec3 rock = mix(vec3(0.3, 0.31, 0.44), vec3(0.5, 0.46, 0.56), lit);
	float snow = smoothstep(r - 0.085, r - 0.07, p.y + 0.03 * (n2(vec2(p.x * 30.0, 2.0)) - 0.5)) * step(0.6, p.y);
	rock = mix(rock, mix(vec3(0.74, 0.77, 0.9), vec3(1.0, 0.93, 0.9), lit), snow);
	c = mix(c, rock, under(p.y, r));
	float r2 = 0.47 + 0.04 * sin(p.x * 9.0 + 1.0) + 0.02 * n2(vec2(p.x * 30.0, 0.0));
	c = mix(c, vec3(0.26, 0.34, 0.33), under(p.y, r2));
	float tx = fract(p.x * 22.0) - 0.5;
	float th = 0.04 + 0.05 * h(vec2(floor(p.x * 22.0), 3.0));
	c = mix(c, vec3(0.1, 0.18, 0.14), step(abs(tx), 0.5 * (1.0 - (p.y - 0.39) / th)) * step(0.39, p.y));
	return c;
}
vec3 art14(vec2 p) {   // a mountain lake at dawn
	float lake = 0.39;
	if (p.y >= lake) {
		return mtn(p);
	}
	vec3 c = mtn(vec2(p.x + 0.004 * sin(p.y * 180.0), 2.0 * lake - p.y)) * vec3(0.72, 0.8, 0.9);
	c = mix(c, vec3(0.88, 0.88, 0.92), smoothstep(0.75, 0.85, n2(vec2(p.x * 10.0, p.y * 200.0))) * 0.4);
	c = mix(c, vec3(0.22, 0.24, 0.17), under(p.y, 0.08 + 0.03 * sin(p.x * 8.0)));
	return c;
}

vec3 cameo(vec2 p, vec3 field, vec3 ground, vec3 rim) {
	vec3 c = field * (0.88 + 0.2 * n2(p * 8.0));
	float o = sdE(p, vec2(0.5, 0.5), vec2(0.3, 0.38));
	c = mix(c, rim * (0.8 + 0.35 * smoothstep(0.6, 0.3, p.x + (0.5 - p.y))), fill(o - 0.022, 0.003));
	c = mix(c, ground * (1.05 - 0.3 * length(p - vec2(0.45, 0.6))), fill(o, 0.003));
	return c;
}
float in_oval(vec2 p) { return fill(sdE(p, vec2(0.5, 0.5), vec2(0.3, 0.38)), 0.003); }
// A head and shoulders in profile, facing +x, as a mask: the skull, the face's front edge as a curve (brow, nose n,
// lips, chin k, the forehead sloping back), the jaw back to the neck, the neck, the shoulders.
float profile(vec2 p, float n, float k) {
	float y = p.y;
	float front = 0.565;
	front = mix(front, 0.578, smoothstep(0.64, 0.6, y));            // the brow
	front = mix(front, 0.572, smoothstep(0.6, 0.586, y));           // the bridge of the nose
	front = mix(front, 0.572 + n, smoothstep(0.586, 0.562, y));     // its tip
	front = mix(front, 0.584, smoothstep(0.562, 0.549, y));
	front = mix(front, 0.592, smoothstep(0.549, 0.533, y));         // the lips
	front = mix(front, 0.584, smoothstep(0.533, 0.523, y));
	front = mix(front, 0.589, smoothstep(0.523, 0.511, y));
	front = mix(front, 0.578, smoothstep(0.511, 0.497, y));
	front = mix(front, 0.578 + k, smoothstep(0.497, 0.479, y));     // the chin
	front = mix(front, 0.55, smoothstep(0.479, 0.462, y));
	front -= 12.0 * pow(max(y - 0.64, 0.0), 2.0);
	float m = fill(p.x - front, 0.002) * step(0.462, y) * step(y, 0.68) * step(0.44, p.x);
	m = max(m, fill(sdE(p, vec2(0.47, 0.585), vec2(0.1, 0.11)), 0.002));
	m = max(m, fill(p.x - (0.54 + (y - 0.42) * 0.9), 0.002) * step(0.4, y) * step(y, 0.475) * step(0.44, p.x));
	m = max(m, fill(sdB(p, vec2(0.485, 0.39), vec2(0.052, 0.07)), 0.002));
	m = max(m, fill(sdE(p, vec2(0.48, 0.31), vec2(0.11, 0.06)), 0.003));
	return max(m, fill(sdE(p, vec2(0.47, 0.21), vec2(0.21, 0.11)), 0.003));
}
vec3 art15(vec2 p) {   // a lady's silhouette in an oval
	vec3 c = cameo(p, vec3(0.2, 0.32, 0.26), vec3(0.93, 0.88, 0.76), vec3(0.8, 0.64, 0.3));
	float m = profile(p, 0.026, 0.006);
	m = max(m, fill(sdE(p, vec2(0.45, 0.63), vec2(0.115, 0.085)), 0.002));
	m = max(m, fill(sdE(p, vec2(0.37, 0.68), vec2(0.05, 0.048)), 0.002));
	m = max(m, fill(sdE(rot(p - vec2(0.4, 0.55), 0.4), vec2(0.0), vec2(0.012, 0.05)), 0.002));
	c = mix(c, vec3(0.08, 0.07, 0.07), m * in_oval(p));
	c = mix(c, vec3(0.62, 0.16, 0.2), fill(sdE(p, vec2(0.41, 0.705), vec2(0.022, 0.012)), 0.002) * in_oval(p));
	return c;
}

vec3 art16(vec2 p) {   // a gentleman in a top hat
	vec3 c = cameo(p, vec3(0.18, 0.22, 0.36), vec3(0.9, 0.88, 0.8), vec3(0.76, 0.6, 0.3));
	float m = profile(p, 0.036, 0.014);
	m = max(m, fill(sdB(p, vec2(0.475, 0.675), vec2(0.135, 0.008)), 0.002));
	m = max(m, fill(sdB(p, vec2(0.47, 0.76), vec2(0.08, 0.085)), 0.002));
	m = max(m, fill(sdE(p, vec2(0.455, 0.52), vec2(0.02, 0.06)), 0.002));
	c = mix(c, vec3(0.07, 0.07, 0.08), m * in_oval(p));
	c = mix(c, vec3(0.92, 0.9, 0.86), fill(max(sdB(p, vec2(0.545, 0.385), vec2(0.03, 0.03)), p.y - 0.41 + (p.x - 0.52) * 0.9), 0.0015) * in_oval(p));
	return c;
}

vec3 art29(vec2 p) {   // a horned silhouette in an oval
	vec3 c = cameo(p, vec3(0.3, 0.05, 0.06), vec3(0.86, 0.55, 0.45), vec3(0.22, 0.17, 0.14));
	float m = profile(p, 0.03, 0.01);
	m = max(m, fill(sdE(rot(p - vec2(0.585, 0.45), -0.25), vec2(0.0), vec2(0.014, 0.04)), 0.002));
	m = max(m, fill(sdE(rot(p - vec2(0.43, 0.6), 0.5), vec2(0.0), vec2(0.013, 0.05)), 0.002));
	vec2 hc = vec2(0.44, 0.665);
	float a = atan(p.y - hc.y, p.x - hc.x);
	float t = clamp((a - 0.2) / 2.5, 0.0, 1.0);
	m = max(m, fill(abs(length(p - hc) - 0.085) - 0.034 * (1.0 - t) - 0.002, 0.002) * step(0.2, a) * step(a, 2.7));
	c = mix(c, vec3(0.08, 0.02, 0.03), m * in_oval(p));
	c = mix(c, vec3(1.0, 0.55, 0.1), fill(length(p - vec2(0.545, 0.585)) - 0.007, 0.002) * in_oval(p));
	return c;
}

vec3 flower(vec3 c, vec2 p, vec2 cc, float r, float tilt) {
	vec2 q = rot(p - cc, tilt) / vec2(r, r * 0.85);
	float a = atan(q.y, q.x);
	float l = length(q);
	c = mix(c, mix(vec3(0.92, 0.66, 0.08), vec3(1.0, 0.86, 0.28), abs(sin(a * 7.0))), fill(l - 0.72 - 0.28 * abs(cos(a * 7.0)), 0.04));
	c = mix(c, vec3(0.35, 0.2, 0.08) * (0.8 + 0.4 * step(0.5, fract(l * 12.0 + a))), fill(l - 0.38, 0.04));
	return c;
}
vec3 art17(vec2 p) {   // sunflowers in a pot
	vec3 c = mix(vec3(0.4, 0.56, 0.68), vec3(0.3, 0.45, 0.6), p.y);
	c = mix(c, vec3(0.55, 0.38, 0.22), under(p.y, 0.2));
	vec3 stem = vec3(0.28, 0.42, 0.18);
	c = mix(c, stem, fill(sdS(p, vec2(0.5, 0.3), vec2(0.34, 0.66)) - 0.008, 0.002));
	c = mix(c, stem, fill(sdS(p, vec2(0.5, 0.3), vec2(0.56, 0.76)) - 0.008, 0.002));
	c = mix(c, stem, fill(sdS(p, vec2(0.5, 0.3), vec2(0.71, 0.55)) - 0.008, 0.002));
	c = mix(c, vec3(0.32, 0.5, 0.2), fill(sdE(rot(p - vec2(0.41, 0.45), 0.6), vec2(0.0), vec2(0.07, 0.025)), 0.003));
	c = mix(c, vec3(0.3, 0.46, 0.18), fill(sdE(rot(p - vec2(0.62, 0.42), -0.5), vec2(0.0), vec2(0.07, 0.025)), 0.003));
	c = flower(c, p, vec2(0.34, 0.66), 0.11, 0.3);
	c = flower(c, p, vec2(0.56, 0.76), 0.12, -0.1);
	c = flower(c, p, vec2(0.71, 0.55), 0.1, -0.5);
	float pot = max(abs(p.x - 0.5) - (0.1 + (p.y - 0.12) * 0.3), abs(p.y - 0.22) - 0.1);
	c = mix(c, vec3(0.78, 0.4, 0.22) * (0.8 + 0.4 * smoothstep(0.6, 0.4, p.x)), fill(pot, 0.003));
	c = mix(c, vec3(0.7, 0.34, 0.18), fill(sdB(p, vec2(0.5, 0.33), vec2(0.15, 0.022)), 0.003));
	return c;
}

vec3 rose(vec3 c, vec2 p, vec2 cc, float r, vec3 col) {
	vec2 q = (p - cc) / r;
	float l = length(q);
	float a = atan(q.y, q.x);
	float sp = fract(l * 3.2 - a / 6.2832 + 0.15 * sin(a * 3.0));
	vec3 rc = col * (0.55 + 0.55 * smoothstep(0.0, 0.5, sp)) * (1.05 - 0.35 * l);
	return mix(c, rc, fill(l - 1.0 - 0.08 * sin(a * 5.0), 0.06));
}
vec3 art18(vec2 p) {   // roses on a dark ground
	vec3 c = mix(vec3(0.08, 0.1, 0.08), vec3(0.17, 0.19, 0.14), p.y);
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float an = fi * 0.9 + 0.3;
		vec2 q = rot(p - vec2(0.5, 0.48) - 0.25 * vec2(cos(an), sin(an) * 0.8), -an);
		c = mix(c, vec3(0.16, 0.32, 0.16) * (0.75 + 0.4 * step(0.0, q.y)), fill(sdE(q, vec2(0.0), vec2(0.08, 0.03)), 0.003));
	}
	c = rose(c, p, vec2(0.38, 0.56), 0.1, vec3(0.78, 0.08, 0.12));
	c = rose(c, p, vec2(0.6, 0.6), 0.11, vec3(0.86, 0.12, 0.15));
	c = rose(c, p, vec2(0.5, 0.4), 0.1, vec3(0.95, 0.58, 0.62));
	c = rose(c, p, vec2(0.68, 0.38), 0.07, vec3(0.72, 0.06, 0.1));
	c = rose(c, p, vec2(0.3, 0.36), 0.07, vec3(0.97, 0.88, 0.82));
	return c;
}

vec3 art19(vec2 p) {   // a stone bridge over a river, the town beyond
	vec3 c = mix(vec3(0.93, 0.9, 0.84), vec3(0.58, 0.72, 0.88), smoothstep(0.4, 1.0, p.y));
	c = mix(c, vec3(1.0), cloud(p, vec2(0.3, 0.85), vec2(0.2, 0.05)) * 0.7);
	float hx = p.x * 11.0;
	float id = floor(hx);
	float fx = fract(hx);
	float top = 0.5 + 0.08 * h(vec2(id, 2.0));
	vec3 wallc = mix(vec3(0.88, 0.77, 0.6), vec3(0.82, 0.6, 0.5), h(vec2(id, 3.0)));
	float tw = fill(sdB(p, vec2(0.3, 0.6), vec2(0.022, 0.14)), 0.002) + fill(max(abs(p.x - 0.3) - (0.84 - p.y) * 0.25, 0.74 - p.y), 0.002);
	c = mix(c, vec3(0.7, 0.62, 0.52), clamp(tw, 0.0, 1.0));
	c = mix(c, vec3(0.5, 0.62, 0.55), fill(max(length(p - vec2(0.68, 0.6)) - 0.07, 0.6 - p.y), 0.002));
	c = mix(c, vec3(0.86, 0.8, 0.7), fill(sdB(p, vec2(0.68, 0.57), vec2(0.075, 0.04)), 0.002));
	c = mix(c, vec3(0.62, 0.3, 0.22), under(p.y, top + 0.04 - abs(fx - 0.5) * 0.08) * step(top, p.y));
	c = mix(c, wallc, under(p.y, top));
	c = mix(c, vec3(0.3, 0.26, 0.28), step(0.4, fx) * step(fx, 0.6) * step(0.5, fract(p.y * 30.0)) * step(p.y, top - 0.02) * step(0.4, p.y));
	float bank = 0.37;
	c = mix(c, vec3(0.62, 0.56, 0.48), under(p.y, bank + 0.02));
	vec3 water = mix(vec3(0.42, 0.56, 0.62), vec3(0.64, 0.72, 0.76), n2(vec2(p.x * 8.0, p.y * 120.0)));
	water = mix(water, wallc * 0.8, step(0.25, p.y) * 0.4 * n2(vec2(p.x * 30.0, p.y * 90.0)));
	c = mix(c, water, under(p.y, bank));
	float arch = 0.0;
	for (int i = 0; i < 3; i++) {
		arch = max(arch, fill(sdE(p, vec2(0.22 + 0.28 * float(i), 0.18), vec2(0.105, 0.11)), 0.002));
	}
	float br = step(0.12, p.y) * under(p.y, 0.32) * (1.0 - arch);
	c = mix(c, vec3(0.74, 0.64, 0.52) * (0.9 + 0.2 * n2(p * vec2(40.0, 10.0))), br);
	c = mix(c, vec3(0.6, 0.5, 0.4), step(0.32, p.y) * under(p.y, 0.345));
	c = mix(c, c * 0.65, arch * step(0.12, p.y) * smoothstep(0.12, 0.28, p.y));
	return c;
}

vec3 art20(vec2 p) {   // bands of colour and a sun
	vec3 cols[5] = vec3[](vec3(0.12, 0.3, 0.36), vec3(0.2, 0.5, 0.5), vec3(0.86, 0.7, 0.42), vec3(0.88, 0.5, 0.42), vec3(0.96, 0.88, 0.75));
	float y = p.y + 0.05 * sin(p.x * 6.0 + p.y * 3.0) + 0.02 * sin(p.x * 17.0);
	int b = int(clamp(floor(y * 5.0), 0.0, 4.0));
	vec3 c = cols[b];
	c = mix(c, cols[min(b + 1, 4)], smoothstep(0.8, 1.0, fract(y * 5.0)) * 0.6);
	c = mix(c, vec3(0.96, 0.76, 0.3), fill(length(p - vec2(0.68, 0.62)) - 0.14, 0.004) * 0.85);
	c = mix(c, vec3(0.15, 0.15, 0.2), fill(abs(length(p - vec2(0.3, 0.3)) - 0.11) - 0.006, 0.003));
	return c;
}

vec3 art21(vec2 p) {   // circles and lines
	vec3 c = vec3(0.93, 0.89, 0.8);
	vec3 cols[5] = vec3[](vec3(0.85, 0.3, 0.2), vec3(0.2, 0.35, 0.65), vec3(0.95, 0.75, 0.2), vec3(0.15, 0.5, 0.4), vec3(0.4, 0.2, 0.45));
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		vec2 cc = vec2(0.15 + 0.7 * h(vec2(fi, 11.0)), 0.15 + 0.7 * h(vec2(fi, 12.0)));
		float r = 0.05 + 0.13 * h(vec2(fi, 13.0));
		c = mix(c, c * cols[i % 5] * 1.3, fill(length(p - cc) - r, 0.003) * 0.75);
	}
	c = mix(c, vec3(0.1), fill(abs(dot(p - vec2(0.2, 0.1), normalize(vec2(-0.6, 0.8)))) - 0.004, 0.002));
	c = mix(c, vec3(0.1), fill(sdS(p, vec2(0.15, 0.8), vec2(0.85, 0.55)) - 0.003, 0.002));
	return c;
}

vec3 art22(vec2 p) {   // an angel standing in the clouds
	vec3 c = mix(vec3(1.0, 0.82, 0.5), vec3(0.3, 0.45, 0.78), smoothstep(0.25, 0.95, p.y));
	vec2 hd = vec2(0.5, 0.63);
	c = mix(c, vec3(1.0, 0.93, 0.7), rays(p, hd, 12.0) * 0.35 * smoothstep(0.05, 0.3, length(p - hd)));
	c += vec3(0.35, 0.28, 0.1) * exp(-length(p - hd) * 6.0);
	for (int s = 0; s < 2; s++) {
		float sd = float(s) * 2.0 - 1.0;
		vec2 q = rot(p - vec2(0.5 + sd * 0.11, 0.55), sd * 0.45);
		float w = sdE(q, vec2(0.0), vec2(0.065, 0.17));
		float fe = step(0.5, fract((q.y + abs(q.x) * 0.6) * 28.0));
		vec3 wc = mix(vec3(0.98, 0.96, 0.9), vec3(0.72, 0.74, 0.84), fe * 0.4 + smoothstep(0.1, -0.15, q.y) * 0.35);
		c = mix(c, vec3(0.62, 0.55, 0.45), fill(w - 0.006, 0.003));
		c = mix(c, wc, fill(w, 0.003));
	}
	float robe = max(abs(p.x - 0.5) - (0.04 + (0.58 - p.y) * 0.22), max(p.y - 0.585, 0.15 - p.y));
	vec3 rc = mix(vec3(0.99, 0.97, 0.93), vec3(0.6, 0.66, 0.82), smoothstep(-0.03, 0.07, p.x - 0.5)) * (0.88 + 0.12 * sin(p.x * 120.0 + p.y * 10.0));
	c = mix(c, vec3(0.55, 0.5, 0.45), fill(robe - 0.005, 0.003));
	c = mix(c, rc, fill(robe, 0.003));
	c = mix(c, vec3(0.92, 0.72, 0.28), fill(abs(p.y - 0.555) - 0.006, 0.002) * fill(robe, 0.003));
	c = mix(c, vec3(1.0, 0.82, 0.35), fill(length(p - hd) - 0.054, 0.003));
	c = mix(c, vec3(0.95, 0.8, 0.65), fill(length(p - hd) - 0.032, 0.002));
	c = mix(c, vec3(0.86, 0.66, 0.3), fill(max(length(p - hd - vec2(0.0, 0.006)) - 0.034, hd.y + 0.004 - p.y), 0.002));
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		vec2 cc = vec2(0.08 + 0.17 * fi, 0.16 + 0.04 * sin(fi * 2.0));
		vec3 cl = mix(vec3(0.82, 0.74, 0.78), vec3(1.0, 0.97, 0.94), smoothstep(cc.y - 0.06, cc.y + 0.04, p.y));
		c = mix(c, cl, cloud(p, cc, vec2(0.14, 0.08)));
	}
	return c;
}

vec3 art23(vec2 p) {   // a dove with a sprig, flying through sunbeams
	vec3 c = mix(vec3(0.92, 0.9, 0.8), vec3(0.28, 0.48, 0.8), smoothstep(0.15, 0.95, p.y));
	c = mix(c, vec3(1.0, 0.96, 0.8), rays(p, vec2(0.5, 1.1), 16.0) * 0.3);
	c = mix(c, vec3(1.0), cloud(p, vec2(0.25, 0.18), vec2(0.25, 0.08)) * 0.9);
	c = mix(c, vec3(0.98, 0.97, 0.99), cloud(p, vec2(0.75, 0.12), vec2(0.25, 0.07)) * 0.9);
	vec2 b = vec2(0.47, 0.52);
	c = mix(c, vec3(0.78, 0.8, 0.86), fill(sdE(rot(p - b - vec2(0.02, -0.06), -0.5), vec2(0.0), vec2(0.04, 0.12)), 0.003));
	c = mix(c, vec3(0.96, 0.96, 0.98), fill(sdE(rot(p - b, 0.15), vec2(0.0), vec2(0.13, 0.05)), 0.003));
	c = mix(c, vec3(0.92, 0.93, 0.95), fill(sdE(rot(p - b - vec2(-0.14, -0.015), 0.35), vec2(0.0), vec2(0.07, 0.03)), 0.003));
	c = mix(c, vec3(0.97, 0.97, 0.99), fill(length(p - b - vec2(0.12, 0.045)) - 0.036, 0.002));
	c = mix(c, vec3(0.1), fill(length(p - b - vec2(0.13, 0.055)) - 0.006, 0.001));
	c = mix(c, vec3(0.95, 0.6, 0.2), fill(max(abs(p.y - b.y - 0.045) - (0.19 + b.x - p.x) * 0.25, p.x - b.x - 0.19), 0.001) * step(b.x + 0.15, p.x));
	vec2 wq = rot(p - b - vec2(-0.01, 0.1), 0.45);
	float wing = sdE(wq, vec2(0.0), vec2(0.05, 0.14));
	c = mix(c, mix(vec3(1.0), vec3(0.86, 0.87, 0.9), step(0.5, fract(wq.y * 24.0)) * 0.6), fill(wing, 0.003));
	vec2 s0 = b + vec2(0.17, 0.03);
	c = mix(c, vec3(0.3, 0.4, 0.2), fill(sdS(p, s0, s0 + vec2(0.07, -0.06)) - 0.003, 0.001));
	for (int i = 0; i < 4; i++) {
		vec2 lc = s0 + vec2(0.02 + 0.016 * float(i), -0.016 - 0.014 * float(i)) + vec2(0.0, 0.012 * float(i % 2 * 2 - 1));
		c = mix(c, vec3(0.38, 0.55, 0.28), fill(sdE(rot(p - lc, 0.7), vec2(0.0), vec2(0.014, 0.006)), 0.001));
	}
	return c;
}

vec3 art24(vec2 p) {   // a lava river between black crags
	vec3 c = mix(vec3(0.95, 0.42, 0.12), vec3(0.18, 0.04, 0.06), smoothstep(0.35, 1.0, p.y));
	c = mix(c, vec3(0.3, 0.06, 0.06), smoothstep(0.5, 0.7, fbm(p * vec2(4.0, 8.0) + 1.0)) * smoothstep(0.5, 0.75, p.y) * 0.7);
	float far = 0.42 + 0.08 * abs(sin(p.x * 9.0)) + 0.03 * n2(vec2(p.x * 25.0, 1.0));
	c = mix(c, vec3(0.28, 0.08, 0.07), under(p.y, far));
	float cx = 0.5 + 0.1 * sin(p.y * 9.0 + 1.0);
	float wid = 0.015 + (0.44 - p.y) * 0.35;
	vec3 lv = mix(vec3(1.0, 0.86, 0.32), vec3(0.95, 0.35, 0.05), smoothstep(0.0, wid, abs(p.x - cx)));
	lv = mix(lv, vec3(0.25, 0.06, 0.04), smoothstep(0.55, 0.65, n2(p * vec2(30.0, 50.0))) * 0.8);
	c += vec3(0.5, 0.15, 0.02) * exp(-max(abs(p.x - cx) - wid, 0.0) * 25.0) * under(p.y, 0.44) * 0.6;
	c = mix(c, lv, fill(abs(p.x - cx) - wid, 0.004) * under(p.y, 0.44));
	float left = p.x - (0.28 - p.y * 0.25 + 0.04 * (n2(vec2(p.y * 18.0, 3.0)) - 0.5));
	float right = (0.76 + p.y * 0.2 + 0.04 * (n2(vec2(p.y * 18.0, 5.0)) - 0.5)) - p.x;
	c = mix(c, vec3(0.1, 0.04, 0.05), fill(left, 0.003) * under(p.y, 0.76 + 0.04 * sin(p.x * 30.0)));
	c = mix(c, vec3(0.12, 0.05, 0.05), fill(right, 0.003) * under(p.y, 0.66 + 0.03 * sin(p.x * 25.0)));
	vec2 f = vec2(0.1, 0.78 + 0.04 * sin(3.0));
	float fig = min(sdE(p, f + vec2(0.0, 0.03), vec2(0.012, 0.03)), length(p - f - vec2(0.0, 0.07)) - 0.011);
	fig = min(fig, sdS(p, f + vec2(-0.006, 0.078), f + vec2(-0.014, 0.095)) - 0.002);
	fig = min(fig, sdS(p, f + vec2(0.006, 0.078), f + vec2(0.014, 0.095)) - 0.002);
	c = mix(c, vec3(0.06, 0.02, 0.03), fill(fig, 0.0015));
	return c;
}

vec3 art25(vec2 p) {   // a skull, a book and a candle
	vec3 c = vec3(0.11, 0.08, 0.06) + vec3(0.26, 0.17, 0.07) * exp(-length(p - vec2(0.7, 0.56)) * 4.0);
	c = mix(c, vec3(0.3, 0.18, 0.1) * (0.8 + 0.3 * n2(p * vec2(4.0, 60.0))), under(p.y, 0.24));
	float lit = 0.7 + 0.45 * smoothstep(0.2, 0.6, p.x);
	c = mix(c, vec3(0.42, 0.12, 0.08) * lit, fill(sdB(p, vec2(0.38, 0.285), vec2(0.21, 0.045)), 0.002));
	c = mix(c, vec3(0.9, 0.84, 0.7) * lit, fill(sdB(p, vec2(0.395, 0.285), vec2(0.19, 0.03)), 0.002) * step(0.4, fract(p.y * 90.0)));
	float sk = min(sdE(p, vec2(0.38, 0.47), vec2(0.13, 0.115)), sdB(p, vec2(0.34, 0.385), vec2(0.075, 0.05)) - 0.01);
	vec3 bone = vec3(0.86, 0.8, 0.66) * (0.6 + 0.5 * smoothstep(0.25, 0.5, p.x));
	c = mix(c, bone, fill(sk, 0.002));
	c = mix(c, vec3(0.1, 0.07, 0.05), fill(sdE(p, vec2(0.3, 0.44), vec2(0.03, 0.032)), 0.002));
	c = mix(c, vec3(0.1, 0.07, 0.05), fill(sdE(p, vec2(0.4, 0.44), vec2(0.03, 0.032)), 0.002));
	c = mix(c, vec3(0.1, 0.07, 0.05), fill(max(abs(p.x - 0.35) - (0.41 - p.y) * 0.4, max(p.y - 0.41, 0.38 - p.y)), 0.0015));
	c = mix(c, bone * 0.55, step(0.6, fract(p.x * 70.0)) * step(abs(p.y - 0.352), 0.012) * step(abs(p.x - 0.34), 0.06));
	c = mix(c, vec3(0.45, 0.35, 0.15), fill(sdE(p, vec2(0.7, 0.245), vec2(0.075, 0.016)), 0.002));
	c = mix(c, vec3(0.93, 0.88, 0.75) * (0.75 + 0.35 * smoothstep(0.73, 0.68, p.x)), fill(sdB(p, vec2(0.7, 0.36), vec2(0.028, 0.11)), 0.002));
	c = mix(c, vec3(0.93, 0.88, 0.75), fill(sdE(p, vec2(0.68, 0.43), vec2(0.008, 0.03)), 0.002));
	c = mix(c, vec3(0.15), fill(sdB(p, vec2(0.7, 0.48), vec2(0.002, 0.012)), 0.001));
	c += vec3(0.6, 0.4, 0.1) * exp(-length((p - vec2(0.7, 0.52)) * vec2(1.0, 0.6)) * 20.0);
	c = mix(c, vec3(1.0, 0.92, 0.6), fill(sdE(p, vec2(0.7, 0.52), vec2(0.012, 0.03)), 0.002));
	return c;
}

vec3 art26(vec2 p) {   // a windmill over tulip fields
	vec3 c = mix(vec3(0.9, 0.93, 0.95), vec3(0.5, 0.68, 0.9), smoothstep(0.45, 1.0, p.y));
	c = mix(c, vec3(1.0), cloud(p, vec2(0.25, 0.8), vec2(0.18, 0.05)) * 0.8);
	c = mix(c, vec3(1.0), cloud(p, vec2(0.8, 0.9), vec2(0.12, 0.035)) * 0.7);
	float hz = 0.48;
	float d = (p.x - 0.42) / max(hz - p.y + 0.03, 0.03);
	vec3 tul[5] = vec3[](vec3(0.88, 0.15, 0.15), vec3(0.98, 0.8, 0.2), vec3(0.92, 0.45, 0.6), vec3(0.6, 0.25, 0.6), vec3(0.4, 0.6, 0.25));
	vec3 fc = tul[int(mod(floor(d * 2.5), 5.0))];
	fc = mix(fc, vec3(0.45, 0.62, 0.32), smoothstep(0.2, hz, p.y) * 0.6);
	fc *= 0.85 + 0.25 * n2(vec2(d * 3.0, p.y * 80.0));
	c = mix(c, fc, under(p.y, hz));
	c = mix(c, vec3(0.3, 0.48, 0.28), under(abs(p.y - hz + 0.005), 0.008));
	vec2 m = vec2(0.7, hz);
	float tower = max(abs(p.x - m.x) - (0.045 - (p.y - m.y) * 0.12), max(m.y - 0.01 - p.y, p.y - m.y - 0.17));
	c = mix(c, vec3(0.45, 0.32, 0.25) * (0.8 + 0.3 * smoothstep(m.x + 0.03, m.x - 0.03, p.x)), fill(tower, 0.002));
	c = mix(c, vec3(0.2, 0.15, 0.12), fill(sdB(p, m + vec2(0.0, 0.02), vec2(0.012, 0.022)), 0.001));
	c = mix(c, vec3(0.3, 0.28, 0.3), fill(sdE(p, m + vec2(0.0, 0.17), vec2(0.032, 0.026)), 0.002));
	vec2 hub = m + vec2(0.0, 0.17);
	for (int i = 0; i < 4; i++) {
		vec2 q = rot(p - hub, -(0.4 + float(i) * 1.5708));
		float arm = sdB(q, vec2(0.1, 0.0), vec2(0.095, 0.0035));
		float sail = sdB(q, vec2(0.11, 0.012), vec2(0.075, 0.012));
		vec3 sc = mix(vec3(0.92, 0.88, 0.8), vec3(0.35, 0.3, 0.28), step(0.75, fract(q.x * 70.0)) + step(0.75, fract(q.y * 70.0 + 0.5)) * 0.5);
		c = mix(c, clamp(sc, 0.0, 1.0), fill(sail, 0.0015));
		c = mix(c, vec3(0.3, 0.24, 0.2), fill(arm, 0.0015));
	}
	return c;
}

vec3 harbour(vec2 p) {
	vec3 c = mix(vec3(0.98, 0.7, 0.45), vec3(0.3, 0.42, 0.6), smoothstep(0.4, 1.0, p.y));
	float hx = (p.x - 0.35) * 8.0;
	float id = floor(hx);
	float fx = fract(hx);
	float top = 0.5 + 0.08 * h(vec2(id, 1.0));
	float st = top + 0.05 * step(abs(fx - 0.5), 0.17) + 0.025 * step(abs(fx - 0.5), 0.33) + 0.012 * step(abs(fx - 0.5), 0.45);
	vec3 hc = mix(mix(vec3(0.75, 0.35, 0.25), vec3(0.85, 0.7, 0.45), h(vec2(id, 2.0))), vec3(0.35, 0.45, 0.5), step(0.7, h(vec2(id, 3.0)))) * 0.72;
	float houses = under(p.y, st) * step(0.35, p.x);
	c = mix(c, hc * (0.85 + 0.15 * step(0.06, fx)), houses);
	vec2 wq = vec2(fx * 3.0, p.y * 28.0);
	float win = step(0.3, fract(wq.x)) * step(fract(wq.x), 0.7) * step(0.3, fract(wq.y)) * step(fract(wq.y), 0.75) * step(0.5, h(floor(wq) + id * 5.0)) * step(p.y, top - 0.02) * houses;
	return mix(c, vec3(1.0, 0.82, 0.45), win);
}
vec3 art27(vec2 p) {   // a harbour at dusk
	float q = 0.36;
	vec3 c = harbour(p);
	c = mix(c, vec3(0.32, 0.28, 0.27), step(0.35, p.x) * step(q - 0.03, p.y) * under(p.y, q));
	if (p.y < q - 0.03) {
		float wy = 2.0 * (q - 0.03) - p.y;
		vec3 r = harbour(vec2(p.x + 0.01 * sin(p.y * 160.0), wy)) * vec3(0.6, 0.65, 0.75);
		c = mix(r, vec3(0.2, 0.25, 0.35), 0.3 + 0.3 * n2(vec2(p.x * 10.0, p.y * 150.0)));
	}
	for (int i = 0; i < 4; i++) {
		vec2 l = vec2(0.42 + 0.15 * float(i), q + 0.04);
		c = mix(c, vec3(0.15, 0.12, 0.12), fill(sdB(p, l - vec2(0.0, 0.02), vec2(0.002, 0.02)), 0.001));
		c = mix(c, vec3(1.0, 0.85, 0.5), fill(length(p - l) - 0.008, 0.002));
		c += vec3(0.5, 0.35, 0.1) * step(abs(p.x - l.x), 0.006) * step(p.y, q - 0.04) * step(0.08, p.y) * step(0.5, n2(vec2(p.x * 40.0, p.y * 120.0))) * 0.8;
	}
	for (int i = 0; i < 2; i++) {
		vec2 bc = vec2(0.12 + 0.13 * float(i), 0.2 + 0.05 * float(i));
		c = mix(c, vec3(0.2, 0.14, 0.12), fill(max(abs(p.x - bc.x) - (0.06 + (p.y - bc.y) * 0.8), abs(p.y - bc.y) - 0.015), 0.002));
		c = mix(c, vec3(0.2, 0.15, 0.12), fill(sdS(p, bc + vec2(0.0, 0.015), bc + vec2(0.0, 0.2)) - 0.002, 0.001));
		c = mix(c, vec3(0.85, 0.8, 0.7), fill(sdB(p, bc + vec2(0.025, 0.08), vec2(0.022, 0.006)), 0.001));
	}
	return c;
}

vec3 art28(vec2 p) {   // a cat asleep on a cushion
	vec3 c = mix(vec3(0.62, 0.5, 0.36), vec3(0.72, 0.6, 0.44), p.y) * (0.95 + 0.05 * step(0.5, fract(p.x * 10.0)));
	c = mix(c, vec3(0.38, 0.26, 0.18), under(p.y, 0.2));
	float cu = sdE(p, vec2(0.5, 0.3), vec2(0.36, 0.12));
	c = mix(c, vec3(0.62, 0.12, 0.15) * (0.75 + 0.35 * smoothstep(0.2, 0.42, p.y)), fill(cu, 0.004));
	c = mix(c, vec3(0.85, 0.66, 0.3), fill(abs(cu) - 0.004, 0.002));
	c = mix(c, vec3(0.85, 0.66, 0.3), fill(sdE(p, vec2(0.15, 0.24), vec2(0.015, 0.03)), 0.002) + fill(sdE(p, vec2(0.85, 0.24), vec2(0.015, 0.03)), 0.002));
	vec2 b = vec2(0.53, 0.43);
	float body = sdE(p, b, vec2(0.2, 0.11));
	vec3 fur = mix(vec3(0.66, 0.6, 0.55), vec3(0.4, 0.36, 0.33), step(0.6, fract((p.x - b.x) * 16.0 + 0.5 * sin(p.y * 22.0))) * 0.75);
	c = mix(c, fur * (0.75 + 0.35 * smoothstep(0.35, 0.52, p.y)), fill(body, 0.003));
	float tail = max(abs(sdE(p, b + vec2(0.0, -0.02), vec2(0.21, 0.1))) - 0.018, p.y - b.y + 0.03);
	c = mix(c, mix(vec3(0.6, 0.55, 0.5), vec3(0.35, 0.32, 0.3), step(0.5, fract(p.x * 30.0))), fill(tail, 0.002) * step(b.x - 0.05, p.x));
	vec2 hc = vec2(0.36, 0.46);
	c = mix(c, vec3(0.6, 0.55, 0.5), fill(max(abs(p.x - hc.x + 0.045) - (0.1 - (p.y - hc.y)) * 0.25, hc.y + 0.02 - p.y), 0.002) * under(p.y, hc.y + 0.1));
	c = mix(c, vec3(0.6, 0.55, 0.5), fill(max(abs(p.x - hc.x - 0.04) - (0.1 - (p.y - hc.y)) * 0.25, hc.y + 0.02 - p.y), 0.002) * under(p.y, hc.y + 0.1));
	float head = sdE(p, hc, vec2(0.08, 0.065));
	c = mix(c, vec3(0.66, 0.6, 0.55) * (0.85 + 0.2 * smoothstep(hc.y - 0.06, hc.y + 0.05, p.y)), fill(head, 0.002));
	c = mix(c, vec3(0.2, 0.17, 0.15), fill(abs(length(p - hc - vec2(-0.03, 0.012)) - 0.014) - 0.0025, 0.001) * step(p.y, hc.y + 0.01));
	c = mix(c, vec3(0.2, 0.17, 0.15), fill(abs(length(p - hc - vec2(0.03, 0.012)) - 0.014) - 0.0025, 0.001) * step(p.y, hc.y + 0.01));
	c = mix(c, vec3(0.85, 0.5, 0.5), fill(sdE(p, hc - vec2(0.0, 0.022), vec2(0.01, 0.007)), 0.001));
	return c;
}

vec3 art30(vec2 p) {   // lemons in a blue and white bowl
	p = (p - vec2(0.5, 0.4)) * 0.82 + vec2(0.5, 0.4);
	vec3 c = mix(vec3(0.55, 0.72, 0.85), vec3(0.66, 0.79, 0.9), p.y);
	vec3 cloth = mix(vec3(0.93, 0.93, 0.95), vec3(0.3, 0.45, 0.75), step(0.82, fract(p.x * 7.0 + (0.3 - p.y) * 1.5)));
	c = mix(c, cloth * (0.85 + 0.15 * sin(p.x * 14.0 + p.y * 30.0)), under(p.y, 0.3));
	for (int i = 0; i < 4; i++) {
		vec2 lc = vec2(0.36 + 0.09 * float(i), 0.47 + 0.05 * float(i % 2) + 0.02 * float(i / 2));
		vec2 q = rot(p - lc, 0.3 - 0.25 * float(i));
		float lem = fill(sdE(q, vec2(0.0), vec2(0.075, 0.055)) - 0.004 * smoothstep(0.05, 0.075, abs(q.x)), 0.003);
		c = mix(c, ball(vec3(0.98, 0.84, 0.18), q + lc, lc, vec2(0.075, 0.055)), lem);
	}
	c = mix(c, vec3(0.3, 0.52, 0.22), fill(sdE(rot(p - vec2(0.58, 0.58), -0.6), vec2(0.0), vec2(0.06, 0.02)), 0.002));
	float bowl = max(sdE(p, vec2(0.5, 0.44), vec2(0.27, 0.16)), p.y - 0.44);
	vec3 bc = vec3(0.95, 0.95, 0.97);
	bc = mix(bc, vec3(0.22, 0.36, 0.72), step(abs(p.y - 0.37), 0.022));
	bc = mix(bc, vec3(0.95, 0.95, 0.97), fill(length(vec2(fract(p.x * 18.0) - 0.5, (p.y - 0.37) * 18.0)) - 0.22, 0.05) * step(abs(p.y - 0.37), 0.02));
	c = mix(c, bc * (0.7 + 0.35 * smoothstep(0.72, 0.32, p.x)), fill(bowl, 0.003));
	c = mix(c, vec3(0.22, 0.36, 0.72), fill(sdB(p, vec2(0.5, 0.29), vec2(0.09, 0.012)), 0.002));
	vec2 hc = vec2(0.78, 0.25);
	c = mix(c, vec3(0.98, 0.86, 0.3), fill(length((p - hc) / vec2(1.0, 0.6)) - 0.055, 0.002));
	c = mix(c, vec3(1.0, 0.96, 0.7), fill(length((p - hc) / vec2(1.0, 0.6)) - 0.045, 0.002) * (0.6 + 0.4 * step(0.5, fract(atan(p.y - hc.y, p.x - hc.x) * 1.27))));
	return c;
}

vec3 art31(vec2 p) {   // a bee skep in a meadow
	vec3 c = mix(vec3(0.95, 0.93, 0.82), vec3(0.6, 0.76, 0.9), smoothstep(0.4, 1.0, p.y));
	c = mix(c, vec3(0.62, 0.72, 0.5), under(p.y, 0.45 + 0.02 * sin(p.x * 8.0)));
	c = mix(c, mix(vec3(0.38, 0.56, 0.26), vec3(0.5, 0.66, 0.3), n2(p * vec2(20.0, 60.0))), under(p.y, 0.34));
	vec2 g = floor(p * vec2(40.0, 60.0));
	vec3 fl = mix(vec3(1.0), mix(vec3(0.98, 0.85, 0.2), vec3(0.6, 0.4, 0.8), step(0.5, h(g + 2.0))), step(0.4, h(g + 1.0)));
	c = mix(c, fl, step(0.9, h(g)) * fill(length(fract(p * vec2(40.0, 60.0)) - 0.5) - 0.3, 0.1) * under(p.y, 0.33));
	c = mix(c, vec3(0.42, 0.3, 0.2), fill(sdB(p, vec2(0.5, 0.29), vec2(0.15, 0.012)), 0.002));
	c = mix(c, vec3(0.38, 0.27, 0.18), fill(sdB(p, vec2(0.5, 0.2), vec2(0.015, 0.08)), 0.002));
	float sk = max(sdE(p, vec2(0.5, 0.3), vec2(0.14, 0.27)), 0.302 - p.y);
	vec3 straw = mix(vec3(0.85, 0.68, 0.36), vec3(0.62, 0.46, 0.22), smoothstep(0.3, 0.7, fract(p.y * 30.0)));
	c = mix(c, straw * (0.75 + 0.35 * smoothstep(0.6, 0.4, p.x)), fill(sk, 0.003));
	c = mix(c, vec3(0.15, 0.1, 0.06), fill(max(length((p - vec2(0.5, 0.302)) / vec2(1.0, 0.8)) - 0.03, 0.302 - p.y), 0.002));
	for (int i = 0; i < 7; i++) {
		vec2 bc = vec2(0.3 + 0.4 * h(vec2(float(i), 21.0)), 0.35 + 0.35 * h(vec2(float(i), 22.0)));
		vec2 q = p - bc;
		c = mix(c, mix(vec3(0.95, 0.75, 0.15), vec3(0.1), step(0.5, fract(q.x * 140.0))), fill(sdE(q, vec2(0.0), vec2(0.012, 0.007)), 0.001));
		c = mix(c, vec3(0.95, 0.97, 1.0), fill(sdE(q, vec2(-0.002, 0.009), vec2(0.007, 0.005)), 0.001) * 0.8);
	}
	return c;
}

vec3 art32(vec2 p) {   // a rainbow over the hills after rain
	vec3 c = mix(vec3(0.85, 0.9, 0.92), vec3(0.5, 0.66, 0.86), smoothstep(0.3, 1.0, p.y));
	float rc = smoothstep(0.45, 0.7, fbm(p * vec2(3.0, 6.0))) * smoothstep(0.6, 0.25, p.x) * smoothstep(0.5, 0.8, p.y);
	c = mix(c, vec3(0.5, 0.52, 0.58), rc);
	c = mix(c, vec3(0.6, 0.63, 0.7), step(0.7, fract((p.x + p.y * 0.3) * 60.0)) * smoothstep(0.4, 0.2, p.x) * step(0.4, p.y) * step(p.y, 0.7) * 0.4);
	float r = length(p - vec2(0.58, 0.12));
	float t = (r - 0.5) / 0.12;
	c = mix(c, hue((1.0 - clamp(t, 0.0, 1.0)) * 0.78), step(0.0, t) * step(t, 1.0) * 0.45 * sin(clamp(t, 0.0, 1.0) * 3.1416) * smoothstep(0.3, 0.45, p.y));
	c = mix(c, vec3(0.5, 0.66, 0.38), under(p.y, 0.4 + 0.05 * sin(p.x * 6.0 + 1.0)));
	c = mix(c, vec3(0.36, 0.54, 0.26), under(p.y, 0.25 + 0.05 * sin(p.x * 5.0 + 3.5)));
	c = mix(c, vec3(0.9, 0.82, 0.62), fill(abs(p.x - 0.45 - 0.08 * sin(p.y * 12.0)) - 0.02 - (0.3 - p.y) * 0.2, 0.003) * under(p.y, 0.3));
	vec2 hs = vec2(0.72, 0.42 + 0.05 * sin(0.72 * 6.0 + 1.0));
	c = mix(c, vec3(0.97, 0.95, 0.9), fill(sdB(p, hs + vec2(0.0, 0.02), vec2(0.03, 0.02)), 0.001));
	c = mix(c, vec3(0.6, 0.3, 0.25), fill(max(abs(p.x - hs.x) - (0.075 - (p.y - hs.y)) * 0.5, hs.y + 0.04 - p.y), 0.001));
	return c;
}

vec3 art33(vec2 p) {   // a golden harp before a blue drape
	vec3 c = vec3(0.45, 0.62, 0.85) * (0.78 + 0.25 * sin(p.x * 40.0 + sin(p.y * 6.0) * 2.0));
	c = mix(c, vec3(0.9, 0.86, 0.8) * (0.9 + 0.1 * n2(p * vec2(10.0, 40.0))), under(p.y, 0.12));
	vec3 gold = vec3(0.9, 0.7, 0.3);
	for (int i = 0; i < 15; i++) {
		float x = 0.335 + 0.024 * float(i);
		float yb = 0.14 + (x - 0.34) / 0.36 * 0.64;
		float yn = 0.8 + 0.06 * sin((x - 0.3) / 0.4 * 6.2832);
		c = mix(c, vec3(0.95, 0.92, 0.85), fill(abs(p.x - x) - 0.0015, 0.0008) * step(yb, p.y) * step(p.y, yn));
	}
	float neck = abs(p.y - 0.8 - 0.06 * sin((p.x - 0.3) / 0.4 * 6.2832)) - 0.02;
	c = mix(c, gold * (0.8 + 0.3 * step(0.0, p.y - 0.8 - 0.06 * sin((p.x - 0.3) / 0.4 * 6.2832))), fill(max(neck, abs(p.x - 0.5) - 0.2), 0.002));
	float board = sdS(p, vec2(0.34, 0.14), vec2(0.7, 0.78)) - 0.035 + p.y * 0.02;
	c = mix(c, gold * (0.7 + 0.4 * smoothstep(0.0, 0.03, p.y - 0.14 - (p.x - 0.34) / 0.36 * 0.64)), fill(board, 0.002));
	c = mix(c, gold * (0.75 + 0.45 * smoothstep(0.31, 0.29, p.x)), fill(sdS(p, vec2(0.3, 0.14), vec2(0.3, 0.8)) - 0.018, 0.002));
	c = mix(c, gold, fill(sdE(p, vec2(0.3, 0.83), vec2(0.035, 0.03)), 0.002));
	c = mix(c, gold * 0.8, fill(sdB(p, vec2(0.42, 0.14), vec2(0.15, 0.02)), 0.002));
	return c;
}

vec3 art34(vec2 p) {   // a golden gate standing on the clouds
	vec3 c = mix(vec3(1.0, 0.84, 0.62), vec3(0.4, 0.56, 0.84), smoothstep(0.3, 1.0, p.y));
	vec2 g = vec2(0.5, 0.54);
	c = mix(c, vec3(1.0, 0.96, 0.82), rays(p, g, 20.0) * 0.3 * smoothstep(0.1, 0.5, length(p - g)));
	c += vec3(0.45, 0.36, 0.14) * exp(-length((p - g) * vec2(1.6, 1.0)) * 5.0);
	vec3 gold = vec3(0.93, 0.74, 0.3);
	for (int i = 0; i < 9; i++) {
		float x = 0.5 + (float(i) - 4.0) * 0.03;
		float top = 0.6 + sqrt(max(0.0169 - pow(x - 0.5, 2.0), 0.0));
		c = mix(c, gold * 0.8, fill(abs(p.x - x) - 0.0045, 0.0012) * step(0.36, p.y) * step(p.y, top) * step(0.04, abs(x - 0.5)));
	}
	c = mix(c, gold, fill(abs(length(p - vec2(0.5, 0.6)) - 0.14) - 0.012, 0.002) * step(0.6, p.y));
	c = mix(c, gold, fill(abs(length(p - vec2(0.5, 0.6)) - 0.07) - 0.006, 0.002) * step(0.6, p.y) * step(0.04, abs(p.x - 0.5)));
	for (int s = 0; s < 2; s++) {
		float px = 0.5 + (float(s) * 2.0 - 1.0) * 0.155;
		c = mix(c, gold * (0.75 + 0.4 * smoothstep(px + 0.02, px - 0.02, p.x)), fill(sdB(p, vec2(px, 0.48), vec2(0.022, 0.14)), 0.002));
		c = mix(c, gold * 1.08, fill(length(p - vec2(px, 0.64)) - 0.03, 0.002));
	}
	c = mix(c, vec3(1.0, 0.95, 0.75), fill(length(p - vec2(0.5, 0.78)) - 0.018, 0.002));
	for (int i = 0; i < 8; i++) {
		float fi = float(i);
		vec2 cc = vec2(0.06 + 0.13 * fi, 0.22 + 0.1 * h(vec2(fi, 31.0)));
		vec3 cl = mix(vec3(0.86, 0.74, 0.8), vec3(1.0, 0.98, 0.95), smoothstep(cc.y - 0.08, cc.y + 0.05, p.y));
		c = mix(c, cl, cloud(p, cc, vec2(0.16, 0.11)));
	}
	return c;
}

vec3 art35(vec2 p) {   // white lilies in a vase
	p = (p - vec2(0.5, 0.42)) * 0.8 + vec2(0.5, 0.42);
	vec3 c = mix(vec3(0.7, 0.8, 0.88), vec3(0.88, 0.9, 0.92), p.y);
	c = mix(c, vec3(0.78, 0.66, 0.5) * (0.9 + 0.1 * n2(p * vec2(3.0, 50.0))), under(p.y, 0.18));
	vec3 stem = vec3(0.3, 0.48, 0.24);
	vec2 fl[3] = vec2[](vec2(0.36, 0.66), vec2(0.62, 0.72), vec2(0.5, 0.55));
	for (int i = 0; i < 3; i++) {
		c = mix(c, stem, fill(sdS(p, vec2(0.5, 0.42), fl[i]) - 0.006, 0.002));
	}
	c = mix(c, stem, fill(sdS(p, vec2(0.5, 0.42), vec2(0.7, 0.58)) - 0.005, 0.002));
	c = mix(c, vec3(0.85, 0.9, 0.78), fill(sdE(rot(p - vec2(0.7, 0.6), -0.6), vec2(0.0), vec2(0.016, 0.04)), 0.002));
	c = mix(c, vec3(0.34, 0.55, 0.26), fill(sdE(rot(p - vec2(0.42, 0.5), 0.9), vec2(0.0), vec2(0.1, 0.018)), 0.002));
	c = mix(c, vec3(0.3, 0.5, 0.24), fill(sdE(rot(p - vec2(0.6, 0.48), -0.8), vec2(0.0), vec2(0.09, 0.016)), 0.002));
	for (int i = 0; i < 3; i++) {
		vec2 fc = fl[i];
		for (int j = 0; j < 6; j++) {
			vec2 q = rot(p - fc, -(float(j) * 1.047 + float(i)));
			float pet = sdE(q, vec2(0.052, 0.0), vec2(0.058, 0.019));
			vec3 pc = mix(vec3(0.82, 0.88, 0.7), vec3(1.0, 0.99, 0.96), smoothstep(0.0, 0.05, q.x)) * (0.92 + 0.08 * step(0.0, q.y));
			c = mix(c, pc, fill(pet, 0.002));
		}
		for (int j = 0; j < 5; j++) {
			vec2 sp = fc + 0.03 * vec2(cos(float(j) * 1.3 + 0.4), sin(float(j) * 1.3 + 0.4));
			c = mix(c, vec3(0.85, 0.42, 0.1), fill(length(p - sp) - 0.006, 0.0015));
		}
	}
	float vase = min(sdE(p, vec2(0.5, 0.3), vec2(0.09, 0.12)), sdB(p, vec2(0.5, 0.41), vec2(0.035, 0.03)));
	vec3 vc = mix(vec3(0.96, 0.96, 0.98), vec3(0.3, 0.45, 0.75), step(abs(p.y - 0.3), 0.015));
	c = mix(c, vc * (0.7 + 0.35 * smoothstep(0.56, 0.44, p.x)), fill(vase, 0.002));
	return c;
}

void fragment() {
	vec2 p = UV;
	float asp = max(COLOR.g * 4.0, 0.25);
	vec2 k = asp > 1.0 ? vec2(1.0, 1.0 / sqrt(asp)) : vec2(sqrt(asp), 1.0);
	p = 0.5 + (p - 0.5) * k;
	if (COLOR.b > 0.5) {
		p.x = 1.0 - p.x;
	}
	int id = int(floor(COLOR.r * 64.0));
	// the brush wobbles every edge a little
	vec2 q = p + (vec2(n2(p * 23.0), n2(p * 23.0 + 17.3)) - 0.5) * 0.01;
	vec3 c;
	switch (id) {
		case 1: c = art1(q); break;
		case 2: c = art2(q); break;
		case 3: c = art3(q); break;
		case 4: c = art4(q); break;
		case 5: c = art5(q); break;
		case 6: c = art6(q); break;
		case 7: c = art7(q); break;
		case 8: c = art8(q); break;
		case 9: c = art9(q); break;
		case 10: c = art10(q); break;
		case 11: c = art11(q); break;
		case 12: c = art12(q); break;
		case 13: c = art13(q); break;
		case 14: c = art14(q); break;
		case 15: c = art15(q); break;
		case 16: c = art16(q); break;
		case 17: c = art17(q); break;
		case 18: c = art18(q); break;
		case 19: c = art19(q); break;
		case 20: c = art20(q); break;
		case 21: c = art21(q); break;
		case 22: c = art22(q); break;
		case 23: c = art23(q); break;
		case 24: c = art24(q); break;
		case 25: c = art25(q); break;
		case 26: c = art26(q); break;
		case 27: c = art27(q); break;
		case 28: c = art28(q); break;
		case 29: c = art29(q); break;
		case 30: c = art30(q); break;
		case 31: c = art31(q); break;
		case 32: c = art32(q); break;
		case 33: c = art33(q); break;
		case 34: c = art34(q); break;
		case 35: c = art35(q); break;
		default: c = art0(q); break;
	}
	// strokes laid at angles that turn across the canvas: colour, and a little relief (impasto)
	float fw = fwidth(p.x);
	float near1 = 1.0 - smoothstep(0.004, 0.012, fw);
	float near2 = 1.0 - smoothstep(0.001, 0.003, fw);
	// (dabs: patches with ragged edges, each laid at its own angle and a shade lighter or darker)
	vec2 cell = floor(p * 9.0 + (vec2(n2(p * 31.0), n2(p * 31.0 + 9.1)) - 0.5) * 0.8);
	float ang = (h(cell + float(id)) - 0.5) * 1.3 + step(0.72, h(cell + 7.7)) * 1.3;
	vec2 sp = rot(p, ang);
	float stroke = n2(sp * vec2(10.0, 80.0) + cell * 3.1);
	float bristle = n2(sp * vec2(30.0, 420.0));
	c *= (0.95 + 0.1 * stroke) * (0.975 + 0.05 * h(cell + 3.3));
	c *= 1.0 + (bristle - 0.5) * 0.1 * near2;
	c += (n2(p * 7.0 + 3.0) - 0.5) * 0.04;
	// the canvas weave, close up
	c *= 1.0 - 0.05 * near2 * (0.5 + 0.5 * sin(UV.x * 1250.0) * sin(UV.y * 1250.0));
	// an old varnish: warm, and a little darker toward the edges
	vec2 e = min(UV, 1.0 - UV);
	c *= mix(0.84, 1.0, smoothstep(0.0, 0.12, min(e.x, e.y)));
	c *= vec3(1.0, 0.975, 0.92);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	float hgt = (stroke * 0.7 + bristle * 0.3 * near2) * 0.0009 * near1;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2));
	ROUGHNESS = 0.4 + 0.18 * (1.0 - stroke);
	SPECULAR = 0.4;
}
"""

const FRAME_GILT := 0    # gilded: the GILT shader, a raised bead inside
const FRAME_WOOD := 1    # polished wood, a darker bead
const FRAME_PAINT := 2   # painted, a gilt slip inside
const FRAME_EBONY := 3   # black, a gilt slip inside

# Each kind's own designs (ART's numbers); a kind's pictures never hang in another kind. A pool must hold at least as
# many designs as the building hangs pictures (the cottage 3, the townhouse 6, the shop 6 and its produce picture, the
# demon store 3).
const ART_POOLS := {
	"cottage": [0, 5, 8, 9, 10, 17, 26, 28, 31],
	"townhouse": [3, 7, 11, 12, 14, 15, 16, 18, 19, 20, 21, 27],
	"shop": [4, 22, 23, 32, 33, 34, 35],
	"shop_produce": [6, 30, 2, 1],   # (the one over the produce: a still life of fruit, one a look)
	"demon_store": [13, 24, 25, 29],
}
# ...and its frames: [style, colour], dealt out in turn from a shuffled copy.
const ART_FRAMES := {
	"cottage": [[FRAME_WOOD, "#6b4428"], [FRAME_PAINT, "#e8e0cc"], [FRAME_WOOD, "#3a2a1c"], [FRAME_PAINT, "#6f8f72"]],
	"townhouse": [[FRAME_GILT, "#c7a053"], [FRAME_WOOD, "#3a2418"], [FRAME_EBONY, "#1a1614"], [FRAME_GILT, "#b8924a"]],
	"shop": [[FRAME_GILT, "#d8b860"], [FRAME_PAINT, "#f4f1ea"], [FRAME_GILT, "#c9a24a"]],
	"shop_produce": [[FRAME_GILT, "#d8b860"]],
	"demon_store": [[FRAME_EBONY, "#141012"], [FRAME_WOOD, "#2a1712"], [FRAME_GILT, "#8a6a2a"]],
}
const ART_SEEDS := {"cottage": 1409, "townhouse": 2711, "shop": 3917, "shop_produce": 4243, "demon_store": 6661}


# The i-th picture a `kind` of building hangs in a `look`: [design, mirrored, frame style, frame colour]. The pool and
# the frames are shuffled by a fixed-seed RNG (kind and look), so one building never hangs a design twice, the looks
# hang different selections, and every screen agrees.
static func art_pick(kind: String, look: int, i: int) -> Array:
	var pool: Array = (ART_POOLS.get(kind, ART_POOLS["cottage"]) as Array).duplicate()
	var frames: Array = (ART_FRAMES.get(kind, ART_FRAMES["cottage"]) as Array).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ART_SEEDS.get(kind, 1409)) * 97 + look * 7919
	for a: Array in [pool, frames]:
		for j in range(a.size() - 1, 0, -1):
			var r := rng.randi_range(0, j)
			var t = a[j]
			a[j] = a[r]
			a[r] = t
	var flips := []
	for j in pool.size():
		flips.append(rng.randf() < 0.4)
	var f: Array = frames[i % frames.size()]
	return [pool[i % pool.size()], flips[i % pool.size()], f[0], Color(f[1])]


# Hangs the i-th picture of a kind of building (art_pick): see picture().
static func hang(k: Dictionary, kind: String, look: int, i: int, c: Vector3, out: Vector3, wide: float, tall: float, bead := true) -> void:
	var a := art_pick(kind, look, i)
	picture(k, c, out, wide, tall, a[0], a[3], a[2], a[1], bead)


# A framed picture hung on a wall: `c` its middle in front of the wall face, `out` the way it faces, `wide` x `tall`
# the canvas. `style` the frame (FRAME_*: the bead or slip inside it is gilt unless the frame is plain wood); `bead`
# false leaves the bead out (48 triangles: a building short of them). 98 triangles with the bead, 50 without.
static func picture(k: Dictionary, c: Vector3, out: Vector3, wide: float, tall: float, design: int, frame: Color, style := FRAME_WOOD, mirror := false, bead := true) -> void:
	var along := Vector3.UP.cross(out).normalized()
	var bas := Basis(along, Vector3.UP, out)
	var fw := 0.05 if style != FRAME_GILT else 0.06
	var body := s(k, "gilt" if style == FRAME_GILT else ("paint" if style == FRAME_PAINT else "gloss"))
	# the frame's four rails (the top and bottom a hair deeper, so the corners never fight)
	P.hbox(body, c + bas * Vector3(0, tall * 0.5 + fw * 0.5, 0), Vector3(wide + fw * 2.0, fw, 0.036), frame, bas)
	P.hbox(body, c - bas * Vector3(0, tall * 0.5 + fw * 0.5, 0), Vector3(wide + fw * 2.0, fw, 0.036), frame, bas)
	P.hbox(body, c + bas * Vector3(wide * 0.5 + fw * 0.5, 0, 0), Vector3(fw, tall, 0.035), frame.darkened(0.04), bas)
	P.hbox(body, c - bas * Vector3(wide * 0.5 + fw * 0.5, 0, 0), Vector3(fw, tall, 0.035), frame.darkened(0.04), bas)
	# the bead (gilt frames: brighter gold, proud of the rails) or slip (a gilt band inside a wooden or painted frame)
	if bead:
		var bw := 0.014
		var bst := s(k, "gloss") if style == FRAME_WOOD else s(k, "gilt")
		var bc := frame.darkened(0.3) if style == FRAME_WOOD else (frame.lightened(0.15) if style == FRAME_GILT else Color("#c9a24a"))
		var bz := c + out * 0.01
		P.hbox(bst, bz + bas * Vector3(0, tall * 0.5 - bw * 0.5 + 0.002, 0), Vector3(wide + 0.004, bw, 0.0285), bc, bas)
		P.hbox(bst, bz - bas * Vector3(0, tall * 0.5 - bw * 0.5 + 0.002, 0), Vector3(wide + 0.004, bw, 0.0285), bc, bas)
		P.hbox(bst, bz + bas * Vector3(wide * 0.5 - bw * 0.5 + 0.002, 0, 0), Vector3(bw, tall - bw * 2.0 + 0.004, 0.028), bc.darkened(0.04), bas)
		P.hbox(bst, bz - bas * Vector3(wide * 0.5 - bw * 0.5 + 0.002, 0, 0), Vector3(bw, tall - bw * 2.0 + 0.004, 0.028), bc.darkened(0.04), bas)
	var st := s(k, "art")
	var dc := Color((design + 0.5) / 64.0, clampf(wide / tall / 4.0, 0.0, 1.0), 1.0 if mirror else 0.0)
	var a := c - along * wide * 0.5 - Vector3.UP * tall * 0.5
	var corners := [a, a + along * wide, a + along * wide + Vector3.UP * tall, a + Vector3.UP * tall]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for tri: Array in [[0, 2, 1], [0, 3, 2]]:
		for j: int in tri:
			st.set_color(dc)
			st.set_normal(out)
			st.set_uv(uvs[j])
			st.add_vertex(corners[j])


# True while a solid, can't-go-in house is being built from a walk-in (holy_houses.gd): every casement is made shut,
# drawing and collision alike (Ted, Dec 19: their open windows looked like ways in). Caches of a walk-in's meshes key on it.
static var shut_all := false


# A glazed window in its opening: a frame and casements of small panes. win = [side, u, w, bottom, top, state]:
# state 0 shut, 1 thrown wide open (an angel can climb out: the whole opening is clear), 2 ajar. Building size w x d.
# `bars`: panes across x down each leaf. The frame sits `depth` in from the wall's outer face.
static func window(k: Dictionary, w: float, d: float, win: Array, frame: Color, bars := Vector2i(2, 3), depth := 0.07) -> void:
	var f := wall_frame(win[0], w, d, win[1], win[3])
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var o: Vector3 = f[0] + out * (T * 0.5 - depth)
	var ww := float(win[2]) - 0.03
	var hh := float(win[4]) - float(win[3]) - 0.02
	var paint := s(k, "paint")
	var bas := Basis(along, Vector3.UP, out)
	var fw := 0.06
	var fd := 0.07
	# the frame: two jambs, head and sill (the sill sloped out a little)
	P.hbox(paint, o + Vector3.UP * hh * 0.5 + along * (ww * 0.5 - fw * 0.5) + Vector3.UP * 0.01, Vector3(fw, hh, fd), frame, bas)
	P.hbox(paint, o + Vector3.UP * hh * 0.5 - along * (ww * 0.5 - fw * 0.5) + Vector3.UP * 0.01, Vector3(fw, hh, fd), frame, bas)
	P.hbox(paint, o + Vector3.UP * (hh - fw * 0.5 + 0.01), Vector3(ww - fw * 2.0 + 0.002, fw, fd), frame.darkened(0.03), bas)
	P.hbox(paint, o + Vector3.UP * (fw * 0.5 + 0.01) + out * 0.01, Vector3(ww - fw * 2.0 + 0.002, fw, fd + 0.02), frame.darkened(0.06), bas)
	var cm := casement(w, d, win, depth)
	var iron := s(k, "iron")
	for lf: Dictionary in cm["leaves"]:
		var lb: Basis = lf["lb"]
		_leaf(k, lf["o"], lb, cm["lw"], cm["lh"], bars, frame)
		# two small butt hinges: the knuckle on the axis, one flap on the leaf's outer face, one on the frame's
		var pv: Vector3 = lf["pivot"]
		for y: float in [0.1, float(cm["lh"]) - 0.1]:
			var at := pv + Vector3.UP * y
			DK.tube(iron, [at - Vector3.UP * 0.035, at + Vector3.UP * 0.035], 0.0055, frame.darkened(0.35), 8)
			P.hbox(iron, at + lb.x * 0.018 - lb.z * 0.0035, Vector3(0.028, 0.06, 0.002), frame.darkened(0.3), lb)
			P.hbox(iron, at + (lf["jamb"] as Vector3) * 0.018 - out * 0.0035, Vector3(0.028, 0.06, 0.002), frame.darkened(0.3), Basis(along, Vector3.UP, out))


# Where a casement's leaves hang (shared by the drawing and the collision): every leaf turns about a vertical axis at
# the corner of its hinge edge and its OUTER face (casements open outward), against the frame's jamb, so it stays
# attached at any angle. state 1 thrown wide (past square), 2 open square-ish (Ted, Dec 7, note 3: no window is drawn
# "slightly" open any more: a standing demon runs out of every open one, an angel through the wide ones).
static func casement(w: float, d: float, win: Array, depth := 0.07) -> Dictionary:
	var f := wall_frame(win[0], w, d, win[1], win[3])
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var o: Vector3 = f[0] + out * (T * 0.5 - depth)
	var ww := float(win[2]) - 0.03
	var hh := float(win[4]) - float(win[3]) - 0.02
	var fw := 0.06
	var leaves := 2 if ww > 0.95 else 1
	var lw := (ww - fw * 2.0) / leaves - 0.002
	var lh := hh - fw * 2.0 - 0.004
	var state: int = 0 if shut_all else int(win[5])
	var dep := 0.045
	var list := []
	for i in leaves:
		var sgn := -1.0 if i == 0 else 1.0
		var ang := 0.0
		if state == 1:
			ang = deg_to_rad(100.0 + 5.0 * i)
		elif state == 2:
			ang = deg_to_rad(84.0 + 8.0 * i)
		var pivot := o + along * sgn * (ww * 0.5 - fw) + out * (dep * 0.5 + 0.004) + Vector3.UP * (fw + 0.012)
		var dir := (-along * sgn) * cos(ang) + out * sin(ang)
		var lb := Basis(dir, Vector3.UP, dir.cross(Vector3.UP).normalized() * (-sgn))
		list.append({"pivot": pivot, "lb": lb, "o": pivot - lb.z * (dep * 0.5 + 0.004) + dir * 0.001, "jamb": along * sgn})
	return {"o": o, "along": along, "out": out, "ww": ww, "hh": hh, "fw": fw, "lw": lw, "lh": lh, "dep": dep, "leaves": list}


# The collision of a window that is not shut (a shut one is one pane: shut_window): its frame's four members, and each
# open leaf where it stands.
static func window_collide(b, w: float, d: float, win: Array, depth := 0.07) -> void:
	if shut_all or int(win[5]) == 0:
		shut_window(b, w, d, win, depth)
		return
	var cm := casement(w, d, win, depth)
	var o: Vector3 = cm["o"]
	var along: Vector3 = cm["along"]
	var out: Vector3 = cm["out"]
	var ww: float = cm["ww"]
	var hh: float = cm["hh"]
	var fw: float = cm["fw"]
	var sz := func(a: float, y: float, z: float) -> Vector3: return along.abs() * a + Vector3.UP * y + out.abs() * z
	for sx: float in [-1.0, 1.0]:
		b.cbox(o + along * sx * (ww * 0.5 - fw * 0.5) + Vector3.UP * (hh * 0.5 + 0.01), sz.call(fw, hh, 0.07))
	b.cbox(o + Vector3.UP * (hh - fw * 0.5 + 0.01), sz.call(ww, fw, 0.07))
	b.cbox(o + Vector3.UP * (fw * 0.5 + 0.01) + out * 0.01, sz.call(ww, fw, 0.09))
	for lf: Dictionary in cm["leaves"]:
		var lb: Basis = lf["lb"]
		var pb := lb if lb.determinant() > 0.0 else Basis(lb.x, lb.y, -lb.z)
		b.cbox((lf["o"] as Vector3) + lb.x * float(cm["lw"]) * 0.5 + Vector3.UP * float(cm["lh"]) * 0.5, Vector3(cm["lw"], cm["lh"], 0.05), pb)


# For the lead's escape test: [the middle of the clear opening on the sill (building space), out (unit)] for every
# window drawn open.
static func open_list(w: float, d: float, wins: Array, depth := 0.07) -> Array:
	var res := []
	for win: Array in wins:
		if int(win[5]) == 0:
			continue
		var f := wall_frame(win[0], w, d, win[1], win[3])
		res.append([(f[0] as Vector3) + (f[2] as Vector3) * (T * 0.5 - depth + 0.01) + Vector3.UP * 0.072, f[2]])
	return res


# Openings for a building's own walls with the doors' trim left off (DoorKit draws each door's frame): door -> hole.
static func holes(ops: Dictionary) -> Dictionary:
	var res := {}
	for side: String in ops:
		var list := []
		for o: Dictionary in ops[side]:
			var o2 := o.duplicate()
			if o2["k"] == "door":
				o2["k"] = "hole"
			list.append(o2)
		res[side] = list
	return res


# Openings for a band on a wall face (a lining, wainscot, skirting, footing; HollowBuildings' shell with do_frames
# false): windows widened by `by` as MusicStore._wider does, every door cut exactly where DoorKit.cut says, so the
# band runs 2 mm into the door's casing or frame and its end is hidden (Ted, Dec 7, note 5A: no gap at the frame).
# doors: DoorKit dicts carrying "side" and "u"; face -1 the inside, +1 the outside; nth: 0, 1, 2.. for each band of
# one wall (inside and outside alike), up to 4.
# `casing`: for a rail at a window's own height, how wide the casing beside the window is: it runs 2 mm into that.
# `foot`: that rail's underside; at a window whose sill is higher, it runs 2 mm into the sill's end instead (20 cm out:
# HollowBuildings' frames), not on across the front of it.
static func bands(ops: Dictionary, by: float, doors: Array, face: int, DK, nth := 0, casing := 0.0, foot := INF) -> Dictionary:
	var res := {}
	for side: String in ops:
		var list := []
		for o: Dictionary in ops[side]:
			var o2 := o.duplicate()
			var dd = null
			for dk: Dictionary in doors:
				if dk["side"] == side and absf(float(dk["u"]) - float(o["u"])) < 0.01:
					dd = dk
			if dd != null:
				var c: Array = DK.cut(dd, face)
				# (the shell widens a band's openings by 0.03; the nth band on a wall stops 3.5 mm short of the one before,
				# still inside the frame, or their end faces would lie in one plane and flicker)
				o2["w"] = (float(c[0]) - 0.0035 * nth) * 2.0 - 0.03
				o2["t"] = float(o["b"]) + float(c[1])
				o2["k"] = "hole"
			else:
				if casing > 0.0 and o2["k"] != "hole":
					o2["cased"] = float(o["w"]) + ((0.2 if float(o["b"]) > foot else casing) - 0.002) * 2.0
				o2["w"] += by
				o2["t"] += by * 0.5
				if o2["k"] == "win":
					o2["b"] -= by * 0.5
				elif o2["k"] == "door":
					o2["k"] = "hole"
			list.append(o2)
		res[side] = list
	return res


# One casement leaf: hinge at `o` (its foot), running along lb.x for lw, up for lh; stiles, rails, glazing bars, glass,
# a brass handle by the free edge.
static func _leaf(k: Dictionary, o: Vector3, lb: Basis, lw: float, lh: float, bars: Vector2i, frame: Color) -> void:
	var paint := s(k, "paint")
	var sw := 0.05
	var dep := 0.045
	var c := o + lb.x * lw * 0.5 + Vector3.UP * lh * 0.5
	P.hbox(paint, o + lb.x * sw * 0.5 + Vector3.UP * lh * 0.5, Vector3(sw, lh, dep), frame, lb)
	P.hbox(paint, o + lb.x * (lw - sw * 0.5) + Vector3.UP * lh * 0.5, Vector3(sw, lh, dep), frame, lb)
	P.hbox(paint, o + lb.x * lw * 0.5 + Vector3.UP * (lh - sw * 0.5), Vector3(lw - sw * 2.0 + 0.002, sw, dep - 0.004), frame, lb)
	P.hbox(paint, o + lb.x * lw * 0.5 + Vector3.UP * 0.035, Vector3(lw - sw * 2.0 + 0.002, 0.07, dep - 0.004), frame, lb)
	var gw := lw - sw * 2.0
	var gh := lh - sw - 0.07
	var g0 := o + lb.x * sw + Vector3.UP * 0.07
	for i in range(1, bars.x):
		P.hbox(paint, g0 + lb.x * gw * i / bars.x + Vector3.UP * gh * 0.5, Vector3(0.02, gh, 0.03), frame.lightened(0.03), lb)
	for j in range(1, bars.y):
		P.hbox(paint, g0 + lb.x * gw * 0.5 + Vector3.UP * gh * j / bars.y, Vector3(gw, 0.02, 0.026), frame.lightened(0.03), lb)
	var glass := s(k, "glass")
	var a := g0
	CP._quad(glass, a, a + lb.x * gw, a + lb.x * gw + Vector3.UP * gh, a + Vector3.UP * gh, Color.WHITE, lb.z)
	# the handle, on the inside face by the free edge
	var brass := s(k, "brass")
	P.hbox(brass, o + lb.x * (lw - sw * 0.5) + Vector3.UP * lh * 0.48 - lb.z * (dep * 0.5 + 0.012), Vector3(0.02, 0.1, 0.02), Color(0.78, 0.6, 0.3), lb)
	P.hbox(brass, o + lb.x * (lw - sw * 0.5 - 0.05) + Vector3.UP * lh * 0.48 - lb.z * (dep * 0.5 + 0.03), Vector3(0.1, 0.018, 0.016), Color(0.8, 0.62, 0.32), lb)


# A lamp shade hanging from `at` (its top): an enamel cone, closed at the top, white inside, the rolled rim between
# the two closed (it was an open ring 8 mm wide: from below you looked into the shell; Dec 9 face sweep).
static func shade(st: SurfaceTool, at: Vector3, r_top: float, r_bot: float, h: float, outc: Color, inc: Color) -> void:
	P.lathe(st, [[r_bot, -h, outc], [r_bot - 0.004, -h + 0.02], [lerpf(r_top, r_bot, 0.35), -h * 0.55], [r_top, -0.02], [r_top * 0.6, 0.0], [0.0, 0.004]], at, 20)
	P.lathe(st, [[0.0, -0.012, inc], [r_top * 0.95, -0.03], [lerpf(r_top, r_bot, 0.35) - 0.006, -h * 0.55], [r_bot - 0.008, -h + 0.004], [r_bot, -h, outc]], at, 20)


# Board shutters shut across an opening (a barn's): two leaves of upright boards on ledges, a Z brace, strap hinges.
static func shutters(k: Dictionary, w: float, d: float, win: Array, wood: Color, iron := Color(0.12, 0.11, 0.1), depth := 0.06) -> void:
	var f := wall_frame(win[0], w, d, win[1], win[3])
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var o: Vector3 = f[0] + out * (T * 0.5 - depth)
	var ww := float(win[2]) - 0.03
	var hh := float(win[4]) - float(win[3]) - 0.02
	var bas := Basis(along, Vector3.UP, out)
	var paint := s(k, "paint")
	var ironst := s(k, "iron")
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0
		var c0 := o + along * sg * ww * 0.25 + Vector3.UP * (hh * 0.5 + 0.01)
		var n := maxi(2, int(ww * 0.5 / 0.14))
		var bw := ww * 0.5 / n
		for j in n:
			var bc := c0 + along * ((j - (n - 1) * 0.5) * bw - sg * 0.004)
			P.hbox(paint, bc, Vector3(bw - 0.006, hh, 0.035), wood.darkened(0.06 * (j % 3)).lightened(0.03 * ((j + i) % 2)), bas)
		for y: float in [0.18, hh - 0.18]:
			P.hbox(paint, o + along * sg * ww * 0.25 + Vector3.UP * (y + 0.01) + out * 0.034, Vector3(ww * 0.5 - 0.08, 0.1, 0.03), wood.darkened(0.12), bas)
			P.hbox(ironst, o + along * sg * (ww * 0.5 - 0.16) + Vector3.UP * (y + 0.01) + out * 0.052, Vector3(0.3, 0.035, 0.008), iron, bas)
			# the strap's eye round a pintle at the leaf's outer corner, the pintle's plate driven into the reveal
			var ax := o + along * sg * (ww * 0.5 - 0.004) + out * 0.058 + Vector3.UP * (y + 0.01)
			P.tube(ironst, [ax - Vector3.UP * 0.022, ax + Vector3.UP * 0.022], 0.009, iron, 6)
			DK.tube(ironst, [ax - Vector3.UP * 0.045, ax + Vector3.UP * 0.03], 0.0045, iron.lightened(0.1), 5)
			P.hbox(ironst, ax + along * sg * 0.025 - Vector3.UP * 0.034, Vector3(0.05, 0.022, 0.008), iron, bas)
		var diag := Vector2(ww * 0.5 - 0.16, hh - 0.46)
		var ang := atan2(diag.y, diag.x) * sg
		P.hbox(paint, o + along * sg * ww * 0.25 + Vector3.UP * (hh * 0.5 + 0.01) + out * 0.033, Vector3(diag.length(), 0.09, 0.028), wood.darkened(0.14), bas * Basis(Vector3.BACK, ang))
	P.hbox(ironst, o + Vector3.UP * (hh * 0.5 + 0.01) + out * 0.06, Vector3(0.16, 0.03, 0.02), iron, bas)   # the latch bar
