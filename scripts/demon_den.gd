# The Demon Den (hollow_buildings.gd kind "den"), reworked to Ted's list of Nov 29 ("WICKED..."): the chapel's
# wicked twin. Two halves:
#
#   build(b, look)   the walk-in shell, drawn with HollowBuildings' own builder (so collision, the flicker check
#                    and the building's size work as for every other kind): cracked and stained basalt brick,
#                    a roof of charred claw-slates, a floor of black flags with glowing seams and a ritual circle,
#                    glazed and broken slit windows, and a box to bump into for every piece of furniture.
#   dress(root, look) everything too fine for boxes, as one extra mesh ("Dressing": a surface per material, all
#                    drawn by PARTS, one shader), a few flat pictures ("Decals": runes and blood) and the
#                    effects: the great horns and the horned skull they grow from, the maw of fangs in the
#                    doorway and its drool, the spine of forged spikes on the ridge and the eaves, the braziers,
#                    the altar and what hangs over it, the throne, the furnace and its crooked chimney, the pews,
#                    the charred beams with their chains and hooks.
#
# Colours in the shaders are written as seen and turned to linear once at the end (CLAUDE.md); the builder's
# vertex colours arrive linear, the dressing's as seen. No per-instance shader values anywhere: one cached
# material per look. Fire and smoke are map_fx.gd effects; nothing here runs per frame.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")

const T := 0.25       # wall thickness (as HollowBuildings.T)
const FLOOR := 0.15   # ground floor top
const W := 8.0
const D := 10.0
const H := 3.8        # eaves
const PITCH := 1.35
const RIDGE := 9.2    # H + W / 2 * PITCH
const OH := 0.4       # the roof's overhang
const RTH := 0.22     # ...and its thickness
const ROOF_TOP := 9.57   # the roof's top surface is at ROOF_TOP - PITCH * |x|
const SPINE_Y := 9.62    # the flat top of the iron spine along the ridge: the spikes stand on it

# The size the first den had (maps have it placed; Creative's footprint and the prop scatter read it).
const SIZE_LO := Vector3(-4.5767825, 0.0, -6.21)
const SIZE_HI := Vector3(4.5767825, 11.70075, 6.21)

# The builder's materials (HollowBuildings._mat sends 100 and up here).
const BRICK := 100
const ROOF := 101
const FLAGS := 102
const TRIM := 103
const GLASS := 104

const WALLS := ["#2e282c", "#35231f", "#232831", "#2e2b22"]
const ROOFS := ["#5c1f1b", "#2f2a30", "#3b2250", "#4d2c15"]

const ALTAR := Vector3(0.0, FLOOR, 0.6)
const FURNACE_Z := 0.6
const BRAZIERS := [Vector3(-2.3, 0.0, 5.9), Vector3(2.3, 0.0, 5.9)]
const BEAMS_Z := [-2.5, 0.6, 3.6]
const BEAM_Y := 3.62
const CHIMNEY_TOP := Vector3(-3.42, 8.3, FURNACE_Z)

const SHELL := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 on;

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
// broken-up cells: (distance to the nearest point, how far from the cell's edge, the cell's own number)
vec3 voro(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h21(i + g), h21(i + g + 17.3));
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = h21(i + g + 5.1);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(sqrt(d1), sqrt(d2) - sqrt(d1), id);
}
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 ba = b - a;
	float h = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0);
	return length(p - a - ba * h);
}

void vertex() {
	on = NORMAL;
}

void fragment() {
	vec3 seen = pow(COLOR.rgb, vec3(1.0 / 2.2));
	vec2 uv = UV;
	vec3 col = seen;
	vec3 emit = vec3(0.0);
	float rough = 0.9;
	float height = 0.0;
	if (detail) {
		float n = vn(uv * 1.7) * 0.6 + vn(uv * 6.0) * 0.4;
		if (mode == 0) {
			// basalt brick: courses of uneven bricks, no two joints in line, every brick its own shade (some
			// scorched red, some burnt glassy black, some damp), crumbled mortar, chipped corners, cracks
			// wandering across the wall, soot and something rust-red weeping down it
			float rh = 0.21;
			float yy = uv.y + 0.012 * sin(uv.x * 0.9 + uv.y * 0.4);
			float row = floor(yy / rh);
			float hr = h21(vec2(row, 9.1));
			float bl = mix(0.36, 0.6, hr);
			float x = uv.x / bl + hr * 7.3;
			float id0 = floor(x);
			float cell = (x - id0 < h21(vec2(id0, row)) * 0.34) ? id0 - 1.0 : id0;
			float left = cell + h21(vec2(cell, row)) * 0.34;
			float right = cell + 1.0 + h21(vec2(cell + 1.0, row)) * 0.34;
			float fy = fract(yy / rh);
			float e = min(min(x - left, right - x) * bl, min(fy, 1.0 - fy) * rh);
			vec2 bid = vec2(cell, row);
			float hb = h21(bid + 2.7);
			float hc = h21(bid + 11.3);
			float mw = 0.008 + 0.012 * vn(uv * 9.0);
			float mortar = 1.0 - smoothstep(mw, mw + 0.012, e);
			vec3 bc = seen * (0.5 + 0.45 * hb) * (0.8 + 0.34 * n);
			float glassy = 0.0;
			if (hc < 0.09) {
				bc = mix(bc, vec3(0.19, 0.075, 0.06) * (0.75 + 0.5 * n), 0.7);
			} else if (hc < 0.24) {
				bc *= 0.45;
				glassy = 1.0;
			} else if (hc < 0.31) {
				bc = mix(bc, vec3(0.11, 0.13, 0.1), 0.5);
			}
			float pit = smoothstep(0.6, 0.85, vn(uv * 160.0)) * smoothstep(0.4, 0.6, vn(uv * 9.0 + 3.0)) * (1.0 - glassy);
			bc *= 1.0 - 0.2 * pit;
			bc *= 0.78 + 0.22 * smoothstep(0.0, 0.05, e - mw);
			float chip = smoothstep(0.55, 0.75, vn(uv * 11.0 + hb * 20.0)) * (1.0 - smoothstep(0.02, 0.07, e));
			vec2 cw = uv + vec2(vn(uv * 2.3 + 4.0), vn(uv * 2.3 + 9.0)) * 0.5 + (vec2(vn(uv * 17.0), vn(uv * 17.0 + 30.0)) - 0.5) * 0.09 + (vec2(vn(uv * 53.0), vn(uv * 53.0 + 30.0)) - 0.5) * 0.03;
			float crack = (1.0 - smoothstep(0.004, 0.014, abs(vn(cw * 1.1) - 0.5))) * smoothstep(0.42, 0.62, vn(uv * 0.45 + 13.0));
			crack = max(crack, (1.0 - smoothstep(0.003, 0.009, abs(vn(cw * 2.7 + 31.0) - 0.5))) * smoothstep(0.5, 0.7, vn(uv * 0.8 + 3.0)) * 0.8);
			col = mix(bc, vec3(0.035, 0.03, 0.035), mortar * 0.92);
			col = mix(col, vec3(0.03, 0.025, 0.03), max(chip * 0.8, crack));
			float soot = smoothstep(0.45, 0.8, vn(vec2(uv.x * 2.6, uv.y * 0.22 + 2.0))) * (0.35 + 0.65 * smoothstep(1.2, 3.8, uv.y));
			col *= 1.0 - 0.6 * soot;
			float weep = smoothstep(0.66, 0.8, vn(vec2(uv.x * 1.9 + 40.0, uv.y * 0.16 + 7.0))) * (0.6 + 0.4 * vn(vec2(uv.x * 23.0, uv.y * 1.3)));
			col = mix(col, vec3(0.3, 0.05, 0.035) * (0.6 + 0.6 * n), weep * 0.55);
			float damp = 1.0 - smoothstep(0.1, 0.9 + 0.5 * vn(vec2(uv.x * 1.3, 5.0)), uv.y);
			col = mix(col, col * vec3(0.5, 0.62, 0.45), damp * 0.6);
			rough = mix(0.92, 0.42 + 0.1 * n, glassy * (1.0 - mortar));
			rough = mix(rough, 0.3, weep * 0.4);
			height = (1.0 - mortar) * (0.012 + 0.006 * hb) - crack * 0.01 - chip * 0.008 - pit * 0.002 + n * 0.003 * (1.0 - glassy * 0.7);
			// a dull glow deep in some of the cracks
			emit = vec3(1.0, 0.2, 0.05) * crack * smoothstep(0.6, 0.8, vn(uv * 0.3 + 21.0)) * (0.6 + 0.4 * sin(TIME * 1.3 + uv.x * 3.0)) * 0.3;
		} else if (mode == 1) {
			if (on.y < 0.3) {
				// underneath and at the cut ends: sooty boards
				float fy = fract(uv.y / 0.26);
				float gap = 1.0 - smoothstep(0.0, 0.06, min(fy, 1.0 - fy));
				float g = vn(vec2(uv.x * 1.5, uv.y * 30.0));
				col = vec3(0.1, 0.075, 0.06) * (0.55 + 0.6 * g) * (0.8 + 0.3 * h21(vec2(floor(uv.y / 0.26), 3.0)));
				col = mix(col, vec3(0.015), gap * 0.9);
				height = -gap * 0.006 + g * 0.002;
				rough = 0.95;
			} else {
				// claw slates: every slate comes to a point and lies over the two below it; charred in patches,
				// a few gone (the battens show), and something has run down from the ridge and dried
				// (Ted, Nov 29: "too well maintained... broken and fucked up ones mixed in": the courses wander,
				// one slate in five has its point snapped off, some hang crooked, some are cracked across, some
				// have lifted, and the missing ones come in patches)
				vec2 cs = vec2(0.46, 0.36);
				vec2 q = (uv + vec2(0.0, 0.05 * (vn(vec2(uv.x * 0.9, uv.y * 0.35 + 2.0)) - 0.5))) / cs;
				float row = floor(q.y);
				q.x += 0.5 * mod(row, 2.0) + 0.13 * (h21(vec2(row, 4.4)) - 0.5);
				vec2 id = floor(q);
				vec2 f = fract(q);
				float skew = (h21(id + 31.1) - 0.5) * 0.55 * step(0.6, h21(id + 41.3));
				float a = abs(f.x - 0.5 - skew * (1.0 - f.y)) * 2.0;
				float inside = f.y - (pow(a, 1.7) * 0.92 + 0.05 * a);
				if (h21(id + 21.7) < 0.2) {
					float cut = 0.22 + 0.4 * h21(id + 51.9) + (f.x - 0.5) * (h21(id + 61.3) - 0.5) * 1.5 + 0.07 * (vn(uv * 45.0) - 0.5);
					inside = min(inside, f.y - cut);
				}
				vec2 tid = id;
				float along = f.y;
				float keel = a;
				if (inside <= 0.0) {
					float q2 = uv.x / cs.x + 0.5 * mod(row - 1.0, 2.0) + 0.13 * (h21(vec2(row - 1.0, 4.4)) - 0.5);
					tid = vec2(floor(q2), row - 1.0);
					keel = abs(fract(q2) - 0.5) * 2.0;
					along = 1.0 + f.y;
				}
				float gone = step(h21(tid + 7.7), 0.05 + 0.24 * smoothstep(0.55, 0.8, vn(tid * 0.27 + 3.0)));
				float split = (1.0 - smoothstep(0.003, 0.011, abs(vn(uv * 3.3 + h21(tid + 71.0) * 9.0) - 0.5))) * step(0.72, h21(tid + 71.0));
				float lifted = step(0.86, h21(tid + 81.0));
				vec3 tc = seen * (0.42 + 0.5 * h21(tid + 1.9)) * (0.8 + 0.3 * n);
				float charred = smoothstep(0.35, 0.75, vn(uv * 0.55 + 8.0) * 0.7 + 0.3 * h21(tid + 3.3));
				tc = mix(tc, vec3(0.05, 0.045, 0.05), charred * 0.85);
				tc = mix(tc, seen * 1.2 + vec3(0.06, 0.0, 0.0), step(0.93, h21(tid + 5.5)) * 0.5);
				tc *= mix(1.1, 0.6, smoothstep(0.75, 1.25, along));
				tc *= 1.0 + 0.2 * (1.0 - smoothstep(0.0, 0.18, keel));
				float under = (1.0 - smoothstep(0.0, 0.1, -inside)) * step(inside, 0.0);
				tc *= 1.0 - 0.65 * under;
				tc *= 1.0 - 0.75 * split;
				tc *= 1.0 + 0.25 * lifted;
				float edge = (1.0 - smoothstep(0.0, 0.035, inside)) * step(0.0, inside);
				tc = mix(tc, tc * 1.5 + 0.03, edge * 0.5);
				float bat = 1.0 - smoothstep(0.02, 0.05, abs(fract(uv.y / 0.18) - 0.5) * 0.18);
				vec3 hole = mix(vec3(0.012), vec3(0.09, 0.06, 0.04), bat * 0.8);
				tc = mix(tc, hole, gone);
				float reach = 0.4 + 2.4 * pow(vn(vec2(uv.x * 2.2, 1.0)), 2.0);
				float run = smoothstep(9.45 - reach, 9.45, uv.y) * (0.45 + 0.55 * vn(vec2(uv.x * 17.0, uv.y * 0.8))) * (1.0 - gone);
				tc = mix(tc, vec3(0.32, 0.04, 0.03) * (0.7 + 0.5 * n), run * 0.8);
				col = tc;
				rough = mix(mix(0.85, 0.6, step(0.93, h21(tid + 5.5))), 0.4, run * 0.7);
				height = ((0.014 + 0.012 * lifted) * (1.0 - along * 0.5) + 0.003 * (1.0 - smoothstep(0.0, 0.25, keel)) - split * 0.006) * (1.0 - gone) - gone * 0.01;
				// (Ted, Nov 29: the roof is "missing something to add to the evil aura". What is under it shows: a dull
				// fire breathing in every gap where a slate is gone, and in the cracks of the split ones.)
				float breath = 0.55 + 0.45 * sin(TIME * 0.9 + h21(tid) * 6.28318) * sin(TIME * 0.37 + uv.x);
				emit = vec3(1.0, 0.17, 0.03) * (gone * (1.0 - bat * 0.85) * 0.75 + split * 0.55 * (1.0 - gone)) * breath;
			}
		} else if (mode == 2) {
			vec3 stone = vec3(0.045, 0.042, 0.055) + seen * 0.3;
			if (on.y > 0.5) {
				// black flags, broken to fit, and something burning under them: the seams glow, hottest round
				// the altar. Carved round it: two rings, a five-pointed star and a band of marks, wet and red.
				vec2 p = uv;
				vec3 v = voro(p / 0.8 + vec2(vn(p * 0.7) * 0.3));
				float seam = 1.0 - smoothstep(0.02, 0.07, v.y);
				float fn = vn(p * 3.0) * 0.6 + vn(p * 11.0) * 0.4;
				stone *= (0.7 + 0.6 * v.z) * (0.75 + 0.5 * fn);
				stone += vec3(0.02, 0.0, 0.035) * smoothstep(0.5, 0.9, vn(p * 1.3 + 30.0));
				float hair = (1.0 - smoothstep(0.003, 0.012, abs(vn(p * 2.1 + 50.0) - 0.5))) * smoothstep(0.5, 0.7, vn(p * 0.6 + 70.0));
				vec2 r = p - vec2(0.0, 0.6);
				float rr = length(r);
				float ang = atan(r.y, r.x);
				float heat = (0.22 + 0.78 * (1.0 - smoothstep(1.0, 5.0, rr))) * (0.3 + 0.7 * smoothstep(0.3, 0.7, vn(p * 0.5 + TIME * 0.05)));
				float pulse = 0.75 + 0.25 * sin(TIME * 1.1 + p.x * 1.3 + p.y * 0.9);
				col = mix(stone, vec3(0.02, 0.0, 0.0), seam);
				col *= 1.0 - hair * 0.6;
				float g = 1.0 - smoothstep(0.0, 0.045, v.y);
				emit = mix(vec3(0.9, 0.08, 0.02), vec3(1.0, 0.55, 0.12), pow(g, 3.0)) * g * heat * pulse * 1.5;
				float lines = min(abs(rr - 1.75), abs(rr - 2.05));
				for (int k = 0; k < 5; k++) {
					float a0 = 1.5708 + 6.28318 * float(k) / 5.0;
					float a1 = 1.5708 + 6.28318 * float(k + 2) / 5.0;
					lines = min(lines, seg(r, vec2(cos(a0), sin(a0)) * 1.75, vec2(cos(a1), sin(a1)) * 1.75));
				}
				float tk = ang * 30.0 / 6.28318;
				float tick = abs(fract(tk) - 0.5) * rr * 6.28318 / 30.0;
				float th = h21(vec2(floor(tk), 2.0));
				if (th > 0.4 && rr > 1.8 + 0.1 * step(0.7, th) && rr < 2.0) {
					lines = min(lines, tick);
				}
				float carve = 1.0 - smoothstep(0.012, 0.028, lines);
				col = mix(col, vec3(0.2, 0.0, 0.0), carve);
				emit = mix(emit, vec3(1.0, 0.07, 0.03) * (0.65 + 0.35 * sin(TIME * 0.8)) * 1.05, carve);
				// blood: spattered about the altar, pooled at its foot, and run off down a channel to a drain
				float sp = smoothstep(0.62, 0.7, vn(p * 5.0 + 90.0) * 0.7 + vn(p * 13.0) * 0.3) * (1.0 - smoothstep(0.9, 2.7, rr));
				float pool = 1.0 - smoothstep(0.85, 1.0, length((r - vec2(0.25, 0.45)) / vec2(1.25, 0.75)) + 0.25 * vn(vec2(ang * 1.9, 3.0)));
				float chan = 1.0 - smoothstep(0.035, 0.05, seg(p, vec2(0.0, 1.1), vec2(0.0, 2.75)) + 0.012 * vn(p * 9.0));
				float drain = length(p - vec2(0.0, 2.75));
				float blood = max(max(sp, pool), chan);
				col = mix(col, vec3(0.3, 0.015, 0.02) * (0.55 + 0.55 * fn), blood);
				rough = mix(0.32 + 0.3 * fn, 0.1, blood);
				emit *= 1.0 - blood;
				float hole = 1.0 - smoothstep(0.13, 0.15, drain);
				float grate = step(0.5, fract(p.x / 0.07)) * hole;
				col = mix(col, mix(vec3(0.01), vec3(0.09, 0.085, 0.09), grate), hole);
				emit *= 1.0 - hole;
				height = -seam * 0.012 - carve * 0.008 - hair * 0.004 + fn * 0.002 - hole * (1.0 - grate) * 0.02;
			} else {
				col = stone * (0.6 + 0.5 * n);
				rough = 0.6;
				height = n * 0.003;
			}
		} else if (mode == 3) {
			// dressed stone for the frames, the step and the pillars' feet: worn, pitted, chipped
			float pit = smoothstep(0.6, 0.85, vn(uv * 140.0)) * smoothstep(0.35, 0.6, vn(uv * 8.0 + 3.0));
			vec2 cw = uv + (vec2(vn(uv * 17.0), vn(uv * 17.0 + 30.0)) - 0.5) * 0.09 + (vec2(vn(uv * 53.0), vn(uv * 53.0 + 30.0)) - 0.5) * 0.03;
			float crack = (1.0 - smoothstep(0.004, 0.012, abs(vn(cw * 2.9 + 17.0) - 0.5))) * smoothstep(0.5, 0.7, vn(uv * 0.9 + 5.0));
			col = seen * (0.7 + 0.5 * n) * (1.0 - 0.2 * pit);
			col = mix(col, vec3(0.03), crack * 0.9);
			col = mix(col, vec3(0.22, 0.05, 0.04), smoothstep(0.74, 0.88, vn(vec2(uv.x * 2.4 + 3.0, uv.y * 0.3))) * 0.3);
			height = n * 0.004 - pit * 0.002 - crack * 0.008;
			rough = 0.85;
		} else if (mode == 4) {
			// blood-red glass in black lead, cracked
			vec3 v = voro(uv / 0.16 + 3.0);
			float lead = 1.0 - smoothstep(0.03, 0.09, v.y);
			vec3 jewel = v.z < 0.5 ? vec3(0.5, 0.02, 0.03) : (v.z < 0.8 ? vec3(0.22, 0.0, 0.02) : vec3(0.75, 0.18, 0.02));
			jewel *= 0.7 + 0.5 * vn(uv * 15.0);
			float crack = (1.0 - smoothstep(0.0, 0.012, voro(uv / 0.5 + 9.0).y)) * step(0.35, vn(uv * 2.0 + 5.0));
			col = mix(jewel, vec3(0.03, 0.03, 0.035), lead);
			col = mix(col, vec3(0.9, 0.8, 0.8), crack * (1.0 - lead) * 0.5);
			emit = jewel * (1.0 - lead) * 0.45;
			rough = mix(0.1, 0.7, lead);
		}
	} else if (mode == 4) {
		col = vec3(0.4, 0.02, 0.03);
		emit = col * 0.4;
	} else if (mode == 2) {
		col = vec3(0.07, 0.065, 0.08);   // (Low graphics: plain, but still its own dark colours)
		rough = 0.45;
	} else {
		col *= 0.72;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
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

static var _shaders := {}
static var _mats := {}
static var _cache := {}
static var _group := 0


# ---------------------------------------------------------------- materials

static func _shader(name: String, code: String) -> Shader:
	if not _shaders.has(name):
		var sh := Shader.new()
		sh.code = code
		_shaders[name] = sh
	return _shaders[name]


# The builder's surfaces (HollowBuildings._mat): BRICK and up.
static func shell_material(m: int, low: bool) -> ShaderMaterial:
	var key := "shell%d_%d" % [m, int(low)]
	if not _mats.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = _shader("shell", SHELL)
		sm.set_shader_parameter("mode", m - BRICK)
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


# ---------------------------------------------------------------- the shell

static func _op(u: float, w: float, bot: float, top: float, k := "arch") -> Dictionary:
	return {"u": u, "w": w, "b": bot, "t": top, "k": k}


# Everything players bump into, and the plain big surfaces. `b` is a HollowBuildings.Bld.
static func build(b, look: int) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var wall := Color(WALLS[look])
	var roof := Color(ROOFS[look])
	var trim := wall.darkened(0.25)
	var door := [_op(0.0, 2.4, FLOOR, 3.2)]
	# (two of the four slit windows are broken down to a low sill, to climb in by; the other two are glazed)
	var left := [_op(-2.5, 0.8, 1.5, 3.0), _op(2.5, 0.8, 0.75, 3.0)]
	var right := [_op(-2.5, 0.8, 0.75, 3.0), _op(2.5, 0.8, 1.5, 3.0)]
	b.wall(BRICK, 0, hd - T * 0.5, -hw, hw, 0.0, H, T, door, wall)
	b.wall(BRICK, 0, -hd + T * 0.5, -hw, hw, 0.0, H, T, [], wall)
	b.wall(BRICK, 1, hw - T * 0.5, -hd + T, hd - T, 0.0, H, T, right, wall)
	b.wall(BRICK, 1, -hw + T * 0.5, -hd + T, hd - T, 0.0, H, T, left, wall)
	_door_frame(b, hd - T * 0.5, door[0], trim)
	for side: float in [-1.0, 1.0]:
		var c: float = side * (hw - T * 0.5)
		for op: Dictionary in (left if side < 0.0 else right):
			if op["b"] < 1.0:
				_broken_window(b, c, op, trim)
			else:
				b.frames(1, c, side, T, [op], trim, null, TRIM)
				_glazing(b, c, op)
	# a plinth round the foot of the walls
	b.shell(BRICK, W + 0.14, D + 0.14, 0.0, 0.5, {"front": door, "left": left, "right": right}, wall.darkened(0.25), trim, null, false, T + 0.14, false)
	b.ab(FLAGS, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), wall)
	# the roof: HollowBuildings.gable_roof's two slabs, without its ridge cap (the iron spine sits there)
	var length := D + 2.0 * OH
	for sg: float in [-1.0, 1.0]:
		var e := Vector3(sg * (hw + OH), H - OH * PITCH, 0.0)
		var r := Vector3(0.0, RIDGE, 0.0)
		var dir := (r - e).normalized()
		var nrm := Vector3.BACK.cross(dir)
		if nrm.y < 0.0:
			nrm = -nrm
		var bas := Basis(Vector3.BACK, nrm, Vector3.BACK.cross(nrm))
		var ln := e.distance_to(r) + RTH * PITCH * 0.5
		var cc := (e + r) * 0.5 + nrm * RTH * 0.5 + dir * RTH * PITCH * 0.25
		b.box(ROOF, cc, Vector3(length - (0.008 if sg < 0.0 else 0.0), RTH, ln), roof, true, bas)
	for sz: float in [-1.0, 1.0]:
		b.gable(BRICK, true, sz * (hd - T), sz * hd, hw, H, RIDGE, wall)
	# four pillars to hide behind
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.6, 2.8]:
			if is_equal_approx(sx * 2.4, BROKEN_PILLAR.x) and is_equal_approx(z, BROKEN_PILLAR.z):
				# (the snapped one: a stump to hide behind or stand on, its top hanging, the piece between on the floor)
				b.cbox(Vector3(sx * 2.4, (FLOOR + PILLAR_STUMP + 0.3) * 0.5, z), Vector3(0.56, PILLAR_STUMP + 0.3 - FLOOR, 0.56))
				b.cbox(Vector3(sx * 2.4, (PILLAR_HANG + H - 0.3) * 0.5, z), Vector3(0.56, H - 0.3 - PILLAR_HANG, 0.56))
				b.cbox(PILLAR_DRUM + Vector3(0.0, 0.0, 0.0), Vector3(0.52, 0.53, 0.53), Basis(Vector3.UP, PILLAR_DRUM_TURN))
				continue
			b.cbox(Vector3(sx * 2.4, (FLOOR + H - 0.3) * 0.5, z), Vector3(0.56, H - 0.3 - FLOOR, 0.56))   # (dress() draws them)
	# the dais and the doorstep
	b.ab(FLAGS, Vector3(-hw + T, FLOOR, -hd + T), Vector3(hw - T, FLOOR + 0.18, -3.2), wall.lightened(0.1))
	b.ab(TRIM, Vector3(-1.5, 0.0, hd), Vector3(1.5, 0.1, hd + 0.55), trim)
	# ---- boxes to bump into for what dress() draws ----
	var ty := FLOOR + 0.18
	b.cbox(Vector3(0.0, ty + 0.265, -4.05), Vector3(1.2, 0.57, 0.8))            # the throne's seat
	b.cbox(Vector3(0.0, ty + 1.15, -4.585), Vector3(1.44, 2.3, 0.27))           # ...its back
	for sx: float in [-1.0, 1.0]:
		b.cbox(Vector3(sx * 0.73, ty + 0.455, -4.065), Vector3(0.24, 0.99, 0.73))   # ...and arms
	b.cbox(ALTAR + Vector3(0.0, 0.47, 0.0), Vector3(1.95, 0.94, 0.9))            # the altar
	b.cbox(Vector3(-3.375, FLOOR + 0.9, FURNACE_Z), Vector3(0.75, 1.8, 1.7))     # the furnace
	b.cbox(Vector3(-3.5, 3.2, FURNACE_Z), Vector3(0.5, 2.8, 0.8))                # ...its flue
	b.cbox(Vector3(-3.42, 6.5, FURNACE_Z), Vector3(0.7, 3.4, 0.7))               # ...and the chimney on the roof
	for bc: Vector3 in BRAZIERS:
		b.cbox(bc + Vector3(0.0, 0.98, 0.0), Vector3(0.7, 0.34, 0.7))
	for pw: Array in PEWS:
		var xf: Transform3D = pew_xf(pw)
		var half: float = pw[2] * 0.5
		b.cbox(xf * Vector3(0.0, 0.24, 0.0), Vector3(half * 2.0, 0.48, 0.5), xf.basis)
		b.cbox(xf * Vector3(0.0, 0.85, -0.25), Vector3(half * 2.0, 0.8, 0.08), xf.basis)
	b.cbox(MAIDEN + Vector3(0.0, 1.15, 0.0), Vector3(0.9, 2.3, 0.9), Basis(Vector3.UP, MAIDEN_TURN))   # the iron maiden
	b.marks["glow"] = Vector3(-1.7, 1.7, 0.7)   # (the red light: between the furnace and the altar)
	# the building is the size it always was
	b.lo = b.lo.min(SIZE_LO)
	b.hi = b.hi.max(SIZE_HI)


