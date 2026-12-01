# Enterable buildings, built procedurally: real door and window openings, floors,
# stairs/ramps and roofs, so angels and demons can walk in and out (Ted's wife's
# Creative note, Nov 25). Map piece type "building": make(kind, look) returns a
# Node3D (one merged ArrayMesh, a surface per material, plus a StaticBody3D of
# box/convex shapes on collision layer 1). Origin = bottom centre, front (main
# door) faces +Z. Meshes and shapes are cached per kind/look/quality and shared.
#
# Sizes for players: doorways >= 1.6 m wide and 2.4 m tall, steps <= 0.22 m rise
# and >= 1.3 m wide, storeys >= 2.8 m clear. Windows are open holes, so people can
# peek in. Surface detail (bricks, planks, tiles, stone) is drawn by one small
# shader from metre-scaled UVs; colours are vertex colours.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")

const KINDS := {
	"cottage": "Cottage",
	"townhouse": "Townhouse",
	"shop": "Corner Shop",
	"barn": "Barn",
	"chapel": "Chapel",
	"den": "Demon Den",   # (Sara, Nov 28: "The angels have a chapel. The demons don't have any building.")
	"ruin": "Ruined House",
	# Gates (Ted, Nov 26: "make the gate into an actual gate... one closed-gate option, and an opened-gate
	# option"): not walk-in buildings, but built the same way (Creative lists them on their own).
	"gate": "Graveyard Gate (closed)",
	"gate_open": "Graveyard Gate (open)",
	"arch_gate": "Arched Gate (closed)",
	"arch_gate_open": "Arched Gate (open)",
	# Deciduous trees (Ted's wife, Nov 26): grown in trees.gd, placed like the rest.
	"oak": "Oak tree",
	"birch": "Birch tree",
	# (Sara, Nov 28, with pictures: more kinds of tree)
	"maple": "Maple tree",
	"park_round": "Street tree (round clumps)",
	"park_oval": "Street tree (tall oval)",
	"arborvitae": "Arborvitae",
	"palm": "Palm tree",
	# Road signs (Ted, Nov 27): road_signs.gd
	"sign_stop": "Stop sign",
	"sign_yield": "Yield sign",
	"sign_speed": "Speed limit sign",
	"sign_noentry": "Do Not Enter sign",
	"sign_oneway": "One Way sign",
	"sign_noparking": "No Parking sign",
	"sign_crossing": "Pedestrian crossing sign",
	"sign_deadend": "Dead End sign",
	"sign_railroad": "Railroad crossing sign",
	"sign_demons": "Demon crossing sign",
	# (Ted's wife, Nov 27: "a version of dumpster that is open and can be entered by angels and demons")
	"dumpster_open": "Dumpster (open, climb in)",
	# (Sara, Nov 27: curbs, straight and 90 degree: curbs.gd)
	"curb": "Curb (straight)",
	"curb_corner": "Curb (90° corner)",
	# (Ted, Nov 29: hooks to hang things on the walls: hooks.gd)
	"hook_wall": "Wall hook (forged iron)",
	"hook_coat": "Coat hook (double, brass)",
	"hook_pegs": "Peg rail (four wooden pegs)",
	"hook_nail": "Nail in the wall",
	"hook_bracket": "Wall bracket (arm with a hook)",
	"hook_ceiling": "Ceiling hook on a chain",
	"hook_rail": "Butcher's rail (three S-hooks)",
}
const GATES := ["gate", "gate_open", "arch_gate", "arch_gate_open"]
const TREES := ["oak", "birch", "maple", "park_round", "park_oval", "arborvitae", "palm"]
const SIGNS := ["sign_stop", "sign_yield", "sign_speed", "sign_noentry", "sign_oneway", "sign_noparking",
		"sign_crossing", "sign_deadend", "sign_railroad", "sign_demons"]
const RoadSigns = preload("res://scripts/road_signs.gd")
const Curbs = preload("res://scripts/curbs.gd")
const CURBS := ["curb", "curb_corner"]
const Hooks = preload("res://scripts/hooks.gd")
const HOOKS := ["hook_wall", "hook_coat", "hook_pegs", "hook_nail", "hook_bracket", "hook_ceiling", "hook_rail"]


# Gates, trees and signs can be resized in Creative (Ted's wife, Nov 27: "make the gates resizable"): "size" is a
# scale on each axis, like a structure's. (Walk-in buildings keep their size: floors and stairs are made to fit.)
static func scalable(kind: String) -> bool:
	return kind in GATES or kind in TREES or kind in SIGNS or kind in CURBS or kind in HOOKS
const Trees = preload("res://scripts/trees.gd")
const ChapelBell = preload("res://scripts/chapel_bell.gd")
const DemonDen = preload("res://scripts/demon_den.gd")
const ChapelButtress = preload("res://scripts/chapel_buttress.gd")
const ChapelDress = preload("res://scripts/chapel_dress.gd")

const T := 0.25 # wall thickness
const FLOOR := 0.15 # ground floor top

# Materials (one mesh surface each).
enum { PLASTER, BRICK, STONE, PLANKS, ROOF, TRIM, HAY, BOARDS, FLAG, TIMBER, IRON, GOLD, STAINED, ASHLAR, CHECKER, DRESSED, MARBLE, FRONTAL, WATER, SANCT, TAPESTRY, GLOW, CARVED }

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
varying float up_y;

