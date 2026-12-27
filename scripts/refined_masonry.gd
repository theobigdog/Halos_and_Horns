# The dungeon's walls, rebuilt (Ted, Dec 1, on the bought-in art: "It may be a big job, but it needs to be done, either
# way"). The first lot of what was still KayKit: every straight, corner, window, door, barred, scaffolded and broken
# wall. Same sizes, same profile (a plinth, a waist, a coping), same openings, so old maps fit and play as they did.
#
# Walls are laid by the hundred, so the stone is the shader's work, not triangles: random ashlar in courses, each
# block its own tone, chipped edges, sunk mortar, damp and moss low down. Modelled: the plinth and coping with their
# chamfers, dressed stones round the openings, doors, bars, shutters, scaffolds.
#
#   _walls(k, arms)   wall along each arm out from the middle: [direction, length]
#   _panel(...)       one side of a stretch of wall with openings cut out of it, and their reveals
# The rest of the dungeon's building pieces are refined_stonework.gd's.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const Grain = preload("res://scripts/board_grain.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const G = preload("res://scripts/stone_glsl.gd")
const MZ = preload("res://scripts/moss_glsl.gd")

static var live := true

const STONE := Color(0.5, 0.5, 0.5)
const DARK := Color(0.33, 0.335, 0.35)
const OAK := Color(0.38, 0.25, 0.15)
const IRON := Color(0.16, 0.16, 0.17)
const HALF := 0.18
const LO := 0.38
const HI := 2.4
# the wall's outline: [height, half depth]
const FOOT := [[0.0, 0.375], [0.19, 0.375], [0.24, 0.345], [0.38, 0.18]]
const COPE := [[2.4, 0.18], [2.53, 0.345], [2.58, 0.375], [2.95, 0.375], [3.0, 0.34]]