# The doorway's stone frame (as Bld.frames draws an arch), with two of its stones gone and one shoved out of
# line: the maw's gum has grown through there (dress() draws it).
static func _door_frame(b, c: float, op: Dictionary, trim: Color) -> void:
	var u: float = op["u"]
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var fw := 0.14
	var dep := T + 0.1
	b.wl(TRIM, 0, c, u - r - fw, u - r + 0.02, op["b"], spring, dep, trim, false)
	b.wl(TRIM, 0, c, u + r - 0.02, u + r + fw, op["b"], spring, dep, trim, false)
	var n := 9
	for i in n:
		if i == 2 or i == 6:
			continue
		var ang := PI * (i + 0.5) / n
		var p := Vector2(cos(ang), sin(ang)) * (r + fw * 0.5)
		var rot := ang - PI * 0.5
		var cc := Vector3(u + p.x, spring + p.y, c)
		if i == 5:
			cc += Vector3(0.02, 0.035, 0.03)
			rot += 0.13
		var sd := dep + 0.02 * (1 + i % 2)
		b.box(TRIM, cc, Vector3(PI * r / n * 1.02 + 0.03, fw + 0.04, sd), trim, false, Basis(Vector3(0, 0, 1), rot))


# [where (on the floor), turned (radians), how wide]: iron pews
const PEWS := [
	[Vector3(-2.72, FLOOR, 4.2), PI, 1.5],
	[Vector3(2.72, FLOOR, 4.2), PI, 1.5],
	[Vector3(3.4, FLOOR, 0.5), -PI * 0.5, 2.6],
]


static func pew_xf(pw: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, pw[1]), pw[0])


# Blood-red glass filling an arched slit (as the chapel's _glass_arch): solid.
static func _glazing(b, c: float, op: Dictionary) -> void:
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var u: float = op["u"]
	var glass := Color("#7a1418")
	b.box(GLASS, Vector3(c, (op["b"] - 0.02 + spring + 0.012) * 0.5, u), Vector3(0.03, spring + 0.012 - op["b"] + 0.02, 2.0 * r + 0.04), glass, true)
	var steps := 6
	for k in steps:
		var ya := spring + r * k / steps + 0.012
		var yb := spring + r * (k + 1) / steps + 0.012
		var ext := sqrt(maxf(0.0, r * r - pow(yb - spring, 2.0)))
		b.box(GLASS, Vector3(c, (ya + yb) * 0.5 + (0.01 if k == steps - 1 else 0.0), u), Vector3(0.03, yb - ya + (0.02 if k == steps - 1 else 0.0), 2.0 * ext + 0.04), glass, true)


# A slit window somebody (something) came through: shards of the glass left round the edge, and its stone
# frame broken: one jamb snapped off short, stones gone from the arch, one hanging, one on the ground.
static func _broken_window(b, c: float, op: Dictionary, trim: Color) -> void:
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var u: float = op["u"]
	var y0: float = op["b"]
	var out := signf(c)
	var nrm := Vector3(out, 0, 0)
	var u0 := u - r
	var u1 := u + r
	var fw := 0.14
	var dep := T + 0.1
	var cols := [Color("#7a1418"), Color("#3a0508"), Color("#a82a14"), Color("#1c0a0c")]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(u * 100.0) + int(out) * 31 + 7
	var edges := []
	for k in 5:
		edges.append([Vector3(c, y0 + 0.01, u - r + 2.0 * r * (k + 0.5) / 5.0), Vector3.UP])
	for s: float in [-1.0, 1.0]:
		for k in 4:
			edges.append([Vector3(c, y0 + 0.2 + (spring - y0 - 0.2) * k / 3.0, u + s * r - s * 0.01), Vector3(0, 0, -s)])
	for k in 5:
		var a := PI * (k + 0.5) / 5.0
		edges.append([Vector3(c, spring + sin(a) * (r - 0.01), u + cos(a) * (r - 0.01)), -Vector3(0, sin(a), cos(a))])
	for ei in edges.size():
		var e: Array = edges[ei]
		var lift := 0.003 + 0.0011 * ei   # (each shard a hair in front of the last: none share a plane)
		var base: Vector3 = e[0]
		var into: Vector3 = e[1]
		var along := into.cross(nrm).normalized()
		var wdt := rng.randf_range(0.06, 0.15)
		var ln := rng.randf_range(0.06, 0.2)
		var tip := base + into * ln + along * rng.randf_range(-0.05, 0.05)
		var col: Color = cols[rng.randi() % cols.size()]
		b.tri(GLASS, base - along * wdt * 0.5 + nrm * lift, base + along * wdt * 0.5 + nrm * lift, tip + nrm * lift, nrm, col)
		b.tri(GLASS, base + along * wdt * 0.5 - nrm * lift, base - along * wdt * 0.5 - nrm * lift, tip - nrm * lift, -nrm, col)
	# the frame: a whole jamb, a snapped one, and what is left of the arch
	var whole := 1.0 if u > 0.0 else -1.0
	if whole > 0.0:
		b.wl(TRIM, 1, c, u1 - 0.02, u1 + fw, y0, spring, dep, trim, false)
		b.wl(TRIM, 1, c, u0 - fw, u0 + 0.02, y0, y0 + (spring - y0) * 0.45, dep, trim, false)
		b.box(TRIM, Vector3(c + out * 0.02, y0 + (spring - y0) * 0.45 + 0.07, u0 - fw * 0.5 + 0.02), Vector3(dep * 0.8, 0.2, fw * 0.9), trim.darkened(0.1), false, Basis(Vector3(1, 0, 0), 0.5))
	else:
		b.wl(TRIM, 1, c, u0 - fw, u0 + 0.02, y0, spring, dep, trim, false)
		b.wl(TRIM, 1, c, u1 - 0.02, u1 + fw, y0, y0 + (spring - y0) * 0.45, dep, trim, false)
		b.box(TRIM, Vector3(c + out * 0.02, y0 + (spring - y0) * 0.45 + 0.07, u1 + fw * 0.5 - 0.02), Vector3(dep * 0.8, 0.2, fw * 0.9), trim.darkened(0.1), false, Basis(Vector3(1, 0, 0), -0.5))
	var n := 9
	for i in n:
		var k := i if whole > 0.0 else n - 1 - i   # (counted from the whole jamb's side)
		if k == 5 or k == 6 or k == 8:
			continue   # gone
		var ang := PI * (i + 0.5) / n
		var p := Vector2(cos(ang), sin(ang)) * (r + fw * 0.5)
		var rot := ang - PI * 0.5
		var cc := Vector3(c, spring + p.y, u + p.x)
		var sd := dep + 0.02 * (1 + i % 2)
		if k == 7:   # hanging loose
			cc += Vector3(out * 0.05, -0.05, 0.0)
			rot += 0.35 * whole
		b.box(TRIM, cc, Vector3(sd, fw + 0.04, PI * r / n * 1.02 + 0.03), trim, false, Basis(Vector3(1, 0, 0), -rot))
	# half the sill, and a stone lying where it fell
	b.wl(TRIM, 1, c + out * 0.06, (u - 0.05) if whole > 0.0 else (u0 - 0.08), (u1 + 0.08) if whole > 0.0 else (u + 0.05), y0 - 0.1, y0 + 0.012, dep + 0.08, trim, false)
	b.box(TRIM, Vector3(c + out * 0.47, 0.085, u - whole * 0.35), Vector3(0.2, 0.17, 0.3), trim.darkened(0.08), false, Basis(Vector3.UP, 0.6 * whole) * Basis(Vector3(1, 0, 0), 0.12))
	b.box(TRIM, Vector3(c + out * 0.38, 0.07, u + whole * 0.3), Vector3(0.16, 0.14, 0.2), trim.darkened(0.15), false, Basis(Vector3.UP, -0.9) * Basis(Vector3(0, 0, 1), 0.2))


# ---------------------------------------------------------------- the dressing's materials