void vertex() {
	up_y = NORMAL.y;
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

// one feather of an embroidered wing: under 1 inside (p from the shoulder, the feather lying along `ang`)
float feather(vec2 p, float ang, float len, float wid) {
	vec2 q = vec2(p.x * cos(ang) + p.y * sin(ang), -p.x * sin(ang) + p.y * cos(ang));
	return length((q - vec2(len * 0.5, 0.0)) / vec2(len * 0.5, wid));
}

float seg2(vec2 p, vec2 a, vec2 b) {
	vec2 ba = b - a;
	return length(p - a - ba * clamp(dot(p - a, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0));
}
// One of six holy runes, drawn in a cell (p.x about -0.3..0.3, p.y -0.45..0.45): how far p is from its strokes.
float holy_rune(vec2 p, float id) {
	float d = 9.0;
	if (id < 0.5) {            // a figure in a robe with its arms raised (it needs its head and robe: a bare stave with two arms is a real rune with ugly owners)
		d = min(abs(length(p - vec2(0.0, 0.3)) - 0.11), min(seg2(p, vec2(0.0, 0.1), vec2(-0.29, 0.36)), seg2(p, vec2(0.0, 0.1), vec2(0.29, 0.36))));
		d = min(d, min(seg2(p, vec2(0.0, 0.14), vec2(-0.17, -0.45)), min(seg2(p, vec2(0.0, 0.14), vec2(0.17, -0.45)), seg2(p, vec2(-0.17, -0.45), vec2(0.17, -0.45)))));
	} else if (id < 1.5) {     // a halo on a staff
		d = min(abs(length(p - vec2(0.0, 0.22)) - 0.2), min(seg2(p, vec2(0.0, 0.02), vec2(0.0, -0.45)), seg2(p, vec2(-0.2, -0.2), vec2(0.2, -0.2))));
	} else if (id < 2.5) {     // a lantern: a diamond on a stem, a spark in it
		d = min(min(seg2(p, vec2(0.0, 0.45), vec2(0.25, 0.1)), seg2(p, vec2(0.25, 0.1), vec2(0.0, -0.25))), min(seg2(p, vec2(0.0, -0.25), vec2(-0.25, 0.1)), seg2(p, vec2(-0.25, 0.1), vec2(0.0, 0.45))));
		d = min(d, min(seg2(p, vec2(0.0, -0.25), vec2(0.0, -0.45)), length(p - vec2(0.0, 0.1)) - 0.02));
	} else if (id < 3.5) {     // wings: two chevrons
		d = min(min(seg2(p, vec2(-0.27, 0.1), vec2(0.0, 0.43)), seg2(p, vec2(0.0, 0.43), vec2(0.27, 0.1))), min(seg2(p, vec2(-0.27, -0.32), vec2(0.0, 0.02)), seg2(p, vec2(0.0, 0.02), vec2(0.27, -0.32))));
	} else if (id < 4.5) {     // a bow and its star
		d = seg2(p, vec2(-0.16, -0.45), vec2(-0.16, 0.45));
		vec2 q = p - vec2(-0.16, 0.18);
		d = min(d, max(abs(length(q) - 0.26), -q.x));
		d = min(d, length(p - vec2(0.16, -0.3)) - 0.03);
	} else {                   // a sun
		d = abs(length(p) - 0.13);
		d = min(d, min(min(seg2(p, vec2(0.0, 0.24), vec2(0.0, 0.45)), seg2(p, vec2(0.0, -0.24), vec2(0.0, -0.45))), min(seg2(p, vec2(0.22, 0.0), vec2(0.3, 0.0)), seg2(p, vec2(-0.22, 0.0), vec2(-0.3, 0.0)))));
	}
	return d;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec2 uv = UV;
	float sh = 1.0;
	float rough = 0.88;
	float metal = 0.0;
	float height = 0.0;
	vec3 emit = vec3(0.0);
	if (detail) {
		float n = vn(uv * 1.7) * 0.6 + vn(uv * 6.0) * 0.4;
		if (mode == 0) {
			sh = 0.9 + 0.14 * n;
			sh *= 0.97 + 0.03 * vn(uv * 23.0);
		} else if (mode == 1) {
			vec2 b = uv / vec2(0.44, 0.2);
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0);
			vec2 id = floor(b);
			vec2 f = fract(b);
			float e = min(min(f.x, 1.0 - f.x) * 0.44, min(f.y, 1.0 - f.y) * 0.2);
			float mortar = 1.0 - smoothstep(0.012, 0.024, e);
			vec3 bc = base * (0.8 + 0.32 * h21(id)) * (0.9 + 0.14 * n);
			bc *= 0.86 + 0.14 * smoothstep(0.02, 0.06, e);
			base = mix(bc, vec3(0.62, 0.6, 0.56), mortar * 0.85);
		} else if (mode == 2 || mode == 8) {
			vec2 cell = mode == 2 ? vec2(0.62, 0.34) : vec2(0.8, 0.8);
			vec2 b = uv / cell;
			float row = floor(b.y);
			b.x += h21(vec2(row, 3.1));
			vec2 id = floor(b);
			vec2 f = fract(b);
			float e = min(min(f.x, 1.0 - f.x) * cell.x, min(f.y, 1.0 - f.y) * cell.y);
			float mortar = 1.0 - smoothstep(0.015, 0.035, e);
			vec3 sc = base * (0.8 + 0.28 * h21(id)) * (0.84 + 0.22 * n);
			sc *= 0.84 + 0.16 * smoothstep(0.02, 0.1, e);
			base = mix(sc, base * 0.5, mortar);
		} else if (mode == 3 || mode == 7) {
			vec2 p = mode == 3 ? uv : uv.yx;
			float w = mode == 3 ? 0.2 : 0.3;
			float row = floor(p.y / w);
			float len = 2.2;
			float x = p.x + h21(vec2(row, 7.0)) * len;
			float seg = floor(x / len);
			float fy = fract(p.y / w);
			float fx = fract(x / len);
			float gap = max(1.0 - smoothstep(0.0, 0.07, min(fy, 1.0 - fy)), 1.0 - smoothstep(0.0, 0.006, min(fx, 1.0 - fx)));
			// the shared wood grain (wood_grain.gd), each board starting somewhere of its own in it
			vec2 board = vec2(row, seg);
			vec3 wg = wood_grain(vec2(x + h21(board + 1.3) * 40.0, p.y + h21(board + 5.7) * 3.0), mode == 7 ? 0.8 : 0.45);
			vec3 pc = base * (0.86 + 0.2 * h21(board)) * wg.x;
			base = mix(pc, base * 0.35, gap * 0.8);
			rough = wg.z;
		} else if (mode == 4) {
			// (Ted, Nov 29: the shingles "clearly look like a flat sheet".) Slates lapped in courses: every one
			// a wedge, thick at its lower edge and tucked under the course above, which throws a shadow on
			// it; the lower edges uneven and chipped, no two slates quite one width or shade, a riven face,
			// lichen on a few. The light catches the steps (a bump: the roof is still two flat slabs).
			// Underneath and at its cut ends it is boards (it was slates on the ceiling too).
			if (abs(up_y) < 0.2) {
				// a cut end (the verge): one dark barge board, the grain along the slope. (It drew boards in
				// level rows there, which striped the sloping edge: Ted, Nov 29.)
				vec3 wgv = wood_grain(vec2(uv.y * 1.3 + abs(uv.x), abs(uv.x) * 0.8 - uv.y * 0.5), 0.5);
				base = vec3(0.17, 0.1, 0.055) * wgv.x;
				rough = 0.85;
			} else if (up_y < 0.25 && COLOR.a < 0.9) {
				// the thick lower edge of a course of slates (_slate_courses marks its slabs with alpha): stone,
				// in its own shadow. (It was drawn as the boards under the roof are: a brown stripe under every course.)
				base *= 0.42 * (0.8 + 0.4 * vn(vec2(uv.x * 30.0, uv.y * 60.0)));
				rough = 0.8;
			} else if (up_y < 0.25) {
				float rowb = floor(uv.y / 0.2);
				float fyb = fract(uv.y / 0.2);
				float gapb = 1.0 - smoothstep(0.0, 0.05, min(fyb, 1.0 - fyb));
				vec3 wgb = wood_grain(vec2(uv.x + h21(vec2(rowb, 2.0)) * 30.0, uv.y * 2.0), 0.5);
				base = vec3(0.19, 0.115, 0.06) * (0.85 + 0.3 * h21(vec2(rowb, 5.0))) * wgb.x;
				base = mix(base, base * 0.3, gapb * 0.8);
				rough = 0.85;
				height = -gapb * 0.004;
			} else {
			vec2 cell = vec2(0.36, 0.3);
			vec2 b = uv / cell;
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0) + 0.24 * (h21(vec2(row, 1.7)) - 0.5);
			vec2 id = floor(b);
			vec2 f = fract(b);
			float hid = h21(id);
			float butt = 0.07 * h21(id + 3.0) + 0.05 * vn(vec2(uv.x * 34.0, row * 3.0));
			float gapx = 1.0 - smoothstep(0.0, 0.03, min(f.x, 1.0 - f.x));
			float under = 1.0 - smoothstep(butt - 0.02, butt, f.y);
			float shadow = smoothstep(0.78, 1.0, f.y) * 0.5 + under * 0.45;
			float riven = vn(vec2(uv.x * 55.0, uv.y * 8.0 + hid * 9.0));
			// (Ted, Nov 29: "a little 'grain' to the wide, flat area of each... shingle": the cleavage of the
			// stone, fine streaks running down each slate, no two alike)
			float grain = vn(vec2(uv.x * 170.0 + hid * 31.0, uv.y * 7.0 + hid * 5.0)) * 0.6 + vn(vec2(uv.x * 420.0, uv.y * 16.0 + hid * 3.0)) * 0.4;
			vec3 tc = base * (0.72 + 0.4 * hid) * (0.88 + 0.16 * n) * (0.94 + 0.1 * riven) * (0.84 + 0.32 * grain);
			tc = mix(tc, tc * vec3(0.78, 0.95, 0.74) + 0.02, step(0.88, h21(id + 9.0)) * smoothstep(0.4, 0.7, vn(uv * 5.0)) * 0.6);
			tc *= 1.0 - shadow;
			tc *= 1.0 + 0.22 * (1.0 - smoothstep(0.0, 0.06, f.y - butt)) * (1.0 - under);
			base = mix(tc, base * 0.3, gapx * 0.8 * (1.0 - under));
			height = (1.0 - under) * (0.016 * (1.0 - f.y) + 0.0025 * riven + 0.0022 * grain) - gapx * 0.006;
			rough = 0.7 + 0.18 * n;
			}
		} else if (mode == 13) {
			// the chapel's walls: coursed limestone. Courses of three heights, blocks of uneven length with
			// no two joints in line, soft worn faces, a warmer stone here and there, pale mortar set back
			float fb = fract(uv.y / 0.84) * 0.84;
			float rowi = floor(uv.y / 0.84) * 3.0;
			float y0 = 0.0;
			float rh = 0.34;
			if (fb > 0.56) {
				y0 = 0.56;
				rh = 0.28;
				rowi += 2.0;
			} else if (fb > 0.34) {
				y0 = 0.34;
				rh = 0.22;
				rowi += 1.0;
			}
			float fy = fb - y0;
			float hr = h21(vec2(rowi, 9.1));
			float bl = mix(0.45, 0.8, hr);
			float x = uv.x / bl + hr * 7.3;
			float id0 = floor(x);
			float cell = (x - id0 < h21(vec2(id0, rowi)) * 0.3) ? id0 - 1.0 : id0;
			float left = cell + h21(vec2(cell, rowi)) * 0.3;
			float right = cell + 1.0 + h21(vec2(cell + 1.0, rowi)) * 0.3;
			float e = min(min(x - left, right - x) * bl, min(fy, rh - fy));
			vec2 bid = vec2(cell, rowi);
			float hb = h21(bid + 2.7);
			float mortar = 1.0 - smoothstep(0.007, 0.018, e);
			vec3 sc = base * (0.8 + 0.3 * hb) * (0.88 + 0.2 * n);
			sc = mix(sc, sc * vec3(1.1, 0.98, 0.8), step(0.72, h21(bid + 5.0)) * 0.4);
			sc = mix(sc, sc * vec3(0.86, 0.9, 0.98), step(0.85, h21(bid + 15.0)) * 0.4);
			float pit = smoothstep(0.62, 0.85, vn(uv * 90.0)) * smoothstep(0.4, 0.6, vn(uv * 7.0 + 3.0));
			sc *= (0.9 + 0.1 * smoothstep(0.01, 0.07, e)) * (1.0 - 0.14 * pit);
			base = mix(sc, base * 0.6 + 0.05, mortar * 0.9);
			height = (1.0 - mortar) * (0.007 + 0.005 * hb) + n * 0.002 - pit * 0.0015;
			rough = 0.92;
		} else if (mode == 14) {
			// the chapel's floor: pale and dark marble tiles laid on the diagonal, polished, each veined its
			// own way, the path up the middle walked dull
			vec2 q = vec2(uv.x + uv.y, uv.x - uv.y) / 0.74;
			vec2 id = floor(q);
			vec2 f = fract(q);
			float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 0.52;
			float joint = 1.0 - smoothstep(0.003, 0.009, e);
			float dk = mod(id.x + id.y, 2.0);
			vec2 w = uv + h21(id) * 13.0;
			float vein = 1.0 - smoothstep(0.0, 0.06, abs(vn(w * 2.3 + vn(w * 5.0) * 0.9) - 0.5));
			float fine = 1.0 - smoothstep(0.0, 0.03, abs(vn(w * 7.0 + 11.0 + vn(w * 15.0) * 0.6) - 0.5));
			vec3 pale = base * (1.02 + 0.08 * vn(w * 3.0));
			vec3 dark = base * vec3(0.3, 0.28, 0.33) * (0.9 + 0.3 * vn(w * 3.0));
			vec3 tc = mix(pale, dark, dk);
			tc = mix(tc, mix(pale * vec3(0.72, 0.72, 0.78), dark * 2.6, dk), max(vein * 0.5, fine * 0.3));
			float worn = smoothstep(1.3, 0.2, abs(uv.x)) * (0.5 + 0.5 * vn(uv * 1.3));
			base = mix(tc, base * 0.3, joint);
			rough = mix(mix(0.2, 0.55, worn) + 0.1 * n, 0.9, joint);
			height = -joint * 0.003;
		} else if (mode == 15) {
			// dressed stone (the chapel's buttresses, plinth and bell tower): big squared blocks, rubbed smooth.
			// (Ted, Nov 29: every face was tooled in fine slanting strokes, and that was "hard to look at":
			// lines that close together shimmer as you move. Gone: a soft mottle and a few specks instead.)
			vec2 cell = vec2(0.86, 0.43);
			vec2 b = uv / cell;
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0) + 0.16 * (h21(vec2(row, 5.5)) - 0.5);
			vec2 id = floor(b);
			vec2 f = fract(b);
			float e = min(min(f.x, 1.0 - f.x) * cell.x, min(f.y, 1.0 - f.y) * cell.y);
			float joint = 1.0 - smoothstep(0.004, 0.011, e);
			float mott = vn(uv * 2.6 + h21(id) * 9.0) * 0.65 + vn(uv * 9.0) * 0.35;
			float speck = smoothstep(0.72, 0.9, vn(uv * 60.0)) * smoothstep(0.45, 0.6, vn(uv * 5.0 + 2.0));
			vec3 sc = base * (0.94 + 0.1 * h21(id)) * (0.93 + 0.1 * mott);
			sc *= 1.0 - 0.07 * speck;
			sc *= 0.94 + 0.06 * smoothstep(0.0, 0.05, e);
			base = mix(sc, base * 0.5, joint);
			height = (1.0 - joint) * 0.005 + mott * 0.0012 - speck * 0.0008;
			rough = 0.84;
		} else if (mode == 16) {
			// white marble, polished (the altar): soft grey clouds, grey veins and a few fine gold ones
			vec2 w = uv;
			float v1 = 1.0 - smoothstep(0.0, 0.07, abs(vn(w * 3.1 + vn(w * 7.0) * 1.3) - 0.5));
			float v2 = 1.0 - smoothstep(0.0, 0.03, abs(vn(w * 8.0 + 17.0 + vn(w * 19.0) * 0.9) - 0.5));
			float v3 = (1.0 - smoothstep(0.0, 0.018, abs(vn(w * 5.0 + 41.0 + vn(w * 23.0) * 0.5) - 0.5))) * smoothstep(0.5, 0.7, vn(w * 1.7 + 9.0));
			base *= 0.9 + 0.12 * vn(w * 2.0) + 0.04 * vn(w * 30.0);
			base = mix(base, base * vec3(0.55, 0.57, 0.66), v1 * 0.7);
			base = mix(base, base * vec3(0.72, 0.72, 0.78), v2 * 0.45);
			base = mix(base, base * vec3(0.95, 0.72, 0.36), v3 * 0.7);
			rough = 0.16 + 0.1 * n;
			height = -(v1 * 0.0006 + v3 * 0.0004);
		} else if (mode == 17) {
			// the altar's frontal (Ted, Nov 29: "something angelic and beautiful"): midnight-blue velvet
			// sewn with stars, a border of gold braid, and in the middle a pair of white wings spread either
			// side of a golden eight-pointed star in a rayed halo. Measured from the chapel's own middle (the altar stands
			// on it) and from a fixed height: the cloth is only ever hung there.
			vec2 p = vec2(uv.x, uv.y - 0.96);
			float ax = abs(p.x);
			vec3 velvet = vec3(0.012, 0.03, 0.2) * (0.75 + 0.5 * vn(uv * 60.0)) * (0.8 + 0.4 * vn(vec2(uv.x * 9.0, uv.y * 2.0)));
			vec3 gold = vec3(0.86, 0.6, 0.17) * (0.75 + 0.4 * (0.5 + 0.5 * sin((uv.x - uv.y) * 900.0)));
			vec3 silk = vec3(0.9, 0.9, 0.86) * (0.85 + 0.2 * (0.5 + 0.5 * sin((uv.x + uv.y) * 800.0)));
			float g = 0.0;      // gold thread
			float wsilk = 0.0;  // white silk
			// the field: a damask, as the hangings' (it was sewn with small stars that read as "x" marks)
			vec2 dmq = vec2(uv.x + uv.y, uv.x - uv.y) / 0.12;
			vec2 dmf = fract(dmq) - 0.5;
			velvet *= 1.0 + 0.5 * (1.0 - smoothstep(0.3, 0.36, length(dmf) * (1.0 + 0.4 * cos(atan(dmf.y, dmf.x) * 4.0))));
			// the braid down both sides (and along the top of the fall)
			float braid = (1.0 - smoothstep(0.012, 0.016, abs(ax - 0.69))) + (1.0 - smoothstep(0.003, 0.005, abs(ax - 0.655)));
			braid = max(braid, (1.0 - smoothstep(0.012, 0.016, abs(p.y - 0.39))) * step(ax, 0.7));
			float knots = step(0.5, fract((p.y + ax) * 40.0));
			g = max(g, braid * (0.7 + 0.3 * knots));
			// halo and rays
			vec2 c = p - vec2(0.0, 0.03);
			float r = length(c);
			float ang = atan(c.y, c.x);
			float halo = 1.0 - smoothstep(0.009, 0.013, abs(r - 0.15));
			float ray = (1.0 - smoothstep(0.1, 0.22, abs(fract(ang * 24.0 / 6.28318) - 0.5) * 2.0)) * step(0.17, r)
					* (1.0 - smoothstep(0.2, 0.25 + 0.035 * step(0.5, fract(ang * 12.0 / 6.28318 + 0.25)), r));
			// wings: seven feathers fanned from each shoulder, the long ones highest
			float wing = 9.0;
			vec2 sp = vec2(ax - 0.07, c.y + 0.02);
			for (int i = 0; i < 7; i++) {
				float t = float(i) / 6.0;
				float fa = mix(1.25, -0.5, t);
				float fl = mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159);
				wing = min(wing, feather(sp, fa, fl, 0.034 + 0.012 * sin(t * 3.14159)));
			}
			wing = min(wing, length(sp / vec2(0.09, 0.07)));
			float win = 1.0 - smoothstep(0.86, 0.94, wing);
			float wedge = (1.0 - smoothstep(0.94, 1.02, wing)) - win;
			velvet = mix(velvet, velvet * 0.4, (1.0 - smoothstep(0.17, 0.3, r)) * 0.6);
			g = max(g, max(halo, ray) * (1.0 - win));
			wsilk = win;
			g = max(g, wedge);
			// an eight-pointed star in the halo, over everything (it was a cross until Ted, Nov 29: "something
			// cooler and not so religion-specific")
			float lim = 0.118 * (0.34 + 0.66 * pow(abs(cos(ang * 4.0)), 2.6));
			float emb = 1.0 - smoothstep(lim - 0.004, lim, r);
			float rim = 1.0 - smoothstep(lim + 0.007, lim + 0.011, r);
			wsilk = max(wsilk * (1.0 - rim), 0.0);
			g = max(g * (1.0 - rim), emb);
			velvet = mix(velvet, vec3(0.01, 0.015, 0.09), rim * (1.0 - emb));
			base = mix(velvet, silk * (1.0 - 0.35 * smoothstep(0.5, 0.9, wing)), wsilk);
			base = mix(base, gold, clamp(g, 0.0, 1.0));
			metal = clamp(g, 0.0, 1.0) * 0.8;
			rough = mix(mix(0.95, 0.5, wsilk), 0.34, clamp(g, 0.0, 1.0));
			height = clamp(g, 0.0, 1.0) * 0.0012 + wsilk * 0.0008;
			emit = gold * clamp(g, 0.0, 1.0) * 0.05;
		} else if (mode == 18) {
			// blessed water (the chapel's font): the pool rippling out from where the stream falls into it,
			// and the stream itself, running down
			if (up_y > 0.7) {
				vec2 c = uv - vec2(-2.97, 4.85);
				float r = length(c);
				float rip = sin(r * 60.0 - TIME * 5.0) * exp(-r * 4.0) + 0.3 * sin(uv.x * 23.0 + TIME * 1.3) * sin(uv.y * 19.0 - TIME * 1.1);
				base = mix(vec3(0.1, 0.38, 0.62), vec3(0.7, 0.92, 1.0), clamp(0.45 + 0.4 * rip, 0.0, 1.0));
				emit = vec3(0.2, 0.5, 0.75) * max(0.3 + 0.25 * rip, 0.05);
				rough = 0.06;
				height = rip * 0.0015;
			} else {
				float fl = vn(vec2(uv.x * 40.0, uv.y * 7.0 + TIME * 6.0));
				base = mix(vec3(0.45, 0.78, 1.0), vec3(1.0), fl);
				emit = base * 0.45;
				rough = 0.1;
			}
		} else if (mode == 19) {
			// The sanctuary floor (Ted, Nov 29: "much more fancy, and angelic"): white marble inlaid with gold.
			// Before the altar a halo round an eight-pointed star on a disc of lapis, rays about it, a wing of
			// pearl and gold spread either side; a double gold line round the floor, a chain of gold lozenges
			// along the lower step. Measured from the chapel's own middle: it is only ever laid there.
			vec2 w = uv;
			float v1 = 1.0 - smoothstep(0.0, 0.07, abs(vn(w * 3.1 + vn(w * 7.0) * 1.3) - 0.5));
			float v2 = 1.0 - smoothstep(0.0, 0.03, abs(vn(w * 8.0 + 17.0 + vn(w * 19.0) * 0.9) - 0.5));
			base *= 0.92 + 0.1 * vn(w * 2.0);
			base = mix(base, base * vec3(0.6, 0.62, 0.7), v1 * 0.5);
			base = mix(base, base * vec3(0.95, 0.8, 0.5), v2 * 0.35);
			rough = 0.14 + 0.1 * n;
			if (up_y > 0.7) {
				float g = 0.0;
				float ax = abs(uv.x);
				vec3 gold = vec3(0.86, 0.6, 0.17) * (0.85 + 0.25 * vn(uv * 40.0));
				g = max(g, (1.0 - smoothstep(0.012, 0.016, abs(uv.y + 3.14))) * step(ax, 3.02));
				g = max(g, (1.0 - smoothstep(0.005, 0.008, abs(uv.y + 3.2))) * step(ax, 2.96));
				g = max(g, (1.0 - smoothstep(0.012, 0.016, abs(ax - 3.01))) * step(uv.y, -3.13));
				g = max(g, (1.0 - smoothstep(0.005, 0.008, abs(ax - 2.95))) * step(uv.y, -3.2));
				float lz = abs(fract(uv.x / 0.3) - 0.5) * 0.3 + abs(uv.y + 2.85);
				g = max(g, (1.0 - smoothstep(0.07, 0.075, lz)) * smoothstep(0.045, 0.05, lz) * step(-3.0, uv.y));
				vec2 p = vec2(uv.x, -(uv.y + 3.72));
				float r = length(p);
				float ang = atan(p.y, p.x);
				float ring = max(1.0 - smoothstep(0.014, 0.018, abs(r - 0.3)), 1.0 - smoothstep(0.004, 0.007, abs(r - 0.345)));
				float ray = (1.0 - smoothstep(0.12, 0.26, abs(fract(ang * 16.0 / 6.28318) - 0.5) * 2.0)) * step(0.365, r)
						* (1.0 - smoothstep(0.4, 0.42 + 0.04 * step(0.5, fract(ang * 8.0 / 6.28318 + 0.25)), r));
				float lap = 1.0 - smoothstep(0.283, 0.288, r);
				float lim = 0.25 * (0.34 + 0.66 * pow(abs(cos(ang * 4.0)), 2.6));
				float emb = 1.0 - smoothstep(lim - 0.005, lim, r);
				float wing = 9.0;
				vec2 sp = vec2(ax - 0.5, p.y + 0.02) / 1.6;
				for (int i = 0; i < 7; i++) {
					float t = float(i) / 6.0;
					float fa = mix(1.25, -0.5, t);
					float fl = mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159);
					wing = min(wing, feather(sp, fa, fl, 0.034 + 0.012 * sin(t * 3.14159)));
				}
				wing = min(wing, length(sp / vec2(0.09, 0.07)));
				float win = 1.0 - smoothstep(0.84, 0.9, wing);
				float wedge = (1.0 - smoothstep(0.96, 1.02, wing)) - win;
				base = mix(base, vec3(0.03, 0.08, 0.32) * (0.75 + 0.5 * vn(uv * 26.0)), lap);
				base = mix(base, vec3(0.62, 0.74, 0.92) * (0.85 + 0.25 * vn(uv * 50.0)), win * 0.85);
				g = max(g, max(max(ring, ray * (1.0 - win)), max(emb, wedge)));
				g = clamp(g, 0.0, 1.0);
				base = mix(base, gold, g);
				metal = g * 0.8;
				rough = mix(rough, 0.3, g);
				emit = gold * g * 0.06;
				height = -g * 0.0006;
			}
		} else if (mode == 20) {
			// Hangings (Ted, Nov 29: "the walls look really barren inside"): woven cloth in folds, a border of
			// gold braid, stars on the field, and a picture in gold thread and white silk. Three pictures: a
			// halo over spread wings, a sun in splendour, and (the tall banners behind the altar) a great
			// feather under a star and over a crescent moon. Which one, and where its middle is, comes from
			// where it hangs: they are only ever hung in the chapel.
			float aux = abs(uv.x);
			bool banner = base.g > base.b * 0.5;   // (the banners are the green ones: a side hanging and a banner overlap in where they hang)
			vec2 q = banner ? vec2(aux - 2.2, uv.y - 2.7) : vec2(aux - 1.75, uv.y - 2.125);
			vec2 hs = banner ? vec2(0.45, 1.2) : vec2(0.65, 0.925);
			float fold = 0.5 + 0.5 * sin(q.x * 21.0 + 0.6 * sin(uv.y * 2.3));
			vec3 cloth = base * (0.7 + 0.5 * vn(uv * 70.0)) * (0.72 + 0.36 * fold);
			vec3 gold = vec3(0.86, 0.6, 0.17) * (0.75 + 0.4 * (0.5 + 0.5 * sin((uv.x - uv.y) * 700.0)));
			vec3 silk = vec3(0.92, 0.91, 0.86) * (0.85 + 0.2 * (0.5 + 0.5 * sin((uv.x + uv.y) * 600.0)));
			float g = 0.0;
			float ws = 0.0;
			vec2 ed = hs - abs(q);
			float em = min(ed.x, ed.y);
			float braid = (1.0 - smoothstep(0.012, 0.016, abs(em - 0.05))) + (1.0 - smoothstep(0.003, 0.005, abs(em - 0.085)));
			g = max(g, braid * (0.7 + 0.3 * step(0.5, fract((q.x + q.y) * 34.0))));
			// (Ted, Nov 29: "weird 'x' marks all over both of them, making an otherwise nice-looking banner look
			// kinda ugly". They were small gold stars scattered at random. The field is a damask now: the cloth's
			// own colour, a shade lighter, woven in a regular diaper of quatrefoils.)
			vec2 dmq = vec2(q.x + q.y, q.x - q.y) / 0.15;
			vec2 dmf = fract(dmq) - 0.5;
			float dam = (1.0 - smoothstep(0.3, 0.36, length(dmf) * (1.0 + 0.4 * cos(atan(dmf.y, dmf.x) * 4.0)))) * step(0.13, em);
			cloth *= 1.0 + 0.3 * dam;
			if (banner) {
				float t = (q.y + 0.8) / 1.5;                  // 0 at the quill's end, 1 at the tip
				float tt = clamp(t, 0.0, 1.0);
				float x = q.x - 0.05 * sin((q.y + 0.2) * 2.2);
				float wv = 0.2 * smoothstep(0.1, 0.3, tt) * sqrt(max(0.0, 1.0 - pow(max(0.0, (tt - 0.45) / 0.55), 2.4))) * (x > 0.0 ? 1.0 : 0.72);
				float barb = q.y - abs(x) * 1.3;
				float inside = smoothstep(0.0, 0.012, wv + 0.008 * sin(barb * 150.0) - abs(x)) * step(0.0, t) * step(t, 1.0);
				float shaft = (1.0 - smoothstep(0.006, 0.01 + 0.01 * (1.0 - tt), abs(x))) * step(-0.02, t) * step(t, 0.99);
				ws = inside * (0.82 + 0.18 * sin(barb * 190.0));
				g = max(g * (1.0 - inside), shaft);
				g = max(g, inside * smoothstep(0.78, 1.0, abs(x) / max(wv, 0.001)) * 0.9);
				vec2 sc2 = q - vec2(0.0, 0.93);
				float sr = length(sc2) / (0.12 * (0.36 + 0.64 * pow(abs(cos(atan(sc2.y, sc2.x) * 4.0)), 2.6)));
				g = max(g, 1.0 - smoothstep(0.92, 1.0, sr));
				vec2 mc = q - vec2(0.0, -0.97);
				g = max(g, (1.0 - smoothstep(0.1, 0.106, length(mc))) * smoothstep(0.086, 0.092, length(mc - vec2(0.045, 0.03))));
			} else if (uv.x > 0.0) {
				vec2 c = (q - vec2(0.0, 0.06)) / 1.2;
				float r = length(c);
				float ang = atan(c.y, c.x);
				float halo = 1.0 - smoothstep(0.009, 0.013, abs(r - 0.15));
				float ray = (1.0 - smoothstep(0.1, 0.22, abs(fract(ang * 24.0 / 6.28318) - 0.5) * 2.0)) * step(0.17, r)
						* (1.0 - smoothstep(0.2, 0.25 + 0.035 * step(0.5, fract(ang * 12.0 / 6.28318 + 0.25)), r));
				float wing = 9.0;
				vec2 sp = vec2(abs(c.x) - 0.07, c.y + 0.02);
				for (int i = 0; i < 7; i++) {
					float t = float(i) / 6.0;
					float fa = mix(1.25, -0.5, t);
					float fl = mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159);
					wing = min(wing, feather(sp, fa, fl, 0.034 + 0.012 * sin(t * 3.14159)));
				}
				wing = min(wing, length(sp / vec2(0.09, 0.07)));
				float win = 1.0 - smoothstep(0.86, 0.94, wing);
				float wedge = (1.0 - smoothstep(0.94, 1.02, wing)) - win;
				float lim = 0.118 * (0.34 + 0.66 * pow(abs(cos(ang * 4.0)), 2.6));
				float emb = 1.0 - smoothstep(lim - 0.004, lim, r);
				g = max(g * (1.0 - win), max(halo, ray) * (1.0 - win));
				ws = win * (1.0 - 0.35 * smoothstep(0.5, 0.9, wing)) * (1.0 - emb);
				g = max(g, max(wedge, emb));
			} else {
				vec2 c = q - vec2(0.0, 0.06);
				float r = length(c);
				float ang = atan(c.y, c.x);
				float disc = 1.0 - smoothstep(0.15, 0.156, r);
				float band = (1.0 - smoothstep(0.012, 0.016, abs(r - 0.09))) * 0.9;
				float ring2 = 1.0 - smoothstep(0.008, 0.012, abs(r - 0.195));
				float longr = step(0.5, fract(ang * 8.0 / 6.28318));
				float reach = mix(0.36, 0.52, longr);
				float ray = step(abs(fract(ang * 16.0 / 6.28318) - 0.5) * 2.0, 0.6 * (1.0 - (r - 0.215) / (reach - 0.215))) * step(0.215, r) * step(r, reach);
				ws = band;
				g = max(g * (1.0 - disc), max(max(disc * (1.0 - band), ring2), ray));
			}
			if (!banner) {
				// (Ted, Nov 30: the hangings "looked better with some kind of 'writing' on them... a few holy runes
				// above and below the central images on the blue and purple hanging banners only": a line of five
				// over the picture and five under it, in gold thread, each one a made sign, none scattered)
				float row = q.y > 0.0 ? 0.715 : -0.715;
				float kx = floor(q.x / 0.19 + 2.5);
				if (kx >= 0.0 && kx <= 4.0 && abs(q.y - row) < 0.075) {
					vec2 rp = vec2(q.x - (kx - 2.0) * 0.19, q.y - row) / 0.13;
					float rid = mod(kx + (q.y > 0.0 ? 0.0 : 3.0) + (uv.x > 0.0 ? 0.0 : 1.0), 6.0);
					g = max(g, 1.0 - smoothstep(0.035, 0.06, holy_rune(rp, rid)));
				}
			}
			g = clamp(g, 0.0, 1.0);
			base = mix(cloth, silk, clamp(ws, 0.0, 1.0));
			base = mix(base, gold, g);
			metal = g * 0.8;
			// (Ted, Dec 1: "can we make the golden colors of the hanging banners a bit shiny?" Gold thread:
			// smoother, it catches the light along the folds as you pass, and single threads glint.)
			vec3 vdir = normalize(VIEW);
			float sheen = pow(clamp(0.5 + 0.5 * sin(q.x * 21.0 + 0.6 * sin(uv.y * 2.3) + vdir.x * 5.0 + vdir.y * 3.0), 0.0, 1.0), 4.0);
			float glint = smoothstep(0.8, 0.98, vn(uv * 240.0 + vdir.xy * 14.0));
			rough = mix(mix(0.95, 0.5, clamp(ws, 0.0, 1.0)), 0.2, g);
			height = g * 0.0012 + ws * 0.0008 + fold * 0.003;
			emit = gold * g * (0.1 + 0.45 * sheen) + vec3(1.0, 0.92, 0.7) * g * glint * 0.9;
		} else if (mode == 22) {
			// carved limestone: the chapel's window frames, corbels, string courses and weathering stones.
			// (Ted, Nov 30: they were plain flat colour, "completely lacking the degree of texture that the
			// rest of the building has".) The walls' own stone, cut smooth: a soft mottle, warmer and cooler
			// patches, fine pits, a faint bed line now and then, a little worn at random.
			float mott = vn(uv * 3.1) * 0.6 + vn(uv * 11.0) * 0.4;
			float pit = smoothstep(0.62, 0.85, vn(uv * 90.0)) * smoothstep(0.4, 0.6, vn(uv * 7.0 + 3.0));
			float bed = (1.0 - smoothstep(0.0, 0.03, abs(vn(vec2(uv.x * 1.3, uv.y * 9.0)) - 0.5))) * smoothstep(0.5, 0.7, vn(uv * 2.0 + 9.0));
			float chis = vn(vec2(uv.x * 26.0 + uv.y * 9.0, uv.y * 30.0 - uv.x * 7.0));
			float speck = smoothstep(0.55, 0.8, vn(uv * 46.0 + 5.0));
			base *= (0.76 + 0.3 * mott) * (1.0 - 0.2 * pit) * (1.0 - 0.16 * bed) * (0.93 + 0.1 * chis) * (1.0 - 0.12 * speck);
			base = mix(base, base * vec3(1.08, 0.98, 0.84), smoothstep(0.55, 0.8, vn(uv * 1.7 + 4.0)) * 0.45);
			base = mix(base, base * vec3(0.88, 0.92, 0.98), smoothstep(0.6, 0.85, vn(uv * 2.3 + 17.0)) * 0.4);
			height = mott * 0.004 + chis * 0.0015 - pit * 0.0026 - bed * 0.002 - speck * 0.0012 + n * 0.001;
			rough = 0.9;
		} else if (mode == 9) {
			// old timber (the ruin's beams, Ted, Nov 26): the shared grain, aged (uv.x runs along the grain,
			// and each beam's uv starts at its own offset: Bld.grain_off)
			// (Ted, Nov 26: frames and beams all get the grain. Painted ones, the white and pale trims, show it
			// only faintly through the paint, and the paint is smoother)
			float lum = dot(base, vec3(0.3, 0.59, 0.11));
			float paint = smoothstep(0.35, 0.55, lum);
			vec3 wg = wood_grain(uv, mix(1.0, 0.3, paint));
			sh = mix(wg.x, 1.0 + (wg.x - 1.0) * 0.3, paint);
			rough = mix(wg.z, 0.6, paint);
		} else if (mode == 10) {
			// wrought iron (gates): hammered, a little rusty in the hollows
			sh = 0.82 + 0.26 * n;
			base = mix(base, vec3(0.32, 0.17, 0.09), smoothstep(0.62, 0.85, vn(uv * 9.0)) * 0.35);
			rough = 0.5 + 0.2 * n;
			metal = 0.55;
		} else if (mode == 12) {
			// Stained glass (the chapel). It was diamonds of jewel colours picked at random (Ted, Nov 29: "kinda
			// boring and just random. Can we do anything more detailed/fun?"). Each window is a designed light
			// now: a border of ruby, sapphire and gold blocks, a field of pale quarries each painted with a
			// little gold flower, a great roundel with an emblem of its own (a star, a sun, wings, a flame, a
			// moon), a quatrefoil under it and a rosette in the head. The round window is a rose: a star, eight
			// petals, sixteen roundels. Vertex colour says which (see _glass_arch); blue = a shard.
			vec3 ruby = vec3(0.72, 0.05, 0.08);
			vec3 sapph = vec3(0.05, 0.15, 0.7);
			vec3 gold = vec3(0.98, 0.7, 0.13);
			vec3 emer = vec3(0.07, 0.5, 0.22);
			vec3 amet = vec3(0.46, 0.14, 0.62);
			vec3 pearl = vec3(0.86, 0.88, 0.8);
			vec3 sky = vec3(0.3, 0.58, 0.88);
			vec3 gl = pearl;
			float ld = 0.0;
			if (COLOR.g > 0.4) {			} else if (COLOR.g > 0.4) {
				vec2 p = (uv - vec2(0.0, 5.6)) / 0.47;
				float rr = length(p);
				float ang = atan(p.y, p.x);
				float k8 = ang * 8.0 / 6.28318;
				float fa = abs(fract(k8) - 0.5) * 2.0;
				float odd = mod(floor(k8), 2.0);
				if (rr < 0.2) {
					float lim = 0.17 * (0.4 + 0.6 * pow(abs(cos(ang * 4.0)), 2.6));
					gl = rr < lim ? gold : ruby;
					ld = 1.0 - smoothstep(0.006, 0.016, abs(rr - lim));
				} else if (rr < 0.74) {
					float t = (rr - 0.2) / 0.54;
					float inp = 0.84 * sin(t * 3.14159) * (0.5 + 0.5 * t) - fa;
					gl = inp > 0.0 ? mix(sapph, ruby, odd) : pearl * vec3(0.88, 0.95, 1.0);
					ld = 1.0 - smoothstep(0.03, 0.08, abs(inp));
					float sd = length(vec2(rr - 0.5, fa * rr * 0.39));
					gl = sd < 0.05 ? gold : gl;
					ld = max(ld, 1.0 - smoothstep(0.006, 0.016, abs(sd - 0.05)));
					ld = max(ld, smoothstep(0.9, 0.97, fa));
				} else {
					float k16 = ang * 16.0 / 6.28318;
					float dr = length(vec2(rr - 0.87, (fract(k16) - 0.5) * rr * 0.3927));
					gl = dr < 0.085 ? mix(gold, emer, mod(floor(k16), 2.0)) : amet;
					ld = 1.0 - smoothstep(0.008, 0.018, abs(dr - 0.085));
				}
				ld = max(ld, 1.0 - smoothstep(0.008, 0.018, abs(rr - 0.2)));
				ld = max(ld, 1.0 - smoothstep(0.008, 0.018, abs(rr - 0.74)));
			} else {
				// (a shard left in a broken window, blue, is a piece of the same design: its window's sill is lower)
				bool east = COLOR.g > 0.15;
				float r = east ? 0.6 : 0.45;
				float bot = east ? 1.6 : (COLOR.b > 0.5 ? 0.75 : 1.4);
				float spr = east ? 3.0 : 2.95;
				float cx = east ? 0.0 : floor(uv.x / 3.5 + 0.5) * 3.5;
				float id = floor(COLOR.r * 8.0 + 0.5);
				vec2 q = vec2(uv.x - cx, uv.y);
				float yy = max(q.y - spr, 0.0);
				float edge = min(r - length(vec2(q.x, yy)), q.y - bot);
				float bw = 0.065;
				if (edge < bw) {
					float along = q.y;
					if (yy > 0.0) {
						along = spr + atan(yy, abs(q.x)) * r;
					} else if (q.y - bot < r - abs(q.x)) {
						along = q.x + 10.0;
					}
					float cell = along / 0.1;
					float m3 = mod(floor(cell), 3.0);
					gl = m3 < 0.5 ? ruby : (m3 < 1.5 ? sapph : gold);
					ld = 1.0 - smoothstep(0.04, 0.1, min(fract(cell), 1.0 - fract(cell)));
				} else if (edge < bw + 0.028) {
					gl = pearl;
				} else {
					vec2 dq = vec2(q.x + q.y, q.x - q.y) / 0.14;
					vec2 df = fract(dq);
					float hq = h21(floor(dq) + 3.7);
					gl = mix(vec3(0.16, 0.42, 0.9), vec3(0.06, 0.2, 0.68), hq);   // (a blue field, a pale quarry here and there)
					gl = mix(gl, pearl, step(0.86, hq));
					ld = 1.0 - smoothstep(0.02, 0.055, min(min(df.x, 1.0 - df.x), min(df.y, 1.0 - df.y)));
					vec2 dc = df - 0.5;
					float fl = 1.0 - smoothstep(0.12, 0.16, length(dc) * (1.0 + 0.45 * cos(atan(dc.y, dc.x) * 4.0)));
					gl = mix(gl, gold, fl * 0.85);
				}
				ld = max(ld, 1.0 - smoothstep(0.005, 0.012, abs(edge - bw)));
				ld = max(ld, 1.0 - smoothstep(0.004, 0.01, abs(edge - bw - 0.028)));
				// the great roundel and its emblem
				vec2 p = (q - vec2(0.0, bot + (spr - bot) * 0.6)) / (r * 0.6);
				float rr = length(p);
				float ang = atan(p.y, p.x);
				if (rr < 1.0) {
					ld = 0.0;
					if (rr > 0.84) {
						float kb = ang * 20.0 / 6.28318;
						gl = mod(floor(kb), 2.0) < 0.5 ? gold : pearl;
						ld = 1.0 - smoothstep(0.06, 0.16, min(fract(kb), 1.0 - fract(kb)));
					} else {
						gl = (mod(id, 3.0) < 0.5 ? ruby : (mod(id, 3.0) < 1.5 ? amet * 0.7 : emer * 0.8)) * (0.8 + 0.3 * vn(p * 9.0));
						float em = 0.0;
						float wh = 0.0;
						if (id < 0.5) {
							float lim = 0.72 * (0.36 + 0.64 * pow(abs(cos(ang * 4.0)), 2.6));
							em = 1.0 - smoothstep(lim - 0.03, lim, rr);
							wh = 1.0 - smoothstep(0.12, 0.15, rr);
						} else if (id < 1.5) {
							em = 1.0 - smoothstep(0.3, 0.33, rr);
							float ray = abs(fract(ang * 12.0 / 6.28318) - 0.5) * 2.0;
							em = max(em, step(ray, 0.75 * (1.0 - (rr - 0.37) / 0.4)) * step(0.37, rr));
							wh = (1.0 - smoothstep(0.14, 0.17, rr)) * 0.6;
						} else if (id < 2.5 || id > 4.5) {
							vec2 sp = vec2(abs(p.x) - 0.07, p.y + 0.22) * 0.47;
							float wing = 9.0;
							for (int i = 0; i < 7; i++) {
								float t = float(i) / 6.0;
								wing = min(wing, feather(sp, mix(1.25, -0.5, t), mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159), 0.034 + 0.012 * sin(t * 3.14159)));
							}
							wing = min(wing, length(sp / vec2(0.09, 0.07)));
							wh = 1.0 - smoothstep(0.86, 0.94, wing);
							em = 1.0 - smoothstep(0.025, 0.05, abs(length(p - vec2(0.0, 0.56)) - 0.13));
						} else if (id < 3.5) {
							vec2 f = p - vec2(0.0, -0.22);
							float hwf = f.y < 0.0 ? sqrt(max(0.16 - f.y * f.y, 0.0)) : 0.4 * pow(max(1.0 - f.y / 0.92, 0.0), 0.75);
							float fxf = abs(f.x - 0.08 * sin(f.y * 5.0) * step(0.0, f.y));
							em = 1.0 - smoothstep(hwf - 0.03, hwf, fxf);
							wh = (1.0 - smoothstep(hwf * 0.42 - 0.03, hwf * 0.42, fxf)) * step(-0.18, f.y) * step(f.y, 0.5);
						} else {
							wh = (1.0 - smoothstep(0.5, 0.53, length(p + vec2(0.1, 0.0)))) * smoothstep(0.42, 0.45, length(p - vec2(0.1, 0.1)));
							for (int i = 0; i < 3; i++) {
								vec2 sc = p - (i == 0 ? vec2(0.42, 0.42) : (i == 1 ? vec2(0.55, -0.08) : vec2(0.3, -0.5)));
								float lim = 0.16 * (0.36 + 0.64 * pow(abs(cos(atan(sc.y, sc.x) * 4.0)), 2.6));
								em = max(em, 1.0 - smoothstep(lim - 0.02, lim, length(sc)));
							}
						}
						gl = mix(gl, gold, em);
						gl = mix(gl, pearl, wh);
					}
					ld = max(ld, 1.0 - smoothstep(0.012, 0.03, abs(rr - 0.84)));
					ld = max(ld, 1.0 - smoothstep(0.012, 0.03, 1.0 - rr));
				}
				// a quatrefoil under it
				vec2 p2 = (q - vec2(0.0, bot + 0.3)) / 0.16;
				float qd = min(min(min(length(p2 - vec2(0.45, 0.0)), length(p2 + vec2(0.45, 0.0))), min(length(p2 - vec2(0.0, 0.45)), length(p2 + vec2(0.0, 0.45)))) - 0.55, length(p2) - 0.45);
				if (qd < 0.0) {
					gl = length(p2) < 0.3 ? gold : emer;
					ld = max(1.0 - smoothstep(0.03, 0.09, -qd), 1.0 - smoothstep(0.02, 0.06, abs(length(p2) - 0.3)));
				}
				// a rosette in the head
				vec2 p3 = (q - vec2(0.0, spr + r * 0.22)) / (r * 0.3);
				float r3 = length(p3);
				if (r3 < 1.0) {
					float pet = 0.35 + 0.5 * (0.5 + 0.5 * cos(atan(p3.y, p3.x) * 6.0));
					gl = r3 < 0.26 ? gold : (r3 < pet ? amet : pearl);
					ld = max(1.0 - smoothstep(0.03, 0.1, 1.0 - r3), 1.0 - smoothstep(0.03, 0.08, abs(r3 - pet)));
				}
			}
			// (pot glass: streaky, no two pieces one depth of colour)
			gl *= 0.72 + 0.5 * vn(uv * 15.0) * (0.7 + 0.3 * vn(vec2(uv.x * 3.0, uv.y * 40.0)));
			base = mix(gl, vec3(0.04, 0.04, 0.05), ld);
			emit = gl * (0.35 + 0.65 * max(gl.r, max(gl.g, gl.b))) * (1.0 - ld) * 0.6;
			rough = mix(0.12, 0.75, ld);
			height = ld * 0.0015;
		} else if (mode == 6) {
			float s = vn(vec2(uv.x * 3.0, uv.y * 40.0)) * 0.6 + vn(vec2(uv.x * 9.0 + 4.0, uv.y * 70.0)) * 0.4;
			sh = 0.68 + 0.45 * s;
			rough = 1.0;
		} else {
			sh = 0.95 + 0.08 * n;
			rough = 0.7;
		}
	}
	if (!detail && mode == 12) {   // (Low: plain coloured glass)
		base = vec3(0.22, 0.2, 0.45);
		emit = base * 0.5;
	}
	if (mode == 21) {   // something that shines of itself: a candle's flame, a relic's star (it breathes)
		rough = 0.3;
		emit = base * (2.0 + 0.4 * sin(TIME * 1.7 + uv.y * 3.0));
	}
	if (mode == 11) {   // polished gold (not a full mirror: under a plain sky that went black; and a little of
		metal = 0.55;   // its own light, so gilding reads as gold indoors)
		rough = 0.28;
		emit = base * 0.07;
	}
	ALBEDO = base * sh;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	METALLIC = metal;
	EMISSION = emit;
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
static var _cache := {}