const BUILDERS := {
	"dungeon/wall": "_piece", "dungeon/wall_half": "_piece", "dungeon/wall_endcap": "_piece", "dungeon/wall_half_endcap": "_piece",
	"dungeon/wall_corner": "_piece", "dungeon/wall_corner_small": "_piece", "dungeon/wall_Tsplit": "_piece", "dungeon/wall_crossing": "_piece",
	"dungeon/wall_doorway": "_piece", "dungeon/wall_doorway_scaffold": "_piece", "dungeon/wall_arched": "_piece",
	"dungeon/wall_archedwindow_open": "_piece", "dungeon/wall_archedwindow_gated": "_piece", "dungeon/wall_archedwindow_gated_scaffold": "_piece",
	"dungeon/wall_window_open": "_piece", "dungeon/wall_window_open_scaffold": "_piece", "dungeon/wall_window_closed": "_piece",
	"dungeon/wall_window_closed_scaffold": "_piece", "dungeon/wall_gated": "_piece", "dungeon/wall_scaffold": "_piece",
	"dungeon/wall_corner_scaffold": "_piece", "dungeon/wall_cracked": "_piece", "dungeon/wall_broken": "_piece",
	"dungeon/wall_pillar": "_piece", "dungeon/wall_shelves": "_piece", "dungeon/wall_sloped": "_piece", "dungeon/wall_half_endcap_sloped": "_piece",
	"dungeon/wall_Tsplit_sloped": "_piece", "dungeon/wall_corner_gated": "_piece", "dungeon/wall_open_scaffold": "_piece",
	"dungeon/wall_doorway_sides": "_piece", "dungeon/wall_doorway_Tsplit": "_piece",
}


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// Condition (note #25, Dec 18; as refined_village_a.gd's): 0 as it is; -1 pristine (no moss, damp, runs, cracks or
// knocked corners, a polished dressed face); +1 decrepit (soot, char, open joints, settlement cracks, more broken)
uniform float cond = 0.0;
varying vec3 lp;
varying vec3 ln;
varying flat vec3 shift;   // where the piece stands, along its own axes: one bond of stone runs on from piece to piece (flat, Dec 23: on a wall at an odd metre the rounding of it flipped from pixel to pixel, in stripes)
""" + G.LIB + MZ.LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// decay (cond > 0, refined_village_a.gd): soot streaks rising, darkest high up; char in patches crazed into blocks
float soot_of(vec2 qs, float y) {
	return smoothstep(0.35, 0.85, vn(vec2(qs.x * 1.8, y * 0.22) + 3.0) * 0.7 + vn(vec2(qs.x * 6.0, y * 0.5) + 8.0) * 0.3) * smoothstep(0.2, 2.6, y);
}
float char_of(vec2 qs) { return smoothstep(0.6, 0.7, vn(qs * 0.55 + 40.0) * 0.75 + vn(qs * 3.0 + 41.0) * 0.25); }
vec3 charred(vec2 qs, float fine) {
	vec2 g = qs * vec2(11.0, 7.0);
	vec2 f = fract(g + vec2(0.5 * floor(g.y), 0.0));
	float seam = 1.0 - smoothstep(0.0, 0.1, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	return vec3(0.06, 0.055, 0.05) * (0.7 + 0.6 * fine) * (1.0 - 0.6 * seam) + vec3(0.05, 0.05, 0.055) * (1.0 - seam) * h21(floor(g) + 2.0);
}
float sn(vec2 p) { return vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p) * 0.65 + vn(p * 2.3 + 11.0) * 0.35; }   // (turned, two sizes: no square blotches)
// round spots on a jittered grid (pits, grit): value noise cut at a threshold makes blocky crosses that read as camouflage
float dots(vec2 p, float share, float r0, float r1) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float o = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float h = h21(c + 17.0);
			if (h < share) {
				vec2 at = vec2(h21(c + 3.1), h21(c + 8.7)) + vec2(float(x), float(y));
				float r = mix(r0, r1, h21(c + 5.3));
				vec2 dd = (f - at) * vec2(1.0, 0.8 + 0.4 * h);
				o = max(o, smoothstep(r, r * 0.45, length(dd)));
			}
		}
	}
	return o;
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	vec3 o = MODEL_MATRIX[3].xyz;
	shift = vec3(dot(o, MODEL_MATRIX[0].xyz) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), o.y / length(MODEL_MATRIX[1].xyz), dot(o, MODEL_MATRIX[2].xyz) / dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
}
void fragment() {
	vec3 col = COLOR.rgb;
	vec3 an = abs(ln);
	bool flatp = an.y > 0.75;
	float pr = max(-cond, 0.0);                 // pristine (heaven)
	float dc = max(cond, 0.0);                  // decrepit (hell)
	float keep = 1.0 - step(cond, -0.01);       // 0 in heaven: no weather, no damage
	// (Ted, Dec 1: an extended wall looked "copy-pasted". The stones are placed by where the piece stands, so a row of
	// walls is one long bond, and by how far off its line it is, so no two walls, or faces of one, are alike)
	vec3 sp = lp + vec3(shift.x, 0.0, shift.z);
	vec2 q = flatp ? sp.xz : (an.x > an.z + 0.002 ? sp.zy : sp.xy);
	float line = floor((an.x > an.z + 0.002 ? shift.x : shift.z) * 0.5 + 0.5) * 7.0 + floor(shift.y / 1.5 + 0.5) * 17.0 + ((an.x > an.z + 0.002 ? ln.x : ln.z) < 0.0 && !flatp ? 5.0 : 0.0);
	q.x += line * 0.37;
	float n = vn(q * 1.7) * 0.6 + vn(q * 6.3) * 0.4;
	float px = max(fwidth(q.x), fwidth(q.y));
	// (Ted, Dec 6: walls "flicker" and their tops show streaks. At a glancing angle a pixel covers many of the finest
	// cells, and the pits, grain and mortar turned into crawling specks. Each detail fades to its average before it
	// gets smaller than a couple of pixels.)
	float fine = mix(0.5, vn(q * 42.0), 1.0 - smoothstep(0.004, 0.012, px));
	// (Ted, Dec 6: a wall "flickers" and its top shows streaks, at dusk. Relief finer than a pixel or two caught the low
	// sun on faces turned away from it as random lit specks that crawled as the camera moved. Fine relief now fades out
	// before it gets that small, and no bump may tip the surface more than about 30 degrees)
	float fk = 1.0 - smoothstep(0.0015, 0.005, px);
	float height = fine * 0.003 * fk;
	float cav = 0.0;                            // 1 down in a joint
	if (COLOR.a > 0.3) {
		// (the colour's alpha: 1 a wall; 0.75 courses at every height; 0.5 one piece of stone: refined_stonework.gd)
		bool wallk = COLOR.a > 0.9;
		bool rows = COLOR.a > 0.6;
		// courses of cut blocks, some split in two; on the plinth and the coping long single ones
		bool big = wallk && (lp.y < 0.385 || lp.y > 2.39);
		float ch = big ? 10.0 : 0.2525;
		float yy = big ? 0.5 : (q.y - 0.38) / ch;
		vec2 p = q + (vec2(vn(q * 3.1), vn(q * 3.1 + 7.0)) - 0.5) * 0.02;
		float row = (big ? (lp.y < 1.0 ? 31.0 : 47.0) : floor(yy));
		float brow = row + line;
		float w = big ? 0.75 : 0.375 + 0.125 * step(0.5, h21(vec2(brow, 2.0)));
		float x = p.x / w + (big ? 0.0 : 0.5 * mod(row, 2.0));
		float i = floor(x);
		vec2 f = vec2(fract(x), big ? 0.5 : fract((p.y - 0.38) / ch));
		float d = min(f.x, 1.0 - f.x) * w;
		if (!big) { d = min(d, min(f.y, 1.0 - f.y) * ch); }
		float id = h21(vec2(i, brow) + 3.0);
		float s = h21(vec2(i, brow) + 19.0);
		if (!big && s > 0.8) { d = min(d, abs(f.y - 0.5) * ch); id = fract(id + step(0.5, f.y) * 0.37); }
		else if (!big && s < 0.14) { d = min(d, abs(f.x - 0.45) * w); id = fract(id + step(0.45, f.x) * 0.41); }
		if (!rows) { d = 1.0; id = 0.2; }
		float chip = (fine - 0.5) * 0.008 + (vn(q * 13.0) - 0.5) * 0.012;
		float face = mix(smoothstep(0.004, 0.016 + px, d + chip), 0.88, smoothstep(0.008, 0.035, px));
		cav = 1.0 - face;
		// (Ted, Dec 6: "too cartoony". Blocks of one stone differ a little in tone and warmth, never by a whole colour
		// as the old beige and blue ones did; each is mottled at three sizes and weathered darker toward its arrises)
		vec3 stone = col * (0.82 + 0.3 * id) * (0.82 + 0.28 * n) * (0.92 + 0.14 * fine);
		stone *= mix(vec3(1.0), vec3(1.05, 1.0, 0.92), smoothstep(0.55, 1.0, fract(id * 7.7)) * 0.8);
		stone *= mix(vec3(1.0), vec3(0.95, 0.98, 1.03), smoothstep(0.6, 1.0, fract(id * 13.1)) * 0.7);
		float mot = vn(q * 11.0 + id * 9.0) * 0.55 + vn(q * 23.0 + 4.0) * 0.45;
		stone *= 0.88 + 0.24 * mix(0.5, mot, 1.0 - smoothstep(0.004, 0.015, px));
		stone *= 1.0 - 0.08 * (1.0 - smoothstep(0.0, 0.12, d)) * (rows ? 1.0 : 0.0);
		// (Ted, Dec 6: "too cartoony". A stone grain picture under the maths, each stone its own patch of it)
		float tx = mix(0.5, vn(q * 13.0 + id * 7.3) * 0.4 + vn(q * 36.0 + s * 5.1) * 0.35 + vn(q * 88.0) * 0.25, 1.0 - smoothstep(0.003, 0.012, px));   // (Dec 14, Ted: the castle stone picture "is awful... completely removed from modeling": a fine grain of its own, no blotches)
		stone *= 0.88 + 0.24 * tx;
		height += (tx - 0.5) * 0.0025 * face * (1.0 - smoothstep(0.004, 0.02, px));
		float pit = dots(q * 31.0, 0.06 + 0.3 * fract(id * 5.3), 0.12, 0.3) * (1.0 - smoothstep(0.004, 0.012, px));   // (Ted, Dec 6: at 24 a metre they read as camouflage blots)
		stone *= 1.0 - 0.16 * pit * keep;
		// lime mortar, sandy and pale, but sunk behind the faces and in their shadow
		col = mix(mix(col, vec3(0.56, 0.52, 0.45), 0.55) * 0.5 * (0.8 + 0.4 * fine), stone, face);
		height += face * 0.016 + smoothstep(0.01, 0.07, d) * 0.005 - pit * 0.0025 * face * fk;
		// cracks: some stones are broken right through, in straight runs with hard corners; a few scrapes
		float ch3 = h21(vec2(id * 91.0, s * 37.0));
		float want = rows ? step(0.86 - 0.3 * dc, ch3) : smoothstep(0.62 - 0.2 * dc, 0.68 - 0.2 * dc, vn(q * 0.9 + 31.0));
		want *= keep;
		if (want > 0.0 && px < 0.03) {
			float crk = st_crack(q + (rows ? ch3 * 40.0 : 0.0), big ? 2.6 : (rows ? 3.6 : 1.7), big ? 0.25 : (rows ? 0.4 : 0.3), (rows ? 0.007 : 0.011) + px * 0.5) * want * face;
			col *= 1.0 - 0.45 * crk;
			height -= crk * 0.009;
		}
		vec2 ga = st_gash(q + 4.0) * face * (1.0 - smoothstep(0.006, 0.02, px)) * keep;
		col *= 1.0 + 0.08 * ga.x * (ga.y > 0.0 ? 1.0 : -0.9);
		height -= ga.x * 0.002;
		if (cond > 0.0) {
			// hell: the joints open and dark, and a settlement crack along a wandering line (stepping course to
			// course through the joints) splits the stones it crosses
			col = mix(col, col * 0.4, (1.0 - face) * 0.6 * cond);
			height -= (1.0 - face) * 0.004 * cond;
			float path = 1.0 - smoothstep(0.015, 0.05, abs(vn(q * 0.75 + 21.0) - 0.5));
			col = mix(col, col * 0.18, path * (1.0 - face) * cond);
			float sc = st_crack(q * 0.7 + 3.0, 2.2, 0.55, 0.004 + px * 0.5) * path;
			col *= 1.0 - 0.6 * sc * cond;
			height -= (path * (1.0 - face) * 0.006 + sc * 0.006) * cond;
		}
		// a corner knocked off here and there
		if (rows && !big) {
			vec2 cr = vec2(min(f.x, 1.0 - f.x) * w, min(f.y, 1.0 - f.y) * ch);
			float cut = 0.075 * step(0.62 - 0.25 * dc, fract(ch3 * 7.3 + (f.x > 0.5 ? 0.5 : 0.0) + (f.y > 0.5 ? 0.27 : 0.0))) - (cr.x + cr.y * 1.2) + (fine - 0.5) * 0.012;
			float nb = smoothstep(0.0, 0.004 + px, cut) * face * keep;
			col *= 1.0 - 0.3 * nb;
			height -= nb * 0.012 * fk;
		}
		float low = smoothstep(0.9 + 0.6 * dc, 0.0, lp.y + 0.35 * (n - 0.5)) * keep;
		col *= 1.0 - 0.28 * low;                                                       // damp
		float moss = smoothstep(0.53 - 0.08 * dc, 0.7, sn(q * 3.7 + 5.0) + 0.16 * sn(q * 17.0 + 3.0)) * (0.6 * low + 0.45 * (1.0 - face) * smoothstep(1.6, 0.4, lp.y));
		if (ln.y > 0.6) { moss = max(moss, smoothstep(0.52, 0.7, sn(q * 2.9 + 9.0) + 0.14 * sn(q * 17.0 + 3.0)) * 0.5); }
		moss *= keep;
		float mh;   // (Dec 14: fuzzy, moss_glsl.gd)
		vec4 mz = moss_fuzz(q, moss, px, vec3(0.16, 0.21, 0.09), vec3(0.27, 0.31, 0.13), mh);
		col = mix(col, mz.rgb, mz.a * 0.8);
		height += mh * 0.8;
		float run =smoothstep(0.62, 0.85, vn(vec2(q.x * 4.0, q.y * 0.4 + 3.0))) * smoothstep(1.2, 2.4, lp.y) * step(lp.y, 2.41) * (wallk ? 1.0 : 0.0) * keep;
		col *= 1.0 - 0.25 * run;                                                       // what has run down from the coping
		// rain-washed and dirt-streaked: faint vertical streaks over the whole face, a little lighter high up
		float stk = vn(vec2(q.x * 6.0 + line, q.y * 0.3)) * 0.6 + mix(0.5, vn(vec2(q.x * 17.0, q.y * 0.6 + 2.0)), 1.0 - smoothstep(0.01, 0.03, px)) * 0.4;
		col *= mix(0.86 + 0.24 * stk, 1.0, pr) * (0.95 + 0.08 * smoothstep(0.6, 2.2, lp.y));
		if (cond > 0.0 && !flatp) {
			col *= 1.0 - 0.6 * soot_of(q, lp.y) * cond;
			col = mix(col, charred(q, fine), char_of(q) * 0.8 * cond);
		}
		if (COLOR.a < 0.45) {
			// (Dec 14) a break's own face (alpha 0.4: refined_rubble.gd `_broken`): the stone's inside, paler and warmer
			// than its weathered skin, a coarse sugary grain, only a little of the weather on it
			float gr = mix(0.5, vn(q * 70.0 + 3.0) * 0.6 + vn(q * 150.0 + 9.0) * 0.4, 1.0 - smoothstep(0.002, 0.008, px));
			vec3 inside = COLOR.rgb * vec3(1.08, 1.04, 0.96) * (0.88 + 0.22 * n) * (0.86 + 0.28 * gr) * (0.85 + 0.3 * tx);
			col = mix(inside, col, 0.25 + 0.35 * mz.a);
			height = height * 0.4 + gr * 0.0025 * fk;
		}
	} else {
		col *= (0.8 + 0.3 * n) * (0.9 + 0.16 * fine);
	}
	float rough = mix(0.92, 0.5, pr);
	float spec = mix(0.25, 0.45, pr);
	float metal = 0.0;
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, px, col, height, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
#endif
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	float gl = length(grad);
	grad *= min(1.0, abs(det) * 0.55 / max(gl, 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""

static var _mats := {}


static func _mat(m: String) -> Material:
	match m:
		"stone": pass
		"wood": return Grain.material(0.8)
		"iron": return RM._paint(Color.WHITE, 0.5, 0.55)
		_: return RM.dungeon()._mat(m)   # (what stands on the shelves)
	if not _mats.has("stone"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_mats["stone"] = sm
	return _mats["stone"]


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


# A row of books on a shelf whose top is at y, spines out along z = zf, packed from x0 toward x1; the last one
# leans on the others. (Ted, Dec 2: "the books just look like rectangles... make the paper-part actually sit
# correctly": each is two boards and a rounded spine in bookcloth, the page block set in between them, short of
# the boards at the top, bottom and fore-edge as in a real book, bands and a label on the spine.)
static func _books(k: Dictionary, x0: float, x1: float, y: float, zf: float, seed: int) -> void:
	var cloth := _s(k, "cloth")
	var paper := _s(k, "paper")
	var gold := _s(k, "gold")
	const COLS := [Color(0.42, 0.11, 0.1), Color(0.14, 0.22, 0.33), Color(0.33, 0.24, 0.13), Color(0.17, 0.28, 0.18), Color(0.3, 0.12, 0.24), Color(0.5, 0.36, 0.2)]
	var x := x0
	var i := 0
	while true:
		var f1 := fposmod((seed + i) * 0.618034, 1.0)
		var f2 := fposmod((seed + i) * 0.414214 + 0.3, 1.0)
		var t := lerpf(0.03, 0.062, f2)
		var h := lerpf(0.21, 0.3, f1)
		var dep := h * lerpf(0.68, 0.8, fposmod(f1 + f2, 1.0))
		var col: Color = COLS[(seed + i * 5) % COLS.size()]
		var lean := 0.0
		var foot := x   # (the bottom corner it stands or pivots on)
		if x + t + 0.05 > x1 and i >= 3:   # the last: on its corner, its top against the one before
			lean = 0.2
			foot = x + h * sin(lean) + 0.002
		var bas := Basis(Vector3.BACK, lean)
		var o := Vector3(foot, y, zf)
		var at := func(p: Vector3) -> Vector3: return o + bas * (p + Vector3(t * 0.5, 0, 0))
		for sx: float in [-1.0, 1.0]:   # the boards
			P.hbox(cloth, at.call(Vector3(sx * (t * 0.5 - 0.0022), h * 0.5, -dep * 0.5 - 0.004)), Vector3(0.0044, h, dep - 0.008), col.darkened(0.04), bas)
		P.sb(cloth, at.call(Vector3(0, h * 0.5, -0.006)), Vector3(t - 0.002, h - 0.004, 0.012), 0.0, col, bas, 1)   # the spine
		P.hbox(paper, at.call(Vector3(0, h * 0.5, -dep * 0.5 - 0.002)), Vector3(t - 0.0105, h - 0.014, dep - 0.016), Color(0.86, 0.81, 0.68), bas)   # the pages
		for f: float in [0.13, 0.87]:   # gilt bands
			P.hbox(gold, at.call(Vector3(0, h * f, 0.0006)), Vector3(t * 0.82, 0.005, 0.0026), Color(0.8, 0.62, 0.24), bas)
		if (seed + i) % 3 != 1:   # a title label on most
			P.hbox(paper, at.call(Vector3(0, h * 0.64, 0.0004)), Vector3(t * 0.6, h * 0.15, 0.0018), Color(0.78, 0.7, 0.52) if (seed + i) % 2 else col.darkened(0.45), bas)
		if lean > 0.0:
			break
		x += t + 0.0015
		i += 1
		if x + 0.035 > x1:
			break


static func _piece(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("m_" + id, func() -> Array:
		var k := {}
		_build(k, id.get_slice("/", 1))
		var out := []
		for m: String in k:
			if k[m] is SurfaceTool:
				var mesh := CP._end(k[m], true)
				if m == "wood":
					mesh = Grain.lay(mesh)   # (its grain along every tread, beam and board)
				if mesh.get_surface_count() > 0:
					out.append([m, mesh])
		return out)
	for e: Array in made:
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = "m_" + str(e[0]).replace(":", "_")


# ---------------------------------------------------------------- walls

# A stretch of wall from `a` to `b` metres along `d` (out from the middle): plinth, coping, and unless `bare` the
# waist between them. Ends are closed.
static func _run(st: SurfaceTool, d: Vector3, a: float, b: float, bare := false, foot := true) -> void:
	var n := d.cross(Vector3.UP)
	for part: Array in ([FOOT, COPE] if foot else [COPE]):
		var col := DARK
		for i in part.size() - 1:
			var p: Array = part[i]
			var q: Array = part[i + 1]
			for sg: float in [-1.0, 1.0]:
				P.grp(st)
				CP._quad(st, d * a + Vector3.UP * float(p[0]) + n * sg * float(p[1]), d * b + Vector3.UP * float(p[0]) + n * sg * float(p[1]),
						d * b + Vector3.UP * float(q[0]) + n * sg * float(q[1]), d * a + Vector3.UP * float(q[0]) + n * sg * float(q[1]), col, n * sg * (float(q[0]) - float(p[0])) + Vector3.UP * (float(p[1]) - float(q[1])))
			for e: Array in [[a, -d], [b, d]]:
				P.grp(st)
				var o: Vector3 = d * float(e[0])
				CP._quad(st, o + Vector3.UP * float(p[0]) - n * float(p[1]), o + Vector3.UP * float(p[0]) + n * float(p[1]), o + Vector3.UP * float(q[0]) + n * float(q[1]), o + Vector3.UP * float(q[0]) - n * float(q[1]), col, e[1])
		var top: Array = part[part.size() - 1]
		if part == COPE:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * 3.0 - n * float(top[1]), d * b + Vector3.UP * 3.0 - n * float(top[1]), d * b + Vector3.UP * 3.0 + n * float(top[1]), d * a + Vector3.UP * 3.0 + n * float(top[1]), col.lightened(0.05), Vector3.UP)
			if bare:
				P.grp(st)
				CP._quad(st, d * a + Vector3.UP * HI - n * HALF, d * b + Vector3.UP * HI - n * HALF, d * b + Vector3.UP * HI + n * HALF, d * a + Vector3.UP * HI + n * HALF, col, Vector3.DOWN)
		else:
			_sole(st, d, a, b)
		if part == FOOT and bare:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * LO - n * HALF, d * b + Vector3.UP * LO - n * HALF, d * b + Vector3.UP * LO + n * HALF, d * a + Vector3.UP * LO + n * HALF, col, Vector3.UP)
	if not bare:
		for sg: float in [-1.0, 1.0]:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * HI + n * sg * HALF, d * a + Vector3.UP * HI + n * sg * HALF, STONE, n * sg)
		_end_face(st, d, a, -d)
		_end_face(st, d, b, d)


# The underside of the plinth. A wall is hollow: built up on another one, it showed a line of sky from below, over the
# worn edge of the wall it stands on and out through its own far side (a keep's stair well, Dec 24).
static func _sole(st: SurfaceTool, d: Vector3, a: float, b: float) -> void:
	var n := d.cross(Vector3.UP) * float(FOOT[0][1])
	P.grp(st)
	CP._quad(st, d * a - n, d * b - n, d * b + n, d * a + n, DARK, Vector3.DOWN)


static func _end_face(st: SurfaceTool, d: Vector3, at: float, out: Vector3, y0 := LO, y1 := HI) -> void:
	var n := d.cross(Vector3.UP)
	P.grp(st)
	CP._quad(st, d * at + Vector3.UP * y0 - n * HALF, d * at + Vector3.UP * y0 + n * HALF, d * at + Vector3.UP * y1 + n * HALF, d * at + Vector3.UP * y1 - n * HALF, STONE, out)


# The square post where arms meet at an angle: the same outline turned through four sides.
static func _post(st: SurfaceTool) -> void:
	var all: Array = [FOOT, [[LO, HALF], [HI, HALF]], COPE]
	for j in all.size():
		var part: Array = all[j]
		for i in part.size() - 1:
			var p: Array = part[i]
			var q: Array = part[i + 1]
			for s in 4:
				var o := Basis(Vector3.UP, PI * 0.5 * s)
				P.grp(st)
				CP._quad(st, o * Vector3(-float(p[1]), p[0], p[1]), o * Vector3(float(p[1]), p[0], p[1]), o * Vector3(float(q[1]), q[0], q[1]), o * Vector3(-float(q[1]), q[0], q[1]),
						STONE if j == 1 else DARK, o * Vector3(0, float(p[1]) - float(q[1]), float(q[0]) - float(p[0])))
	P.grp(st)
	CP._quad(st, Vector3(-0.34, 3.0, -0.34), Vector3(0.34, 3.0, -0.34), Vector3(0.34, 3.0, 0.34), Vector3(-0.34, 3.0, 0.34), DARK.lightened(0.05), Vector3.UP)
	_sole(st, Vector3.RIGHT, -float(FOOT[0][1]), float(FOOT[0][1]))


# Just the post's plinth and coping (a barred corner).
static func _post_bare(st: SurfaceTool) -> void:
	for part: Array in [FOOT, COPE]:
		for i in part.size() - 1:
			var p: Array = part[i]
			var q: Array = part[i + 1]
			for s in 4:
				var o := Basis(Vector3.UP, PI * 0.5 * s)
				P.grp(st)
				CP._quad(st, o * Vector3(-float(p[1]), p[0], p[1]), o * Vector3(float(p[1]), p[0], p[1]), o * Vector3(float(q[1]), q[0], q[1]), o * Vector3(-float(q[1]), q[0], q[1]), DARK, o * Vector3(0, float(p[1]) - float(q[1]), float(q[0]) - float(p[0])))
		var y := LO if part == FOOT else HI
		P.grp(st)
		CP._quad(st, Vector3(-HALF, y, -HALF), Vector3(HALF, y, -HALF), Vector3(HALF, y, HALF), Vector3(-HALF, y, HALF), DARK, Vector3.UP if part == FOOT else Vector3.DOWN)
	P.grp(st)
	CP._quad(st, Vector3(-0.34, 3.0, -0.34), Vector3(0.34, 3.0, -0.34), Vector3(0.34, 3.0, 0.34), Vector3(-0.34, 3.0, 0.34), DARK.lightened(0.05), Vector3.UP)
	_sole(st, Vector3.RIGHT, -float(FOOT[0][1]), float(FOOT[0][1]))


# The waist of a straight wall from x0 to x1 with a hole (an outline in x, y; it may run off the bottom) cut
# through it: both faces, and the reveal all round.
static func _pierced(st: SurfaceTool, x0: float, x1: float, hole: PackedVector2Array, y0 := LO) -> void:
	var c := 0.0
	for p in hole:
		c += p.x / hole.size()
	for half in 2:
		var side := PackedVector2Array([Vector2(x0 if half == 0 else c, y0), Vector2(c if half == 0 else x1, y0), Vector2(c if half == 0 else x1, HI), Vector2(x0 if half == 0 else c, HI)])
		for poly: PackedVector2Array in Geometry2D.clip_polygons(side, hole):
			var idx := Geometry2D.triangulate_polygon(poly)
			for sg: float in [-1.0, 1.0]:
				P.grp(st)
				for t in range(0, idx.size() - 2, 3):
					var a := poly[idx[t]]
					var b := poly[idx[t + 1]]
					var d := poly[idx[t + 2]]
					CP._tri(st, Vector3(a.x, a.y, sg * HALF), Vector3(b.x, b.y, sg * HALF), Vector3(d.x, d.y, sg * HALF), STONE, Vector3(0, 0, sg))
	_end_face(st, Vector3.RIGHT, x0, Vector3.LEFT, y0)
	_end_face(st, Vector3.RIGHT, x1, Vector3.RIGHT, y0)
	var cy := 0.0
	for p in hole:
		cy += p.y / hole.size()
	for i in hole.size():
		var a := hole[i]
		var b := hole[(i + 1) % hole.size()]
		if maxf(a.y, b.y) <= y0 + 0.001:
			continue
		var e := b - a
		var inn := Vector2(-e.y, e.x)
		if inn.dot(Vector2(c, cy) - (a + b) * 0.5) < 0.0:
			inn = -inn
		P.grp(st)
		CP._quad(st, Vector3(a.x, maxf(a.y, y0), -HALF), Vector3(b.x, maxf(b.y, y0), -HALF), Vector3(b.x, maxf(b.y, y0), HALF), Vector3(a.x, maxf(a.y, y0), HALF), STONE.darkened(0.08), Vector3(inn.x, inn.y, 0))


# An opening's outline: w wide from y0, round-headed if `arch` (its top at y1).
static func _outline(w: float, y0: float, y1: float, arch: bool) -> PackedVector2Array:
	var r := w * 0.5
	var out := PackedVector2Array([Vector2(-r, y0), Vector2(r, y0)])
	if not arch:
		out.append_array([Vector2(r, y1), Vector2(-r, y1)])
		return out
	var rise := minf(r, 0.5)
	for i in 13:
		var a := PI * i / 12.0
		out.append(Vector2(cos(a) * r, y1 - rise + sin(a) * rise))
	return out


# A flat solid: an outline (convex, in x, y), from z0 to z1, its edges on both faces taken off by `bev`.
static func _slab(st: SurfaceTool, pts: PackedVector2Array, z0: float, z1: float, bev: float, col: Color, xf := Transform3D.IDENTITY) -> void:
	var n := pts.size()
	var mid := Vector2.ZERO
	for p in pts:
		mid += p / n
	var inner := PackedVector2Array()
	for i in n:
		var e0 := (pts[i] - pts[(i + n - 1) % n]).normalized()
		var e1 := (pts[(i + 1) % n] - pts[i]).normalized()
		var n0 := Vector2(-e0.y, e0.x)
		var n1 := Vector2(-e1.y, e1.x)
		if n0.dot(mid - pts[i]) < 0.0:
			n0 = -n0
			n1 = -n1
		var m := n0 + n1
		inner.append(pts[i] + m * bev / maxf(0.3, m.dot(n0)))
	# (a fan from the first corner, unless the outline dips in somewhere: an arch stone's underside follows the arch,
	# and a fan across that corner laid a sliver over the next triangle, turned the wrong way round, Dec 15)
	var turn := 0.0
	var convex := true
	for i in n:
		var cr := (inner[(i + 1) % n] - inner[i]).cross(inner[(i + 2) % n] - inner[(i + 1) % n])
		if absf(cr) > 1e-9:
			if turn != 0.0 and signf(cr) != turn:
				convex = false
			turn = signf(cr)
	var tri_idx := PackedInt32Array() if convex else Geometry2D.triangulate_polygon(inner)
	if tri_idx.is_empty():
		for i in range(1, n - 1):
			tri_idx.append_array([0, i, i + 1])
	for face in 2:
		var zf := z1 if face == 0 else z0
		var zi := z1 - bev if face == 0 else z0 + bev
		var out := Vector3(0, 0, 1 if face == 0 else -1)
		P.grp(st)
		for t in range(0, tri_idx.size() - 2, 3):
			var a := inner[tri_idx[t]]
			var b := inner[tri_idx[t + 1]]
			var e := inner[tri_idx[t + 2]]
			CP._tri(st, xf * Vector3(a.x, a.y, zf), xf * Vector3(b.x, b.y, zf), xf * Vector3(e.x, e.y, zf), col, xf.basis * out)
		for i in n:
			var j := (i + 1) % n
			var away := (pts[i] + pts[j]) * 0.5 - mid
			P.grp(st)
			CP._quad(st, xf * Vector3(pts[i].x, pts[i].y, zi), xf * Vector3(pts[j].x, pts[j].y, zi), xf * Vector3(inner[j].x, inner[j].y, zf), xf * Vector3(inner[i].x, inner[i].y, zf),
					Color(col.darkened(0.12), col.a), xf.basis * (out + Vector3(away.x, away.y, 0).normalized()))
	for i in n:
		var j := (i + 1) % n
		var e := pts[j] - pts[i]
		var away := Vector2(-e.y, e.x)
		if away.dot((pts[i] + pts[j]) * 0.5 - mid) < 0.0:
			away = -away
		P.grp(st)
		CP._quad(st, xf * Vector3(pts[i].x, pts[i].y, z0 + bev), xf * Vector3(pts[j].x, pts[j].y, z0 + bev), xf * Vector3(pts[j].x, pts[j].y, z1 - bev), xf * Vector3(pts[i].x, pts[i].y, z1 - bev), col, xf.basis * Vector3(away.x, away.y, 0))


static func _box2(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


# Dressed stones round an opening, right through the wall and a little proud of both faces. Every block meets the
# next (no gaps, no clipping: Ted, Dec 1): jamb blocks long and short, wedge stones and a keystone, or a lintel; a
# sill for them to stand on, or at a doorway a pair of foot blocks that finish off the plinth.
static func _dressed(st: SurfaceTool, w: float, y0: float, y1: float, arch: bool, sill: bool) -> void:
	var r := w * 0.5 - 0.01
	var rise := minf(w * 0.5, 0.5)
	var spring := y1 - rise if arch else y1 - 0.01
	var base := STONE.lightened(0.3)
	var tone := func(i: int, j: int) -> Color: return Color(base.darkened(0.22 * fposmod((i * 7 + j * 3) * 0.618, 1.0)), 0.5)
	var dp := HALF + 0.03
	var foot := y0
	if sill:
		_slab(st, _box2(-r - 0.2, r + 0.2, y0 - 0.1, y0 + 0.01), -HALF - 0.075, HALF + 0.075, 0.014, Color(base.lightened(0.06), 0.5))
		foot = y0 + 0.01
	elif y0 < 0.1:
		for sx: float in [-1.0, 1.0]:
			_slab(st, _box2(sx * r, sx * (r + 0.24), 0.0, 0.43), -0.384, 0.384, 0.02, tone.call(1, int(sx)))
		foot = 0.43
	for sx: float in [-1.0, 1.0]:
		var n := maxi(2, int(round((spring - foot) / 0.25)))
		for i in n:
			var bw := 0.22 if i % 2 == 0 else 0.15
			_slab(st, _box2(sx * r, sx * (r + bw), foot + (spring - foot) * i / n, foot + (spring - foot) * (i + 1) / n), -dp, dp, 0.011, tone.call(i, int(sx) + 2))
	if arch:
		var m := 9
		var ri := rise - 0.01
		for i in m:
			var key := i == m / 2
			var t := 0.17 if not key else 0.235
			var pts := PackedVector2Array()
			for s in 3:
				var a := PI * (i + s * 0.5) / m
				pts.append(Vector2(cos(a) * r, spring + sin(a) * ri))
			for s in 2:
				var a := PI * (i + 1 - s) / m
				var d := Vector2(cos(a) / r, sin(a) / ri).normalized() if ri > 0.05 else Vector2(cos(a), sin(a))
				pts.append(Vector2(cos(a) * r, spring + sin(a) * ri) + (d * t).max(Vector2(-9, 0.0)))
			_slab(st, pts, -dp - (0.025 if key else 0.0), dp + (0.025 if key else 0.0), 0.011, tone.call(i * 2, 1))
	else:
		# (a lintel in one piece, its ends on the jambs; never up into the coping)
		_slab(st, _box2(-r - 0.22, r + 0.22, spring, minf(y1 + 0.2, HI - 0.004)), -dp - 0.012, dp + 0.012, 0.014, Color(base, 0.5))


# How high an opening is at x (round-headed or square).
static func _head(w: float, y1: float, arch: bool, x: float) -> float:
	if not arch:
		return y1
	var r := w * 0.5
	var rise := minf(r, 0.5)
	return y1 - rise + rise * sqrt(maxf(1.0 - pow(x / r, 2.0), 0.0))


# Iron bars across an opening, let into the stone all round: each stops a centimetre or two inside it.
static func _bars(k: Dictionary, w: float, y0: float, y1: float, cols: int, rows: int, arch := false) -> void:
	var st := _s(k, "iron")
	var r := w * 0.5
	for i in cols:
		var x := lerpf(-r, r, (i + 1.0) / (cols + 1.0))
		P.tube(st, [Vector3(x, y0 - 0.02, 0), Vector3(x, _head(w, y1, arch, x) + 0.02, 0)], 0.021, IRON, 8)
	for j in rows:
		var y := lerpf(y0, y1, (j + 1.0) / (rows + 1.0))
		var hw := r
		if arch and y > y1 - minf(r, 0.5):
			hw = r * sqrt(maxf(1.0 - pow((y - (y1 - minf(r, 0.5))) / minf(r, 0.5), 2.0), 0.0))
		P.hbox(st, Vector3(0, y, 0), Vector3(hw * 2.0 + 0.02, 0.045, 0.05), IRON.lightened(0.04))
		for i in cols:
			var x := lerpf(-r, r, (i + 1.0) / (cols + 1.0))
			if absf(x) < hw - 0.03:
				P.sb(st, Vector3(x, y, 0), Vector3(0.066, 0.066, 0.066), 0.0, IRON.darkened(0.12), Basis(), 1)


# An oak door filling an arched opening: planks cut to the arch on a solid core, straps, studs, a ring on both faces.
static func _door(k: Dictionary, w: float, y1: float) -> void:
	var wood := _s(k, "wood")
	var iron := _s(k, "iron")
	var r := w * 0.5 + 0.012   # (into the stones all round: no daylight)
	var n := 6
	var edge := PackedVector2Array([Vector2(-r, 0.02), Vector2(r, 0.02)])
	for i in 13:
		var x := lerpf(r, -r, i / 12.0)
		edge.append(Vector2(x, _head(w + 0.024, y1 + 0.012, true, x)))
	_slab(wood, edge, -0.042, 0.042, 0.0, OAK.darkened(0.62))
	for i in n:
		var xa := -r + 2.0 * r * i / n
		var xb := -r + 2.0 * r * (i + 1) / n
		var pts := PackedVector2Array([Vector2(xa, 0.02), Vector2(xb, 0.02)])
		for s in 5:
			var x := lerpf(xb, xa, s / 4.0)
			pts.append(Vector2(x, _head(w + 0.024, y1 + 0.012, true, x)))
		_slab(wood, pts, -0.062, 0.062, 0.009, OAK.darkened(0.09 * (i * 2 % 3)))
	for sg: float in [-1.0, 1.0]:
		for y: float in [0.46, 1.48]:
			P.sb(iron, Vector3(-0.1, y, sg * 0.068), Vector3(w - 0.24, 0.085, 0.018), 0.0, IRON, Basis(), 1)
			P.sb(iron, Vector3(w * 0.5 - 0.2, y, sg * 0.067), Vector3(0.075, 0.075, 0.018), 0.0, IRON, Basis(Vector3.BACK, PI * 0.25), 1)
			for i in 6:
				P.sb(iron, Vector3(-w * 0.5 + 0.1 + i * (w - 0.42) / 5.0, y, sg * 0.079), Vector3(0.03, 0.03, 0.014), 0.0, IRON.lightened(0.1), Basis(Vector3.BACK, PI * 0.25), 1)
		P.sb(iron, Vector3(w * 0.5 - 0.15, 1.0, sg * 0.066), Vector3(0.12, 0.2, 0.014), 0.0, IRON, Basis(), 1)
		P.tube(iron, P.arc(Vector3(w * 0.5 - 0.15, 0.97, sg * 0.083), Vector3.RIGHT, Vector3.UP, 0.075, 0.0, TAU, 12), 0.012, IRON.lightened(0.12), 5)


# A timber frame against the wall: posts standing on the plinth (let down into its slope), a head beam up under the
# coping, braces between them, oak pegs in the joints.
static func _scaffold(k: Dictionary, x0 := -1.5, x1 := 1.5, xf := Transform3D.IDENTITY) -> void:
	P.into(_s(k, "wood"), xf, func(t: SurfaceTool):
		for sg: float in [-1.0, 1.0]:
			var z := sg * 0.252
			for x: float in [x0 + 0.1, x1 - 0.1]:
				P.sb(t, Vector3(x, 1.23, z), Vector3(0.15, 2.06, 0.14), 0.012, OAK.lightened(0.04), Basis(), 1)
				P.hbox(t, Vector3(x, 2.33, z + sg * 0.073), Vector3(0.028, 0.028, 0.02), OAK.darkened(0.35), Basis(Vector3.BACK, 0.3))
			P.sb(t, Vector3((x0 + x1) * 0.5, 2.33, z), Vector3(x1 - x0 - 0.012, 0.17, 0.142), 0.012, OAK, Basis(), 1)
			for e: float in [1.0, -1.0]:
				var at: float = x0 + 0.1 if e > 0.0 else x1 - 0.1
				# (a brace: its ends cut to the post and the beam, stopping inside both)
				_slab(t, PackedVector2Array([Vector2(at + e * 0.07, 1.62), Vector2(at + e * 0.07, 1.78), Vector2(at + e * 0.46, 2.25), Vector2(at + e * 0.59, 2.25)]), z - 0.045, z + 0.045, 0.008, OAK.darkened(0.12)))


# A pair of shutters closed across a window, hung in its frame on both faces: planks, ledges, a brace, strap hinges.
static func _shutter(k: Dictionary, w: float, y0: float, y1: float) -> void:
	var st := _s(k, "wood")
	var iron := _s(k, "iron")
	var lw := w * 0.5 - 0.016
	var a := y0 + 0.022
	var b := y1 - 0.018
	P.hbox(st, Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w, y1 - y0, 0.04), OAK.darkened(0.7))
	for sg: float in [-1.0, 1.0]:
		for leaf: float in [-1.0, 1.0]:
			var cx := leaf * (lw * 0.5 + 0.004)
			for i in 3:
				var x0 := cx - lw * 0.5 + lw * i / 3.0
				_slab(st, _box2(x0, x0 + lw / 3.0, a, b), minf(sg * 0.07, sg * 0.11), maxf(sg * 0.07, sg * 0.11), 0.006, OAK.darkened(0.07 * ((i * 2 + int(leaf)) % 3)))
			for y: float in [a + 0.17, b - 0.17]:
				P.hbox(st, Vector3(cx, y, sg * 0.122), Vector3(lw - 0.05, 0.1, 0.03), OAK.lightened(0.05))
				P.hbox(iron, Vector3(leaf * (lw - 0.13), y, sg * 0.14), Vector3(0.24, 0.04, 0.012), IRON)
				P.hbox(iron, Vector3(leaf * (lw - 0.01), y, sg * 0.132), Vector3(0.035, 0.075, 0.035), IRON.lightened(0.05))
			var ya := a + 0.22
			var yb := b - 0.22
			_slab(st, PackedVector2Array([Vector2(cx - leaf * (lw * 0.5 - 0.03), yb), Vector2(cx - leaf * (lw * 0.5 - 0.13), yb), Vector2(cx + leaf * (lw * 0.5 - 0.03), ya), Vector2(cx + leaf * (lw * 0.5 - 0.13), ya)]),
					minf(sg * 0.108, sg * 0.132), maxf(sg * 0.108, sg * 0.132), 0.004, OAK.lightened(0.02))
		P.hbox(iron, Vector3(0, (y0 + y1) * 0.5, sg * 0.125), Vector3(0.2, 0.03, 0.02), IRON)


# A straight 3 m wall with an opening in its waist.
static func _opened(k: Dictionary, w: float, y0: float, y1: float, arch: bool, sill := true) -> void:
	var st := _s(k, "stone")
	_run(st, Vector3.RIGHT, -1.5, 1.5, true)
	_pierced(st, -1.5, 1.5, _outline(w + 0.03, y0 - 0.02, y1 + 0.015, arch))
	_dressed(st, w, y0, y1, arch, sill)


# A wall that falls away: along d from a to b, its top raking from y0 down to y1 (the plinth runs on to `end`).
static func _raked(st: SurfaceTool, d: Vector3, a: float, b: float, y0: float, y1: float, end: float) -> void:
	var n := d.cross(Vector3.UP)
	for i in FOOT.size() - 1:
		var p: Array = FOOT[i]
		var q: Array = FOOT[i + 1]
		for sg: float in [-1.0, 1.0]:
			P.grp(st)
			CP._quad(st, d * a + Vector3.UP * float(p[0]) + n * sg * float(p[1]), d * end + Vector3.UP * float(p[0]) + n * sg * float(p[1]), d * end + Vector3.UP * float(q[0]) + n * sg * float(q[1]), d * a + Vector3.UP * float(q[0]) + n * sg * float(q[1]), DARK, n * sg + Vector3.UP * (float(p[1]) - float(q[1])))
		P.grp(st)
		CP._quad(st, d * end + Vector3.UP * float(p[0]) - n * float(p[1]), d * end + Vector3.UP * float(p[0]) + n * float(p[1]), d * end + Vector3.UP * float(q[0]) + n * float(q[1]), d * end + Vector3.UP * float(q[0]) - n * float(q[1]), DARK, d)
	_sole(st, d, a, end)
	P.grp(st)
	CP._quad(st, d * a + Vector3.UP * LO - n * HALF, d * end + Vector3.UP * LO - n * HALF, d * end + Vector3.UP * LO + n * HALF, d * a + Vector3.UP * LO + n * HALF, DARK.lightened(0.05), Vector3.UP)
	for sg: float in [-1.0, 1.0]:
		P.grp(st)
		CP._quad(st, d * a + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * LO + n * sg * HALF, d * b + Vector3.UP * y1 + n * sg * HALF, d * a + Vector3.UP * y0 + n * sg * HALF, STONE, n * sg)
	P.grp(st)
	CP._quad(st, d * a + Vector3.UP * y0 - n * HALF, d * a + Vector3.UP * y0 + n * HALF, d * b + Vector3.UP * y1 + n * HALF, d * b + Vector3.UP * y1 - n * HALF, Color(DARK.lightened(0.12), 0.5), Vector3.UP + d * 0.5)
	if y1 > LO + 0.01:
		_end_face(st, d, b, d, LO, y1)


# An open arched doorway through a straight wall, x0 to x1.
static func _archway(st: SurfaceTool, x0: float, x1: float, w := 1.5, top := 2.1) -> void:
	_run(st, -Vector3.RIGHT, w * 0.5, -x0, true)
	_run(st, Vector3.RIGHT, w * 0.5, x1, true)
	_run(st, Vector3.RIGHT, -w * 0.5, w * 0.5, true, false)
	_pierced(st, x0, x1, _outline(w + 0.03, 0.0, top + 0.015, true))
	_dressed(st, w, 0.0, top, true, false)


static func _build(k: Dictionary, id: String) -> void:
	var st := _s(k, "stone")
	var r := Vector3.RIGHT
	var z := Vector3.BACK
	var base := id.replace("_scaffold", "")
	match base:
		"wall", "wall_cracked":
			_run(st, r, -1.5, 1.5)
			if base == "wall_cracked":   # a great crack right across, stones shaken out of it, weeds in it
				for sg: float in [-1.0, 1.0]:
					# (it steps along the joints and snaps across stones, wide in the middle, with branches)
					var rng := RandomNumberGenerator.new()
					rng.seed = 11 if sg > 0.0 else 12
					var path := func(from: Vector2, to: Vector2, n: int, wide: float, wander: float) -> Array:
						var pts := [from]
						for i in range(1, n):
							var t := float(i) / n
							pts.append(from.lerp(to, t) + Vector2(rng.randf_range(-0.3, 0.3) * (to.x - from.x) / n, rng.randf_range(-wander, wander)))
						pts.append(to)
						for i in n:
							var a: Vector2 = pts[i]
							var b: Vector2 = pts[i + 1]
							var wa: float = wide * (0.25 + sin(PI * i / n) * (0.6 + 0.5 * fposmod(i * 0.618, 1.0)))
							var wb: float = wide * (0.25 + sin(PI * (i + 1) / n) * (0.6 + 0.5 * fposmod((i + 1) * 0.618, 1.0)))
							var up := Vector2(-(b - a).y, (b - a).x).normalized()
							P.grp(st)
							CP._quad(st, Vector3(a.x - up.x * wa, a.y - up.y * wa, sg * 0.1835), Vector3(b.x - up.x * wb, b.y - up.y * wb, sg * 0.1835), Vector3(b.x + up.x * wb, b.y + up.y * wb, sg * 0.1835), Vector3(a.x + up.x * wa, a.y + up.y * wa, sg * 0.1835), Color(0.05, 0.05, 0.05, 0.0), Vector3(0, 0, sg))
						return pts
					var main: Array = path.call(Vector2(-1.45, 0.86), Vector2(1.42, 2.2), 19, 0.024, 0.085)
					path.call(main[6], main[6] + Vector2(0.22, -0.5), 5, 0.012, 0.03)
					path.call(main[11], main[11] + Vector2(-0.3, 0.42), 5, 0.011, 0.03)
					path.call(main[14], main[14] + Vector2(0.42, -0.2), 5, 0.01, 0.04)
				for i in 16:
					var sx := fposmod(sin(i * 91.7) * 4375.5, 1.0)
					var sg := 1.0 if i % 2 == 0 else -1.0
					P.sb(st, Vector3(lerpf(-1.2, 1.2, sx), 0.045, sg * (0.38 + 0.03 * fposmod(sx * 7.0, 1.0))), Vector3.ONE * (0.03 + 0.04 * fposmod(sx * 13.0, 1.0)), 0.0, Color(STONE, 0.0), Basis(Vector3(1, 1, 0).normalized(), i * 1.3), 1)
		"wall_half": _run(st, r, 0.0, 1.5)
		"wall_half_endcap": _run(st, r, -1.5, 0.0)
		"wall_endcap": _run(st, r, 0.0, 0.8)
		"wall_corner", "wall_corner_small", "wall_Tsplit", "wall_crossing":
			var len := 0.75 if base == "wall_corner_small" else 1.5
			_post(st)
			_run(st, -r, 0.0, len)
			_run(st, z, 0.0, len)
			if base in ["wall_Tsplit", "wall_crossing"]:
				_run(st, r, 0.0, len)
			if base == "wall_crossing":
				_run(st, -z, 0.0, len)
		"wall_doorway":
			var hole := _outline(1.53, 0.0, 2.115, true)
			_run(st, -r, 0.75, 1.5, true)
			_run(st, r, 0.75, 1.5, true)
			_run(st, r, -0.75, 0.75, true, false)
			_pierced(st, -1.5, 1.5, hole)
			_dressed(st, 1.5, 0.0, 2.1, true, false)
			_door(k, 1.5, 2.1)
		"wall_arched":   # a blind arch: a niche let into each face
			_run(st, r, -1.5, 1.5)
			_dressed(st, 2.0, 0.4, 2.12, true, false)
		"wall_archedwindow_open": _opened(k, 1.5, 0.78, 2.02, true)
		"wall_archedwindow_gated":
			_opened(k, 1.1, 0.78, 2.02, true)
			_bars(k, 1.1, 0.78, 2.02, 4, 3, true)
		"wall_window_open": _opened(k, 1.0, 1.0, 2.0, false)
		"wall_window_closed":
			_opened(k, 1.0, 1.0, 2.0, false)
			_shutter(k, 1.0, 1.0, 2.0)
		"wall_gated":
			_opened(k, 2.2, 0.5, 2.3, false)
			_bars(k, 2.2, 0.5, 2.3, 7, 4)
		"wall_broken":
			# a hole knocked through: the facing stones gone in steps, by courses, each end snapped off on a slant;
			# the rubble core behind them broken back further in; what fell on the plinth
			_run(st, r, -1.5, 1.5, true)
			var rows := [[0.885, -0.5, 0.66], [1.1375, -0.72, 0.8], [1.39, -0.66, 0.98], [1.6425, -0.46, 0.72], [1.895, -0.3, 0.2]]
			var lf := PackedVector2Array()
			var rt := PackedVector2Array()
			for i in rows.size() - 1:
				var y: float = rows[i][0]
				lf.append_array([Vector2(rows[i][1], y + 0.012), Vector2(float(rows[i][1]) + (0.05 if i % 2 == 0 else -0.06), y + 0.13), Vector2(float(rows[i][1]) - 0.02, y + 0.24)])
				rt.append_array([Vector2(rows[i][2], y + 0.012), Vector2(float(rows[i][2]) + (0.07 if i % 2 == 0 else -0.04), y + 0.12), Vector2(float(rows[i][2]) + 0.015, y + 0.24)])
			lf.reverse()
			var hole := rt
			hole.append_array([Vector2(0.5, 1.895), Vector2(0.36, 1.97), Vector2(0.06, 2.05), Vector2(-0.12, 1.93)])
			hole.append_array(lf)
			_pierced(st, -1.5, 1.5, hole)
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var core := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				core.append(Vector2(0.06 + cos(a) * (0.53 + rng.randf_range(-0.07, 0.07)), 1.37 + sin(a) * (0.36 + rng.randf_range(-0.05, 0.05))))
			for poly: PackedVector2Array in Geometry2D.offset_polygon(hole, 0.1):
				for half in 2:
					var side := _box2(-1.4 if half == 0 else 0.06, 0.06 if half == 0 else 1.4, 0.5, 2.35)
					for p2: PackedVector2Array in Geometry2D.intersect_polygons(poly, side):
						for ring: PackedVector2Array in Geometry2D.clip_polygons(p2, core):
							var idx := Geometry2D.triangulate_polygon(ring)
							for sg: float in [-1.0, 1.0]:
								P.grp(st)
								for t in range(0, idx.size() - 2, 3):
									CP._tri(st, Vector3(ring[idx[t]].x, ring[idx[t]].y, sg * 0.085), Vector3(ring[idx[t + 1]].x, ring[idx[t + 1]].y, sg * 0.085), Vector3(ring[idx[t + 2]].x, ring[idx[t + 2]].y, sg * 0.085), Color(STONE.darkened(0.32), 0.5), Vector3(0, 0, sg))
			for i in core.size():
				var a := core[i]
				var b := core[(i + 1) % core.size()]
				P.grp(st)
				CP._quad(st, Vector3(a.x, a.y, -0.085), Vector3(b.x, b.y, -0.085), Vector3(b.x, b.y, 0.085), Vector3(a.x, a.y, 0.085), Color(STONE.darkened(0.32 + 0.1 * (i % 2)), 0.5), Vector3(0.06 - a.x, 1.37 - a.y, 0))
			var sw = load("res://scripts/refined_stonework.gd")
			for i in 22:   # (stones of the core, standing out of it on both sides)
				var a := TAU * i / 22.0
				var at := Vector3(0.06 + cos(a) * rng.randf_range(0.58, 0.7), 1.37 + sin(a) * rng.randf_range(0.4, 0.47), (0.075 if i % 2 == 0 else -0.075))
				sw._rock(st, at, Vector3(rng.randf_range(0.05, 0.09), rng.randf_range(0.035, 0.06), 0.06), STONE.lightened(0.1 * rng.randf()).darkened(0.12), rng, rng.randf_range(-0.2, 0.2))
			for i in 14:   # (and what fell, on the plinth's shoulder and against the waist)
				var rr := rng.randf_range(0.05, 0.085)
				sw._rock(st, Vector3(rng.randf_range(-0.7, 0.9), 0.37 + rr * 0.3, (0.245 if i % 2 == 0 else -0.245)), Vector3(rr * 1.1, rr * 0.75, rr * 0.8), STONE.lightened(0.12 * rng.randf()), rng, rng.randf_range(-0.6, 0.6))
		"wall_pillar":
			_run(st, r, -1.5, 1.5)
			load("res://scripts/refined_stonework.gd")._pillar(st)
		"wall_sloped":
			_run(st, r, -1.5, -0.75)
			_raked(st, r, -0.75, 1.27, 2.27, 0.38, 1.5)
		"wall_half_endcap_sloped":
			_run(st, r, -1.5, -0.75)
			_raked(st, r, -0.75, -0.17, 1.6, 1.02, 0.0)
		"wall_Tsplit_sloped":
			_post(st)
			_run(st, r, 0.0, 1.5)
			_run(st, -r, 0.0, 1.5)
			_run(st, z, 0.0, 0.75)
			_raked(st, z, 0.75, 1.3, 1.6, 1.02, 1.5)
		"wall_corner_gated":
			# both arms barred: bars right round the corner, an iron post where they meet, stone at the far ends
			_post_bare(st)
			for d: Vector3 in [-r, z]:
				_run(st, d, 0.0, 1.5, true)
				var n := d.cross(Vector3.UP)
				for sg: float in [-1.0, 1.0]:
					P.grp(st)
					CP._quad(st, d * 1.2 + Vector3.UP * LO + n * sg * HALF, d * 1.5 + Vector3.UP * LO + n * sg * HALF, d * 1.5 + Vector3.UP * HI + n * sg * HALF, d * 1.2 + Vector3.UP * HI + n * sg * HALF, STONE, n * sg)
				_end_face(st, d, 1.5, d)
				_end_face(st, d, 1.2, -d)
				var iron := _s(k, "iron")
				for i in 4:
					P.tube(iron, [d * (0.24 + 0.25 * i) + Vector3.UP * (LO - 0.04), d * (0.24 + 0.25 * i) + Vector3.UP * (HI + 0.04)], 0.021, IRON, 8)
				for j in 4:
					P.sb(iron, d * 0.62 + Vector3.UP * lerpf(LO, HI, (j + 1) / 5.0), Vector3(1.26, 0.045, 0.05) if absf(d.x) > 0.5 else Vector3(0.05, 0.045, 1.26), 0.008, IRON.lightened(0.04), Basis(), 1)
			P.sb(_s(k, "iron"), Vector3(0, (LO + HI) * 0.5, 0), Vector3(0.075, HI - LO + 0.06, 0.075), 0.01, IRON, Basis(), 1)
		"wall_open":   # (an opening left in a wall, framed in timber: only its coping and the frame)
			_run(st, r, -1.5, 1.5, true, false)
			var wood := _s(k, "wood")
			for sx: float in [-1.0, 1.0]:
				P.sb(wood, Vector3(sx * 1.4, 1.18, 0), Vector3(0.2, 2.36, 0.44), 0.014, OAK.lightened(0.04), Basis(), 1)
				P.sb(wood, Vector3(sx * 1.1, 1.98, 0), Vector3(0.12, 0.84, 0.2), 0.01, OAK.darkened(0.12), Basis(Vector3.BACK, sx * 0.76), 1)
			P.sb(wood, Vector3(0, 2.3, 0), Vector3(2.98, 0.22, 0.46), 0.014, OAK, Basis(), 1)
			return
		"wall_doorway_sides":
			_archway(st, -1.5, 1.5)
			for sx: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(), Vector3(sx * 1.5, 0, 0)), func(t: SurfaceTool): _run(t, z, -1.5, 1.5))
		"wall_doorway_Tsplit":
			_archway(st, -3.0, 3.0)
			for sx: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(), Vector3(sx * 1.5, 0, 0)), func(t: SurfaceTool): _run(t, z, 0.0, 1.5))
		"wall_shelves":
			_run(st, r, -1.5, 1.5)
			var rd = RM.dungeon()
			for y: float in [0.98, 1.72]:
				rd.g_shelf(k, Transform3D(Basis(), Vector3(0, y - 0.269, HALF + 0.231)), 1.5, 0.46)   # (its back on the wall, its top 0.1 mm over the books' feet)
			# a row of books (the last leaning on the rest); a small trunk; bottles
			_books(k, -0.66, -0.02, 1.75, HALF + 0.43, 3)
			_books(k, 0.16, 0.72, 1.01, HALF + 0.43, 11)
			rd.g_bottle(k, Transform3D(Basis(), Vector3(0.2, 1.75, HALF + 0.24)), "B", "green")
			rd.g_bottle(k, Transform3D(Basis(), Vector3(0.48, 1.75, HALF + 0.22)), "A", "brown")
			rd.g_trunk(k, Transform3D(Basis(), Vector3(-0.38, 1.01, HALF + 0.24)), 0.52, 0.34, 0.34)
	if id.ends_with("_scaffold"):
		if base == "wall_corner":
			_scaffold(k, -1.5, 0.2)
			_scaffold(k, -1.5, 0.2, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
		else:
			_scaffold(k)