# One shader for every surface of the dressing; `mode` picks the stuff. Vertex colour = the colour as seen
# (alpha below 1 on iron = glowing hot; red on coal = how hot the lump is).
const PARTS := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
uniform float rings = 0.0;
varying vec3 lp;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float hot = 1.0 - COLOR.a;
	vec3 emit = vec3(0.0);
	float glow = 0.0;
	float rough = 0.7;
	float metal = 0.0;
	float spec = 0.4;
	float height = 0.0;
	float g = n3(lp * 9.0);
	float g2 = n3(lp * 37.0);
	if (mode == 0) {
		// bone and teeth: growth lines, hairline cracks, stained brown where it grows from and in patches
		float u = UV.y;
		float fine = 0.5 + 0.5 * sin(u * 70.0 + g * 5.0);
		float crack = (1.0 - smoothstep(0.0, 0.02, abs(n3(lp * vec3(21.0, 9.0, 21.0)) - 0.5))) * smoothstep(0.55, 0.7, n3(lp * 5.0 + 3.0)) * 0.6;
		col *= (0.8 + 0.28 * g) * (0.92 + 0.08 * fine);
		col = mix(col, col * vec3(0.5, 0.33, 0.18), max(smoothstep(0.45, 0.0, u) * 0.8, smoothstep(0.55, 0.8, n3(lp * 3.3 + 7.0)) * 0.5));
		col *= 1.0 - crack * 0.6;
		rough = 0.42 + 0.2 * g2;
		spec = 0.5;
		height = fine * 0.0015 - crack * 0.004 + g2 * 0.0015;
	} else if (mode == 1) {
		// the great horns: ridged bone, dried blood in the grooves, charred and still smouldering where they
		// come out of the skull, burnt black and glossy at the tip
		float u = UV.y;
		float ring = 0.5 + 0.5 * cos(6.28318 * (u * rings + UV.x * 2.0));   // (a two-start thread: the horn is twisted)
		float ridge = pow(ring, 6.0);
		float groove = smoothstep(0.3, 0.0, ring);
		float fine = 0.5 + 0.5 * sin(u * 260.0 + g * 5.0);
		float ha = UV.x * 6.28318;
		float crack = (1.0 - smoothstep(0.0, 0.035, abs(n3(vec3(cos(ha) * 1.6, sin(ha) * 1.6, u * 7.0) + (g2 - 0.5) * 0.25) - 0.5))) * smoothstep(0.45, 0.6, n3(lp * 2.5 + 3.0));
		float rootw = 1.0 - smoothstep(0.06, 0.3, u + 0.08 * (g - 0.5));
		float tipw = smoothstep(0.62, 0.95, u + 0.06 * (g - 0.5));
		col *= 0.75 + 0.35 * g;
		col = mix(col, col * 1.25, ridge * 0.6);
		col *= (1.0 - groove * 0.3) * (0.85 + 0.15 * fine);
		col = mix(col, vec3(0.3, 0.07, 0.04), groove * 0.3 * (1.0 - tipw) * smoothstep(0.3, 0.7, g));
		col = mix(col, vec3(0.07, 0.035, 0.03) * (0.7 + 0.6 * g), rootw);
		col = mix(col, vec3(0.09, 0.012, 0.012), tipw);
		col *= 1.0 - crack * 0.7 * (0.2 + 0.8 * rootw);
		emit = vec3(1.0, 0.25, 0.04);
		glow = (crack * 1.6 + groove * 0.5) * rootw * (0.8 + 0.2 * sin(TIME * 2.3 + u * 9.0) * sin(TIME * 1.3 + 2.0));
		rough = mix(0.75, 0.28, max(tipw, ridge * 0.5));
		height = fine * 0.003 - groove * 0.012 - crack * 0.012 + g2 * 0.004;
	} else if (mode == 2) {
		// forged iron: hammer marks, rust in the hollows
		float ham = n3(lp * 26.0);
		float rust = smoothstep(0.5, 0.8, n3(lp * 13.0 + 11.0) * 0.55 + 0.45 * g2);
		col *= 0.7 + 0.5 * ham;
		col = mix(col, vec3(0.2, 0.1, 0.06) * (0.6 + 0.6 * g2), rust * 0.35);
		metal = mix(0.75, 0.1, rust);
		rough = mix(0.38, 0.9, rust) + 0.1 * ham;
		height = ham * 0.004 + g2 * 0.0015 - rust * 0.001;
		emit = mix(vec3(0.9, 0.1, 0.02), vec3(1.0, 0.6, 0.15), hot);
		glow = hot * (1.6 + 0.3 * sin(TIME * 2.0 + lp.y * 7.0));
	} else if (mode == 3) {
		// rough basalt
		float pit = smoothstep(0.6, 0.85, n3(lp * 120.0)) * smoothstep(0.4, 0.6, g);
		float crack = (1.0 - smoothstep(0.0, 0.03, abs(n3(lp * 4.0 + 5.0 + (g2 - 0.5) * 0.35 + (g - 0.5) * 0.5) - 0.5))) * smoothstep(0.5, 0.65, n3(lp * 1.7));
		col *= (0.65 + 0.6 * g) * (1.0 - 0.2 * pit);
		col *= 1.0 - crack * 0.7;
		rough = 0.88;
		height = g * 0.006 + g2 * 0.003 - pit * 0.003 - crack * 0.01;
	} else if (mode == 4) {
		// obsidian: black glass, a vein of something alive in it
		float vein = (1.0 - smoothstep(0.0, 0.014, abs(n3(lp * 3.2 + 9.0 + (g2 - 0.5) * 0.2 + (g - 0.5) * 0.4) - 0.5))) * smoothstep(0.45, 0.65, n3(lp * 1.4 + 4.0));
		col *= 0.6 + 0.6 * n3(lp * 2.0);
		col += vec3(0.03, 0.0, 0.05) * g;
		col = mix(col, vec3(0.25, 0.0, 0.03), vein);
		emit = vec3(0.9, 0.06, 0.1);
		glow = vein * (0.55 + 0.45 * sin(TIME * 0.9 + lp.y * 3.0)) * 0.6;
		rough = 0.12 + 0.12 * g2;
		spec = 0.7;
		height = sin(n3(lp * 6.0) * 30.0) * 0.0015;
	} else if (mode == 5) {
		// coals: a dark crust, white-hot in the cracks, breathing
		float cr = n3(lp * 30.0) * 0.65 + n3(lp * 70.0) * 0.35;
		float breath = 0.75 + 0.25 * sin(TIME * 1.7 + lp.x * 9.0 + lp.z * 7.0) * sin(TIME * 0.9 + lp.y * 11.0);
		float heat = smoothstep(0.62, 0.3, cr) * breath * col.r;
		col = vec3(0.05, 0.04, 0.04) * (0.5 + cr);
		emit = mix(vec3(0.75, 0.05, 0.0), mix(vec3(1.0, 0.45, 0.05), vec3(1.0, 0.92, 0.7), smoothstep(0.7, 1.0, heat)), smoothstep(0.15, 0.7, heat));
		glow = heat * 3.2;
		rough = 0.95;
		height = cr * 0.006;
	} else if (mode == 6) {
		// wet: blood, gums
		float clot = n3(lp * 14.0);
		col *= 0.6 + 0.6 * clot;
		rough = 0.1 + 0.15 * clot;
		spec = 0.7;
		height = clot * 0.003 + g2 * 0.001;
	} else if (mode == 7) {
		// old leather: creased, cracked, worn pale on the high spots
		float crease = (1.0 - smoothstep(0.0, 0.05, abs(n3(lp * 13.0 + (g2 - 0.5) * 0.8) - 0.5))) * smoothstep(0.4, 0.6, n3(lp * 7.0 + 2.0));
		float crk = (1.0 - smoothstep(0.0, 0.05, abs(n3(lp * 41.0 + 2.0) - 0.5))) * smoothstep(0.35, 0.6, g);
		col *= 0.7 + 0.45 * g;
		col = mix(col, col * 1.6 + 0.04, smoothstep(0.6, 0.85, n3(lp * 5.0)) * 0.4);
		col *= 1.0 - crease * 0.5 - crk * 0.25;
		rough = 0.5 + 0.2 * g2;
		height = -crease * 0.004 - crk * 0.0015 + g2 * 0.001;
	} else if (mode == 8) {
		// charred timber (UV.x runs along it, in metres; UV.y counts its faces): burnt to alligator scale,
		// ash on the high spots, embers alive deep in the splits, and the marks of claws
		vec2 w = UV;
		float sc = n3(vec3(w.x * 5.0, w.y * 22.0, 3.0)) * 0.6 + n3(vec3(w.x * 13.0, w.y * 50.0, 9.0)) * 0.4;
		float split = 1.0 - smoothstep(0.0, 0.07, abs(sc - 0.5));
		float grain = n3(vec3(w.x * 2.0, w.y * 90.0, 1.0));
		float burnt = smoothstep(0.3, 0.6, n3(vec3(w.x * 0.9, w.y * 3.0, 5.0)) + 0.25) * COLOR.a;   // (alpha 0: raw timber, never in the fire)
		vec3 wood = col * (0.6 + 0.6 * grain);
		vec3 chr = vec3(0.035, 0.03, 0.028) + vec3(0.11, 0.105, 0.1) * smoothstep(0.55, 0.9, sc) * g2;
		col = mix(wood, chr, burnt);
		col *= 1.0 - split * 0.75;
		float cx = w.x * 0.55;
		vec2 cq = vec2((fract(cx) - 0.5) / 0.55, fract(w.y) - 0.5);
		float chh = h3(vec3(floor(cx), floor(w.y), 4.0));
		float gouge = 0.0;
		if (chh > 0.45) {
			for (int i = 0; i < 3; i++) {
				float off = (float(i) - 1.0) * 0.055 + (chh - 0.72) * 1.1;
				float wd = 0.016 * (1.0 - 4.0 * cq.y * cq.y) * (i == 1 ? 1.0 : 0.8);
				gouge = max(gouge, (1.0 - smoothstep(wd * 0.5, wd, abs(cq.x - off - 0.3 * cq.y))) * step(0.001, wd));
			}
		}
		col = mix(col, vec3(0.5, 0.35, 0.2) * (0.55 + 0.5 * grain), gouge);
		emit = vec3(1.0, 0.3, 0.05);
		glow = (1.0 - smoothstep(0.0, 0.02, abs(sc - 0.5))) * smoothstep(0.72, 0.86, n3(vec3(w.x * 1.3, w.y * 2.0, 8.0))) * burnt * (1.0 - gouge) * (0.6 + 0.4 * sin(TIME * 1.9 + w.x * 5.0)) * 0.6;
		rough = 0.9;
		height = -split * 0.008 - gouge * 0.012 + sc * 0.004 * burnt + grain * 0.002;
	} else if (mode == 10) {
		// teeth (Ted, Nov 29: "most have rings, and really, none should"): smooth enamel, yellowed toward the
		// gum, the faintest grooves running the tooth's length, a stain here and there. No growth lines.
		float u = UV.y;
		float groove = 0.5 + 0.5 * sin(UV.x * 6.28318 * 3.0 + g * 2.0);
		col *= 0.92 + 0.1 * g;
		col = mix(col, col * vec3(0.74, 0.56, 0.3), smoothstep(0.45, 0.0, u) * 0.7);
		col = mix(col, col * vec3(0.62, 0.48, 0.32), smoothstep(0.62, 0.86, n3(lp * 4.0 + 7.0)) * 0.3);
		rough = 0.2 + 0.1 * g2;
		spec = 0.65;
		height = groove * 0.0006;
	} else if (mode == 11) {
		// The four pillars (Ted, Nov 29: "I honestly hardly notice" them): pale ashen stone in drums, fluted,
		// soot at the head, old blood at the foot, and fire alive in the cracks: brightest low down, breathing.
		vec2 pc = vec2(lp.x > 0.0 ? 2.4 : -2.4, lp.z > 0.6 ? 2.8 : -1.6);
		float ang = atan(lp.z - pc.y, lp.x - pc.x);
		float hgt = clamp((lp.y - 0.15) / 3.35, 0.0, 1.0);
		float groove = smoothstep(0.55, 0.95, 0.5 + 0.5 * cos(ang * 16.0)) * smoothstep(0.32, 0.5, lp.y - 0.15) * (1.0 - smoothstep(2.85, 3.0, lp.y - 0.15));
		float drum = 1.0 - smoothstep(0.0, 0.012, abs(fract(lp.y * 1.9 + 0.35) - 0.5) - 0.485 + 0.012);
		float crack = (1.0 - smoothstep(0.0, 0.03, abs(n3(vec3(ang * 1.3, lp.y * 2.2, pc.x + pc.y) + (g - 0.5) * 0.5) - 0.5))) * smoothstep(0.35, 0.6, n3(lp * 1.3 + 2.0) + 0.35 * (1.0 - hgt));
		col *= 0.72 + 0.4 * g;
		col *= 1.0 - 0.3 * groove - 0.3 * drum;
		col = mix(col, col * vec3(0.3, 0.27, 0.26), smoothstep(0.7, 1.0, hgt + 0.2 * (g - 0.5)));
		col = mix(col, vec3(0.16, 0.02, 0.015), smoothstep(0.16, 0.0, hgt + 0.1 * (g2 - 0.5)) * 0.8);
		col *= 1.0 - crack * 0.8;
		float chip = smoothstep(0.6, 0.66, n3(lp * 3.3 + pc.x * 3.0)) * smoothstep(0.3, 0.7, g + 0.2);   // (knocked about: chunks out of its face)
		col *= 1.0 - 0.4 * chip;
		emit = mix(vec3(1.0, 0.16, 0.03), vec3(1.0, 0.55, 0.15), crack * crack);
		glow = crack * 1.5 * (0.45 + 0.55 * (1.0 - hgt)) * (0.72 + 0.28 * sin(TIME * 1.1 + lp.y * 2.0 + pc.x));
		rough = 0.8;
		height = g * 0.004 + g2 * 0.002 - groove * 0.01 * (1.0 - chip) - drum * 0.008 - crack * 0.01 - chip * 0.014;
	} else if (mode == 12) {
		// gum (Ted, Nov 29: "too shiny - they almost look rubbery"): raw flesh, not wet rubber. Mottled, pitted,
		// veined dark, only a dull damp sheen on the swellings.
		float mott = n3(lp * 11.0);
		float pore = smoothstep(0.55, 0.8, n3(lp * 90.0));
		float veinl = (1.0 - smoothstep(0.0, 0.05, abs(n3(lp * 7.0 + 4.0 + (g2 - 0.5) * 0.6) - 0.5))) * smoothstep(0.4, 0.6, n3(lp * 2.3));
		col *= 0.62 + 0.55 * mott;
		col = mix(col, col * vec3(0.5, 0.3, 0.45), veinl * 0.7);
		col = mix(col, col * vec3(1.25, 0.9, 0.8), smoothstep(0.6, 0.85, n3(lp * 4.0 + 9.0)) * 0.35);
		col *= 1.0 - pore * 0.25;
		rough = 0.58 + 0.25 * g2 - 0.12 * mott;
		spec = 0.3;
		height = mott * 0.004 - pore * 0.002 - veinl * 0.002 + g2 * 0.0015;
	} else if (mode == 13) {
		// blood long dried: a dark brown-red crust, cracked, matt, thicker and blacker where it pooled
		float crust = n3(lp * 60.0) * 0.6 + n3(lp * 140.0) * 0.4;
		float crk = 1.0 - smoothstep(0.0, 0.06, abs(n3(lp * 45.0 + 3.0) - 0.5));
		col = col * vec3(0.5, 0.75, 0.6) * (0.5 + 0.6 * crust);
		col *= 1.0 - crk * 0.55;
		rough = 0.78 + 0.15 * crust;
		spec = 0.25;
		height = crust * 0.002 - crk * 0.003;
	} else {
		// soot: the black inside of a firebox
		col = vec3(0.014, 0.012, 0.012) * (0.6 + 0.8 * g);
		rough = 1.0;
		spec = 0.0;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(emit, vec3(2.2)) * glow;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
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
const PART_MODES := {"bone": 0, "horn": 1, "iron": 2, "stone": 3, "obsidian": 4, "coal": 5, "wet": 6, "leather": 7, "wood": 8, "soot": 9, "tooth": 10, "pillar": 11, "gum": 12, "dried": 13}

# Flat pictures laid a few millimetres off a wall or the floor. mode 0: a panel of runes (vertex colour: red =
# which panel, green * 16 = runes across, blue * 16 = rows, alpha = the share of its height the runes take: the
# rest is for what runs down from them). mode 1: blood, flung.
const DECAL := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;   // (they take shadows: the sun used to light the floor's blood through the roof)
uniform int mode = 0;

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
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 ba = b - a;
	float h = clamp(dot(p - a, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
	return length(p - a - ba * h);
}
// A run of thick blood down a wall. m = metres: across from its line, down from where it welled out; L = how far
// it got. It starts in a small ragged blot (no straight edge), runs thin and a little crooked, clots here and
// there, and swells into the fat bead it dried in. Returns how much of it is there; `thick` is how deep it lies.
float run_of(vec2 m, float L, float hd, out float thick) {
	thick = 0.0;
	if (m.y < -0.04 || m.y > L + 0.002 || abs(m.x) > 0.09) {
		return 0.0;
	}
	float w0 = 0.007 + 0.005 * hd;
	float rb = w0 * (1.7 + 0.9 * fract(hd * 7.3));
	float cx = (0.007 * sin(m.y * 21.0 + hd * 9.0) + 0.018 * (vn(vec2(m.y * 5.0, hd * 7.0)) - 0.5)) * smoothstep(0.0, 0.12, m.y);
	float x = m.x - cx;
	float clot = smoothstep(0.6, 0.85, vn(vec2(hd * 30.0, m.y * 16.0)));
	float w = w0 * (0.8 + 0.4 * vn(vec2(m.y * 30.0, hd * 3.0))) * (1.0 + 0.7 * clot);
	w = mix(w, rb, smoothstep(L - rb * 5.0, L - rb, m.y));
	float yb = m.y - (L - rb);
	if (yb > 0.0) {
		w = sqrt(max(rb * rb - yb * yb, 0.0));
	}
	float blot = (0.014 + 0.012 * hd) * (0.7 + 0.6 * vn(vec2(atan(m.y, m.x) * 1.6, hd * 11.0)));
	float dhead = length(vec2(m.x, m.y * 0.85));
	float inb = 1.0 - smoothstep(blot * 0.8, blot, dhead);
	float dd = abs(x) / max(w, 0.0004);
	float tr = (1.0 - smoothstep(0.75, 1.0, dd)) * step(0.0, m.y) * step(m.y, L);
	thick = max(sqrt(max(1.0 - dd * dd, 0.0)) * tr * (0.55 + 0.45 * smoothstep(L - rb * 4.0, L, m.y) + 0.3 * clot),
			inb * 0.6 * sqrt(max(1.0 - pow(dhead / blot, 2.0), 0.0)));
	return max(tr, inb);
}
// ...and its colour, long dried: brown-black where it lay thin, a dark red only where it ran thick, crazed with
// cracks, flaked off the wall in places (that cuts `drip`). Gives its height, for the light, and its roughness.
vec3 run_col(vec2 m, float L, float hd, float body, inout float drip, out float hgt, out float rgh) {
	float t = m.y / max(L, 0.001);
	float clot = smoothstep(0.6, 0.85, vn(vec2(hd * 30.0, m.y * 16.0)));
	vec2 cq = m * vec2(75.0, 40.0) + hd * 13.0;
	float crust = vn(cq) * 0.6 + vn(cq * 2.3 + 5.0) * 0.4;
	float crk = (1.0 - smoothstep(0.0, 0.09, abs(vn(cq * 0.8 + 9.0) - 0.5))) * smoothstep(0.2, 0.6, body);
	float flake = smoothstep(0.7, 0.8, vn(cq * 0.45 + hd * 20.0)) * (1.0 - clot) * smoothstep(0.2, 0.5, t) * (1.0 - smoothstep(0.8, 0.9, t));
	vec3 bc = mix(vec3(0.04, 0.005, 0.004), vec3(0.21, 0.014, 0.011), smoothstep(0.25, 0.95, body));
	bc *= 0.6 + 0.6 * crust;
	bc = mix(bc, vec3(0.07, 0.004, 0.004), clot * 0.6);
	bc *= 1.0 - crk * 0.6;
	drip *= 1.0 - flake * 0.85;
	hgt = drip * (body * (0.003 + 0.003 * clot) + crust * 0.0015 - crk * 0.002);
	rgh = 0.82 - 0.3 * clot;
	return bc;
}
vec2 knot(vec2 id, float i, float seed) {
	return vec2((0.22 + 0.28 * floor(h21(id + i * 7.1 + seed) * 3.0)) * 0.75, 0.14 + 0.24 * floor(h21(id + i * 3.3 + seed + 40.0) * 4.0));
}

void fragment() {
	vec2 uv = UV;
	float seed = floor(COLOR.r * 255.0 + 0.5);
	vec3 col = vec3(0.0);
	vec3 emit = vec3(0.0);
	float glow = 0.0;
	float a = 0.0;
	float rough = 0.3;
	float self = 0.0;
	float height = 0.0;
	if (mode == 0) {
		float across = floor(COLOR.g * 16.0 + 0.5);
		float rows = floor(COLOR.b * 16.0 + 0.5);
		float gh = COLOR.a;
		if (uv.y < gh) {
			// a rune: five strokes from one knot of a 3 x 4 lattice to the next, each rune its own
			vec2 q = vec2(uv.x * across, uv.y / gh * rows);
			vec2 id = floor(q) + seed;
			vec2 f = fract(q) * vec2(0.75, 1.0);
			float d = 9.0;
			vec2 prev = knot(id, 0.0, seed);
			for (int i = 1; i < 6; i++) {
				vec2 nx = knot(id, float(i), seed);
				d = min(d, seg(f, prev, nx));
				prev = nx;
			}
			float hh = h21(id + 9.9);
			if (hh > 0.6) {
				d = min(d, abs(length(f - vec2(0.375, 0.5)) - 0.2));
			}
			// (Ted, Nov 29: "too uniform and clean". Cut by hand now: the strokes ragged and of uneven width,
			// worn away in patches, and no two burning alike. One in seven is dead (a dark scar), the rest
			// run from a sullen red that barely shows to white-orange, and the fire in each is grainy.)
			d += (vn(q * 23.0 + seed) - 0.5) * 0.016;
			float wide = 0.75 + 0.6 * vn(q * 5.0 + seed + 13.0);
			float core = 1.0 - smoothstep(0.02 * wide, 0.045 * wide, d);
			float wear = smoothstep(0.22, 0.6, vn(q * 6.0 + seed * 3.1));
			float alive = step(hh, 0.86);
			float lvl = alive * mix(0.1, 1.0, pow(h21(id + 4.4), 1.7)) * mix(0.3, 1.0, wear);
			float grain = 0.6 + 0.8 * vn(q * 46.0 + seed);
			float halo = exp(-d * 11.0) * 0.55 * lvl;
			float pulse = 0.7 + 0.3 * sin(TIME * (0.6 + hh) + hh * 40.0);
			col = mix(vec3(0.015, 0.0, 0.0), vec3(0.5, 0.03, 0.02), core * lvl) * grain;
			emit = mix(vec3(1.0, 0.07, 0.02), vec3(1.0, 0.6, 0.25), core * core * lvl);
			glow = (core * 1.7 * grain + halo) * pulse * lvl;
			a = max(core * mix(0.85, 1.0, lvl), halo * 0.9);
		}
		// what runs down from some of them
		// (Ted, Nov 29, third look: "nothing natural looking about any of them, they all start with a straight
		// edge horizontal line, more-or-less, and then what looks like stretched out taffy underneath". They all
		// began on one line, at their full width. Each now wells out of its rune at a height of its own: run_of.)
		float cx = floor(uv.x * across);
		float cellw = UV2.x / across;
		for (int r = 0; r < 3; r++) {
			if (float(r) >= rows) {
				break;
			}
			for (int j = 0; j < 2; j++) {
				vec2 did = vec2(cx, float(r)) + seed + 70.0 + float(j) * 17.0;
				float hd = h21(did);
				if (hd > (j == 0 ? 0.42 : 0.72)) {
					float y0 = gh * (float(r) + 0.38 + 0.44 * h21(did + 5.0)) / rows;
					float y1 = min(y0 + (0.12 + 0.88 * h21(did + 2.0)) * (1.02 - gh) + gh * 0.3 / rows, 0.985);
					float len = (y1 - y0) * UV2.y;
					vec2 m = vec2((uv.x * across - (cx + 0.22 + 0.56 * h21(did + 1.0))) * cellw, (uv.y - y0) * UV2.y);
					float body;
					float drip = run_of(m, len, hd, body);
					if (drip > 0.0) {
						float hgt;
						float rgh;
						vec3 bc = run_col(m, len, hd, body, drip, hgt, rgh);
						col = mix(col, bc, drip);
						glow *= 1.0 - drip;
						self = max(self, drip * body);
						height = max(height, hgt);
						a = max(a, drip * 0.97);
						rough = mix(rough, rgh, drip);
					}
				}
			}
		}
	} else {
		vec2 p = uv * 2.0 - 1.0;
		// (a tall one is on a wall: the splash is in its top, and below it what ran down from it)
		bool tall = UV2.y > UV2.x * 1.2;
		if (tall) {
			p.y = (uv.y * UV2.y - UV2.x * 0.5) / (UV2.x * 0.5);
		}
		float r = length(p);
		vec2 dir = p / max(r, 0.001);
		float pool = 1.0 - smoothstep(0.0, 0.06, r - (0.26 + 0.2 * vn(dir * 1.7 + seed)));
		float rays = pow(vn(dir * 5.0 + seed + 20.0), 3.0);
		float drops = smoothstep(0.66, 0.72, vn(p * 6.0 + seed) * 0.6 + vn(p * 15.0 + seed) * 0.4 + rays * 0.3 * (1.0 - r));
		drops *= 1.0 - smoothstep(0.5, 0.95, r);
		a = max(pool, drops) * 0.96;
		// old blood: nearly black where it dried thin and at its rim (the ring a pool leaves), a dull dark red
		// only in the middle where it lay deep and is still tacky; crazed all over
		float deep = 1.0 - smoothstep(0.0, 0.22, r - (0.1 + 0.16 * vn(dir * 1.7 + seed)));
		float rim = pool * (1.0 - smoothstep(0.0, 0.05, abs(r - (0.26 + 0.2 * vn(dir * 1.7 + seed))) - 0.012));
		float crust = vn(p * 21.0 + seed) * 0.6 + vn(p * 47.0 + seed) * 0.4;
		float crk = (1.0 - smoothstep(0.0, 0.08, abs(vn(p * 13.0 + seed + 3.0) - 0.5))) * pool;
		col = mix(vec3(0.05, 0.006, 0.005), vec3(0.2, 0.012, 0.012), deep * pool) * (0.55 + 0.7 * crust);
		col = mix(col, vec3(0.025, 0.003, 0.003), rim * 0.7);
		col *= 1.0 - crk * 0.55;
		rough = mix(0.88, 0.42, deep * pool * (1.0 - crk));
		height = pool * (deep * 0.002 + rim * 0.002 - crk * 0.002) + crust * 0.001 * a;
		if (tall) {
			float hwm = UV2.x * 0.5;
			for (int j = 0; j < 5; j++) {
				float hd = h21(vec2(seed + 3.0, float(j) * 3.7 + 1.0));
				float xs = (hd - 0.5) * 0.62;
				float ys = 0.14 + 0.2 * h21(vec2(seed, float(j) + 9.0)) - abs(xs) * 0.3;
				float len = 0.18 + 0.8 * h21(vec2(float(j), seed + 5.0));
				vec2 m = vec2((p.x - xs) * hwm, (p.y - ys) * hwm);
				float body;
				float drip = run_of(m, len, hd, body);
				if (drip > 0.0) {
					float hgt;
					float rgh;
					vec3 bc = run_col(m, len, hd, body, drip, hgt, rgh);
					col = mix(col, bc, drip);
					height = max(height, hgt);
					a = max(a, drip * 0.97);
					rough = mix(rough, rgh, drip);
				}
			}
		}
	}
	ALBEDO = pow(col, vec3(2.2));
	// (the runs of blood carry a little light of their own, or they are black in a room this dark)
	EMISSION = pow(emit, vec3(2.2)) * glow + vec3(0.012, 0.0, 0.0003) * self;
	ALPHA = a;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	if (height != 0.0) {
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

# The maw's drool: for each dripping fang a strand that stretches from its tip, a drop that lets go and falls,
# and a splat where it lands, all three quads moved from the clock here (no script, no particles; looks only:
# it falls to the doorstep whoever is standing there). Every corner of a quad is at the fang's tip; UV says
# which corner, UV2.x which of the three it is, UV2.y where in its turn this fang starts, COLOR.r * 16 how
# many seconds a turn takes, COLOR.g * 8 how far the tip is above the step.
const DROOL := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, world_vertex_coords;
varying float fade;
varying float kind;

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

void vertex() {
	kind = UV2.x;
	float period = COLOR.r * 16.0;
	float drop = COLOR.g * 8.0;
	float clock = TIME + dot(MODEL_MATRIX[3].xyz, vec3(0.37, 0.11, 0.53));
	float secs = fract(clock / period + UV2.y) * period;
	float grow = period * 0.6;
	float full = 0.34;
	float after = secs - grow;
	vec3 anchor = VERTEX;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[3].xyz - anchor) + vec3(0.0001, 0.0, 0.0));
	float land = sqrt(max(drop - full, 0.0) / 4.9);
	if (kind < 0.5) {
		float len = 0.03 + (full - 0.03) * pow(clamp(secs / grow, 0.0, 1.0), 2.2);
		len = mix(len, 0.05, clamp(after / 0.22, 0.0, 1.0));
		VERTEX = anchor + right * (UV.x - 0.5) * 0.036 - up * UV.y * len;
		fade = 1.0;
	} else if (kind < 1.5) {
		float fall = full + 4.9 * after * after;
		float vis = step(0.0, after) * step(fall, drop);
		VERTEX = anchor - up * (min(fall, drop) + (UV.y - 0.5) * 0.07 * vis) + right * (UV.x - 0.5) * 0.036 * vis;
		fade = vis;
	} else {
		float since = after - land;
		float rest = max(period - grow - land, 0.2);
		float size = 0.035 + 0.065 * clamp(since / 0.12, 0.0, 1.0);
		float vis = step(0.0, since) * (1.0 - smoothstep(rest * 0.45, rest * 0.95, since));
		VERTEX = anchor - up * (drop - 0.012) + (vec3(1.0, 0.0, 0.0) * (UV.x - 0.5) + vec3(0.0, 0.0, 1.0) * (UV.y - 0.5)) * size * 2.0 * step(0.0, since);
		fade = vis;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = 0.0;
	if (kind < 0.5) {
		// a thread, thicker where it leaves the tooth, a bead at its end
		float w = 0.16 + 0.5 * pow(1.0 - UV.y, 4.0);
		float bead = UV.y > 0.78 ? 0.8 * sqrt(max(1.0 - pow((UV.y - 0.89) / 0.11, 2.0), 0.0)) : 0.0;
		w = max(w, bead);
		a = 1.0 - smoothstep(w * 0.6, w, abs(p.x));
	} else if (kind < 1.5) {
		a = 1.0 - smoothstep(0.7, 0.95, length(vec2(p.x / (0.9 - 0.55 * clamp(-p.y, 0.0, 1.0)), p.y)));
	} else {
		a = 1.0 - smoothstep(0.45, 0.7, length(p) + 0.3 * vn(p * 3.0 + 7.0));
		a = max(a, smoothstep(0.7, 0.75, vn(p * 7.0 + 3.0)) * (1.0 - smoothstep(0.6, 0.95, length(p))));
	}
	vec3 col = mix(vec3(0.66, 0.72, 0.5), vec3(0.95, 0.98, 0.88), smoothstep(0.35, 0.0, abs(p.x + 0.3)) * 0.7);
	ALBEDO = pow(col, vec3(2.2));
	ALPHA = a * fade * (kind > 1.5 ? 0.45 : 0.62);
}
"""


static func part_material(bucket: String, low: bool) -> ShaderMaterial:
	var key := "part_%s_%d" % [bucket, int(low)]
	if not _mats.has(key):
		var sm := ShaderMaterial.new()
		if bucket.begins_with("decal"):
			sm.shader = _shader("decal", DECAL)
			sm.set_shader_parameter("mode", 0 if bucket == "decal_rune" else 1)
		elif bucket == "drool":
			sm.shader = _shader("drool", DROOL)
		else:
			sm.shader = _shader("parts", PARTS)
			sm.set_shader_parameter("mode", PART_MODES.get(bucket, 3))
			sm.set_shader_parameter("detail", not low)
			sm.set_shader_parameter("rings", HORN_RINGS if bucket == "horn" else 0.0)
		_mats[key] = sm
	return _mats[key]


# ---------------------------------------------------------------- the kit

static func _st(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
		k[m] = st
	return k[m]


# What comes next is its own piece: a crisp edge against whatever went before.
static func _grp(st: SurfaceTool) -> void:
	_group += 1
	st.set_smooth_group(_group)


static func _flat(st: SurfaceTool) -> void:
	st.set_smooth_group(-1)


# A triangle facing `out` (Godot's front faces wind clockwise seen from the front).
static func _t(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, ua := Vector2(0, 0.6), ub := Vector2(0, 0.6), uc := Vector2(0, 0.6), cb := Color(-1, 0, 0), cc := Color(-1, 0, 0)) -> void:
	if cb.r < 0.0:
		cb = col
	if cc.r < 0.0:
		cc = col
	if (b - a).cross(c - a).dot(out) > 0.0:
		var p := b
		b = c
		c = p
		var u := ub
		ub = uc
		uc = u
		var q := cb
		cb = cc
		cc = q
	st.set_color(col)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)


static func _q(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	_t(st, a, b, c, col, out)
	_t(st, a, c, d, col, out)


# A block between two rectangles: c0 and its half size (x, z) at the foot, c1 and its half size at the top,
# turned by bas. Flat faces. With `wood` its UV runs along bas.y in metres (charred timber).
static func _block(st: SurfaceTool, c0: Vector3, s0: Vector2, c1: Vector3, s1: Vector2, col: Color, bas := Basis(), ends := true, wood := -1.0) -> void:
	var x := bas.x.normalized()
	var z := bas.z.normalized()
	var p := []
	for q: Array in [[c0, s0], [c1, s1]]:
		var c: Vector3 = q[0]
		var s: Vector2 = q[1]
		p.append_array([c - x * s.x - z * s.y, c + x * s.x - z * s.y, c + x * s.x + z * s.y, c - x * s.x + z * s.y])
	var mid := (c0 + c1) * 0.5
	_flat(st)
	for i in 4:
		var j := (i + 1) % 4
		var out: Vector3 = (p[i] + p[j] + p[i + 4] + p[j + 4]) * 0.25 - mid
		if wood >= 0.0:
			var l0 := wood
			var l1 := wood + c0.distance_to(c1)
			_t(st, p[i], p[j], p[j + 4], col, out, Vector2(l0, i), Vector2(l0, i + 1), Vector2(l1, i + 1))
			_t(st, p[i], p[j + 4], p[i + 4], col, out, Vector2(l0, i), Vector2(l1, i + 1), Vector2(l1, i))
		else:
			_q(st, p[i], p[j], p[j + 4], p[i + 4], col, out)
	if ends:
		_q(st, p[0], p[1], p[2], p[3], col.darkened(0.15), c0 - c1)
		_q(st, p[4], p[5], p[6], p[7], col.lightened(0.04), c1 - c0)


static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis()) -> void:
	var up := bas.y.normalized() * s.y * 0.5
	_block(st, c - up, Vector2(s.x, s.z) * 0.5, c + up, Vector2(s.x, s.z) * 0.5, col, bas)


# A point: a base of `sides` corners round c (half-axes ax and az) drawn up to a tip. Flat faces, no base.
static func _point(st: SurfaceTool, c: Vector3, ax: Vector3, az: Vector3, tip: Vector3, col: Color, sides := 4, tip_col := Color(-1, 0, 0)) -> void:
	if tip_col.r < 0.0:
		tip_col = col
	_flat(st)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := c + ax * cos(a0) + az * sin(a0)
		var p1 := c + ax * cos(a1) + az * sin(a1)
		_t(st, p0, p1, tip, col, (p0 + p1) * 0.5 - c, Vector2(0, 0.3), Vector2(0, 0.3), Vector2(0, 1), col, tip_col)


# A tube swept along a line of points, a radius at each. o: "sec" Callable(angle, u) -> radius factor; "col"
# Callable(u) -> Color; "twist" radians from end to end; "hard" each side flat across (a forged square bar);
# "squash" Vector2 (oval); "open" no end caps; "side" which way the section's angle 0 faces at the start;
# "wood" UV in metres along and sides round (charred timber) instead of (round, along) 0..1.
static func _sweep(st: SurfaceTool, pts: Array, radii: Array, sides: int, col: Color, o := {}) -> void:
	var n := pts.size()
	var sec: Callable = o.get("sec", Callable())
	var colf: Callable = o.get("col", Callable())
	var twist: float = o.get("twist", 0.0)
	var hard: bool = o.get("hard", false)
	var squash: Vector2 = o.get("squash", Vector2.ONE)
	var side: Vector3 = o.get("side", Vector3.RIGHT)
	var wood: bool = o.has("wood")
	var rings := []
	var cols := []
	var dist := [float(o.get("wood", 0.0))]
	var tg := Vector3.UP
	for i in n:
		var u := float(i) / (n - 1)
		tg = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = side - tg * side.dot(tg)
		if side.length() < 0.01:
			side = tg.cross(Vector3.FORWARD) if absf(tg.z) < 0.9 else tg.cross(Vector3.UP)
		side = side.normalized()
		var up := tg.cross(side)
		var ring := PackedVector3Array()
		for j in sides:
			var ph := TAU * j / sides
			var a := ph + twist * u
			var rad: float = radii[i]
			if sec.is_valid():
				rad *= float(sec.call(ph, u))
			ring.append(pts[i] + (side * cos(a) * squash.x + up * sin(a) * squash.y) * rad)
		rings.append(ring)
		cols.append(colf.call(u) if colf.is_valid() else col)
		if i > 0:
			dist.append(dist[i - 1] + pts[i].distance_to(pts[i - 1]))
	if not hard:
		_grp(st)
	for j in sides:
		if hard:
			_grp(st)
		var j1 := (j + 1) % sides
		for i in n - 1:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i][j1]
			var out: Vector3 = (a + c) * 0.5 - (pts[i] + pts[i + 1]) * 0.5
			var u0 := float(i) / (n - 1)
			var u1 := float(i + 1) / (n - 1)
			var ua := Vector2(float(j) / sides, u0)
			var ub := Vector2(float(j) / sides, u1)
			var uc := Vector2(float(j + 1) / sides, u1)
			var ud := Vector2(float(j + 1) / sides, u0)
			if wood:
				ua = Vector2(dist[i], j)
				ub = Vector2(dist[i + 1], j)
				uc = Vector2(dist[i + 1], j + 1)
				ud = Vector2(dist[i], j + 1)
			_t(st, a, b, c, cols[i], out, ua, ub, uc, cols[i + 1], cols[i + 1])
			_t(st, a, c, d, cols[i], out, ua, uc, ud, cols[i + 1], cols[i])
	if not o.get("open", false):
		_flat(st)
		for e: int in [0, n - 1]:
			if float(radii[e]) < 0.006:
				continue
			var away: Vector3 = (pts[0] - pts[1]) if e == 0 else (pts[n - 1] - pts[n - 2])
			for j in sides:
				_t(st, pts[e], rings[e][j], rings[e][(j + 1) % sides], cols[e], away, Vector2(0.5, float(e) / (n - 1)), Vector2(0.5, float(e) / (n - 1)), Vector2(0.5, float(e) / (n - 1)))


# Turned round bas.y from `at`: prof = [[radius, height], ...]; a third element true starts a crisp edge there.
static func _lathe(st: SurfaceTool, prof: Array, at: Vector3, n: int, col: Color, bas := Basis()) -> void:
	_grp(st)
	var x := bas.x.normalized()
	var y := bas.y.normalized()
	var z := bas.z.normalized()
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		if p0.size() > 2 and i > 0:
			_grp(st)
		var r0: float = p0[0]
		var r1: float = p1[0]
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var d0 := x * cos(a0) + z * sin(a0)
			var d1 := x * cos(a1) + z * sin(a1)
			var v00 := at + d0 * r0 + y * float(p0[1])
			var v01 := at + d1 * r0 + y * float(p0[1])
			var v10 := at + d0 * r1 + y * float(p1[1])
			var v11 := at + d1 * r1 + y * float(p1[1])
			var out := (d0 + d1) * (float(p1[1]) - float(p0[1])) - y * (r1 - r0) * 2.0
			if out.length() < 0.00001:
				continue
			if r0 < 0.00001:
				_t(st, v00, v10, v11, col, out)
			elif r1 < 0.00001:
				_t(st, v00, v10, v01, col, out)
			else:
				_q(st, v00, v10, v11, v01, col, out)


# A lump: an egg round c (r = half its size each way), turned by bas. o: "lat", "lon"; "lump" and "seed" make
# it knobbly; "def" Callable(direction) -> radius factor; "col" Callable(direction) -> Color.
static func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, o := {}, bas := Basis()) -> void:
	var lat: int = o.get("lat", 5)
	var lon: int = o.get("lon", 8)
	var lump: float = o.get("lump", 0.0)
	var seed: float = o.get("seed", 0.0)
	var def: Callable = o.get("def", Callable())
	var colf: Callable = o.get("col", Callable())
	var pts := []
	var cols := []
	for i in lat + 1:
		var t := PI * i / lat
		for j in lon:
			var a := TAU * j / lon
			var dir := Vector3(cos(a) * sin(t), cos(t), sin(a) * sin(t))
			var kk := 1.0 + lump * (sin(a * 3.0 + seed + t * 2.0) * 0.6 + sin(a * 5.0 - seed * 1.7 + t * 3.0) * 0.4) * sin(t)
			if def.is_valid():
				kk *= float(def.call(dir))
			pts.append(c + bas * (dir * r * kk))
			cols.append(colf.call(dir) if colf.is_valid() else col)
	_grp(st)
	var uv := Vector2(0.0, 0.6)
	for i in lat:
		for j in lon:
			var i00 := i * lon + j
			var i01 := i * lon + (j + 1) % lon
			var i10 := i00 + lon
			var i11 := i01 + lon
			var out: Vector3 = (pts[i00] + pts[i11]) * 0.5 - c
			if i > 0:
				_t(st, pts[i00], pts[i11], pts[i01], cols[i00], out, uv, uv, uv, cols[i11], cols[i01])
			if i < lat - 1:
				_t(st, pts[i00], pts[i10], pts[i11], cols[i00], out, uv, uv, uv, cols[i10], cols[i11])


# A ring of wire round c in the plane of u and v (unit vectors): radius R, wire r; `long` stretches it along u
# into a chain link.
static func _ring(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, big: float, r: float, col: Color, seg := 10, sides := 4, long := 0.0) -> void:
	var w := u.cross(v).normalized()
	var rings := []
	for k in seg:
		var a := TAU * k / seg
		var radial := u * cos(a) + v * sin(a)
		var p := c + radial * big + u * signf(cos(a)) * long * (1.0 if absf(cos(a)) > 0.01 else 0.0)
		var ring := []
		for j in sides:
			var b := TAU * j / sides
			ring.append(p + (radial * cos(b) + w * sin(b)) * r)
		rings.append([p, ring])
	_grp(st)
	for k in seg:
		var k1 := (k + 1) % seg
		var mid: Vector3 = (rings[k][0] + rings[k1][0]) * 0.5
		for j in sides:
			var j1 := (j + 1) % sides
			var a: Vector3 = rings[k][1][j]
			var cq: Vector3 = rings[k1][1][j1]
			_q(st, a, rings[k1][1][j], cq, rings[k][1][j1], col, (a + cq) * 0.5 - mid)


# A chain of links from a to b.
static func _chain(st: SurfaceTool, a: Vector3, b: Vector3, col: Color, pitch := 0.085, r := 0.011) -> void:
	var ln := a.distance_to(b)
	var n := maxi(1, roundi(ln / pitch))
	var d := (b - a) / ln
	var s1 := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	var s2 := d.cross(s1)
	var step := ln / n
	for i in n:
		_ring(st, a + d * step * (i + 0.5), d, s1 if i % 2 == 0 else s2, step * 0.3, r, col, 5, 3, step * 0.26)


# A bone from a to b, knuckled at both ends.
static func _bone(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var pts := []
	var radii := []
	for q: Array in [[0.0, 1.5], [0.05, 1.85], [0.13, 1.25], [0.3, 1.0], [0.7, 1.0], [0.87, 1.25], [0.95, 1.85], [1.0, 1.5]]:
		pts.append(a.lerp(b, q[0]))
		radii.append(r * float(q[1]))
	_sweep(st, pts, radii, 6, col)


# A skull, face toward xf's +z, about 0.2 * s across (its middle at xf's origin): one lump pushed into shape
# (the upper jaw jutting down and forward, hollow cheeks, a brow), slanted sockets, a row of teeth.
# `fine`: for a big one. `eyes`: coals burning in the sockets. `relief`: no back to it (it hangs on a wall).
const SKULL_RAD := Vector3(0.082, 0.1, 0.105)
const SKULL_MID := Vector3(0.0, 0.0, -0.01)
const SKULL_SOCKETS := [Vector3(0.4037, -0.1211, 0.9068), Vector3(-0.4037, -0.1211, 0.9068)]
const SKULL_NOSE := Vector3(0.0, -0.4226, 0.9063)   # (25 degrees below straight ahead: between the cheekbones)
const SKULL_JAW := Vector3(0.0, -0.7071, 0.7071)    # (the upper jaw, just under it)
const SKULL_CHEEKS := [Vector3(0.7396, -0.2876, 0.6085), Vector3(-0.7396, -0.2876, 0.6085)]
const SKULL_BROW := Vector3(0.0, 0.2496, 0.9684)


# How far out the skull's surface is along a direction (a share of SKULL_RAD).
static func _skull_k(d: Vector3, relief: bool) -> float:
	# (Ted, Nov 29: "these look pretty alien... no hole for the nose, and the teeth should begin just a little
	# under the nose-hole". The upper jaw used to jut down and forward a third of the skull's size: a snout,
	# with the teeth at the far end of it. It is a man's now: a short blunt jaw right under the nose, cheekbones
	# out at the sides, round sockets, a nose hole you can see.)
	var j := smoothstep(0.74, 0.96, d.dot(SKULL_JAW))
	var kk := 1.0 + 0.08 * j
	kk -= 0.33 * smoothstep(-0.3, -0.95, d.y) * (1.0 - j)
	kk -= 0.13 * smoothstep(0.5, 0.95, absf(d.x)) * smoothstep(-0.1, -0.6, d.y)
	for e: Vector3 in SKULL_CHEEKS:
		kk += 0.06 * smoothstep(0.82, 0.96, d.dot(e))
	for e: Vector3 in SKULL_SOCKETS:
		kk -= 0.25 * smoothstep(0.85, 0.95, d.dot(e))
	kk -= 0.13 * smoothstep(0.955, 0.99, d.dot(SKULL_NOSE))
	kk += 0.05 * smoothstep(0.75, 0.92, d.dot(SKULL_BROW))
	if relief:
		kk *= 1.0 - 0.75 * smoothstep(0.0, -0.6, d.z)
	return kk


# The upper teeth of a skull made by _skull with the same xf and s: each one rooted IN the jaw's own surface,
# round the horseshoe of its underside, so the row follows the bone (Ted, Nov 29: the big skull's teeth
# "started at a straight line", the small skulls' teeth floated under them). teeth: [[length, thickness,
# chipped], ...] in metres; none given = a small skull's own eight.
static func _skull_teeth(k: Dictionary, xf: Transform3D, s: float, relief: bool, teeth := [], fine := false) -> void:
	var st := _st(k, "tooth")
	var ivory := Color(0.86, 0.8, 0.6)
	var bas := xf.basis.orthonormalized()
	var own := teeth.is_empty()
	if own:
		# (Ted, Nov 29, third look: the small skulls' teeth "don't look like teeth". They were eight four-sided
		# pegs with gaps between. A man's upper row now: ten flat crowns shoulder to shoulder round the jaw, wide
		# incisors in front, a longer pointed eye tooth each side, short square ones behind; one knocked out.)
		var lens := [0.0125, 0.014, 0.02, 0.0165, 0.018, 0.018, 0.0165, 0.02, 0.014, 0.0125]
		var edge := func(t: float) -> Vector3:
			var dd := Vector3(0.42 * t, -0.8, 0.63 - 0.26 * t * t).normalized()
			return (dd * SKULL_RAD * (_skull_k(dd, relief) * 0.93) + SKULL_MID) * s
		var down := Vector3(0.0, -1.0, 0.1).normalized()
		for i in 10:
			if i == 6:
				continue
			var pa: Vector3 = edge.call((i + 0.05) / 10.0 * 2.0 - 1.0)
			var pb: Vector3 = edge.call((i + 0.95) / 10.0 * 2.0 - 1.0)
			var along := (pb - pa).normalized()
			var out := along.cross(Vector3.UP).normalized()
			var th := 0.0056 * s
			var ln: float = lens[i] * s
			var taper := 0.36 if (i == 2 or i == 7) else 0.1
			var ft_a := pa + out * th * 0.5 - down * 0.003 * s
			var ft_b := pb + out * th * 0.5 - down * 0.003 * s
			var bk_a := pa - out * th * 0.5 - down * 0.003 * s
			var bk_b := pb - out * th * 0.5 - down * 0.003 * s
			var fb_a := pa.lerp(pb, taper) + down * ln + out * th * 0.32
			var fb_b := pb.lerp(pa, taper) + down * ln + out * th * 0.32
			var kb_a := pa.lerp(pb, taper) + down * ln * 0.9 - out * th * 0.3
			var kb_b := pb.lerp(pa, taper) + down * ln * 0.9 - out * th * 0.3
			var col := ivory.lerp(Color(0.95, 0.93, 0.84), 0.25 + 0.5 * absf(sin(i * 2.3 + 1.0)))
			_grp(st)
			_q(st, xf * ft_a, xf * ft_b, xf * fb_b, xf * fb_a, col, bas * out)
			_q(st, xf * bk_a, xf * ft_a, xf * fb_a, xf * kb_a, col, bas * -along)
			_q(st, xf * ft_b, xf * bk_b, xf * kb_b, xf * fb_b, col, bas * along)
			_q(st, xf * fb_a, xf * fb_b, xf * kb_b, xf * kb_a, col, bas * down)
		return
	var count := teeth.size()
	for i in count:
		var t := (i + 0.5) / count * 2.0 - 1.0
		# the edge of the upper jaw: a horseshoe a little under the nose hole
		var d := Vector3(0.4 * t, -0.8, 0.63 - 0.24 * t * t).normalized()
		var root := xf * ((d * SKULL_RAD * (_skull_k(d, relief) * 0.9) + SKULL_MID) * s)
		var th: Array = teeth[i]
		var dir := bas * Vector3(d.x * 0.45, -1.0, 0.16)
		var curl := bas * Vector3(-d.x * 0.5, 0.0, -0.3)
		_fang(st, root, dir, curl, th[0], th[1], ivory, th[2], 7 if fine else 2, 8 if fine else 4)


static func _skull(k: Dictionary, xf: Transform3D, s := 1.0, fine := false, eyes := false, relief := false) -> void:
	var st := _st(k, "bone")
	var dark := Color(0.05, 0.035, 0.03)
	var bas := xf.basis
	var rad := SKULL_RAD
	var mid := SKULL_MID
	var sockets := SKULL_SOCKETS
	var nose := SKULL_NOSE
	var jaw := SKULL_JAW
	var def := func(d: Vector3) -> float:
		return _skull_k(d, relief)
	var colf := func(d: Vector3) -> Color:
		var sh := 0.0
		for e: Vector3 in sockets:
			sh = maxf(sh, smoothstep(0.925, 0.975, d.dot(e)) * 0.8)
		sh = maxf(sh, smoothstep(0.965, 0.99, d.dot(nose)) * 0.8)
		return BONE.lerp(dark, sh).darkened(0.3 * smoothstep(-0.2, -0.9, d.y) * (1.0 - smoothstep(0.7, 0.97, d.dot(jaw))))
	_blob(st, xf * (mid * s), rad * s, BONE, {"lat": 18 if fine else 9, "lon": 26 if fine else 13, "def": def, "col": colf}, bas)
	for e: Vector3 in sockets:
		var c: Vector3 = xf * ((e * rad * (_skull_k(e, relief) + 0.012) + mid) * s)   # (ON the bone: they were sunk in it)
		# (round, and drooping a little at the outer corner as a man's do: they slanted up like a cat's)
		var turn := bas * Basis(Vector3.UP, atan2(e.x, e.z)) * Basis(Vector3.RIGHT, -asin(e.y)) * Basis(Vector3.BACK, -signf(e.x) * 0.14)
		if eyes:
			# (Ted, Nov 29: "a slight separation of the eyes so we can see bone between them". The coals filled the
			# sockets edge to edge and met in the middle: smaller now, and each set out toward its cheekbone.)
			var e2 := Vector3(e.x * 1.24, e.y, e.z).normalized()
			var c2: Vector3 = xf * ((e2 * rad * (_skull_k(e2, relief) + 0.03) + mid) * s)
			_blob(_st(k, "coal"), c2, Vector3(0.021, 0.023, 0.018) * s, Color(1, 0, 0), {"lat": 4, "lon": 8}, turn)
		else:
			_blob(_st(k, "soot"), c, Vector3(0.025, 0.006, 0.026) * s, dark, {"lat": 2, "lon": 8}, turn * Basis(Vector3.RIGHT, PI * 0.5))   # (a disc, face on)
	# the nose hole: a black pear, wide at the bottom, standing ON the bone (it used to be a centimetre inside it)
	var pear := func(d: Vector3) -> float: return 0.72 + 0.6 * smoothstep(0.3, -0.7, d.y)
	if eyes:
		# (Ted, Nov 29: the big skull "is still missing a nose-hole... maybe something glowy for the nose too". Its
		# black pear was sunk a hand's breadth inside the bone at that size. On the surface now, and a coal.)
		_blob(_st(k, "coal"), xf * ((nose * rad * (_skull_k(nose, relief) + 0.035) + mid) * s), Vector3(0.0125, 0.023, 0.009) * s, Color(0.8, 0, 0), {"lat": 4, "lon": 10, "def": pear},
				bas * Basis(Vector3.RIGHT, 0.44))
	else:
		_blob(_st(k, "soot"), xf * ((nose * rad * (_skull_k(nose, relief) - 0.012) + mid) * s), Vector3(0.0105, 0.021, 0.006) * s, dark, {"lat": 3, "lon": 6 if not fine else 10, "def": pear},
				bas * Basis(Vector3.RIGHT, 0.44))
	if not fine:   # (a big one gets its fangs from whoever builds it)
		_skull_teeth(k, xf, s, relief)
	if fine:   # (a heavy brow, drawn down in the middle)
		for sx: float in [-1.0, 1.0]:
			_sweep(st, [xf * (Vector3(sx * 0.004, 0.0, 0.1) * s), xf * (Vector3(sx * 0.04, 0.03, 0.097) * s), xf * (Vector3(sx * 0.078, 0.044, 0.066) * s)],
					[0.01 * s, 0.015 * s, 0.007 * s], 6, BONE.darkened(0.1))


# ---------------------------------------------------------------- the dressing

const HORN_RINGS := 10.0
const IRON := Color(0.1, 0.1, 0.115)
const IRON_PALE := Color(0.2, 0.2, 0.22)
const BONE := Color(0.8, 0.74, 0.58)
const OLD_BONE := Color(0.7, 0.62, 0.46)
const OBSIDIAN := Color(0.06, 0.05, 0.075)
const BASALT := Color(0.12, 0.105, 0.11)
const BLOOD := Color(0.36, 0.02, 0.025)
const PEW := Color(0.16, 0.15, 0.16)
const HOT := Color(0.1, 0.1, 0.115, 0.6)   # (iron, glowing)

# [name, the map_fx effect, where]: two brazier fires (each carries a small light) and a wisp of black smoke off
# each. With the drool that is five effect nodes. (The chimney smoked on its own until Ted, Nov 29: "that way,
# we can add whatever color smoke we want". Put a Smoke effect on CHIMNEY_TOP in Creative.)
const FX := [
	["FireL", {"kind": "fire_small", "scale": 1.25}, Vector3(-2.3, 1.1, 5.9)],
	["FireR", {"kind": "fire_small", "scale": 1.25}, Vector3(2.3, 1.1, 5.9)],
	["WispL", {"kind": "smoke", "scale": 0.25, "amount": 0.5, "color": "#0c0a0b", "color2": "#1b1617", "color3": "#050505"}, Vector3(-2.3, 1.55, 5.9)],
	["WispR", {"kind": "smoke", "scale": 0.25, "amount": 0.5, "color": "#0c0a0b", "color2": "#1b1617", "color3": "#050505"}, Vector3(2.3, 1.55, 5.9)],
]


# Adds the Den's extra nodes to a building made by HollowBuildings.make.
static func dress(root: Node3D, look: int) -> void:
	var low := Graphics.quality <= 0
	var key := "dress_%d_%d" % [look, int(low)]
	if not _cache.has(key):
		_cache[key] = _dressing(look, low)
	var made: Dictionary = _cache[key]
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = made["mesh"]
	root.add_child(mi)
	var flat := MeshInstance3D.new()
	flat.name = "Decals"
	flat.mesh = made["decals"]
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flat)
	var drool := MeshInstance3D.new()
	drool.name = "Drool"
	drool.mesh = made["drool"]
	drool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drool.custom_aabb = AABB(Vector3(-1.8, 0.0, 4.2), Vector3(3.6, 3.6, 1.6))
	root.add_child(drool)
	var lamp := OmniLight3D.new()   # (the back corner is black without it, and the iron maiden with it)
	lamp.name = "MaidenGlow"
	lamp.light_color = Color(1.0, 0.28, 0.12)
	lamp.light_energy = 0.9
	lamp.omni_range = 2.8
	lamp.position = MAIDEN + Vector3(-0.42, 1.15, 0.42)
	root.add_child(lamp)
	var fx = load("res://scripts/map_fx.gd")   # (loaded here, as map_fx loads graphics: no circle of preloads)
	for f: Array in FX:
		var e: Node3D = fx.make(f[1])
		e.name = f[0]
		e.position = f[2]
		root.add_child(e)


static func _dressing(look: int, low: bool) -> Dictionary:
	var k := {}
	var drips := []   # the tips of the fangs that drool
	_ridge(k)
	_horns(k)
	_maw(k, drips)
	for bc: Vector3 in BRAZIERS:
		_brazier(k, bc)
	_chimney(k)
	_ribs(k)
	_window_bars(k)
	_beams(k)
	_gibbet(k)
	_altar(k)
	_throne(k)
	_furnace(k)
	_maiden(k)
	for pw: Array in PEWS:
		_pew(k, pew_xf(pw), pw[2])
	_pillars(k)
	_decals(k)
	var mesh := ArrayMesh.new()
	var flat := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		st.index()
		st.generate_normals()
		var into := flat if m.begins_with("decal") else mesh
		st.commit(into)
		into.surface_set_material(into.get_surface_count() - 1, part_material(m, low))
	return {"mesh": mesh, "decals": flat, "drool": _drool_mesh(drips)}


# ---- outside ----

# The iron spine over the ridge and its spikes; a rail of small ones along each eave.
static func _ridge(k: Dictionary) -> void:
	var st := _st(k, "iron")
	var z0 := -(D * 0.5 + OH) - 0.04
	var z1 := D * 0.5 + OH + 0.04
	var prof := [Vector2(-0.31, 9.13), Vector2(-0.22, 9.49), Vector2(-0.1, SPINE_Y), Vector2(0.1, SPINE_Y), Vector2(0.22, 9.49), Vector2(0.31, 9.13)]
	_flat(st)
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		_q(st, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1), IRON, Vector3(a.x + b.x, 0.6, 0.0))
	for z: float in [z0, z1]:
		for i in range(1, prof.size() - 1):
			_t(st, Vector3(prof[0].x, prof[0].y, z), Vector3(prof[i].x, prof[i].y, z), Vector3(prof[i + 1].x, prof[i + 1].y, z), IRON, Vector3(0, 0, z))
	# thirteen spikes, each on its own clamp: a few long ones among them
	var lens := [0.55, 0.85, 0.5, 1.3, 0.62, 0.9, 1.72, 0.58, 0.95, 0.5, 1.4, 0.72, 0.56]
	for i in lens.size():
		var z := -4.86 + i * 0.81
		_box(st, Vector3(0.0, SPINE_Y - 0.02, z), Vector3(0.36, 0.1, 0.3), IRON_PALE)
		for sx: float in [-1.0, 1.0]:   # (the clamp's bolts)
			_point(st, Vector3(sx * 0.14, SPINE_Y + 0.03, z), Vector3(0.022, 0, 0), Vector3(0, 0, 0.022), Vector3(sx * 0.14, SPINE_Y + 0.065, z), IRON)
		var lean := Basis(Vector3.RIGHT, 0.07 * sin(i * 2.3)) * Basis(Vector3.BACK, 0.06 * sin(i * 1.7 + 1.0))
		_iron_spike(st, Vector3(0.0, SPINE_Y + 0.03, z), lens[i], lean, float(i) * 1.37, 0.08)
	# the eaves: a rail along each, nine small spikes on it
	# (Ted, Nov 29: they ran 60 cm up the slope. On the edge itself now.)
	var ex := 4.52
	var ey := ROOF_TOP - PITCH * ex + 0.028
	for sx: float in [-1.0, 1.0]:
		_sweep(st, [Vector3(sx * ex, ey, z0 + 0.1), Vector3(sx * ex, ey, z1 - 0.1)], [0.04, 0.04], 4, IRON, {"hard": true, "side": Vector3(1, 1, 0).normalized()})
		var out := Basis(Vector3.BACK, -sx * 0.32)
		for i in 9:
			var z := -4.72 + i * 1.18
			_box(st, Vector3(sx * ex, ey + 0.01, z), Vector3(0.16, 0.07, 0.14), IRON_PALE, Basis(Vector3.BACK, -sx * 0.93))
			_iron_spike(st, Vector3(sx * ex, ey + 0.03, z), 0.3 + 0.2 * absf(sin(i * 1.9 + sx)), out, float(i) * 2.1 + sx, 0.04)


# A forged spike standing on `base` along bas.y: a collar, a square bar twisted as it tapers to its point, barbs.
static func _iron_spike(st: SurfaceTool, base: Vector3, ln: float, bas: Basis, seed: float, r := 0.06) -> void:
	var up := bas.y.normalized()
	_lathe(st, [[r * 1.9, 0.0], [r * 2.05, 0.5 * r], [r * 1.25, 1.3 * r], [r * 1.05, 1.9 * r]], base, 6, IRON, bas)
	var n := (5 if ln < 0.6 else 7) if ln < 0.9 else 10
	var pts := []
	var radii := []
	for i in n + 1:
		var u := float(i) / n
		var bend := (bas.x * sin(u * 2.6 + seed) + bas.z * sin(u * 1.9 + seed * 2.0)) * 0.03 * ln * u
		pts.append(base + up * (r + (ln - r) * u) + bend)
		radii.append(maxf(r * pow(1.0 - u, 0.8), 0.003))
	var turn := (1.4 + ln * 1.8) * (1.0 if fmod(absf(seed), 2.0) < 1.0 else -1.0)
	_sweep(st, pts, radii, 4, IRON, {"hard": true, "twist": turn, "open": true, "col": func(u: float) -> Color: return IRON.lerp(IRON_PALE, u * u)})
	for bi in (2 if ln > 0.6 else 1):
		var at: Vector3 = pts[int((0.42 + 0.22 * bi) * n)]
		var ang := seed * 2.4 + bi * 2.3
		var outv := (bas.x * cos(ang) + bas.z * sin(ang)).normalized()
		_point(st, at - up * 0.02, up * r * 0.8, up.cross(outv) * r * 0.35, at + outv * (0.09 + 0.09 * ln) + up * (0.06 + 0.06 * ln), IRON_PALE)
	if ln > 1.1:   # (a long one: a knot forged into it part-way)
		var kn: Vector3 = pts[3]
		_lathe(st, [[r * 0.7, -0.04], [r * 1.3, 0.0], [r * 0.7, 0.04]], kn, 6, IRON_PALE, bas)


static func _horn_path(sx: float, u: float) -> Vector3:
	# (Ted, Nov 29: they "look more like steer horns... more like demon horns? Maybe with a little twisting?" They
	# swept straight out sideways, as a bull's do. Now they rise in a lyre: out, up, and the tips back in toward
	# each other, the whole horn wound in a slow corkscrew that tightens to the point.)
	var a := u * TAU * 1.75
	var hr := 0.34 * smoothstep(0.08, 0.35, u) * (1.0 - 0.7 * u)
	return Vector3(sx * (0.72 + 2.1 * sin(u * 2.4) - 0.6 * u * u * u + hr * cos(a)), 6.72 + 1.7 * u + 3.0 * u * u + hr * 0.3 * sin(a), 5.3 + 1.0 * sin(u * PI) - 0.5 * u + hr * sin(a))


# The horned skull on the front gable and the two great horns that grow out of it.
static func _horns(k: Dictionary) -> void:
	var st := _st(k, "horn")
	var segs := 36
	var sides := 10
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var radii := []
		for i in segs + 1:
			var u := float(i) / segs
			pts.append(_horn_path(sx, u))
			radii.append(0.4 * pow(1.0 - u, 0.85) + 0.012)
		var sec := func(ph: float, u: float) -> float:
			# (a keel down one side and a lesser one opposite; the sweep's twist winds them round the horn)
			# ...and its growth rings run round it as a screw's thread does, two starts (the shader draws the same)
			var thread := pow(0.5 + 0.5 * cos(TAU * u * HORN_RINGS + ph * 2.0), 6.0) * (1.0 - smoothstep(0.8, 0.95, u))
			return (1.0 - 0.1 * cos(2.0 * ph) + 0.26 * pow(maxf(cos(ph), 0.0), 4.0) + 0.1 * pow(maxf(-cos(ph), 0.0), 4.0)) * (1.0 + 0.1 * thread)
		_sweep(st, pts, radii, sides, BONE, {"sec": sec, "side": Vector3.UP, "twist": TAU * 2.6 * sx})
		# the iron band it is clamped in where it leaves the skull, studded
		var iron := _st(k, "iron")
		var at := _horn_path(sx, 0.045)
		var tg := (_horn_path(sx, 0.06) - _horn_path(sx, 0.03)).normalized()
		var bx := tg.cross(Vector3.UP).normalized()
		var bas := Basis(bx, tg, bx.cross(tg))
		_lathe(iron, [[0.44, -0.02], [0.5, 0.0], [0.5, 0.15], [0.44, 0.17]], at, 16, IRON, bas)
		for j in 8:
			var a := TAU * j / 8.0
			var dir := bas.x * cos(a) + bas.z * sin(a)
			_point(iron, at + tg * 0.075 + dir * 0.49, tg * 0.04, tg.cross(dir) * 0.04, at + tg * 0.075 + dir * 0.62, IRON_PALE)
	# the skull: half sunk in the wall, coals in its eyes
	var xf := Transform3D(Basis().scaled(Vector3(0.92, 1.0, 0.6)), Vector3(0.0, 6.42, 5.0))
	_skull(k, xf, 10.5, true, true, true)
	# its upper jaw: nine uneven fangs round the snout (two long ones, two chipped), rooted in the jaw
	_skull_teeth(k, xf, 10.5, true, [[0.3, 0.05, false], [0.56, 0.07, false], [0.24, 0.05, true], [0.34, 0.055, false], [0.27, 0.05, false],
			[0.36, 0.055, false], [0.2, 0.05, true], [0.6, 0.07, false], [0.28, 0.05, false]], true)


# A fang: its root at `at`, growing along `dir` and curling toward `curl`; a chipped one ends short and blunt.
# Returns its tip.
static func _fang(st: SurfaceTool, at: Vector3, dir: Vector3, curl: Vector3, ln: float, r: float, col: Color, chipped := false, n := 8, sides := 8) -> Vector3:
	var pts := []
	var radii := []
	dir = dir.normalized()
	var stop := 0.68 if chipped else 1.0   # (a chipped one ends short, in a slanting break)
	for i in n + 1:
		var u := float(i) / n * stop
		pts.append(at + dir * ln * u + curl * ln * 0.3 * u * u)
		# (a smooth cone swelling a little above the root: no collar, no steps)
		radii.append(maxf(r * pow(1.0 - u, 0.8) * (1.0 + 0.1 * sin(minf(u * 2.6, 1.0) * PI)), minf(0.004, r * 0.3)))
	if chipped:
		pts[n] += curl.normalized() * r * 0.25
		radii[n] *= 0.55
	_sweep(st, pts, radii, sides, col, {"squash": Vector2(1.0, 0.82), "col": func(u: float) -> Color: return col.lerp(Color(0.95, 0.93, 0.84), u), "side": Vector3.RIGHT})
	return pts[pts.size() - 1]


# The doorway is a mouth: a ridge of gum round the arch and a dozen uneven fangs hanging from it, a tusk
# coming up at each jamb. `drips` gets the tips of the ones that drool.
static func _maw(k: Dictionary, drips: Array) -> void:
	var wet := _st(k, "gum")   # (raw flesh, not wet rubber: PARTS mode 12)
	var gum := Color(0.42, 0.07, 0.09)
	# (Ted, Nov 29: the gum "clips oddly". It was a thin cord run through the middle of the wall, and the
	# arch there is cut in steps, so it dipped in and out of the stone. It is a fat roll of flesh now, wider
	# than the wall is thick and wrapped right round the edge of the arch: every step of the cut is inside it,
	# and its edge on the wall's face is one smooth swelling line. Two of the arch's stones are gone and it
	# has grown through where they were.)
	var z := D * 0.5 - T * 0.5
	var rr := 1.1
	var pts := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(-lerpf(1.2, rr, smoothstep(0.0, 0.7, t)), lerpf(0.72, 2.0, t), z))
	for i in range(1, 24):
		var a := PI - PI * i / 24.0
		pts.append(Vector3(cos(a) * rr, 2.0 + sin(a) * (rr - 0.07), z))
	for i in 9:
		var t := 1.0 - i / 8.0
		pts.append(Vector3(lerpf(1.2, rr, smoothstep(0.0, 0.7, t)), lerpf(0.72, 2.0, t), z))
	var radii := []
	for i in pts.size():
		var u := float(i) / (pts.size() - 1)
		radii.append(0.012 + 0.165 * smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.86, u))
	_sweep(wet, pts, radii, 10, gum, {"sec": func(ph: float, u: float) -> float: return 1.0 + 0.07 * sin(ph * 2.0 + u * 43.0) + 0.05 * sin(u * 97.0),
			"side": Vector3.BACK, "squash": Vector2(1.45, 1.0), "col": func(u: float) -> Color: return gum.darkened(0.2 * absf(sin(u * 31.0)))})
	for gone: float in [50.0, 130.0]:   # (where a stone is missing: the gum bulging out through the gap)
		var ga := deg_to_rad(gone)
		_blob(wet, Vector3(cos(ga) * 1.25, 2.0 + sin(ga) * 1.2, z + 0.06), Vector3(0.2, 0.13, 0.2), gum.darkened(0.12), {"lat": 5, "lon": 9, "lump": 0.14, "seed": gone},
				Basis(Vector3.BACK, ga - PI * 0.5))
	var bone := _st(k, "tooth")
	var ivory := Color(0.86, 0.8, 0.6)
	# [degrees round the arch, length, thickness, chipped]
	var fangs := [[17, 0.3, 0.07, false], [31, 0.5, 0.085, true], [46, 0.95, 0.125, false], [60, 0.4, 0.08, false], [72, 0.52, 0.09, false],
			[84, 0.42, 0.085, true], [96, 0.58, 0.095, false], [108, 0.38, 0.08, false], [120, 0.46, 0.085, false], [134, 1.0, 0.13, false],
			[148, 0.5, 0.085, true], [163, 0.28, 0.07, false]]
	for i in fangs.size():
		var f: Array = fangs[i]
		var a := deg_to_rad(float(f[0]))
		var root := Vector3(cos(a) * (rr - 0.1), 2.0 + sin(a) * (rr - 0.17), z + 0.03 * sin(i * 2.1))
		var tip := _fang(bone, root, Vector3(-cos(a) * 0.3, -1.0, 0.0), Vector3(-cos(a) * 0.5, 0.0, -0.45 + 0.25 * sin(i * 1.3)), f[1], f[2], ivory, f[3])
		# (the gum swelling round each root)
		_blob(wet, root + Vector3(cos(a), sin(a), 0.0) * 0.02, Vector3.ONE * float(f[2]) * 1.45, gum.lightened(0.06), {"lat": 3, "lon": 6})
		if i in [2, 4, 6, 9]:
			drips.append(tip)
	for sx: float in [-1.0, 1.0]:
		_fang(bone, Vector3(sx * 1.14, FLOOR - 0.02, z), Vector3(-sx * 0.12, 1.0, 0.0), Vector3(-sx * 0.5, 0.0, 0.3), 0.55, 0.085, ivory)
		_fang(bone, Vector3(sx * 1.13, FLOOR - 0.02, z - 0.13), Vector3(-sx * 0.05, 1.0, -0.2), Vector3(-sx * 0.3, 0.0, 0.0), 0.26, 0.055, ivory, true)
		# (gum round the tusks' roots)
		_blob(wet, Vector3(sx * 1.16, FLOOR + 0.0, z - 0.04), Vector3(0.1, 0.05, 0.16), gum.darkened(0.35), {"lump": 0.2, "seed": sx})


# One quad a piece for each dripping fang's strand, its drop and its splat (see DROOL).
static func _drool_mesh(drips: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in drips.size():
		var tip: Vector3 = drips[i]
		var period := 5.5 + 1.9 * fmod(i * 1.7, 2.0)   # seconds a turn (first guesses)
		for kind in 3:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(Color(period / 16.0, (tip.y - FLOOR) / 8.0, 0.0))
				st.set_uv(c)
				st.set_uv2(Vector2(kind, fmod(i * 0.37 + 0.11, 1.0)))
				st.add_vertex(tip)
	var mesh := st.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, part_material("drool", false))
	return mesh


# A brazier: three forged legs on clawed feet, a spiked iron bowl, coals heaped in it (its fire and smoke are
# effects: FX).
static func _brazier(k: Dictionary, at: Vector3) -> void:
	var st := _st(k, "iron")
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var dir := Vector3(cos(a), 0, sin(a))
		var pts := []
		for q: Array in [[0.36, 0.03], [0.3, 0.2], [0.17, 0.46], [0.13, 0.6], [0.17, 0.74], [0.27, 0.87]]:
			pts.append(at + dir * float(q[0]) + Vector3.UP * float(q[1]))
		_sweep(st, pts, [0.03, 0.03, 0.027, 0.027, 0.027, 0.03], 4, IRON, {"hard": true, "twist": 2.6})
		for t in 3:   # (three toes)
			var td := dir.rotated(Vector3.UP, (t - 1) * 0.6)
			_point(st, at + dir * 0.36 + Vector3(0, 0.035, 0), Vector3(0, 0.03, 0), td.cross(Vector3.UP) * 0.022, at + dir * 0.36 + td * 0.11, IRON_PALE)
	_ring(st, at + Vector3(0, 0.6, 0), Vector3.RIGHT, Vector3.BACK, 0.135, 0.018, IRON_PALE, 12, 4)
	# the bowl (outside up, over the rim, down inside to the bed of ash the coals lie on)
	_lathe(st, [[0.0, 0.82], [0.17, 0.83], [0.3, 0.92], [0.37, 1.04], [0.385, 1.13], [0.4, 1.15, true], [0.385, 1.17], [0.35, 1.15, true], [0.3, 1.04]], at, 14, IRON)
	_lathe(_st(k, "soot"), [[0.3, 1.04], [0.0, 1.03]], at, 14, IRON)
	for i in 7:
		var a := TAU * i / 7.0
		var dir := Vector3(cos(a), 0, sin(a))
		_point(st, at + dir * 0.39 + Vector3(0, 1.15, 0), dir * 0.03, dir.cross(Vector3.UP) * 0.035, at + dir * 0.47 + Vector3(0, 1.3 + 0.05 * (i % 2), 0), IRON_PALE)
	_ring(st, at + Vector3(0, 0.97, 0), Vector3.RIGHT, Vector3.BACK, 0.335, 0.016, IRON_PALE, 14, 4)
	_coals(k, at + Vector3(0, 1.05, 0), 0.25, 11, at.x)


# A heap of glowing coals round `c`.
static func _coals(k: Dictionary, c: Vector3, spread: float, count: int, seed: float, squash := Vector3.ONE) -> void:
	var st := _st(k, "coal")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed * 97.0) + 1234
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * spread
		var r := rng.randf_range(0.05, 0.085)
		var p := c + Vector3(cos(a) * d * squash.x, (1.0 - d / maxf(spread, 0.01)) * 0.07 + rng.randf() * 0.03, sin(a) * d * squash.z)
		_blob(st, p, Vector3(r, r * 0.75, r * 0.9), Color(rng.randf_range(0.55, 1.0), 0, 0), {"lat": 4, "lon": 6, "lump": 0.25, "seed": rng.randf() * 9.0},
				Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)))


# The furnace's chimney, out through the left side of the roof: crooked, banded, crowned with claws.
static func _chimney(k: Dictionary) -> void:
	var st := _st(k, "stone")
	var iron := _st(k, "iron")
	var z := FURNACE_Z
	var knots := [[-3.42, 4.5, 0.34, 0.0], [-3.34, 5.55, 0.32, 0.16], [-3.56, 6.5, 0.3, -0.12], [-3.3, 7.4, 0.28, 0.1], [-3.42, 8.15, 0.27, 0.0]]
	for i in knots.size() - 1:
		var a: Array = knots[i]
		var b: Array = knots[i + 1]
		_block(st, Vector3(a[0], a[1], z + a[3]), Vector2(a[2], a[2]), Vector3(b[0], b[1], z + b[3]), Vector2(b[2], b[2]), BASALT, Basis(Vector3.UP, 0.12 * i), false)
		if i > 0:
			_box(iron, Vector3(a[0], a[1], z + a[3]), Vector3(a[2] * 2.0 + 0.09, 0.1, a[2] * 2.0 + 0.09), IRON, Basis(Vector3.UP, 0.12 * i - 0.06) * Basis(Vector3.BACK, 0.12 * sin(i * 2.0)))
	# where it comes through the slates
	_block(iron, Vector3(-3.42, 4.72, z), Vector2(0.52, 0.44), Vector3(-3.4, 5.22, z), Vector2(0.37, 0.37), IRON, Basis(), false)
	# its crown
	var top := Vector3(-3.42, 8.15, z)
	_block(iron, top, Vector2(0.29, 0.29), top + Vector3(0, 0.16, 0), Vector2(0.36, 0.36), IRON, Basis(Vector3.UP, 0.36))
	_box(_st(k, "soot"), top + Vector3(0, 0.163, 0), Vector3(0.52, 0.006, 0.52), IRON, Basis(Vector3.UP, 0.36))
	for i in 4:
		# (Ted, Nov 29: "they're not attached". They stood 42 cm out, past the crown's sides. Each one now
		# comes up out of the crown's top by a corner, through a forged collar, and curls from there.)
		var a := TAU * i / 4.0 - 0.36 + PI * 0.25
		var dir := Vector3(cos(a), 0, sin(a))
		var pts := []
		var radii := []
		for j in 9:
			var u := j / 8.0
			pts.append(top + Vector3(0, 0.06, 0) + dir * (0.3 + 0.3 * sin(u * 2.4) - 0.36 * u * u) + Vector3.UP * (0.85 * u))
			radii.append(maxf(0.06 * (1.0 - u), 0.004))
		_sweep(iron, pts, radii, 4, IRON, {"hard": true, "twist": 1.5, "open": true})
		var foot := top + Vector3(0, 0.16, 0) + dir * 0.35
		_block(iron, foot + Vector3(0, -0.01, 0), Vector2(0.085, 0.085), foot + Vector3(0, 0.05, 0), Vector2(0.065, 0.065), IRON_PALE, Basis(Vector3.UP, -a))


# Iron bars in the slit windows: whole (one bowed out, as if something leaned on it) and, in the two that are
# broken through, snapped and curled back out of the way.
static func _window_bars(k: Dictionary) -> void:
	var st := _st(k, "iron")
	# [side, z, sill, broken]
	for wdw: Array in [[-1.0, -2.5, 1.5, false], [-1.0, 2.5, 0.75, true], [1.0, -2.5, 0.75, true], [1.0, 2.5, 1.5, false]]:
		var sx: float = wdw[0]
		var u: float = wdw[1]
		var y0: float = wdw[2]
		var x := sx * 3.96
		var out := Vector3(sx, 0, 0)
		var bowed: float = 0.16 if (not wdw[3] and sx < 0.0) else 0.0
		for dz: float in [-0.14, 0.14]:
			var top := 2.6 + sqrt(0.16 - dz * dz) - 0.01
			if wdw[3]:
				# snapped: a stub curling out from the arch, a shorter one bent flat on the sill
				var pts := []
				for j in 6:
					var t := j / 5.0
					pts.append(Vector3(x, top, u + dz) + Vector3(0, -0.42, 0) * t + out * 0.3 * t * t + Vector3(0, 0.16, 0) * t * t * t)
				_sweep(st, pts, [0.024, 0.024, 0.024, 0.022, 0.02, 0.015], 4, IRON_PALE, {"hard": true, "twist": 2.0})
				_sweep(st, [Vector3(x, y0, u + dz), Vector3(x + sx * 0.03, y0 + 0.07, u + dz), Vector3(x + sx * 0.14, y0 + 0.09, u + dz * 1.3), Vector3(x + sx * 0.24, y0 + 0.03, u + dz * 1.6)],
						[0.024, 0.024, 0.021, 0.015], 4, IRON_PALE, {"hard": true, "twist": 1.0})
			else:
				var pts := []
				for j in 9:
					var t := j / 8.0
					pts.append(Vector3(x, lerpf(y0, top, t), u + dz) + out * bowed * sin(t * PI) * (1.0 if dz < 0.0 else 0.55))
				_sweep(st, pts, [0.024, 0.024, 0.024, 0.024, 0.024, 0.024, 0.024, 0.024, 0.024], 4, IRON_PALE, {"hard": true, "twist": 5.0, "open": true})
		for yy: float in [y0 + 0.42, y0 + 0.98]:
			if wdw[3]:
				for sz: float in [-1.0, 1.0]:   # (each half torn from the middle and twisted outward)
					var pts := []
					for j in 5:
						var t := j / 4.0
						pts.append(Vector3(x, yy, u + sz * 0.4) + Vector3(0, 0, -sz * 0.2) * t + out * 0.22 * t * t + Vector3(0, (0.1 if yy > y0 + 0.6 else -0.06) * sz, 0) * t * t)
					_sweep(st, pts, [0.021, 0.021, 0.02, 0.017, 0.01], 4, IRON_PALE, {"hard": true, "twist": 1.6})
			else:
				var pts := []
				for j in 7:
					var t := j / 6.0
					pts.append(Vector3(x + sx * 0.012, yy, u - 0.4 + 0.8 * t) + out * bowed * 0.8 * sin(t * PI))
				_sweep(st, pts, [0.021, 0.021, 0.021, 0.021, 0.021, 0.021, 0.021], 4, IRON_PALE, {"hard": true, "open": true})


# Ribs (Ted, Nov 29: he liked the roof better without its patched holes, "but I still feel like it's just missing
# something to add to the evil aura"): the roof is the back of something dead. Four pairs of great bone ribs spring
# from the iron spine between its spikes, arch out over the slates and hook down over the eaves. Looks only.
static func _ribs(k: Dictionary) -> void:
	var st := _st(k, "bone")
	for z0: float in [-3.645, -1.215, 1.215, 3.645]:
		for sx: float in [-1.0, 1.0]:
			var nrm := Vector3(sx * PITCH, 1.0, 0.0).normalized()
			var pts := []
			var radii := []
			for i in 7:
				var u := i / 6.0
				var x := 0.12 + 4.3 * u
				var lift := 0.04 + 0.62 * pow(sin(PI * u), 0.7)
				pts.append(Vector3(sx * x, ROOF_TOP - PITCH * x, z0 + 0.55 * sin(PI * u)) + nrm * lift)
				radii.append(0.19 * (1.0 - 0.75 * u * u) + 0.004)
			pts[6] = Vector3(sx * 4.5, ROOF_TOP - PITCH * 4.5 - 0.3, z0 + 0.04)
			radii[6] = 0.012
			_sweep(st, pts, radii, 5, OLD_BONE, {"squash": Vector2(1.0, 0.5), "side": Vector3.BACK})


# ---- inside ----

# Tie beams: charred, hewn crooked, banded with iron; the back one has split and been chained and splinted.
# Hooks hang from them on chains.
static func _beams(k: Dictionary) -> void:
	var st := _st(k, "wood")
	var iron := _st(k, "iron")
	var wood := Color(0.22, 0.14, 0.08)
	var x0 := -(W * 0.5 - T) - 0.02
	var x1 := W * 0.5 - T + 0.02
	for bi in BEAMS_Z.size():
		var z: float = BEAMS_Z[bi]
		var split := bi == 0
		var n := 10
		var nodes := []
		for i in n + 1:
			var x := lerpf(x0, x1, float(i) / n)
			var sag := -0.16 * maxf(0.0, 1.0 - absf(x - 0.5) / 3.6) if split else 0.0
			nodes.append([Vector3(x, BEAM_Y + sag + 0.014 * sin(i * 2.7 + bi * 4.0), z + 0.016 * sin(i * 1.9 + bi * 2.0)),
					Vector2(0.17 + 0.012 * sin(i * 3.1 + bi), 0.15 + 0.012 * sin(i * 2.3 + bi * 3.0))])
		for i in n:
			var a: Array = nodes[i]
			var b: Array = nodes[i + 1]
			var ca: Vector3 = a[0]
			var cb: Vector3 = b[0]
			if split and i == 5:
				# the break: each half ends in splinters, a gap between
				cb = ca.lerp(b[0], 0.34)
				_splinters(st, cb, Vector3.RIGHT, a[1], wood, 1.0)
				var cc: Vector3 = ca.lerp(b[0], 0.66)
				_block(st, cc, Vector2(a[1].x, a[1].y), b[0], Vector2(b[1].x, b[1].y), wood, Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), false, bi * 9.0 + cc.x)
				_splinters(st, cc, Vector3.LEFT, a[1], wood, 2.0)
			# (the block's own "up" is the beam's length: x across is the beam's height, z its width)
			_block(st, ca, Vector2(a[1].x, a[1].y), cb, Vector2(b[1].x, b[1].y) if not (split and i == 5) else Vector2(a[1].x, a[1].y), wood,
					Basis(Vector3.UP, Vector3.RIGHT, Vector3.BACK), false, bi * 9.0 + ca.x)
		# iron bands, riveted
		for bx: float in ([-3.2, -1.7, 2.3, 3.2] if split else [-3.2, -1.3, 1.3, 3.2]):
			var sag := -0.16 * maxf(0.0, 1.0 - absf(bx - 0.5) / 3.6) if split else 0.0
			_box(iron, Vector3(bx, BEAM_Y + sag, z), Vector3(0.08, 0.4, 0.36), IRON)
			for ry: float in [-0.1, 0.1]:
				for rz: float in [-1.0, 1.0]:
					_point(iron, Vector3(bx, BEAM_Y + sag + ry, z + rz * 0.18), Vector3(0.02, 0, 0), Vector3(0, 0.02, 0), Vector3(bx, BEAM_Y + sag + ry, z + rz * 0.215), IRON_PALE)
		if split:
			# held together: an iron splint under the break and three turns of chain round it
			var at := Vector3(0.5, BEAM_Y - 0.16, z)
			_box(iron, at + Vector3(0, -0.2, 0), Vector3(1.3, 0.035, 0.2), IRON_PALE)
			for cx: float in [-0.45, 0.0, 0.5]:
				var cc := at + Vector3(cx, 0.0, 0.0)
				_ring(iron, cc, Vector3(0.12 * signf(cx + 0.1), 1, 0).normalized(), Vector3.BACK, 0.25, 0.02, IRON_PALE, 10, 4)
	# (Ted, Nov 29: beams "just sort of end" at the walls.) A forged bracket under each end: a strap bolted
	# flat to the wall, an arm out under the beam, a twisted stay curving between the two. The split beam's
	# are the worse for it: one bent, one hanging by a bolt.
	for bi in BEAMS_Z.size():
		for sx: float in [-1.0, 1.0]:
			var wx := sx * (W * 0.5 - T)
			var bz: float = BEAMS_Z[bi]
			var by := BEAM_Y - 0.17 + (0.014 * sin((0.0 if sx < 0.0 else 10.0) * 2.7 + bi * 4.0))
			var sag := 0.0
			var hang := bi == 0 and sx > 0.0
			if bi == 0:
				sag = -0.05
			var inn := Vector3(-sx, 0, 0)
			var wall_at := Vector3(wx, by + sag, bz) + inn * 0.012
			var lean := Basis(Vector3.BACK, sx * 0.5) if hang else Basis()
			var foot := wall_at + lean * Vector3(0, -0.62, 0)
			_block(iron, foot + Vector3(0, -0.06, 0), Vector2(0.012, 0.045), wall_at + Vector3(0, -0.02, 0), Vector2(0.012, 0.045), IRON, lean, true)
			if not hang:
				_box(iron, wall_at + inn * 0.3 + Vector3(0, -0.012, 0), Vector3(0.6, 0.024, 0.09), IRON)
			var sp := []
			for j in 5:
				var u := j / 4.0
				var bow := 0.1 * sin(u * PI) * (1.6 if bi == 0 else 1.0)
				sp.append(foot.lerp(wall_at + inn * 0.56 + Vector3(0, -0.03, 0), u) + inn * -bow * 0.5 + Vector3(0, -bow, 0) + (inn * -0.3 * u if hang else Vector3.ZERO))
			_sweep(iron, sp, [0.02, 0.02, 0.02, 0.02, 0.02], 4, IRON_PALE, {"hard": true, "twist": 2.4 * sx})
			for by2: float in [-0.12, -0.5]:
				var bolt: Vector3 = wall_at + lean * Vector3(0, by2, 0)
				_point(iron, bolt, Vector3(0, 0.02, 0), Vector3(0, 0, 0.02), bolt + inn * 0.04, IRON_PALE)
	# hooks on chains: [x, beam, chain length, what hangs on it]
	for hk: Array in [[-1.75, 0, 0.7, ""], [1.9, 0, 0.45, "skull"], [-2.1, 2, 0.55, ""], [2.0, 2, 0.8, "ring"], [-2.75, 1, 0.5, ""], [2.8, 1, 0.65, "skull"]]:
		var z: float = BEAMS_Z[hk[1]]
		var sag := -0.16 * maxf(0.0, 1.0 - absf(float(hk[0]) - 0.5) / 3.6) if int(hk[1]) == 0 else 0.0
		var top := Vector3(hk[0], BEAM_Y + sag - 0.18, z)
		_ring(iron, top + Vector3(0, -0.02, 0), Vector3.UP, Vector3.BACK, 0.04, 0.012, IRON, 8, 4)
		var end := top + Vector3(0, -float(hk[2]), 0)
		_chain(iron, top + Vector3(0, -0.04, 0), end, IRON, 0.1, 0.012)
		_hook(iron, end, float(hk[0]) * 3.0)
		if hk[3] == "skull":
			_skull(k, Transform3D(Basis(Vector3.UP, float(hk[0])) * Basis(Vector3.RIGHT, 0.5), end + Vector3(0, -0.2, 0.02)), 1.0)
		elif hk[3] == "ring":
			_ring(iron, end + Vector3(0, -0.27, 0), Vector3.UP, Vector3.RIGHT, 0.085, 0.014, IRON_PALE, 10, 4)


# The torn end of a broken beam: slivers standing out of it along `dir`.
static func _splinters(st: SurfaceTool, c: Vector3, dir: Vector3, half: Vector2, col: Color, seed: float) -> void:
	_flat(st)
	for i in 9:
		var oy := (fmod(i * 0.37 + seed * 0.21, 1.0) - 0.5) * 2.0 * half.x * 0.8
		var oz := (fmod(i * 0.61 + seed * 0.43, 1.0) - 0.5) * 2.0 * half.y * 0.8
		var ln := 0.06 + 0.22 * fmod(i * 0.73 + seed * 0.3, 1.0)
		var base := c + Vector3(0, oy, oz)
		var tip := base + dir * ln + Vector3(0, oy * 0.3, oz * 0.3)
		for q in 3:
			var a0 := TAU * q / 3.0
			var a1 := TAU * (q + 1) / 3.0
			var p0 := base + Vector3(0, cos(a0), sin(a0)) * 0.035
			var p1 := base + Vector3(0, cos(a1), sin(a1)) * 0.035
			_t(st, p0, p1, tip, col.lightened(0.25), (p0 + p1) * 0.5 - base, Vector2(c.x, q), Vector2(c.x, q + 0.2), Vector2(c.x + ln, q + 0.1))
	_q(st, c + Vector3(0, -half.x, -half.y), c + Vector3(0, half.x, -half.y), c + Vector3(0, half.x, half.y), c + Vector3(0, -half.x, half.y), col.darkened(0.3), dir)


# A meat hook hanging from `top`.
static func _hook(st: SurfaceTool, top: Vector3, turn: float) -> void:
	var side := Vector3(cos(turn), 0, sin(turn))
	var pts := []
	var radii := []
	for j in 10:
		var u := j / 9.0
		var a := u * 4.4
		pts.append(top + Vector3(0, -0.08 - 0.06 * minf(u * 3.0, 1.0), 0) + (side * (0.065 * (1.0 - cos(a))) + Vector3.UP * (-0.065 * sin(a))) * minf(u * 2.0, 1.0))
		radii.append(maxf(0.016 * (1.0 - u * u), 0.003))
	_ring(st, top + Vector3(0, -0.035, 0), Vector3.UP, side, 0.03, 0.01, IRON, 8, 4)
	_sweep(st, pts, radii, 5, IRON_PALE, {"open": true})


# What hangs over the altar: a gibbet cage on a chain from the middle beam, and what is left of whoever was
# put in it, an arm and both legs dangling out through the bars.
static func _gibbet(k: Dictionary) -> void:
	var st := _st(k, "iron")
	var c := Vector3(ALTAR.x, 0.0, ALTAR.z)
	var rr := 0.34
	var y_top := 2.95
	var y_bot := 2.05
	_ring(st, c + Vector3(0, BEAM_Y - 0.2, 0), Vector3.UP, Vector3.RIGHT, 0.045, 0.014, IRON, 8, 4)
	_chain(st, c + Vector3(0, BEAM_Y - 0.23, 0), c + Vector3(0, 3.22, 0), IRON, 0.08, 0.013)
	_ring(st, c + Vector3(0, 3.18, 0), Vector3.UP, Vector3.BACK, 0.05, 0.015, IRON, 8, 4)
	for y: float in [y_top, 2.5, y_bot]:
		_ring(st, c + Vector3(0, y, 0), Vector3.RIGHT, Vector3.BACK, rr, 0.018, IRON, 16, 4)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var dir := Vector3(cos(a), 0, sin(a))
		# the cap's ribs, then the bar down to the floor of the cage: one of them bent out
		_sweep(st, [c + Vector3(0, 3.14, 0) + dir * 0.03, c + Vector3(0, 3.1, 0) + dir * 0.2, c + Vector3(0, y_top, 0) + dir * rr], [0.012, 0.012, 0.012], 4, IRON, {"hard": true, "open": true})
		var bow := 0.13 if i == 2 else 0.0
		var pts := []
		for j in 6:
			var t := j / 5.0
			pts.append(c + Vector3(0, lerpf(y_top, y_bot, t), 0) + dir * (rr + bow * sin(t * PI)))
		_sweep(st, pts, [0.013, 0.013, 0.013, 0.013, 0.013, 0.013], 4, IRON, {"hard": true, "open": true, "twist": 3.0})
	for i in 3:   # (its floor: three straps across)
		var a := PI * i / 3.0 + 0.2
		var dir := Vector3(cos(a), 0, sin(a))
		_box(st, c + Vector3(0, y_bot, 0), Vector3(rr * 2.0, 0.014, 0.04), IRON, Basis(Vector3.UP, -a))
	_point(st, c + Vector3(0, y_bot - 0.01, 0), Vector3(0.035, 0, 0), Vector3(0, 0, 0.035), c + Vector3(0, y_bot - 0.3, 0), IRON_PALE)
	# the bones
	var bone := _st(k, "bone")
	_skull(k, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.55) * Basis(Vector3.BACK, 0.3), c + Vector3(0.06, 2.72, 0.08)), 1.0)
	var spine := []
	var sr := []
	for j in 9:
		var t := j / 8.0
		spine.append(c + Vector3(0.03 - 0.07 * t, 2.62 - 0.5 * t, -0.03 - 0.08 * sin(t * PI)))
		sr.append(0.022 + 0.008 * (j % 2))
	_sweep(bone, spine, sr, 6, OLD_BONE)
	for i in 5:
		var root: Vector3 = spine[1 + i]
		for sx: float in [-1.0, 1.0]:
			var pts := []
			var radii := []
			var big := 0.14 - 0.012 * absf(i - 1.5)
			for j in 7:
				var a := j / 6.0 * 2.5
				pts.append(root + Vector3(sx * sin(a) * big, -0.05 * (j / 6.0), (1.0 - cos(a)) * big * 0.9))
				radii.append(0.011 - 0.005 * (j / 6.0))
			_sweep(bone, pts, radii, 5, OLD_BONE)
	# an arm out through the bars, a hand hanging from it
	var shoulder := c + Vector3(0.15, 2.58, 0.0)
	var elbow := c + Vector3(0.31, 2.3, 0.14)
	var wrist := c + Vector3(0.47, 1.98, 0.2)
	_bone(bone, shoulder, elbow, 0.02, OLD_BONE)
	_bone(bone, elbow, wrist, 0.016, OLD_BONE)
	for f in 4:
		var fd := Vector3(0.02 * (f - 1.5), -1.0, 0.012 * (f - 1.5) + 0.02).normalized()
		_bone(bone, wrist + Vector3(0.012 * (f - 1.5), -0.01, 0), wrist + fd * (0.09 + 0.02 * (f % 2)) + Vector3(0.012 * (f - 1.5), 0, 0), 0.006, OLD_BONE)
	_bone(bone, c + Vector3(-0.14, 2.56, 0.0), c + Vector3(-0.2, 2.26, 0.1), 0.02, OLD_BONE)
	_bone(bone, c + Vector3(-0.2, 2.26, 0.1), c + Vector3(-0.1, 2.1, 0.24), 0.016, OLD_BONE)
	# the legs: one knee out between the bars, one straight down through the floor
	var hip := c + Vector3(0.04, 2.14, -0.06)
	_blob(bone, hip + Vector3(-0.04, 0.0, 0.0), Vector3(0.12, 0.06, 0.08), OLD_BONE, {"lat": 4, "lon": 8, "lump": 0.2})
	var knee := c + Vector3(0.14, 2.09, 0.36)
	_bone(bone, hip + Vector3(0.05, 0, 0), knee, 0.024, OLD_BONE)
	_bone(bone, knee, knee + Vector3(0.0, -0.42, 0.03), 0.019, OLD_BONE)
	_blob(bone, knee + Vector3(0.0, -0.46, 0.07), Vector3(0.03, 0.02, 0.07), OLD_BONE, {"lat": 3, "lon": 6})
	var knee2 := c + Vector3(-0.12, 1.75, -0.04)
	_bone(bone, hip + Vector3(-0.1, 0, 0), knee2, 0.024, OLD_BONE)
	_bone(bone, knee2, knee2 + Vector3(-0.02, -0.4, 0.03), 0.019, OLD_BONE)
	_blob(bone, knee2 + Vector3(-0.02, -0.44, 0.07), Vector3(0.03, 0.02, 0.07), OLD_BONE, {"lat": 3, "lon": 6})


# The sacrifice: a basalt altar under a slab of obsidian, in the middle of the ritual circle the floor draws.
# Blood on it and down its sides, a shackle on a chain at each corner, a knife stood in it, a skull, candles.
static func _altar(k: Dictionary) -> void:
	var stone := _st(k, "stone")
	var a := ALTAR
	_block(stone, a + Vector3(0, -0.01, 0), Vector2(1.16, 0.63), a + Vector3(0, 0.1, 0), Vector2(1.1, 0.57), BASALT.darkened(0.15))
	_block(stone, a + Vector3(0, 0.1, 0), Vector2(0.92, 0.41), a + Vector3(0, 0.78, 0), Vector2(0.86, 0.37), BASALT, Basis(), false)
	var obs := _st(k, "obsidian")
	_block(obs, a + Vector3(0, 0.78, 0), Vector2(1.0, 0.47), a + Vector3(0, 0.9, 0), Vector2(1.0, 0.47), OBSIDIAN, Basis(), true)
	_block(obs, a + Vector3(0, 0.9, 0), Vector2(1.0, 0.47), a + Vector3(0, 0.94, 0), Vector2(0.96, 0.43), OBSIDIAN, Basis(), false)
	_q(obs, a + Vector3(-0.96, 0.94, -0.43), a + Vector3(0.96, 0.94, -0.43), a + Vector3(0.96, 0.94, 0.43), a + Vector3(-0.96, 0.94, 0.43), OBSIDIAN, Vector3.UP)
	var top := a.y + 0.94
	# blood: a gutter cut round the top, full; runs of it down the front and the ends
	var wet := _st(k, "wet")
	for q: Array in [[Vector3(0, 0, 0.36), Vector3(1.7, 0.006, 0.05)], [Vector3(0, 0, -0.36), Vector3(1.7, 0.006, 0.05)], [Vector3(0.86, 0, 0), Vector3(0.05, 0.006, 0.77)], [Vector3(-0.86, 0, 0), Vector3(0.05, 0.006, 0.77)]]:
		_box(wet, Vector3(a.x, top + 0.002, a.z) + q[0], q[1], BLOOD)
	var old := _st(k, "dried")   # (what ran down its sides is old: only the gutter is fresh)
	for dr: Array in [[-0.62, 0.3], [-0.2, 0.5], [0.1, 0.22], [0.38, 0.62], [0.7, 0.36]]:
		_drip(old, Vector3(a.x + float(dr[0]), top, a.z + 0.472), Vector3(0, 0, 1), dr[1], 0.03)
	for dr: Array in [[-0.2, 0.42], [0.15, 0.25]]:
		_drip(old, Vector3(a.x + 1.002, top, a.z + float(dr[0])), Vector3(1, 0, 0), dr[1], 0.028)
		_drip(old, Vector3(a.x - 1.002, top, a.z - float(dr[0])), Vector3(-1, 0, 0), float(dr[1]) + 0.1, 0.028)
	_drip(old, Vector3(a.x - 0.4, top, a.z - 0.472), Vector3(0, 0, -1), 0.4, 0.03)
	# shackles
	var iron := _st(k, "iron")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bolt := Vector3(a.x + sx * 0.8, a.y + 0.84, a.z + sz * 0.475)
			_ring(iron, bolt + Vector3(0, 0, sz * 0.03), Vector3.UP, Vector3(0, 0, sz), 0.045, 0.012, IRON, 8, 4)
			var end := Vector3(a.x + sx * 0.92, a.y + 0.2, a.z + sz * 0.6)
			_chain(iron, bolt + Vector3(0, -0.04, sz * 0.06), end, IRON, 0.11, 0.013)
			_ring(iron, end + Vector3(sx * 0.03, -0.07, sz * 0.02), Vector3(sx, 0.4, 0).normalized(), Vector3(0, 0, 1), 0.07, 0.016, IRON_PALE, 10, 4)
	# the knife
	var kb := Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.BACK, -0.15)
	var kp := Vector3(a.x + 0.45, top - 0.03, a.z + 0.02)
	_block(iron, kp, Vector2(0.03, 0.004), kp + kb.y * 0.24, Vector2(0.036, 0.006), Color(0.34, 0.34, 0.37), kb)
	_box(iron, kp + kb.y * 0.25, Vector3(0.15, 0.02, 0.028), IRON_PALE, kb)
	_sweep(_st(k, "leather"), [kp + kb.y * 0.26, kp + kb.y * 0.31, kp + kb.y * 0.38], [0.016, 0.019, 0.015], 6, Color(0.2, 0.05, 0.04))
	_blob(iron, kp + kb.y * 0.395, Vector3.ONE * 0.022, IRON_PALE, {"lat": 4, "lon": 6})
	# a skull, and three black candles (their flames are coals: they flicker)
	_skull(k, Transform3D(Basis(Vector3.UP, 0.7), Vector3(a.x - 0.62, top + 0.118, a.z - 0.05)), 1.0)
	var wax := _st(k, "leather")
	for cd: Array in [[-0.2, -0.3, 0.2], [0.78, -0.3, 0.13], [-0.82, 0.3, 0.09]]:
		var cp := Vector3(a.x + float(cd[0]), top, a.z + float(cd[1]))
		var ch: float = cd[2]
		_lathe(wax, [[0.05, 0.0], [0.04, 0.012], [0.035, ch], [0.02, ch + 0.004], [0.0, ch - 0.004]], cp, 8, Color(0.07, 0.06, 0.065))
		_blob(_st(k, "coal"), cp + Vector3(0, ch + 0.03, 0), Vector3(0.011, 0.028, 0.011), Color(1, 0, 0), {"lat": 4, "lon": 6})


# A run of blood down a face that looks along `out`: wells out thin at `top`, runs `ln` down a little crooked,
# and ends in a fat bead. (It began at its full width, so a row of them read as a straight line with taffy hung
# from it: Ted, Nov 29.)
static func _drip(st: SurfaceTool, top: Vector3, out: Vector3, ln: float, w: float) -> void:
	var pts := []
	var radii := []
	var side := out.cross(Vector3.UP).normalized()
	var seed := top.x * 7.0 + top.z * 5.0 + ln * 9.0
	for q: Array in [[0.0, 0.2], [0.1, 0.5], [0.42, 0.4], [0.78, 0.5], [0.93, 1.0], [1.0, 0.45]]:
		var u: float = q[0]
		pts.append(top + Vector3(0, -ln * u, 0) + out * 0.004 + side * w * 0.9 * sin(u * 4.0 + seed) * u)
		radii.append(w * float(q[1]) * 0.8)
	_sweep(st, pts, radii, 5, BLOOD, {"squash": Vector2(1.0, 0.35), "side": side})


# The throne: black glass and iron and bone. A crown of obsidian blades up its back, six great bone claws
# curving over it from behind, a skull on each arm and a horned one over the sitter's head, a seat of torn
# blood-red leather, more skulls at its foot.
static func _throne(k: Dictionary) -> void:
	var obs := _st(k, "obsidian")
	var iron := _st(k, "iron")
	var bone := _st(k, "bone")
	var hide := _st(k, "leather")
	var ty := FLOOR + 0.18
	var red := Color(0.4, 0.045, 0.05)
	_block(obs, Vector3(0, ty - 0.01, -4.08), Vector2(1.05, 0.6), Vector3(0, ty + 0.1, -4.08), Vector2(0.98, 0.55), OBSIDIAN)
	_block(obs, Vector3(0, ty + 0.1, -4.03), Vector2(0.6, 0.41), Vector3(0, ty + 0.52, -4.03), Vector2(0.57, 0.39), OBSIDIAN)
	_block(obs, Vector3(0, ty + 0.1, -4.57), Vector2(0.73, 0.13), Vector3(0, ty + 2.3, -4.585), Vector2(0.6, 0.1), OBSIDIAN)
	# its crown: five blades, the middle one tallest; two more thrust out from its shoulders
	# (Ted, Nov 29: some "are not embedded properly". Every blade starts well INSIDE the back now, not on its
	# edge: the outer two of the crown stood half off its corners, and the shoulder blades' roots were out in
	# the air beside it.)
	for sp: Array in [[0.0, 0.17, 0.0, 1.75], [-0.3, 0.14, -0.42, 1.2], [0.3, 0.14, 0.42, 1.2], [-0.47, 0.1, -0.86, 0.72], [0.47, 0.1, 0.86, 0.72]]:
		_point(obs, Vector3(sp[0], ty + 2.05, -4.585), Vector3(sp[1], 0, 0), Vector3(0, 0, 0.09), Vector3(sp[2], ty + 2.3 + float(sp[3]), -4.56), OBSIDIAN, 5, Color(0.5, 0.03, 0.1))
	for sx: float in [-1.0, 1.0]:
		_point(obs, Vector3(sx * 0.42, ty + 1.72, -4.58), Vector3(0, 0.17, 0), Vector3(0, 0, 0.09), Vector3(sx * 1.2, ty + 2.35, -4.55), OBSIDIAN, 5, Color(0.5, 0.03, 0.1))
		_point(obs, Vector3(sx * 0.46, ty + 1.18, -4.58), Vector3(0, 0.14, 0), Vector3(0, 0, 0.09), Vector3(sx * 1.08, ty + 1.55, -4.55), OBSIDIAN, 5, Color(0.5, 0.03, 0.1))
	# the bone claws: three a side, rising from behind and curving in over the seat
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var pts := []
			var radii := []
			var tall := 3.1 - 0.55 * i
			var reach := 0.55 + 0.2 * i
			for j in 13:
				var u := j / 12.0
				pts.append(Vector3(sx * (0.86 + 0.13 * i + 0.55 * sin(u * PI) - 0.3 * u), ty + 0.02 + tall * sin(u * PI * 0.55), -4.6 + 0.04 * i + reach * u * u))
				radii.append((0.085 - 0.012 * i) * pow(1.0 - u, 0.8) + 0.005)
			_sweep(bone, pts, radii, 7, OLD_BONE, {"side": Vector3.BACK, "col": func(u: float) -> Color: return OLD_BONE.lerp(Color(0.9, 0.86, 0.72), u)})
	# arms: blocks of black glass, iron along the top with three spikes, a skull on the front of each
	for sx: float in [-1.0, 1.0]:
		_block(obs, Vector3(sx * 0.73, ty + 0.1, -4.065), Vector2(0.13, 0.37), Vector3(sx * 0.73, ty + 0.93, -4.065), Vector2(0.115, 0.35), OBSIDIAN)
		_box(iron, Vector3(sx * 0.73, ty + 0.94, -4.1), Vector3(0.26, 0.03, 0.66), IRON)
		for j in 3:
			var zz := -4.36 + 0.2 * j
			_point(iron, Vector3(sx * 0.82, ty + 0.955, zz), Vector3(0.03, 0, 0), Vector3(0, 0, 0.03), Vector3(sx * 0.9, ty + 1.16 + 0.05 * (j % 2), zz), IRON_PALE)
		_skull(k, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(sx * 0.73, ty + 1.07, -3.79)), 1.1)
	# the seat: a cushion of old red leather, slashed (the stuffing shows), and a studded back
	_blob(hide, Vector3(0, ty + 0.58, -4.0), Vector3(0.53, 0.085, 0.36), red, {"lat": 6, "lon": 16, "lump": 0.07, "seed": 2.0,
			"def": func(d: Vector3) -> float: return 1.0 + 0.22 * pow(absf(d.x * d.z) * 2.0, 1.5)})
	# (the slashes had lumps of stuffing showing in them, drawn in bone: striped, fat and pale. Sara's "beetlejuice
	# worms". Gone: a slash is a dark cut and nothing else.)
	for g: Array in [[-0.2, -3.95, 0.5, 0.17], [0.22, -4.08, -0.7, 0.13], [0.05, -3.8, 1.3, 0.09]]:
		var gb := Basis(Vector3.UP, g[2])
		_blob(_st(k, "soot"), Vector3(g[0], ty + 0.652, g[1]), Vector3(g[3], 0.016, 0.014), Color.BLACK, {"lat": 3, "lon": 8}, gb)
	_block(hide, Vector3(0, ty + 0.66, -4.445), Vector2(0.43, 0.035), Vector3(0, ty + 1.9, -4.46), Vector2(0.36, 0.03), red)
	for j in 12:
		var t := j / 11.0
		for sx: float in [-1.0, 1.0]:
			var p := Vector3(sx * lerpf(0.39, 0.325, t), ty + 0.72 + 1.12 * t, -4.412)
			_point(iron, p, Vector3(0.016, 0, 0), Vector3(0, 0.016, 0), p + Vector3(0, 0, 0.035), IRON_PALE)
	_drip(_st(k, "dried"), Vector3(0.15, ty + 1.7, -4.412), Vector3(0, 0, 1), 0.5, 0.022)   # (old blood, as on the walls)
	_drip(_st(k, "dried"), Vector3(-0.22, ty + 1.45, -4.414), Vector3(0, 0, 1), 0.34, 0.02)
	# the horned skull over the sitter's head
	var head := Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, ty + 2.22, -4.36))
	_skull(k, head, 1.9)
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var radii := []
		for j in 11:
			var u := j / 10.0
			pts.append(head * Vector3(sx * (0.13 + 0.34 * sin(u * 2.2)), 0.1 + 0.42 * u * u + 0.05 * u, -0.03 + 0.1 * sin(u * 2.5)))
			radii.append(0.05 * pow(1.0 - u, 0.8) + 0.004)
		_sweep(bone, pts, radii, 7, Color(0.3, 0.24, 0.18), {"col": func(u: float) -> Color: return Color(0.3, 0.24, 0.18).lerp(Color(0.08, 0.03, 0.03), u)})
	# at its foot: skulls and bones
	for sk: Array in [[-1.22, 0.1, -3.72, 0.5, 0.0], [-1.46, 0.1, -3.95, -0.7, 0.3], [-1.3, 0.27, -3.87, 1.6, -0.4], [1.3, 0.1, -3.78, -0.4, 0.2]]:
		_skull(k, Transform3D(Basis(Vector3.UP, sk[3]) * Basis(Vector3.BACK, sk[4]), Vector3(sk[0], ty + float(sk[1]) + 0.03, sk[2])), 1.0)
	_bone(bone, Vector3(1.05, ty + 0.03, -3.5), Vector3(1.55, ty + 0.03, -3.4), 0.022, OLD_BONE)
	_bone(bone, Vector3(1.2, ty + 0.06, -3.3), Vector3(1.42, ty + 0.05, -3.62), 0.02, OLD_BONE)
	_bone(bone, Vector3(-1.0, ty + 0.03, -3.48), Vector3(-1.5, ty + 0.03, -3.6), 0.022, OLD_BONE)


# The furnace against the left wall: a face of basalt and iron, its mouth full of coals behind hot iron teeth,
# two slit eyes burning over it; its hood narrows to the flue that becomes the chimney.
static func _furnace(k: Dictionary) -> void:
	var stone := _st(k, "stone")
	var iron := _st(k, "iron")
	var z := FURNACE_Z
	var xb := -(W * 0.5 - T) + 0.005   # the wall
	var xf := xb + 0.75                 # its front
	var xm := (xb + xf) * 0.5
	var dark := BASALT.darkened(0.1)
	_box(stone, Vector3(xm, FLOOR + 0.17, z), Vector3(0.75, 0.36, 1.7), dark)                 # sill
	for sz: float in [-1.0, 1.0]:
		_box(stone, Vector3(xm, FLOOR + 0.83, z + sz * 0.675), Vector3(0.748, 0.96, 0.35), BASALT)   # cheeks
	_box(stone, Vector3(xm, FLOOR + 1.56, z), Vector3(0.75, 0.5, 1.7), dark)                   # brow
	_box(_st(k, "soot"), Vector3(xb + 0.15, FLOOR + 0.83, z), Vector3(0.3, 0.96, 1.0), Color.BLACK)
	_block(stone, Vector3(xm, FLOOR + 1.81, z), Vector2(0.375, 0.85), Vector3(xb + 0.26, 3.1, z), Vector2(0.26, 0.4), BASALT, Basis(), false)
	_block(stone, Vector3(xb + 0.26, 3.1, z), Vector2(0.26, 0.4), Vector3(xb + 0.24, 4.6, z), Vector2(0.24, 0.34), dark, Basis(), false)
	# iron: a frame round the mouth, bands round the hood, rivets
	var y0 := FLOOR + 0.35
	var y1 := FLOOR + 1.31
	for sz: float in [-1.0, 1.0]:
		_box(iron, Vector3(xf + 0.012, (y0 + y1) * 0.5, z + sz * 0.53), Vector3(0.05, y1 - y0 + 0.14, 0.09), IRON)
	_box(iron, Vector3(xf + 0.014, y1 + 0.04, z), Vector3(0.055, 0.09, 1.16), IRON)
	_box(iron, Vector3(xf + 0.014, y0 - 0.04, z), Vector3(0.055, 0.09, 1.16), IRON)
	_box(iron, Vector3(xb + 0.3, 2.6, z), Vector3(0.62, 0.07, 1.26), IRON)
	_box(iron, Vector3(xb + 0.27, 3.6, z), Vector3(0.56, 0.07, 0.78), IRON)
	# teeth, hot at their tips
	# (Ted, Nov 29: "could use a little more texture". Each tooth was a plain four-sided point: now a forged
	# square bar on a riveted root plate, twisted as it tapers, curving out of the mouth, no two alike.)
	for row in 2:
		for i in (7 if row == 0 else 6):
			var tz := z - (0.42 if row == 0 else 0.35) + 0.14 * i
			var ln := (0.22 + 0.13 * absf(sin(i * 1.9))) if row == 0 else (0.17 + 0.11 * absf(sin(i * 2.3 + 1.0)))
			var dn := -1.0 if row == 0 else 1.0
			var yb := y1 if row == 0 else y0
			var tp := []
			var tr := []
			for j in 5:
				var u := j / 4.0
				tp.append(Vector3(xf + 0.015 + 0.05 * sin(u * 2.2), yb + dn * ln * u, tz + 0.012 * sin(i * 3.0 + row) * u))
				tr.append(maxf(0.042 * pow(1.0 - u, 0.7), 0.003))
			_sweep(iron, tp, tr, 4, IRON, {"hard": true, "twist": 1.1 * (1.0 if (i + row) % 2 == 0 else -1.0), "open": true, "side": Vector3.BACK,
					"col": func(u: float) -> Color: return Color(IRON.lerp(IRON_PALE, u), lerpf(1.0, 0.45, smoothstep(0.35, 1.0, u)))})
			_point(iron, Vector3(xf + 0.052, yb - dn * 0.045, tz), Vector3(0, 0.014, 0), Vector3(0, 0, 0.014), Vector3(xf + 0.075, yb - dn * 0.045, tz), IRON)
	# its eyes and brows
	for sz: float in [-1.0, 1.0]:
		var ey := Vector3(xf + 0.005, FLOOR + 1.58, z + sz * 0.38)
		_blob(_st(k, "coal"), ey, Vector3(0.025, 0.05, 0.15), Color(1, 0, 0), {"lat": 4, "lon": 8}, Basis(Vector3.RIGHT, sz * 0.4))
		# its brow: a heavy ridge of plates lapped like scales, drawn down hard over the eye, a row of studs
		# along it and three thorns standing off its outer end
		var bp := []
		var br := []
		for j in 9:
			var u := j / 8.0
			bp.append(ey + Vector3(0.035 + 0.035 * sin(u * PI), 0.0 + 0.25 * u * u + 0.03 * sin(u * PI), sz * (-0.24 + 0.52 * u)))
			br.append((0.02 + 0.038 * sin(minf(u * 1.5, 1.0) * PI * 0.62 + 0.3)) * (1.0 + 0.3 * (j % 2)))
		_sweep(iron, bp, br, 6, IRON, {"squash": Vector2(0.75, 1.15), "side": Vector3.RIGHT, "col": func(u: float) -> Color: return IRON.lerp(IRON_PALE, 0.5 + 0.5 * sin(u * 25.0))})
		for j in 4:
			var bq: Vector3 = bp[1 + j * 2]
			_point(iron, bq + Vector3(0.03, 0.0, 0.0), Vector3(0, 0.014, 0), Vector3(0, 0, 0.014), bq + Vector3(0.062, 0.0, 0.0), IRON_PALE)
		for j in 3:
			var bq: Vector3 = bp[5 + j]
			_point(iron, bq + Vector3(0.0, 0.03, 0.0), Vector3(0.02, 0, 0), Vector3(0, 0, 0.02), bq + Vector3(0.03, 0.12 + 0.04 * j, sz * 0.05), IRON_PALE)
		# and horns on the corners of its brow
		var pts := []
		var radii := []
		for j in 8:
			var u := j / 7.0
			pts.append(Vector3(xf - 0.1 + 0.1 * sin(u * 2.0), FLOOR + 1.8 + 0.55 * u, z + sz * (0.72 + 0.22 * sin(u * 2.6))))
			radii.append(0.06 * (1.0 - u) + 0.004)
		_sweep(iron, pts, radii, 4, IRON, {"hard": true, "twist": 2.0 * sz, "open": true})
	# the fire: coals heaped in the mouth
	_coals(k, Vector3(xf - 0.2, FLOOR + 0.36, z), 0.42, 14, 5.0, Vector3(0.42, 1.0, 1.0))


# Part of a turned shell, as a lathe would make it but only from angle a0 round to a1 (0 = +x, PI / 2 = +z):
# prof = [[radius, height], ...]. Skinned outside and in (`thick` apart), closed along its two upright edges.
static func _shell_part(st: SurfaceTool, xf: Transform3D, prof: Array, a0: float, a1: float, seg: int, col: Color, inner: Color, thick := 0.014) -> void:
	var at := func(r: float, y: float, a: float) -> Vector3:
		return xf * Vector3(cos(a) * r, y, sin(a) * r)
	for layer in (2 if thick > 0.0 else 1):
		var off := 0.0 if layer == 0 else -thick
		var sgn := 1.0 if layer == 0 else -1.0
		_grp(st)
		for i in prof.size() - 1:
			var r0: float = float(prof[i][0]) + off
			var r1: float = float(prof[i + 1][0]) + off
			var y0: float = prof[i][1]
			var y1: float = prof[i + 1][1]
			for j in seg:
				var b0 := lerpf(a0, a1, float(j) / seg)
				var b1 := lerpf(a0, a1, float(j + 1) / seg)
				var out := xf.basis * Vector3(cos((b0 + b1) * 0.5), 0.0, sin((b0 + b1) * 0.5)) * sgn
				_q(st, at.call(r0, y0, b0), at.call(r1, y1, b0), at.call(r1, y1, b1), at.call(r0, y0, b1), col if layer == 0 else inner, out)
	if thick > 0.0:
		_flat(st)
		for e: float in [a0, a1]:
			var out := xf.basis * Vector3(-sin(e), 0.0, cos(e)) * (1.0 if e == a1 else -1.0)
			for i in prof.size() - 1:
				_q(st, at.call(prof[i][0], prof[i][1], e), at.call(prof[i + 1][0], prof[i + 1][1], e), at.call(float(prof[i + 1][0]) - thick, prof[i + 1][1], e),
						at.call(float(prof[i][0]) - thick, prof[i][1], e), inner.lightened(0.1), out)


static func _prof_r(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		if y <= float(prof[i + 1][1]):
			return lerpf(prof[i][0], prof[i + 1][0], clampf((y - float(prof[i][1])) / (float(prof[i + 1][1]) - float(prof[i][1])), 0.0, 1.0))
	return prof[prof.size() - 1][0]


const MAIDEN := Vector3(2.95, FLOOR + 0.18, -4.0)
const MAIDEN_TURN := -PI * 0.25

# The iron maiden in the back corner, on the dais (Ted, Nov 29: "a bad-ass iron maiden, or something worse"):
# a riveted iron casket in the shape of a standing figure, both doors hanging open on a hedge of spikes as
# long as a forearm, more of them in the back; a horned mask for a head, coals behind its eyes; what is left
# of the last guest's arm hanging out of it, and what ran out of them on the floor. Solid (a box in build()).
static func _maiden(k: Dictionary) -> void:
	var iron := _st(k, "iron")
	var xf := Transform3D(Basis(Vector3.UP, MAIDEN_TURN), MAIDEN)
	var bas := xf.basis
	var skin := Color(0.24, 0.235, 0.26)
	var dark := Color(0.1, 0.06, 0.06)
	var gore := Color(0.4, 0.05, 0.03, 0.5)   # (the spikes' points: bloody, and still hot)
	_block(_st(k, "stone"), xf * Vector3(0, -0.01, 0), Vector2(0.56, 0.52), xf * Vector3(0, 0.1, 0), Vector2(0.5, 0.46), BASALT.darkened(0.2), bas)
	var body := xf * Transform3D(Basis(), Vector3(0, 0.1, 0))
	var prof := [[0.28, 0.0], [0.32, 0.14], [0.35, 0.6], [0.41, 1.1], [0.44, 1.45], [0.38, 1.62]]
	_shell_part(iron, body, prof, PI, TAU, 8, skin, dark)
	_lathe(iron, [[0.28, 0.0], [0.0, 0.004]], body.origin + Vector3(0, 0.012, 0), 12, dark, bas)       # its floor
	_lathe(iron, [[0.395, 1.6, true], [0.4, 1.66], [0.3, 1.73], [0.2, 1.76], [0.18, 1.86]], body.origin, 14, IRON, bas)   # shoulders and neck
	_lathe(iron, [[0.0, 1.6], [0.395, 1.6]], body.origin, 14, dark, bas)   # (seen from inside)
	var spike := func(home: Transform3D, a: float, y: float, ln: float) -> void:
		var dir := Vector3(cos(a), 0, sin(a))
		var r := _prof_r(prof, y) - 0.012
		_point(iron, home * (dir * r + Vector3(0, y, 0)), home.basis * Vector3(0, 0.02, 0), home.basis * dir.cross(Vector3.UP) * 0.02,
				home * (dir * (r - ln) + Vector3(0, y - 0.03, 0)), IRON_PALE, 4, gore)
	for row in 5:
		for c in 3:
			spike.call(body, PI + PI * (c + 0.5 + 0.25 * (row % 2)) / 3.5, 0.4 + row * 0.26, 0.2 + 0.05 * ((row + c) % 2))
	# the two doors
	for sx: float in [-1.0, 1.0]:
		var open := 1.25 if sx > 0.0 else 0.8
		var hinge := Vector3(sx * 0.41, 0, 0)
		var leaf := body * Transform3D(Basis(Vector3.UP, sx * open), hinge) * Transform3D(Basis(), -hinge)
		var a0 := 0.0 if sx > 0.0 else PI * 0.5
		var a1 := a0 + PI * 0.5
		var dprof := prof.slice(1)
		_shell_part(iron, leaf, dprof, a0, a1, 5, skin, dark)
		for row in 5:
			for c in 2:
				spike.call(leaf, lerpf(a0, a1, (c + 0.6 + 0.3 * (row % 2)) / 2.6), 0.36 + row * 0.27 + 0.06 * c, 0.24 + 0.06 * ((row + c) % 2))
		for band: float in [0.32, 0.88, 1.4]:   # (bands, riveted, and a hinge on each)
			var br := _prof_r(prof, band) + 0.012
			_shell_part(iron, leaf, [[br, band - 0.045], [br, band + 0.045]], a0, a1, 5, IRON_PALE, dark, 0.0)
			_box(iron, body * Vector3(sx * (br + 0.012), band, 0.0), Vector3(0.06, 0.13, 0.09), IRON, bas)
	for band: float in [0.32, 0.88, 1.4]:
		var br := _prof_r(prof, band) + 0.012
		_shell_part(iron, body, [[br, band - 0.045], [br, band + 0.045]], PI, TAU, 8, IRON_PALE, dark, 0.0)
	# its head: a mask with horns, coals for eyes, a grille of teeth
	var head := body * Transform3D(Basis(), Vector3(0, 2.02, 0))
	var mask := func(d: Vector3) -> float:
		return 1.0 + 0.16 * smoothstep(0.5, 0.95, d.dot(Vector3(0, -0.55, 0.83))) - 0.1 * smoothstep(0.85, 0.97, maxf(d.dot(Vector3(0.38, 0.1, 0.92)), d.dot(Vector3(-0.38, 0.1, 0.92))))
	_blob(iron, head.origin, Vector3(0.2, 0.25, 0.21), IRON, {"lat": 7, "lon": 12, "def": mask}, bas)
	for sx: float in [-1.0, 1.0]:
		_blob(_st(k, "coal"), head * Vector3(sx * 0.075, 0.03, 0.172), Vector3(0.034, 0.016, 0.02), Color(1, 0, 0), {"lat": 3, "lon": 6}, bas * Basis(Vector3.BACK, sx * 0.45))
		_sweep(iron, [head * Vector3(sx * 0.02, 0.05, 0.2), head * Vector3(sx * 0.09, 0.075, 0.185), head * Vector3(sx * 0.17, 0.11, 0.12)], [0.014, 0.02, 0.008], 4, IRON_PALE, {"hard": true})
		var hp := []
		var hr := []
		for j in 9:
			var u := j / 8.0
			hp.append(head * Vector3(sx * (0.15 + 0.3 * sin(u * 2.3)), 0.1 + 0.46 * u * u + 0.08 * u, -0.02 + 0.1 * sin(u * 2.6)))
			hr.append(0.055 * pow(1.0 - u, 0.8) + 0.004)
		_sweep(iron, hp, hr, 5, IRON, {"twist": 2.0 * sx, "col": func(u: float) -> Color: return IRON.lerp(IRON_PALE, u)})
	for i in 6:
		var tx := (i - 2.5) * 0.034
		_point(iron, head * Vector3(tx, -0.13, 0.2 - absf(tx) * 0.35), bas * Vector3(0.014, 0, 0), bas * Vector3(0, 0, 0.014), head * Vector3(tx, -0.22 - 0.03 * (i % 2), 0.21 - absf(tx) * 0.35), IRON_PALE)
	for j in 10:   # (a collar of spikes)
		var ca := TAU * j / 10.0
		var cd := Vector3(cos(ca), 0, sin(ca))
		_point(iron, body * (cd * 0.3 + Vector3(0, 1.72, 0)), bas * Vector3(0, 0.025, 0), bas * cd.cross(Vector3.UP) * 0.025, body * (cd * 0.47 + Vector3(0, 1.8, 0)), IRON_PALE)
	# what is left inside
	var bone := _st(k, "bone")
	var sh := body * Vector3(0.08, 1.0, 0.16)
	var el := body * Vector3(0.14, 0.66, 0.42)
	var wr := body * Vector3(0.1, 0.33, 0.52)
	_bone(bone, sh, el, 0.02, OLD_BONE)
	_bone(bone, el, wr, 0.016, OLD_BONE)
	for f in 4:
		_point(bone, wr + bas * Vector3(0.012 * (f - 1.5), -0.01, 0), bas * Vector3(0.007, 0, 0), bas * Vector3(0, 0, 0.007), wr + bas * Vector3(0.016 * (f - 1.5), -0.1 - 0.02 * (f % 2), 0.02), OLD_BONE)
	# (Ted, Nov 29: the pool inside "just looks shiny and waxy. Needs work like the rest of the blood": it is a
	# thin dried crust now, ragged at its edge, and so is what ran out over the plinth)
	var old := _st(k, "dried")
	_blob(old, body * Vector3(0.0, 0.018, 0.02), Vector3(0.25, 0.01, 0.25), BLOOD.darkened(0.25), {"lat": 3, "lon": 12, "lump": 0.24, "seed": 4.0})
	_drip(old, xf * Vector3(0.12, 0.1, 0.462), bas * Vector3(0, 0, 1), 0.09, 0.03)
	_drip(old, xf * Vector3(-0.2, 0.1, 0.462), bas * Vector3(0, 0, 1), 0.07, 0.024)


# An iron pew: slats studded with points to sit on, a back of twisted bars with spikes facing the sitter,
# spear-headed posts. Stands on xf's origin, faces its +z.
static func _pew(k: Dictionary, xf: Transform3D, width: float) -> void:
	var st := _st(k, "iron")
	var bas := xf.basis
	var half := width * 0.5
	for sx: float in [-1.0, 1.0]:
		var x := sx * (half - 0.04)
		_sweep(st, [xf * Vector3(x, 0, -0.25), xf * Vector3(x, 0.5, -0.26), xf * Vector3(x, 0.95, -0.28), xf * Vector3(x, 1.32, -0.3)], [0.03, 0.028, 0.026, 0.024], 4, PEW, {"hard": true, "twist": 3.0})
		_point(st, xf * Vector3(x, 1.32, -0.3), bas * Vector3(0.05, 0, 0), bas * Vector3(0, 0, 0.022), xf * Vector3(x, 1.6, -0.3), IRON_PALE)
		_point(st, xf * Vector3(x, 1.37, -0.3), bas * Vector3(0.022, 0, 0), bas * Vector3(0, 0.03, 0), xf * Vector3(x + sx * 0.1, 1.45, -0.3), IRON_PALE)
		_sweep(st, [xf * Vector3(x, 0, 0.22), xf * Vector3(x, 0.47, 0.2)], [0.028, 0.026], 4, PEW, {"hard": true})
		_sweep(st, [xf * Vector3(x, 0.47, 0.2), xf * Vector3(x, 0.7, 0.19), xf * Vector3(x, 0.74, 0.1), xf * Vector3(x, 0.72, -0.27)], [0.022, 0.022, 0.022, 0.022], 4, PEW, {"hard": true, "twist": 1.5})
		_point(st, xf * Vector3(x, 0.71, 0.19), bas * Vector3(0.022, 0, 0), bas * Vector3(0, 0.022, 0), xf * Vector3(x, 0.74, 0.32), IRON_PALE)
		_box(st, xf * Vector3(x, 0.025, -0.02), Vector3(0.05, 0.035, 0.54), PEW, bas)
	for i in 4:
		var z := -0.19 + i * 0.125
		_box(st, xf * Vector3(0, 0.468, z), Vector3(width - 0.1, 0.022, 0.09), PEW if i % 2 == 0 else IRON_PALE, bas)
		var n := int(width / 0.24)
		for j in n:
			var x := -half + 0.12 + (width - 0.24) * j / maxf(n - 1, 1) + (0.04 if i % 2 == 1 else 0.0)
			_point(st, xf * Vector3(x, 0.479, z), bas * Vector3(0.017, 0, 0), bas * Vector3(0, 0, 0.017), xf * Vector3(x, 0.535, z), IRON_PALE)
	_box(st, xf * Vector3(0, 1.22, -0.296), Vector3(width - 0.1, 0.045, 0.034), PEW, bas)
	_box(st, xf * Vector3(0, 0.66, -0.266), Vector3(width - 0.1, 0.04, 0.034), PEW, bas)
	var bars := int(width / 0.2)
	for j in bars:
		var x := -half + 0.16 + (width - 0.32) * j / maxf(bars - 1, 1)
		_sweep(st, [xf * Vector3(x, 0.66, -0.266), xf * Vector3(x, 0.94, -0.28), xf * Vector3(x, 1.22, -0.296)], [0.013, 0.013, 0.013], 4, PEW, {"hard": true, "twist": 4.0, "open": true})
		_point(st, xf * Vector3(x, 0.88 + 0.12 * (j % 2), -0.275), bas * Vector3(0.018, 0, 0), bas * Vector3(0, 0.018, 0), xf * Vector3(x, 0.89 + 0.12 * (j % 2), -0.17), IRON_PALE)
		_point(st, xf * Vector3(x, 1.24, -0.296), bas * Vector3(0.02, 0, 0), bas * Vector3(0, 0, 0.016), xf * Vector3(x, 1.36 + 0.07 * (j % 2), -0.296), IRON_PALE)


# The pillars: an iron band round each, a chain and shackle hanging from the two by the door, a skull spiked
# to the two by the throne. (Ted, Nov 29, third look: "still almost too nice. Maybe we add something to the top
# that's more spikey? Maybe one of them is completely broken in half": each wears a crown of iron thorns under
# its head and four on its band, and the one by the door on the right has snapped: a stump, its top hanging
# from the roof, the piece between lying by the wall, and the fire that was in its cracks bare in the break.)
const BROKEN_PILLAR := Vector3(2.4, 0.0, 2.8)
const PILLAR_STUMP := 1.15     # where the stump's break begins (above the pillar's foot)...
const PILLAR_HANG := 2.12      # ...and the hanging half's
const PILLAR_DRUM := Vector3(3.12, FLOOR + 0.266, 2.22)   # the fallen piece (a box in build())
const PILLAR_DRUM_TURN := 0.45


static func _pillars(k: Dictionary) -> void:
	var st := _st(k, "iron")
	var ash := Color(0.56, 0.51, 0.45)
	var dark := BASALT.lightened(0.05)
	var turn := Basis(Vector3.UP, PI / 8.0)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.6, 2.8]:
			# (they were square brick, the walls' own colour, in a dark room: nobody saw them. Eight-sided now,
			# of pale ashen stone on a black foot under a black head, fire in their cracks: PARTS mode 11)
			var foot := Vector3(sx * 2.4, FLOOR - 0.02, z)
			var broken := is_equal_approx(sx * 2.4, BROKEN_PILLAR.x) and is_equal_approx(z, BROKEN_PILLAR.z)
			_lathe(_st(k, "stone"), [[0.4, 0.0, true], [0.4, 0.2, true], [0.33, 0.3, true]], foot, 8, dark, turn)
			if broken:
				_lathe(_st(k, "pillar"), [[0.3, 0.3, true], [0.285, 0.36], [0.274, PILLAR_STUMP]], foot, 8, ash, turn)
				_snapped(k, "pillar", foot, PILLAR_STUMP, 1.0, turn, 0.274, ash, 1.0)
				_lathe(_st(k, "pillar"), [[0.266, PILLAR_HANG, true], [0.262, 3.0], [0.3, 3.1, true]], foot, 8, ash, turn)
				_snapped(k, "pillar", foot, PILLAR_HANG, -1.0, turn, 0.266, ash, 3.0)
				var lie := Basis(Vector3.UP, PILLAR_DRUM_TURN) * Basis(Vector3.BACK, PI * 0.5) * turn
				_lathe(_st(k, "stone"), [[0.0, -0.3, true], [0.266, -0.3, true], [0.266, 0.2, true]], PILLAR_DRUM, 8, ash.darkened(0.1), lie)
				_snapped(k, "stone", PILLAR_DRUM, 0.2, 1.0, lie, 0.266, ash.darkened(0.1), 5.0)
			else:
				_lathe(_st(k, "pillar"), [[0.3, 0.3, true], [0.285, 0.36], [0.27, 1.6], [0.262, 3.0], [0.3, 3.1, true]], foot, 8, ash, turn)
			_lathe(_st(k, "stone"), [[0.3, 3.1, true], [0.39, 3.22, true], [0.39, 3.37, true], [0.0, 3.37, true]], foot, 8, dark, turn)
			# the crown of thorns under its head: eight forged spikes raking out and down
			for j in 8:
				var a := TAU * j / 8.0
				var dir := Vector3(cos(a), 0, sin(a))
				_point(st, foot + dir * 0.37 + Vector3(0, 3.29, 0), Vector3(0, 0.055, 0), dir.cross(Vector3.UP) * 0.05,
						foot + dir * (0.6 + 0.12 * (j % 2)) + Vector3(0, 3.06 - 0.12 * (j % 2), 0), IRON, 4, IRON_PALE)
			var c := Vector3(sx * 2.4, 2.25, z)
			_box(st, c, Vector3(0.6, 0.09, 0.6), IRON)
			for j in 4:
				var a := TAU * (j + 0.5) / 4.0
				var dir := Vector3(cos(a), 0, sin(a))
				_point(st, c + dir * 0.4, Vector3(0, 0.04, 0), dir.cross(Vector3.UP) * 0.04, c + dir * 0.64 + Vector3(0, 0.06, 0), IRON, 4, IRON_PALE)
			var inn := Vector3(-sx, 0, 0)
			_ring(st, c + inn * 0.33 + Vector3(0, -0.02, 0), Vector3.UP, Vector3.BACK, 0.045, 0.012, IRON_PALE, 8, 4)
			if z > 0.0:
				var end := c + inn * 0.34 + Vector3(0, -0.7, 0)
				_chain(st, c + inn * 0.34 + Vector3(0, -0.06, 0), end, IRON, 0.1, 0.012)
				_ring(st, end + Vector3(0, -0.07, 0), Vector3.UP, Vector3.BACK, 0.07, 0.016, IRON_PALE, 10, 4)
			else:
				_point(st, c + inn * 0.3 + Vector3(0, -0.45, 0), Vector3(0, 0.03, 0), Vector3(0, 0, 0.03), c + inn * 0.52 + Vector3(0, -0.4, 0), IRON_PALE)
				_skull(k, Transform3D(Basis(Vector3.UP, -sx * PI * 0.5) * Basis(Vector3.RIGHT, 0.25), c + inn * 0.4 + Vector3(0, -0.4, 0)), 1.15)


# Where an eight-sided shaft made by _lathe (same `at`, `bas`, radius) has snapped off at height y: a ragged
# crown of stone going on `dir` (1 up, -1 down) and, inside it, the break: coals.
static func _snapped(k: Dictionary, bucket: String, at: Vector3, y: float, dir: float, bas: Basis, r: float, col: Color, seed: float) -> void:
	var st := _st(k, bucket)
	var coal := _st(k, "coal")
	var up := bas.y.normalized()
	var ring := []
	var jag := []
	for j in 8:
		var a := TAU * j / 8.0
		var d := (bas.x.normalized() * cos(a) + bas.z.normalized() * sin(a))
		ring.append(at + d * r + up * y)
		jag.append(at + d * r * 0.93 + up * (y + dir * (0.05 + 0.32 * absf(sin(j * 2.4 + seed)))))
	var mid := at + up * (y + dir * 0.09)
	_flat(st)
	_flat(coal)
	for j in 8:
		var j1 := (j + 1) % 8
		_q(st, ring[j], ring[j1], jag[j1], jag[j], col, (ring[j] + ring[j1]) * 0.5 - at - up * y)
		_t(coal, jag[j], jag[j1], mid, Color(0.5, 0, 0), up * dir)


# Runes on the inner walls (some of them bleed) and blood where it was spilled.
static func _decals(k: Dictionary) -> void:
	var runes := _st(k, "decal_rune")
	var hw := W * 0.5 - T - 0.008
	var hd := D * 0.5 - T - 0.008
	# [middle, the wall's normal, runes across, rows, width, height, the share of the height the runes take]
	var panels := [
		[Vector3(-2.5, 2.3, -hd), Vector3(0, 0, 1), 3, 2, 1.08, 1.7, 0.56],
		[Vector3(2.5, 2.3, -hd), Vector3(0, 0, 1), 3, 2, 1.08, 1.7, 0.56],
		[Vector3(hw, 2.45, 0.5), Vector3(-1, 0, 0), 6, 1, 2.16, 1.3, 0.37],
		[Vector3(-hw, 2.3, -1.25), Vector3(1, 0, 0), 3, 2, 1.0, 1.7, 0.56],
		[Vector3(-2.6, 2.3, hd), Vector3(0, 0, -1), 3, 2, 1.08, 1.7, 0.56],
		[Vector3(2.6, 2.3, hd), Vector3(0, 0, -1), 3, 2, 1.08, 1.7, 0.56],
		[Vector3(0.0, 5.55, -hd), Vector3(0, 0, 1), 1, 1, 1.5, 2.0, 0.999],
		[Vector3(0.0, 5.3, hd), Vector3(0, 0, -1), 4, 1, 1.9, 1.5, 0.42],
	]
	for i in panels.size():
		var p: Array = panels[i]
		_decal(runes, p[0], p[1], p[4], p[5], Color((i * 13 + 3) / 255.0, float(p[2]) / 16.0, float(p[3]) / 16.0, p[6]))
	var blood := _st(k, "decal_blood")
	var up := Vector3.UP
	var spots := [
		[Vector3(ALTAR.x - 0.1, ALTAR.y + 0.9445, ALTAR.z), up, 1.75, 0.82, 7],
		[Vector3(1.5, FLOOR + 0.006, 3.3), up, 1.3, 1.3, 21],
		[Vector3(-0.3, FLOOR + 0.186, -3.5), up, 1.2, 0.9, 33],
		[Vector3(-1.75, FLOOR + 0.006, -2.4), up, 0.9, 0.9, 45],
		[Vector3(1.9, FLOOR + 0.006, -2.4), up, 0.7, 0.7, 57],
		[Vector3(hw, 0.875, -1.3), Vector3(-1, 0, 0), 1.2, 1.75, 69],   # (on the wall: taller than wide, so it runs)
		[MAIDEN + Vector3(-0.3, 0.006, 0.3), up, 1.5, 1.5, 81],
		[Vector3(-1.2, 1.3, hd), Vector3(0, 0, -1), 0.0, 0.0, 0],
	]
	for s: Array in spots:
		if float(s[2]) > 0.0:
			_decal(blood, s[0], s[1], s[2], s[3], Color(float(s[4]) / 255.0, 0, 0))


# A flat picture `w` x `h` centred on `c`, facing along `n`. UV (0, 0) is its top left as you look at it.
static func _decal(st: SurfaceTool, c: Vector3, n: Vector3, w: float, h: float, col: Color) -> void:
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	var right := (-n).cross(up).normalized()
	var tl := c - right * w * 0.5 + up * h * 0.5
	var tr := c + right * w * 0.5 + up * h * 0.5
	var br := c + right * w * 0.5 - up * h * 0.5
	var bl := c - right * w * 0.5 - up * h * 0.5
	_flat(st)
	st.set_uv2(Vector2(w, h))   # (its size in metres: the shader draws the runs of blood to scale)
	_t(st, tl, tr, br, col, n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
	_t(st, tl, br, bl, col, n, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))
	st.set_uv2(Vector2.ZERO)