# ---------------------------------------------------------------- public API

static func size(kind: String) -> Vector3:
	if kind in TREES:
		return Trees.size(kind)
	if kind in SIGNS:
		return RoadSigns.size(kind)
	if kind in CURBS:
		return Curbs.size(kind)
	if kind in HOOKS:
		return Hooks.size(kind)
	var b: Dictionary = _built(kind, 0)
	return b["size"]


static func make(kind: String, look: int = 0) -> Node3D:
	if kind in TREES:
		return Trees.make(kind, look)
	if kind in SIGNS:
		return RoadSigns.make(kind, look)
	if kind in CURBS:
		# (Sara, Nov 28: curbs take a colour and a condition, like the street pieces: the same wear looks, and
		# Creative tints them the way it tints a structure)
		var curb := Curbs.make(kind)
		load("res://scripts/models.gd")._add_grime(curb, look)
		return curb
	if kind in HOOKS:
		return Hooks.make(kind)
	if not KINDS.has(kind):
		kind = "cottage"
	var b: Dictionary = _built(kind, clampi(look, 0, 3))
	var root := Node3D.new()
	root.name = "Building"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = b["mesh"]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s in b["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	if b["marks"].has("glow"):   # the demon den's fire pit lights the room red
		var glow := OmniLight3D.new()
		glow.name = "Glow"
		glow.light_color = Color(1.0, 0.3, 0.12)
		glow.light_energy = 1.3
		glow.omni_range = 5.5
		glow.position = b["marks"]["glow"]
		root.add_child(glow)
	if kind == "den":   # (horns, fangs, spikes, furniture, fire and smoke: everything too fine for boxes)
		DemonDen.dress(root, clampi(look, 0, 3))
	if kind == "chapel":   # (door leaves and their ironwork, the chandelier, the relics, the finial, the rose's ring)
		ChapelDress.dress(root, clampi(look, 0, 3), _mat(BOARDS, Graphics.quality <= 0))
	if b["marks"].has("bell"):
		var bell := ChapelBell.new()
		bell.name = "Bell"
		bell.position = b["marks"]["bell"]
		# (Sara, Nov 27: at full size in the first cote it hung into the roofline, so it was shrunk to 0.72.
		# Ted, Nov 29: "the bell looks teeny-tiny compared to the structure, more like a hand-bell": 2.6 times
		# that now, in a cote built tall and wide enough for it to hang clear of the ridge.)
		bell.scale = Vector3.ONE * 1.9
		root.add_child(bell)
	return root


# Flicker check (tests/test_models.gd; Ted, Nov 26, again: "your eyes are better than mine"): places where two
# faces facing the same way lie in (almost) one plane and overlap, which flicker as the camera moves.
# Returns [[where, material a, material b, overlap m2], ...].
static func coplanar_faces(kind: String, look := 0) -> Array:
	if kind in TREES or kind in SIGNS or kind in CURBS:
		return []   # (no boxes in a tree; a sign's layers are millimetres apart on purpose, not coplanar)
	var b := Bld.new()
	b.record = true
	match kind:
		"cottage": _cottage(b, look)
		"townhouse": _townhouse(b, look)
		"shop": _shop(b, look)
		"barn": _barn(b, look)
		"chapel": _chapel(b, look)
		"den": _den(b, look)
		"ruin": _ruin(b, look)
	var buckets := {}
	for t in b.tris:
		var n: Vector3 = t[3]
		var key := "%d,%d,%d" % [roundi(n.x * 50.0), roundi(n.y * 50.0), roundi(n.z * 50.0)]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(t)
	var out := []
	var seen := {}
	for key in buckets:
		var list: Array = buckets[key]
		for i in list.size():
			var t1: Array = list[i]
			var n: Vector3 = t1[3]
			if n.y < -0.9 and t1[0].y < 0.01:
				continue   # (undersides on the ground: never seen)
			var d1: float = n.dot(t1[0])
			var ax := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var ay := n.cross(ax)
			var p1 := PackedVector2Array([Vector2(t1[0].dot(ax), t1[0].dot(ay)), Vector2(t1[1].dot(ax), t1[1].dot(ay)), Vector2(t1[2].dot(ax), t1[2].dot(ay))])
			for j in range(i + 1, list.size()):
				var t2: Array = list[j]
				if t2[4] == t1[4] or n.dot(t2[3]) < 0.9995 or absf(n.dot(t2[0]) - d1) > 0.003:
					continue
				var pair := "%d_%d" % [mini(t1[4], t2[4]), maxi(t1[4], t2[4])]
				if seen.has(pair):
					continue
				var p2 := PackedVector2Array([Vector2(t2[0].dot(ax), t2[0].dot(ay)), Vector2(t2[1].dot(ax), t2[1].dot(ay)), Vector2(t2[2].dot(ax), t2[2].dot(ay))])
				var area := 0.0
				for poly in Geometry2D.intersect_polygons(p1, p2):
					var pa := 0.0
					for k in poly.size():
						pa += poly[k].cross(poly[(k + 1) % poly.size()])
					area += absf(pa) * 0.5
				if area > 0.0004:
					seen[pair] = true
					out.append([(t1[0] + t1[1] + t1[2]) / 3.0, t1[5], t2[5], area, n, (t2[0] + t2[1] + t2[2]) / 3.0])
	return out


# ---------------------------------------------------------------- internals

static func _built(kind: String, look: int) -> Dictionary:
	if not KINDS.has(kind):
		kind = "cottage"
	var low := Graphics.quality <= 0
	var key := "%s_%d_%d" % [kind, look, int(low)]
	if _cache.has(key):
		return _cache[key]
	var b := Bld.new()
	match kind:
		"cottage": _cottage(b, look)
		"townhouse": _townhouse(b, look)
		"shop": _shop(b, look)
		"barn": _barn(b, look)
		"chapel": _chapel(b, look)
		"den": _den(b, look)
		"ruin": _ruin(b, look)
		"gate", "gate_open", "arch_gate", "arch_gate_open":
			_gate(b, look, kind.begins_with("arch"), kind.ends_with("open"))
		"dumpster_open": _dumpster(b, look)
	var mesh := ArrayMesh.new()
	var keys: Array = b.sts.keys()
	keys.sort()
	for m in keys:
		var st: SurfaceTool = b.sts[m]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m, low))
	var sz := Vector3(2.0 * maxf(absf(b.lo.x), absf(b.hi.x)), b.hi.y, 2.0 * maxf(absf(b.lo.z), absf(b.hi.z)))
	var out := {"mesh": mesh, "shapes": b.shapes, "size": sz, "marks": b.marks}
	_cache[key] = out
	return out


static func _mat(m: int, low: bool) -> ShaderMaterial:
	if m >= DemonDen.BRICK:   # (the Demon Den's own surfaces)
		return DemonDen.shell_material(m, low)
	var key := m * 2 + int(low)
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER.replace("void fragment() {", WoodGrain.GLSL + "\nvoid fragment() {")
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	sm.set_shader_parameter("mode", m)
	sm.set_shader_parameter("detail", not low)
	_mats[key] = sm
	return sm


static func _c(hex: String) -> Color:
	return Color(hex)


static func _op(u: float, w: float, b: float, t: float, k: String = "win") -> Dictionary:
	return {"u": u, "w": w, "b": b, "t": t, "k": k}


# A squared timber 0.2 m thick from a to b (centre line), solid, with the grain along it.
static func _beam(b: Bld, a: Vector3, c: Vector3, col: Color, size := Vector2(0.2, 0.2)) -> void:
	var dir := (c - a).normalized()
	var x := Vector3.UP.cross(dir)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var bas := Basis(x, dir.cross(x), dir)
	b.grain = dir
	b.grain_off = WoodGrain.offset_for(a + c)
	b.box(TIMBER, (a + c) * 0.5, Vector3(size.x, size.y, a.distance_to(c)), col, size.x >= 0.2, bas)
	b.grain = Vector3.ZERO


