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

enum { THATCH = 400, TIN = 401, SHAKES = 402, SLATE = 403, TILE = 404, PRESSED = 405, RENDER = 406, FIELD = 407,
		BARNWOOD = 408, BEAD = 409, PAPER = 410, LINO = 411 }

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
""" + G.LIB + WoodGrain.GLSL + """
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
				col *= 0.86 + 0.14 * sid;
				col *= 0.9 + 0.12 * vn(q * vec2(30.0, 4.0));
				float spangle = vn(q * 90.0);
				col *= 0.94 + 0.1 * spangle;
				float runs = smoothstep(0.45, 0.85, vn(vec2(q.x * 5.0, q.y * 0.6) + sheet)) * (0.6 + 0.4 * n);
				float rust = max(runs * 0.6, smoothstep(0.55, 0.8, vn(q * 3.0 + 7.0)) * 0.5);
				rust = max(rust, lapy * 0.7 + lapx * 0.4);
				vec3 rc = vec3(0.42, 0.2, 0.09) * (0.7 + 0.6 * fine);
				col = mix(col, rc, clamp(rust, 0.0, 1.0) * (under ? 0.3 : 0.75));
				float nail = (1.0 - smoothstep(0.004, 0.008, length(vec2(fract(k + 0.5) - 0.5, (fract(q.y / 0.9) - 0.5) * 0.9 / 0.076) * 0.076)))
						* step(0.5, fract(k * 0.25));
				col = mix(col, vec3(0.2, 0.2, 0.21), nail);
				metal = mix(0.45, 0.05, rust);
				rough = mix(0.42, 0.9, rust);
				height = corr * 0.009 - lapy * 0.003 + nail * 0.002;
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
				col = mix(col, mc, clamp(moss, 0.0, 1.0) * 0.75);
				col = mix(col, col * 0.25, gap);
				height = c.z * 0.012 - gap * 0.008 + wg.y;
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
			float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 0.3;
			float grout = 1.0 - smoothstep(0.002, 0.004 + px, e);
			float chk = mod(c.x + c.y, 2.0);
			vec3 tc = mix(col, col * COLOR.a, chk);
			tc *= 0.92 + 0.1 * h21(c) + 0.04 * n;
			float wear = smoothstep(0.55, 0.8, vn(q * 0.6 + 2.0));
			tc *= 1.0 - 0.08 * wear * fine;
			float chip = step(0.93, h21(c + 7.0)) * (1.0 - smoothstep(0.0, 0.03, length(f - vec2(step(0.5, h21(c + 1.0)), step(0.5, h21(c + 2.0)))) * 0.3));
			tc = mix(tc, vec3(0.55, 0.5, 0.45), chip);
			col = mix(tc, vec3(0.42, 0.4, 0.37), grout);
			rough = mix(0.28 + 0.3 * wear, 0.9, max(grout, chip));
			height = -grout * 0.002 - chip * 0.002;
		} else if (mode == 5) {
			// PRESSED: a pressed-tin ceiling, 61 cm squares: a bead round each, a raised field, a rosette in the middle
			// and fans in the corners; painted, the paint worn through to tin in places.
			vec2 c = floor(q / 0.61);
			vec2 f = fract(q / 0.61) - 0.5;
			float r = length(f);
			float a = atan(f.y, f.x);
			float bead = 1.0 - smoothstep(0.0, 0.02, abs(max(abs(f.x), abs(f.y)) - 0.46));
			float field = smoothstep(0.43, 0.41, max(abs(f.x), abs(f.y))) - smoothstep(0.37, 0.35, max(abs(f.x), abs(f.y)));
			float petals = smoothstep(0.02, 0.0, abs(r - (0.12 + 0.05 * abs(cos(a * 4.0))))) + (1.0 - smoothstep(0.04, 0.06, r));
			float ring = 1.0 - smoothstep(0.0, 0.012, abs(r - 0.25));
			vec2 cf = abs(f) - 0.5;
			float fan = (1.0 - smoothstep(0.0, 0.015, abs(length(cf) - 0.12))) * step(length(cf), 0.2);
			float relief = bead * 0.6 + field * 0.4 + petals * 0.8 + ring * 0.5 + fan * 0.5;
			col *= 0.88 + 0.1 * vn(q * 2.0) + 0.06 * relief;
			float worn = smoothstep(0.7, 0.85, vn(q * 4.0 + 5.0)) * relief;
			col = mix(col, vec3(0.6, 0.6, 0.62), worn * 0.6);
			metal = worn * 0.5;
			rough = 0.55;
			height = relief * 0.004;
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
			float groove = 1.0 - smoothstep(0.0, 0.05 + px * 10.0, min(fx, 1.0 - fx));
			float bead = 1.0 - smoothstep(0.0, 0.06, abs(fx - 0.5));
			col *= 0.94 + 0.06 * vn(vec2(q.x * 2.0, q.y * 6.0));
			col *= 1.0 - 0.35 * groove;
			col *= 1.0 - 0.1 * smoothstep(0.45, 0.2, lp.y) * vn(q * 20.0);
			height = -groove * 0.003 + bead * 0.0015;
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
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.35;
	if (detail && height != 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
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
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.82, 0.9, 0.95, 0.16)
			g.roughness = 0.05
			g.metallic_specular = 0.8
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = g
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

# Framed pictures and posters (no lettering: a picture tells its story without words). The design is the vertex
# colour's red times 8 (0 hills and a sun, 1 a bowl of fruit, 2 a big red apple on stripes, 3 a boat on a sea, 4 a
# jug of flowers, 5 a farm with a red barn, 6 three pears, 7 a lighthouse); UV across the picture 0..1.
const ART := """
shader_type spatial;
render_mode diffuse_burley;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
float disc(vec2 p, vec2 c, vec2 r) { return 1.0 - smoothstep(0.96, 1.04, length((p - c) / r)); }
void fragment() {
	float id = floor(COLOR.r * 8.0 + 0.5);
	vec2 p = UV;
	vec3 c = vec3(0.9, 0.86, 0.76);
	float brush = n2(p * vec2(60.0, 18.0)) * 0.5 + n2(p * 140.0) * 0.5;
	if (id < 0.5) {
		c = mix(vec3(0.98, 0.86, 0.62), vec3(0.55, 0.72, 0.9), smoothstep(0.4, 1.0, p.y));
		c = mix(c, vec3(1.0, 0.85, 0.35), disc(p, vec2(0.7, 0.7), vec2(0.1, 0.13)));
		float hill1 = 0.42 + 0.08 * sin(p.x * 5.0 + 1.0);
		float hill2 = 0.28 + 0.06 * sin(p.x * 7.0 + 3.0);
		c = mix(c, vec3(0.42, 0.55, 0.36), step(p.y, hill1));
		c = mix(c, vec3(0.3, 0.45, 0.25), step(p.y, hill2));
		c = mix(c, vec3(0.2, 0.3, 0.16), disc(p, vec2(0.25, hill2 + 0.06), vec2(0.05, 0.09)));
	} else if (id < 1.5) {
		c = mix(vec3(0.28, 0.2, 0.16), vec3(0.42, 0.33, 0.25), p.y);
		c = mix(c, vec3(0.55, 0.38, 0.22), step(p.y, 0.3));
		c = mix(c, vec3(0.85, 0.15, 0.1), disc(p, vec2(0.38, 0.48), vec2(0.13, 0.15)));
		c = mix(c, vec3(0.95, 0.65, 0.15), disc(p, vec2(0.6, 0.47), vec2(0.12, 0.13)));
		c = mix(c, vec3(0.45, 0.62, 0.2), disc(p, vec2(0.5, 0.6), vec2(0.11, 0.12)));
		c = mix(c, vec3(0.38, 0.2, 0.45), disc(p, vec2(0.7, 0.55), vec2(0.06, 0.06)) + disc(p, vec2(0.76, 0.5), vec2(0.06, 0.06)));
		c = mix(c, vec3(0.75, 0.73, 0.68), step(abs(p.x - 0.52), 0.3) * step(abs(p.y - 0.36), 0.07) * (1.0 - step(0.0, (p.y - 0.36) - (0.3 - abs(p.x - 0.52)) * 0.2)));
	} else if (id < 2.5) {
		float st = step(0.5, fract(p.x * 6.0));
		c = mix(vec3(0.97, 0.93, 0.82), vec3(0.2, 0.48, 0.36), st);
		c = mix(c, vec3(0.97, 0.93, 0.82), step(abs(p.y - 0.5), 0.36) * step(abs(p.x - 0.5), 0.4));
		float apple = max(disc(p, vec2(0.43, 0.5), vec2(0.17, 0.22)), disc(p, vec2(0.57, 0.5), vec2(0.17, 0.22)));
		c = mix(c, vec3(0.8, 0.1, 0.08) * (0.8 + 0.3 * (p.x - 0.3)), apple);
		c = mix(c, vec3(1.0, 0.75, 0.7), disc(p, vec2(0.42, 0.58), vec2(0.04, 0.06)) * apple);
		c = mix(c, vec3(0.35, 0.22, 0.1), step(abs(p.x - 0.5 - (p.y - 0.7) * 0.3), 0.012) * step(0.68, p.y) * step(p.y, 0.8));
		c = mix(c, vec3(0.3, 0.6, 0.2), disc(p, vec2(0.57, 0.77), vec2(0.07, 0.03)));
	} else if (id < 3.5) {
		c = mix(vec3(0.95, 0.88, 0.78), vec3(0.6, 0.75, 0.88), p.y);
		float sea = 0.42 + 0.015 * sin(p.x * 40.0);
		c = mix(c, vec3(0.18, 0.36, 0.52) * (0.8 + 0.3 * n2(p * vec2(30.0, 80.0))), step(p.y, sea));
		c = mix(c, vec3(0.35, 0.2, 0.12), step(abs(p.x - 0.5), 0.15 - (0.44 - p.y) * 0.6) * step(p.y, 0.47) * step(0.39, p.y));
		c = mix(c, vec3(0.97, 0.95, 0.9), step(abs(p.x - 0.52 + (p.y - 0.47) * 0.4), 0.11 * (0.8 - p.y) / 0.33) * step(0.47, p.y) * step(p.y, 0.8));
	} else if (id < 4.5) {
		c = mix(vec3(0.78, 0.72, 0.58), vec3(0.6, 0.55, 0.45), p.y);
		c = mix(c, vec3(0.3, 0.42, 0.6), disc(p, vec2(0.5, 0.25), vec2(0.13, 0.17)));
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			vec2 fc = vec2(0.5 + 0.22 * sin(fi * 2.4), 0.55 + 0.15 * cos(fi * 1.7) + 0.05);
			vec3 fcol = i % 3 == 0 ? vec3(0.9, 0.2, 0.3) : (i % 3 == 1 ? vec3(0.98, 0.8, 0.2) : vec3(0.95, 0.95, 0.9));
			c = mix(c, vec3(0.2, 0.45, 0.2), step(abs(p.x - mix(0.5, fc.x, (p.y - 0.35) / 0.25)), 0.006) * step(0.35, p.y) * step(p.y, fc.y));
			c = mix(c, fcol, disc(p, fc, vec2(0.06, 0.06)));
		}
	} else if (id < 5.5) {
		c = mix(vec3(0.95, 0.9, 0.75), vec3(0.62, 0.78, 0.92), smoothstep(0.5, 1.0, p.y));
		c = mix(c, vec3(0.7, 0.62, 0.3), step(p.y, 0.45 + 0.03 * sin(p.x * 9.0)));
		c = mix(c, vec3(0.5, 0.6, 0.3) * (0.8 + 0.3 * step(0.5, fract(p.x * 14.0 + p.y * 6.0))), step(p.y, 0.3));
		float barn = step(abs(p.x - 0.62), 0.12) * step(0.4, p.y) * step(p.y, 0.58);
		float roof = step(abs(p.x - 0.62), 0.14 - (p.y - 0.58)) * step(0.58, p.y);
		c = mix(c, vec3(0.7, 0.16, 0.12), barn);
		c = mix(c, vec3(0.3, 0.28, 0.27), roof);
		c = mix(c, vec3(0.2, 0.32, 0.18), disc(p, vec2(0.25, 0.52), vec2(0.08, 0.1)));
	} else if (id < 6.5) {
		c = mix(vec3(0.35, 0.3, 0.42), vec3(0.5, 0.45, 0.55), p.y);
		c = mix(c, vec3(0.6, 0.45, 0.3), step(p.y, 0.3));
		for (int i = 0; i < 3; i++) {
			vec2 pc = vec2(0.32 + 0.18 * float(i), 0.42 + 0.03 * float(i % 2));
			float pear = max(disc(p, pc, vec2(0.08, 0.09)), disc(p, pc + vec2(0.0, 0.09), vec2(0.05, 0.07)));
			c = mix(c, vec3(0.75, 0.72, 0.22) * (0.8 + 0.3 * (p.x - pc.x + 0.1) * 3.0), pear);
		}
	} else {
		c = mix(vec3(0.98, 0.82, 0.6), vec3(0.4, 0.5, 0.75), p.y);
		c = mix(c, vec3(0.2, 0.3, 0.45), step(p.y, 0.3));
		float tower = step(abs(p.x - 0.5), 0.05 + (0.75 - p.y) * 0.06) * step(0.3, p.y) * step(p.y, 0.75);
		float band = step(0.5, fract(p.y * 8.0));
		c = mix(c, mix(vec3(0.95, 0.94, 0.9), vec3(0.8, 0.15, 0.12), band), tower);
		c = mix(c, vec3(1.0, 0.95, 0.6), disc(p, vec2(0.5, 0.8), vec2(0.04, 0.05)));
		c = mix(c, vec3(0.3, 0.28, 0.27), step(abs(p.x - 0.5), 0.12 - (p.y - 0.2) * 0.5) * step(0.2, p.y) * step(p.y, 0.32));
	}
	c *= 0.9 + 0.14 * brush;
	// canvas weave, a varnish
	c *= 0.96 + 0.05 * step(0.5, fract(p.x * 220.0)) * step(0.5, fract(p.y * 220.0));
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = 0.55;
}
"""


# A framed picture hung on a wall: `c` its middle in front of the wall face, `out` the way it faces, `wide` x `tall`.
static func picture(k: Dictionary, c: Vector3, out: Vector3, wide: float, tall: float, design: int, frame: Color) -> void:
	var along := Vector3.UP.cross(out).normalized()
	var bas := Basis(along, Vector3.UP, out)
	var fw := 0.05
	var paint := s(k, "gloss")
	P.hbox(paint, c + bas * Vector3(0, tall * 0.5 + fw * 0.5, 0), Vector3(wide + fw * 2.0, fw, 0.035), frame, bas)
	P.hbox(paint, c - bas * Vector3(0, tall * 0.5 + fw * 0.5, 0), Vector3(wide + fw * 2.0, fw, 0.035), frame, bas)
	P.hbox(paint, c + bas * Vector3(wide * 0.5 + fw * 0.5, 0, 0), Vector3(fw, tall, 0.035), frame.darkened(0.05), bas)
	P.hbox(paint, c - bas * Vector3(wide * 0.5 + fw * 0.5, 0, 0), Vector3(fw, tall, 0.035), frame.darkened(0.05), bas)
	P.hbox(paint, c - out * 0.012, Vector3(wide, tall, 0.012), Color(0.3, 0.26, 0.2), bas)   # the backing board
	var st := s(k, "art")
	var dc := Color(design / 8.0 + 0.01, 0, 0)
	var a := c + out * 0.0 - along * wide * 0.5 - Vector3.UP * tall * 0.5
	var corners := [a, a + along * wide, a + along * wide + Vector3.UP * tall, a + Vector3.UP * tall]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for tri: Array in [[0, 2, 1], [0, 3, 2]]:
		for j: int in tri:
			st.set_color(dc)
			st.set_normal(out)
			st.set_uv(uvs[j])
			st.add_vertex(corners[j])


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
			P.tube(iron, [at - Vector3.UP * 0.035, at + Vector3.UP * 0.035], 0.0055, frame.darkened(0.35), 8)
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
	var state: int = win[5]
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
	if int(win[5]) == 0:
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
static func bands(ops: Dictionary, by: float, doors: Array, face: int, DK, nth := 0) -> Dictionary:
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


# A lamp shade hanging from `at` (its top): an enamel cone, closed at the top, white inside.
static func shade(st: SurfaceTool, at: Vector3, r_top: float, r_bot: float, h: float, outc: Color, inc: Color) -> void:
	P.lathe(st, [[r_bot, -h, outc], [r_bot - 0.004, -h + 0.02], [lerpf(r_top, r_bot, 0.35), -h * 0.55], [r_top, -0.02], [r_top * 0.6, 0.0], [0.0, 0.004]], at, 20)
	P.lathe(st, [[0.0, -0.012, inc], [r_top * 0.95, -0.03], [lerpf(r_top, r_bot, 0.35) - 0.006, -h * 0.55], [r_bot - 0.008, -h + 0.004]], at, 20)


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
			P.tube(ironst, [ax - Vector3.UP * 0.045, ax + Vector3.UP * 0.03], 0.0045, iron.lightened(0.1), 5)
			P.hbox(ironst, ax + along * sg * 0.025 - Vector3.UP * 0.034, Vector3(0.05, 0.022, 0.008), iron, bas)
		var diag := Vector2(ww * 0.5 - 0.16, hh - 0.46)
		var ang := atan2(diag.y, diag.x) * sg
		P.hbox(paint, o + along * sg * ww * 0.25 + Vector3.UP * (hh * 0.5 + 0.01) + out * 0.033, Vector3(diag.length(), 0.09, 0.028), wood.darkened(0.14), bas * Basis(Vector3.BACK, ang))
	P.hbox(ironst, o + Vector3.UP * (hh * 0.5 + 0.01) + out * 0.06, Vector3(0.16, 0.03, 0.02), iron, bas)   # the latch bar
