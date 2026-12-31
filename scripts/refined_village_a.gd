# The village's bought-in buildings, rebuilt by hand (Ted, Dec 6: the KayKit ones look "too cartoony"; "the better
# graphics"). Each keeps its catalog size and footprint (maps already place them), its silhouette and what it is, but
# with true-to-life proportions and materials: coursed ashlar and rubble, lime-washed daub in oak framing, slate,
# shakes, canvas, leaded glass, iron.
#
#   medieval/building_castle_blue       a stepped hexagonal keep, four turrets, terraces you can stand on
#   medieval/building_church_blue       a stone chapel with a west tower and broach spire
#   medieval/building_tavern_blue       "the great tun": a timber-framed alehouse under a giant cask, a lean-to
#   medieval/building_market_blue       a two-storey shop, roof terrace and pavilion, striped awning, produce bins
#                                       (village_produce.gd), a ladder you can climb
#   medieval/building_home_A_blue       a framed cottage with a gable stack
#   medieval/building_home_B_blue       a jettied house on a stone undercroft, front steps, a dormer
#   medieval/building_barracks_blue     a square stone barracks with four towers
#   medieval/building_blacksmith_blue   a smithy and its beehive furnace, coal fire, great bellows, anvil, quench trough,
#                                       coal bunker, weapon rack (village_smithy.gd)
#   medieval/building_archeryrange_blue an octagonal tower with a jettied timber top, its annex, targets
#   medieval/building_well_blue         a stone well-head under a shingled roof, windlass and bucket
#   medieval/tent                       a striped canvas pavilion on four poles
#
# Surfaces are drawn by one shader (`SHADER`, a mode per bucket) laid out from where a face is and which way it looks
# (`q`: along the face, up it), so stone courses run level round a building: "stone" (vertex alpha 1 coursed ashlar,
# 0.5 rubble, 0.2 a single dressed stone), "plaster" (alpha = how much has fallen off), "oak" (boards from RM._board:
# UV along the grain), "glass" (leaded lights; alpha 1 diamonds, 0.5 squares), "canvas", "planks" (alpha > 0.5 boards
# run level, else upright). Roofs use the walk-in houses' slate and shakes (house_kit.gd). One cached mesh per bucket;
# each building is scaled the last few percent to its catalog box (`_fit`), so footprints match exactly.
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")
const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const G = preload("res://scripts/stone_glsl.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)
const Smithy = preload("res://scripts/village_smithy.gd")   # (the blacksmith's coals, bellows, trough and rack)
const Produce = preload("res://scripts/village_produce.gd") # (the market's bins)

const BUILDERS := {
	"medieval/tent": "_tent",
	"medieval/building_well_blue": "_well",
	"medieval/building_home_A_blue": "_home_a",
	"medieval/building_home_B_blue": "_home_b",
	"medieval/building_church_blue": "_church",
	"medieval/building_tavern_blue": "_tavern",
	"medieval/building_market_blue": "_market",
	"medieval/building_barracks_blue": "_barracks",
	"medieval/building_blacksmith_blue": "_blacksmith",
	"medieval/building_archeryrange_blue": "_archery",
	"medieval/building_castle_blue": "_castle",
}

# (the catalog's sizes: the box each one is fitted to)
const SIZE := {
	"medieval/tent": Vector3(3.096, 3.096, 3.096),
	"medieval/building_well_blue": Vector3(3.911, 4.956, 4.504),
	"medieval/building_home_A_blue": Vector3(4.752, 5.58, 5.122),
	"medieval/building_home_B_blue": Vector3(5.25, 7.68, 6.592),
	"medieval/building_church_blue": Vector3(6.174, 9.87, 6.93),
	"medieval/building_tavern_blue": Vector3(7.03, 8.38, 7.994),
	"medieval/building_market_blue": Vector3(10.796, 5.89, 7.894),
	"medieval/building_barracks_blue": Vector3(8.64, 9.84, 9.396),
	"medieval/building_blacksmith_blue": Vector3(7.726, 5.911, 7.471),
	"medieval/building_archeryrange_blue": Vector3(10.024, 10.75, 9.305),
	"medieval/building_castle_blue": Vector3(11.852, 23.875, 13.538),
}

const LIME := Color(0.88, 0.85, 0.78)
const OAK := Color(0.37, 0.28, 0.2)
const OAK_D := Color(0.28, 0.21, 0.15)
const IRON := Color(0.15, 0.145, 0.14)
const SLATE := Color(0.36, 0.39, 0.44)
const SHAKE := Color(0.5, 0.4, 0.3)
const ASHLAR := 1.0
const RUBBLE := 0.6
const DRESSED := 0.2

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool use_uv = false;   // (round walls: UV is metres round them and up)
uniform bool clean = false;   // (the walk-in tavern's inside walls, "lime": no bare daub, no cracks)
// Condition (note #25, Dec 18: the Heavenly and Hellish houses): 0 the village as it is; -1 pristine (heaven: no moss,
// damp, dirt, cracks or wear, a polished finish, glazed fish-scale slates); +1 decrepit (hell: soot, char, open
// joints and structural cracks, plaster fallen to the daub, rot, slates missing and slipped, canvas holed).
uniform float cond = 0.0;
varying vec3 lp;
varying vec3 ln;
varying float ws;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// decay (cond > 0): soot rising up a wall in streaks, darkest high up; char in patches (black, crazed into blocks)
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
""" + G.LIB + WoodGrain.GLSL + MossGL.LIB + """
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	vec3 o = MODEL_MATRIX[3].xyz;
	ws = h21(floor(o.xz * 0.5) + 0.37);   // (where it stands: no two copies quite alike)
}
void fragment() {
	vec3 n0 = normalize(ln);
	vec3 t = abs(n0.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t), dot(lp, cross(n0, t)));   // along the face (level), and up it
	if (use_uv) { q = UV; }
	vec2 qs = q + vec2(ws * 37.0, 0.0);
	float px = max(fwidth(q.x), fwidth(q.y));
	float fk = 1.0 - smoothstep(0.0015, 0.005, px);   // (fine detail fades out before it is smaller than a pixel)
	vec3 col = COLOR.rgb;
	float height = 0.0;
	float rough = 0.9;
	float metal = 0.0;
	float spec = 0.3;
	float cav = 0.0;                            // 1 down in a joint, a gap or under a slate's tail
	float n = vn(qs * 1.7) * 0.6 + vn(qs * 6.3) * 0.4;
	float fine = mix(0.5, vn(qs * 42.0), fk);
	if (mode == 0) {
		// STONE. alpha 1: squared stones in level courses; 0.5: rubble (field stones of all sizes, laid flat); 0.2: one
		// dressed stone (a quoin, a sill, a coping): no joints, its own grain.
		float kind = COLOR.a;
		float tx = mix(0.5, vn(qs * 13.0) * 0.4 + vn(qs * 36.0 + 2.0) * 0.35 + vn(qs * 88.0 + 5.0) * 0.25, 1.0 - smoothstep(0.003, 0.012, px));   // (Dec 14, Ted: the castle stone picture "is awful... completely removed from modeling": a fine grain of its own, no blotches)
		float d = 1.0;
		float id = 0.4 + 0.2 * n;
		float s2 = 0.5;
		if (kind > 0.8) {
			float CH = 0.27;
			float row = floor(q.y / CH);
			float fy = fract(q.y / CH);
			float w = 0.38 + 0.42 * h21(vec2(row, 2.0));
			vec2 p = qs + (vec2(vn(qs * 3.1), vn(qs * 3.1 + 7.0)) - 0.5) * 0.014;
			float x = p.x / w + h21(vec2(row, 9.0)) * 7.0;
			float i = floor(x);
			float fx = fract(x);
			d = min(min(fx, 1.0 - fx) * w, min(fy, 1.0 - fy) * CH);
			id = h21(vec2(i, row) + 3.0);
			s2 = h21(vec2(i, row) + 19.0);
			if (s2 > 0.85) { d = min(d, abs(fy - 0.5) * CH); id = fract(id + step(0.5, fy) * 0.37); }
		} else if (kind > 0.4) {
			vec2 sc = vec2(2.3, 3.6);
			vec2 p = qs * sc + (vec2(vn(qs * 4.0), vn(qs * 4.0 + 5.0)) - 0.5) * 0.3;
			vec2 i0 = floor(p);
			vec2 f0 = fract(p);
			float d1 = 9.0;
			float d2 = 9.0;
			vec2 best = vec2(0.0);
			for (int j = -1; j <= 1; j++) {
				for (int i = -1; i <= 1; i++) {
					vec2 g = vec2(float(i), float(j));
					vec2 o = st_h2(i0 + g) * 0.8 + 0.1;
					float dd = length((g + o - f0) / sc);
					if (dd < d1) { d2 = d1; d1 = dd; best = i0 + g; } else if (dd < d2) { d2 = dd; }
				}
			}
			d = (d2 - d1) * 0.5;
			id = h21(best);
			s2 = h21(best + 7.0);
		} else {
			// DRESSED (Dec 10, Ted: the tavern's steps and the top of its foundation "blurred or just way too smooth"):
			// slabs 0.55-1 m long in rows 0.68 m deep on a level face, courses 0.62 m high on an upright one, tight
			// joints. Rows come from the piece's own x / z just inside the face, so a riser takes its tread's row and
			// their joints meet at the nosing.
			vec3 pin = lp - n0 * 0.01;
			bool lvl = abs(n0.y) > 0.6;
			bool alongx = lvl || abs(n0.z) + 0.002 >= abs(n0.x);
			float rw = floor((alongx ? pin.z : pin.x) / 0.68);
			float cy = lvl ? 0.0 : floor(pin.y / 0.62);
			vec2 rid = vec2(rw * 13.0 + cy, cy);
			float w = 0.55 + 0.45 * h21(rid + 2.0);
			float x = ((alongx ? pin.x : pin.z) + ws * 37.0) / w + h21(rid + 9.0) * 7.0 + (vn(qs * 3.1) - 0.5) * 0.012;
			float fx = fract(x);
			float ch = lvl ? 0.68 : 0.62;
			float fy = fract((lvl ? (alongx ? pin.z : pin.x) : pin.y) / ch);
			d = min(min(fx, 1.0 - fx) * w, min(fy, 1.0 - fy) * ch);
			id = h21(vec2(floor(x), rid.x) + 3.0);
			s2 = h21(vec2(floor(x), rid.x) + 19.0);
		}
		float chip = ((fine - 0.5) * 0.006 + (vn(qs * 13.0) - 0.5) * 0.01) * fk;
		if (kind <= 0.4) { chip -= smoothstep(0.62, 0.78, vn(qs * 16.0 + id * 7.0)) * 0.012; }   // (arrises knocked here and there)
		float face = kind > 0.4 ? smoothstep(0.003, 0.012 + px, d + chip) : smoothstep(0.0015, 0.004 + px, d + chip);
		face = mix(face, kind > 0.4 ? 0.86 : 0.94, smoothstep(0.01, 0.04, px));
		vec3 stone = col * (0.86 + 0.26 * id) * (0.93 + 0.12 * n) * (0.92 + 0.16 * fine) * (0.88 + 0.24 * tx);
		float dress_h = 0.0;
		if (kind <= 0.4) {
			// a drafted margin 3 cm wide round each slab, and inside it a pecked field struck with chisel lines that run
			// one way per slab; a finer grain of its own (Dec 14: no castle texture)
			float tx2 = mix(0.5, vn((qs + vec2(id * 5.3, s2 * 3.1)) * 20.0) * 0.5 + vn(qs * 52.0 + id * 3.0) * 0.5, 1.0 - smoothstep(0.003, 0.012, px));
			float peck = vn(qs * 34.0 + id * 11.0) * 0.65 + mix(0.5, vn(qs * 85.0), fk) * 0.35;
			vec2 sd = vec2(cos(s2 * 6.2832), sin(s2 * 6.2832));
			float sk = fract(dot(qs, sd) / 0.024 + vn(qs * 5.0 + id) * 0.9);
			float groove = 0.0 * sk;   // (Dec 14: the chisel lines read as rows of dashes on the forge pillars and the tavern coping: off)
			float mg = 1.0 - smoothstep(0.026, 0.034 + px, d);
			stone *= mix((0.93 + 0.14 * tx2) * (0.94 + 0.12 * peck) * (1.0 - 0.06 * groove), 1.04, mg);
			stone *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.012, d));
			dress_h = (1.0 - mg) * ((peck - 0.5) * 0.004 + (tx2 - 0.5) * 0.003 - groove * 0.0012) + mg * 0.0008;
		}
		stone *= mix(vec3(1.0), vec3(1.06, 1.0, 0.9), step(0.72, fract(id * 7.7)) * 0.6);
		stone *= mix(vec3(1.0), vec3(0.94, 0.97, 1.04), step(0.7, fract(id * 13.1)) * 0.5);
		stone *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.08, d)) * step(0.4, kind);
		float pit = 0.0;   // (Dec 14: thresholded noise "pits" drew the dark squiggles in Ted's picture of the tavern plinth: gone)
		stone *= 1.0 - 0.18 * pit;
		vec3 mortar = mix(col, vec3(0.6, 0.57, 0.5), 0.6) * 0.6 * (0.8 + 0.4 * fine);
		col = mix(mortar, stone, face);
		cav = 1.0 - face;
		height = face * 0.012 + smoothstep(0.01, 0.06, d) * 0.004 + (tx - 0.5) * 0.003 * fk - pit * 0.002 + dress_h;
		if (px < 0.03) {
			float want = kind > 0.8 ? step(0.88 - 0.3 * max(cond, 0.0), h21(vec2(id * 91.0, s2 * 37.0))) : smoothstep(0.64 - 0.2 * max(cond, 0.0), 0.7 - 0.2 * max(cond, 0.0), vn(qs * 0.9 + 31.0));
			want *= 1.0 - step(cond, -0.01);
			if (want > 0.0) {
				float crk = st_crack(qs + id * 40.0, 3.4, 0.4, 0.006 + px * 0.5) * want * face;
				col *= 1.0 - 0.45 * crk;
				height -= crk * 0.008;
			}
		}
		vec2 ga = st_gash(qs + 4.0) * face * fk * (1.0 - step(cond, -0.01));
		col *= 1.0 + 0.08 * ga.x * (ga.y > 0.0 ? 1.0 : -0.9);
		if (cond > 0.0) {
			// a settlement crack: along a wandering line the joints open (stepping course to course) and the
			// stones it crosses split
			float path = 1.0 - smoothstep(0.015, 0.05, abs(vn(qs * 0.75 + 21.0) - 0.5));
			col = mix(col, col * 0.18, path * (1.0 - face) * cond);
			height -= path * (1.0 - face) * 0.006 * cond;
			float sc = st_crack(qs * 0.7 + 3.0, 2.2, 0.55, 0.004 + px * 0.5) * path;
			col *= 1.0 - 0.6 * sc * cond;
		}
		// the weather: damp at the foot, moss low down, in the joints and on what faces the sky, streaks run down
		float low = smoothstep(0.9 + 0.6 * max(cond, 0.0), 0.0, lp.y + 0.35 * (n - 0.5)) * (1.0 - step(cond, -0.01));
		col *= 1.0 - 0.25 * low;
		float moss = smoothstep(0.55 - 0.1 * max(cond, 0.0), 0.72, vn(qs * 3.7 + 5.0) * 0.8 + 0.2 * vn(qs * 17.0)) * (0.7 * low + 0.35 * (1.0 - face));
		if (n0.y > 0.6) { moss = max(moss, smoothstep(0.52, 0.72, vn(qs * 2.9 + 9.0)) * 0.6); }
		moss *= 1.0 - step(cond, -0.01);
		// (Dec 14: fuzzy, moss_glsl.gd. brimstone_forge.gd and crooked_crypt.gd swap the `col = mix(col, mzf.rgb...` line
		// word for word for their soot and ash: keep it one line, and change their _MOSS_LINE with it)
		float mzh;
		vec4 mzf = moss_fuzz(qs, moss, px, vec3(0.17, 0.22, 0.1), vec3(0.28, 0.32, 0.14), mzh);
		moss = mzf.a;
		col = mix(col, mzf.rgb, moss * 0.8);
		height += mzh * 0.8;
		float stk = vn(vec2(qs.x * 5.0, q.y * 0.35)) * 0.6 + mix(0.5, vn(vec2(qs.x * 17.0, q.y * 0.7 + 2.0)), fk) * 0.4;
		if (abs(n0.y) < 0.5) { col *= mix(0.86 + 0.24 * stk, 1.0, max(-cond, 0.0)); }
		if (n0.y < -0.5) { col *= 0.72; }
		rough = mix(0.92, 0.5, max(-cond, 0.0));
		spec = mix(0.25, 0.45, max(-cond, 0.0));
		if (cond > 0.0 && abs(n0.y) < 0.5) {
			col *= 1.0 - 0.6 * soot_of(qs, lp.y) * cond;
			col = mix(col, charred(qs, fine), char_of(qs) * 0.8 * cond);
		}
	} else if (mode == 1) {
		// PLASTER: lime-washed daub, soft undulations and brush marks, hairline cracks, patches fallen away to the
		// daub (alpha: how many), dirt run down from above and damp at the foot.
		float und = vn(qs * vec2(1.6, 2.2)) * 0.6 + vn(qs * 6.0) * 0.4;
		float brush = mix(0.5, vn(vec2(qs.x * 3.0 + q.y * 1.5, q.y * 40.0 - qs.x * 9.0)), fk);
		col *= 0.9 + 0.1 * und + 0.05 * brush + 0.03 * fine;
		float sp = vn(qs * 1.1 + 5.0) * 0.65 + vn(qs * 4.3 + 2.0) * 0.35;
		float th = 0.8 - 0.22 * COLOR.a - 0.07 * max(cond, 0.0);
		bool cln = clean || cond < -0.01;
		float bare = cln ? 0.0 : smoothstep(th, th + 0.01, sp);
		float rim = cln ? 0.0 : smoothstep(th - 0.03, th, sp) * (1.0 - bare);
		vec3 daub = vec3(0.5, 0.41, 0.3) * (0.75 + 0.35 * vn(qs * 25.0)) * (1.0 - 0.55 * max(cond, 0.0));
		col = mix(col, daub, bare);
		col *= 1.0 - 0.3 * rim;
		float c = st_crack(qs + 7.0, 1.1, 0.25, 0.0015 + px * 0.4) * smoothstep(0.55 - 0.25 * max(cond, 0.0), 0.65 - 0.25 * max(cond, 0.0), vn(qs * 0.5 + 2.0)) * (1.0 - bare);
		if (cond > 0.0) {
			// structural cracks: long, open, branching, running up from the foot and out of the daub
			c = max(c, st_crack(qs * 0.45 + 17.0, 1.4, 0.45, 0.003 + px * 0.5) * smoothstep(0.45, 0.6, vn(qs * 0.35 + 9.0)) * cond);
		}
		if (cln) { c = 0.0; }
		col *= 1.0 - 0.55 * c;
		float stk = vn(vec2(qs.x * 4.0, q.y * 0.3)) * 0.7 + vn(vec2(qs.x * 13.0, q.y * 0.5)) * 0.3;
		col *= mix(0.9 + 0.12 * stk, 1.0, max(-cond, 0.0));
		float foot = smoothstep(1.0 + 0.8 * max(cond, 0.0), 0.2, lp.y + 0.4 * n) * (1.0 - step(cond, -0.01));
		col = mix(col, col * vec3(0.8, 0.8, 0.7), foot * 0.5);
		if (cond > 0.0) {
			col *= 1.0 - 0.6 * soot_of(qs, lp.y) * cond;
			col = mix(col, charred(qs, fine), char_of(qs + 3.0) * 0.75 * cond);
		}
		if (n0.y < -0.5) { col *= 0.8; }
		height = und * 0.003 + brush * 0.0008 * fk - bare * 0.006 + rim * 0.002 - c * 0.0015;
		rough = mix(0.95, 0.6, max(-cond, 0.0));
		spec = mix(0.2, 0.4, max(-cond, 0.0));
	} else if (mode == 2) {
		// OAK: old adzed timbers, UV along the grain (RM._board): fibres, drying checks, greyed by the weather in
		// patches; the sawn ends show their rings.
		if (COLOR.a > 0.5) {
			vec2 g = UV + vec2(UV2.x * 3.7, UV2.x * 1.3);
			float fib = vn(vec2(g.x * 1.3, g.y * 70.0)) * 0.55 + mix(0.5, vn(vec2(g.x * 5.0, g.y * 300.0)), fk) * 0.45;
			float band = vn(vec2(g.x * 0.35, g.y * 10.0));
			col *= (0.78 + 0.34 * fib) * (0.9 + 0.2 * band);
			float grey = smoothstep(0.4 - 0.25 * max(cond, 0.0), 0.85, vn(g * vec2(0.5, 2.5) + 4.0)) * (1.0 - step(cond, -0.01));
			col = mix(col, vec3(0.44, 0.42, 0.39) * (0.75 + 0.35 * fib), grey * (0.4 + 0.3 * max(cond, 0.0)));
			float cl = abs(vn(vec2(g.x * 0.6, g.y * 9.0 + 3.0)) - 0.5);
			float ck = (1.0 - smoothstep(0.012 + 0.02 * max(cond, 0.0), 0.03 + 0.03 * max(cond, 0.0), cl)) * step(0.55 - 0.3 * max(cond, 0.0), vn(vec2(g.x * 0.9 + 5.0, g.y * 2.0)));
			ck *= 1.0 - step(cond, -0.01);
			col *= 1.0 - 0.6 * ck;
			if (cond > 0.0) {
				// char along the timber in patches, crazed into blocks across the grain; rot greying the rest
				float chp = smoothstep(0.55, 0.65, vn(vec2(g.x * 0.45 + UV2.x * 2.0, g.y * 3.0) + 30.0));
				col = mix(col, charred(vec2(g.x * 0.5, g.y * 1.6), fib), chp * cond);
			}
			float adze = vn(vec2(g.x * 5.0, g.y * 2.0));
			height = fib * 0.0012 * fk - ck * 0.004 + adze * 0.002;
			px = max(fwidth(UV.x), fwidth(UV.y));
		} else {
			vec2 hc = vec2(h21(vec2(UV2.x, 2.0)) - 0.5, h21(vec2(UV2.x, 5.0)) - 0.5) * 0.1;
			float rr = length(UV - hc) + (vn(UV * 40.0 + UV2.x) - 0.5) * 0.004;
			float ring = smoothstep(0.35, 0.95, 0.5 + 0.5 * sin(rr * 6.2832 / 0.006));
			col = col * vec3(0.95, 0.85, 0.72) * 0.9;
			col = mix(col, col * 0.62, ring * 0.5 * fk);
			height = ring * 0.0004;
		}
		rough = mix(0.85, 0.45, max(-cond, 0.0));
		spec = mix(0.3, 0.5, max(-cond, 0.0));
	} else if (mode == 3) {
		// GLASS: leaded lights, small panes of slightly green crown glass in lead cames; diamonds (alpha 1) or squares.
		bool dia = COLOR.a > 0.75;
		vec2 u = dia ? vec2(q.x / 0.11 + q.y / 0.16, q.y / 0.16 - q.x / 0.11) : vec2(q.x / 0.14, q.y / 0.18);
		vec2 cid = floor(u);
		vec2 f = fract(u);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * (dia ? 0.065 : 0.14);
		float lead = 1.0 - smoothstep(0.004, 0.0055 + px, e);
		float pid = h21(cid + 4.0);
		vec3 gl = mix(vec3(0.07, 0.09, 0.09), vec3(0.13, 0.15, 0.12), pid);
		col = mix(gl, vec3(0.16, 0.16, 0.17), lead);
		rough = mix(0.05 + 0.08 * pid, 0.6, lead);
		spec = mix(0.75, 0.3, lead);
		height = lead * 0.003 + vn(u * 1.7 + pid * 9.0) * 0.0008 * (1.0 - lead);
	} else if (mode == 4) {
		// CANVAS: the weave, water stains and a little mildew.
		float weave = mix(0.5, 0.5 + 0.25 * sin(q.x * 1900.0) * sin(q.y * 1900.0), fk);
		col *= 0.9 + 0.12 * weave;
		float stain = smoothstep(0.55 - 0.2 * max(cond, 0.0), 0.85, vn(qs * 1.3 + 3.0)) * (1.0 - step(cond, -0.01));
		col = mix(col, col * vec3(0.78, 0.72, 0.6), stain * 0.45);
		col *= 1.0 - 0.25 * smoothstep(0.72, 0.9, vn(qs * 6.0 + 11.0)) * (1.0 - step(cond, -0.01));
		if (cond > 0.0) {
			// burnt through in places: holes with charred, browned edges
			float hole = vn(qs * 2.2 + 50.0) * 0.7 + vn(qs * 9.0 + 51.0) * 0.3;
			if (hole > 0.8 - 0.06 * cond) { discard; }
			float burn = smoothstep(0.62, 0.8, hole);
			col = mix(col, vec3(0.05, 0.04, 0.03), burn * cond);
			col *= 1.0 - 0.5 * soot_of(qs, lp.y) * cond;
		}
		col *= 0.93 + 0.1 * n;
		height = weave * 0.0003;
		rough = 0.96;
		spec = 0.15;
	} else if (mode == 6 || mode == 7) {
		// SLATE (6): riven slates in courses, each a little different in tone, the tails' shadows, a few chipped
		// corners and lichen. SHAKES (7): split oak shingles, no two one width, greyed, a little moss. Under the eaves
		// and at the cut edges: the boards they are nailed to.
		bool under = n0.y < -0.2;
		bool edge = abs(n0.y) < 0.2;
		if (under || edge) {
			vec3 wg = wood_grain(vec2(qs.x, q.y * 0.6 + qs.x * 0.1), 0.8);
			col = vec3(0.3, 0.22, 0.15) * wg.x * (under ? 0.8 : 0.7);
			height = wg.y;
			rough = 0.85;
		} else {
			bool sl = mode == 6;
			float ex = sl ? 0.2 : 0.17;
			float row = floor(q.y / ex);
			float fy = fract(q.y / ex);
			float w = sl ? 0.26 : mix(0.13, 0.3, h21(vec2(row, 3.7)));
			float x = qs.x / w + 0.5 * mod(row, 2.0) + (sl ? 0.0 : h21(vec2(row, 9.1)) * 3.0);
			float cell = floor(x);
			float fx = fract(x);
			float id = h21(vec2(cell, row));
			float gone = 0.0;
			if (cond > 0.0) {
				// slates slipped (the course shows its hole above) and missing in clusters, down to the dark battens
				float cl2 = vn(vec2(cell * w, row * ex) * 1.3 + 60.0);
				gone = step(0.62 - 0.12 * cond, cl2) * step(0.35, h21(vec2(cell, row) + 61.0));
				float slip = step(0.86, h21(vec2(cell, row) + 62.0)) * (1.0 - gone);
				if (slip > 0.0 && fy > 0.72) { gone = 1.0; }
				fy = fract(fy - slip * 0.25);
			}
			float gapx = 1.0 - smoothstep(0.0, 0.004 + px * 2.0, min(fx, 1.0 - fx) * w);
			float butt = smoothstep(0.0, 0.09, fy);
			if (cond < -0.8 && sl) {   // (not the Clean look, -0.6: that is this same roof, new)
				// heaven: glazed fish-scale slates: rounded tails (the course below shows between them), each one's
				// own tone, a clean glaze that catches the sky
				float arc = 0.32 * (1.0 - (2.0 * fx - 1.0) * (2.0 * fx - 1.0));
				float under2 = 1.0 - smoothstep(arc - 0.03, arc + 0.03 + px * 3.0, fy);
				col *= (0.88 + 0.22 * id) * mix(vec3(1.0), vec3(0.94, 0.98, 1.05), step(0.6, fract(id * 5.3)));
				col = mix(col, col * 0.55, under2);
				float rim2 = smoothstep(arc + 0.03, arc + 0.06, fy) * (1.0 - smoothstep(arc + 0.06, arc + 0.12, fy));
				col *= 1.0 + 0.12 * rim2;
				rough = 0.22 + 0.1 * id;
				spec = 0.6;
				height = fy * 0.006 - under2 * 0.004;
				gapx *= under2;
			} else if (sl) {
				float riven = mix(0.5, vn(qs * vec2(40.0, 25.0) + id * 9.0), fk);
				col *= (0.8 + 0.32 * id) * (0.9 + 0.18 * riven) * (0.9 + 0.15 * n);
				col *= mix(vec3(1.0), vec3(1.04, 0.98, 0.94), step(0.8, fract(id * 5.3)));
				float chipc = step(0.86, fract(id * 11.3)) * (1.0 - smoothstep(0.0, 0.05, length(vec2((fx - step(0.5, fract(id * 3.1))) * w, fy * ex) - vec2(0.0, 0.0))));
				col = mix(col, col * 0.45, chipc);
				float lich = smoothstep(0.72, 0.9, vn(qs * 2.2 + 11.0)) * smoothstep(0.5, 0.9, vn(qs * 9.0 + id));
				col = mix(col, vec3(0.62, 0.6, 0.45), lich * 0.55 * (1.0 - step(cond, -0.01)) * (1.0 + 0.6 * max(cond, 0.0)));
				rough = 0.55 + 0.25 * riven;
				spec = 0.45;
				height = fy * 0.007 + riven * 0.0012 * fk;
			} else {
				vec3 wg = wood_grain(vec2(q.y * 0.6 + id * 20.0, qs.x * 1.5), 0.85);
				col *= (0.75 + 0.4 * id) * wg.x;
				col = mix(col, vec3(0.45, 0.43, 0.4) * wg.x, smoothstep(0.35, 0.8, vn(qs * 0.7 + 2.0)) * 0.5 * (1.0 - step(cond, -0.01) * step(-0.8, cond)));
				col = mix(col, vec3(0.17, 0.21, 0.09) * (0.7 + 0.6 * fine), smoothstep(0.66, 0.85, vn(qs * 0.8 + 3.0)) * (1.0 - fy) * 0.6 * (1.0 - step(cond, -0.01) * step(-0.8, cond)));
				height = fy * 0.012 + wg.y;
				rough = 0.9;
			}
			col *= 0.5 + 0.5 * butt;
			col = mix(col, col * 0.2, gapx);
			height -= gapx * 0.004;
			cav = max(gapx, 1.0 - smoothstep(0.0, 0.14, fy)) * 0.9;
			if (cond > 0.0) {
				col *= 1.0 - 0.5 * soot_of(qs, q.y + 2.0) * cond;
				// a missing slate: the hole, the batten across it, the one below's head showing
				float bat = step(0.12, fy) * step(fy, 0.32);
				vec3 hole = mix(vec3(0.015, 0.012, 0.01), vec3(0.2, 0.14, 0.09) * (0.7 + 0.5 * fine), bat);
				col = mix(col, hole, gone);
				height -= gone * 0.01;
			}
		}
	} else {
		// PLANKS: boards side by side (upright, or level when alpha > 0.5), butt joints, gaps, grain, greyed.
		bool level = COLOR.a > 0.5;
		vec2 b = level ? qs : vec2(q.y, qs.x);
		float bw = 0.15;
		float bi = floor(b.y / bw);
		float fy = fract(b.y / bw);
		float L = 2.2;
		float bx = b.x + h21(vec2(bi, 3.0)) * L;
		float seg = floor(bx / L);
		float fx = fract(bx / L);
		float gap = max(1.0 - smoothstep(0.0, 0.004 + px * 1.5, min(fy, 1.0 - fy) * bw), 1.0 - smoothstep(0.0, 0.003 + px, min(fx, 1.0 - fx) * L));
		vec3 wg = wood_grain(vec2(bx + h21(vec2(bi, seg)) * 40.0, b.y + h21(vec2(seg, bi)) * 3.0), 0.85);
		col *= (0.82 + 0.3 * h21(vec2(bi, seg))) * wg.x;
		float grey = smoothstep(0.4, 0.85, vn(qs * vec2(0.6, 1.5) + 4.0));
		col = mix(col, vec3(0.42, 0.4, 0.37) * wg.x, grey * (0.35 + 0.35 * max(cond, 0.0)) * (1.0 - step(cond, -0.01)));
		if (cond > 0.0) {
			float lost = step(0.88 - 0.1 * cond, h21(vec2(bi, seg) + 70.0));
			gap = max(gap, lost);
			col = mix(col, charred(b, fine), char_of(qs + 5.0) * cond);
		}
		col = mix(col, col * 0.25, gap * 0.9);
		height = wg.y - gap * 0.004;
		cav = gap;
		rough = 0.88;
	}
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, px, col, height, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
#endif
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	grad *= min(1.0, abs(det) * 0.55 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""

const MODES := {"stone": 0, "plaster": 1, "lime": 1, "oak": 2, "glass": 3, "canvas": 4, "planks": 5, "slate": 6, "shakes": 7, "stoneuv": 0}

# The tavern's leaking tap (Dec 10; Dec 11, Ted: "much slower/less frequent... more light yellow with a little foam...
# no permanent buildup... Just when it drips, and then it should fade away"). Single drops of pale lager, about one a
# second (a slot every DRIP_P s, a quarter of them skipped, so the rhythm isn't a metronome), each a short golden
# bead with a white froth cap that stretches as it speeds up; the next one swells at the lip. UV2.y = 1: the fall,
# UV.y metres below the mouth (a drop let go at k * DRIP_P is at 0.5 g s^2). UV2.y = -1: the splash disc, -UV.x - 1 how far
# out to its rim; UV2.x is the fall's height, so the disc knows when each drop lands: a foamy ring spreads out from
# there and the whole splash fades to nothing in SPLASH_LIFE, before the next. Nothing stays on the ground. Each tap
# keeps its own clock (from where it stands). Colours as seen, linear once.
const BEER_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
const float DRIP_P = 0.75;
const float SKIP = 0.25;
const float SPLASH_LIFE = 0.7;
const float G = 9.8;
varying float clock_off;
varying vec3 lp;
uint uh(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h1(float k) { return float(uh(uint(int(k) + 100000)) & 65535u) / 65535.0; }
void vertex() {
	clock_off = fract(dot(MODEL_MATRIX[3].xz, vec2(0.37, 0.71))) * 17.0;
	lp = VERTEX;
}
void fragment() {
	vec3 lager = vec3(0.99, 0.86, 0.46);
	vec3 foam = vec3(1.0, 0.98, 0.92);
	float T = TIME + clock_off;
	vec3 col;
	float a;
	if (UV2.y > 0.0) {
		float d = max(UV.y, 0.0);
		float k = floor((T - sqrt(2.0 * d / G)) / DRIP_P);   // (the last drop to have passed this height)
		float s = T - k * DRIP_P;
		float L = 0.028 + 0.011 * G * s;                       // (a drop stretches as it speeds up)
		float u = (0.5 * G * s * s - d) / L;                   // (0 at its leading end, 1 at its tail)
		float on = step(SKIP, h1(k)) * (1.0 - step(1.0, u));
		float g = fract(T / DRIP_P);                           // (the next one swelling at the lip)
		float bead = step(SKIP, h1(floor(T / DRIP_P) + 1.0)) * step(0.3, g) * (1.0 - step(0.008 + 0.026 * g * g, d));
		a = max(on * 0.88 * (1.0 - smoothstep(0.8, 1.0, u)), bead * 0.9);
		float cap = on > 0.5 ? smoothstep(0.42, 0.75, u) : 0.15;
		col = mix(lager, foam, cap * 0.9);
	} else {
		float e = -UV.x - 1.0;   // (0 middle .. 1 the disc's ragged rim)
		float q = UV.y / 0.15;    // (out from where the drop hit: the ring is round, whatever the disc's facets)
		float tl = T - sqrt(2.0 * max(UV2.x, 0.0) / G);
		float k = floor(tl / DRIP_P);
		float s = tl - k * DRIP_P;   // (since drop k landed)
		if (h1(k) < SKIP || s > SPLASH_LIFE) { discard; }
		float front = 0.15 + 0.85 * (1.0 - exp(-s * 7.0));
		float ring = exp(-pow(abs((q - front) / 0.08), 2.0));
		float film = 1.0 - smoothstep(front - 0.08, front, q);
		uvec2 c = uvec2(ivec2(floor(lp.xz * 160.0)) + 4096);
		float bub = float(uh(c.x * 7919u + c.y * 104729u) & 255u) / 255.0;
		float froth = clamp(ring + (1.0 - smoothstep(0.0, 0.3, q)) * (1.0 - smoothstep(0.0, 0.25, s)), 0.0, 1.0);
		col = mix(lager * 0.96, foam, froth * 0.9) * (0.93 + 0.07 * bub);
		a = (1.0 - smoothstep(0.12, SPLASH_LIFE, s)) * (1.0 - smoothstep(0.85, 1.0, e)) * max(film * 0.5 * (1.0 - 0.5 * q), froth * (0.6 + 0.3 * bub));
	}
	if (a < 0.01) { discard; }
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = a;
	ROUGHNESS = 0.08;
	SPECULAR = 0.65;
}
"""
static var _mats := {}
static var _shaders := {}   # seen from both sides or not -> the shader


static func _mat(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	if m.begins_with("arm:"):   # (the armoury's own swords on the blacksmith's rack, in its own materials)
		out = load("res://scripts/armoury.gd")._mat(m.get_slice(":", 1))
	elif m == "coal":
		out = Smithy.coal_mat()
	elif m == "beer":
		var bsh: Shader = load("res://scripts/shader_ahead.gd").of(BEER_SHADER)
		var bm := ShaderMaterial.new()
		bm.shader = bsh
		out = bm
	elif MODES.has(m):
		var two := m == "canvas"
		if not _shaders.has(two):   # (one for them all, Dec 25: each copy took the main thread 50 to 80 ms, and as much again for its look)
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER if not two else SHADER.replace("render_mode diffuse_burley;", "render_mode diffuse_burley, cull_disabled;"))
			_shaders[two] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _shaders[two]
		sm.set_shader_parameter("mode", MODES[m])
		if m == "lime":
			sm.set_shader_parameter("clean", true)
		if m == "stoneuv":
			sm.set_shader_parameter("use_uv", true)
		out = sm
	else:
		match m:
			"iron": out = RM._paint(Color.WHITE, 0.6, 0.4)
			"lead": out = RM._paint(Color.WHITE, 0.55, 0.3)
			"gold": out = RM._paint(Color.WHITE, 0.3, 0.7)
			"rope": out = RM._paint(Color.WHITE, 0.95, 0.0)
			"glow": out = RM._glow(Color(1.0, 0.45, 0.12), 3.0)
			"fruit": out = Produce.DP.material()
			"water":
				var w := StandardMaterial3D.new()
				w.vertex_color_use_as_albedo = true
				w.vertex_color_is_srgb = true
				w.roughness = 0.04
				w.metallic_specular = 0.9
				out = w
			_: out = RM._paint(Color.WHITE, 0.8, 0.0)
	_mats[m] = out
	return out


# ---------------------------------------------------------------- buckets

static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		if m in ["oak", "beer"]:   # (RM._board writes its own normals and UV: never smoothed; the beer its own UV)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			k[m] = st
		else:
			k[m] = P.begin()
	return k[m]


static func _finish(k: Dictionary) -> Array:
	var out := []
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var mesh: ArrayMesh = (k[m] as SurfaceTool).commit() if m in ["oak", "beer"] else CP._end(k[m], true)
		if mesh.get_surface_count() > 0:
			out.append([m, mesh])
	return out


static func _build(root: Node3D, id: String, make: Callable) -> void:
	var made := RM._cached("village_a:" + id, func() -> Array:
		var k := {}
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		make.call(k, rng)
		# (the church's stone is left as built: moving it opens a gap under its gilt orb, tests/test_faces.gd finds)
		var out := unfight(_finish(k), ["water", "glow", "beer", "gold"] + (["stone"] if "church" in id else []))
		var so := sole(out, ["canvas", "water", "glow", "beer"])
		if so != null:
			out.append(["sole", so])
		return out)
	for e: Array in made:
		if e[0] == "sole":
			put_sole(root, e[1])
			continue
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = str(e[0]).replace(":", "_").capitalize()
		if e[0] in ["glass", "water", "glow", "gold", "beer", "coal", "fruit"] or str(e[0]).begins_with("arm:"):
			mi.set_meta("no_grime", true)
		if e[0] == "beer":   # (the tavern's trickle and puddle: walked through)
			mi.set_meta("no_collide", true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fit(root, id)


# The last few percent: scaled and moved onto the catalog's box, so it stands exactly where the KayKit one did.
static func _fit(root: Node3D, id: String) -> void:
	var want: Vector3 = SIZE[id]
	var box := AABB()
	var first := true
	for c in root.get_children():
		if c is MeshInstance3D:
			var b: AABB = (c as MeshInstance3D).mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		return
	root.set_meta("raw_box", box)
	var s := Vector3(want.x / box.size.x, want.y / box.size.y, want.z / box.size.z)
	var o := Vector3(-want.x * 0.5 - box.position.x * s.x, -box.position.y * s.y, -want.z * 0.5 - box.position.z * s.z)
	for c in root.get_children():
		if c is MeshInstance3D or c.name == "Sole":
			(c as Node3D).transform = Transform3D(Basis.from_scale(s), o)


# The sole (Ted, Dec 17: the archery range "does not render properly from beneath"). These buildings were drawn to be
# seen from above the ground: plinths, floors and steps have tops and no bottoms, so where a sculpted slope drops
# away under one, the camera looks up through it into the backs of its walls (and, in a hollow tower, up into the
# void between the ground and its first floor). `sole(made)` looks straight down through the finished meshes on a
# SOLE_CELL grid. Every spot whose lowest surface is within SOLE_GROUND of the model's foot, and every spot walled in
# on all four sides by walls that come down near the ground (inside a hollow tower), gets a downward-facing cap at the
# ground (4 mm under the foot, so `_fit` and the flicker check never see it), unless its lowest surface is already a
# bottom lying on the ground; the caps are merged into rectangles and grown one cell into bare ground round the
# edge, so no sliver stays open. Higher open undersides are left as drawn: reversed copies of the surfaces (tried:
# all of them, the high ones, the steep ones; 4 mm under or on the same corners) each made new see-through edges
# round the copies. The mine's hill is a shell whose slant shows from below (tests/test_faces.gd UNDER_KNOWN). Returns null when nothing
# is open. Shared: refined_village_b.gd's `_make` calls it too.
# `skip`: buckets drawn two-sided or not solid (canvas, water...). Checked by tests/test_faces.gd's underside rays.
const SOLE_CELL := 0.1
const SOLE_GROUND := 1.2
const SOLE_COL := Color(0.3, 0.28, 0.25, RUBBLE)

static func sole(made: Array, skip := []) -> ArrayMesh:
	var tris := PackedVector3Array()
	var ups := PackedByteArray()
	var walls := PackedVector3Array()   # (upright triangles, for which spots are walled in)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for e: Array in made:
		if e[0] in skip:
			continue
		var mesh: ArrayMesh = e[1]
		for si in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var lit := not nn.is_empty()
			for t in range(0, idx.size() - 2, 3):
				var ia := idx[t]
				var ib := idx[t + 1]
				var ic := idx[t + 2]
				var a := v[ia]
				var b := v[ib]
				var c := v[ic]
				lo = lo.min(a).min(b).min(c)
				hi = hi.max(a).max(b).max(c)
				var g := (b - a).cross(c - a)
				if lit:
					if g.dot(nn[ia] + nn[ib] + nn[ic]) < 0.0:
						g = -g
				else:
					g = -g   # (Godot's front is clockwise)
				var gl := g.length()
				if gl < 1e-9:
					continue
				var level := absf(g.y / gl)
				if level < 0.3:
					walls.append(a)
					walls.append(b)
					walls.append(c)
				if level < 0.05:
					continue   # (upright: it covers no ground)
				tris.append(a)
				tris.append(b)
				tris.append(c)
				ups.append(1 if g.y > 0.0 else 0)
	if tris.is_empty():
		return null
	var C := SOLE_CELL
	var nx := ceili((hi.x - lo.x) / C)
	var nz := ceili((hi.z - lo.z) / C)
	var low := PackedFloat32Array()
	low.resize(nx * nz)
	low.fill(INF)
	var up := PackedByteArray()
	up.resize(nx * nz)
	up.fill(0)
	var mid_x := PackedFloat64Array()   # (the middle of each column of cells, and of each row)
	var mid_z := PackedFloat64Array()
	for i in nx:
		mid_x.append(lo.x + (i + 0.5) * C)
	for j in nz:
		mid_z.append(lo.z + (j + 0.5) * C)
	for t in tris.size() / 3:
		var a := tris[t * 3]
		var b := tris[t * 3 + 1]
		var c := tris[t * 3 + 2]
		var i0 := maxi(0, floori((minf(a.x, minf(b.x, c.x)) - lo.x) / C - 0.5))
		var i1 := mini(nx - 1, ceili((maxf(a.x, maxf(b.x, c.x)) - lo.x) / C - 0.5))
		var j0 := maxi(0, floori((minf(a.z, minf(b.z, c.z)) - lo.z) / C - 0.5))
		var j1 := mini(nz - 1, ceili((maxf(a.z, maxf(b.z, c.z)) - lo.z) / C - 0.5))
		var bx := b.x - a.x
		var bz := b.z - a.z
		var cx := c.x - a.x
		var cz := c.z - a.z
		var d := bx * cz - cx * bz
		if absf(d) < 1e-12:
			continue
		var az := a.z
		for i in range(i0, i1 + 1):
			var px := mid_x[i] - a.x
			var px_cz := px * cz
			var px_bz := px * bz
			for j in range(j0, j1 + 1):   # (nine cells in ten lie beside the triangle: out as soon as that is sure)
				var pz := mid_z[j] - az
				var w1 := (px_cz - cx * pz) / d
				if w1 < -1e-6:
					continue
				var w2 := (bx * pz - px_bz) / d
				if w2 < -1e-6 or w1 + w2 > 1.0 + 1e-6:
					continue
				var y := a.y + w1 * (b.y - a.y) + w2 * (c.y - a.y)
				var q := j * nx + i
				if y < low[q]:
					low[q] = y
					up[q] = ups[t]
	# what each open cell's cap is: its height (ground or just under the surface), or NAN for none
	var cap := PackedFloat32Array()
	cap.resize(nx * nz)
	cap.fill(NAN)
	# walled-in spots: a wall that comes down within SOLE_GROUND of the foot on its row both ways and its column both ways
	var wall := PackedByteArray()
	wall.resize(nx * nz)
	wall.fill(0)
	for t in range(0, walls.size(), 3):
		if minf(walls[t].y, minf(walls[t + 1].y, walls[t + 2].y)) - lo.y > SOLE_GROUND:
			continue
		for e in 3:
			var a := walls[t + e]
			var b := walls[t + (e + 1) % 3]
			var steps := maxi(1, ceili(Vector2(b.x - a.x, b.z - a.z).length() / (C * 0.5)))
			for k in steps + 1:
				var p := a.lerp(b, float(k) / steps)
				var i := clampi(floori((p.x - lo.x) / C), 0, nx - 1)
				var j := clampi(floori((p.z - lo.z) / C), 0, nz - 1)
				wall[j * nx + i] = 1
	var inside := PackedByteArray()
	inside.resize(nx * nz)
	inside.fill(1)
	for pass_ in 4:   # (-x, +x, -z, +z: has a wall been met on the way here?)
		var along_x := pass_ < 2
		var back := pass_ % 2 == 1
		var outer := nz if along_x else nx
		var inner := nx if along_x else nz
		for o in outer:
			for m in inner:   # (up to the first wall)
				var mm := inner - 1 - m if back else m
				var q := o * nx + mm if along_x else mm * nx + o
				if wall[q] == 1:
					break
				inside[q] = 0
	var ground := lo.y - 0.004
	for q in nx * nz:
		if low[q] == INF:
			if inside[q] == 1:
				cap[q] = ground
			continue
		if low[q] - lo.y <= SOLE_GROUND or inside[q] == 1:
			if up[q] == 1 or low[q] - lo.y > 0.02:
				cap[q] = ground
	for q in nx * nz:   # (grow the ground caps one cell into uncovered ground)
		if low[q] == INF:
			var i := q % nx
			var j := q / nx
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var ii := i + o.x
				var jj := j + o.y
				if ii >= 0 and jj >= 0 and ii < nx and jj < nz and low[jj * nx + ii] != INF and cap[jj * nx + ii] == ground:
					cap[q] = ground
					break
	var st := P.begin()
	var done := PackedByteArray()
	done.resize(nx * nz)
	done.fill(0)
	var n := 0
	for j in nz:
		for i in nx:
			var q := j * nx + i
			if done[q] == 1 or is_nan(cap[q]):
				continue
			var h := cap[q]
			var i2 := i
			while i2 + 1 < nx and done[j * nx + i2 + 1] == 0 and is_equal_approx(cap[j * nx + i2 + 1], h):
				i2 += 1
			var j2 := j
			var grow := true
			while grow and j2 + 1 < nz:
				for ii in range(i, i2 + 1):
					var qq := (j2 + 1) * nx + ii
					if done[qq] == 1 or not is_equal_approx(cap[qq], h):
						grow = false
						break
				if grow:
					j2 += 1
			for jj in range(j, j2 + 1):
				for ii in range(i, i2 + 1):
					done[jj * nx + ii] = 1
			var x0 := lo.x + i * C
			var x1 := lo.x + (i2 + 1) * C
			var z0 := lo.z + j * C
			var z1 := lo.z + (j2 + 1) * C
			P.grp(st)
			CP._quad(st, Vector3(x0, h, z0), Vector3(x1, h, z0), Vector3(x1, h, z1), Vector3(x0, h, z1), SOLE_COL, Vector3.DOWN)
			n += 1
	P.grp0(st)
	if n == 0:
		return null
	return CP._end(st, true)


# The sole goes in as a one-copy MultiMeshInstance3D named "Sole": `RM._stand` and `_fit` stand a model on the lowest of
# its MeshInstances, and the sole (4 mm under the foot, a cell past its edges) must not lift or shift the building; it
# is moved along with the rest. No collision (Models builds that from MeshInstances), no shadow.
# Same-plane faces (Ted, Dec 17: the lumber mill "flickers a little between different wall-states"; every village
# model had such pairs: watermill ~1,000, castle, church...). Two faces facing the same way within 3 mm of one plane,
# overlapping by more than 4 cm2, fight in the depth buffer. After a model is built, its parts (triangles joined across
# shared edges, corners welded 0.5 mm apart) are checked pair by pair; of each fighting pair the smaller part is made
# thinner along the face's normal about its middle, so that face ends 4.5 mm inside the other's plane (both its faces
# there move in alike), or, if it is thin, moved back that far; where both parts of a pair would move alike, one goes
# 4.5 mm further in.
# Up to ten passes (a part moved can meet another; most models settle in two or three). `skip`: buckets left alone.
const UNFIGHT_GAP := 0.004   # (wider than the test's 3 mm: a model is scaled a little after this, to its size)
const UNFIGHT_AREA := 0.0004


static func unfight(made: Array, skip := []) -> Array:
	var g := _gather(made, skip)
	for pass_i in 10:
		_join(g)
		var moves := _fights(g)
		if moves.is_empty():
			break
		made = _apply_moves(made, moves, skip, g)
	return made


# What stays the same from pass to pass: every corner of the model in one row ("pos": _apply_moves moves them), where each surface's begin
# ("runs"), its triangles, which of them are left alone, and which hang together by a corner of the buffer ("hang": each on one that comes
# later, the last of them on itself).
static func _gather(made: Array, skip: Array) -> Dictionary:
	var pos := PackedVector3Array()
	var tris := PackedInt32Array()   # numbers in pos, 3 a triangle
	var tskip := PackedByteArray()
	var runs := []   # [entry index, surface, first vertex, vertex count]
	for ei in made.size():
		var e: Array = made[ei]
		if not e[1] is ArrayMesh:
			continue
		var mesh: ArrayMesh = e[1]
		var alone := 1 if e[0] in skip else 0
		for si in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx = PackedInt32Array(range(vs.size()))
			var base := pos.size()
			runs.append([ei, si, base, vs.size()])
			# (skipped buckets are gathered too: a part joined to one, such as the stone a gilt cross's open rim sits on, stays)
			for t in range(0, idx.size() - 2, 3):
				tris.append(base + idx[t])
				tris.append(base + idx[t + 1])
				tris.append(base + idx[t + 2])
				tskip.append(alone)
			pos.append_array(vs)
	var nt := tris.size() / 3
	# (triangles sharing one vertex of the buffer are one part: it can only move one way)
	var hang := PackedInt32Array(range(nt))
	var vfirst := PackedInt32Array()
	vfirst.resize(pos.size())
	vfirst.fill(-1)
	var at := 0
	for t in nt:
		for k in 3:
			var v := tris[at]
			at += 1
			var o := vfirst[v]
			if o < 0:
				vfirst[v] = t
				continue
			while hang[o] != o:
				hang[o] = hang[hang[o]]
				o = hang[o]
			hang[o] = t
	return {"pos": pos, "runs": runs, "tris": tris, "tskip": tskip, "hang": hang}


# Parts: triangles joined across shared edges, corners within half a millimetre counting as one. (Not through a shared corner alone: two
# rafters crossing at a ridge touch at a point and are two parts.) Each goes by the number of one of its triangles. Into g: "tpart" (a
# triangle's), "vpart" (a corner's), "pskip" (those that have a triangle to leave alone).
static func _join(g: Dictionary) -> void:
	var pos: PackedVector3Array = g["pos"]
	var tris: PackedInt32Array = g["tris"]
	var tskip: PackedByteArray = g["tskip"]
	var hang: PackedInt32Array = g["hang"].duplicate()
	var nt := tris.size() / 3
	var where := PackedInt64Array()   # each corner's place, half a millimetre fine, in one number (21 bits a way: 500 m)
	for v in pos:
		where.append((roundi(v.x * 2000.0) & 0x1fffff) << 42 | (roundi(v.y * 2000.0) & 0x1fffff) << 21 | (roundi(v.z * 2000.0) & 0x1fffff))
	var places := where.duplicate()
	places.sort()
	var wid := PackedInt32Array()     # its number: the same for two at one place
	for w in where:
		wid.append(places.bsearch(w))
	# every edge (its two places' numbers, the lower first) with which one it is, in one number: sorted, those on the same places lie together
	var edges := PackedInt64Array()
	var at := 0
	for t in nt:
		var a := wid[tris[at]]
		var b := wid[tris[at + 1]]
		var c := wid[tris[at + 2]]
		edges.append((a << 42 | b << 22 if a < b else b << 42 | a << 22) | at)
		edges.append((b << 42 | c << 22 if b < c else c << 42 | b << 22) | at + 1)
		edges.append((c << 42 | a << 22 if c < a else a << 42 | c << 22) | at + 2)
		at += 3
	edges.sort()
	var other := PackedInt32Array()   # an edge -> the first triangle that has it, if that is another
	other.resize(nt * 3)
	other.fill(-1)
	var last := -1
	var first := 0
	for e in edges:
		if e >> 22 != last:
			last = e >> 22
			first = (e & 0x3fffff) / 3
		else:
			other[e & 0x3fffff] = first
	at = 0
	for o in other:
		if o >= 0:
			var t := at / 3
			while hang[t] != t:
				hang[t] = hang[hang[t]]
				t = hang[t]
			while hang[o] != o:
				hang[o] = hang[hang[o]]
				o = hang[o]
			if t != o:
				hang[o] = t
		at += 1
	var tpart := PackedInt32Array()
	tpart.resize(nt)
	var vpart := PackedInt32Array()
	vpart.resize(pos.size())
	vpart.fill(-1)
	var pskip := {}
	at = 0
	for t in nt:
		var part := t
		while hang[part] != part:
			part = hang[part]
		hang[t] = part
		tpart[t] = part
		if tskip[t] == 1:
			pskip[part] = true
		vpart[tris[at]] = part
		vpart[tris[at + 1]] = part
		vpart[tris[at + 2]] = part
		at += 3
	g["tpart"] = tpart
	g["vpart"] = vpart
	g["pskip"] = pskip


# Which parts to move: {part: {normal: [the way it goes in, how far]}} (each part only once a normal).
static func _fights(g: Dictionary) -> Dictionary:
	var pos: PackedVector3Array = g["pos"]
	var tris: PackedInt32Array = g["tris"]
	var vpart: PackedInt32Array = g["vpart"]
	var tpart: PackedInt32Array = g["tpart"]
	var tskip: PackedByteArray = g["tskip"]
	var pskip: Dictionary = g["pskip"]
	var nt := tris.size() / 3
	var tn := PackedVector3Array()
	tn.resize(nt)
	# which way each face looks (21 bits), how far out it lies in steps of UNFIGHT_GAP (20) and which it is (22), in one number: sorted, those
	# in one plane lie together, and next to them those one step further out
	var keys := PackedInt64Array()
	for t in nt:
		if tskip[t] == 1:
			continue
		var a := pos[tris[t * 3]]
		var n := (pos[tris[t * 3 + 2]] - a).cross(pos[tris[t * 3 + 1]] - a)   # (clockwise is the front)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		tn[t] = n
		keys.append(((roundi(n.x * 40.0) + 64) << 14 | (roundi(n.y * 40.0) + 64) << 7 | (roundi(n.z * 40.0) + 64)) << 42
				| (floori(n.dot(a) / UNFIGHT_GAP) + 0x80000) << 22 | t)
	keys.sort()
	var planes := PackedInt64Array()   # (the first face of each, and where it begins in keys: gone through in the order of their first faces)
	var begins := PackedInt32Array()
	var parts := PackedInt32Array()
	var last := -1
	for i in keys.size():
		var t := keys[i] & 0x3fffff
		parts.append(tpart[t])
		if keys[i] >> 22 != last:
			last = keys[i] >> 22
			planes.append(t << 22 | begins.size())
			begins.append(i)
	begins.append(keys.size())
	planes.sort()
	var size := {}   # part -> its box (made when the first two are found to fight: the last look over a model finds none)
	var moves := {}
	var pairs := []
	for plane in planes:
		var pl := plane & 0x3fffff
		var from := begins[pl]
		var mine := begins[pl + 1]
		var to := mine
		if mine < keys.size() and keys[mine] >> 22 == (keys[from] >> 22) + 1:
			to = begins[pl + 2]
		var several := false   # (one part's faces only: it doesn't fight itself)
		for i in range(from + 1, to):
			if parts[i] != parts[from]:
				several = true
				break
		if not several:
			continue
		var n := tn[keys[from] & 0x3fffff]
		var ax := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var ay := n.cross(ax)
		var x0 := PackedFloat32Array()   # each face's box in that plane
		var y0 := PackedFloat32Array()
		var x1 := PackedFloat32Array()
		var y1 := PackedFloat32Array()
		for i in range(from, to):
			var t := (keys[i] & 0x3fffff) * 3
			var a := pos[tris[t]]
			var b := pos[tris[t + 1]]
			var c := pos[tris[t + 2]]
			var bx := Rect2(Vector2(a.dot(ax), a.dot(ay)), Vector2.ZERO).expand(Vector2(b.dot(ax), b.dot(ay))).expand(Vector2(c.dot(ax), c.dot(ay)))
			var far := bx.end
			x0.append(bx.position.x)
			y0.append(bx.position.y)
			x1.append(far.x)
			y1.append(far.y)
		if not _meet(parts, from, x0, y0, x1, y1):
			continue
		var sorted := range(to - from)
		sorted.sort_custom(func(u: int, v: int) -> bool: return x0[u] < x0[v])   # (a sweep along x: only boxes that overlap in x are tried)
		var row := PackedInt32Array(sorted)
		var own := mine - from
		for a in row.size():
			var i := row[a]
			var p1 := parts[from + i]
			var left := x0[i]
			var low := y0[i]
			var right := x1[i]
			var high := y1[i]
			for b in range(a + 1, row.size()):
				var j := row[b]
				if x0[j] > right:
					break
				var p2 := parts[from + j]
				if p2 == p1 or (i >= own and j >= own):
					continue   # (both one step further out: tried there)
				if left >= x1[j] or right <= x0[j] or low >= y1[j] or high <= y0[j]:
					continue
				var t1 := keys[from + i] & 0x3fffff
				var t2 := keys[from + j] & 0x3fffff
				var n1 := tn[t1]
				var d1 := n1.dot(pos[tris[t1 * 3]])
				if n1.dot(tn[t2]) < 0.9995 or absf(n1.dot(pos[tris[t2 * 3]]) - d1) > UNFIGHT_GAP:
					continue
				var area := 0.0
				for poly: PackedVector2Array in Geometry2D.intersect_polygons(_flat(pos, tris, t1, ax, ay), _flat(pos, tris, t2, ax, ay)):
					for k in poly.size():
						area += poly[k].cross(poly[(k + 1) % poly.size()]) * 0.5
				if absf(area) < UNFIGHT_AREA:
					continue
				if size.is_empty():
					for v in pos.size():
						var pt := vpart[v]
						if pt >= 0:
							size[pt] = AABB(pos[v], Vector3.ZERO) if not size.has(pt) else (size[pt] as AABB).expand(pos[v])
				var b1: AABB = size[p1]
				var b2: AABB = size[p2]
				var who := p1 if b1.get_volume() + b1.size.length() * 1e-4 < b2.get_volume() + b2.size.length() * 1e-4 else p2
				if pskip.has(who):
					if pskip.has(p1 + p2 - who):
						continue
					who = p1 + p2 - who
				var nk := n1.abs().snapped(Vector3.ONE * 0.01)
				# how far its face must go in: past the other's plane and 4.5 mm on (beyond UNFIGHT_GAP) if it stands out of it
				var dd := n1.dot(pos[tris[t2 * 3]]) - d1
				var lead := -dd if who == p1 else dd
				var m := maxf(lead, 0.0) + 0.0045
				if not moves.has(who):
					moves[who] = {}
				if moves[who].has(nk):
					moves[who][nk][1] = maxf(moves[who][nk][1], m)
				else:
					moves[who][nk] = [n1.abs(), m]
				pairs.append([p1, p2, nk])
	# a pair whose two parts are both made thinner the same way stays in one plane: one of them goes 4.5 mm further in
	for e: Array in pairs:
		var a: int = e[0]
		var b: int = e[1]
		if moves.has(a) and moves.has(b) and (moves[a] as Dictionary).has(e[2]) and (moves[b] as Dictionary).has(e[2]):
			if absf(moves[a][e[2]][1] - moves[b][e[2]][1]) < UNFIGHT_GAP:
				moves[maxi(a, b)][e[2]][1] = maxf(moves[a][e[2]][1], moves[b][e[2]][1]) + 0.0045
	return moves


# Do the faces of any two parts here lie over one another, as far as a box round each part's tells? (In one plane of ten.) `parts` from
# `from` on: whose each face is; the rest: their boxes.
static func _meet(parts: PackedInt32Array, from: int, x0: PackedFloat32Array, y0: PackedFloat32Array, x1: PackedFloat32Array, y1: PackedFloat32Array) -> bool:
	var who := PackedInt32Array()
	var lo := PackedVector2Array()
	var hi := PackedVector2Array()
	var k := -1
	for i in x0.size():
		var part := parts[from + i]
		if k < 0 or who[k] != part:
			k = who.find(part)
			if k < 0:
				k = who.size()
				who.append(part)
				lo.append(Vector2(x0[i], y0[i]))
				hi.append(Vector2(x1[i], y1[i]))
				continue
		lo[k] = lo[k].min(Vector2(x0[i], y0[i]))
		hi[k] = hi[k].max(Vector2(x1[i], y1[i]))
	for a in who.size():
		var l := lo[a]
		var h := hi[a]
		for b in range(a + 1, who.size()):
			if l.x < hi[b].x and h.x > lo[b].x and l.y < hi[b].y and h.y > lo[b].y:
				return true
	return false


# A triangle seen along its normal.
static func _flat(pos: PackedVector3Array, tris: PackedInt32Array, t: int, ax: Vector3, ay: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 3:
		var p := pos[tris[t * 3 + k]]
		out.append(Vector2(p.dot(ax), p.dot(ay)))
	return out


# Make each part thinner along its normals (or move a sheet back), then put the meshes back together.
static func _apply_moves(made: Array, moves: Dictionary, skip: Array, g: Dictionary) -> Array:
	var pos: PackedVector3Array = g["pos"]
	var vpart: PackedInt32Array = g["vpart"]
	var own := {}   # part -> its points
	for pt: int in moves:
		own[pt] = PackedInt32Array()
	for i in pos.size():
		if own.has(vpart[i]):
			own[vpart[i]].append(i)
	for pt: int in moves:
		var pts: PackedInt32Array = own[pt]
		var spans := []   # how far it reaches along each of its normals, before anything of it moves
		for e: Array in moves[pt].values():
			var n: Vector3 = e[0]
			var lo := INF
			var hi := -INF
			for i in pts:
				var d := pos[i].dot(n)
				lo = minf(lo, d)
				hi = maxf(hi, d)
			spans.append(Vector2(lo, hi))
		for e: Array in moves[pt].values():
			var n: Vector3 = e[0]
			var m: float = e[1]
			var sp: Vector2 = spans.pop_front()
			var ext := sp.y - sp.x
			if ext < 4.0 * m + 0.01:
				for i in pts:
					pos[i] -= n * m
			elif n.y > 0.99 and absf(sp.x) < 0.002:
				# standing on the ground: only its top comes down (its foot stays on the ground, where `sole` finds it)
				for i in pts:
					var d := pos[i].dot(n)
					pos[i] += n * ((sp.x + (d - sp.x) * (ext - m) / ext) - d)
			else:
				var mid := (sp.x + sp.y) * 0.5
				for i in pts:
					var d := pos[i].dot(n)
					pos[i] += n * ((mid + (d - mid) * (ext - 2.0 * m) / ext) - d)
	g["pos"] = pos
	var out := made.duplicate()
	var by_entry := {}
	for r: Array in g["runs"]:
		if not by_entry.has(r[0]):
			by_entry[r[0]] = {}
		by_entry[r[0]][r[1]] = r
	for ei: int in by_entry:
		if made[ei][0] in skip:
			continue   # (never moved)
		var src: ArrayMesh = made[ei][1]
		var mesh := ArrayMesh.new()
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			if by_entry[ei].has(si):
				var r: Array = by_entry[ei][si]
				arr[Mesh.ARRAY_VERTEX] = pos.slice(r[2], r[2] + r[3])
			mesh.add_surface_from_arrays(src.surface_get_primitive_type(si), arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, src.surface_get_material(si))
			mesh.surface_set_name(mesh.get_surface_count() - 1, src.surface_get_name(si))
		out[ei] = [made[ei][0], mesh]
	return out


static func put_sole(root: Node3D, mesh: ArrayMesh, at := Transform3D.IDENTITY) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 1
	load("res://scripts/multi_fill.gd").fill(mm, [Transform3D.IDENTITY])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat("stone")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.transform = at
	mmi.name = "Sole"
	root.add_child(mmi)
	return mmi


# ---------------------------------------------------------------- the kit: flat shapes

# A flat polygon (any simple outline, all in one plane), facing `out`.
static func _poly(st: SurfaceTool, pts: Array, col: Color, out: Vector3) -> void:
	var n := out.normalized()
	var u := Vector3.ZERO
	for i in range(1, pts.size()):
		u = (pts[i] as Vector3) - pts[0]
		if u.length() > 0.0001:
			break
	u = (u - n * u.dot(n)).normalized()
	var v := n.cross(u)
	var flat := PackedVector2Array()
	for p: Vector3 in pts:
		flat.append(Vector2((p - pts[0]).dot(u), (p - pts[0]).dot(v)))
	var idx := Geometry2D.triangulate_polygon(flat)
	P.grp(st)
	if idx.is_empty():
		for i in range(1, pts.size() - 1):
			CP._tri(st, pts[0], pts[i], pts[i + 1], col, n)
	else:
		for i in range(0, idx.size(), 3):
			CP._tri(st, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], col, n)
	P.grp0(st)


# A solid from a plan outline (x, z), y0 up to y1.
static func _prism(st: SurfaceTool, pts: Array, y0: float, y1: float, col: Color, bottom := true, top := true, side_col := Color(-1, 0, 0)) -> void:
	var n := pts.size()
	var cen := Vector2.ZERO
	for p: Vector2 in pts:
		cen += p
	cen /= n
	if side_col.r < 0.0:
		side_col = col
	if top:
		_poly(st, pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y1, p.y)), col, Vector3.UP)
	if bottom:
		_poly(st, pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y0, p.y)), col, Vector3.DOWN)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var e := b - a
		var o := Vector3(e.y, 0, -e.x)
		var mid := (a + b) * 0.5 - cen
		if o.dot(Vector3(mid.x, 0, mid.y)) < 0.0:
			o = -o
		P.grp(st)
		CP._quad(st, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), side_col, o)
	P.grp0(st)


# A sheet with a thickness: its top face `pts` (one plane), `th` down its normal (the side facing `up`).
static func _sheet(st: SurfaceTool, pts: Array, th: float, col: Color, up := Vector3.UP, edge_col := Color(-1, 0, 0)) -> void:
	var nrm := Vector3.ZERO
	var m := pts.size()
	for i in m:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % m]
		nrm += Vector3((a.y - c.y) * (a.z + c.z), (a.z - c.z) * (a.x + c.x), (a.x - c.x) * (a.y + c.y))
	nrm = nrm.normalized()
	var wind := nrm   # (the outline runs counter-clockwise round this: an edge's outside is (c - a) x wind)
	if nrm.dot(up) < 0.0:
		nrm = -nrm
	if edge_col.r < 0.0:
		edge_col = col.darkened(0.1)
	var bot := pts.map(func(p: Vector3) -> Vector3: return p - nrm * th)
	_poly(st, pts, col, nrm)
	_poly(st, bot, col.darkened(0.15), -nrm)
	for i in m:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % m]
		# (Dec 14: by the winding, not by the middle: on a curved outline (the church orb's wing coverts) the edges along
		# its hollow side faced inward, and test_faces found them flipped)
		var side := (c - a).cross(wind).normalized()
		P.grp(st)
		CP._quad(st, a, c, bot[(i + 1) % m], bot[i], edge_col, side)
	P.grp0(st)


# A round rod from a to b, capped (posts, poles, axles, rungs).
static func _rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, sides := 8, caps := true) -> void:
	var ax := (b - a).normalized()
	var s := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := ax.cross(s)
	var ra := []
	var rb := []
	for j in sides:
		var t := TAU * j / sides
		var d := s * cos(t) + u * sin(t)
		ra.append(a + d * r)
		rb.append(b + d * r)
	P.grp(st)
	for j in sides:
		var j1 := (j + 1) % sides
		CP._quad(st, ra[j], rb[j], rb[j1], ra[j1], col, ((ra[j] + ra[j1]) * 0.5 - a))
	if caps:
		_poly(st, ra, col.darkened(0.08), -ax)
		_poly(st, rb, col.darkened(0.08), ax)
	P.grp0(st)


# P.tube with both ends shut: a short blunt point a few mm past each end (P.tube leaves them open, and test_faces saw
# into the lead hip rolls through them, Dec 14).
static func _shut_tube(st: SurfaceTool, pts: Array, r: float, col: Color, sides := 6) -> void:
	var n := pts.size()
	var d0: Vector3 = ((pts[1] as Vector3) - pts[0]).normalized()
	var d1: Vector3 = ((pts[n - 1] as Vector3) - pts[n - 2]).normalized()
	var radii := [0.0]
	for i in n:
		radii.append(r)
	radii.append(0.0)
	CP._tube(st, [(pts[0] as Vector3) - d0 * r * 0.4] + pts + [(pts[n - 1] as Vector3) + d1 * r * 0.4], radii, col, sides)


# Turned round a vertical axis through c, with UV laid on it (metres round, metres up the profile) so stone courses
# run round a curved wall unbroken: prof = [[radius, y], ...] traced upward; `inward` faces the axis. Into "stoneuv".
static func _lathe_uv(k: Dictionary, c: Vector3, prof: Array, n: int, col: Color, inward := false, a_from := 0.0, a_to := TAU, m := "stoneuv") -> void:
	var st := _s(k, m)
	var run := [0.0]
	for i in range(1, prof.size()):
		run.append(float(run[-1]) + Vector2(float(prof[i][0]) - float(prof[i - 1][0]), float(prof[i][1]) - float(prof[i - 1][1])).length())
	var rm := 0.0
	for p: Array in prof:
		rm = maxf(rm, float(p[0]))
	P.grp(st)
	for i in prof.size() - 1:
		var r0: float = prof[i][0]
		var y0: float = prof[i][1]
		var r1: float = prof[i + 1][0]
		var y1: float = prof[i + 1][1]
		for j in n:
			var a0 := lerpf(a_from, a_to, float(j) / n)
			var a1 := lerpf(a_from, a_to, float(j + 1) / n)
			var am := (a0 + a1) * 0.5
			var p00 := c + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := c + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := c + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := c + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var u0 := Vector2(a0 * rm, run[i])
			var u1 := Vector2(a1 * rm, run[i])
			var u2 := Vector2(a0 * rm, run[i + 1])
			var u3 := Vector2(a1 * rm, run[i + 1])
			var out := Vector3(cos(am), 0, sin(am)) * (y1 - y0) + Vector3.UP * (r0 - r1)
			if inward:
				out = -out
			if r1 > 0.0001:
				_uvtri(st, p00, p10, p11, u0, u2, u3, col, out)
			if r0 > 0.0001:
				_uvtri(st, p00, p11, p01, u0, u3, u1, col, out)
	P.grp0(st)


static func _uvtri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	for e: Array in [[a, ua], [b, ub], [c, uc]]:
		st.set_color(col)
		st.set_uv(e[1])
		st.add_vertex(e[0])


# A regular n-gon's corners round c (in plan), corner 0 at angle a0.
static func _ngon(c: Vector2, r: float, n: int, a0 := 0.0) -> Array:
	var out := []
	for i in n:
		var a := a0 + TAU * i / n
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# ---------------------------------------------------------------- the kit: walls with openings

# Clip a convex outline to one side of a line: keep where sign * (p[axis] - at) <= 0.
static func _clip(pts: Array, axis: int, at: float, keep_below: bool) -> Array:
	var out := []
	var n := pts.size()
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var da := (a[axis] - at) * (1.0 if keep_below else -1.0)
		var db := (b[axis] - at) * (1.0 if keep_below else -1.0)
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


# An opening's outline, round from its bottom-left corner: [x0, x1, y0, y1, arch] (0 square, 1 round, 2 pointed,
# 3 a flat segmental arch). Points are face coordinates (x along, y up).
static func _outline(h: Array) -> Array:
	var x0: float = h[0]
	var x1: float = h[1]
	var y0: float = h[2]
	var y1: float = h[3]
	var arch: int = h[4] if h.size() > 4 else 0
	var r := (x1 - x0) * 0.5
	var pts := [Vector2(x0, y0), Vector2(x1, y0)]
	match arch:
		1:
			var spring := y1 - r
			for i in 13:
				var a := PI * i / 12.0
				pts.append(Vector2(x0 + r + cos(a) * r, spring + sin(a) * r))
		2:
			var w := x1 - x0
			var spring := y1 - w * 0.866
			for i in 7:
				var a := deg_to_rad(60.0) * i / 6.0
				pts.append(Vector2(x0 + cos(a) * w, spring + sin(a) * w))
			for i in range(1, 7):
				var a := deg_to_rad(120.0) + deg_to_rad(60.0) * i / 6.0
				pts.append(Vector2(x1 + cos(a) * w, spring + sin(a) * w))
		3:
			var rise := r * 0.35
			var big := (r * r + rise * rise) / (2.0 * rise)
			var cy := y1 - big
			var half := asin(r / big)
			for i in 9:
				var a := PI * 0.5 - half + 2.0 * half * i / 8.0
				pts.append(Vector2(x0 + r + cos(a) * big, cy + sin(a) * big))
			pts[2] = Vector2(x1, cy + cos(half) * big)
			pts[pts.size() - 1] = Vector2(x0, cy + cos(half) * big)
		_:
			pts.append(Vector2(x1, y1))
			pts.append(Vector2(x0, y1))
	return pts


# A flat wall face: the convex outline `outer` (face coordinates, anticlockwise) laid on the plane o + u*x + v*y, which
# faces u x v, with openings cut `depth` into it (their reveals drawn; the back is left for _fill).
static func _face(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, outer: Array, holes: Array, depth: float, col: Color, reveal_col := Color(-1, 0, 0)) -> void:
	# openings stacked one over another: cut the face into level bands between them, one opening deep each
	var cuts := []
	for a: Array in holes:
		for b: Array in holes:
			if a != b and float(a[0]) < float(b[1]) and float(b[0]) < float(a[1]) and float(a[3]) <= float(b[2]):
				var cy := (float(a[3]) + float(b[2])) * 0.5
				if holes.all(func(h: Array) -> bool: return cy <= float(h[2]) or cy >= float(h[3])):
					cuts.append(cy)
	if not cuts.is_empty():
		cuts.sort()
		var ys := [-1e6] + cuts + [1e6]
		for i in ys.size() - 1:
			var band := _clip(_clip(outer, 1, ys[i], false), 1, ys[i + 1], true)
			if band.size() < 3:
				continue
			var hs2 := holes.filter(func(h: Array) -> bool: return (float(h[2]) + float(h[3])) * 0.5 > ys[i] and (float(h[2]) + float(h[3])) * 0.5 < ys[i + 1])
			_face(st, o, u, v, band, hs2, depth, col, reveal_col)
		return
	var out := u.cross(v).normalized()
	var at := func(p: Vector2) -> Vector3: return o + u * p.x + v * p.y
	var to3 := func(ps: Array) -> Array: return ps.map(func(p: Vector2) -> Vector3: return o + u * p.x + v * p.y)
	if reveal_col.r < 0.0:
		reveal_col = col.darkened(0.06)
	var hs := holes.duplicate()
	hs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var xmin := 1e9
	var xmax := -1e9
	for p: Vector2 in outer:
		xmin = minf(xmin, p.x)
		xmax = maxf(xmax, p.x)
	var x := xmin
	for h: Array in hs:
		var x0: float = h[0]
		var x1: float = h[1]
		if x0 > x + 0.0005:
			var strip := _clip(_clip(outer, 0, x, false), 0, x0, true)
			if strip.size() >= 3:
				_poly(st, to3.call(strip), col, out)
		var column := _clip(_clip(outer, 0, x0, false), 0, x1, true)
		var ol := _outline(h)
		if float(h[2]) > 0.0005:
			var below := _clip(column, 1, float(h[2]), true)
			if below.size() >= 3:
				_poly(st, to3.call(below), col, out)
		var spring: float = (ol[2] as Vector2).y
		var above := _clip(column, 1, spring, false)
		if above.size() >= 3:
			# the piece above the springing, its bottom edge swapped for the arch
			var top := []
			var start := -1
			for i in above.size():
				var p: Vector2 = above[i]
				if absf(p.y - spring) < 0.0005 and absf(p.x - x1) < 0.0005:
					start = i
			if start >= 0:
				for i in above.size():
					var p: Vector2 = above[(start + i) % above.size()]
					if absf(p.y - spring) < 0.0005 and i > 0:
						continue
					top.append(p)
				var arch := ol.slice(2)
				arch.reverse()   # (left to right over the top, then the piece back round)
				var poly := arch.slice(0, arch.size() - 1) + top
				_poly(st, to3.call(poly), col, out)
		# reveals: a strip into the wall along every edge of the opening
		var cen := Vector2((x0 + x1) * 0.5, (float(h[2]) + float(h[3])) * 0.5)
		var m := ol.size()
		for i in m:
			var a: Vector2 = ol[i]
			var b: Vector2 = ol[(i + 1) % m]
			var e := b - a
			var n2 := Vector2(-e.y, e.x).normalized()
			if n2.dot(cen - (a + b) * 0.5) < 0.0:
				n2 = -n2
			if i < 3 or i >= m - 1 or absf(e.x) < 0.0001 or absf(e.y) < 0.0001:
				P.grp(st)
			var A: Vector3 = at.call(a)
			var B: Vector3 = at.call(b)
			if i == 0 and float(h[2]) <= 0.0005:   # (a door's threshold 2 mm up: level with the wall's foot it fought the plinth or floor it stands on, Dec 14)
				A += v * 0.002
				B += v * 0.002
			CP._quad(st, A, B, B - out * depth, A - out * depth, reveal_col, u * n2.x + v * n2.y)
		x = x1
	if xmax > x + 0.0005:
		var strip := _clip(outer, 0, x, false)
		if strip.size() >= 3:
			_poly(st, to3.call(strip), col, out)
	P.grp0(st)


# What fills an opening at the back of its reveal: "glass" (leaded, with an oak frame and a mullion if wide), "door"
# (boarded, strap hinges, a ring), "dark" (an unglazed slit), "louvre" (belfry boards).
static func _fill(k: Dictionary, o: Vector3, u: Vector3, v: Vector3, h: Array, depth: float, kind: String, seed := 0) -> void:
	var out := u.cross(v).normalized()
	var ol := _outline(h)
	var back := o - out * depth
	var pts := ol.map(func(p: Vector2) -> Vector3: return back + u * p.x + v * p.y)
	var x0: float = h[0]
	var x1: float = h[1]
	var y0: float = h[2]
	var y1: float = h[3]
	var spring: float = (ol[2] as Vector2).y
	var w := x1 - x0
	match kind:
		"glass", "glass_sq":
			var gl := _s(k, "glass")
			_poly(gl, pts, Color(1, 1, 1, 1.0 if kind == "glass" else 0.5), out)
			var fr := 0.05
			var at := func(x: float, y: float, f := 0.03) -> Vector3: return back + u * x + v * y + out * f
			for sx: float in [x0 + fr * 0.5, x1 - fr * 0.5]:
				RM._board(_s(k, "oak"), Transform3D(Basis(v, out, v.cross(out)), at.call(sx, (y0 + spring) * 0.5)), spring - y0, fr, 0.06, OAK_D, seed + sx)
			RM._board(_s(k, "oak"), Transform3D(Basis(u, out, u.cross(out)), at.call((x0 + x1) * 0.5, y0 + fr * 0.5)), w - fr * 2.0, fr, 0.06, OAK_D, seed + 3.0)
			if int(h[4] if h.size() > 4 else 0) == 0:
				RM._board(_s(k, "oak"), Transform3D(Basis(u, out, u.cross(out)), at.call((x0 + x1) * 0.5, y1 - fr * 0.5)), w - fr * 2.0, fr, 0.06, OAK_D, seed + 5.0)
			if w > 0.75:
				RM._board(_s(k, "oak"), Transform3D(Basis(v, out, v.cross(out)), at.call((x0 + x1) * 0.5, (y0 + spring) * 0.5)), spring - y0 - fr * 2.0, 0.06, 0.07, OAK_D, seed + 7.0)
		"dark":
			_poly(_s(k, "iron"), pts, Color(0.05, 0.05, 0.05), out)
		"louvre":
			_poly(_s(k, "iron"), pts, Color(0.05, 0.05, 0.05), out)
			var y := y0 + 0.12
			var i := 0
			var arch: int = h[4] if h.size() > 4 else 0
			while y < y1 - 0.18:
				var bw := w - 0.01
				var t := y + 0.06 - spring   # (the board's top edge, above the springing)
				if t > 0.0 and arch == 2:
					bw = 2.0 * sqrt(maxf(w * w - t * t, 0.0)) - w - 0.02
				elif t > 0.0 and arch == 1:
					bw = 2.0 * sqrt(maxf(w * w * 0.25 - t * t, 0.0)) - 0.02
				if bw < 0.12:
					break
				RM._board(_s(k, "oak"), Transform3D(Basis(u, out.rotated(u, -0.7), u.cross(out.rotated(u, -0.7))), back + u * (x0 + x1) * 0.5 + v * y + out * 0.06), bw, 0.14, 0.02, OAK, seed + i)
				y += 0.17
				i += 1
		"door":
			# the leaf: boards, upright
			var pl := _s(k, "planks")
			var leaf := pts.map(func(p: Vector3) -> Vector3: return p + out * 0.02)
			_sheet(pl, leaf, 0.05, Color(0.45, 0.33, 0.22, 0.2), out)
			var ir := _s(k, "iron")
			var hy := [y0 + 0.28, spring - 0.25] if spring - y0 > 1.0 else [y0 + (spring - y0) * 0.5]
			for yy: float in hy:   # strap hinges from the left side, tapering to a point
				var a := back + out * 0.022 + u * (x0 + 0.03) + v * yy
				var len := w * 0.72
				_sheet(ir, [a - v * 0.03, a - v * 0.03 + u * (len - 0.06), a + u * len, a + v * 0.03 + u * (len - 0.06), a + v * 0.03], 0.006, IRON, out)
				for s in 4:
					_stud(ir, a + u * (0.06 + s * len * 0.25), out)
			var ring_c := back + out * 0.03 + u * (x1 - 0.14) + v * (y0 + 1.0 if spring - y0 > 1.4 else (y0 + spring) * 0.5)
			_rod(ir, ring_c - out * 0.01, ring_c + out * 0.012, 0.035, IRON, 8)
			var ring := []
			for q in 11:
				var a := TAU * q / 10.0
				ring.append(ring_c + out * 0.02 + u * sin(a) * 0.05 + v * (-0.05 - cos(a) * 0.05))
			P.tube(ir, ring, 0.007, IRON, 5)


static func _stud(st: SurfaceTool, at: Vector3, out: Vector3) -> void:
	var s := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := out.cross(s)
	var tip := at + out * 0.012
	var ring := [at + s * 0.011, at + u * 0.011, at - s * 0.011, at - u * 0.011]
	for i in 4:
		CP._tri(st, ring[i], ring[(i + 1) % 4], tip, IRON.lightened(0.1), out)


# A sill (or a hood): a dressed stone under an opening, standing out of the wall.
static func _sill(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, h: Array, col: Color, proud := 0.06, th := 0.07) -> void:
	var out := u.cross(v).normalized()
	# (its top 3 mm over the opening's floor: level with it, the two fought where the sill runs into the reveal, Dec 14)
	var c := o + u * (float(h[0]) + float(h[1])) * 0.5 + v * (float(h[2]) - th * 0.5 + 0.003) + out * (proud * 0.5 - 0.02)
	P.hbox(st, c, Vector3(float(h[1]) - float(h[0]) + 0.12, th, proud + 0.04), col, Basis(u, v, out))


# A timber from a to b: w across the face, d into it, its face turned to `face`.
static func _beam(k: Dictionary, a: Vector3, b: Vector3, w: float, d: float, face: Vector3, col := OAK, seed := 0.0) -> void:
	var x := (b - a).normalized()
	var y := (face - x * face.dot(x)).normalized()
	var z := x.cross(y)
	RM._board(_s(k, "oak"), Transform3D(Basis(x, y, z), (a + b) * 0.5), (b - a).length(), w, d, col, seed)


# A brace across one bay of a framed side (sd: _side()), let into the post at x_post under y_top (a rail or plate's
# underside) and into the sill whose top is y_sole, its foot stopping 3 cm short of x_far (the next post's face). Its
# top edge meets the corner of post and rail; both ends are cut along the member they meet (RM.brace).
static func _brace_in_bay(k: Dictionary, sd: Array, x_post: float, y_top: float, x_far: float, y_sole: float, w: float, d: float, z: float, col: Color, seed: float) -> void:
	var sgn := 1.0 if x_far > x_post else -1.0
	var P := Vector2(x_post, y_top - w)
	var Q := Vector2(x_far - sgn * (w + 0.03), y_sole)
	for it in 4:
		var dir := (Q - P).normalized()
		P.y = y_top - w * 0.5 / maxf(absf(dir.x), 0.2)
		Q.x = x_far - sgn * (w * 0.5 / maxf(absf(dir.y), 0.2) + 0.03)
	RM.brace(_s(k, "oak"), sd[0], sd[1], sd[2], sd[3], P, Q, Vector2(0, 1), Vector2(1, 0), w, d, z, col, seed)


# A side of a building: origin at its bottom-left seen from outside, u along it, the wall facing out.
static func _side(o: Vector3, u: Vector3) -> Array:
	return [o, u, Vector3.UP, u.cross(Vector3.UP).normalized()]


# A plastered, oak-framed wall side from y0 to y1 (w long): the plaster face with its openings, what fills them, and
# the frame (sole plate, wall plate, posts beside every opening and at the ends, a middle rail, braces at the ends).
# holes: [x0, x1, y0, y1, arch, kind] in the side's own coordinates (from its left end, from y0 = 0).
static func _framed(k: Dictionary, sd: Array, w: float, hgt: float, holes: Array, plaster := LIME, wear := 0.15, rail := 0.5, seed := 0, braces := true, drop := 0.0) -> void:
	var o: Vector3 = sd[0]
	var u: Vector3 = sd[1]
	var v: Vector3 = sd[2]
	var out: Vector3 = sd[3]
	var pc := Color(plaster.r, plaster.g, plaster.b, wear)
	_face(_s(k, "plaster"), o, u, v, [Vector2(0, 0), Vector2(w, 0), Vector2(w, hgt), Vector2(0, hgt)], holes, 0.13, pc)
	for h: Array in holes:
		_fill(k, o, u, v, h, 0.13, h[5] if h.size() > 5 else "glass", seed)
	var ry := hgt * rail   # (the middle rails)
	hgt -= drop   # (the frame only: the plaster still closes the wall up to the roof)
	var T := 0.17   # (a timber's width on the face)
	var D := 0.09
	var f := out * 0.03   # (its face stands 3 cm proud of the plaster... its middle 1.5 cm behind)
	var at := func(x: float, y: float) -> Vector3: return o + u * x + v * y + f - out * D * 0.5 + out * 0.03
	_beam(k, at.call(0.0, T * 0.5), at.call(w, T * 0.5), T, D, out, OAK_D, seed + 1.0)
	_beam(k, at.call(0.0, hgt - T * 0.5), at.call(w, hgt - T * 0.5), T, D, out, OAK_D, seed + 2.0)
	var posts := [T * 0.5, w - T * 0.5]
	for h: Array in holes:
		# (4 mm into the opening: flush with its reveal, the two fought: Dec 14)
		posts.append(float(h[0]) - T * 0.5 + 0.004)
		posts.append(float(h[1]) + T * 0.5 - 0.004)
	posts.sort()
	# studs in long bare stretches
	var more := []
	for i in posts.size() - 1:
		var gap: float = posts[i + 1] - posts[i]
		if gap > 1.3:
			var n := int(gap / 0.9)
			for j in range(1, n + 1):
				var sx := lerpf(posts[i], posts[i + 1], float(j) / (n + 1))
				# (never across an opening: the walk-in Tavern's 1.2 m doorway had one standing in it, Ted Dec 18)
				if not holes.any(func(h: Array) -> bool: return sx > float(h[0]) - T * 0.5 and sx < float(h[1]) + T * 0.5):
					more.append(sx)
	posts += more
	posts.sort()
	var kept := []
	for p: float in posts:
		if kept.is_empty() or p - float(kept[-1]) > T * 0.9:
			kept.append(p)
	for i in kept.size():
		var x: float = kept[i]
		_beam(k, at.call(x, T), at.call(x, hgt - T), T, D * 0.96, out, OAK, seed + 10.0 + i)
	# rails: across bays without an opening at the middle; over and under each opening
	for i in kept.size() - 1:
		var xa: float = kept[i] + T * 0.5
		var xb: float = kept[i + 1] - T * 0.5
		if xb - xa < 0.1:
			continue
		var blocked := false
		for h: Array in holes:
			if float(h[0]) < xb and float(h[1]) > xa:
				blocked = true
				if float(h[2]) > T * 1.5:
					_beam(k, at.call(xa, float(h[2]) - T * 0.4 + 0.004), at.call(xb, float(h[2]) - T * 0.4 + 0.004), T * 0.8, D * 0.94, out, OAK, seed + 30.0 + i)
				if float(h[3]) < hgt - T * 1.5:
					_beam(k, at.call(xa, float(h[3]) + T * 0.4 - 0.004), at.call(xb, float(h[3]) + T * 0.4 - 0.004), T * 0.8, D * 0.94, out, OAK, seed + 40.0 + i)
		if not blocked:
			_beam(k, at.call(xa, ry), at.call(xb, ry), T * 0.85, D * 0.94, out, OAK, seed + 50.0 + i)
			if braces and (i == 0 or i == kept.size() - 2) and xb - xa > 0.5:
				# a brace from the corner post down to the sole, rising toward the corner
				var corner_left := i == 0
				var xc := xa if corner_left else xb
				var xf := xb if corner_left else xa
				# (note #25: its ends were cut square and ran past the post and the sill: "the diagonal ones all look
				# like shit and clip badly". Now cut along the post's face and the sill's top and let into both.)
				_brace_in_bay(k, sd, xc, ry - T * 0.425, xf, T, T * 0.75, D * 0.9, 0.015, OAK, seed + 60.0 + i)


# A gable's triangle of plaster over a framed wall, with a collar, a king stud and two raking studs.
static func _gable(k: Dictionary, sd: Array, w: float, rise: float, plaster := LIME, wear := 0.15, seed := 0, window := Vector2.ZERO) -> void:
	var o: Vector3 = sd[0]
	var u: Vector3 = sd[1]
	var v: Vector3 = sd[2]
	var out: Vector3 = sd[3]
	var pc := Color(plaster.r, plaster.g, plaster.b, wear)
	var holes := []
	if window != Vector2.ZERO:   # (x = width, y = height of a small window in the middle, its sill a third of the way up)
		holes.append([w * 0.5 - window.x * 0.5, w * 0.5 + window.x * 0.5, rise * 0.28, rise * 0.28 + window.y, 0, "glass"])
	_face(_s(k, "plaster"), o, u, v, [Vector2(0, 0), Vector2(w, 0), Vector2(w * 0.5, rise)], holes, 0.13, pc)
	for h: Array in holes:
		_fill(k, o, u, v, h, 0.13, "glass", seed)
		_beam(k, o + u * (float(h[0]) - 0.05) + v * (float(h[2]) - 0.056) + out * 0.03, o + u * (float(h[1]) + 0.05) + v * (float(h[2]) - 0.056) + out * 0.03, 0.12, 0.12, out, OAK_D, seed + 9.0)
	var T := 0.16
	var D := 0.09
	var at := func(x: float, y: float) -> Vector3: return o + u * x + v * y - out * D * 0.5 + out * 0.06
	var cy := rise * (0.62 if window == Vector2.ZERO else 0.8)
	var half := w * 0.5 * (1.0 - cy / rise)
	_beam(k, at.call(w * 0.5 - half + 0.05, cy), at.call(w * 0.5 + half - 0.05, cy), T, D, out, OAK, seed + 70.0)
	if window == Vector2.ZERO:
		_beam(k, at.call(w * 0.5, T * 0.5), at.call(w * 0.5, cy - T * 0.5), T, D * 0.96, out, OAK, seed + 71.0)
		for sx: float in [-1.0, 1.0]:
			var xb := w * 0.5 + sx * w * 0.32
			# (note #25: square ends, half under the gable's foot and one corner hanging below the collar; now cut
			# along the plate under the gable and the collar's underside, let into both)
			RM.brace(_s(k, "oak"), o, u, v, out, Vector2(xb, 0.0), Vector2(w * 0.5 + sx * half * 0.4, cy - T * 0.5), Vector2(1, 0), Vector2(1, 0), T * 0.8, D * 0.94, 0.06 - D * 0.5, OAK, seed + 72.0 + sx)


# A roof plane with a thickness (eave-left, eave-right, top-right, top-left), into bucket m.
static func _roof(k: Dictionary, m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, th: float, col: Color) -> void:
	_sheet(_s(k, m), [a, b, c, d], th, col)


# A gable roof, ridge along x (z = 0 in the middle) or along z: [x0, x1] the run of the ridge, half-span `half` out
# to each eave, eave height ye, ridge yr, thickness th; barge boards along both verges; ridge tiles.
static func _gable_roof(k: Dictionary, m: String, along_x: bool, r0: float, r1: float, c: float, half: float, ye: float, yr: float, th: float, col: Color, barge := true, seed := 0) -> void:
	var P3 := func(run: float, across: float, y: float) -> Vector3:
		return Vector3(run, y, c + across) if along_x else Vector3(c + across, y, run)
	for s: float in [-1.0, 1.0]:
		var a: Vector3 = P3.call(r0, s * half, ye)
		var b: Vector3 = P3.call(r1, s * half, ye)
		var cc: Vector3 = P3.call(r1, s * 0.01, yr)
		var d: Vector3 = P3.call(r0, s * 0.01, yr)
		_roof(k, m, a, b, cc, d, th, col.darkened(0.03 if s > 0.0 else 0.0))
	# ridge: a row of half-round tiles (a rod) along the top
	var ri := _s(k, "stone")
	_rod(ri, P3.call(r0 - 0.02, 0.0, yr - 0.01), P3.call(r1 + 0.02, 0.0, yr - 0.01), 0.075, Color(0.42, 0.4, 0.38, DRESSED), 8)
	if barge:
		var slope := Vector2(half, yr - ye)
		var ln := slope.length()
		for e: float in [r0 - 0.03, r1 + 0.03]:
			for s: float in [-1.0, 1.0]:
				var lo: Vector3 = P3.call(e, s * (half + 0.02), ye - 0.12)
				var hi: Vector3 = P3.call(e, s * 0.0, yr - 0.1)
				var face := Vector3(-1 if e < (r0 + r1) * 0.5 else 1, 0, 0) if along_x else Vector3(0, 0, -1 if e < (r0 + r1) * 0.5 else 1)
				_beam(k, lo, hi.lerp(lo, -0.04 / ln), 0.24, 0.05, face, OAK_D, seed + e * 3.0 + s)


# ---------------------------------------------------------------- the kit: castle work

# A drum (a regular n-sided solid) from y0 to y1, radius r to its corners: its sides, openings in them
# (holes[i] = [[x0, x1, y0, y1, arch, fill], ...] from each side's left end and y0), and a top.
static func _drum(k: Dictionary, m: String, c: Vector2, r: float, n: int, y0: float, y1: float, a0: float, col: Color, holes := {}, depth := 0.22, top := true, bottom := false, seed := 0) -> void:
	var st := _s(k, m)
	var cs := _ngon(c, r, n, a0)
	for i in n:
		var p0: Vector2 = cs[(i + 1) % n]
		var p1: Vector2 = cs[i]
		var o := Vector3(p0.x, y0, p0.y)
		var u := Vector3(p1.x - p0.x, 0, p1.y - p0.y)
		var w := u.length()
		u /= w
		var hs: Array = holes.get(i, [])
		_face(st, o, u, Vector3.UP, [Vector2(0, 0), Vector2(w, 0), Vector2(w, y1 - y0), Vector2(0, y1 - y0)], hs, depth, col)
		for h: Array in hs:
			_fill(k, o, u, Vector3.UP, h, depth, h[5] if h.size() > 5 else "glass", seed + i)
			if h.size() > 6 and h[6]:
				_sill(st, o, u, Vector3.UP, h, Color(col.r, col.g, col.b, DRESSED))
	if top:
		_poly(st, cs.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y1, p.y)), col, Vector3.UP)
	if bottom:
		_poly(st, cs.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y0, p.y)), col, Vector3.DOWN)


# Battlements round an n-gon: a parapet (outer radius r, `thick`) from y up `wall`, merlons `merl` higher (`per`
# to a side, one at each corner), standing out on corbels by `over` if asked.
static func _battlement(k: Dictionary, c: Vector2, r: float, n: int, a0: float, y: float, thick: float, wall: float, merl: float, per: int, col: Color, over := 0.0, corbels := 0) -> void:
	var st := _s(k, "stone")
	var dc := Color(col.r, col.g, col.b, DRESSED)
	var ro := r + over / cos(PI / n)
	var ri := ro - thick / cos(PI / n)
	var oc := _ngon(c, ro, n, a0)
	var ic := _ngon(c, ri, n, a0)
	var segs := per * 2 - 1
	for i in n:
		var i1 := (i + 1) % n
		_prism(st, [oc[i], oc[i1], ic[i1], ic[i]], y, y + wall, Color(col.r, col.g, col.b, ASHLAR))
		for j in range(0, segs, 2):
			var t0 := float(j) / segs
			var t1 := float(j + 1) / segs
			var q := [(oc[i] as Vector2).lerp(oc[i1], t0), (oc[i] as Vector2).lerp(oc[i1], t1), (ic[i] as Vector2).lerp(ic[i1], t1), (ic[i] as Vector2).lerp(ic[i1], t0)]
			_prism(st, q, y + wall, y + wall + merl, Color(col.r, col.g, col.b, ASHLAR), false)
			# a coping stone on each merlon, a little proud
			var mid: Vector2 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var big := q.map(func(p: Vector2) -> Vector2: return mid + (p - mid) * 1.06)
			_prism(st, big, y + wall + merl, y + wall + merl + 0.07, dc)
		# the coping on the low wall between merlons, sloped to throw off rain (a crisp chamfer)
		if over > 0.0 and corbels > 0:
			var a: Vector2 = oc[i]
			var b: Vector2 = oc[i1]
			var e := (b - a)
			var len := e.length()
			var along := Vector3(e.x, 0, e.y) / len
			var outw := Vector3(e.y, 0, -e.x) / len
			var mid2 := (a + b) * 0.5 - c
			if outw.dot(Vector3(mid2.x, 0, mid2.y)) < 0.0:
				outw = -outw
			for j in corbels:
				var t := (j + 0.5) / corbels
				var p2 := a.lerp(b, t)
				var base := Vector3(p2.x, y, p2.y) - outw * over
				for s in 3:   # three courses, each standing further out
					var reach := over * (s + 1) / 3.0 + 0.08
					P.hbox(st, base + outw * (reach * 0.5 - 0.04) - Vector3.UP * (0.065 + 0.13 * (2 - s)), Vector3(reach, 0.13, 0.24), dc, Basis(outw, Vector3.UP, along))


# A spire or cone roof over an n-gon: eaves kicked out at the foot (bell-cast), hips covered with lead rolls, a finial.
static func _spire(k: Dictionary, m: String, c: Vector2, r: float, n: int, y0: float, y1: float, a0: float, col: Color, flare := 0.15, th := 0.08) -> void:
	var st := _s(k, m)
	var eave := _ngon(c, r + flare, n, a0)
	var kick := _ngon(c, r * 0.94, n, a0)
	var yk := y0 + (y1 - y0) * 0.1
	var apex := Vector3(c.x, y1, c.y)
	for i in n:
		var i1 := (i + 1) % n
		var e0 := Vector3(eave[i].x, y0, eave[i].y)
		var e1 := Vector3(eave[i1].x, y0, eave[i1].y)
		var k0 := Vector3(kick[i].x, yk, kick[i].y)
		var k1 := Vector3(kick[i1].x, yk, kick[i1].y)
		var outw := ((e0 + e1) * 0.5 - Vector3(c.x, y0, c.y)).normalized()
		P.grp(st)
		CP._quad(st, e0, e1, k1, k0, col, outw + Vector3.UP * 2.0)
		P.grp(st)
		CP._tri(st, k0, k1, apex, col, outw + Vector3.UP * 0.4)
		# the eave's edge
		P.grp(st)
		CP._quad(st, e0, e1, e1 - Vector3.UP * th, e0 - Vector3.UP * th, col.darkened(0.2), outw)
	_poly(st, eave.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y0 - th, p.y)), col.darkened(0.3), Vector3.DOWN)
	var ld := _s(k, "lead")
	for i in n:
		var e0 := Vector3(eave[i].x, y0 + 0.02, eave[i].y)
		var k0 := Vector3(kick[i].x, yk + 0.02, kick[i].y)
		var dk := (k0 - e0).normalized()   # (both ends closed: they were open tubes, Dec 14)
		CP._tube(ld, [e0 - dk * 0.03, e0, k0, apex.lerp(k0, 0.04), apex], [0.0, 0.028, 0.028, 0.028, 0.0], Color(0.36, 0.37, 0.38), 5)


# A finial: a turned oak post on the apex with an iron rod, an orb and a little pennant or a cross.
static func _finial(k: Dictionary, at: Vector3, h: float, kind := "pennant", col := Color(0.16, 0.25, 0.48)) -> void:
	var ir := _s(k, "iron")
	_rod(ir, at - Vector3.UP * 0.2, at + Vector3.UP * h, 0.022, IRON, 6)
	P.lathe(_s(k, "gold"), [[0.0, h * 0.55 - 0.06, Color(0.75, 0.6, 0.3)], [0.045, h * 0.55 - 0.04], [0.06, h * 0.55], [0.045, h * 0.55 + 0.04], [0.0, h * 0.55 + 0.06]], at, 10)
	match kind:
		"pennant":
			var cv := _s(k, "canvas")
			var p0 := at + Vector3.UP * (h - 0.02)
			var pts := [p0, p0 + Vector3(0.55, -0.12, 0.08), p0 + Vector3(0.0, -0.3, 0.0)]
			P.grp(cv)
			CP._tri(cv, pts[0], pts[1], pts[2], col, Vector3.BACK)
			P.grp0(cv)
		"cross":
			var y := at.y + h * 0.78
			_rod(ir, Vector3(at.x - 0.18, y, at.z), Vector3(at.x + 0.18, y, at.z), 0.022, IRON, 6)


# ---------------------------------------------------------------- the kit: things

# A cask lying or standing: axis `ax` (unit), middle `c`, staves of oak bowed out to r_mid from r_end, iron hoops,
# boarded heads set into the chime.
static func _cask(k: Dictionary, c: Vector3, ax: Vector3, len: float, r_mid: float, r_end: float, staves: int, col: Color, seed: float, hoops := [0.08, 0.2, 0.8, 0.92], hoop_col := IRON, closed := true) -> void:
	# (Dec 14: every cask is closed now. Open, test_faces saw the sky through the 4 mm gaps between the staves, past the
	# hoops' inner lips and into the chimes' backs; the tavern's tun showed magenta lines on a render. The chime has as
	# many corners as there are staves, so a 12-stave bucket welds shut too.)
	var oak := _s(k, "oak")
	var s := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := ax.cross(s)
	var segs := 6
	var gap := 0.0 if closed else 0.004   # (closed: the walk-in tavern's casks, staves edge to edge and as many as the chime's
	# corners, so the shell welds shut; their hoops reach in under the staves. Open, the sky showed through the gaps.)
	var rr := func(t: float) -> float: return r_end + (r_mid - r_end) * (1.0 - pow(2.0 * t - 1.0, 2.0))
	for j in staves:
		var a0 := TAU * j / staves + gap / r_mid
		var a1 := TAU * (j + 1) / staves - gap / r_mid
		var tone := col.darkened(fposmod(seed * 3.1 + j * 0.618, 1.0) * 0.18)
		for i in segs:
			var t0 := float(i) / segs
			var t1 := float(i + 1) / segs
			var q := []
			for e: Array in [[t0, a0], [t1, a0], [t1, a1], [t0, a1]]:
				var t: float = e[0]
				var a: float = e[1]
				var r: float = rr.call(t)
				var d := s * cos(a) + u * sin(a)
				q.append([c + ax * (t - 0.5) * len + d * r, d - ax * (r_mid - r_end) * 4.0 * (1.0 - 2.0 * t) / len * 0.5, Vector2(t * len, a * r_mid)])
			_oak_tri(oak, q[0], q[1], q[2], tone, seed + j)
			_oak_tri(oak, q[0], q[2], q[3], tone, seed + j)
	# the chimes: the staves' ends, a ring of end grain; the heads, boards set 3 cm in
	var pl := _s(k, "planks")
	var ne := staves if closed else maxi(24, staves)
	var ch := clampf(r_end * 0.1, 0.035, 0.12)   # (the stave thickness showing at the chime)
	for e: float in [-1.0, 1.0]:
		var rim := []
		var inner := []
		for j in ne:
			var a := TAU * j / ne
			var d := s * cos(a) + u * sin(a)
			rim.append(c + ax * e * len * 0.5 + d * r_end)
			inner.append(c + ax * e * len * 0.5 + d * (r_end - ch))
		var st := _s(k, "stone")
		P.grp(st)
		for j in ne:
			var j1 := (j + 1) % ne
			CP._quad(st, rim[j], rim[j1], inner[j1], inner[j], Color(0.3, 0.22, 0.15, DRESSED), ax * e)
			CP._quad(st, inner[j], inner[j1], inner[j1] - ax * e * ch, inner[j] - ax * e * ch, Color(0.3, 0.22, 0.15, DRESSED), -(s * cos(TAU * (j + 0.5) / ne) + u * sin(TAU * (j + 0.5) / ne)))
		P.grp0(st)
		_poly(pl, inner.map(func(p: Vector3) -> Vector3: return p - ax * e * ch), Color(col.r * 0.95, col.g * 0.95, col.b * 0.95, 0.2 if absf(ax.y) < 0.5 else 0.8), ax * e)
	var ir := _s(k, "iron")
	for t: float in hoops:
		var r: float = rr.call(t) + 0.006
		var w := 0.035 + len * 0.012
		P.into(ir, Transform3D(Basis(s, ax, s.cross(ax)), c + ax * (t - 0.5) * len), func(tt: SurfaceTool) -> void:
			P.lathe(tt, [[r - (0.03 if closed else 0.004), -w * 0.5, hoop_col], [r, -w * 0.5], [r, w * 0.5], [r - (0.03 if closed else 0.004), w * 0.5]], Vector3.ZERO, maxi(28, staves)))



# One triangle of a curved oak surface: corners [position, normal, uv]; wound to face its normals.
static func _oak_tri(st: SurfaceTool, a: Array, b: Array, c: Array, col: Color, seed: float) -> void:
	var n: Vector3 = (a[1] as Vector3) + b[1] + c[1]
	var tri := [a, b, c]
	if ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0]).dot(n) > 0.0:
		tri = [a, c, b]
	for e: Array in tri:
		st.set_normal((e[1] as Vector3).normalized())
		st.set_color(Color(col.r, col.g, col.b, 1.0))
		st.set_uv(e[2])
		st.set_uv2(Vector2(seed, 0.0))
		st.add_vertex(e[0])


# A wooden bucket: staves, two hoops, a bail.
static func _bucket(k: Dictionary, at: Vector3, r: float, h: float, seed: float, water := true) -> void:
	_cask(k, at + Vector3.UP * h * 0.5, Vector3.UP, h, r * 1.0, r * 0.9, 12, OAK.lightened(0.1), seed, [0.15, 0.85])
	if water:
		_poly(_s(k, "water"), _ngon(Vector2(at.x, at.z), r * 0.86, 12).map(func(p: Vector2) -> Vector3: return Vector3(p.x, at.y + h * 0.8, p.y)), Color(0.1, 0.14, 0.15), Vector3.UP)
	var bail := []
	for q in 9:
		var a := PI * q / 8.0
		bail.append(at + Vector3(cos(a) * r * 1.02, h + sin(a) * r * 0.9, 0))
	P.tube(_s(k, "iron"), bail, 0.006, IRON, 5)


# A crate: boards round a frame, open at the top, heaped with produce of `kind` (village_produce.gd KINDS) if given.
static func _crate(k: Dictionary, c: Vector3, s: Vector3, yaw: float, seed: float, kind := "", rng: RandomNumberGenerator = null) -> void:
	var b := Basis(Vector3.UP, yaw)
	var x := b.x
	var z := b.z
	var base := c
	var t := 0.022
	var col := Color(0.62, 0.48, 0.32)
	# floor
	var plank := func(a: Vector3, bb: Vector3, w: float, d: float, face: Vector3, cc: Color, sd: float) -> void:
		if kind == "":
			_beam(k, a, bb, w, d, face, cc, sd)
			return
		var bx := (bb - a).normalized()   # (a bin of produce: lighter boards, Dec 23)
		var by := (face - bx * face.dot(bx)).normalized()
		Produce.DP.board(_s(k, "oak"), Transform3D(Basis(bx, by, bx.cross(by)), (a + bb) * 0.5), (bb - a).length(), w, d, cc, sd)
	plank.call(base + Vector3.UP * t * 0.5 - x * s.x * 0.5 + x * 0.02, base + Vector3.UP * t * 0.5 + x * s.x * 0.5 - x * 0.02, s.z - 0.04, t, Vector3.UP, col, seed)
	for side in 4:
		var along := x if side < 2 else z
		var outw := (z if side < 2 else x) * (1.0 if side % 2 == 0 else -1.0)
		var span := s.x if side < 2 else s.z
		var deep := s.z if side < 2 else s.x
		var boards := 3
		for i in boards:
			var y := (i + 0.5) * s.y / boards
			var p := base + outw * (deep * 0.5 - t * 0.5) + Vector3.UP * y
			var trim := 0.0 if side < 2 else t * 2.0
			plank.call(p - along * (span * 0.5 - trim), p + along * (span * 0.5 - trim), s.y / boards - 0.012, t, outw, col.darkened(0.05 * i), seed + side * 3 + i)
	# corner posts inside (hidden under a heap of produce)
	for cx: float in ([] if kind != "" else [-1.0, 1.0]):
		for cz: float in [-1.0, 1.0]:
			var p := base + x * cx * (s.x * 0.5 - t - 0.025) + z * cz * (s.z * 0.5 - t - 0.025)
			_beam(k, p + Vector3.UP * 0.01, p + Vector3.UP * (s.y - 0.01), 0.05, 0.05, x, col.darkened(0.12), seed + cx * 5 + cz)
	if kind != "" and rng != null:
		# (Dec 13, Ted: "the 'food' in the bins looks like shit. It's all just playdough": real produce, heaped)
		Produce.fill(Produce.DP.tool(k, "fruit"), base + Vector3.UP * t, b, Vector2(s.x - t * 2.0 - 0.01, s.z - t * 2.0 - 0.01), s.y - t, kind, rng)


# A sack of grain or flour, slumped.
static func _sack(k: Dictionary, at: Vector3, r: float, h: float, col: Color, phase: float) -> void:
	P.blob(_s(k, "canvas"), at, Vector3(r, h * 0.5, r * 0.85), col, 0.08, phase, col.lightened(0.05), 7)
	# the tied neck
	P.lathe(_s(k, "rope"), [[0.0, h * 0.92, Color(0.55, 0.45, 0.3)], [r * 0.25, h * 0.95], [r * 0.18, h * 1.08], [0.0, h * 1.12]], at, 8)


# ================================================================ the tent
# A pavilion of striped canvas: four ash poles, a pyramid roof that sags a little between its hips, a scalloped
# valance, rope lashings at the corners, sandbags on the poles' feet.
static func _tent(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var cv := _s(k, "canvas")
		var blue := Color(0.17, 0.29, 0.5)
		var cream := Color(0.85, 0.81, 0.7)
		var E := 1.548
		var ye := 2.32
		var yp := 2.98
		var NU := 6
		var NV := 6
		var cs := [Vector3(E, ye, E), Vector3(-E, ye, E), Vector3(-E, ye, -E), Vector3(E, ye, -E)]
		var apex := Vector3(0, yp, 0)
		for f in 4:
			var a: Vector3 = cs[f]
			var b: Vector3 = cs[(f + 1) % 4]
			var outw := ((a + b) * 0.5 * Vector3(1, 0, 1)).normalized()
			var grid := []
			for j in NV + 1:
				var row := []
				var tv := float(j) / NV
				for i in NU + 1:
					var tu := float(i) / NU
					var e := a.lerp(b, tu)
					var p := e.lerp(apex, tv)
					var sag := 0.07 * sin(PI * tu) * sin(PI * minf(tv * 1.3, 1.0)) * (1.0 - tv)
					row.append(p - Vector3.UP * sag - outw * sag * 0.2)
				grid.append(row)
			P.grp(cv)
			for j in NV:
				for i in NU:
					var col := blue if i % 2 == 0 else cream
					if j == NV - 1:
						CP._tri(cv, grid[j][i], grid[j][i + 1], grid[j + 1][i], col, outw + Vector3.UP)
					else:
						CP._quad(cv, grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i], col, outw + Vector3.UP)
			# the valance: a band of the same stripes, scalloped at its hem
			var drop := 0.3
			P.grp(cv)
			for i in NU:
				var p0: Vector3 = (grid[0][i] as Vector3) + outw * 0.005
				var p1: Vector3 = (grid[0][i + 1] as Vector3) + outw * 0.005
				var col := blue if i % 2 == 0 else cream
				var hem := []
				for q in 7:
					var t := q / 6.0
					hem.append(p0.lerp(p1, t) - Vector3.UP * (drop - 0.08 * (1.0 - sin(PI * t))))
				for q in 6:
					CP._quad(cv, p0.lerp(p1, q / 6.0), p0.lerp(p1, (q + 1) / 6.0), hem[q + 1], hem[q], col, outw)
			# a cream binding along the eave
			_beam(k, a + outw * 0.012 - Vector3.UP * 0.01, b + outw * 0.012 - Vector3.UP * 0.01, 0.035, 0.01, outw, cream.darkened(0.1), f)
		# poles: ash, an iron ferrule, a turned knob above the canopy's corner, lashed with rope; sandbags at the feet
		for c: Vector3 in cs:
			var x := c.x * 0.94
			var z := c.z * 0.94
			var pole := _s(k, "iron")
			_rod(_s(k, "planks"), Vector3(x, 0.0, z), Vector3(x, ye + 0.06, z), 0.06, Color(0.66, 0.54, 0.4, 0.2), 10)
			_rod(pole, Vector3(x, 0.0, z), Vector3(x, 0.1, z), 0.05, IRON, 8)
			P.lathe(_s(k, "planks"), [[0.0, ye + 0.06, Color(0.6, 0.48, 0.34, 0.2)], [0.065, ye + 0.07], [0.075, ye + 0.12], [0.045, ye + 0.17], [0.0, ye + 0.2]], Vector3(x, 0, z), 10)
			for q in 4:
				var y := ye - 0.32 + q * 0.035
				# (its edges run on into the pole: they stood 2 mm off it, open, Dec 14)
				P.lathe(_s(k, "rope"), [[0.052, y, Color(0.66, 0.56, 0.4)], [0.062, y], [0.072, y + 0.015], [0.062, y + 0.03], [0.052, y + 0.03]], Vector3(x, 0, z), 10)
			for s in 2:
				var a := atan2(-z, -x) + (s - 0.5) * 1.3
				_sack(k, Vector3(x + cos(a) * 0.17, 0.0, z + sin(a) * 0.17), 0.12, 0.2, Color(0.64, 0.56, 0.42), rng.randf() * 6.0)
		_finial(k, apex - Vector3.UP * 0.05, 0.16, "none"))


# ================================================================ the well
# A round well-head of rubble with a dressed coping, water down inside; two oak posts carry a shingled roof (ridge
# along x) on rafters, collars and braces; a windlass with a crank at each end, rope wound on it, a bucket on the rim.
static func _well(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var rub := Color(0.56, 0.54, 0.5, RUBBLE)
		var RO := 1.18
		var RI := 0.8
		var H := 0.92
		var N := 16
		# the shaft wall: outside, inside, and the water
		var ic := _ngon(Vector2.ZERO, RI, N, 0.1)
		# (Dec 14: the wall's top is closed under the coping, the inside as many sides as the outside so the two weld: between
		# the coping stones you looked down into the hollow wall)
		_lathe_uv(k, Vector3.ZERO, [[RO, 0.0], [RO, H], [RI, H]], 28, rub)
		_lathe_uv(k, Vector3.ZERO, [[RI, 0.45], [RI, H]], 28, rub.darkened(0.25), true)
		_poly(_s(k, "water"), ic.map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0.5, p.y)), Color(0.05, 0.08, 0.08), Vector3.UP)
		_poly(st, ic.map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0.45, p.y)), rub.darkened(0.4), Vector3.UP)
		# coping: twelve dressed stones, a hair apart, standing a little out over the wall both sides
		var cop := Color(0.6, 0.58, 0.54, DRESSED)
		for i in 12:
			var a0 := TAU * i / 12.0 + 0.004
			var a1 := TAU * (i + 1) / 12.0 - 0.004
			var pts := []
			for q in 4:
				var a := lerpf(a0, a1, q / 3.0)
				pts.append(Vector2(cos(a), sin(a)) * (RO + 0.07))
			for q in 4:
				var a := lerpf(a1, a0, q / 3.0)
				pts.append(Vector2(cos(a), sin(a)) * (RI - 0.05))
			_prism(st, pts, H, H + 0.13 + rng.randf_range(-0.01, 0.01), cop.darkened(rng.randf_range(0.0, 0.12)))
		var yt := H + 0.13
		# posts, on stone pads outside the ring
		var PX := 1.36
		var YR := 4.86
		var YE := 3.2
		var HALF := 2.22
		var OAKC := OAK.lightened(0.04)
		for sx: float in [-1.0, 1.0]:
			P.hbox(st, Vector3(sx * PX, 0.08, 0), Vector3(0.4, 0.16, 0.4), Color(0.55, 0.53, 0.5, DRESSED))
			_beam(k, Vector3(sx * PX, 0.16, 0), Vector3(sx * PX, YR - 0.24, 0), 0.19, 0.19, Vector3(0, 0, 1), OAKC, 1.0 + sx)
			# the gable frame across z: two rafters, a collar, braces from the post
			for sz: float in [-1.0, 1.0]:
				var e := Vector3(sx * PX, YE - 0.1, sz * (HALF - 0.1))
				var t := Vector3(sx * PX, YR - 0.12, 0.0)
				_beam(k, e, t, 0.15, 0.13, Vector3(0, 1, -sz * 0.7).normalized(), OAKC, 3.0 + sx + sz)
				var ty := YE + 0.55
				_beam(k, Vector3(sx * PX, ty, 0.0), Vector3(sx * PX, ty, sz * (HALF - 0.1) * (1.0 - (ty - YE + 0.1) / (YR - YE + 0.02))), 0.13, 0.12, Vector3(1, 0, 0), OAKC, 5.0 + sz)
				# the brace (note #25: its foot's square corner stood out of the post, its head's hung under the collar):
				# cut along the post's face and the collar's underside, let into both
				RM.brace(_s(k, "oak"), Vector3(sx * PX, 0, 0), Vector3(0, 0, sz), Vector3.UP, Vector3(1, 0, 0), Vector2(0.095, ty - 0.88), Vector2(0.74, ty - 0.065), Vector2(0, 1), Vector2(1, 0), 0.11, 0.1, 0.0, OAKC, 7.0 + sz)
		# ridge beam and purlins along x
		_beam(k, Vector3(-PX - 0.25, YR - 0.18, 0), Vector3(PX + 0.25, YR - 0.18, 0), 0.16, 0.14, Vector3(0, 0, 1), OAKC, 11.0)
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(0, YE + (YR - YE) * 0.45 - 0.17, sz * HALF * 0.55)
			_beam(k, p - Vector3(PX + 0.3, 0, 0), p + Vector3(PX + 0.3, 0, 0), 0.12, 0.1, Vector3(0, 1, -sz * 0.9).normalized(), OAKC, 12.0 + sz)
		_gable_roof(k, "shakes", true, -PX - 0.32, PX + 0.32, 0.0, HALF, YE, YR, 0.07, SHAKE, true, 20)
		# the windlass: an axle through both posts, rope wound on its middle, a crank at each end
		var ay := 1.75
		_rod(_s(k, "planks"), Vector3(-PX - 0.16, ay, 0), Vector3(PX + 0.16, ay, 0), 0.085, Color(0.5, 0.38, 0.26, 0.8), 10)
		_rod(_s(k, "rope"), Vector3(-0.45, ay, 0), Vector3(0.45, ay, 0), 0.115, Color(0.62, 0.53, 0.38), 12)
		for q in 9:
			var x := -0.42 + q * 0.105
			P.into(_s(k, "rope"), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, ay, 0)), func(t: SurfaceTool) -> void:
				# (sides down to the axle: the end coils stand past the wound rope's ends, and were open there, Dec 14)
				P.lathe(t, [[0.08, -0.045, Color(0.56, 0.47, 0.33)], [0.115, -0.045], [0.13, 0.0], [0.115, 0.045], [0.08, 0.045]], Vector3.ZERO, 12))
		for sx: float in [-1.0, 1.0]:
			var ir := _s(k, "iron")
			var a := Vector3(sx * (PX + 0.16), ay, 0)
			var arm := Vector3(0, -0.34, 0.0) if sx > 0.0 else Vector3(0, 0.34, 0.0)
			_rod(ir, a, a + Vector3(sx * 0.05, 0, 0), 0.03, IRON, 6)
			_rod(ir, a + Vector3(sx * 0.05, 0, 0), a + Vector3(sx * 0.05, 0, 0) + arm, 0.025, IRON, 6)
			var hp := a + Vector3(sx * 0.05, 0, 0) + arm
			_rod(_s(k, "planks"), hp, hp + Vector3(sx * (1.955 - PX - 0.21), 0, 0), 0.03, Color(0.55, 0.42, 0.3, 0.8), 8)
		# rope down to the bucket on the rim
		var bk := Vector3(0.55, yt, -0.62)
		_bucket(k, bk, 0.2, 0.34, 3.0)
		P.tube(_s(k, "rope"), [Vector3(0.3, ay - 0.1, -0.05), Vector3(0.48, yt + 0.9, -0.45), Vector3(0.55, yt + 0.34 + 0.18, -0.62)], 0.012, Color(0.6, 0.5, 0.35), 5))


# ================================================================ home A
# A small framed cottage: stone footing, oak frame on a sole plate, lime-washed panels, a slate roof (ridge along z)
# with oak barge boards, a stone chimney stack built against the back gable, a boarded door in the front gable.
static func _home_a(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var X0 := -1.72
		var X1 := 1.72
		var Z0 := -1.92
		var Z1 := 2.18
		var FY := 0.42
		var WH := 2.3
		var W := X1 - X0
		var D := Z1 - Z0
		var foot := Color(0.55, 0.53, 0.5, RUBBLE)
		_prism(st, [Vector2(X0 - 0.06, Z0 - 0.06), Vector2(X1 + 0.06, Z0 - 0.06), Vector2(X1 + 0.06, Z1 + 0.06), Vector2(X0 - 0.06, Z1 + 0.06)], 0.0, FY, foot, false)
		# corner stones (as the KayKit's grey footings)
		for cx: float in [X0, X1]:
			for cz: float in [Z0, Z1]:
				P.hbox(st, Vector3(cx, FY * 0.5 + 0.02, cz), Vector3(0.42, FY + 0.04, 0.42), Color(0.6, 0.58, 0.55, DRESSED).darkened(rng.randf_range(0.0, 0.1)))
		# a stone step at the door
		P.hbox(st, Vector3(0, 0.1, Z1 + 0.28), Vector3(1.2, 0.2, 0.42), Color(0.58, 0.56, 0.52, DRESSED))
		var front := _side(Vector3(X0, FY, Z1), Vector3.RIGHT)
		var back := _side(Vector3(X1, FY, Z0), Vector3.LEFT)
		var right := _side(Vector3(X1, FY, Z1), Vector3.FORWARD)
		var left := _side(Vector3(X0, FY, Z0), Vector3.BACK)
		var door := [W * 0.5 - 0.48, W * 0.5 + 0.48, 0.0, 1.95, 0, "door"]
		_framed(k, front, W, WH, [door], LIME, 0.2, 0.5, 1)
		_framed(k, back, W, WH, [], LIME, 0.25, 0.5, 2)
		var wins := [[0.75, 1.45, 0.75, 1.62, 0, "glass"], [D - 1.45, D - 0.75, 0.75, 1.62, 0, "glass"]]
		_framed(k, right, D, WH, wins, LIME, 0.15, 0.5, 3)
		_framed(k, left, D, WH, wins, LIME, 0.3, 0.5, 4)
		for sd: Array in [right, left]:
			for h: Array in wins:
				_sill(_s(k, "stone"), sd[0], sd[1], sd[2], h, Color(0.6, 0.58, 0.55, DRESSED))
		# door hood on two brackets
		var YW := FY + WH
		var YR := 4.55
		var EAVE := 2.27
		var YE := YW + (YR - YW) * (1.0 - EAVE / X1) * 0.0
		var slope := (YR - YW) / X1
		# (Dec 13, Ted: "the wall clips through the roof here": the roof's TOP ran through the wall plates' tops, so the
		# side walls' plates stood up through the slates halfway down the slope. The roof now sits LIFT higher, the plates
		# inside its thickness, and the gables reach up under it.)
		var LIFT := 0.17
		YR += LIFT
		YE = YR - slope * EAVE
		_gable(k, _side(Vector3(X0, YW, Z1), Vector3.RIGHT), W, YR - YW - 0.2, LIME, 0.2, 5, Vector2(0.55, 0.6))
		_gable(k, _side(Vector3(X1, YW, Z0), Vector3.LEFT), W, YR - YW - 0.2, LIME, 0.3, 6)
		_gable_roof(k, "slate", false, Z0 - 0.08, Z1 + 0.38, 0.0, EAVE, YE, YR, 0.1, SLATE, true, 7)
		# the chimney: a rubble breast against the back gable, weathered back to a stack, a dressed cap and two pots
		var cz0 := -2.56
		var cz1 := Z0 + 0.02
		_prism(st, [Vector2(-0.7, cz0 + 0.12), Vector2(0.7, cz0 + 0.12), Vector2(0.7, cz1), Vector2(-0.7, cz1)], 0.0, 2.4, foot, false)
		for sx: float in [-1.0, 1.0]:
			_sheet(st, [Vector3(sx * 0.7, 2.4, cz0 + 0.12), Vector3(sx * 0.42, 2.85, cz0 + 0.12), Vector3(sx * 0.42, 2.85, cz1), Vector3(sx * 0.7, 2.4, cz1)], 0.02, Color(0.58, 0.56, 0.52, DRESSED), Vector3(sx, 1, 0))
		_prism(st, [Vector2(-0.42, cz0 + 0.12), Vector2(0.42, cz0 + 0.12), Vector2(0.42, cz1), Vector2(-0.42, cz1)], 2.4, 5.18, foot, false)
		_prism(st, [Vector2(-0.5, cz0 + 0.04), Vector2(0.5, cz0 + 0.04), Vector2(0.5, cz1 - 0.0), Vector2(-0.5, cz1 - 0.0)], 5.18, 5.3, Color(0.6, 0.58, 0.55, DRESSED))
		for px: float in [-0.18, 0.18]:
			_pot(st, Vector3(px, 5.3, (cz0 + cz1) * 0.5 - 0.1), 0.28)
		# the chimney's flashing where it meets the slates
		)


# ================================================================ home B
# A jettied house on a stone undercroft: steps up to the door, ochre-washed panels in an oak frame, the upper floor
# standing out over the street on its joists, a slate roof (ridge along x) with a dormer, a gable stack at the back,
# no loose barrels or crates (the map's own props go there).
# How much lower a wall's frame under the eaves stops than the roof line it carries (_framed `drop`): its head plate stands 6 cm
# proud of the wall, where the slates have already come down 4 or 5 cm, and showed along the roof as a wooden rail. (Ted, Dec 21,
# of Building F: "protruding through the roof. Please fix that and any other building with this issue".)
const PLATE_DROP := 0.09


static func _home_b(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var ochre := Color(0.86, 0.78, 0.6)
		var X0 := -2.25
		var X1 := 2.25
		var Z0 := -2.55
		var Z1 := 1.45
		var FY := 1.2
		var G := 2.1        # ground storey's height
		var JY := FY + G     # the jetty's floor frame starts here
		var UY := JY + 0.16  # the upper storey's sole
		var U := 1.95
		var ZJ := Z1 + 0.38  # how far it stands out at the front
		var ash := Color(0.56, 0.55, 0.52, ASHLAR)
		var dr := Color(0.6, 0.58, 0.54, DRESSED)
		# the undercroft: ashlar, a dressed band at the top, a barred cellar light at the front
		var cel := [0.5, 1.2, 0.35, 0.8, 0, "dark"]
		_face(st, Vector3(X0 - 0.06, 0, Z1 + 0.06), Vector3.RIGHT, Vector3.UP, [Vector2(0, 0), Vector2(X1 - X0 + 0.12, 0), Vector2(X1 - X0 + 0.12, FY - 0.12), Vector2(0, FY - 0.12)], [cel], 0.2, ash)
		_fill(k, Vector3(X0 - 0.06, 0, Z1 + 0.06), Vector3.RIGHT, Vector3.UP, cel, 0.2, "dark")
		for b in 4:
			_rod(_s(k, "iron"), Vector3(X0 - 0.06 + 0.5 + 0.14 * (b + 1), 0.35, Z1 - 0.02), Vector3(X0 - 0.06 + 0.5 + 0.14 * (b + 1), 0.8, Z1 - 0.02), 0.012, IRON, 5)
		_face(st, Vector3(X1 + 0.06, 0, Z0 - 0.06), Vector3.LEFT, Vector3.UP, [Vector2(0, 0), Vector2(X1 - X0 + 0.12, 0), Vector2(X1 - X0 + 0.12, FY - 0.12), Vector2(0, FY - 0.12)], [], 0.2, ash)
		_face(st, Vector3(X1 + 0.06, 0, Z1 + 0.06), Vector3.FORWARD, Vector3.UP, [Vector2(0, 0), Vector2(Z1 - Z0 + 0.12, 0), Vector2(Z1 - Z0 + 0.12, FY - 0.12), Vector2(0, FY - 0.12)], [], 0.2, ash)
		_face(st, Vector3(X0 - 0.06, 0, Z0 - 0.06), Vector3.BACK, Vector3.UP, [Vector2(0, 0), Vector2(Z1 - Z0 + 0.12, 0), Vector2(Z1 - Z0 + 0.12, FY - 0.12), Vector2(0, FY - 0.12)], [], 0.2, ash)
		_prism(st, [Vector2(X0 - 0.09, Z0 - 0.09), Vector2(X1 + 0.09, Z0 - 0.09), Vector2(X1 + 0.09, Z1 + 0.09), Vector2(X0 - 0.09, Z1 + 0.09)], FY - 0.12, FY, dr)
		# steps up to the door: four, the top one a landing
		var DX := 0.8
		for i in 4:
			var h := 0.3 * (i + 1)
			var z1 := 3.296 - 0.45 * i
			_prism(st, [Vector2(DX - 0.62, z1 - 0.45 - (0.0 if i < 3 else 0.0)), Vector2(DX + 0.62, z1 - 0.45), Vector2(DX + 0.62, z1), Vector2(DX - 0.62, z1)], 0.0, h, Color(0.58, 0.57, 0.54, DRESSED).darkened(rng.randf_range(0.0, 0.08)), false)
		# the ground storey
		var front := _side(Vector3(X0, FY, Z1), Vector3.RIGHT)
		var back := _side(Vector3(X1, FY, Z0), Vector3.LEFT)
		var right := _side(Vector3(X1, FY, Z1), Vector3.FORWARD)
		var left := _side(Vector3(X0, FY, Z0), Vector3.BACK)
		var W := X1 - X0
		var D := Z1 - Z0
		_framed(k, front, W, G, [[DX - X0 - 0.47, DX - X0 + 0.47, 0.0, 1.98, 0, "door"], [0.55, 1.45, 0.75, 1.6, 0, "glass"]], ochre, 0.25, 0.5, 11)
		_framed(k, back, W, G, [[1.4, 2.2, 0.8, 1.55, 0, "glass"]], ochre, 0.3, 0.5, 12)
		_framed(k, right, D, G, [[1.4, 2.2, 0.8, 1.6, 0, "glass"]], ochre, 0.2, 0.5, 13)
		_framed(k, left, D, G, [[1.5, 2.3, 0.8, 1.6, 0, "glass"]], ochre, 0.35, 0.5, 14)
		# the jetty: joists out over the front, a bressumer across their ends, boards under them
		var pl := _s(k, "planks")
		_prism(pl, [Vector2(X0, Z0), Vector2(X1, Z0), Vector2(X1, ZJ - 0.02), Vector2(X0, ZJ - 0.02)], JY, UY, Color(0.42, 0.32, 0.22, 0.2))
		var jx := X0 + 0.15
		while jx < X1 - 0.1:
			_beam(k, Vector3(jx, JY - 0.07, Z1 - 0.05), Vector3(jx, JY - 0.07, ZJ - 0.01), 0.11, 0.13, Vector3.DOWN, OAK_D, jx * 7.0)
			jx += 0.42
		_beam(k, Vector3(X0 - 0.04, JY + 0.03, ZJ + 0.02), Vector3(X1 + 0.04, JY + 0.03, ZJ + 0.02), 0.26, 0.14, Vector3.BACK, OAK_D, 3.0)
		# the upper storey
		var uf := _side(Vector3(X0, UY, ZJ), Vector3.RIGHT)
		var ub := _side(Vector3(X1, UY, Z0), Vector3.LEFT)
		var ur := _side(Vector3(X1, UY, ZJ), Vector3.FORWARD)
		var ul := _side(Vector3(X0, UY, Z0), Vector3.BACK)
		var DU := ZJ - Z0
		_framed(k, uf, W, U, [[0.5, 1.4, 0.6, 1.5, 0, "glass"], [W - 1.4, W - 0.5, 0.6, 1.5, 0, "glass"]], ochre, 0.2, 0.5, 21, true, PLATE_DROP)
		_framed(k, ub, W, U, [[W * 0.5 - 0.4, W * 0.5 + 0.4, 0.65, 1.45, 0, "glass"]], ochre, 0.25, 0.5, 22, true, PLATE_DROP)
		_framed(k, ur, DU, U, [[DU * 0.5 - 0.35, DU * 0.5 + 0.35, 0.65, 1.45, 0, "glass"]], ochre, 0.2, 0.5, 23)
		_framed(k, ul, DU, U, [], ochre, 0.3, 0.5, 24)
		# the roof: ridge along x over the middle of the upper storey
		var ZC := (Z0 + ZJ) * 0.5
		var HALF := (ZJ - Z0) * 0.5 + 0.22
		var YW := UY + U
		var YR := 7.42
		var slope := (YR - YW) / ((ZJ - Z0) * 0.5)
		var YE := YR - slope * HALF
		_gable(k, _side(Vector3(X1, YW, ZJ), Vector3.FORWARD), DU, YR - YW - 0.12, ochre, 0.2, 25, Vector2(0.5, 0.55))
		_gable(k, _side(Vector3(X0, YW, Z0), Vector3.BACK), DU, YR - YW - 0.12, ochre, 0.3, 26)
		_gable_roof(k, "slate", true, -2.56, 2.56, ZC, HALF, YE, YR, 0.1, SLATE.darkened(0.04), true, 27)
		# the dormer, on the front slope
		var DX0 := -0.95
		var DX1 := 0.45
		var dy0 := YW - 0.05
		var dy1 := YW + 1.0
		var dz0 := ZC + (YR - dy1) / slope - 0.3
		var dfront := _side(Vector3(DX0, dy0, ZJ), Vector3.RIGHT)
		_framed(k, dfront, DX1 - DX0, dy1 - dy0, [[0.35, DX1 - DX0 - 0.35, 0.22, 0.85, 0, "glass"]], ochre, 0.15, 0.5, 31, false)
		for sx: float in [-1.0, 1.0]:
			var xx := DX0 if sx < 0.0 else DX1
			var o := Vector3(xx, dy0, dz0 if sx < 0.0 else ZJ)
			_face(_s(k, "plaster"), o, Vector3.BACK if sx < 0.0 else Vector3.FORWARD, Vector3.UP, [Vector2(0, 0), Vector2(ZJ - dz0, 0), Vector2(ZJ - dz0, dy1 - dy0), Vector2(0, dy1 - dy0)], [], 0.1, Color(ochre.r, ochre.g, ochre.b, 0.2))
		var drise := 0.62
		_gable(k, _side(Vector3(DX0, dy1, ZJ), Vector3.RIGHT), DX1 - DX0, drise, ochre, 0.15, 32)
		# (Dec 21: its roof runs back into the big one, ridge and all; it stopped 40 cm short, its open end and barge boards standing on the slates)
		var drz := ZC + (YR - (dy1 + drise + 0.06)) / slope - 0.12
		_gable_roof(k, "slate", false, drz, ZJ + 0.18, (DX0 + DX1) * 0.5, (DX1 - DX0) * 0.5 + 0.18, dy1 - 0.12, dy1 + drise + 0.06, 0.08, SLATE.darkened(0.04), true, 33)
		# the chimney: against the back wall, off to the right; a stepped breast, a stack through the eaves, pots
		var CX := 1.0
		var cz0 := -3.296
		var rub := Color(0.55, 0.53, 0.49, RUBBLE)
		_prism(st, [Vector2(CX - 0.8, cz0), Vector2(CX + 0.8, cz0), Vector2(CX + 0.8, Z0 + 0.02), Vector2(CX - 0.8, Z0 + 0.02)], 0.0, 4.0, rub, false)
		for sx: float in [-1.0, 1.0]:
			_sheet(st, [Vector3(CX + sx * 0.8, 4.0, cz0), Vector3(CX + sx * 0.5, 4.4, cz0), Vector3(CX + sx * 0.5, 4.4, Z0 + 0.02), Vector3(CX + sx * 0.8, 4.0, Z0 + 0.02)], 0.03, dr, Vector3(sx, 1, 0))
		_sheet(st, [Vector3(CX - 0.8, 4.0, cz0), Vector3(CX + 0.8, 4.0, cz0), Vector3(CX + 0.5, 4.4, cz0 + 0.0), Vector3(CX - 0.5, 4.4, cz0)], 0.03, dr, Vector3(0, 0, -1))
		# (Dec 13, Ted: the top "flickers madly when you move perspective": the stack's own top lay in the cap's top
		# plane, two stones fighting. The stack now stops under the cap, which closes it.)
		_prism(st, [Vector2(CX - 0.5, cz0 + 0.08), Vector2(CX + 0.5, cz0 + 0.08), Vector2(CX + 0.5, Z0 + 0.02), Vector2(CX - 0.5, Z0 + 0.02)], 4.0, 7.24, rub, false, false)
		_prism(st, [Vector2(CX - 0.58, cz0 + 0.0), Vector2(CX + 0.58, cz0 + 0.0), Vector2(CX + 0.58, Z0 + 0.1), Vector2(CX - 0.58, Z0 + 0.1)], 7.24, 7.36, dr)
		for px: float in [-0.2, 0.2]:
			_pot(st, Vector3(CX + px, 7.36, (cz0 + Z0) * 0.5), 0.32)
		# (Dec 13, Ted: "a random barrel clipped into the foundation?": the water butt is gone. Barrels and such are
		# props the map places by hand.)
		)


# A chimney pot standing on a cap at `foot`, h tall (Dec 13, Ted: the pots "need to be textured to match the rest of
# the building"; they were flat painted clay). Drawn in the building's stone, dressed finish, in weathered terracotta,
# so it takes the cap's grain, chips, streaks and moss; sooted at the rim and inside, where a sooty floor closes it.
# No disc on the cap (it lay in the cap's top plane).
static func _pot(st: SurfaceTool, foot: Vector3, h: float) -> void:
	var clay := Color(0.5, 0.37, 0.3, DRESSED)
	var soot := Color(0.12, 0.1, 0.09, DRESSED)
	P.lathe(st, [[0.13, 0.0, clay.darkened(0.12)], [0.12, 0.05, clay], [0.1, h - 0.08], [0.12, h - 0.04], [0.12, h, clay.darkened(0.3)],
			[0.08, h, soot], [0.07, h - 0.2], [0.0, h - 0.2]], foot, 12)


# A buttress against a wall: foot = where its middle meets the wall at the ground, `out` away from the wall; w wide,
# d deep, h high at its face, its top weathered back up to the wall at 45 degrees. Stages stack by calling it again.
static func _buttress(st: SurfaceTool, foot: Vector3, out: Vector3, w: float, d: float, h: float, col: Color) -> void:
	var o := Vector3(out.x, 0, out.z).normalized()
	var al := Vector3.UP.cross(o).normalized()
	var up := Vector3.UP
	var a0 := foot - al * w * 0.5
	var a1 := foot + al * w * 0.5
	var b0 := a0 + o * d
	var b1 := a1 + o * d
	P.grp(st)
	CP._quad(st, b0, b1, b1 + up * h, b0 + up * h, col, o)
	P.grp(st)
	CP._quad(st, b0 + up * h, b1 + up * h, a1 + up * (h + d), a0 + up * (h + d), Color(col.r, col.g, col.b, DRESSED), o + up)
	_poly(st, [a0, b0, b0 + up * h, a0 + up * (h + d)], col, -al)
	_poly(st, [a1, b1, b1 + up * h, a1 + up * (h + d)], col, al)


# Ashlar quoins up a corner: stones alternately long one way and the other, a little proud of both faces.
static func _quoins(st: SurfaceTool, at: Vector3, f1: Vector3, f2: Vector3, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	var y := 0.0
	var i := 0
	while y < h - 0.05:
		var ch := minf(0.28, h - y)
		var long1 := i % 2 == 0
		var l1 := 0.42 if long1 else 0.24
		var l2 := 0.24 if long1 else 0.42
		# a box whose outer corner is the wall's corner pushed 2.5 cm out both ways
		var corner := at + f1 * 0.025 + f2 * 0.025 + Vector3.UP * (y + ch * 0.5)
		var dir1 := -f2   # runs along face 1 (away from the corner)
		var dir2 := -f1
		var cc := corner + dir1 * l1 * 0.5 + dir2 * l2 * 0.5
		P.hbox(st, cc, Vector3(l1, ch - 0.012, l2), Color(col.r, col.g, col.b, DRESSED).darkened(rng.randf_range(0.0, 0.1)), Basis(dir1, Vector3.UP, dir1.cross(Vector3.UP)))
		y += ch
		i += 1


# ================================================================ the church
# A small parish church: a rubble nave with ashlar quoins and buttresses, a slate roof (ridge along z), two gabled
# window bays a side, a pointed east window; a square ashlar west tower standing out over the front with the door in
# it under a gabled hood, a lancet, louvred belfry openings, a corbelled cornice, a bell-cast slate spire, a gilt winged orb.
static func _church(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var rub := Color(0.57, 0.55, 0.5, RUBBLE)
		var ash := Color(0.62, 0.6, 0.55, ASHLAR)
		var dr := Color(0.64, 0.62, 0.57, DRESSED)
		var NX := 2.45     # nave walls
		var NZ0 := -3.1
		var NZ1 := 2.4
		var WH := 2.8      # walls up to the roof's underside
		var YE := 2.35
		var YR := 5.3
		var EX := 2.98
		var TZ := 1.7      # the tower's middle (z)
		var TH := 1.6      # its half width
		var TOP := 5.7
		# plinths
		_prism(st, [Vector2(-NX - 0.06, NZ0 - 0.06), Vector2(NX + 0.06, NZ0 - 0.06), Vector2(NX + 0.06, NZ1 + 0.06), Vector2(-NX - 0.06, NZ1 + 0.06)], 0.0, 0.32, dr, false)
		_prism(st, [Vector2(-TH - 0.07, TZ - TH - 0.07), Vector2(TH + 0.07, TZ - TH - 0.07), Vector2(TH + 0.07, TZ + TH + 0.07), Vector2(-TH - 0.07, TZ + TH + 0.07)], 0.0, 0.34, dr, false)
		# side walls, a lancet in each behind the bays
		var lan := [0.0, 0.0, 0.95, 2.25, 2, "glass"]
		var rw := _side(Vector3(NX, 0, NZ1), Vector3.FORWARD)
		var lw := _side(Vector3(-NX, 0, NZ0), Vector3.BACK)
		var hr := lan.duplicate()
		hr[0] = NZ1 + 2.2 - 0.25
		hr[1] = NZ1 + 2.2 + 0.25
		var hl := lan.duplicate()
		hl[0] = -2.2 - NZ0 - 0.25
		hl[1] = -2.2 - NZ0 + 0.25
		for e: Array in [[rw, hr], [lw, hl]]:
			var sd: Array = e[0]
			var h: Array = e[1]
			_face(st, sd[0], sd[1], sd[2], [Vector2(0, 0), Vector2(NZ1 - NZ0, 0), Vector2(NZ1 - NZ0, WH), Vector2(0, WH)], [h], 0.25, rub)
			_fill(k, sd[0], sd[1], sd[2], h, 0.25, "glass", 3)
			_sill(st, sd[0], sd[1], sd[2], h, dr)
		# the east end: a gable wall with a big pointed window
		var apex := YR - 0.12
		var ew := [NX * 2.0 * 0.5 - 0.5, NX * 2.0 * 0.5 + 0.5, 1.1, 3.75, 2, "glass"]
		var bw := _side(Vector3(NX, 0, NZ0), Vector3.LEFT)
		_face(st, bw[0], bw[1], bw[2], [Vector2(0, 0), Vector2(NX * 2.0, 0), Vector2(NX * 2.0, WH), Vector2(NX, apex), Vector2(0, WH)], [ew], 0.3, rub)
		_fill(k, bw[0], bw[1], bw[2], ew, 0.3, "glass", 4)
		_sill(st, bw[0], bw[1], bw[2], ew, dr, 0.08, 0.09)
		# a hood mould round the window's head: short stones on the arch
		var ol := _outline(ew)
		for i in range(2, ol.size() - 1):
			var a: Vector2 = ol[i]
			var b: Vector2 = ol[i + 1]
			var m := (a + b) * 0.5
			var t := (b - a)
			var nrm := Vector2(-t.y, t.x).normalized()
			if nrm.dot(m - Vector2((ew[0] + ew[1]) * 0.5, 2.6)) < 0.0:
				nrm = -nrm
			var p: Vector3 = bw[0] + (bw[1] as Vector3) * (m.x + nrm.x * 0.07) + Vector3.UP * (m.y + nrm.y * 0.07) + (bw[3] as Vector3) * 0.04
			var bt := (bw[1] as Vector3) * t.x + Vector3.UP * t.y
			P.hbox(st, p, Vector3(bt.length() + 0.02, 0.1, 0.1), dr, Basis(bt.normalized(), (bw[1] as Vector3) * nrm.x + Vector3.UP * nrm.y, bw[3]))
		# the west front either side of the tower
		var fw := _side(Vector3(-NX, 0, NZ1), Vector3.RIGHT)
		var sw := NX - TH
		_face(st, fw[0], fw[1], fw[2], [Vector2(0, 0), Vector2(sw, 0), Vector2(sw, WH + sw * (apex - WH) / NX), Vector2(0, WH)], [], 0.2, rub)
		_face(st, fw[0] + Vector3.RIGHT * (NX + TH), fw[1], fw[2], [Vector2(0, 0), Vector2(sw, 0), Vector2(sw, WH), Vector2(0, WH + sw * (apex - WH) / NX)], [], 0.2, rub)
		# quoins and buttresses
		for c: Array in [[Vector3(NX, 0, NZ1), Vector3.RIGHT, Vector3.BACK], [Vector3(-NX, 0, NZ1), Vector3.LEFT, Vector3.BACK]]:
			_quoins(st, c[0], c[1], c[2], WH, ash, rng)
		for sx: float in [-1.0, 1.0]:
			for z: float in [-2.9, 0.4, 2.22]:
				var f := Vector3(sx * NX, 0, z)
				_buttress(st, f, Vector3(sx, 0, 0), 0.32, 0.42, 0.95, ash)
				_buttress(st, f + Vector3.UP * 0.95, Vector3(sx, 0, 0), 0.32, 0.27, 0.85, ash)
			var fb := Vector3(sx * (NX - 0.16), 0, NZ0)
			_buttress(st, fb, Vector3.FORWARD, 0.32, 0.42, 0.95, ash)
			_buttress(st, fb + Vector3.UP * 0.95, Vector3.FORWARD, 0.32, 0.27, 0.85, ash)
		# the gabled bays, two a side
		for sx: float in [-1.0, 1.0]:
			for zc: float in [-0.6, 1.4]:
				var BX := NX + 0.5
				var hw := 0.62
				var bh := 1.62
				var brise := 0.55
				var o: Vector3
				var u: Vector3
				if sx > 0.0:
					o = Vector3(BX, 0, zc + hw)
					u = Vector3.FORWARD
				else:
					o = Vector3(-BX, 0, zc - hw)
					u = Vector3.BACK
				var bwin := [hw - 0.24, hw + 0.24, 0.42, 1.5, 2, "glass"]
				_face(st, o, u, Vector3.UP, [Vector2(0, 0), Vector2(hw * 2.0, 0), Vector2(hw * 2.0, bh), Vector2(hw, bh + brise), Vector2(0, bh)], [bwin], 0.2, rub)
				_fill(k, o, u, Vector3.UP, bwin, 0.2, "glass", 5)
				_sill(st, o, u, Vector3.UP, bwin, dr)
				# its cheeks back to the nave wall
				for sz: float in [-1.0, 1.0]:
					var z := zc + sz * hw
					var a := Vector3(sx * NX, 0, z)
					var b := Vector3(sx * BX, 0, z)
					var p0 := a if (sx * sz) > 0.0 else b
					var p1 := b if (sx * sz) > 0.0 else a
					_face(st, p0, (p1 - p0).normalized(), Vector3.UP, [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, bh), Vector2(0, bh)], [], 0.1, rub)
				_quoins(st, Vector3(sx * BX, 0, zc + hw), Vector3(sx, 0, 0), Vector3.BACK, bh, ash, rng)
				_quoins(st, Vector3(sx * BX, 0, zc - hw), Vector3(sx, 0, 0), Vector3.FORWARD, bh, ash, rng)
				var r0 := NX - 0.1 if sx > 0.0 else -BX - 0.1
				var r1 := BX + 0.1 if sx > 0.0 else -NX + 0.1
				_gable_roof(k, "slate", true, r0, r1, zc, hw + 0.12, bh - 0.06, bh + brise + 0.08, 0.07, SLATE.darkened(0.03), true, 40 + int(zc * 3.0 + sx))
		# the nave roof
		_gable_roof(k, "slate", false, NZ0 - 0.31, NZ1 + 0.13, 0.0, EX, YE, YR, 0.1, SLATE, true, 9)
		# ---- the tower
		var door := [TH - 0.55, TH + 0.55, 0.0, 2.35, 2, "door"]
		var lancet := [TH - 0.2, TH + 0.2, 3.42, 3.94, 2, "glass", true]
		var bel := [TH - 0.42, TH + 0.42, 4.2, 5.35, 2, "louvre", true]
		_drum(k, "stone", Vector2(0, TZ), TH * sqrt(2.0), 4, 0.0, TOP, PI * 0.25, ash, {0: [door, lancet, bel], 1: [bel], 3: [bel]}, 0.24, false)
		for c: Array in [[Vector3(TH, 0, TZ + TH), Vector3.RIGHT, Vector3.BACK], [Vector3(-TH, 0, TZ + TH), Vector3.LEFT, Vector3.BACK]]:
			_quoins(st, c[0], c[1], c[2], TOP, Color(0.66, 0.64, 0.59), rng)
		for c: Array in [[Vector3(TH, 3.8, TZ - TH), Vector3.RIGHT, Vector3.FORWARD], [Vector3(-TH, 3.8, TZ - TH), Vector3.LEFT, Vector3.FORWARD]]:
			_quoins(st, c[0], c[1], c[2], TOP - 3.8, Color(0.66, 0.64, 0.59), rng)
		# a string course under the belfry, and the corbelled cornice
		var sq := func(h: float) -> Array: return [Vector2(-h, TZ - h), Vector2(h, TZ - h), Vector2(h, TZ + h), Vector2(-h, TZ + h)]
		_prism(st, sq.call(TH + 0.06), 3.98, 4.08, dr)
		_prism(st, sq.call(TH + 0.14), TOP, TOP + 0.2, dr)
		for side in 4:
			var ang := PI * 0.5 * side
			var outw := Vector3(sin(ang), 0, cos(ang))
			var al := Vector3(cos(ang), 0, -sin(ang))
			for j in 7:
				var t := (j - 3) * 0.48
				P.hbox(st, Vector3(0, TOP - 0.09, TZ) + outw * (TH + 0.06) + al * t, Vector3(0.16, 0.18, 0.12), dr.darkened(rng.randf_range(0.0, 0.08)), Basis(al, Vector3.UP, outw))
		# the west door's gabled hood on two pilasters
		var fz := TZ + TH
		for sx: float in [-1.0, 1.0]:
			P.hbox(st, Vector3(sx * 0.7, 1.225, fz + 0.055), Vector3(0.24, 2.45, 0.11), dr)
		_sheet(st, [Vector3(-0.86, 2.45, fz + 0.12), Vector3(0.86, 2.45, fz + 0.12), Vector3(0.86, 2.75, fz + 0.12), Vector3(0.0, 3.2, fz + 0.12), Vector3(-0.86, 2.75, fz + 0.12)], 0.11, dr, Vector3.BACK)
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(sx * 0.95, 2.7, fz + 0.13)
			var b := Vector3(0.0, 3.27, fz + 0.13)
			var dir := (b - a).normalized()
			P.hbox(st, (a + b) * 0.5, Vector3((b - a).length() + 0.1, 0.1, 0.12), dr.darkened(0.05), Basis(dir, Vector3.BACK.cross(dir).normalized(), Vector3.BACK))
		# a stone step at the door, inside the line of the front
		P.hbox(st, Vector3(0, 0.07, fz + 0.02), Vector3(1.3, 0.14, 0.2), dr.darkened(0.06))
		# the spire, the lead cap, the winged orb
		_spire(k, "slate", Vector2(0, TZ), (TH + 0.06) * sqrt(2.0), 4, TOP + 0.2, 8.95, PI * 0.25, SLATE.darkened(0.06), 0.12, 0.09)
		P.lathe(_s(k, "lead"), [[0.0, 8.5, Color(0.4, 0.41, 0.42)], [0.2, 8.55], [0.24, 8.68], [0.16, 8.86], [0.07, 8.98], [0.04, 9.08], [0.0, 9.1]], Vector3(0, 0, TZ), 12)
		# (Dec 13, Ted: "has a cross on the pinnacle. Let's change that", his pick: a winged orb.) A gilt orb on an iron
		# rod, a pair of feathered wings raised from it like a weathervane's topper; as tall as the cross was.
		_rod(_s(k, "iron"), Vector3(0, 8.9, TZ), Vector3(0, 9.48, TZ), 0.03, IRON, 6)
		_winged_orb(k, Vector3(0, 9.57, TZ)))


# A gilt orb (c its middle, 0.12 round) with a band and a bead, and two feathered wings raised from its sides, swept a
# little forward: an arm of coverts over seven primaries fanning from down-and-out to up-and-out. Each feather is its
# own thin plate 7 mm in front of the last (no two in one plane: they'd flicker). Tops out ~0.33 over c.
static func _winged_orb(k: Dictionary, c: Vector3) -> void:
	var gd := _s(k, "gold")
	var gc := Color(0.8, 0.63, 0.3)
	P.lathe(gd, [[0.0, -0.12, gc], [0.046, -0.112], [0.084, -0.086], [0.108, -0.046], [0.116, 0.0], [0.108, 0.046], [0.084, 0.086], [0.046, 0.112], [0.0, 0.12]], c, 16)
	P.lathe(gd, [[0.1, -0.021, gc.darkened(0.12)], [0.123, -0.013], [0.123, 0.013], [0.1, 0.021]], c, 18)   # (its edges well inside the orb: they stood 2 mm clear of its flats, Dec 20)
	P.lathe(gd, [[0.0, 0.11, gc], [0.024, 0.122], [0.028, 0.15], [0.012, 0.172], [0.0, 0.176]], c, 10)
	var bez := func(t: float) -> Vector2:
		var a := Vector2(0.09, 0.02)
		var m := Vector2(0.17, 0.17)
		var b := Vector2(0.34, 0.2)
		return a.lerp(m, t).lerp(m.lerp(b, t), t)
	for s: float in [-1.0, 1.0]:
		var wb := Basis(Vector3.UP, -s * 0.32)
		var fwd := wb * Vector3.BACK
		var to3 := func(p: Vector2, layer: float) -> Vector3: return c + wb * Vector3(s * p.x, p.y, 0.0) + fwd * layer
		for i in 7:
			var t := i / 6.0
			var root: Vector2 = bez.call(t)
			var ang := deg_to_rad(lerpf(-75.0, 50.0, t))
			var d := Vector2(cos(ang), sin(ang))
			var p := Vector2(-d.y, d.x)
			var L := lerpf(0.12, 0.17, t)
			var w := 0.028
			var pts := [root - p * 0.012, root - p * w + d * L * 0.35, root - p * w * 0.75 + d * L * 0.8, root + d * L, root + p * w * 0.8 + d * L * 0.8, root + p * w + d * L * 0.35, root + p * 0.012]
			var layer := (i - 3) * 0.007
			_sheet(gd, pts.map(func(q: Vector2) -> Vector3: return to3.call(q, layer)), 0.011, gc.darkened(0.04 * (i % 2)), fwd)
		# the coverts: a curved plate along the arm, in front of the feathers' roots
		var top := []
		var bot := []
		for j in 7:
			var t := j / 6.0
			var q: Vector2 = bez.call(t)
			var tq: Vector2 = (bez.call(minf(t + 0.05, 1.0)) - bez.call(maxf(t - 0.05, 0.0))).normalized()
			var n := Vector2(-tq.y, tq.x)
			var half := lerpf(0.04, 0.022, t)
			top.append(q + n * half)
			bot.push_front(q - n * half * 1.4)
		var cov := top + bot
		_sheet(gd, cov.map(func(q: Vector2) -> Vector3: return to3.call(q, 0.034)), 0.014, gc.lightened(0.05), fwd)


# A wide iron band round a cask-shaped body: axis ax through c, from radius r0 at one edge to r1 at the other, w wide,
# riveted along its middle.
static func _band(k: Dictionary, c: Vector3, ax: Vector3, r0: float, r1: float, w: float, n: int) -> void:
	var s := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var ir := _s(k, "iron")
	P.into(ir, Transform3D(Basis(s, ax, s.cross(ax)), c), func(t: SurfaceTool) -> void:
		P.lathe(t, [[r0 - 0.01, -w * 0.5, Color(0.2, 0.19, 0.18)], [r0 + 0.025, -w * 0.5], [(r0 + r1) * 0.5 + 0.03, 0.0], [r1 + 0.025, w * 0.5], [r1 - 0.01, w * 0.5]], Vector3.ZERO, n))
	var u := ax.cross(s)
	for i in 24:
		var a := TAU * i / 24.0
		var d := s * cos(a) + u * sin(a)
		_stud(ir, c + d * ((r0 + r1) * 0.5 + 0.03), d)


# ================================================================ the tavern
# An alehouse whose upper storey is a great tun: a stone undercroft with steps up to the door, a framed and plastered
# ground floor, the tun lying on oak saddles on its deck (staves, two broad iron bands, a tap in its head), a shingled
# lean-to on the right sheltering casks and firewood, casks stacked at the back, a little cask hung out as the sign.
static func _tavern(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var ash := Color(0.58, 0.57, 0.53, ASHLAR)
		var dr := Color(0.62, 0.6, 0.56, DRESSED)
		var PZ0 := -2.95
		var PZ1 := 2.65
		var FY := 1.15
		# the undercroft
		_prism(st, [Vector2(-3.44, PZ0 + 0.04), Vector2(3.44, PZ0 + 0.04), Vector2(3.44, PZ1 - 0.04), Vector2(-3.44, PZ1 - 0.04)], 0.0, FY - 0.1, ash, false)
		_prism(st, [Vector2(-3.5, PZ0), Vector2(3.5, PZ0), Vector2(3.5, PZ1), Vector2(-3.5, PZ1)], FY - 0.1, FY, dr)
		_prism(st, [Vector2(-3.48, PZ0 + 0.02), Vector2(3.48, PZ0 + 0.02), Vector2(3.48, PZ1 - 0.02), Vector2(-3.48, PZ1 - 0.02)], 0.0, 0.22, dr.darkened(0.05), false)
		# a cellar light, barred, either side of the steps
		for cx: float in [-2.6, 1.3]:
			var o := Vector3(-3.44, 0, PZ1 - 0.04)
			var h := [cx + 3.44 - 0.3, cx + 3.44 + 0.3, 0.38, 0.8, 0, "dark"]
			_poly(_s(k, "iron"), [o + Vector3(h[0], h[2], 0.003), o + Vector3(h[1], h[2], 0.003), o + Vector3(h[1], h[3], 0.003), o + Vector3(h[0], h[3], 0.003)], Color(0.04, 0.04, 0.04), Vector3.BACK)
			for b in 3:
				_rod(_s(k, "iron"), o + Vector3(float(h[0]) + 0.15 * (b + 1), 0.38, 0.03), o + Vector3(float(h[0]) + 0.15 * (b + 1), 0.8, 0.03), 0.014, IRON, 5)
		# steps up to the door
		var SX := -0.71
		for i in 4:
			var za := PZ1 + 0.3375 * i
			_prism(st, [Vector2(SX - 0.95, za), Vector2(SX + 0.95, za), Vector2(SX + 0.95, za + 0.3375), Vector2(SX - 0.95, za + 0.3375)], 0.0, FY * (4 - i) / 4.0, dr.darkened(rng.randf_range(0.0, 0.1)), false)
		# the ground floor
		var X0 := -2.95
		var X1 := 1.35
		var Z0 := -2.4
		var Z1 := 2.25
		var G := 2.3
		var W := X1 - X0
		var D := Z1 - Z0
		var wash := Color(0.9, 0.87, 0.8)
		_framed(k, _side(Vector3(X0, FY, Z1), Vector3.RIGHT), W, G, [[SX - X0 - 0.5, SX - X0 + 0.5, 0.0, 2.1, 1, "door"], [0.45, 1.15, 0.85, 1.6, 0, "glass"], [W - 1.05, W - 0.35, 0.85, 1.6, 0, "glass"]], wash, 0.3, 0.5, 51)
		_framed(k, _side(Vector3(X1, FY, Z0), Vector3.LEFT), W, G, [[1.4, 2.2, 0.85, 1.6, 0, "glass"]], wash, 0.35, 0.5, 52)
		_framed(k, _side(Vector3(X1, FY, Z1), Vector3.FORWARD), D, G, [[1.9, 2.7, 0.0, 1.95, 0, "door"]], wash, 0.25, 0.5, 53)
		_framed(k, _side(Vector3(X0, FY, Z0), Vector3.BACK), D, G, [[1.0, 1.7, 0.85, 1.6, 0, "glass"], [D - 1.7, D - 1.0, 0.85, 1.6, 0, "glass"]], wash, 0.35, 0.5, 54)
		# the deck the tun lies on, and its saddles
		var UY := FY + G
		var pl := _s(k, "planks")
		_prism(pl, [Vector2(X0 - 0.15, Z0 - 0.15), Vector2(X1 + 0.12, Z0 - 0.15), Vector2(X1 + 0.12, Z1 + 0.15), Vector2(X0 - 0.15, Z1 + 0.15)], UY, UY + 0.15, Color(0.4, 0.3, 0.21, 0.8))
		var TC := Vector3(-0.8, 5.88, -0.15)
		var TL := 5.5
		var RM_ := 2.42
		var RE := 2.2
		for z: float in [-2.15, 1.75]:
			_beam(k, Vector3(X0 - 0.2, UY + 0.25, z), Vector3(X1 + 0.15, UY + 0.25, z), 0.28, 0.2, Vector3.UP, OAK_D, z * 3.0)
			for sx: float in [-1.0, 1.0]:
				var x := TC.x + sx * 1.75
				var tz := (z - TC.z + TL * 0.5) / TL
				var r := RE + (RM_ - RE) * (1.0 - pow(2.0 * tz - 1.0, 2.0))
				var y1 := TC.y - sqrt(maxf(r * r - 1.75 * 1.75, 0.0)) + 0.1
				_prism(pl, [Vector2(x - 0.3, z - 0.14), Vector2(x + 0.3, z - 0.14), Vector2(x + 0.3, z + 0.14), Vector2(x - 0.3, z + 0.14)], UY + 0.35, y1, Color(0.33, 0.25, 0.18, 0.8))
		# the tun
		_tun(k, TC, TL, RM_, RE, rng)
		# the lean-to on the right
		var LX0 := 1.48
		var LX1 := 3.3
		var LZ := [-2.72, -0.15, 2.42]
		var post := Color(0.4, 0.3, 0.21)
		for z: float in LZ:
			_beam(k, Vector3(LX1, FY, z), Vector3(LX1, 4.26, z), 0.18, 0.18, Vector3.RIGHT, post, 70.0 + z)
			P.hbox(st, Vector3(LX1, FY + 0.06, z), Vector3(0.3, 0.12, 0.3), dr)
		for z: float in [LZ[0], LZ[2]]:
			_beam(k, Vector3(LX0, UY + 0.15, z), Vector3(LX0, 4.78, z), 0.16, 0.16, Vector3.RIGHT, post, 75.0 + z)
		_beam(k, Vector3(LX1, 4.35, -2.95), Vector3(LX1, 4.35, 2.65), 0.2, 0.18, Vector3.RIGHT, OAK_D, 77.0)
		_beam(k, Vector3(LX0, 4.86, -2.95), Vector3(LX0, 4.86, 2.65), 0.16, 0.16, Vector3.RIGHT, OAK_D, 78.0)
		for i in 3:
			var z: float = LZ[i]
			for sz: float in [-1.0, 1.0]:
				if (i == 0 and sz < 0.0) or (i == 2 and sz > 0.0):
					continue
				_beam(k, Vector3(LX1, 3.55, z), Vector3(LX1, 4.25, z + sz * 0.7), 0.12, 0.12, Vector3.RIGHT, post, 80.0 + i + sz)
		var rz := -2.9
		var j := 0
		while rz < 2.66:
			_beam(k, Vector3(LX0 - 0.05, 4.98, rz), Vector3(3.48, 4.44, rz), 0.1, 0.14, Vector3(0.26, 1, 0).normalized(), OAK, 90.0 + j)
			rz += 0.62
			j += 1
		_roof(k, "shakes", Vector3(3.52, 4.5, PZ1 + 0.06), Vector3(3.52, 4.5, PZ0 - 0.06), Vector3(LX0 - 0.1, 5.1, PZ0 - 0.06), Vector3(LX0 - 0.1, 5.1, PZ1 + 0.06), 0.06, SHAKE.darkened(0.05))
		# under it: two casks on a stand, a stack of split logs
		for cz: float in [-2.05, -1.0]:
			_beam(k, Vector3(2.0, FY + 0.1, cz), Vector3(3.0, FY + 0.1, cz), 0.12, 0.2, Vector3.BACK, OAK_D, cz)
			_cask(k, Vector3(2.48, FY + 0.62, cz), Vector3.RIGHT, 0.95, 0.42, 0.37, 18, Color(0.48, 0.35, 0.24), 63.0 + cz)
		_firewood(k, Vector3(3.12, FY, 1.75), Vector3.FORWARD, Vector3.LEFT, 1.5, 1.1, 3, 5)
		# casks stacked against the back
		for e: Array in [[-1.66, 0.54], [-0.58, 0.54], [-1.12, 1.46]]:
			_cask(k, Vector3(e[0], e[1], -3.48), Vector3.BACK, 0.98, 0.53, 0.47, 20, Color(0.47, 0.34, 0.23), 64.0 + float(e[0]))
		# by the steps: a crate, and firewood stacked against the wall (Ted, Dec 18: three dark rods lay there, "ugly")
		_crate(k, Vector3(2.75, 0.0, 3.3), Vector3(0.75, 0.6, 0.7), 0.15, 71.0)
		_firewood(k, Vector3(0.5, 0.0, 3.16), Vector3.RIGHT, Vector3.FORWARD, 1.6, 0.44, 3, 6)
		# the sign: a little cask hung from an iron bracket on the front post
		var ir := _s(k, "iron")
		var bp := Vector3(LX1, 3.75, LZ[2])
		_rod(ir, bp, bp + Vector3(0, 0, 0.85), 0.025, IRON, 6)
		_rod(ir, bp - Vector3(0, 0.45, 0), bp + Vector3(0, 0, 0.5), 0.02, IRON, 6)
		for dz: float in [0.42, 0.72]:
			_rod(ir, bp + Vector3(0, 0, dz), bp + Vector3(0, -0.3, dz), 0.008, IRON, 4)
		_cask(k, bp + Vector3(0, -0.48, 0.57), Vector3.BACK, 0.48, 0.18, 0.15, 12, Color(0.55, 0.4, 0.26), 66.0, [0.15, 0.85]))


# Split firewood stacked in a rack: `o` its front bottom corner, `u` along the stack (run m), `d` back into it (ln m: the
# billets lie that way, cut ends to the front), rows high. Rounds, halves and quarters: dark bark, pale split faces.
static func _firewood(k: Dictionary, o: Vector3, u: Vector3, d: Vector3, run: float, ln: float, rows: int, seed: int) -> void:
	var pl := _s(k, "planks")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + seed
	var up := Vector3.UP
	var bark := Color(0.42, 0.32, 0.23, 0.2)
	var split := Color(0.62, 0.45, 0.28, 0.2)
	var cut := Color(0.78, 0.61, 0.39, 0.2)
	var rh := 0.17
	# two bearers on the ground and a post at each corner
	for t: float in [0.16, 0.84]:
		_rod(pl, o + d * ln * t + up * 0.035, o + u * run + d * ln * t + up * 0.035, 0.035, bark, 5)
		for e: float in [0.0, 1.0]:
			_rod(pl, o + u * run * e + d * ln * t, o + u * run * e + d * ln * t + up * (0.07 + rows * rh + 0.09), 0.028, split.darkened(0.12), 5)
	# [outline x, y in a cell (-0.5..0.5, 0..1), is the edge after it bark?]
	var shapes := []
	var rnd := []
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		rnd.append([cos(a) * 0.49, 0.5 + sin(a) * 0.5, true])
	shapes.append(rnd)
	shapes.append([[-0.49, 0.02, false], [0.49, 0.02, true], [0.4, 0.5, true], [0.17, 0.82, true], [-0.17, 0.84, true], [-0.4, 0.52, true]])
	shapes.append([[-0.44, 0.02, false], [0.48, 0.04, true], [0.4, 0.46, true], [0.08, 0.84, true], [-0.4, 0.97, false]])
	shapes.append([[-0.3, 0.02, false], [0.16, 0.05, false], [0.48, 0.9, true], [0.0, 0.98, true], [-0.46, 0.86, false]])
	for row in rows:
		var n := int((run - 0.07) / 0.2) - row % 2
		var w := (run - 0.07) / (int((run - 0.07) / 0.2))
		for i in n:
			var sh: Array = shapes[[0, 1, 2, 3, 1, 2][rng.randi() % 6]]
			var sx := 1.0 if rng.randf() < 0.5 else -1.0
			var g := rng.randf_range(0.93, 1.0)
			var c := o + u * (0.035 + w * (i + 0.5 + 0.5 * (row % 2))) + up * (0.07 + row * rh) + d * rng.randf_range(-0.02, 0.025)
			var dk := rng.randf_range(0.0, 0.22)
			var f := []
			var b := []
			for p: Array in sh:
				var q: Vector3 = c + u * (float(p[0]) * sx * w * g) + up * (float(p[1]) * rh * g)
				f.append(q)
				b.append(q + d * ln * 0.97)
			var mid := c + up * rh * 0.5
			P.grp(pl)
			for j in sh.size():
				var j1 := (j + 1) % sh.size()
				var m: Vector3 = (f[j] + f[j1]) * 0.5
				var out: Vector3 = (f[j1] - f[j]).cross(d)
				if out.dot(m - mid) < 0.0:
					out = -out
				if not sh[j][2]:
					P.grp(pl)
				CP._quad(pl, f[j], b[j], b[j1], f[j1], (bark if sh[j][2] else split).darkened(dk), out)
			P.grp0(pl)
			_poly(pl, f, cut.darkened(dk), -d)
			_poly(pl, b, cut.darkened(dk), d)


# The great tun (the tavern's, and the walk-in Tavern's: tavern.gd): lying along z with its middle at TC, TL long,
# RM_ round its belly and RE at its heads; staves, two broad iron bands, the tap low and to one side of its front
# head leaking down to the ground (y = 0), a boss in the head's middle.
static func _tun(k: Dictionary, TC: Vector3, TL: float, RM_: float, RE: float, rng: RandomNumberGenerator, closed := true) -> void:
	_cask(k, TC, Vector3.BACK, TL, RM_, RE, 64, Color(0.5, 0.36, 0.24), 61.0, [0.025, 0.975], IRON, closed)
	for zf: float in [-1.4, 1.05]:
		var z := TC.z + zf * TL / 5.5   # (where the first tun has its bands, spread along a longer one)
		var w := 0.55
		var ta := (z - w * 0.5 - TC.z + TL * 0.5) / TL
		var tb := (z + w * 0.5 - TC.z + TL * 0.5) / TL
		var ra := RE + (RM_ - RE) * (1.0 - pow(2.0 * ta - 1.0, 2.0))
		var rb := RE + (RM_ - RE) * (1.0 - pow(2.0 * tb - 1.0, 2.0))
		_band(k, Vector3(TC.x, TC.y, z), Vector3.BACK, ra, rb, w, 72)
	# the tap in its head, low and to one side, a boss in the middle
	var hz := TC.z + TL * 0.5 - 0.12
	# (Dec 10, Ted: "needs some detail-work AND... 'leaked' a little beer right there onto the ground": moved left of
	# the steps so the trickle reaches the ground, not the doorstep)
	var tp := Vector3(TC.x - 1.3, TC.y - 1.25, hz)
	_tap(k, tp)
	_leak(k, tp + Vector3(0, -0.3, 0.69), rng)
	P.into(_s(k, "iron"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(TC.x, TC.y, hz)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, IRON], [0.32, 0.0], [0.32, 0.04], [0.24, 0.07], [0.1, 0.08], [0.0, 0.08]], Vector3.ZERO, 20))


# The leak (Dec 11: drops, not a trickle): a thin tube from a spout's mouth down to a splash disc on the ground (y = 0), in
# the "beer" bucket. The shader draws only the drops falling down it and the splash each one makes (see BEER_SHADER);
# every vertex carries the fall's height in UV2.x.
static func _leak(k: Dictionary, mouth: Vector3, rng: RandomNumberGenerator) -> void:
	var bs := _s(k, "beer")
	var fall := mouth.y - 0.006
	var ring := []
	var drops := [0.0, 0.02, 0.06, 0.14, 0.28, 0.5, 0.8, 1.2, 1.7, 2.3, 3.0, 3.7]
	while float(drops[-1]) + 0.8 < mouth.y - 0.004:   # (a longer fall: rings every 0.8 m on down)
		drops.append(float(drops[-1]) + 0.8)
	drops.append(mouth.y - 0.004)
	for d: float in drops:
		var c := mouth + Vector3(0, -d, 0.22 * sqrt(2.0 * d / 9.8))
		var r := maxf(0.013, 0.02 * pow(1.0 + 2.0 * d, -0.2))   # (a drop's girth)
		var pts := []
		for j in 7:
			var a := TAU * j / 6.0
			pts.append([c + Vector3(cos(a), 0, sin(a)) * r, Vector3(cos(a), 0, sin(a)), Vector2(j / 6.0, d)])
		if not ring.is_empty():
			for j in 6:
				for e: Array in [ring[j], pts[j], pts[j + 1], ring[j], pts[j + 1], ring[j + 1]]:
					bs.set_normal(e[1])
					bs.set_uv(e[2])
					bs.set_uv2(Vector2(fall, 1))   # (y 1: the fall; MSAA can sample a hair past an edge, so the UV.x sign is no flag)
					bs.add_vertex(e[0])
		ring = pts
	var hit := mouth + Vector3(0, -mouth.y + 0.006, 0.22 * sqrt(2.0 * (mouth.y - 0.004) / 9.8))
	var pc := hit   # (the splash spreads from where the drops land)
	var rim := []
	for j in 23:
		var a := TAU * j / 22.0
		var rr := 0.22 * (0.9 + 0.08 * sin(a * 2.0 + 0.7) + 0.06 * sin(a * 5.0 + 2.1) + rng.randf_range(-0.05, 0.05))
		rim.append(pc + Vector3(cos(a) * rr * 1.15, 0, sin(a) * rr))
	rim[22] = rim[0]
	var pv := func(p: Vector3, e: float) -> void:
		bs.set_normal(Vector3.UP)
		bs.set_uv(Vector2(-1.0 - e, Vector2(p.x - hit.x, p.z - hit.z).length()))
		bs.set_uv2(Vector2(fall, -1))   # (y -1: the splash)
		bs.add_vertex(p)
	for j in 22:
		var m0: Vector3 = pc.lerp(rim[j], 0.55)
		var m1: Vector3 = pc.lerp(rim[j + 1], 0.55)
		pv.call(pc, 0.0); pv.call(m0, 0.55); pv.call(m1, 0.55)
		pv.call(m0, 0.55); pv.call(rim[j], 1.0); pv.call(rim[j + 1], 1.0)
		pv.call(m0, 0.55); pv.call(rim[j + 1], 1.0); pv.call(m1, 0.55)


# The tun's tap, out of its head along +z from `tp`: an oak boss, a brass nut and turned barrel swelling into the key's
# housing, the key through it with an oak lever handle and a knob, a spout bending down to a flared mouth whose bore is
# dark. The mouth ends at tp + (0, -0.3, 0.69).
static func _tap(k: Dictionary, tp: Vector3) -> void:
	var pl := _s(k, "planks")
	var br := _s(k, "iron")
	var brass := Color(0.66, 0.5, 0.26)
	var oak := Color(0.45, 0.32, 0.21, 0.8)
	var along := Basis(Vector3.RIGHT, PI * 0.5)   # (a lathe's up turned to +z)
	P.into(pl, Transform3D(along, tp), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.01, Color(0.5, 0.37, 0.25, 0.8)], [0.21, -0.01], [0.21, 0.05], [0.18, 0.09], [0.12, 0.1], [0.0, 0.1]], Vector3.ZERO, 16))
	P.into(br, Transform3D(along, tp + Vector3(0, 0, 0.1)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, brass.darkened(0.1)], [0.1, 0.0], [0.1, 0.07], [0.0, 0.07]], Vector3.ZERO, 6))
	P.into(br, Transform3D(along, tp + Vector3(0, 0, 0.17)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, brass], [0.075, 0.0], [0.085, 0.02], [0.085, 0.04], [0.065, 0.06], [0.06, 0.17], [0.092, 0.2], [0.1, 0.26], [0.092, 0.32], [0.068, 0.345], [0.064, 0.4], [0.0, 0.4]], Vector3.ZERO, 14))
	# the key through the housing, a collar on top, the lever leaning back toward the cask, a knob
	var kc := tp + Vector3(0, 0, 0.43)
	_rod(br, kc + Vector3(0, -0.14, 0), kc + Vector3(0, 0.12, 0), 0.04, brass.darkened(0.05), 10)
	P.into(br, Transform3D(Basis(), kc + Vector3(0, 0.1, 0)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, brass], [0.062, 0.0], [0.062, 0.03], [0.046, 0.05], [0.0, 0.05]], Vector3.ZERO, 12))
	P.into(br, Transform3D(Basis(Vector3.RIGHT, PI), kc + Vector3(0, -0.13, 0)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, brass], [0.05, 0.0], [0.05, 0.025], [0.0, 0.035]], Vector3.ZERO, 6))
	_rod(br, kc + Vector3(0, 0.14, 0), kc + Vector3(0, 0.2, -0.008), 0.038, brass, 10)
	_rod(pl, kc + Vector3(0, 0.19, -0.006), kc + Vector3(0, 0.35, -0.04), 0.03, oak, 8)
	_rod(pl, kc + Vector3(0, 0.34, -0.038), kc + Vector3(0, 0.5, -0.075), 0.04, oak, 8)
	P.into(pl, Transform3D(Basis(Vector3.RIGHT, -0.22), kc + Vector3(0, 0.52, -0.08)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.05, oak], [0.04, -0.045], [0.06, -0.01], [0.056, 0.03], [0.032, 0.055], [0.0, 0.062]], Vector3.ZERO, 10))
	# the spout: bending down from the housing, then a flared mouth
	var sp := [Vector3(0, 0, 0.55), Vector3(0, -0.015, 0.61), Vector3(0, -0.055, 0.655), Vector3(0, -0.12, 0.682), Vector3(0, -0.245, 0.69)]
	for i in sp.size() - 1:
		_rod(br, tp + sp[i], tp + sp[i + 1], 0.05 - i * 0.003, brass, 12, i == 0)
		if i > 0:
			P.into(br, Transform3D(Basis(), tp + sp[i]), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, -0.047, brass], [0.03, -0.044], [0.047, -0.02], [0.047, 0.02], [0.03, 0.044], [0.0, 0.047]], Vector3.ZERO, 12))
	P.into(br, Transform3D(Basis(Vector3.RIGHT, PI), tp + Vector3(0, -0.245, 0.69)), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.01, brass], [0.044, -0.01], [0.05, 0.02], [0.062, 0.05], [0.058, 0.058], [0.036, 0.056, Color(0.06, 0.04, 0.02)], [0.0, 0.03]], Vector3.ZERO, 12))


# A hipped roof over the rectangle x0..x1, z0..z1 (eaves at ye, ridge or apex at yr), lead rolls on the hips.
static func _hip(k: Dictionary, m: String, x0: float, x1: float, z0: float, z1: float, ye: float, yr: float, th: float, col: Color) -> void:
	var st := _s(k, m)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var A := Vector3(x0, ye, z0)
	var B := Vector3(x1, ye, z0)
	var C := Vector3(x1, ye, z1)
	var D := Vector3(x0, ye, z1)
	var R0: Vector3
	var R1: Vector3
	if x1 - x0 >= z1 - z0:
		var h := (z1 - z0) * 0.5
		R0 = Vector3(minf(x0 + h, cx), yr, cz)
		R1 = Vector3(maxf(x1 - h, cx), yr, cz)
	else:
		var h := (x1 - x0) * 0.5
		R0 = Vector3(cx, yr, minf(z0 + h, cz))
		R1 = Vector3(cx, yr, maxf(z1 - h, cz))
	var ridge := R0.distance_to(R1) > 0.01
	var faces := []
	if x1 - x0 >= z1 - z0:
		faces = [[D, C, R1, R0], [B, A, R0, R1], [A, D, R0], [C, B, R1]]
	else:
		faces = [[D, C, R1], [B, A, R0], [A, D, R1, R0], [C, B, R0, R1]]
	for f: Array in faces:
		var pts := f.duplicate()
		if not ridge and pts.size() == 4:
			pts = [pts[0], pts[1], pts[2]]
		_sheet(st, pts, th, col)
	var ld := _s(k, "lead")
	for e: Array in [[A, R0], [D, R0 if x1 - x0 >= z1 - z0 else R1], [B, R1 if x1 - x0 >= z1 - z0 else R0], [C, R1]]:
		_shut_tube(ld, [(e[0] as Vector3) + Vector3.UP * 0.02, (e[1] as Vector3) + Vector3.UP * 0.02], 0.03, Color(0.38, 0.39, 0.4), 5)
	if ridge:
		_shut_tube(ld, [R0 + Vector3.UP * 0.02, R1 + Vector3.UP * 0.02], 0.035, Color(0.38, 0.39, 0.4), 5)


# A post-and-rail fence from a to b, posts about every 1.6 m.
static func _fence(k: Dictionary, a: Vector3, b: Vector3, h: float, seed: float) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 1.6)))
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_beam(k, p, p + Vector3.UP * h, 0.12, 0.12, side, OAK, seed + i)
	for y: float in [h * 0.42, h * 0.82]:
		_beam(k, a + Vector3.UP * y + side * 0.08 - d * 0.1, b + Vector3.UP * y + side * 0.08 + d * 0.1, 0.11, 0.05, side, Color(0.42, 0.33, 0.23), seed + y * 9.0)


# A trestle table: a top of three boards on two A-legs.
static func _trestle(k: Dictionary, c: Vector3, len: float, wide: float, h: float, yaw: float, seed: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in 3:
		var z := (i - 1) * wide / 3.0
		_beam(k, c + b * Vector3(-len * 0.5, h - 0.02, z), c + b * Vector3(len * 0.5, h - 0.02, z), wide / 3.0 - 0.01, 0.04, Vector3.UP, Color(0.5, 0.39, 0.27), seed + i)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := c + b * Vector3(sx * (len * 0.5 - 0.15), h - 0.04, sz * 0.06)
			var foot := c + b * Vector3(sx * (len * 0.5 - 0.15), 0.0, sz * (wide * 0.5 - 0.05))
			_beam(k, foot, top, 0.07, 0.05, b.x, OAK, seed + sx * 3.0 + sz)
		_beam(k, c + b * Vector3(sx * (len * 0.5 - 0.15), h * 0.45, -wide * 0.32), c + b * Vector3(sx * (len * 0.5 - 0.15), h * 0.45, wide * 0.32), 0.06, 0.04, b.x, OAK, seed + sx)


# A ladder from foot to top: two rails, rungs every 30 cm.
static func _ladder(k: Dictionary, foot: Vector3, top: Vector3, wide: float, side: Vector3, seed: float) -> void:
	var pl := _s(k, "planks")
	for s: float in [-1.0, 1.0]:
		_beam(k, foot + side * s * wide * 0.5, top + side * s * wide * 0.5, 0.08, 0.05, side.cross(top - foot).normalized(), Color(0.5, 0.4, 0.28), seed + s)
	var ln := foot.distance_to(top)
	var n := int(ln / 0.3)
	for i in range(1, n):
		var p := foot.lerp(top, float(i) / n)
		_rod(pl, p - side * wide * 0.5, p + side * wide * 0.5, 0.022, Color(0.52, 0.42, 0.3, 0.8), 6, false)


# ================================================================ the market
# A merchant's shop: a framed and plastered hall on a rubble footing, its shop front under a striped canvas awning, a
# boarded roof terrace with a pavilion (hipped slate roof, a table), a ladder up the side that climbs (a "ladder"
# marker, ladders.gd) through a gap in the parapet; produce in crates on trestles in front, a rain tun and a
# post-and-rail fence on the left, a shingled stall on the right. (Dec 13, Ted: no loose wares, sacks or empty crates:
# "Equivalent props will always be manually placed".)
static func _market(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var X0 := -3.0
		var X1 := 3.0
		var Z0 := -3.9
		var Z1 := 0.45
		var FY := 0.35
		var G := 2.95
		var W := X1 - X0
		var D := Z1 - Z0
		var wash := Color(0.9, 0.88, 0.82)
		_prism(st, [Vector2(X0 - 0.05, Z0 - 0.05), Vector2(X1 + 0.05, Z0 - 0.05), Vector2(X1 + 0.05, Z1 + 0.05), Vector2(X0 - 0.05, Z1 + 0.05)], 0.0, FY, Color(0.55, 0.53, 0.5, RUBBLE), false)
		var shop := [1.45, 4.85, 0.75, 2.15, 0, "dark"]
		_framed(k, _side(Vector3(X0, FY, Z1), Vector3.RIGHT), W, G, [[0.4, 1.2, 0.0, 2.1, 0, "door"], shop], wash, 0.25, 0.5, 81)
		_framed(k, _side(Vector3(X1, FY, Z0), Vector3.LEFT), W, G, [[1.0, 1.7, 1.0, 1.8, 0, "glass"], [W - 1.7, W - 1.0, 1.0, 1.8, 0, "glass"]], wash, 0.35, 0.5, 82)
		_framed(k, _side(Vector3(X1, FY, Z1), Vector3.FORWARD), D, G, [[1.6, 2.4, 0.0, 2.05, 0, "door"]], wash, 0.3, 0.5, 83)
		_framed(k, _side(Vector3(X0, FY, Z0), Vector3.BACK), D, G, [[2.6, 3.3, 1.0, 1.8, 0, "glass"]], wash, 0.35, 0.5, 84)
		# the counter under the shop window (bare: the map's props go on it)
		var cy := FY + 0.75
		_beam(k, Vector3(X0 + 1.4, cy, Z1 + 0.15), Vector3(X0 + 4.9, cy, Z1 + 0.15), 0.42, 0.06, Vector3.UP, Color(0.5, 0.39, 0.27), 85.0)
		for x: float in [X0 + 1.6, X0 + 4.7]:
			_beam(k, Vector3(x, cy - 0.03, Z1 + 0.3), Vector3(x, cy - 0.35, Z1 + 0.02), 0.06, 0.06, Vector3.RIGHT, OAK_D, x)
		# the terrace: a boarded floor, a boarded parapet with a rail
		var UY := FY + G
		var pl := _s(k, "planks")
		_prism(pl, [Vector2(X0 - 0.04, Z0 - 0.04), Vector2(X1 + 0.04, Z0 - 0.04), Vector2(X1 + 0.04, Z1 + 0.04), Vector2(X0 - 0.04, Z1 + 0.04)], UY, UY + 0.14, Color(0.42, 0.32, 0.22, 0.8))
		var PY := UY + 0.14
		var pt := 0.07
		var LZ := -1.0   # (where the ladder comes up: a 1 m gap in the left parapet and its rail)
		var walls := [[Vector2(X0 - 0.04, Z0 - 0.04), Vector2(X1 + 0.04, Z0 - 0.04 + pt)], [Vector2(X0 - 0.04, Z1 + 0.04 - pt), Vector2(X1 + 0.04, Z1 + 0.04)],
				[Vector2(X0 - 0.04, Z0 - 0.04 + pt), Vector2(X0 - 0.04 + pt, LZ - 0.5)], [Vector2(X0 - 0.04, LZ + 0.5), Vector2(X0 - 0.04 + pt, Z1 + 0.04 - pt)],
				[Vector2(X1 + 0.04 - pt, Z0 - 0.04 + pt), Vector2(X1 + 0.04, Z1 + 0.04 - pt)]]
		for w: Array in walls:
			var a: Vector2 = w[0]
			var b: Vector2 = w[1]
			_prism(pl, [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], PY, PY + 0.36, Color(0.45, 0.34, 0.24, 0.8), false)
		for w: Array in [[Vector3(X0 - 0.06, PY + 0.4, Z0 - 0.02), Vector3(X1 + 0.06, PY + 0.4, Z0 - 0.02)], [Vector3(X0 - 0.06, PY + 0.4, Z1 + 0.02), Vector3(X1 + 0.06, PY + 0.4, Z1 + 0.02)], [Vector3(X0 - 0.02, PY + 0.4, Z0 + 0.04), Vector3(X0 - 0.02, PY + 0.4, LZ - 0.5)], [Vector3(X0 - 0.02, PY + 0.4, LZ + 0.5), Vector3(X0 - 0.02, PY + 0.4, Z1 - 0.04)], [Vector3(X1 + 0.02, PY + 0.4, Z0 + 0.04), Vector3(X1 + 0.02, PY + 0.4, Z1 - 0.04)]]:
			_beam(k, w[0], w[1], 0.12, 0.08, Vector3.UP, OAK_D, (w[0] as Vector3).x + (w[1] as Vector3).z)
		# the pavilion
		var QX0 := -0.6
		var QX1 := 2.6
		var QZ0 := Z0 - 0.05
		var QZ1 := Z1
		var EY := 4.92
		for px: float in [QX0 + 0.2, (QX0 + QX1) * 0.5, QX1 - 0.2]:
			for pz: float in [QZ0 + 0.22, QZ1 - 0.22]:
				_beam(k, Vector3(px, PY, pz), Vector3(px, EY - 0.05, pz), 0.14, 0.14, Vector3.BACK, OAK, px * 5.0 + pz)
		for pz: float in [(QZ0 + QZ1) * 0.5]:
			for px: float in [QX0 + 0.2, QX1 - 0.2]:
				_beam(k, Vector3(px, PY, pz), Vector3(px, EY - 0.05, pz), 0.14, 0.14, Vector3.RIGHT, OAK, px * 5.0 + pz)
		for e: Array in [[Vector3(QX0 + 0.1, EY - 0.12, QZ0 + 0.22), Vector3(QX1 - 0.1, EY - 0.12, QZ0 + 0.22), Vector3.BACK], [Vector3(QX0 + 0.1, EY - 0.12, QZ1 - 0.22), Vector3(QX1 - 0.1, EY - 0.12, QZ1 - 0.22), Vector3.BACK], [Vector3(QX0 + 0.2, EY - 0.12, QZ0 + 0.12), Vector3(QX0 + 0.2, EY - 0.12, QZ1 - 0.12), Vector3.RIGHT], [Vector3(QX1 - 0.2, EY - 0.12, QZ0 + 0.12), Vector3(QX1 - 0.2, EY - 0.12, QZ1 - 0.12), Vector3.RIGHT]]:
			_beam(k, e[0], e[1], 0.16, 0.14, e[2], OAK_D, (e[0] as Vector3).z)
		_hip(k, "slate", QX0, QX1, QZ0, QZ1 + 0.05, EY, 5.86, 0.08, Color(0.32, 0.38, 0.47))
		_trestle(k, Vector3((QX0 + QX1) * 0.5, PY, (QZ0 + QZ1) * 0.5), 1.9, 0.8, 0.75, PI * 0.5, 87.0)
		for sx: float in [-1.0, 1.0]:
			var bx := (QX0 + QX1) * 0.5 + sx * 0.75
			_beam(k, Vector3(bx, PY + 0.44, (QZ0 + QZ1) * 0.5 - 0.9), Vector3(bx, PY + 0.44, (QZ0 + QZ1) * 0.5 + 0.9), 0.28, 0.05, Vector3.UP, Color(0.5, 0.39, 0.27), 88.0 + sx)
			for e: float in [-0.75, 0.75]:
				_beam(k, Vector3(bx, PY, (QZ0 + QZ1) * 0.5 + e), Vector3(bx, PY + 0.42, (QZ0 + QZ1) * 0.5 + e), 0.06, 0.2, Vector3.BACK, OAK, e + sx)
		# the awning: blue and cream stripes, sagging a little between the wall and a pole-borne rail, a scalloped valance
		var cv := _s(k, "canvas")
		var AY0 := 3.18
		var AY1 := 2.62
		var AZ1 := 2.22
		var NS := 12
		for i in NS:
			var xa := lerpf(X0 - 0.05, X1 + 0.05, float(i) / NS)
			var xb := lerpf(X0 - 0.05, X1 + 0.05, float(i + 1) / NS)
			var col := Color(0.2, 0.33, 0.55) if i % 2 == 0 else Color(0.86, 0.83, 0.74)
			var prev := []
			for q in 5:
				var t := q / 4.0
				var y := lerpf(AY0, AY1, t) - sin(t * PI) * 0.08
				var z := lerpf(Z1 + 0.04, AZ1, t)
				var row := [Vector3(xa, y, z), Vector3(xb, y, z)]
				if not prev.is_empty():
					P.grp(cv)
					CP._quad(cv, prev[0], prev[1], row[1], row[0], col, Vector3(0, 1, 0.3))
				prev = row
			var val := [Vector3(xa, AY1, AZ1 + 0.01), Vector3(xb, AY1, AZ1 + 0.01)]
			for q in 7:
				var a := PI * q / 6.0
				val.insert(1, Vector3(xb - (xb - xa) * (0.5 + 0.5 * cos(a)), AY1 - 0.22 - sin(a) * 0.08, AZ1 + 0.01))
			_poly(cv, val, col.darkened(0.05), Vector3.BACK)
		P.grp0(cv)
		_rod(pl, Vector3(X0 - 0.05, AY1 + 0.02, AZ1 - 0.02), Vector3(X1 + 0.05, AY1 + 0.02, AZ1 - 0.02), 0.04, Color(0.5, 0.4, 0.28, 0.8), 8)
		for sx: float in [-1.0, 1.0]:
			_rod(pl, Vector3(sx * 2.85, 0.0, AZ1 - 0.04), Vector3(sx * 2.85, AY1 + 0.08, AZ1 - 0.04), 0.055, Color(0.5, 0.4, 0.28, 0.8), 8)
			_rod(_s(k, "iron"), Vector3(sx * 2.85, AY1 + 0.02, AZ1 - 0.04), Vector3(sx * 2.85, AY0 - 0.1, Z1 + 0.04), 0.016, IRON, 5)
		# produce in front, in crates on trestles
		var fills := ["apple", "pear", "cabbage", "carrot", "beet", "onion"]
		var fi := 0
		for e: Array in [[-1.95, 3.38, 0.1], [0.05, 3.48, -0.04], [2.05, 3.33, -0.12]]:
			var c := Vector3(e[0], 0, e[1])
			_trestle(k, c, 1.6, 0.85, 0.5, e[2], 95.0 + float(e[0]))
			for s: float in [-1.0, 1.0]:
				var b := Basis(Vector3.UP, e[2])
				_crate(k, c + b * Vector3(s * 0.38, 0.5, 0), Vector3(0.7, 0.26, 0.7), e[2], 96.0 + float(e[0]) + s, fills[fi % fills.size()], rng)
				fi += 1
		# the left: a rain tun, a fence, the ladder up to the terrace
		_cask(k, Vector3(-4.15, 0.95, 1.8), Vector3.UP, 1.9, 0.9, 0.8, 36, Color(0.47, 0.35, 0.24), 97.0, [0.08, 0.3, 0.7, 0.92])
		_fence(k, Vector3(-5.3, 0, -3.15), Vector3(-5.3, 0, 3.5), 1.4, 98.0)
		# (Dec 13, Ted: "the ladder on the side of the building looks functional, but is not": it climbs now. Its foot as
		# before, its rails resting on the terrace's edge, its top through the parapet's gap; marker() as ladders.gd's.)
		_ladder(k, LADDER_FOOT, LADDER_TOP, 0.48, Vector3.BACK, 99.0)
		# the stall on the right: four posts, a hipped shingle roof, a bare counter (the map's props go on it)
		var SX0 := 3.1
		var SX1 := 5.3
		var SZ0 := -3.05
		var SZ1 := 0.35
		for px: float in [SX0 + 0.15, SX1 - 0.15]:
			for pz: float in [SZ0 + 0.15, SZ1 - 0.15]:
				_beam(k, Vector3(px, 0, pz), Vector3(px, 2.25, pz), 0.13, 0.13, Vector3.BACK, OAK, px + pz)
		for pz: float in [SZ0 + 0.15, SZ1 - 0.15]:
			_beam(k, Vector3(SX0, 2.18, pz), Vector3(SX1, 2.18, pz), 0.14, 0.12, Vector3.BACK, OAK_D, pz)
		for px: float in [SX0 + 0.15, SX1 - 0.15]:
			_beam(k, Vector3(px, 2.06, SZ0), Vector3(px, 2.06, SZ1), 0.14, 0.12, Vector3.RIGHT, OAK_D, px)
		_hip(k, "shakes", SX0 - 0.1, SX1 + 0.1, SZ0 - 0.1, SZ1 + 0.1, 2.25, 3.1, 0.06, Color(0.52, 0.5, 0.46))
		_trestle(k, Vector3((SX0 + SX1) * 0.5 - 0.2, 0, (SZ0 + SZ1) * 0.5), 2.6, 0.7, 0.85, PI * 0.5, 100.0)
		# bins stacked in front of it
		_crate(k, Vector3(3.8, 0, 1.6), Vector3(1.0, 0.62, 0.9), 0.1, 101.0)
		_crate(k, Vector3(3.8, 0.62, 1.6), Vector3(0.9, 0.55, 0.8), -0.05, 102.0, "potato", rng)
		_crate(k, Vector3(4.85, 0, 2.0), Vector3(0.75, 0.5, 0.7), 0.4, 103.0, "green_apple", rng))
	_ladder_marker(root, id)


const LADDER_FOOT := Vector3(-3.75, 0.0, -1.0)   # (the market's ladder: the line of its rungs; the terrace is at 3.44)
const LADDER_TOP := Vector3(-2.95, 3.94, -1.0)


# The market's ladder climbs: a Marker3D in group "ladder" (what ladders.gd's marker() makes for a ladder piece) along
# its rungs, the climber's side out to -x, stepping off onto the terrace behind its top. It takes the meshes' fitted
# transform, so it stays on the rungs (RM._stand moves it with them).
static func _ladder_marker(root: Node3D, id: String) -> void:
	var fit := Transform3D.IDENTITY
	for c in root.get_children():
		if c is MeshInstance3D:
			fit = (c as MeshInstance3D).transform
			break
	var turn := Basis(Vector3.UP, -PI * 0.5)   # (the marker's +z, its climbing side, to the building's -x)
	var m := Marker3D.new()
	m.name = "Ladder"
	m.transform = fit * Transform3D(turn, Vector3.ZERO)
	m.set_meta("ladder", {"base": turn.inverse() * LADDER_FOOT, "top": turn.inverse() * LADDER_TOP, "half_w": 0.24, "stand": 0.07,
			"two": false, "exits": [0.3, 0.55, 0.85, 1.2]})
	m.add_to_group("ladder")
	root.add_child(m)


# A sword lying in the plane facing `out`: from hilt end a to point b; iron blade, gilt guard and pommel, a leather grip.
static func _sword(k: Dictionary, a: Vector3, b: Vector3, out: Vector3, scale := 1.0) -> void:
	var d := (b - a).normalized()
	var ln := a.distance_to(b)
	var side := out.cross(d).normalized()
	var grip := 0.22 * scale
	var gp := a + d * grip
	P.hbox(_s(k, "iron"), gp + d * (ln - grip) * 0.5, Vector3(0.075 * scale, ln - grip, 0.018 * scale), Color(0.6, 0.62, 0.64), Basis(side, d, out))
	P.hbox(_s(k, "gold"), gp, Vector3(0.36 * scale, 0.05 * scale, 0.05 * scale), Color(0.75, 0.6, 0.3), Basis(side, d, out))
	P.hbox(_s(k, "paint"), a + d * grip * 0.5, Vector3(0.045 * scale, grip, 0.045 * scale), Color(0.3, 0.2, 0.13), Basis(side, d, out))
	P.blob(_s(k, "gold"), a - d * 0.04 * scale, Vector3(0.05, 0.05, 0.05) * scale, Color(0.75, 0.6, 0.3), 0.0, 0.0, Color(-1, 0, 0), 5)


# ================================================================ the barracks
# A small fortified barracks: four square ashlar towers, corbelled battlements and steep slate pyramid roofs on each,
# a pyramid roof over the hall they stand round, curtain walls between them, a round-arched gate in a projecting porch
# with a painted shield and crossed swords above, banners on the front towers, a rack of swords by the door.
static func _barracks(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var grey := Color(0.6, 0.6, 0.58, ASHLAR)
		var dr := Color(0.63, 0.63, 0.61, DRESSED)
		var TH := 1.62
		var TX := 2.52
		var TZB := -2.9
		var TZF := 2.3
		var TOP := 7.6
		for tc: Vector2 in [Vector2(-TX, TZB), Vector2(TX, TZB), Vector2(-TX, TZF), Vector2(TX, TZF)]:
			var front := tc.y > 0.0
			var right := tc.x > 0.0
			var hi := [TH - 0.3, TH + 0.3, 4.65, 5.72, 1, "glass", true]
			var slit := [TH - 0.07, TH + 0.07, 2.0, 3.35, 0, "dark"]
			var holes := {}
			# sides: 0 +z, 1 -x, 2 -z, 3 +x; the outward ones get windows
			for sdi: int in [0 if front else 2, 3 if right else 1]:
				holes[sdi] = [hi] if (sdi == 0) else [slit, hi]
			_drum(k, "stone", tc, TH * sqrt(2.0), 4, 0.0, TOP, PI * 0.25, grey, holes, 0.3, false, false, 200 + int(tc.x + tc.y))
			var sq := func(h: float) -> Array: return [Vector2(tc.x - h, tc.y - h), Vector2(tc.x + h, tc.y - h), Vector2(tc.x + h, tc.y + h), Vector2(tc.x - h, tc.y + h)]
			_prism(st, sq.call(TH + 0.12), 0.0, 0.9, dr.darkened(0.08), false)
			_prism(st, sq.call(TH + 0.06), 0.9, 1.0, dr.darkened(0.04), false)
			# the corbelled band half way up
			_prism(st, sq.call(TH + 0.13), 4.3, 4.5, dr)
			for side in 4:
				var ang := PI * 0.5 * side
				var outw := Vector3(sin(ang), 0, cos(ang))
				var al := Vector3(cos(ang), 0, -sin(ang))
				for j in 6:
					var t := (j - 2.5) * 0.6
					P.hbox(st, Vector3(tc.x, 4.21, tc.y) + outw * (TH + 0.06) + al * t, Vector3(0.18, 0.18, 0.14), dr.darkened(rng.randf_range(0.0, 0.08)), Basis(al, Vector3.UP, outw))
			_battlement(k, tc, TH * sqrt(2.0), 4, PI * 0.25, TOP, 0.32, 0.5, 0.45, 3, grey, 0.15, 3)
			_spire(k, "slate", tc, (TH - 0.12) * sqrt(2.0), 4, TOP + 0.48, 9.78, PI * 0.25, Color(0.3, 0.35, 0.44), 0.08, 0.07)
			P.lathe(_s(k, "lead"), [[0.0, 9.55, Color(0.4, 0.41, 0.42)], [0.09, 9.6], [0.07, 9.74], [0.0, 9.84]], Vector3(tc.x, 0, tc.y), 10)
		# the hall's roof and the curtain walls between the towers
		_hip(k, "slate", -3.95, 3.95, -4.38, 3.82, 5.85, 8.6, 0.1, Color(0.3, 0.35, 0.44))
		var CH := 6.1
		var curt := [[Vector3(TX - TH, 0, -4.45), Vector3.LEFT, 2.0 * (TX - TH), [[0.6, 1.2, 3.2, 4.5, 1, "glass"]]], [Vector3(4.07, 0, TZF - TH), Vector3.FORWARD, TZF - TZB - 2.0 * TH, [[0.68, 1.24, 3.0, 4.3, 1, "glass"]]], [Vector3(-4.07, 0, TZB + TH), Vector3.BACK, TZF - TZB - 2.0 * TH, [[0.68, 1.24, 3.0, 4.3, 1, "glass"]]]]
		for c: Array in curt:
			_face(st, c[0], c[1], Vector3.UP, [Vector2(0, 0), Vector2(c[2], 0), Vector2(c[2], CH), Vector2(0, CH)], c[3], 0.3, grey)
			for h: Array in c[3]:
				_fill(k, c[0], c[1], Vector3.UP, h, 0.3, "glass", 7)
				_sill(st, c[0], c[1], Vector3.UP, h, dr)
		var fo := Vector3(-(TX - TH), 0, 3.88)
		_face(st, fo + Vector3.UP * 3.15, Vector3.RIGHT, Vector3.UP, [Vector2(0, 0), Vector2(2.0 * (TX - TH), 0), Vector2(2.0 * (TX - TH), CH - 3.15), Vector2(0, CH - 3.15)], [], 0.3, grey)
		for e: Array in [[Vector3(-4.12, CH, TZB + TH - 0.05), Vector3(-4.0, CH + 0.14, TZF - TH + 0.05)], [Vector3(4.0, CH, TZB + TH - 0.05), Vector3(4.12, CH + 0.14, TZF - TH + 0.05)], [Vector3(-(TX - TH) - 0.05, CH, 3.82), Vector3(TX - TH + 0.05, CH + 0.14, 3.94)], [Vector3(-(TX - TH) - 0.05, CH, -4.51), Vector3(TX - TH + 0.05, CH + 0.14, -4.39)]]:
			var a: Vector3 = e[0]
			var b: Vector3 = e[1]
			_prism(st, [Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(b.x, b.z), Vector2(a.x, b.z)], a.y, b.y, dr)
		# the walls' tops behind the coping, down into the roof (Dec 14: the walls are one face each, and over the roof
		# you looked in behind them, between the coping and the slates)
		for e: Array in [[-(TX - TH) - 0.005, TX - TH + 0.005, -4.39, -4.15], [-(TX - TH) - 0.005, TX - TH + 0.005, 3.58, 3.82], [3.77, 4.0, TZB + TH - 0.005, TZF - TH + 0.005], [-4.0, -3.77, TZB + TH - 0.005, TZF - TH + 0.005]]:
			_prism(st, [Vector2(e[0], e[2]), Vector2(e[1], e[2]), Vector2(e[1], e[3]), Vector2(e[0], e[3])], 5.6, CH, grey)
		# the gate porch: a round arch 60 cm deep, the doors at its back
		var PZ := 4.45
		var PW := 1.05
		var PH := 3.1
		var gate := [PW - 0.68, PW + 0.68, 0.0, 2.6, 1, "door"]
		_face(st, Vector3(-PW, 0, PZ), Vector3.RIGHT, Vector3.UP, [Vector2(0, 0), Vector2(PW * 2.0, 0), Vector2(PW * 2.0, PH), Vector2(0, PH)], [gate], PZ - 3.85, grey)
		_fill(k, Vector3(-PW, 0, PZ), Vector3.RIGHT, Vector3.UP, gate, PZ - 3.85, "door", 9)
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(sx * PW, 0, PZ if sx > 0.0 else TZF + TH)
			var b := Vector3(sx * PW, 0, TZF + TH if sx > 0.0 else PZ)
			_face(st, a, (b - a).normalized(), Vector3.UP, [Vector2(0, 0), Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), PH), Vector2(0, PH)], [], 0.1, grey)
		_prism(st, [Vector2(-PW - 0.07, TZF + TH - 0.02), Vector2(PW + 0.07, TZF + TH - 0.02), Vector2(PW + 0.07, PZ + 0.07), Vector2(-PW - 0.07, PZ + 0.07)], PH, PH + 0.16, dr)
		# voussoirs round the arch, a keystone
		var ol := _outline(gate)
		for i in range(2, ol.size() - 1):
			var a: Vector2 = ol[i]
			var b: Vector2 = ol[i + 1]
			var m := (a + b) * 0.5
			var nrm := (m - Vector2(PW, 2.6 - 0.68)).normalized()
			var p := Vector3(-PW + m.x + nrm.x * 0.13, m.y + nrm.y * 0.13, PZ + 0.03)
			var tt := Vector3(b.x - a.x, b.y - a.y, 0)
			P.hbox(st, p, Vector3(tt.length() - 0.015, 0.26 + (0.08 if i == 8 else 0.0), 0.06), dr.darkened(rng.randf_range(0.0, 0.1)), Basis(tt.normalized(), Vector3(nrm.x, nrm.y, 0), Vector3.BACK))
		P.hbox(st, Vector3(0, 0.1, PZ + 0.14), Vector3(PW * 2.0 + 0.1, 0.2, 0.28), dr.darkened(0.1))
		# the shield and crossed swords over the gate
		var sc := Vector3(0, 4.3, 3.97)
		var shp := [Vector2(-0.55, 0.55), Vector2(0.55, 0.55), Vector2(0.55, 0.05), Vector2(0.5, -0.25), Vector2(0.36, -0.46), Vector2(0.18, -0.6), Vector2(0.0, -0.68), Vector2(-0.18, -0.6), Vector2(-0.36, -0.46), Vector2(-0.5, -0.25), Vector2(-0.55, 0.05)]
		_sheet(_s(k, "paint"), shp.map(func(p: Vector2) -> Vector3: return sc + Vector3(p.x, p.y, 0.06)), 0.06, Color(0.2, 0.3, 0.52), Vector3.BACK, Color(0.45, 0.33, 0.22))
		var rim := shp.map(func(p: Vector2) -> Vector3: return sc + Vector3(p.x, p.y, 0.065))
		rim.append(rim[0])
		P.tube(_s(k, "iron"), rim, 0.022, Color(0.5, 0.5, 0.48), 5)
		_sword(k, sc + Vector3(-0.62, -0.72, 0.1), sc + Vector3(0.66, 0.72, 0.1), Vector3.BACK, 1.3)
		_sword(k, sc + Vector3(0.62, -0.72, 0.12), sc + Vector3(-0.66, 0.72, 0.12), Vector3.BACK, 1.3)
		# banners on the front towers
		var cv := _s(k, "canvas")
		for sx: float in [-1.0, 1.0]:
			var bx := sx * TX
			var bz := TZF + TH + 0.05
			_rod(_s(k, "iron"), Vector3(bx - 0.5, 4.02, bz), Vector3(bx + 0.5, 4.02, bz), 0.018, IRON, 6)
			for e: float in [-0.5, 0.5]:
				_rod(_s(k, "iron"), Vector3(bx + e, 4.02, bz), Vector3(bx + e, 4.02, TZF + TH - 0.02), 0.014, IRON, 5)
			_poly(cv, [Vector3(bx - 0.44, 3.98, bz), Vector3(bx + 0.44, 3.98, bz), Vector3(bx + 0.44, 1.95, bz), Vector3(bx, 1.45, bz), Vector3(bx - 0.44, 1.95, bz)], Color(0.18, 0.28, 0.52), Vector3.BACK)
			_poly(cv, [Vector3(bx - 0.44, 3.7, bz + 0.004), Vector3(bx + 0.44, 3.7, bz + 0.004), Vector3(bx + 0.44, 3.6, bz + 0.004), Vector3(bx - 0.44, 3.6, bz + 0.004)], Color(0.86, 0.8, 0.6), Vector3.BACK)
			_poly(cv, [Vector3(bx, 3.3, bz + 0.004), Vector3(bx + 0.26, 2.8, bz + 0.004), Vector3(bx, 2.3, bz + 0.004), Vector3(bx - 0.26, 2.8, bz + 0.004)], Color(0.86, 0.8, 0.6), Vector3.BACK)
		P.grp0(cv)
		# a sword rack by the gate
		var RZ := 4.32
		for x: float in [-2.45, -1.35]:
			_beam(k, Vector3(x, 0, RZ), Vector3(x, 1.25, RZ), 0.09, 0.09, Vector3.BACK, OAK, x)
		_beam(k, Vector3(-2.52, 1.12, RZ), Vector3(-1.28, 1.12, RZ), 0.08, 0.06, Vector3.BACK, OAK_D, 3.0)
		_beam(k, Vector3(-2.52, 0.1, RZ + 0.12), Vector3(-1.28, 0.1, RZ + 0.12), 0.12, 0.05, Vector3.UP, OAK_D, 4.0)
		for i in 3:
			var x := -2.2 + i * 0.36
			_sword(k, Vector3(x + 0.06, 1.32, RZ - 0.03), Vector3(x - 0.02, 0.14, RZ + 0.14), Vector3.BACK, 0.9))


# ================================================================ the blacksmith
# A smithy: a small framed workshop (slate roof, ridge along x) built against a beehive forge of coursed stone, its
# chimney stack square then round; the forge mouth under a stone hood with the fire in it; in the yard an anvil on an
# elm stump with a hammer and tongs, great bellows, a coal bunker, a stone quench trough, a weapon rack at the side.
static func _blacksmith(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var dr := Color(0.6, 0.58, 0.55, DRESSED)
		var fs := Color(0.58, 0.56, 0.52, ASHLAR)
		# ---- the workshop
		var X0 := -3.72
		var X1 := -0.42
		var Z0 := -3.62
		var Z1 := 1.0
		var FY := 0.3
		var WH := 2.2
		var W := X1 - X0
		var D := Z1 - Z0
		_prism(st, [Vector2(X0 - 0.05, Z0 - 0.05), Vector2(X1 + 0.05, Z0 - 0.05), Vector2(X1 + 0.05, Z1 + 0.05), Vector2(X0 - 0.05, Z1 + 0.05)], 0.0, FY, Color(0.54, 0.52, 0.48, RUBBLE), false)
		_framed(k, _side(Vector3(X0, FY, Z1), Vector3.RIGHT), W, WH, [[W * 0.5 - 0.48, W * 0.5 + 0.48, 0.0, 2.0, 1, "door"]], LIME, 0.35, 0.5, 111, true, PLATE_DROP)
		_framed(k, _side(Vector3(X1, FY, Z0), Vector3.LEFT), W, WH, [[1.3, 2.0, 0.85, 1.6, 0, "glass"]], LIME, 0.4, 0.5, 112, true, PLATE_DROP)
		_framed(k, _side(Vector3(X0, FY, Z0), Vector3.BACK), D, WH, [[D * 0.5 - 0.4, D * 0.5 + 0.4, 0.8, 1.6, 0, "glass"]], LIME, 0.4, 0.5, 113)
		_framed(k, _side(Vector3(X1, FY, Z1), Vector3.FORWARD), D, WH, [], LIME, 0.45, 0.5, 114)
		_sill(st, Vector3(X0, FY, Z0), Vector3.BACK, Vector3.UP, [D * 0.5 - 0.4, D * 0.5 + 0.4, 0.8, 1.6], dr)
		var YW := FY + WH
		var YR := 3.82
		var ZC := (Z0 + Z1) * 0.5
		var HALF := D * 0.5 + 0.1
		var YE := YR - (YR - YW) / (D * 0.5) * HALF
		_gable(k, _side(Vector3(X0, YW, Z0), Vector3.BACK), D, YR - YW - 0.12, LIME, 0.4, 115, Vector2(0.5, 0.45))
		_gable(k, _side(Vector3(X1, YW, Z1), Vector3.FORWARD), D, YR - YW - 0.12, LIME, 0.45, 116)
		_gable_roof(k, "slate", true, X0 - 0.08, X1 + 0.02, ZC, HALF, YE, YR, 0.09, SLATE, true, 117)
		# ---- the forge: a round base and a dome (Dec 13, Ted: "weird random full bricks kinda just sticking out all
		# over the place": they were putlog stones, the stubs scaffolding once stood on; at this size they only read as
		# mistakes, so they're gone and the dome is smooth coursed ashlar)
		var FC := Vector3(1.72, 0, -1.12)
		var RB := 2.12
		var prof := [[RB, 0.0], [RB, 1.25], [RB - 0.12, 1.3], [RB - 0.16, 1.32]]
		for i in range(1, 10):
			var t := deg_to_rad(80.0) * i / 9.0
			prof.append([(RB - 0.16) * cos(t), 1.32 + 2.15 * sin(t)])
		_lathe_uv(k, FC, prof, 40, Color(0.58, 0.56, 0.52, ASHLAR))
		_lathe_uv(k, FC, [[RB + 0.04, 0.0], [RB + 0.04, 0.3], [RB - 0.01, 0.34]], 40, dr.darkened(0.05))
		# the stack: square to above the dome, then round with a cap; soot inside
		var SC := Vector2(1.45, -1.32)
		var sh := 0.6
		_drum(k, "stone", SC, sh * sqrt(2.0), 4, 2.9, 4.25, PI * 0.25, fs, {}, 0.2, true)
		_prism(st, [Vector2(SC.x - sh - 0.08, SC.y - sh - 0.08), Vector2(SC.x + sh + 0.08, SC.y - sh - 0.08), Vector2(SC.x + sh + 0.08, SC.y + sh + 0.08), Vector2(SC.x - sh - 0.08, SC.y + sh + 0.08)], 4.18, 4.32, dr)
		var sc3 := Vector3(SC.x, 0, SC.y)
		_lathe_uv(k, sc3, [[0.44, 4.32], [0.42, 5.62], [0.53, 5.66], [0.53, 5.9], [0.33, 5.9]], 24, fs)
		_lathe_uv(k, sc3, [[0.33, 5.3], [0.33, 5.9]], 20, Color(0.15, 0.14, 0.13, RUBBLE), true)
		_poly(st, _ngon(SC, 0.33, 20).map(func(p: Vector2) -> Vector3: return Vector3(p.x, 5.3, p.y)), Color(0.06, 0.05, 0.05), Vector3.UP)
		# the forge mouth: a stone hood standing out at the front, an arched opening, the fire
		var MX0 := FC.x - 0.8
		var MX1 := FC.x + 0.8
		var MZ := FC.z + RB + 0.55
		var MH := 2.3
		var mouth := [0.38, 1.22, 0.78, 1.72, 1, "dark"]
		_face(st, Vector3(MX0, 0, MZ), Vector3.RIGHT, Vector3.UP, [Vector2(0, 0), Vector2(1.6, 0), Vector2(1.6, MH), Vector2(0.8, MH + 0.45), Vector2(0, MH)], [mouth], 0.48, fs)
		_fill(k, Vector3(MX0, 0, MZ), Vector3.RIGHT, Vector3.UP, mouth, 0.48, "dark")
		for sx: float in [-1.0, 1.0]:
			var x := MX1 if sx > 0.0 else MX0
			var a := Vector3(x, 0, MZ if sx > 0.0 else MZ - 0.95)
			var b := Vector3(x, 0, MZ - 0.95 if sx > 0.0 else MZ)
			_face(st, a, (b - a).normalized(), Vector3.UP, [Vector2(0, 0), Vector2(0.95, 0), Vector2(0.95, MH), Vector2(0, MH)], [], 0.1, fs)
		for sx: float in [-1.0, 1.0]:
			_sheet(st, [Vector3(FC.x, MH + 0.45, MZ + 0.04), Vector3(FC.x + sx * 0.84, MH - 0.02, MZ + 0.04), Vector3(FC.x + sx * 0.84, MH - 0.02, MZ - 0.95), Vector3(FC.x, MH + 0.45, MZ - 0.95)], 0.08, dr, Vector3(sx * 0.5, 1, 0))
		_sill(st, Vector3(MX0, 0, MZ), Vector3.RIGHT, Vector3.UP, mouth, dr, 0.14, 0.12)
		# the fire (Dec 13, Ted: "just orange blobs"): a bed of real coal on the hearth, embers in its cracks
		Smithy.coal_bed(k, Vector3(FC.x, 0.78, MZ - 0.25), 0.39, 0.2, 0.1, rng)
		# ---- the yard: the anvil on its stump
		var AC := Vector3(-0.15, 0, 3.3)
		var pl := _s(k, "planks")
		P.lathe(pl, [[0.0, 0.0, Color(0.36, 0.28, 0.2, 0.2)], [0.36, 0.0], [0.34, 0.08], [0.3, 0.5], [0.3, 0.56], [0.0, 0.56, Color(0.6, 0.48, 0.34, 0.8)]], AC, 16)
		var ir := _s(k, "iron")
		var ic := Color(0.16, 0.16, 0.17)
		var ay := 0.56
		P.hbox(ir, AC + Vector3(0, ay + 0.08, 0), Vector3(0.38, 0.16, 0.3), ic)
		P.hbox(ir, AC + Vector3(0, ay + 0.24, 0), Vector3(0.22, 0.16, 0.16), ic)
		P.hbox(ir, AC + Vector3(0.02, ay + 0.39, 0), Vector3(0.62, 0.14, 0.22), ic.lightened(0.15))
		P.into(ir, Transform3D(Basis(Vector3.BACK, -PI * 0.5), AC + Vector3(0.33, ay + 0.4, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, ic], [0.1, 0.0], [0.08, 0.12], [0.04, 0.26], [0.0, 0.34]], Vector3.ZERO, 10))   # (its root shut: it is wider than the face it comes out of, Dec 14)
		# the smith's sledge, laid down on the face (Dec 20, Ted: "move the sledge hammer so it actually would stay on the
		# anvil": its head hung in the air off the heel). The whole head is on the face, near the heel; the handle runs
		# along it and its end rests there too: so the hammer tips by what the head's half height is over the handle's.
		var hw := 0.035
		var hr := 0.014
		var hl := 0.44
		var tip := atan((hw - hr) / (hl - hw))
		var hb := Basis(Vector3.UP, -0.14) * Basis(Vector3.BACK, -tip)
		var ho := AC + Vector3(-0.2, ay + 0.46 + hw * (cos(tip) + sin(tip)), 0.012)
		_rod(pl, ho + hb * Vector3(-0.047, 0, 0), ho + hb * Vector3(hl, 0, 0), hr, Color(0.55, 0.42, 0.3, 0.8), 10)
		P.hbox(ir, ho, Vector3(0.07, 0.07, 0.09), ic.lightened(0.04), hb)
		for s: float in [-1.0, 1.0]:   # (the two striking faces, a little proud, worn bright)
			P.hbox(ir, ho + hb * Vector3(0, 0, s * 0.0615), Vector3(0.06, 0.06, 0.033), ic.lightened(0.1), hb)
		# the tongs, leaning on the face's edge, their two bars crossing at the rivet
		for s: float in [-1.0, 1.0]:
			_rod(ir, AC + Vector3(0.4 + s * 0.04, 0.0, 0.316 + s * 0.004), AC + Vector3(0.25 - s * 0.018, ay + 0.47, 0.122 + s * 0.004), 0.012, ic, 6)   # (their feet where the old pair stood: the whole smithy is fitted to its box, and this is its front)
		var tq := AC + Vector3(0.4, 0.0, 0.316).lerp(Vector3(0.25, ay + 0.47, 0.122), 0.69)
		var tn := Vector3(0, 0.194, ay + 0.47).normalized()
		_rod(ir, tq - tn * 0.017, tq + tn * 0.017, 0.014, ic.lightened(0.1), 8)
		# (Dec 13, Ted's notes: the old tub, bar-iron "boards", loose coal, flat bellows and the rack in front of the door
		# are gone.) Great bellows on the forge's right, their pipe into the hearth beside the mouth; a coal bunker in
		# front of them; a stone quench trough between the forge and the anvil; the weapon rack off to the yard's side.
		Smithy.bellows(k, Vector3(MX1 + 0.1, 0.64, MZ + 0.2), Vector3(MX1 - 0.18, 0.69, MZ - 0.02), rng)
		var cb := Vector3(3.3, 0.0, 2.85)
		for e: Array in [[Vector3(cb.x + 0.46, 0.0, cb.z), Vector3(0.1, 0.42, 0.82)], [Vector3(cb.x, 0.0, cb.z - 0.41), Vector3(0.82, 0.38, 0.1)], [Vector3(cb.x, 0.0, cb.z + 0.41), Vector3(0.82, 0.38, 0.1)]]:
			var s3: Vector3 = e[1]
			P.hbox(st, (e[0] as Vector3) + Vector3(0, s3.y * 0.5, 0), s3 + (Vector3(0, 0, 0.004) if s3.x > 0.5 else Vector3.ZERO), dr.darkened(0.08 if s3.x > 0.5 else 0.03))
		Smithy.coal_heap(k, cb + Vector3(-0.06, 0.0, 0.0), 0.74, 0.7, 0.3, rng)
		Smithy.trough(k, Vector3(1.05, 0.0, 2.95), 1.15, 0.5, 0.56)
		Smithy.rack(k, Vector3(-3.3, 0.0, 2.55), rng))


# An archery target: a straw boss with a painted face (white, black, blue, red, gold), its face toward nrm, arrows in it.
static func _target(k: Dictionary, c: Vector3, nrm: Vector3, r: float, rng: RandomNumberGenerator, arrows := 3) -> void:
	var y := nrm.normalized()
	var x := Vector3.UP.cross(y).normalized() if absf(y.y) < 0.95 else Vector3.RIGHT
	var z := x.cross(y)
	var th := r * 0.22
	P.into(_s(k, "paint"), Transform3D(Basis(x, y, z), c), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -th, Color(0.68, 0.58, 0.38)], [r * 0.97, -th], [r, -th * 0.5], [r, th * 0.6], [r * 0.97, th, Color(0.9, 0.88, 0.82)], [r * 0.78, th, Color(0.12, 0.12, 0.13)], [r * 0.6, th, Color(0.2, 0.38, 0.68)], [r * 0.42, th, Color(0.75, 0.15, 0.12)], [r * 0.22, th, Color(0.9, 0.72, 0.2)], [0.0, th]], Vector3.ZERO, 24))
	for i in arrows:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.1, 0.6) * r
		var p := c + (x * cos(a) + z * sin(a)) * d + y * th
		var dir := (y + x * rng.randf_range(-0.15, 0.15) + z * rng.randf_range(-0.1, 0.1)).normalized()
		_rod(_s(k, "planks"), p - dir * 0.05, p + dir * 0.55, 0.008, Color(0.6, 0.5, 0.36, 0.8), 4, false)
		var side := dir.cross(Vector3.UP).normalized()
		var cv := _s(k, "canvas")
		for s: float in [-1.0, 1.0]:
			var f := p + dir * 0.42
			P.grp(cv)
			CP._tri(cv, f, f + dir * 0.12, f + dir * 0.13 + side * s * 0.035, Color(0.85, 0.82, 0.75), Vector3.UP)
	P.grp0(_s(k, "canvas"))


# A longbow hung or leaning: a bent stave from a to b bowing toward `belly`, a string.
static func _bow(k: Dictionary, a: Vector3, b: Vector3, belly: Vector3, depth: float) -> void:
	var pts := []
	for i in 9:
		var t := i / 8.0
		pts.append(a.lerp(b, t) + belly * sin(t * PI) * depth)
	var radii := []   # (tapering shut at both nocks: open ends showed the inside, Dec 14)
	for i in 9:
		radii.append(0.016 * minf(1.0, minf(i, 8 - i) * 0.6))
	CP._tube(_s(k, "planks"), pts, radii, Color(0.55, 0.4, 0.25, 0.8), 6)
	_rod(_s(k, "rope"), a, b, 0.003, Color(0.85, 0.82, 0.72), 3, false)


# ================================================================ the archery range
# The bowmen's hall: an octagonal stone tower with a corbelled band, a jettied, framed and plastered top stage, a
# bell-cast octagonal slate roof and a target hung on its front; a two-storey framed hall beside it; in the yard
# targets on easels by the butts (a few boulders), a bow rack and a basket of arrows.
static func _archery(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var grey := Color(0.6, 0.59, 0.56, ASHLAR)
		var dr := Color(0.63, 0.62, 0.59, DRESSED)
		var TC := Vector2(2.0, -1.62)
		var A0 := PI / 8.0
		var R := 2.6                    # the shaft (to its corners)
		var fw := 2.0 * R * sin(PI / 8.0)
		var door := [fw * 0.5 - 0.5, fw * 0.5 + 0.5, 0.0, 2.15, 1, "door"]
		var slit := [fw * 0.5 - 0.17, fw * 0.5 + 0.17, 2.9, 4.1, 1, "glass", true]
		_drum(k, "stone", TC, R, 8, 0.0, 5.6, A0, grey, {1: [door], 0: [slit], 2: [slit], 6: [slit], 7: [slit]}, 0.32, false, false, 131)
		_drum(k, "stone", TC, R + 0.14, 8, 0.0, 0.65, A0, dr.darkened(0.08), {}, 0.2, true)
		var c3 := Vector3(TC.x, 0, TC.y)
		# the corbelled band
		_drum(k, "stone", TC, R + 0.18, 8, 5.62, 6.28, A0, Color(0.55, 0.54, 0.52, ASHLAR), {}, 0.2, false, true)
		_drum(k, "stone", TC, R + 0.24, 8, 6.28, 6.38, A0, dr, {}, 0.2, true, true)
		var cs := _ngon(TC, R, 8, A0)
		for i in 8:
			var p0: Vector2 = cs[i]
			var p1: Vector2 = cs[(i + 1) % 8]
			var mid := (p0 + p1) * 0.5
			var outw := Vector3(mid.x - TC.x, 0, mid.y - TC.y).normalized()
			var al := Vector3(p1.x - p0.x, 0, p1.y - p0.y).normalized()
			for j in 3:
				var t := (j - 1) * fw * 0.32
				var base := Vector3(mid.x, 5.62, mid.y) + al * t
				for s in 2:
					P.hbox(st, base + outw * (0.06 + s * 0.06) - Vector3.UP * (0.09 + (1 - s) * 0.14), Vector3(0.2, 0.14, 0.12 + s * 0.12), dr.darkened(rng.randf_range(0.0, 0.1)), Basis(al, Vector3.UP, outw))
		# the jettied top stage: a boarded floor, eight framed and plastered faces with windows, posts at the corners
		var RU := 2.86
		var UY := 6.38
		var UH := 2.05
		_prism(_s(k, "planks"), _ngon(TC, RU + 0.04, 8, A0), UY, UY + 0.1, Color(0.42, 0.32, 0.22, 0.8))
		var cu := _ngon(TC, RU, 8, A0)
		var uw := 2.0 * RU * sin(PI / 8.0)
		for i in 8:
			var p0: Vector2 = cu[(i + 1) % 8]
			var p1: Vector2 = cu[i]
			var o := Vector3(p0.x, UY + 0.1, p0.y)
			var u := Vector3(p1.x - p0.x, 0, p1.y - p0.y).normalized()
			var holes := [] if i == 1 else [[uw * 0.5 - 0.32, uw * 0.5 + 0.32, 0.6, 1.5, 1, "glass"]]
			_framed(k, [o, u, Vector3.UP, u.cross(Vector3.UP).normalized()], uw, UH, holes, LIME, 0.25, 0.5, 140 + i, false)
		_spire(k, "slate", TC, RU + 0.12, 8, UY + 0.1 + UH, 10.62, A0, Color(0.3, 0.35, 0.45), 0.28, 0.1)
		P.lathe(_s(k, "lead"), [[0.0, 10.4, Color(0.4, 0.41, 0.42)], [0.12, 10.45], [0.1, 10.6], [0.05, 10.7], [0.0, 10.75]], c3, 12)
		# the target on the front, on two brackets
		var front_z := TC.y + RU * cos(PI / 8.0)
		var tg := Vector3(TC.x, UY + 1.05, front_z + 0.18)
		_target(k, tg, Vector3.BACK, 0.72, rng, 3)
		for sx: float in [-1.0, 1.0]:
			_beam(k, Vector3(TC.x + sx * 0.45, UY + 0.55, front_z + 0.02), Vector3(TC.x + sx * 0.45, UY + 0.55, front_z + 0.12), 0.08, 0.08, Vector3.RIGHT, OAK_D, sx)
		# ---- the hall
		var X0 := -4.95
		var X1 := TC.x - R * cos(PI / 8.0) + 0.05
		var Z0 := -3.62
		var Z1 := 1.1
		var FY := 0.3
		var G1 := 2.1
		var G2 := 1.85
		var W := X1 - X0
		var D := Z1 - Z0
		_prism(st, [Vector2(X0 - 0.05, Z0 - 0.05), Vector2(X1, Z0 - 0.05), Vector2(X1, Z1 + 0.05), Vector2(X0 - 0.05, Z1 + 0.05)], 0.0, FY, Color(0.55, 0.53, 0.5, RUBBLE), false)
		_framed(k, _side(Vector3(X0, FY, Z1), Vector3.RIGHT), W, G1, [[0.7, 1.4, 0.8, 1.6, 1, "glass"], [W - 1.9, W - 1.2, 0.8, 1.6, 1, "glass"], [W - 0.95, W - 0.2, 0.0, 1.95, 0, "door"]], LIME, 0.25, 0.5, 151)
		_framed(k, _side(Vector3(X1, FY, Z0), Vector3.LEFT), W, G1, [[1.4, 2.1, 0.8, 1.6, 1, "glass"]], LIME, 0.35, 0.5, 152)
		_framed(k, _side(Vector3(X0, FY, Z0), Vector3.BACK), D, G1, [[1.2, 1.9, 0.8, 1.6, 1, "glass"], [D - 1.9, D - 1.2, 0.8, 1.6, 1, "glass"]], LIME, 0.3, 0.5, 153)
		_framed(k, _side(Vector3(X1, FY, Z1), Vector3.FORWARD), D, G1, [], LIME, 0.35, 0.5, 150)
		var Y2 := FY + G1
		_beam(k, Vector3(X0 - 0.06, Y2 + 0.06, Z1 + 0.06), Vector3(X1, Y2 + 0.06, Z1 + 0.06), 0.18, 0.12, Vector3.BACK, OAK_D, 154.0)
		_beam(k, Vector3(X0 - 0.06, Y2 + 0.06, Z0 - 0.06), Vector3(X1, Y2 + 0.06, Z0 - 0.06), 0.18, 0.12, Vector3.FORWARD, OAK_D, 155.0)
		_beam(k, Vector3(X0 - 0.06, Y2 + 0.06, Z0 - 0.06), Vector3(X0 - 0.06, Y2 + 0.06, Z1 + 0.06), 0.18, 0.12, Vector3.LEFT, OAK_D, 156.0)
		# (and on the tower's side: Ted, Dec 14: beside the tower, between the floors, you looked in through a 15 cm slot)
		_beam(k, Vector3(X1 + 0.06, Y2 + 0.06, Z0 - 0.12), Vector3(X1 + 0.06, Y2 + 0.06, Z1 + 0.12), 0.18, 0.12, Vector3.RIGHT, OAK_D, 147.0)
		_framed(k, _side(Vector3(X0, Y2 + 0.15, Z1), Vector3.RIGHT), W, G2, [[W * 0.5 - 0.35, W * 0.5 + 0.35, 0.55, 1.35, 0, "glass"]], Color(0.9, 0.88, 0.8), 0.2, 0.5, 157, true, PLATE_DROP)
		_framed(k, _side(Vector3(X1, Y2 + 0.15, Z0), Vector3.LEFT), W, G2, [], Color(0.9, 0.88, 0.8), 0.3, 0.5, 158, true, PLATE_DROP)
		_framed(k, _side(Vector3(X0, Y2 + 0.15, Z0), Vector3.BACK), D, G2, [[D * 0.5 - 0.35, D * 0.5 + 0.35, 0.55, 1.35, 0, "glass"]], Color(0.9, 0.88, 0.8), 0.25, 0.5, 159)
		_framed(k, _side(Vector3(X1, Y2 + 0.15, Z1), Vector3.FORWARD), D, G2, [], Color(0.9, 0.88, 0.8), 0.3, 0.5, 149)
		var YW := Y2 + 0.15 + G2
		var YR := 6.08
		var ZC := (Z0 + Z1) * 0.5
		var HALF := D * 0.5 + 0.14
		var YE := YR - (YR - YW) / (D * 0.5) * HALF
		_gable(k, _side(Vector3(X0, YW, Z0), Vector3.BACK), D, YR - YW - 0.12, LIME, 0.3, 160, Vector2(0.5, 0.55))
		_gable(k, _side(Vector3(X1, YW, Z1), Vector3.FORWARD), D, YR - YW - 0.12, LIME, 0.3, 148)
		_gable_roof(k, "slate", true, X0 - 0.07, X1 - 0.1, ZC, HALF, YE, YR, 0.1, Color(0.3, 0.35, 0.45), true, 161)   # (at X0 - 0.06 its end was in the top plate's face)
		# (Dec 20, Ted: as a hatchet his sister "fell through the little roof piece": the roof stops square at the
		# tower's flat face, but the tower is eight-sided, so either side of that face a wedge opened between the
		# roof's end and the tower's slanting faces, under the jetty, and a thin disguise slid off the roof into it.
		# The roof carries on into the slanting faces there, in the roof's own planes.)
		var roof_y := func(z: float) -> float: return YE + (YR - YE) * (HALF - absf(z - ZC)) / (HALF - 0.01)
		var face_x := TC.x - R * cos(PI / 8.0)   # (the flat face; the slanting ones run back from its ends at 45 degrees)
		var face_half := fw * 0.5
		for s: float in [1.0, -1.0]:
			var z0: float = TC.y + s * (face_half - 0.07)            # (from just inside the flat face's end...)
			var z1: float = (ZC + s * HALF) if s < 0.0 else (TC.y + R * cos(PI / 8.0) - 0.02)   # (...to the eave, or the tower's side)
			var into := func(z: float) -> float: return face_x + maxf(absf(z - TC.y) - face_half, 0.0) + 0.16   # (into the wall)
			var pts := [Vector3(X1 - 0.1, roof_y.call(z0), z0), Vector3(into.call(z0), roof_y.call(z0), z0),
					Vector3(into.call(z1), roof_y.call(z1), z1), Vector3(X1 - 0.1, roof_y.call(z1), z1)]
			_sheet(_s(k, "slate"), pts, 0.1, Color(0.3, 0.35, 0.45).darkened(0.03 if s > 0.0 else 0.0))
		# ---- the yard: boulders, targets on easels, a bow rack and a basket of arrows
		for e: Array in [[-4.35, 1.95, 0.58], [-4.3, 3.45, 0.62], [-3.45, 2.8, 0.42]]:
			P.blob(st, Vector3(e[0], 0.0, e[1]), Vector3(e[2] * 1.1, e[2] * 0.85, e[2]), Color(0.55, 0.54, 0.5, 0.0).darkened(rng.randf_range(0.0, 0.1)), 0.18, rng.randf() * 6.0, Color(-1, 0, 0), 7)
		for e: Array in [[-3.2, 1.8, 0.4], [-3.4, 4.15, 0.2]]:
			var base := Vector3(e[0], 0, e[1])
			var yaw: float = e[2]
			var b := Basis(Vector3.UP, yaw)
			var face := b * Vector3(1, 0, 0)
			var nrm := (b * Vector3(0.96, 0.27, 0)).normalized()
			var cc := base + Vector3.UP * 1.05
			_target(k, cc, nrm, 0.55, rng, 2)
			for s: float in [-1.0, 1.0]:
				_beam(k, base + b * Vector3(0.1, 0, s * 0.42), cc + b * Vector3(-0.08, 0.35, s * 0.18), 0.06, 0.05, face, OAK, s + yaw)
			_beam(k, base + b * Vector3(-0.55, 0, 0), cc + b * Vector3(-0.14, 0.2, 0), 0.06, 0.05, b * Vector3(0, 0, 1), OAK, 9.0 + yaw)
			_beam(k, cc + b * Vector3(-0.02, -0.5, -0.45), cc + b * Vector3(-0.02, -0.5, 0.45), 0.06, 0.05, nrm, OAK_D, 3.0 + yaw)
		var RX0 := -1.45
		var RZ := 1.6
		for x: float in [RX0, RX0 + 1.0]:
			_beam(k, Vector3(x, 0, RZ), Vector3(x, 1.5, RZ), 0.08, 0.08, Vector3.BACK, OAK, x)
			_beam(k, Vector3(x, 0.02, RZ - 0.2), Vector3(x, 0.02, RZ + 0.2), 0.1, 0.06, Vector3.UP, OAK_D, x + 1.0)   # (wider than the post: their sides were one plane)
		_beam(k, Vector3(RX0 - 0.06, 1.42, RZ), Vector3(RX0 + 1.06, 1.42, RZ), 0.07, 0.06, Vector3.BACK, OAK_D, 171.0)
		for i in 3:
			var x := RX0 + 0.22 + i * 0.28
			_bow(k, Vector3(x, 1.46, RZ - 0.04), Vector3(x + 0.05, 0.05, RZ + 0.3), Vector3(0, 0.25, -1).normalized(), 0.16)
		var bk := Vector3(0.2, 0, 1.55)
		P.lathe(_s(k, "rope"), [[0.0, 0.0, Color(0.62, 0.5, 0.32)], [0.2, 0.0], [0.24, 0.3], [0.26, 0.55], [0.23, 0.55], [0.21, 0.32], [0.17, 0.06], [0.0, 0.06]], bk, 14)
		for i in 9:
			var a := TAU * i / 9.0
			var p := bk + Vector3(cos(a) * 0.12, 0.08, sin(a) * 0.12)
			var tip := p + Vector3(cos(a) * 0.12, 0.85, sin(a) * 0.12)
			_rod(_s(k, "planks"), p, tip, 0.008, Color(0.6, 0.5, 0.36, 0.8), 4, false)
			var sd := Vector3(-sin(a), 0, cos(a))
			P.grp(_s(k, "canvas"))
			CP._tri(_s(k, "canvas"), tip - Vector3.UP * 0.16, tip, tip - Vector3.UP * 0.02 + sd * 0.035, Color(0.82, 0.78, 0.7), Vector3(cos(a), 0, sin(a)))
		P.grp0(_s(k, "canvas")))


# One face of a regular n-gon drum as _drum lays it out: [origin (bottom left seen from outside), along, out, width].
static func _ngon_face(c: Vector2, r: float, n: int, a0: float, i: int, y: float) -> Array:
	var cs := _ngon(c, r, n, a0)
	var p0: Vector2 = cs[(i + 1) % n]
	var p1: Vector2 = cs[i]
	var u := Vector3(p1.x - p0.x, 0, p1.y - p0.y)
	var w := u.length()
	u /= w
	return [Vector3(p0.x, y, p0.y), u, u.cross(Vector3.UP).normalized(), w]


# A castle tower: a hexagonal drum on a battered plinth, windows, battlements on corbels, a roof if asked.
static func _ctower(k: Dictionary, c: Vector2, r: float, y0: float, y1: float, holes: Dictionary, col: Color, merl: float, roof_top: float, roof_col: Color, seed: int, plinth := true) -> void:
	var dr := Color(col.r, col.g, col.b, DRESSED)
	_drum(k, "stone", c, r, 6, y0, y1, 0.0, col, holes, 0.26, true, false, seed)
	if plinth:
		_drum(k, "stone", c, r + 0.16, 6, y0, y0 + 0.75, 0.0, dr.darkened(0.08), {}, 0.2, true)
		_drum(k, "stone", c, r + 0.08, 6, y0 + 0.75, y0 + 0.85, 0.0, dr.darkened(0.04), {}, 0.2, true)
	_battlement(k, c, r, 6, 0.0, y1, 0.3, merl, merl, 2, col, 0.14, 2)
	if roof_top > 0.0:
		_spire(k, "slate", c, r - 0.08, 6, y1 + merl * 0.75, roof_top, 0.0, roof_col, 0.1, 0.07)


# ================================================================ the castle
# A tall keep among towers: a hexagonal ashlar keep with a wider, windowed top stage on corbels, battlements and a
# slate cone with a pennant; a gatehouse tower in front (the gate in its face) with a stage set back on it and a door
# out onto it from the keep; a stepped tower behind; four turrets round them, two tall and two short, coned and
# flagged; blue banners down the faces.
static func _castle(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary, rng: RandomNumberGenerator) -> void:
		var st := _s(k, "stone")
		var grey := Color(0.6, 0.6, 0.57, ASHLAR)
		var dr := Color(0.63, 0.63, 0.6, DRESSED)
		var blue := Color(0.27, 0.35, 0.5)
		var win := func(w: float, y: float, h := 1.0, ww := 0.42) -> Array: return [w * 0.5 - ww * 0.5, w * 0.5 + ww * 0.5, y, y + h, 1, "glass", true]
		var slit := func(w: float, y: float) -> Array: return [w * 0.5 - 0.08, w * 0.5 + 0.08, y, y + 0.9, 0, "dark"]
		# the keep
		var TC := Vector2(-0.15, -0.1)
		var TR := 3.0
		var tw := TR
		var kh := {}
		for i in 6:
			var l := []
			if i != 1:
				l.append(win.call(tw, 2.6, 1.1, 0.5))
				l.append(win.call(tw, 6.4, 1.1, 0.5))
			l.append(win.call(tw, 9.8, 1.2, 0.5))
			l.append(win.call(tw, 14.2, 1.2, 0.5) if i != 1 else [tw * 0.5 - 0.5, tw * 0.5 + 0.5, 11.45, 13.4, 1, "door"])
			kh[i] = l
		_drum(k, "stone", TC, TR, 6, 0.0, 16.7, 0.0, grey, kh, 0.3, false, false, 300)
		_drum(k, "stone", TC, TR + 0.16, 6, 0.0, 0.8, 0.0, dr.darkened(0.08), {}, 0.2, true)
		# string courses
		for y: float in [5.2, 9.0, 13.6]:
			_drum(k, "stone", TC, TR + 0.07, 6, y, y + 0.14, 0.0, dr, {}, 0.1, true, true)
		# the corbelled top stage
		for i in 6:
			var f := _ngon_face(TC, TR, 6, 0.0, i, 16.7)
			for j in 5:
				var t := (j + 0.5) / 5.0
				var p: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * (float(f[3]) * t)
				for s in 3:
					P.hbox(st, p + (f[2] as Vector3) * (0.06 + s * 0.08) - Vector3.UP * (0.08 + (2 - s) * 0.16), Vector3(0.24, 0.16, 0.12 + s * 0.16), dr.darkened(rng.randf_range(0.0, 0.1)), Basis(f[1], Vector3.UP, f[2]))
		var UR := TR + 0.32
		var uh := {}
		for i in 6:
			uh[i] = [win.call(UR, 0.55, 0.95, 0.46)]
		_drum(k, "stone", TC, UR, 6, 16.7, 18.55, 0.0, grey, uh, 0.26, false, true, 301)
		_battlement(k, TC, UR, 6, 0.0, 18.55, 0.3, 0.38, 0.38, 3, grey, 0.0, 0)
		_spire(k, "slate", TC, UR - 0.32, 6, 19.0, 23.2, 0.0, blue, 0.12, 0.08)
		_finial(k, Vector3(TC.x, 23.2, TC.y), 0.66, "pennant", Color(0.18, 0.28, 0.52))
		# the gatehouse and the stage on it
		var FC := Vector2(-0.15, 4.55)
		var fr := 2.5
		var fh := {1: [[fr * 0.5 - 0.72, fr * 0.5 + 0.72, 0.0, 2.7, 1, "door"]], 0: [slit.call(fr, 2.2)], 2: [slit.call(fr, 2.2)]}
		_ctower(k, FC, fr, 0.0, 5.0, fh, grey, 0.26, 0.0, blue, 310)
		var F2 := Vector2(-0.15, 4.3)
		_ctower(k, F2, 2.0, 5.0, 11.3, {1: [win.call(2.0, 2.4, 1.1)], 0: [win.call(2.0, 2.4, 1.0, 0.36)], 2: [win.call(2.0, 2.4, 1.0, 0.36)]}, grey, 0.4, 0.0, blue, 311, false)
		# the stepped tower behind
		var BC := Vector2(-0.15, -4.55)
		_ctower(k, BC, 2.6, 0.0, 8.3, {4: [slit.call(2.6, 2.4), win.call(2.6, 5.4)], 3: [win.call(2.6, 5.4)], 5: [win.call(2.6, 5.4)]}, grey, 0.35, 0.0, blue, 312)
		_ctower(k, BC + Vector2(0, -0.15), 1.9, 8.3, 13.6, {4: [win.call(1.9, 1.9, 1.0, 0.38)], 3: [slit.call(1.9, 2.1)], 5: [slit.call(1.9, 2.1)]}, grey, 0.4, 0.0, blue, 313, false)
		# the four turrets
		var TT := [[Vector2(-4.05, -2.75), 6.4, 10.45, [3, 4]], [Vector2(4.05, 1.65), 6.4, 10.45, [0, 1]], [Vector2(-4.05, 1.65), 8.8, 12.85, [2, 3]], [Vector2(4.05, -2.75), 8.8, 12.85, [0, 5]]]
		for t: Array in TT:
			var hs := {}
			for i: int in t[3]:
				hs[i] = [slit.call(1.75, 2.0), win.call(1.75, float(t[1]) - 2.3, 1.0, 0.36)]
			_ctower(k, t[0], 1.75, 0.0, t[1], hs, grey, 0.4, t[2], blue, 320 + int(t[1]))
			_finial(k, Vector3((t[0] as Vector2).x, float(t[2]), (t[0] as Vector2).y), 0.5, "pennant", Color(0.18, 0.28, 0.52))
		# banners down the faces
		var cv := _s(k, "canvas")
		var ban := [[TC, TR, 0, 12.6, 2.4], [TC, TR, 2, 12.6, 2.4], [FC, fr, 0, 4.4, 1.9], [FC, fr, 2, 4.4, 1.9], [Vector2(-4.05, 1.65), 1.75, 2, 7.6, 1.8], [Vector2(4.05, -2.75), 1.75, 0, 7.6, 1.8]]
		for b: Array in ban:
			var f := _ngon_face(b[0], b[1], 6, 0.0, b[2], 0.0)
			var o: Vector3 = f[0]
			var u: Vector3 = f[1]
			var out: Vector3 = f[2]
			var mid := o + u * float(f[3]) * 0.5 + out * 0.05
			var top: float = b[3]
			var ln: float = b[4]
			var hw := 0.38
			_rod(_s(k, "iron"), mid + Vector3.UP * (top + 0.05) - u * (hw + 0.08), mid + Vector3.UP * (top + 0.05) + u * (hw + 0.08), 0.018, IRON, 6)
			_poly(cv, [mid + Vector3.UP * top - u * hw, mid + Vector3.UP * top + u * hw, mid + Vector3.UP * (top - ln) + u * hw, mid + Vector3.UP * (top - ln - 0.4), mid + Vector3.UP * (top - ln) - u * hw], Color(0.18, 0.28, 0.52), out)
			_poly(cv, [mid + Vector3.UP * (top - 0.5) + out * 0.004, mid + Vector3.UP * (top - 0.5 - 0.3) + u * 0.2 + out * 0.004, mid + Vector3.UP * (top - 0.5 - 0.6) + out * 0.004, mid + Vector3.UP * (top - 0.5 - 0.3) - u * 0.2 + out * 0.004], Color(0.86, 0.78, 0.5), out)
		P.grp0(cv))