# Where a 0.2 m beam's foot goes (at xz) so its lowest corner just touches the floor, the other end at `other`.
static func _on_floor(other: Vector3, xz: Vector3) -> Vector3:
	var f := Vector3(xz.x, FLOOR + 0.1, xz.z)
	for i in 3:
		var dir := (other - f).normalized()
		f.y = FLOOR + 0.1 * Vector2(dir.x, dir.z).length() + 0.002
	return f


# The dark hole in a wall's face where a joist's end goes in (centre on the face, out = the way the face looks).
static func _pocket(b: Bld, c: Vector3, out: Vector3, size: Vector2, wall: Color) -> void:
	var dark := wall.darkened(0.75)
	if absf(out.z) > 0.5:
		b.ab(TRIM, c + Vector3(-size.x * 0.5, -size.y * 0.5, -out.z * 0.02), c + Vector3(size.x * 0.5, size.y * 0.5, out.z * 0.012), dark, false)
	else:
		b.ab(TRIM, c + Vector3(-out.x * 0.02, -size.y * 0.5, -size.x * 0.5), c + Vector3(out.x * 0.012, size.y * 0.5, size.x * 0.5), dark, false)


# What holds a tie beam's end at the wall (Ted, Nov 29: "where the wooden beams attach to the walls, they just
# sort of end there. Let's add bracing"). `at` = the middle of the beam's underside at the wall's face, `inn` =
# the way into the room along the beam (an axis). A stone corbel on the wall and a timber knee brace from it
# up to the beam. busted: 1 = the brace snapped off short, 2 = twisted off the beam and hanging askew (the ruin).
static func _knee(b: Bld, at: Vector3, inn: Vector3, col: Color, stone: Color, reach := 0.6, busted := 0, mat := TRIM) -> void:
	var side := inn.cross(Vector3.UP)
	var foot := at + Vector3(0, -reach, 0) + inn * 0.08
	var head := at + inn * reach + Vector3(0, 0.03, 0)
	if busted == 0:
		# (Ted, Nov 29: the braces "are floating above some supports. The wood needs to extend into the support."
		# The brace's foot ended square in the air over the corbel. It runs on down into the stone now, and up
		# into the beam.)
		var along := (head - foot).normalized()
		foot -= along * 0.2
		head += along * 0.07
	if busted == 1:
		head = foot.lerp(head, 0.42)
	elif busted == 2:
		head += side * 0.22 + Vector3(0, -0.2, 0) - inn * 0.05
	_beam(b, foot, head, col, Vector2(0.12, 0.14))
	var c0 := at + Vector3(0, -reach - 0.3, 0)
	b.ab(mat, c0 - side * 0.11 - inn * 0.02, c0 + side * 0.11 + inn * 0.13 + Vector3(0, 0.12, 0), stone.darkened(0.08), false)
	b.ab(mat, c0 - side * 0.13 - inn * 0.035 + Vector3(0, 0.12, 0), c0 + side * 0.13 + inn * 0.24 + Vector3(0, 0.2, 0), stone, false)
	if busted == 0:   # (the stone the brace's foot is let into)
		b.ab(mat, c0 - side * 0.105 - inn * 0.03 + Vector3(0, 0.2, 0), c0 + side * 0.105 + inn * 0.2 + Vector3(0, 0.34, 0), stone.darkened(0.04), false)


# The same job where there is no room for a brace (a cottage's beams end over its door and windows): a timber
# bolster under the beam's end, in two steps.
static func _bolster(b: Bld, at: Vector3, inn: Vector3, col: Color) -> void:
	var side := inn.cross(Vector3.UP)
	_timber(b, at - side * 0.085 - inn * 0.01 + Vector3(0, -0.05, 0), at + side * 0.085 + inn * 0.46 + Vector3(0, 0.004, 0), col.darkened(0.12))
	_timber(b, at - side * 0.07 - inn * 0.01 + Vector3(0, -0.1, 0), at + side * 0.07 + inn * 0.26 + Vector3(0, -0.058, 0), col.darkened(0.2))


# A squared timber between two corners, the grain along its longest side.
static func _timber(b: Bld, p0: Vector3, p1: Vector3, col: Color, collide := false) -> void:
	var s := (p1 - p0).abs()
	b.grain = Vector3.RIGHT if s.x >= s.y and s.x >= s.z else (Vector3.UP if s.y >= s.z else Vector3.BACK)
	b.grain_off = WoodGrain.offset_for(p0 + p1)
	b.ab(TIMBER, p0, p1, col, collide)
	b.grain = Vector3.ZERO


# A slatted wooden display crate on the floor (empty: maps put real props on it). Solid, so things sit on it.
static func _crate(b: Bld, at: Vector3) -> void:
	var wood := Color("#9a7448")
	var s := Vector3(0.7, 0.45, 0.5)
	b.ab(BOARDS, at + Vector3(-s.x * 0.5, 0, -s.z * 0.5), at + Vector3(s.x * 0.5, s.y, s.z * 0.5), wood)


# ---------------------------------------------------------------- the builder

class Bld:
	var sts := {}
	var marks := {}   # named spots for things that aren't part of the mesh (the chapel's bell)
	var shapes: Array = []
	var grain := Vector3.ZERO   # TIMBER: the way the wood grain runs (set while a beam is drawn)
	var grain_off := Vector2.ZERO   # ...and where in the grain this beam starts (so no two look alike)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	# For the flicker check (coplanar_faces): every triangle drawn, with which face it belongs to.
	var record := false
	var tris: Array = []   # [a, b, c, normal, face id, material]
	var _face := 0
	var _in_quad := false
	# An arched opening is cut in level steps. With this set there are more of them and none comes inside the
	# true curve (the arch stones cover what is left outside it): the chapel, whose steps showed in every
	# window and its doorway (Ted, Nov 29: "the window arches are all clipping into the space that should
	# just have window in it").
	var true_arch := false

	func _st(m: int) -> SurfaceTool:
		if not sts.has(m):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[m] = s
		return sts[m]

	func _uv(p: Vector3, n: Vector3, bas: Basis) -> Vector2:
		if grain != Vector3.ZERO:
			var across := n.cross(grain)
			if across.length() < 0.1:   # the sawn end: end grain
				var t1 := grain.cross(Vector3.UP if absf(grain.y) < 0.9 else Vector3.RIGHT).normalized()
				return Vector2(p.dot(t1) * 3.0, p.dot(grain.cross(t1)) * 3.0)
			return Vector2(p.dot(grain), p.dot(across.normalized())) + grain_off
		if absf(n.y) > 0.7:
			return Vector2(p.dot(bas.x), p.dot(bas.z))
		var t := Vector3.UP.cross(n)
		if t.length() < 0.01:
			t = bas.x
		t = t.normalized()
		return Vector2(p.dot(t), p.y)

	func tri(m: int, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, bas := Basis()) -> void:
		if (b - a).cross(c - a).dot(n) > 0.0:
			var tmp := b
			b = c
			c = tmp
		if record:
			if not _in_quad:
				_face += 1
			tris.append([a, b, c, n.normalized(), _face, m])
		var s := _st(m)
		var lc := col.srgb_to_linear()
		for p in [a, b, c]:
			s.set_color(lc)
			s.set_normal(n)
			s.set_uv(_uv(p, n, bas))
			s.add_vertex(p)
			lo = lo.min(p)
			hi = hi.max(p)

	func quad(m: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, bas := Basis()) -> void:
		_face += 1
		_in_quad = true
		tri(m, a, b, c, n, col, bas)
		tri(m, a, c, d, n, col, bas)
		_in_quad = false

	# A box (centre, full size), optionally rotated; collide adds a BoxShape3D.
	func box(m: int, c: Vector3, s: Vector3, col: Color, collide := true, bas := Basis()) -> void:
		var auto_grain := m == TIMBER and grain == Vector3.ZERO
		if auto_grain:   # (the grain runs along the longest side, from a spot in it of this piece's own)
			var k := 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
			grain = (bas.x if k == 0 else (bas.y if k == 1 else bas.z)).normalized()
			grain_off = WoodGrain.offset_for(c)
		_box(m, c, s, col, collide, bas)
		if auto_grain:
			grain = Vector3.ZERO

	func _box(m: int, c: Vector3, s: Vector3, col: Color, collide: bool, bas: Basis) -> void:
		var h := s * 0.5
		var axes := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
		for i in 3:
			for sg in [-1.0, 1.0]:
				var n: Vector3 = axes[i] * sg
				var a1: Vector3 = axes[(i + 1) % 3] * h[(i + 1) % 3]
				var a2: Vector3 = axes[(i + 2) % 3] * h[(i + 2) % 3]
				var fc: Vector3 = c + n * h[i]
				quad(m, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, n, col, bas)
		if collide:
			cbox(c, s, bas)

	func cbox(c: Vector3, s: Vector3, bas := Basis()) -> void:
		var sh := BoxShape3D.new()
		sh.size = s
		shapes.append([sh, Transform3D(bas, c)])

	func ab(m: int, p0: Vector3, p1: Vector3, col: Color, collide := true, grow := Vector3.ONE * 0.004) -> void:
		var a := p0.min(p1)
		var b := p0.max(p1)
		if not collide:
			# Looks-only pieces (trim, beams, bands) stand a few mm proud on every side, so none of
			# their faces lies in the very plane of a wall's, floor's or another piece's face: two surfaces in
			# one plane flicker as the camera moves (Ted, Nov 26: tops and bottoms of walls, door frames).
			a -= grow
			b += grow
		if (b - a).x < 0.001 or (b - a).y < 0.001 or (b - a).z < 0.001:
			return
		box(m, (a + b) * 0.5, b - a, col, collide)

	# Wall-local box: axis 0 runs along X (fixed z = c), axis 1 along Z (fixed x = c).
	func wl(m: int, axis: int, c: float, u0: float, u1: float, y0: float, y1: float, th: float, col: Color, collide := true) -> void:
		if u1 - u0 < 0.001 or y1 - y0 < 0.001:
			return
		# (a looks-only wall piece doesn't grow along the wall: grown that way, the pieces a wall is cut into
		# overlapped by 8 mm at every seam, in one plane, and flickered there. Nov 26, found by coplanar_faces)
		if axis == 0:
			ab(m, Vector3(u0, y0, c - th * 0.5), Vector3(u1, y1, c + th * 0.5), col, collide, Vector3(0, 0.004, 0.004))
		else:
			ab(m, Vector3(c - th * 0.5, y0, u0), Vector3(c + th * 0.5, y1, u1), col, collide, Vector3(0.004, 0.004, 0))

	# A wall from a0 to a1 with rectangular (or arched) openings cut out.
	func wall(m: int, axis: int, c: float, a0: float, a1: float, y0: float, y1: float, th: float, ops: Array, col: Color, collide := true) -> void:
		var sorted := ops.duplicate()
		sorted.sort_custom(func(p, q): return p["u"] < q["u"])
		var cur := a0
		for op in sorted:
			var u0: float = op["u"] - op["w"] * 0.5
			var u1: float = op["u"] + op["w"] * 0.5
			wl(m, axis, c, cur, u0, y0, y1, th, col, collide)
			wl(m, axis, c, u0, u1, y0, minf(op["b"], y1), th, col, collide)
			wl(m, axis, c, u0, u1, maxf(op["t"], y0), y1, th, col, collide)
			if op["k"] == "arch":
				var r: float = op["w"] * 0.5
				var spring: float = op["t"] - r
				var steps := 10 if true_arch else 6
				for k in steps:
					var ya := spring + r * k / steps
					var yb := spring + r * (k + 1) / steps
					var ext := sqrt(maxf(0.0, r * r - pow((ya if true_arch else yb) - spring, 2.0)))
					if ya < y0 or yb > y1 or (true_arch and r - ext < 0.012):   # (a sliver a few mm wide would lie in the jamb's own plane)
						continue
					wl(m, axis, c, u0, op["u"] - ext, ya, yb, th, col, collide)
					wl(m, axis, c, op["u"] + ext, u1, ya, yb, th, col, collide)
			cur = u1
		wl(m, axis, c, cur, a1, y0, y1, th, col, collide)

	# Trim around openings: jambs, lintel, sills, shutters, arch stones.
	func frames(axis: int, c: float, out: float, th: float, ops: Array, trim: Color, shut = null, mat := TRIM) -> void:
		for op in ops:
			var u: float = op["u"]
			var u0: float = u - op["w"] * 0.5
			var u1: float = u + op["w"] * 0.5
			var b: float = op["b"]
			var t: float = op["t"]
			var k: String = op["k"]
			var fw := 0.14
			var dep := th + 0.1
			if k == "hole":
				continue
			if k == "arch":
				var r: float = op["w"] * 0.5
				var spring := t - r
				wl(mat, axis, c, u0 - fw, u0 + 0.02, b, spring, dep, trim, false)
				wl(mat, axis, c, u1 - 0.02, u1 + fw, b, spring, dep, trim, false)
				var n := maxi(9, roundi(PI * r / 0.11)) if true_arch else 9   # (more, smaller stones: a rounder ring)
				for i in n:
					var ang := PI * (i + 0.5) / n
					var p := Vector2(cos(ang), sin(ang)) * (r + fw * 0.5)
					var rot := ang - PI * 0.5
					var bas: Basis
					var cc: Vector3
					if axis == 0:
						bas = Basis(Vector3(0, 0, 1), rot)
						cc = Vector3(u + p.x, spring + p.y, c)
					else:
						bas = Basis(Vector3(1, 0, 0), -rot)
						cc = Vector3(c, spring + p.y, u + p.x)
					# (alternate stones stand a little further out than their neighbours and the jambs, so no two
					# that touch have their faces in one plane)
					var sd := dep + 0.02 * (1 + i % 2)
					var sz := Vector3(PI * r / n * 1.02 + 0.03, fw + 0.04, sd) if axis == 0 else Vector3(sd, fw + 0.04, PI * r / n * 1.02 + 0.03)
					box(mat, cc, sz, trim, false, bas)
				if b > FLOOR + 0.05:
					wl(mat, axis, c + out * 0.06, u0 - 0.08, u1 + 0.08, b - 0.1, b + 0.012, dep + 0.08, trim, false)
				continue
			# (Ted, Nov 26: "glitchy, flashy" surfaces round the openings. The trim's inner faces lay exactly on
			# the wall's cut faces, and the lintel's front on the jambs': two surfaces in one plane flicker. The
			# trim now stands a hair proud into the opening, and the lintel a hair in front of the jambs.)
			var lip := 0.012
			wl(mat, axis, c, u0 - fw, u0 + lip, b, t, dep, trim, false)
			wl(mat, axis, c, u1 - lip, u1 + fw, b, t, dep, trim, false)
			wl(mat, axis, c, u0 - fw - lip, u1 + fw + lip, t - lip, t + fw, dep + 0.024, trim, false)
			if k == "win":
				# (the sill sticks out further than the jambs but not as far in: its inside face lay in the jambs')
				wl(mat, axis, c + out * 0.08, u0 - 0.2, u1 + 0.2, b - 0.12, b + lip, dep + 0.12, trim, false)
				if shut != null:
					var sc: float = c + out * (th * 0.5 + 0.07)
					var sw: float = op["w"] * 0.5
					wl(BOARDS, axis, sc, u0 - fw - sw, u0 - fw - 0.02, b + 0.02, t - 0.02, 0.06, shut, false)
					wl(BOARDS, axis, sc, u1 + fw + 0.02, u1 + fw + sw, b + 0.02, t - 0.02, 0.06, shut, false)

	# Four walls of a w x d box from y0 to y1; ops: side -> openings.
	func shell(m: int, w: float, d: float, y0: float, y1: float, ops: Dictionary, col: Color, trim: Color, shut = null, collide := true, th := T, do_frames := true, frame_mat := TIMBER) -> void:
		var hw := w * 0.5
		var hd := d * 0.5
		if not do_frames:
			# (Ted, Nov 26, still flickering at the tops and bottoms: a cornice band's inside face lay exactly
			# on the wall's inside face. Every band and plinth is now a touch thicker, so its inside stands
			# just proud of the wall.)
			th += 0.02
		if not do_frames and not ops.is_empty():
			# a plinth round the foot of the walls, cut for the same doors: its cut faces would lie in the
			# very planes of the wall's own and flicker, so its openings are a touch wider (Nov 26)
			var wider := {}
			for side in ops:
				wider[side] = (ops[side] as Array).map(func(o):
					var o2: Dictionary = o.duplicate()
					o2["w"] = o2["w"] + 0.03
					if o2["b"] <= y0 + FLOOR + 0.01:
						o2["b"] = y0 - 1.0   # a doorway: no plinth step of its own, its top was in the wall's threshold's plane
						# ...and it stops just short of the door frame: the plinth's face and the frame's were in one
						# plane where they met (Ted, Nov 26: the townhouse's baseboard stones and the shop's entry)
						if o2["k"] != "hole":
							o2["w"] = o["w"] + 2.0 * 0.14 + 0.04
					return o2)
			ops = wider
		var f: Array = ops.get("front", [])
		var bk: Array = ops.get("back", [])
		var r: Array = ops.get("right", [])
		var l: Array = ops.get("left", [])
		wall(m, 0, hd - th * 0.5, -hw, hw, y0, y1, th, f, col, collide)
		wall(m, 0, -hd + th * 0.5, -hw, hw, y0, y1, th, bk, col, collide)
		# (looks-only shells: the side walls stop a hair short of the front and back ones, which grow 4 mm
		# through their thickness and would overlap them in one plane at the corners)
		var e := 0.0 if collide else 0.006
		wall(m, 1, hw - th * 0.5, -hd + th + e, hd - th - e, y0, y1, th, r, col, collide)
		wall(m, 1, -hw + th * 0.5, -hd + th + e, hd - th - e, y0, y1, th, l, col, collide)
		if do_frames:
			frames(0, hd - th * 0.5, 1.0, th, f, trim, shut, frame_mat)
			frames(0, -hd + th * 0.5, -1.0, th, bk, trim, shut, frame_mat)
			frames(1, hw - th * 0.5, 1.0, th, r, trim, shut, frame_mat)
			frames(1, -hw + th * 0.5, -1.0, th, l, trim, shut, frame_mat)

	# Two sloped roof slabs. along_z: ridge runs along Z (else along X).
	# w x d = wall footprint, h = eave height. Returns the ridge height.
	func gable_roof(m: int, w: float, d: float, h: float, pitch: float, oh: float, th: float, col: Color, cap: Color, along_z := false) -> float:
		var R := Vector3.BACK if along_z else Vector3.RIGHT
		var A := Vector3.RIGHT if along_z else Vector3.BACK
		var length := (d if along_z else w) + 2.0 * oh
		var half := (w if along_z else d) * 0.5
		var ridge := h + half * pitch
		for sg in [-1.0, 1.0]:
			var e: Vector3 = A * sg * (half + oh) + Vector3.UP * (h - oh * pitch)
			var r := Vector3.UP * ridge
			var dir := (r - e).normalized()
			var nrm := R.cross(dir)
			if nrm.y < 0.0:
				nrm = -nrm
			var bas := Basis(R, nrm, R.cross(nrm))
			var L := e.distance_to(r) + th * pitch * 0.5
			var cc: Vector3 = (e + r) * 0.5 + nrm * th * 0.5 + dir * th * pitch * 0.25
			# (the two slabs cross at the ridge, and their ends were in one plane there: one is a hair shorter)
			box(m, cc, Vector3(length - (0.008 if sg < 0.0 else 0.0), th, L), col, true, bas)
		var cs := Vector3(0.36, 0.22, length + 0.04) if along_z else Vector3(length + 0.04, 0.22, 0.36)
		box(TRIM, Vector3(0, ridge + th / cos(atan(pitch)) + 0.02, 0), cs, cap, false)
		return ridge

	# Triangular gable wall between eave h and ridge, thickness along R between r0..r1.
	func gable(m: int, along_z: bool, r0: float, r1: float, half: float, h: float, ridge: float, col: Color) -> void:
		var pts: Array = []
		for r in [r0, r1]:
			var a: Vector3
			var b: Vector3
			var t: Vector3
			if along_z:
				a = Vector3(-half, h, r)
				b = Vector3(half, h, r)
				t = Vector3(0, ridge, r)
			else:
				a = Vector3(r, h, -half)
				b = Vector3(r, h, half)
				t = Vector3(r, ridge, 0)
			pts.append_array([a, b, t])
		var R := Vector3.BACK if along_z else Vector3.RIGHT
		var sgn := 1.0 if r1 > r0 else -1.0
		tri(m, pts[0], pts[1], pts[2], -R * sgn, col)
		tri(m, pts[3], pts[4], pts[5], R * sgn, col)
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array(pts)
		shapes.append([sh, Transform3D()])

	# Straight stairs: n steps of `rise` x `run`, solid down to y0, in an x band,
	# climbing from z_start towards -Z (dir = -1) or +Z (dir = 1).
	func stairs(m: int, x0: float, x1: float, z_start: float, dir: float, y0: float, rise: float, run: float, n: int, col: Color, nose: Color) -> void:
		for i in range(1, n + 1):
			var za := z_start + dir * run * (i - 1)
			var zb := z_start + dir * run * i
			var top := y0 + rise * i
			ab(m, Vector3(x0, y0, za), Vector3(x1, top, zb), col, true)
			ab(TIMBER, Vector3(x0, top - 0.05, za + dir * (run - 0.06)), Vector3(x1, top + 0.012, zb + dir * 0.03), nose, false)

	# A simple railing: posts + top rail (visual), one thin collision box.
	# (skip_end: another rail's corner post is already there; two posts in one spot flicker, Nov 26)
	func rail(p0: Vector3, p1: Vector3, h: float, col: Color, skip_end := false) -> void:
		var d := p1 - p0
		var len := d.length()
		var n := maxi(2, int(len / 0.6) + 1)
		for i in n:
			if skip_end and i == n - 1:
				continue
			var p := p0 + d * (float(i) / (n - 1))
			ab(TIMBER, p + Vector3(-0.05, 0, -0.05), p + Vector3(0.05, h, 0.05), col, false)
		var a := p0.min(p1)
		var b := p0.max(p1)
		var dy := 0.0
		if skip_end:   # (and its rails end inside the other rail's, a touch lower, not flush with its faces)
			var cut := d.normalized() * 0.07
			a = (p0).min(p1 - cut)
			b = (p0).max(p1 - cut)
			dy = -0.012
		a.y += dy
		b.y += dy
		var wt := 0.064 if skip_end else 0.07   # (slimmer too, so its sides aren't flush with the other's end)
		var wm := 0.034 if skip_end else 0.04
		ab(TIMBER, a + Vector3(-wt, h - 0.08, -wt), b + Vector3(wt, h + 0.04, wt), col, false)
		ab(TIMBER, a + Vector3(-wm, h * 0.45, -wm), b + Vector3(wm, h * 0.45 + 0.06, wm), col, false)
		var cc := (a + b) * 0.5 + Vector3(0, h * 0.5, 0)
		cbox(cc, (b - a) + Vector3(0.12, h + 0.04, 0.12))


# ---------------------------------------------------------------- palettes

const COTTAGE_WALL := ["#f1dfb0", "#a9c8dc", "#eeb5ae", "#b9d29a"]
const COTTAGE_ROOF := ["#c4583a", "#4f5f80", "#9b6b3c", "#4c7a5a"]
const COTTAGE_SHUT := ["#4f8f5a", "#c0463c", "#3f6fb0", "#e0b040"]
const WOOD_DARK := "#6b4428"
const WOOD := "#9a6a40"
const WHITE_TRIM := "#ece6da"
const STONE_GREY := "#9a9690"

const TOWN_WALL := ["#c0503e", "#e2924c", "#6f84a6", "#4f9a92"]
const TOWN_TRIM := ["#ece6da", "#f3ead6", "#e9e4dc", "#f1e8cf"]
const TOWN_DOOR := ["#3d6f9e", "#7b3b2e", "#c9a03c", "#8a3f6e"]

const SHOP_WALL := ["#7e8fb0", "#e9d3a0", "#d98a7a", "#8cc0a0"]
const SHOP_AWN := ["#2f9a7e", "#c8443a", "#3a68b8", "#8a4fb0"]

const BARN_WALL := ["#b4402f", "#8d8a82", "#6e4a30", "#4f74a0"]
const BARN_ROOF := ["#4a4c52", "#5f7a54", "#8a4a30", "#5a4636"]

const CHAPEL_WALL := ["#bdb6aa", "#d8c49a", "#9faa98", "#8a8894"]
const CHAPEL_ROOF := ["#4a5266", "#7a4a3c", "#3f5a52", "#5a4a6a"]

const GATE_IRON := ["#26262b", "#2c4636", "#5a3826", "#1d1d21"]
const GATE_STONE := ["#a8a49c", "#c4b08a", "#8d968a", "#77726c"]
const GATE_TIP := ["#26262b", "#2c4636", "#5a3826", "#d8aa3a"]   # (the last: gilded spear tips)
const RUIN_WALL := ["#a8a296", "#b8a88a", "#8f9690", "#9a8e8a"]


# ---------------------------------------------------------------- kinds

static func _floor(b: Bld, w: float, d: float, mat: int, col: Color) -> void:
	b.ab(mat, Vector3(-w * 0.5 + T, 0.0, -d * 0.5 + T), Vector3(w * 0.5 - T, FLOOR, d * 0.5 - T), col)


static func _step(b: Bld, x: float, z: float, w: float, col: Color) -> void:
	# a low doorstep slab outside a front door (z = front face)
	b.ab(STONE, Vector3(x - w * 0.5, 0.0, z), Vector3(x + w * 0.5, 0.1, z + 0.55), col)


static func _cottage(b: Bld, look: int) -> void:
	var w := 7.0
	var d := 6.0
	var h := 3.1
	var wall := _c(COTTAGE_WALL[look])
	var roof := _c(COTTAGE_ROOF[look])
	var shut := _c(COTTAGE_SHUT[look])
	var wood := _c(WOOD_DARK)
	var stone := _c(STONE_GREY)
	var ops := {
		"front": [_op(-1.3, 1.7, FLOOR, 2.65, "door"), _op(1.6, 1.3, 1.0, 2.2)],
		"back": [_op(0.0, 1.4, 1.0, 2.2)],
		"left": [_op(0.0, 1.2, 1.0, 2.2)],
		"right": [_op(0.3, 1.2, 1.0, 2.2)],
	}
	b.shell(PLASTER, w, d, 0.0, h, ops, wall, wood, shut)
	# stone skirt (visual)
	b.shell(STONE, w + 0.08, d + 0.08, 0.0, 0.55, ops, stone, wood, null, false, T + 0.08, false)
	# timber corner posts and a sill beam under the eaves
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.ab(TIMBER, Vector3(sx * w * 0.5 - 0.17, 0.0, sz * d * 0.5 - 0.17), Vector3(sx * w * 0.5 + 0.17, h - 0.03, sz * d * 0.5 + 0.17), wood, false)
	for sz in [-1.0, 1.0]:
		b.ab(TIMBER, Vector3(-w * 0.5 - 0.1, h - 0.22, sz * d * 0.5 - 0.19), Vector3(w * 0.5 + 0.1, h, sz * d * 0.5 + 0.19), wood, false)
	_floor(b, w, d, PLANKS, _c(WOOD))
	var ridge := b.gable_roof(ROOF, w, d, h, 0.72, 0.45, 0.2, roof, roof.darkened(0.25))
	for sx in [-1.0, 1.0]:
		b.gable(PLASTER, false, sx * (w * 0.5 - T), sx * w * 0.5, d * 0.5, h, ridge, wall)
		# The gable's timber frame (Ted, Nov 26: a lone upright on each gable "looks weird"): a tie beam along
		# its foot, a king post from it right up under the ridge, and a raking strut each side from the post's
		# foot up to the roof, so it reads as what holds the roof up.
		var gx: float = sx * w * 0.5
		var pitch := 0.72
		b.ab(TIMBER, Vector3(gx - 0.05 * sx, h - 0.18, -d * 0.5 + 0.17), Vector3(gx + 0.07 * sx, h + 0.02, d * 0.5 - 0.17), wood, false)
		b.ab(TIMBER, Vector3(gx - 0.04 * sx, h + 0.02, -0.09), Vector3(gx + 0.06 * sx, ridge - 0.09 * pitch - 0.01, 0.09), wood, false)
		for sz in [-1.0, 1.0]:
			var foot := Vector3(gx, h + 0.1, sz * 0.1)
			var zt: float = sz * 1.9
			var top := Vector3(gx, h + (d * 0.5 - absf(zt)) * pitch - 0.1, zt)
			_beam(b, foot, top, wood, Vector2(0.1, 0.14))
	# tie beams across the room (2.85 m clear)
	for x in [-1.75, 1.75]:
		b.ab(TIMBER, Vector3(x - 0.1, h - 0.22, -d * 0.5 + T), Vector3(x + 0.1, h, d * 0.5 - T), wood, false)
		for sz in [-1.0, 1.0]:
			_bolster(b, Vector3(x, h - 0.224, sz * (d * 0.5 - T)), Vector3(0, 0, -sz), wood)
	# A stone stove in the back right corner, and its chimney: straight up from it, out through the roof (Ted,
	# Nov 26: the chimney used to stop just under the roof and hang there inside the cottage).
	var kx1 := w * 0.5 - T
	var kz0 := -d * 0.5 + T
	var soot := _c("#1c1714")
	b.ab(STONE, Vector3(kx1 - 1.1, FLOOR, kz0), Vector3(kx1, 1.15, kz0 + 0.8), stone)                   # the stove
	b.ab(TRIM, Vector3(kx1 - 0.85, 0.3, kz0 + 0.8), Vector3(kx1 - 0.25, 0.85, kz0 + 0.81), soot, false)  # its fire door
	b.ab(TIMBER, Vector3(kx1 - 1.2, 1.15, kz0), Vector3(kx1, 1.24, kz0 + 0.92), wood, false)            # a wooden top
	b.ab(STONE, Vector3(kx1 - 0.75, 1.24, kz0), Vector3(kx1 - 0.15, 6.0, kz0 + 0.6), stone)            # the flue, up and out
	b.ab(TRIM, Vector3(kx1 - 0.83, 6.0, kz0 - 0.08), Vector3(kx1 - 0.07, 6.15, kz0 + 0.68), stone.darkened(0.3), false)
	_step(b, -1.3, d * 0.5, 2.0, stone)
	# a flower box under the front window
	b.ab(BOARDS, Vector3(1.6 - 0.75, 0.72, d * 0.5 + 0.06), Vector3(1.6 + 0.75, 0.88, d * 0.5 + 0.32), shut, false)


static func _townhouse(b: Bld, look: int) -> void:
	var w := 8.0
	var d := 7.0
	var f2 := 3.45 # upper floor top
	var h := 6.7
	var wall := _c(TOWN_WALL[look])
	var trim := _c(TOWN_TRIM[look])
	var door := _c(TOWN_DOOR[look])
	var stone := _c("#a7a49e")
	var ops1 := {
		"front": [_op(2.0, 1.7, FLOOR, 2.75, "door"), _op(-0.6, 1.2, 1.0, 2.45), _op(-2.6, 1.2, 1.0, 2.45)],
		"back": [_op(1.5, 1.2, 1.0, 2.45)],
		"right": [_op(0.0, 1.2, 1.0, 2.45)],
	}
	var ops2 := {
		"front": [_op(-2.4, 1.2, f2 + 0.85, f2 + 2.35), _op(0.0, 1.2, f2 + 0.85, f2 + 2.35), _op(2.4, 1.2, f2 + 0.85, f2 + 2.35)],
		"back": [_op(-1.8, 1.2, f2 + 0.85, f2 + 2.35), _op(1.8, 1.2, f2 + 0.85, f2 + 2.35)],
		"left": [_op(0.0, 1.2, f2 + 0.85, f2 + 2.35)],
		"right": [_op(0.0, 1.2, f2 + 0.85, f2 + 2.35)],
	}
	b.shell(BRICK, w, d, 0.0, f2, ops1, wall, trim)
	b.shell(BRICK, w, d, f2, h, ops2, wall, trim)
	# stone plinth and floor band, cornice and parapet
	b.shell(STONE, w + 0.1, d + 0.1, 0.0, 0.45, ops1, stone, trim, null, false, T + 0.1, false)
	b.shell(TRIM, w + 0.16, d + 0.16, f2 - 0.3, f2, {}, trim, trim, null, false, T + 0.08, false)
	b.shell(TRIM, w + 0.3, d + 0.3, h - 0.3, h + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	b.ab(STONE, Vector3(-w * 0.5 + T, h - 0.25, -d * 0.5 + T), Vector3(w * 0.5 - T, h - 0.05, d * 0.5 - T), stone)
	b.shell(BRICK, w, d, h + 0.05, h + 0.6, {}, wall, trim)
	b.shell(TRIM, w + 0.12, d + 0.12, h + 0.6, h + 0.72, {}, trim, trim, null, false, T + 0.12, false)
	_floor(b, w, d, PLANKS, _c(WOOD))
	# stairs along the left wall, climbing towards the back
	var sx0 := -w * 0.5 + T
	var sx1 := sx0 + 1.35
	var n := 15
	var rise := (f2 - FLOOR) / (n - 1)
	var run := 0.28
	var z0 := d * 0.5 - T - 1.1 # leave a landing at the foot
	var ztop := z0 - run * (n - 1) # front edge of the last step (= floor level)
	b.stairs(PLANKS, sx0, sx1, z0, -1.0, FLOOR, rise, run, n - 1, _c(WOOD), _c(WOOD_DARK))
	# upper floor with a stairwell hole
	var fy0 := f2 - 0.25
	var wood := _c(WOOD)
	b.ab(PLANKS, Vector3(sx1, fy0, -d * 0.5 + T), Vector3(w * 0.5 - T, f2, d * 0.5 - T), wood)
	b.ab(PLANKS, Vector3(sx0, fy0, -d * 0.5 + T), Vector3(sx1, f2, ztop), wood)
	b.rail(Vector3(sx1 + 0.06, f2, ztop + 0.3), Vector3(sx1 + 0.06, f2, d * 0.5 - T - 0.06), 1.0, _c(WOOD_DARK))
	b.rail(Vector3(sx0 + 0.06, f2, d * 0.5 - T - 0.06), Vector3(sx1 + 0.06, f2, d * 0.5 - T - 0.06), 1.0, _c(WOOD_DARK), true)
	# door canopy, steps, coloured door frame accents
	b.ab(TRIM, Vector3(2.0 - 1.25, 2.95, d * 0.5), Vector3(2.0 + 1.25, 3.08, d * 0.5 + 0.75), trim)
	b.ab(TIMBER, Vector3(2.0 - 1.05, 2.75, d * 0.5 - 0.02), Vector3(2.0 + 1.05, 2.95, d * 0.5 + 0.1), door, false)
	_step(b, 2.0, d * 0.5, 2.1, stone)
	# window boxes upstairs
	for u in [-2.4, 0.0, 2.4]:
		b.ab(BOARDS, Vector3(u - 0.7, f2 + 0.55, d * 0.5 + 0.1), Vector3(u + 0.7, f2 + 0.71, d * 0.5 + 0.34), door, false)


static func _shop(b: Bld, look: int) -> void:
	var w := 10.0
	var d := 8.0
	var h := 4.3
	var wall := _c(SHOP_WALL[look])
	var awn := _c(SHOP_AWN[look])
	var white := _c(WHITE_TRIM)
	var stone := _c("#a29f98")
	var wood := _c(WOOD)
	var ops := {
		"front": [_op(-1.4, 5.2, FLOOR, 2.95, "wide"), _op(3.4, 1.6, 0.9, 2.5)],
		"right": [_op(1.6, 1.7, FLOOR, 2.75, "door"), _op(-1.8, 1.4, 0.9, 2.5)],
		"left": [_op(0.0, 1.4, 1.0, 2.5)],
		"back": [_op(2.8, 1.7, FLOOR, 2.65, "door")],
	}
	b.shell(PLASTER, w, d, 0.0, h, ops, wall, white)
	b.shell(BRICK, w + 0.1, d + 0.1, 0.0, 0.6, ops, _c("#8a5a4a"), white, null, false, T + 0.1, false)
	# flat roof, cornice, parapet
	b.ab(STONE, Vector3(-w * 0.5 + T, h - 0.25, -d * 0.5 + T), Vector3(w * 0.5 - T, h - 0.05, d * 0.5 - T), stone)
	b.shell(TRIM, w + 0.3, d + 0.3, h - 0.3, h + 0.05, {}, white, white, null, false, T + 0.15, false)
	b.shell(PLASTER, w, d, h + 0.05, h + 0.55, {}, wall, white)
	b.shell(TRIM, w + 0.12, d + 0.12, h + 0.55, h + 0.67, {}, white, white, null, false, T + 0.12, false)
	_floor(b, w, d, FLAG, _c("#d8d2c4"))
	# striped awning over the open front
	var ax0 := -4.4
	var ax1 := 1.6
	var y_hi := 3.3
	var y_lo := 2.7
	var out := 1.5
	var slope := Vector3(0, y_lo - y_hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	var bas := Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm))
	var cz := d * 0.5 + out * 0.5
	var cy := (y_hi + y_lo) * 0.5
	var stripes := 12
	var sw := (ax1 - ax0) / stripes
	for i in stripes:
		var col := awn if i % 2 == 0 else white
		b.box(TRIM, Vector3(ax0 + sw * (i + 0.5), cy, cz), Vector3(sw, 0.06, slope.length()), col, false, bas)
		b.ab(TRIM, Vector3(ax0 + sw * i, y_lo - 0.3, d * 0.5 + out - 0.02), Vector3(ax0 + sw * (i + 1), y_lo, d * 0.5 + out + 0.03), col, false, Vector3(0.004, 0.004 + 0.003 * (i % 2), 0.004 + 0.004 * (i % 2)))
	b.cbox(Vector3((ax0 + ax1) * 0.5, cy, cz), Vector3(ax1 - ax0, 0.06, slope.length()), bas)
	# sign board
	b.ab(TIMBER, Vector3(-4.2, 3.4, d * 0.5), Vector3(4.2, 3.92, d * 0.5 + 0.14), awn.darkened(0.35), false)
	b.ab(TRIM, Vector3(-3.0, 3.54, d * 0.5 + 0.1), Vector3(3.0, 3.78, d * 0.5 + 0.17), white, false)
	# counter (L) and back shelves
	var cc := _c(WOOD_DARK)
	b.ab(BOARDS, Vector3(-3.6, FLOOR, -0.9), Vector3(1.2, 1.1, -0.3), wood)
	b.ab(BOARDS, Vector3(0.6, FLOOR, -0.3), Vector3(1.2, 1.1, 1.6), wood)
	b.ab(TIMBER, Vector3(-3.7, 1.1, -0.98), Vector3(1.3, 1.18, -0.22), cc, false)
	b.ab(TIMBER, Vector3(0.52, 1.1, -0.212), Vector3(1.31, 1.18, 1.7), cc, false)
	var sx0 := -4.6
	var sx1 := 0.4
	var sz0 := -d * 0.5 + T
	var sz1 := sz0 + 0.45
	b.cbox(Vector3((sx0 + sx1) * 0.5, (FLOOR + 2.3) * 0.5, (sz0 + sz1) * 0.5), Vector3(sx1 - sx0, 2.3 - FLOOR, sz1 - sz0))
	for x in [sx0, (sx0 + sx1) * 0.5, sx1 - 0.08]:
		b.ab(TIMBER, Vector3(x, FLOOR, sz0 + 0.01), Vector3(x + 0.08, 2.34, sz1 + 0.01), cc, false)
	# Empty shelves and display crates (Ted, Nov 26: nothing built in that could be mistaken for a prop; maps
	# stock them with real props)
	for sy in [0.25, 0.95, 1.65, 2.3]:
		b.ab(TIMBER, Vector3(sx0 + 0.02, sy - 0.05, sz0), Vector3(sx1 - 0.02, sy, sz1), cc, false)
	for x in [-4.2, -3.4, -2.6]:
		_crate(b, Vector3(x, FLOOR, 1.6))


static func _barn(b: Bld, look: int) -> void:
	var w := 11.0
	var d := 10.0
	var h := 5.0
	var loft := 3.2
	var wall := _c(BARN_WALL[look])
	var roof := _c(BARN_ROOF[look])
	var white := _c(WHITE_TRIM)
	var stone := _c(STONE_GREY)
	var wood := _c(WOOD)
	var ops := {
		"front": [_op(0.0, 4.0, FLOOR, 4.0, "door")],
		"back": [_op(0.0, 1.8, 3.5, 4.75, "win")],
		"left": [_op(-2.5, 1.0, 1.4, 2.4), _op(2.5, 1.0, 1.4, 2.4)],
		"right": [_op(-3.0, 1.0, 1.4, 2.4)],
	}
	b.shell(BOARDS, w, d, 0.0, h, ops, wall, white)
	b.shell(STONE, w + 0.1, d + 0.1, 0.0, 0.5, ops, stone, white, null, false, T + 0.1, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.ab(TIMBER, Vector3(sx * w * 0.5 - 0.16, 0.0, sz * d * 0.5 - 0.16), Vector3(sx * w * 0.5 + 0.16, h - 0.03, sz * d * 0.5 + 0.16), white, false)
	_floor(b, w, d, PLANKS, _c("#8a6a48"))
	var ridge := b.gable_roof(ROOF, w, d, h, 0.85, 0.5, 0.22, roof, roof.darkened(0.3), true)
	for sz in [-1.0, 1.0]:
		b.gable(BOARDS, true, sz * (d * 0.5 - T), sz * d * 0.5, w * 0.5, h, ridge, wall)
		# white trim along the gable edge and a loft hatch
		var zf: float = sz * (d * 0.5 + 0.06)
		b.ab(TIMBER, Vector3(-w * 0.5 - 0.1, h - 0.2, zf - 0.08), Vector3(w * 0.5 + 0.1, h, zf + 0.08), white, false)
		if sz > 0.0:
			b.ab(BOARDS, Vector3(-0.9, h + 0.5, zf - 0.04), Vector3(0.9, h + 2.0, zf + 0.06), wall.darkened(0.12), false)
			# (the uprights stand a little proud of the cross bars, and the X's two bars at different depths:
			# where they met, their faces were in one plane)
			for e in [[-1.04, h + 0.41, 1.04, h + 0.55, 0.12], [-1.04, h + 2.0, 1.04, h + 2.14, 0.12], [-1.05, h + 0.4, -0.9, h + 2.15, 0.135], [0.9, h + 0.4, 1.05, h + 2.15, 0.135]]:
				b.ab(TIMBER, Vector3(e[0], e[1], zf - (0.0 if e[4] < 0.13 else 0.006)), Vector3(e[2], e[3], zf + e[4]), white, false)
			for s2 in [1.0, -1.0]:
				b.box(TIMBER, Vector3(0, h + 1.27, zf + 0.07 + (0.01 if s2 > 0.0 else 0.0)), Vector3(2.15, 0.14, 0.06), white, false, Basis(Vector3(0, 0, 1), s2 * atan2(1.5, 1.8)))
	# front gable is on the long front? no: ridge runs along X, so the +Z front wall is the eave side.
	# sliding doors, slid open beside the opening, with white X braces and a rail
	var fz := d * 0.5 + 0.02
	for sx in [-1.0, 1.0]:
		var xa: float = sx * 2.12
		var xb: float = sx * 4.15
		b.ab(BOARDS, Vector3(minf(xa, xb), 0.1, fz), Vector3(maxf(xa, xb), 4.1, fz + 0.12), wall.darkened(0.1))
		var x0 := minf(xa, xb)
		var x1 := maxf(xa, xb)
		for e in [[x0 + 0.01, 0.11, x1 - 0.01, 0.32], [x0 + 0.01, 3.88, x1 - 0.01, 4.09]]:
			b.ab(TIMBER, Vector3(e[0], e[1], fz + 0.106), Vector3(e[2], e[3], fz + 0.18), white, false)
		b.ab(TIMBER, Vector3(x0, 0.1, fz + 0.094), Vector3(x0 + 0.2, 4.1, fz + 0.195), white, false)
		b.ab(TIMBER, Vector3(x1 - 0.2, 0.1, fz + 0.094), Vector3(x1, 4.1, fz + 0.195), white, false)
		var dg := Vector2(x1 - x0 - 0.2, 3.56)
		var ang := atan2(dg.y, dg.x)
		for s2 in [1.0, -1.0]:
			b.box(TIMBER, Vector3((x0 + x1) * 0.5, 2.1, fz + 0.13 + (0.01 if s2 > 0.0 else 0.0)), Vector3(dg.length(), 0.18, 0.07), white, false, Basis(Vector3(0, 0, 1), ang * s2))
	b.ab(TRIM, Vector3(-4.4, 4.12, fz), Vector3(4.4, 4.3, fz + 0.2), _c("#3a3a3e"), false)
	# hay loft at the back, stairs up the right wall
	var ze := -0.6
	b.ab(PLANKS, Vector3(-w * 0.5 + T, loft - 0.25, -d * 0.5 + T), Vector3(w * 0.5 - T, loft, ze), wood)
	var n := 14
	var rise := (loft - FLOOR) / n
	var run := 0.28
	var bx1 := w * 0.5 - T
	var bx0 := bx1 - 1.4
	b.stairs(PLANKS, bx0, bx1, ze + run * n, -1.0, FLOOR, rise, run, n, wood, _c(WOOD_DARK))
	b.rail(Vector3(-w * 0.5 + T + 0.06, loft, ze - 0.06), Vector3(bx0 - 0.06, loft, ze - 0.06), 1.0, _c(WOOD_DARK))
	for x in [-3.2, 0.0, 3.0]:
		b.ab(TIMBER, Vector3(x - 0.13, FLOOR, ze - 0.4), Vector3(x + 0.13, loft - 0.25, ze - 0.14), _c(WOOD_DARK))
	# loft beam along the edge
	b.ab(TIMBER, Vector3(-w * 0.5 + T, loft - 0.45, ze - 0.3), Vector3(w * 0.5 - T, loft - 0.25, ze), _c(WOOD_DARK), false)
	# (no hay bales built in: Ted, Nov 26, they didn't match the hay bale props, and maps put real props here)
	# hay door frame + a little white X on the gable ends
	b.ab(TIMBER, Vector3(-1.2, 4.75, -d * 0.5 - 0.1), Vector3(1.2, 4.95, -d * 0.5 + 0.1), white, false)


# A four-sided spike (a spear tip, a pillar's cap): base centre c, half-width hw, height ht, turned by bas.
static func _spike(b: Bld, m: int, c: Vector3, hw: float, ht: float, col: Color, bas := Basis()) -> void:
	var apex := c + bas.y.normalized() * ht
	var x := bas.x.normalized() * hw
	var z := bas.z.normalized() * hw
	var corners := [c - x - z, c + x - z, c + x + z, c - x + z]
	for i in 4:
		var p0: Vector3 = corners[i]
		var p1: Vector3 = corners[(i + 1) % 4]
		var n := (p1 - p0).cross(apex - p0).normalized()
		if n.dot((p0 + p1) * 0.5 - c) < 0.0:
			n = -n
		b.tri(m, p0, p1, apex, n, col)


# Graveyard gates (Ted, Nov 26; his wife's picture: an iron gate hung under a stone arch). Two stone pillars
# with panelled faces and capped tops (or an arch of stones over them), and a pair of wrought-iron gate
# leaves between: stiles, rails, an arched top rail, spear-topped bars, a band of rings, hinges and a latch.
# Shut, they close the way; open, they stand swung back. The way through is 2.2 m wide.
# The graveyard pack's arch (and arch with a gate), rebuilt (refined_graveyard.gd): this gate's stonework, with or
# without the iron leaves, as one mesh.
static func gate_mesh(leaves: bool) -> ArrayMesh:
	var key := "gate_mesh_%s" % leaves
	if _cache.has(key):
		return _cache[key]
	var b := Bld.new()
	_gate(b, 0, true, false, leaves)
	var mesh := ArrayMesh.new()
	var keys: Array = b.sts.keys()
	keys.sort()
	for m in keys:
		var st: SurfaceTool = b.sts[m]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m, Graphics.quality <= 0))
	_cache[key] = mesh
	return mesh


static func _gate(b: Bld, look: int, arched: bool, open: bool, leaves := true) -> void:
	var iron := _c(GATE_IRON[look])
	var stone := _c(GATE_STONE[look])
	var tip := _c(GATE_TIP[look])
	# (the arched one is the graveyard pack's Arch gate's size exactly, 3.16 x 3.31 x 0.58 m: Ted's wife, Nov 27)
	var pw := 0.45 if arched else 0.56
	var gap := 3.164 - pw * 2.0 if arched else 2.2
	var ph := 1.57 if arched else 2.2
	var px := gap * 0.5 + pw * 0.5
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * px, 0.0, 0.0)
		var foot := 0.0 if arched else 0.06
		b.ab(STONE, c + Vector3(-pw * 0.5 - foot, 0.0, -pw * 0.5 - foot), c + Vector3(pw * 0.5 + foot, 0.32, pw * 0.5 + foot), stone.darkened(0.12))
		b.ab(STONE, c + Vector3(-pw * 0.5, 0.32, -pw * 0.5), c + Vector3(pw * 0.5, ph, pw * 0.5), stone)
		for sz in [-1.0, 1.0]:   # a sunken panel on the front and back
			b.ab(TRIM, c + Vector3(-0.15, 0.72, sz * pw * 0.5), c + Vector3(0.15, ph - 0.42, sz * (pw * 0.5 + 0.022)), stone.darkened(0.2), false)
		var cap := pw * 0.5 if arched else 0.36   # (arched: flush, so it stays the graveyard arch's size)
		b.ab(STONE, c + Vector3(-cap, ph, -cap), c + Vector3(cap, ph + 0.13, cap), stone.lightened(0.07))
		if not arched:
			b.ab(STONE, c + Vector3(-0.27, ph + 0.13, -0.27), c + Vector3(0.27, ph + 0.2, 0.27), stone.lightened(0.03), false)
			_spike(b, STONE, c + Vector3(0, ph + 0.2, 0), 0.27, 0.34, stone.lightened(0.07))
	if arched:
		# an arch of stones from pillar to pillar, a keystone at the top
		var spring := ph + 0.13
		var r_in := px - 0.05
		var ring := 0.25
		var n := 11
		for i in n:
			var a := PI * (i + 0.5) / n
			var mid := (r_in + ring * 0.5)
			var cc := Vector3(cos(a) * mid, spring + sin(a) * mid, 0.0)
			var key := i == n / 2
			var sz := Vector3(ring + (0.1 if key else 0.0), PI * mid / n * 1.03, 0.5 + 0.03 * (i % 2) + (0.045 if key else 0.0))
			b.box(STONE, cc, sz, stone.darkened(0.04 * (i % 3)), true, Basis(Vector3.BACK, a))
	# the leaves, hung on the pillars' inner faces a little behind the middle; open, they swing back 88 degrees
	if not leaves:
		return
	var lw := gap * 0.5 - 0.06
	for sx in [-1.0, 1.0]:
		var hinge := Vector3(sx * (gap * 0.5 - 0.04), 0.0, -0.16)
		var ang: float = -sx * deg_to_rad(88.0) if open else 0.0
		var u := Basis(Vector3.UP, ang) * Vector3(-sx, 0.0, 0.0)
		var nrm := u.cross(Vector3.UP)
		var bas := Basis(u, Vector3.UP, nrm)
		var at := func(s: float, y: float, off := 0.0) -> Vector3:
			return hinge + u * s + Vector3.UP * y + nrm * off
		var top := func(s: float) -> float:
			return 1.5 + 0.28 * sin(s / lw * PI * 0.5)
		var bar := func(s0: float, y0: float, s1: float, y1: float, th: float, dep: float, col: Color) -> void:
			var a: Vector3 = at.call(s0, y0)
			var c2: Vector3 = at.call(s1, y1)
			var along := (c2 - a)
			var tilt := atan2(y1 - y0, s1 - s0)
			b.box(IRON, (a + c2) * 0.5, Vector3(along.length(), th, dep), col, false, bas * Basis(Vector3.BACK, tilt))
		# stiles: the hinge side and the meeting side, taller, with finials
		for s in [0.025, lw - 0.025]:
			var ht: float = top.call(s) + 0.22
			b.box(IRON, at.call(s, (0.06 + ht) * 0.5), Vector3(0.05, ht - 0.06, 0.05), iron, false, bas)
			_spike(b, IRON, at.call(s, ht), 0.04, 0.16, tip, bas)
		# rails: bottom, middle, the band of rings between, and the arched top rail
		for y in [0.2, 1.0, 1.22]:
			bar.call(0.05, y, lw - 0.05, y, 0.045, 0.04, iron)
		var segs := 6
		for k in segs:
			var s0 := 0.05 + (lw - 0.1) * k / segs
			var s1 := 0.05 + (lw - 0.1) * (k + 1) / segs
			bar.call(s0 - 0.004, top.call(s0), s1 + 0.004, top.call(s1), 0.045, 0.044 + 0.004 * (k % 2), iron)
		# bars, each with a spear tip
		var nb := 6
		for i in nb:
			var s := 0.05 + (lw - 0.1) * (i + 0.5) / nb
			var ht: float = top.call(s) + 0.13
			b.box(IRON, at.call(s, (0.1 + ht) * 0.5), Vector3(0.032, ht - 0.1, 0.032), iron, false, bas)
			_spike(b, IRON, at.call(s, ht), 0.034, 0.13, tip, bas)
		# rings between the bars, in the band
		for i in nb - 1:
			var s := 0.05 + (lw - 0.1) * (i + 1.0) / nb
			var rc: Vector3 = at.call(s, 1.11)
			for k in 8:
				var a := TAU * (k + 0.5) / 8.0
				var p := rc + (u * cos(a) + Vector3.UP * sin(a)) * 0.075
				b.box(IRON, p, Vector3(0.016, 0.062, 0.022 + 0.003 * (k % 2)), iron, false, bas * Basis(Vector3.BACK, a))
		# hinges (pins into the pillar) and, on one leaf, the latch
		for y in [0.45, 1.35]:
			b.ab(IRON, at.call(-0.03, y - 0.06, -0.03), at.call(0.0, y + 0.06, 0.03), iron.lightened(0.05), false)
			b.box(IRON, at.call(0.08, y), Vector3(0.18, 0.05, 0.056), iron, false, bas)
		if sx > 0.0:
			b.box(IRON, at.call(lw - 0.03, 0.95, 0.04), Vector3(0.14, 0.035, 0.02), iron.lightened(0.08), false, bas)
		# what stops you: shut, the whole way; open, each leaf where it stands
		var mid_s := lw * 0.5
		b.cbox(at.call(mid_s, 0.95), Vector3(lw, 1.9, 0.08), bas)


# An open dumpster you can climb into and hide among the bags. Since Nov 28 it is the town's shut dumpster with
# one lid thrown back (Sara: "more in the same style as the other dumpster... one lid up and the other down"):
# the same green, the front and back leaning in toward the bottom, six ribs, the darker lip round the top, black
# plastic lids with two ribs each, fork pockets, casters, rust running down from the lip. The left lid hangs
# down the back from its hinges; the right one is shut (solid: stand on it, or hide under it).
# (refined_models.gd _dumpster is the shut one: keep the two alike. Drawn with the plain painted material, not
# IRON: iron's rust blotches made it look like camouflage next to the shut one's clean paint.)
const DUMPSTER_PAINT := ["#17532d", "#2f4a6a", "#6a3a2a", "#4a4a4a"]


static func _dumpster(b: Bld, look: int) -> void:
	var paint := _c(DUMPSTER_PAINT[clampi(look, 0, 3)])
	var rib := paint.darkened(0.12)
	var lip := paint.darkened(0.2)
	var black := _c("#141416")
	var w := 2.4
	var d := 1.45
	var y0 := 0.2      # its floor (it stands on wheels)
	var top := 1.25
	var t := 0.05
	var hgt := top - y0
	var lean := atan(0.1 / hgt)   # front and back come in 10 cm at the bottom
	# floor and end walls (solid: you stand inside)
	b.ab(PLASTER, Vector3(-w * 0.5, y0 - 0.06, -d * 0.5 + 0.1), Vector3(w * 0.5, y0, d * 0.5 - 0.1), paint.darkened(0.25))
	for sx in [-1.0, 1.0]:
		b.ab(PLASTER, Vector3(sx * w * 0.5 - (t if sx > 0.0 else 0.0), y0, -d * 0.5 + 0.03), Vector3(sx * w * 0.5 + (0.0 if sx > 0.0 else t), top, d * 0.5 - 0.03), paint)
	# front and back: leaning plates with ribs (what you see), and a straight wall each to stop you
	for sz in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, -sz * lean)
		var mid := Vector3(0, (y0 + top) * 0.5, sz * (d * 0.5 - 0.05 - t * 0.5))
		b.box(PLASTER, mid, Vector3(w - 0.01, hgt / cos(lean), t), paint, false, tilt)
		b.cbox(Vector3(0, (y0 + top) * 0.5, sz * (d * 0.5 - 0.06)), Vector3(w, hgt, 0.08))
		for k in 6:
			var x := -w * 0.5 + w * (k + 0.5) / 6.0
			b.box(PLASTER, mid + Vector3(x, 0, sz * 0.04), Vector3(0.07, hgt - 0.1, 0.07), rib, false, tilt)
	# the lip round the top (open in the middle), and rust running down the front from it
	for sz in [-1.0, 1.0]:
		b.box(PLASTER, Vector3(0, top + 0.02, sz * (d * 0.5 + 0.005)), Vector3(w + 0.08, 0.06, 0.09), lip, false)
	for sx in [-1.0, 1.0]:
		b.box(PLASTER, Vector3(sx * (w * 0.5 + 0.005), top + 0.02, 0), Vector3(0.09, 0.06, d + 0.08), lip, false)
	for k in 6:
		var rx := -w * 0.45 + w * 0.9 * _dh(k * 7.1)
		b.box(PLASTER, Vector3(rx, top - 0.15 - 0.1 * _dh(k * 3.3), d * 0.5 + 0.004), Vector3(0.03 + 0.03 * _dh(float(k)), 0.2 + 0.2 * _dh(k * 1.7), 0.004), _c("#4d331a"), false)
	for sx in [-1.0, 1.0]:   # fork pockets on the ends
		for z in [-0.4, 0.4]:
			b.box(PLASTER, Vector3(sx * (w * 0.5 + 0.04), 0.62, z), Vector3(0.08, 0.14, 0.3), paint.darkened(0.3), false)
	# wheels (casters)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(sx * (w * 0.5 - 0.2), 0.0, sz * (d * 0.5 - 0.25))
			b.ab(PLASTER, c + Vector3(-0.05, 0.1, -0.05), c + Vector3(0.05, y0 - 0.06, 0.05), _c("#4d4d52"), false)
			b.box(PLASTER, c + Vector3(0, 0.07, 0), Vector3(0.05, 0.14, 0.14), _c("#0d0d0d"), false)
	# the right lid, shut: sloping a touch to the front like the shut dumpster's, two ribs across it
	var shut := Basis(Vector3.RIGHT, -0.08)
	b.box(PLASTER, Vector3(w * 0.25, top + 0.1, 0.02), Vector3(w * 0.5 - 0.03, 0.08, d + 0.04), black, true, shut)
	for z in [-0.35, 0.35]:
		b.box(PLASTER, Vector3(w * 0.25, top + 0.15 - z * 0.08, z), Vector3(w * 0.5 - 0.2, 0.03, 0.08), black.lightened(0.05), false, shut)
	# the left lid, thrown back: hanging down the back from the hinges, its ribs showing
	var hang := Basis(Vector3.RIGHT, 0.07)
	var lc := Vector3(-w * 0.25, top + 0.06 - (d + 0.04) * 0.5, -d * 0.5 - 0.09)
	b.box(PLASTER, lc, Vector3(w * 0.5 - 0.03, d + 0.04, 0.08), black, false, hang)
	for yy in [-0.35, 0.35]:
		b.box(PLASTER, lc + Vector3(0, yy, -0.05), Vector3(w * 0.5 - 0.2, 0.08, 0.03), black.lightened(0.05), false, hang)
	for hx in [-w * 0.42, -w * 0.08]:   # the hinge knuckles
		b.box(PLASTER, Vector3(hx, top + 0.07, -d * 0.5 - 0.04), Vector3(0.12, 0.07, 0.1), _c("#333338"), false)
	# trash: bags and a box in the bottom (bags are knee-high: room to crouch in among them)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for k in 6:
		var p := Vector3(rng.randf_range(-0.85, 0.85), y0 + 0.16, rng.randf_range(-0.3, 0.3))
		var bag := Vector3(rng.randf_range(0.36, 0.5), rng.randf_range(0.28, 0.36), rng.randf_range(0.32, 0.45))
		b.box(BOARDS, p, bag, _c("#151517").lightened(0.05 * (k % 3)), false, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)))
	b.box(PLANKS, Vector3(0.7, y0 + 0.2, 0.25), Vector3(0.45, 0.4, 0.35), _c("#a07a4a"), false, Basis(Vector3.UP, 0.4))


static func _dh(x: float) -> float:
	return fposmod(sin(x * 12.9898) * 43758.5453, 1.0)


# A pane of stained glass filling an arched window opening (in the wall's middle): its head a true half round.
# `code` tells the shader what to draw in it: red = which emblem (0..7, over 8), green = which window shape
# (0 a side lancet, 0.25 the east window).
static func _glass_arch(b: Bld, axis: int, c: float, op: Dictionary, code := Color(0, 0, 0)) -> void:
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var u: float = op["u"]
	var glass := code.linear_to_srgb()   # (the builder turns colours to linear: this comes out as written)
	if axis == 0:
		b.box(STAINED, Vector3(u, (op["b"] - 0.02 + spring) * 0.5, c), Vector3(2.0 * r + 0.04, spring - op["b"] + 0.02, 0.03), glass, true)
	else:
		b.box(STAINED, Vector3(c, (op["b"] - 0.02 + spring) * 0.5, u), Vector3(0.03, spring - op["b"] + 0.02, 2.0 * r + 0.04), glass, true)
	var rr := r + 0.02
	var n := 20
	for sg: float in [-1.0, 1.0]:
		var nrm := Vector3(0, 0, sg) if axis == 0 else Vector3(sg, 0, 0)
		var at := func(uu: float, y: float) -> Vector3:
			return Vector3(uu, y, c + sg * 0.015) if axis == 0 else Vector3(c + sg * 0.015, y, uu)
		for i in n:
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			b.tri(STAINED, at.call(u, spring), at.call(u + cos(a0) * rr, spring + sin(a0) * rr), at.call(u + cos(a1) * rr, spring + sin(a1) * rr), nrm, glass)
	for k in 3:   # (solid: three slabs under the curve)
		var ya := spring + r * k / 3.0
		var yb := spring + r * (k + 1) / 3.0
		var ext := sqrt(maxf(0.0, r * r - pow((ya + yb) * 0.5 - spring, 2.0)))
		b.cbox(Vector3(u, (ya + yb) * 0.5, c) if axis == 0 else Vector3(c, (ya + yb) * 0.5, u), Vector3(2.0 * ext, yb - ya, 0.03) if axis == 0 else Vector3(0.03, yb - ya, 2.0 * ext))


# A broken-out chapel window: jagged shards of coloured glass left round the edges (no glass in the way), so
# anyone can jump up and through (Ted's wife, Nov 27: "break one or two of the chapel windows so angels and
# demons can enter the structure through them").
static func _broken_window(b: Bld, axis: int, c: float, op: Dictionary, wall: Color, emblem := 4) -> void:
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var u: float = op["u"]
	var y0: float = op["b"]
	var out_n := signf(c)
	var nrm := Vector3(out_n, 0, 0) if axis == 1 else Vector3(0, 0, out_n)
	var at := func(uu: float, y: float, off := 0.0) -> Vector3:
		return Vector3(c + off, y, uu) if axis == 1 else Vector3(uu, y, c + off)
	var cols := [_c("#a8323a"), _c("#2d5aa8"), _c("#d8a828"), _c("#3a8a4a"), _c("#7a3aa0")]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(u * 100.0) + 7
	# shards: along the sill, up both sides, and hanging from the arch
	var edges := []
	for k in 5:
		edges.append([at.call(u - r + 2.0 * r * (k + 0.5) / 5.0, y0 + 0.01), Vector3.UP])
	for s in [-1.0, 1.0]:
		for k in 4:
			edges.append([at.call(u + s * r - s * 0.01, y0 + 0.2 + (spring - y0 - 0.2) * k / 3.0), Vector3(0, 0, -s) if axis == 1 else Vector3(-s, 0, 0)])
	for k in 5:
		var a := PI * (k + 0.5) / 5.0
		edges.append([at.call(u + cos(a) * (r - 0.01), spring + sin(a) * (r - 0.01)), -(Vector3(0, sin(a), cos(a)) if axis == 1 else Vector3(cos(a), sin(a), 0))])
	for ei in edges.size():
		var e: Array = edges[ei]
		var lift := 0.003 + 0.0011 * ei   # (each shard a hair in front of the last: none share a plane)
		var base: Vector3 = e[0]
		var into: Vector3 = e[1]
		var along := into.cross(nrm).normalized()
		var wdt := rng.randf_range(0.06, 0.16)
		var len := rng.randf_range(0.07, 0.24)
		var tip := base + into * len + along * rng.randf_range(-0.05, 0.05)
		var col: Color = cols[rng.randi() % cols.size()]
		col = Color(emblem / 8.0, 0, 1).linear_to_srgb()   # (a shard, blue: the shader draws this window's own design on it)
		b.tri(STAINED, base - along * wdt * 0.5 + nrm * lift, base + along * wdt * 0.5 + nrm * lift, tip + nrm * lift, nrm, col)
		b.tri(STAINED, base + along * wdt * 0.5 - nrm * lift, base - along * wdt * 0.5 - nrm * lift, tip - nrm * lift, -nrm, col)
	# (Ted, Nov 29: no heaps under them any more: they were masonry, and it is glass that broke. The sill is
	# low enough to jump.)


# The round window in the chapel's front gable: a rose of stained glass (facing +Z).
static func _rose(b: Bld, c: Vector3, r: float) -> void:
	var glass := Color(0, 0.5, 0).linear_to_srgb()   # (green 0.5: the shader draws the rose)
	var n := 32
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		b.tri(STAINED, c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, Vector3.BACK, glass)


# Real courses of slate on a gable roof made by Bld.gable_roof with the same numbers (ridge along z): each course
# a long thin slab lying on the roof with its lower edge lifted, so the roof steps down like lapped slates from
# any side and its edge is a saw's (Ted, Nov 29: seen from the end, the roof was a flat sheet with slates drawn
# on it, "weird, unnatural"). Looks only; a course is as deep as one row of the slates the shader draws on it.
static func _slate_courses(b: Bld, w: float, d: float, h: float, pitch: float, oh: float, th: float, col: Color) -> void:
	var half := w * 0.5
	var sl := sqrt(1.0 + pitch * pitch)
	var total := (half + oh) * sl
	var lip := 0.035
	var row := 0.3
	var tilt := atan(lip / row)
	var thick := 0.05
	for sg: float in [-1.0, 1.0]:
		var dir := Vector3(-sg, pitch, 0.0) / sl          # up the slope
		var nrm := Vector3(sg * pitch, 1.0, 0.0) / sl     # out of the roof
		var along := dir * cos(tilt) - nrm * sin(tilt)
		var up := nrm * cos(tilt) + dir * sin(tilt)
		var e := Vector3(sg * (half + oh), h - oh * pitch, 0.0) + nrm * th   # the top of the eave's edge
		var ca := dir.dot(along)
		var base := (e + nrm * lip).dot(along)
		var s0 := (row * ceilf((base - 0.018) / row) + 0.018 - base) / ca
		var starts := [-0.03]
		var sk := s0
		while sk < total - 0.03:
			starts.append(sk)
			sk += row / ca
		for k in starts.size():
			var s: float = starts[k]
			if k == 0 and s0 < 0.06:
				continue
			var reach: float = (s0 + 0.08) if k == 0 else minf(row / ca + 0.06, total - s + 0.02)
			var low: Vector3 = e + dir * s + nrm * lip
			b.box(ROOF, low + along * reach * 0.5 - up * thick * 0.5, Vector3(d + 2.0 * oh + 0.02 + 0.016 * (k % 2), thick, reach), Color(col, 0.5), false, Basis(Vector3.BACK, up, along))


static func _chapel(b: Bld, look: int) -> void:
	var w := 7.0
	var d := 12.0
	var h := 4.4
	var wall := _c(CHAPEL_WALL[look])
	var roof := _c(CHAPEL_ROOF[look])
	var trim := wall.lightened(0.25)
	var wood := _c(WOOD_DARK)
	# (Ted, Nov 29: "all the bricks are kinda the same". Every part has its own stone now: coursed limestone
	# walls, a marble floor laid on the diagonal, big dressed blocks for the buttresses and the tower, a dark
	# moulded plinth for a baseboard, plain flags on the dais, white marble for the altar.)
	var dressed := wall.lightened(0.5)    # (Ted's second look: "a little more white")
	var plinth := wall.darkened(0.2)
	var marble := _c("#f1ede4")
	var gold := _c("#e8c050")
	b.true_arch = true
	var ops := {
		"front": [_op(0.0, 2.0, FLOOR, 3.4, "arch")],
		"back": [_op(0.0, 1.2, 1.6, 3.6, "arch")],
		# (two are broken out, down to a low sill, so you can climb in: Ted's wife, Nov 27)
		"left": [_op(-3.5, 0.9, 1.4, 3.4, "arch"), _op(0.0, 0.9, 0.75, 3.4, "arch"), _op(3.5, 0.9, 1.4, 3.4, "arch")],
		"right": [_op(-3.5, 0.9, 1.4, 3.4, "arch"), _op(0.0, 0.9, 1.4, 3.4, "arch"), _op(3.5, 0.9, 0.75, 3.4, "arch")],
	}
	b.shell(ASHLAR, w, d, 0.0, h, ops, wall, trim, null, true, T, true, CARVED)   # (stone frames: no grain)
	b.shell(DRESSED, w + 0.14, d + 0.14, 0.0, 0.5, ops, plinth, trim, null, false, T + 0.14, false)
	b.shell(CARVED, w + 0.08, d + 0.08, 0.51, 0.58, ops, plinth.lightened(0.2), trim, null, false, T + 0.08, false)   # (its moulded top)
	_floor(b, w, d, CHECKER, _c("#e6dfd0"))
	var ridge := b.gable_roof(ROOF, w, d, h, 1.15, 0.35, 0.22, roof, roof.darkened(0.3), true)
	_slate_courses(b, w, d, h, 1.15, 0.35, 0.22, roof)
	for sz in [-1.0, 1.0]:
		b.gable(ASHLAR, true, sz * (d * 0.5 - T), sz * d * 0.5, w * 0.5, h, ridge, wall)
	# round window on the front gable (its moulded ring and tracery: chapel_dress.gd)
	var gy := h + 1.2
	_rose(b, Vector3(0.0, gy, d * 0.5 + 0.012), 0.47)
	# stained glass in the arched windows (Ted, Nov 26)
	var glass_n := 0
	for side in ["left", "right", "back"]:
		var axis := 1 if side in ["left", "right"] else 0
		var c: float = (-1.0 if side in ["left", "back"] else 1.0) * ((w if axis == 1 else d) * 0.5 - T * 0.5)
		for op in ops[side]:
			if op["b"] < 1.0:
				_broken_window(b, axis, c, op, wall, 4 if side == "left" else 0)   # (the moon; a star)
			else:
				# (each whole window its own emblem: star, sun, wings, flame; the east window wings under a halo)
				_glass_arch(b, axis, c, op, Color(5.0 / 8.0, 0.25, 0.0) if side == "back" else Color(glass_n / 8.0, 0.0, 0.0))
				glass_n += 1
	# Buttresses: chapel_buttress.gd (Ted, Nov 29, third look: reworked there).
	ChapelButtress.build(b, w, h, plinth, dressed, trim)
	# ---- the bell tower (Ted, Nov 29: the cote "looks out of place... beef that up a little, while keeping it
	# looking natural and supported"). It was two thin piers and a lintel standing on the ridge. Now it is the
	# top of a tower that starts at the ground: two pilasters up the front either side of the door, corbelled
	# in under a solid stage that comes up through the roof, the belfry on that (thick piers, the same opening
	# the bell needs to swing in, a deep lintel), a stone gable and its own slate roof, a gilded cross.
	var tz0 := d * 0.5 - 0.8     # the tower's back
	var tz1 := d * 0.5 + 0.4     # ...and its front, proud of the wall
	var bz := (tz0 + tz1) * 0.5
	var tw := 1.6                # half its width
	# (the belfry's floor: over the roof's ridge and its cap now. It was under them, and the roof's peak came
	# up through the floor into the belfry: Ted, Nov 29)
	var stage := ridge + 0.5
	for sx in [-1.0, 1.0]:
		b.ab(DRESSED, Vector3(sx * 1.2, 0.0, d * 0.5 - 0.02), Vector3(sx * (tw - 0.02), 2.9, tz1 + 0.14), dressed)
		b.ab(DRESSED, Vector3(sx * 1.2, 2.9, d * 0.5 - 0.02), Vector3(sx * (tw - 0.02), 6.78, tz1 - 0.02), dressed)
		b.box(CARVED, Vector3(sx * 1.39, 2.96, tz1 + 0.07), Vector3(0.42, 0.07, 0.3), trim, false, Basis(Vector3(1, 0, 0), 0.6))
		# (corbels stepping in under the stage)
		b.ab(CARVED, Vector3(sx * 0.98, 6.2, d * 0.5 + 0.01), Vector3(sx * 1.22, 6.42, tz1 - 0.1), trim, false)
		b.ab(CARVED, Vector3(sx * 0.76, 6.42, d * 0.5 + 0.02), Vector3(sx * 1.24, 6.62, tz1 - 0.07), trim, false)
	b.ab(DRESSED, Vector3(-1.26, 6.62, d * 0.5 + 0.03), Vector3(1.26, 6.78, tz1 - 0.04), dressed, false)
	b.ab(DRESSED, Vector3(-tw, 6.78, tz0), Vector3(tw, stage, tz1), dressed)
	b.ab(CARVED, Vector3(-tw - 0.1, stage, tz0 - 0.1), Vector3(tw + 0.1, stage + 0.14, tz1 + 0.1), trim, false)   # string course
	var by := stage + 0.14
	for sx in [-1.0, 1.0]:
		b.ab(DRESSED, Vector3(sx * 0.78, by, tz0 + 0.08), Vector3(sx * (tw - 0.1), by + 2.9, tz1 - 0.08), dressed)
		# (a corbel in each top corner of the opening, under the lintel, clear of the bell)
		b.ab(CARVED, Vector3(sx * 0.6, by + 2.66, tz0 + 0.14), Vector3(sx * 0.8, by + 2.9, tz1 - 0.14), trim, false)
		b.ab(CARVED, Vector3(sx * 0.68, by + 2.42, tz0 + 0.18), Vector3(sx * 0.82, by + 2.66, tz1 - 0.18), trim, false)
	b.ab(DRESSED, Vector3(-tw + 0.1, by + 2.9, tz0 + 0.08), Vector3(tw - 0.1, by + 3.3, tz1 - 0.08), dressed)
	b.ab(CARVED, Vector3(-tw - 0.06, by + 3.3, tz0 - 0.06), Vector3(tw + 0.06, by + 3.42, tz1 + 0.06), trim, false)   # cornice
	b.marks["bell"] = Vector3(0.0, by + 2.8, bz)   # (the golden bell hangs here: chapel_bell.gd)
	var te := by + 3.42
	var tslope := 0.72
	var tridge := te + tw * tan(tslope)
	b.gable(DRESSED, true, tz0 + 0.02, tz1 - 0.02, tw, te, tridge, dressed)
	for sx in [-1.0, 1.0]:
		var e := Vector3(sx * (tw + 0.22), te - 0.22 * tan(tslope), bz)
		var r := Vector3(0.0, tridge, bz)
		b.box(ROOF, (e + r) * 0.5 + Vector3(sx * sin(tslope), cos(tslope), 0.0) * 0.07, Vector3(e.distance_to(r) + 0.1, 0.14, tz1 - tz0 + 0.36 + 0.01 * sx), roof, false,
				Basis(Vector3(0, 0, 1), -sx * tslope))
	b.ab(TRIM, Vector3(-0.13, tridge + 0.02, tz0 - 0.2), Vector3(0.13, tridge + 0.17, tz1 + 0.2), roof.darkened(0.3), false)
	b.ab(CARVED, Vector3(-0.16, tridge + 0.17, bz - 0.16), Vector3(0.16, tridge + 0.3, bz + 0.16), trim, false)
	# (the finial, a golden halo round an eight-pointed star on a spike, is drawn by chapel_dress.gd; the chapel
	# is as tall as it was with it)
	b.hi.y = maxf(b.hi.y, 15.34608)
	# The doorway is a true round arch now (Bld.true_arch), so it needs no lining to hide the wall's steps.
	# The doors (Ted, Nov 29: they "would open outward, not inward, they need fancy hinges and handles, and they
	# need to be rounded at the top"): chapel_dress.gd draws the two leaves standing open in the porch, their
	# hinges, pulls and knocker. Here, what you bump into.
	for sx in [-1.0, 1.0]:
		b.cbox(Vector3(sx * ChapelDress.LEAF_X, 1.3, ChapelDress.LEAF_Z + ChapelDress.LEAF_W * 0.5), Vector3(0.07, 2.4, ChapelDress.LEAF_W))
	# The sanctuary (Ted, Nov 29: the raised floor "stands out as kinda shitty, and it's in the highlight area"):
	# two steps of white marble edged in gold, the upper one inlaid (SANCT draws it: a halo and star on lapis,
	# wings either side, gold lines round it).
	var dy := FLOOR + 0.18
	b.ab(SANCT, Vector3(-w * 0.5 + T, FLOOR, -d * 0.5 + T), Vector3(w * 0.5 - T, FLOOR + 0.09, -2.7), marble)
	b.ab(SANCT, Vector3(-w * 0.5 + T, FLOOR + 0.09, -d * 0.5 + T), Vector3(w * 0.5 - T, dy, -3.0), marble)
	b.ab(GOLD, Vector3(-w * 0.5 + T + 0.05, FLOOR + 0.06, -2.71), Vector3(w * 0.5 - T - 0.05, FLOOR + 0.09, -2.69), gold, false)
	b.ab(GOLD, Vector3(-w * 0.5 + T + 0.05, dy - 0.03, -3.01), Vector3(w * 0.5 - T - 0.05, dy, -2.99), gold, false)
	# the altar: a stepped base, a panelled body, a moulding, and the mensa: a slab of white marble, veined,
	# a gold line let into it all round (Ted, Nov 29: "I like it being white, but a little texture")
	b.ab(DRESSED, Vector3(-1.02, dy, -5.0), Vector3(1.02, dy + 0.12, -4.2), dressed, false)
	b.ab(MARBLE, Vector3(-0.9, dy, -4.92), Vector3(0.9, dy + 0.9, -4.28), marble.darkened(0.12))
	for px in [-0.6, 0.0, 0.6]:   # (three raised panels on the back and one on each end)
		b.ab(MARBLE, Vector3(px - 0.24, dy + 0.22, -4.95), Vector3(px + 0.24, dy + 0.78, -4.92), marble.darkened(0.05), false)
	for sx in [-1.0, 1.0]:
		b.ab(MARBLE, Vector3(sx * 0.9, dy + 0.22, -4.82), Vector3(sx * 0.93, dy + 0.78, -4.38), marble.darkened(0.05), false)
	b.ab(MARBLE, Vector3(-0.96, dy + 0.9, -4.98), Vector3(0.96, dy + 0.96, -4.22), marble.darkened(0.08), false)
	b.ab(MARBLE, Vector3(-1.05, dy + 0.96, -5.03), Vector3(1.05, dy + 1.03, -4.17), marble)
	var top := dy + 1.03
	for sz in [-1.0, 1.0]:
		b.ab(GOLD, Vector3(-0.97, top - 0.004, -4.6 + sz * 0.35 - 0.012), Vector3(0.97, top + 0.004, -4.6 + sz * 0.35 + 0.012), gold, false, Vector3.ZERO)
	for sx in [-1.0, 1.0]:
		b.ab(GOLD, Vector3(sx * 0.97 - 0.012, top - 0.004, -4.6 - 0.338), Vector3(sx * 0.97 + 0.012, top + 0.0045, -4.6 + 0.338), gold, false, Vector3.ZERO)
	# the frontal: a runner over the mensa and down the front (FRONTAL draws the wings and the cross on the
	# fall; its bottom is cut in three points, a gold tassel on each)
	var fz := -4.155
	var cloth := _c("#16205a")
	var ry := top + 0.012
	b.quad(FRONTAL, Vector3(-0.72, ry, -5.03), Vector3(0.72, ry, -5.03), Vector3(0.72, ry, fz), Vector3(-0.72, ry, fz), Vector3.UP, cloth)
	b.quad(FRONTAL, Vector3(-0.72, ry, -5.042), Vector3(0.72, ry, -5.042), Vector3(0.72, top - 0.12, -5.042), Vector3(-0.72, top - 0.12, -5.042), Vector3.FORWARD, cloth)
	var hem := dy + 0.34
	for face in [1.0, -1.0]:
		var zz: float = fz - (0.0 if face > 0.0 else 0.006)
		var nn := Vector3(0, 0, face)
		b.quad(FRONTAL, Vector3(-0.72, ry, zz), Vector3(0.72, ry, zz), Vector3(0.72, hem, zz), Vector3(-0.72, hem, zz), nn, cloth)
		for k in 3:
			var x0 := -0.72 + 0.48 * k
			b.tri(FRONTAL, Vector3(x0, hem, zz), Vector3(x0 + 0.48, hem, zz), Vector3(x0 + 0.24, hem - 0.17, zz), nn, cloth)
	for k in 3:
		var tx := -0.48 + 0.48 * k
		b.box(GOLD, Vector3(tx, hem - 0.2, fz - 0.003), Vector3(0.03, 0.09, 0.03), gold, false)
	# (the relic on the altar: chapel_dress.gd)
	# pews
	for z in [2.6, 1.3, 0.0, -1.3]:
		for sx in [-1.0, 1.0]:
			var x0: float = sx * 0.85
			var x1: float = sx * 3.0
			b.ab(PLANKS, Vector3(minf(x0, x1), FLOOR + 0.4, z - 0.25), Vector3(maxf(x0, x1), FLOOR + 0.48, z + 0.25), _c(WOOD))
			b.ab(PLANKS, Vector3(minf(x0, x1), FLOOR + 0.48, z + 0.2), Vector3(maxf(x0, x1), FLOOR + 1.0, z + 0.28), _c(WOOD))
			for x in [x0, x1]:
				b.ab(TIMBER, Vector3(x - 0.05, FLOOR, z - 0.25), Vector3(x + 0.05, FLOOR + 1.0, z + 0.28), wood, false)
	# The roof's timbers: four trusses, in line with the buttresses and clear of the windows. Each is a tie beam
	# on a stone corbel and a knee brace at either wall (Ted, Nov 29: the beams "just sort of end there"), a
	# king post up to the ridge, a rafter under each slope and a strut from the post's foot to each rafter.
	var hx := w * 0.5 - T
	var drop := 0.2 * sqrt(1.0 + 1.15 * 1.15)
	# (Ted's second look: the rafters and braces "don't actually connect to the walls". A wall plate runs along
	# the top of each side wall now and every rafter's foot is let into it; under each tie beam a wall post
	# stands on a three-stepped corbel, and the brace springs from the post. A ridge beam ties the king posts.)
	for sx in [-1.0, 1.0]:
		_timber(b, Vector3(sx * (hx + 0.03), h - 0.01, -d * 0.5 + T + 0.01), Vector3(sx * (hx - 0.17), h + 0.15, d * 0.5 - T - 0.01), wood.darkened(0.1))
	_timber(b, Vector3(-0.07, ridge - 0.64, -4.72), Vector3(0.07, ridge - 0.48, 4.72), wood.darkened(0.05))
	for z in [-4.6, -1.75, 1.75, 4.6]:
		b.ab(TIMBER, Vector3(-hx, h - 0.25, z - 0.12), Vector3(hx, h - 0.02, z + 0.12), wood, false)
		_timber(b, Vector3(-0.08, h - 0.016, z - 0.08), Vector3(0.08, ridge - 0.34, z + 0.08), wood)
		for sx in [-1.0, 1.0]:
			_knee(b, Vector3(sx * hx, h - 0.254, z), Vector3(-sx, 0, 0), wood, trim, 0.6, 0, CARVED)
			_timber(b, Vector3(sx * (hx + 0.015), h - 0.254 - 0.6, z - 0.066), Vector3(sx * (hx - 0.12), h - 0.25, z + 0.066), wood.darkened(0.06))
			b.ab(CARVED, Vector3(sx * hx, h - 0.254 - 1.02, z - 0.09), Vector3(sx * (hx - 0.09), h - 0.254 - 0.9, z + 0.09), trim.darkened(0.14), false)
			_beam(b, Vector3(sx * (hx - 0.02), ridge - 1.15 * (hx - 0.02) - drop, z), Vector3(sx * 0.02, ridge - 1.15 * 0.02 - drop, z), wood, Vector2(0.14 if sx > 0.0 else 0.132, 0.15))   # (the pair cross at the ridge: not one width)
			_beam(b, Vector3(sx * 0.07, h + 0.12, z), Vector3(sx * 1.55, ridge - 1.15 * 1.55 - drop - 0.02, z), wood, Vector2(0.1 if sx > 0.0 else 0.092, 0.11))
	# (hung from the ridge beam, a chandelier over the nave and the Star before the altar: chapel_dress.gd)
	# ---- hangings (Ted, Nov 29: "the walls look really barren inside... paintings or tapestries") ----
	# One in each bay of the side walls, under the corbel, and a tall banner either side of the east window.
	var cloths := [_c("#1c2c78"), _c("#4a1c66")]
	for sx in [-1.0, 1.0]:
		for z in [-1.75, 1.75]:
			var tx2: float = sx * (hx - 0.035)
			var tn := Vector3(-sx, 0, 0)
			var tcol: Color = cloths[0] if sx * z > 0.0 else cloths[1]
			b.quad(TAPESTRY, Vector3(tx2, 3.05, z - 0.65), Vector3(tx2, 3.05, z + 0.65), Vector3(tx2, 1.2, z + 0.65), Vector3(tx2, 1.2, z - 0.65), tn, tcol)
			b.ab(GOLD, Vector3(sx * (hx - 0.02), 3.04, z - 0.74), Vector3(sx * (hx - 0.07), 3.09, z + 0.74), gold, false)
			b.ab(GOLD, Vector3(sx * (hx - 0.025), 1.14, z - 0.65), Vector3(sx * (hx - 0.045), 1.2, z + 0.65), gold.darkened(0.1), false)
	var zb := -d * 0.5 + T + 0.035
	for sx in [-1.0, 1.0]:
		var cx: float = sx * 2.2
		b.quad(TAPESTRY, Vector3(cx - 0.45, 3.9, zb), Vector3(cx + 0.45, 3.9, zb), Vector3(cx + 0.45, 1.5, zb), Vector3(cx - 0.45, 1.5, zb), Vector3.BACK, _c("#0e4a4e"))
		b.ab(GOLD, Vector3(cx - 0.54, 3.89, zb - 0.015), Vector3(cx + 0.54, 3.94, zb + 0.035), gold, false)
		b.ab(GOLD, Vector3(cx - 0.45, 1.44, zb - 0.01), Vector3(cx + 0.45, 1.5, zb + 0.01), gold.darkened(0.1), false)
	# ---- the font (Ted, Nov 29: "a basin of blessed water, maybe flowing") ----
	# By the door on the left: water runs from a golden spout under a halo on a marble slab into a marble basin.
	var fx := -hx
	var wz := 4.85
	var water := _c("#7fd0ff")
	b.ab(MARBLE, Vector3(fx, FLOOR, wz - 0.5), Vector3(fx + 0.07, 2.3, wz + 0.5), marble.darkened(0.08), false)
	# (its halo and spout: chapel_dress.gd)
	b.ab(WATER, Vector3(fx + 0.255, 1.03, wz - 0.03), Vector3(fx + 0.295, 1.5, wz + 0.03), water, false, Vector3.ZERO)
	b.ab(MARBLE, Vector3(fx + 0.08, 0.86, wz - 0.41), Vector3(fx + 0.7, 0.94, wz + 0.41), marble, false)
	b.ab(MARBLE, Vector3(fx + 0.07, 0.94, wz - 0.42), Vector3(fx + 0.72, 1.08, wz - 0.35), marble, false)
	b.ab(MARBLE, Vector3(fx + 0.07, 0.94, wz + 0.35), Vector3(fx + 0.72, 1.08, wz + 0.42), marble, false)
	b.ab(MARBLE, Vector3(fx + 0.65, 0.94, wz - 0.34), Vector3(fx + 0.71, 1.07, wz + 0.34), marble, false)
	b.quad(WATER, Vector3(fx + 0.07, 1.03, wz - 0.35), Vector3(fx + 0.65, 1.03, wz - 0.35), Vector3(fx + 0.65, 1.03, wz + 0.35), Vector3(fx + 0.07, 1.03, wz + 0.35), Vector3.UP, water)
	b.ab(MARBLE, Vector3(fx + 0.22, FLOOR + 0.1, wz - 0.17), Vector3(fx + 0.56, 0.86, wz + 0.17), marble.darkened(0.1), false)
	b.ab(DRESSED, Vector3(fx + 0.1, FLOOR, wz - 0.3), Vector3(fx + 0.68, FLOOR + 0.1, wz + 0.3), dressed, false)
	b.cbox(Vector3(fx + 0.4, 0.62, wz), Vector3(0.66, 0.94, 0.84))
	# ---- the statue (Ted, Dec 1: "something fun in the 'empty' corner across from the water basin... a statue
	# or other sculpture"). Across the door from the font: a marble plinth, a gold band round it; the gilded
	# angel that stands on it is chapel_dress.gd's.
	var px2 := ChapelDress.STATUE.x
	b.ab(DRESSED, Vector3(px2 - 0.36, FLOOR, wz - 0.36), Vector3(px2 + 0.36, FLOOR + 0.1, wz + 0.36), dressed, false)
	b.ab(MARBLE, Vector3(px2 - 0.3, FLOOR + 0.1, wz - 0.3), Vector3(px2 + 0.3, FLOOR + 0.2, wz + 0.3), marble, false)
	b.ab(MARBLE, Vector3(px2 - 0.24, FLOOR + 0.2, wz - 0.24), Vector3(px2 + 0.24, 0.92, wz + 0.24), marble.darkened(0.1), false)
	b.ab(GOLD, Vector3(px2 - 0.247, 0.84, wz - 0.247), Vector3(px2 + 0.247, 0.87, wz + 0.247), gold, false)
	b.ab(MARBLE, Vector3(px2 - 0.3, 0.92, wz - 0.3), Vector3(px2 + 0.3, ChapelDress.STATUE.y, wz + 0.3), marble, false)
	b.cbox(Vector3(px2, 1.15, wz), Vector3(0.72, 2.0, 0.72))
	_step(b, 0.0, tz1 + 0.14, 2.6, wall.darkened(0.1))
	b.ab(STONE, Vector3(-1.2, 0.0, d * 0.5), Vector3(1.2, 0.1, tz1 + 0.14), wall.darkened(0.1))   # (the porch floor between the pilasters)


# The demons' answer to the chapel (Sara, Nov 28: "Please create a demon den... enterable by players"). Reworked
# Nov 29 to Ted's fifteen notes and moved to demon_den.gd: its build() draws the shell here (walls, roof, floor,
# windows, and a box to bump into for each piece of furniture) and its dress(), called from make(), adds the
# horns, fangs, spikes, furniture, fire and smoke as extra nodes.
static func _den(b: Bld, look: int) -> void:
	DemonDen.build(b, look)   # (reworked Nov 29, Ted's fifteen notes: demon_den.gd)


static func _ruin(b: Bld, look: int) -> void:
	var w := 9.0
	var d := 7.0
	var wall := _c(RUIN_WALL[look])
	var wood := _c("#4a3a2c")
	var rng := RandomNumberGenerator.new()
	rng.seed = 777 + look * 31
	var hw := w * 0.5
	var hd := d * 0.5
	var sides := [
		# axis, c, a0, a1, openings, base profile height, gaps [u0, u1]
		[0, hd - T * 0.5, -hw, hw, [_op(-1.5, 1.7, FLOOR, 2.6, "door"), _op(2.2, 1.2, 1.0, 2.2)], 3.2, []],
		[0, -hd + T * 0.5, -hw, hw, [_op(-1.5, 1.2, 1.0, 2.2), _op(2.0, 1.2, 1.0, 2.2)], 3.6, []],
		[1, -hw + T * 0.5, -hd + T, hd - T, [_op(0.5, 1.1, 1.0, 2.2)], 3.3, []],
		[1, hw - T * 0.5, -hd + T, hd - T, [], 2.2, [[-1.2, 1.6]]],
	]
	for s in sides:
		var axis: int = s[0]
		var c: float = s[1]
		var a0: float = s[2]
		var a1: float = s[3]
		var ops: Array = s[4]
		var base: float = s[5]
		var gaps: Array = s[6]
		var cuts := [a0, a1]
		var u := a0 + 0.55
		while u < a1:
			cuts.append(u)
			u += rng.randf_range(0.4, 0.75)
		for op in ops:
			cuts.append(op["u"] - op["w"] * 0.5)
			cuts.append(op["u"] + op["w"] * 0.5)
		for g in gaps:
			cuts.append(g[0])
			cuts.append(g[1])
		cuts.sort()
		var segs := []   # [u0, u1, top, opening or null]
		for i in cuts.size() - 1:
			var u0: float = cuts[i]
			var u1: float = cuts[i + 1]
			if u1 - u0 < 0.02:
				continue
			var m := (u0 + u1) * 0.5
			var t := (m - a0) / (a1 - a0)
			var top := base * (0.55 + 0.45 * sin(t * PI * (1.3 + rng.randf() * 0.2) + float(axis))) + rng.randf_range(-0.35, 0.35)
			top = clampf(top, 0.3, 3.8)
			# (Ted, Nov 26: beams "resting" on air.) Wherever timber bears on a wall, the wall still stands
			# high enough to hold it: under the surviving corner of the upper floor (back-left), and where the
			# fallen joist and the leaning beam meet the back wall.
			if c < 0.0 and axis == 0 and (m < -0.9 or absf(m - 1.0) < 0.45 or absf(m - 3.4) < 0.45):
				top = maxf(top, 3.25 if m < -0.9 else 2.75)
			if c < 0.0 and axis == 1 and m < -0.6:
				top = maxf(top, 3.25)
			var gap := false
			for g in gaps:
				if m > g[0] and m < g[1]:
					gap = true
			if gap:
				top = rng.randf_range(0.0, 0.25)
				if top < 0.12:
					continue
			var hole = null
			for op in ops:
				if m > op["u"] - op["w"] * 0.5 and m < op["u"] + op["w"] * 0.5:
					hole = op
			segs.append([u0, u1, top, hole])
		# Masonry over an opening only stays up where the wall either side of the opening still stands that
		# high (Nov 26: chunks over windows hung in the air).
		for i in segs.size():
			var sg: Array = segs[i]
			var hole = sg[3]
			if hole == null:
				b.wl(STONE, axis, c, sg[0], sg[1], 0.0, sg[2], T, wall)
				continue
			b.wl(STONE, axis, c, sg[0], sg[1], 0.0, minf(hole["b"], sg[2]), T, wall)
			var held := 99.0
			for dir in [-1, 1]:
				var j: int = i + dir
				while j >= 0 and j < segs.size() and segs[j][3] == hole:
					j += dir
				held = minf(held, segs[j][2] if j >= 0 and j < segs.size() else 0.0)
			var top := minf(sg[2], held)
			if top > hole["t"] + 0.2:
				b.wl(STONE, axis, c, sg[0], sg[1], hole["t"], top, T, wall)
		var keep: Array = []
		for op in ops:
			if op["k"] == "door":
				keep.append(op)
		b.frames(axis, c, 1.0, T, keep, wall.darkened(0.2), null, STONE)
	_floor(b, w, d, PLANKS, _c("#6a5440"))
	# the old chimney stack still standing on the left
	b.ab(STONE, Vector3(-hw - 0.55, 0.0, -2.0), Vector3(-hw + 0.02, 4.4, -0.8), wall.darkened(0.12))
	b.ab(STONE, Vector3(-hw - 0.45, 4.4, -1.9), Vector3(-hw - 0.05, 4.9, -1.3), wall.darkened(0.12))
	# A corner of the upper floor still hanging on: floorboards on joists, the joists' ends set into the back
	# wall and resting on a girder at the front, the girder held by the left wall and one post. The boards
	# are broken off raggedly at the front, and the rest of that floor lies slumped down to the ground floor,
	# still hanging off the girder (Ted, Nov 26: "the collapsed 2nd floor would make it look nicer").
	b.cbox(Vector3((-hw + T - 1.4) * 0.5, 3.05, (-hd + T - 1.0) * 0.5), Vector3(-1.4 - (-hw + T), 0.2, -1.0 - (-hd + T)))
	var x := -hw + T
	while x < -1.45:
		var bw := minf(0.22, -1.4 - x)
		var reach := -1.0 + rng.randf_range(-0.25, 0.12)
		_timber(b, Vector3(x + 0.005, 2.95, -hd + T), Vector3(x + bw - 0.005, 3.15, reach), wood.lightened(rng.randf_range(-0.08, 0.08)))
		x += bw
	for jx in [-3.6, -2.4, -1.6]:
		_timber(b, Vector3(jx - 0.1, 2.75, -hd + T * 0.5), Vector3(jx + 0.1, 2.95, -0.95), wood)
		_pocket(b, Vector3(jx, 2.85, -hd + T), Vector3.BACK, Vector2(0.3, 0.3), wall)
		# (what held them, Nov 29: a corbel and a knee brace under the two that have wall under them; one brace
		# has twisted off its joist and hangs, the other has snapped. The third joist is over the window.)
		if jx < -2.2:
			_knee(b, Vector3(jx, 2.75, -hd + T), Vector3.BACK, wood, wall, 0.5, 2 if jx < -3.0 else 1, STONE)
	_timber(b, Vector3(-hw + T * 0.5, 2.55, -1.15), Vector3(-1.25, 2.75, -0.95), wood, true)    # girder
	_pocket(b, Vector3(-hw + T, 2.65, -1.05), Vector3.RIGHT, Vector2(0.3, 0.3), wall)
	_timber(b, Vector3(-1.55, FLOOR, -1.15), Vector3(-1.35, 2.55, -0.95), wood, true)          # its post
	# The rest of that floor came down (Ted, Nov 26, twice: first the slumped sheet "looks WAY too orderly",
	# then the tumbled boards "mostly floating impossibly"; "just remove most of them, and have a bunch of
	# broken planks underneath"). A couple of boards still hang from the girder, their feet down on the heap,
	# and under them a heap of broken planks on the floor: each one lies flat on the floor or on the ones it
	# lands across, nothing in the air.
	var heap := []   # [centre xz, half length, layer] of the planks lying in the heap so far
	var lay := func(at: Vector2, len: float, yaw: float, col: Color, w2 := 0.19) -> void:
		var layer := 0
		for q in heap:
			if (q[0] as Vector2).distance_to(at) < q[1] + len * 0.5 + 0.12:
				layer = maxi(layer, int(q[2]) + 1)
		heap.append([at, len * 0.5, layer])
		var y := FLOOR + 0.0225 + 0.046 * layer + 0.0011 * (heap.size() % 5)
		b.box(TIMBER, Vector3(at.x, y, at.y), Vector3(w2, 0.045, len), col, false, Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)))
	for k in 16:
		var at := Vector2(rng.randf_range(-3.7, -1.9), rng.randf_range(-0.4, 1.9))
		var len := rng.randf_range(0.45, 1.5) if rng.randf() < 0.7 else rng.randf_range(1.6, 2.2)
		lay.call(at, len, rng.randf() * TAU, wood.lightened(rng.randf_range(-0.14, 0.06)), rng.randf_range(0.15, 0.22))
	# snapped ends and splinters scattered round the heap
	for k in 7:
		var at := Vector2(rng.randf_range(-4.0, -1.6), rng.randf_range(-0.6, 2.3))
		lay.call(at, rng.randf_range(0.15, 0.35), rng.randf() * TAU, wood.lightened(rng.randf_range(-0.05, 0.1)), rng.randf_range(0.03, 0.06))
	# two boards still hooked over the girder, sloping down onto the heap
	for hx in [-3.3, -2.55]:
		var hang_top := Vector3(hx, 2.75 + 0.0225, -1.02)
		var hang_foot := Vector3(hx + rng.randf_range(-0.25, 0.25), FLOOR + 0.12, 1.05 + rng.randf_range(-0.2, 0.2))
		var dir := (hang_foot - hang_top).normalized()
		var side := Vector3.UP.cross(dir).normalized()
		var bas := Basis(side, dir.cross(side), dir)
		b.box(TIMBER, (hang_top + hang_foot) * 0.5, Vector3(0.2, 0.045, hang_top.distance_to(hang_foot) + 0.12), wood.lightened(rng.randf_range(-0.1, 0.03)), false, bas)
	b.cbox(Vector3(-2.8, FLOOR + 0.1, 0.75), Vector3(2.0, 0.2, 2.5))   # (the heap: something to stand on)
	b.ab(TRIM, Vector3(-1.6, FLOOR, -1.2), Vector3(-1.3, FLOOR + 0.08, -0.9), wood.darkened(0.2), false)   # pad stone
	# A joist that came loose at one end: still in its pocket in the back wall (a dark hole round it, so it
	# goes INTO the wall instead of through it: Ted, Nov 26), the other end down on the floor.
	var j_top := Vector3(1.0, 2.6, -hd + T * 0.4)
	var j_foot := _on_floor(j_top, Vector3(1.0, 0.0, 0.9))
	_beam(b, j_top, j_foot, wood)
	var jd := (j_foot - j_top).normalized()
	var jy := j_top.y + jd.y * ((-hd + T) - j_top.z) / jd.z
	_pocket(b, Vector3(1.0, jy, -hd + T), Vector3.BACK, Vector2(0.3, 0.2 / absf(jd.z) + 0.1), wall)
	# A beam that fell and leans against the back wall, on solid wall between the window and the corner. Its
	# top edge rests exactly on the wall's face (Ted, Nov 26: first it stood off the wall, then it went into
	# it), and its foot's lowest corner on the floor.
	var l_top := Vector3(3.4, 2.35, -hd + T)
	var l_foot := Vector3(3.4, FLOOR + 0.1, -0.75)
	for it in 3:
		var dir := (l_top - l_foot).normalized()
		l_top.z = -hd + T + 0.1 * absf(dir.y) + 0.003
		l_foot = _on_floor(l_top, Vector3(l_foot.x, 0.0, l_foot.z))
	_beam(b, l_foot, l_top, wood)
	# and one lying across the floor, its far end propped up on a block of fallen masonry
	var prop_at := Vector3(1.35, 0.0, 2.15)
	b.box(STONE, prop_at + Vector3(0, 0.23, 0), Vector3(0.6, 0.46, 0.5), wall.darkened(0.1), true, Basis(Vector3.UP, 0.3))
	_beam(b, _on_floor(prop_at + Vector3(0, 0.56, 0), Vector3(-1.1, 0.0, 1.15)), prop_at + Vector3(0, 0.56, 0), wood)
	# rubble: small bits are only looks, big blocks are solid
	var spots := [Vector3(hw - 0.6, 0, 0.2), Vector3(hw + 0.8, 0, 0.4), Vector3(-hw + 0.9, 0, -hd + 0.9), Vector3(1.8, 0, hd + 0.8), Vector3(-3.5, 0, 2.2)]
	for sp in spots:
		for k in 9:
			var sz := Vector3(rng.randf_range(0.18, 0.45), rng.randf_range(0.12, 0.28), rng.randf_range(0.18, 0.45))
			var p: Vector3 = sp + Vector3(rng.randf_range(-0.9, 0.9), FLOOR * 0.5 + sz.y * 0.4, rng.randf_range(-0.9, 0.9))
			var bas := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
			b.box(STONE, p, sz, wall.darkened(rng.randf_range(0.0, 0.25)), false, bas)
		for k in 2:
			var sz := Vector3(rng.randf_range(0.55, 0.85), rng.randf_range(0.35, 0.55), rng.randf_range(0.45, 0.7))
			var p: Vector3 = sp + Vector3(rng.randf_range(-0.6, 0.6), sz.y * 0.45, rng.randf_range(-0.6, 0.6))
			b.box(STONE, p, sz, wall.darkened(0.1), true, Basis.from_euler(Vector3(0, rng.randf() * TAU, rng.randf_range(-0.15, 0.15))))
