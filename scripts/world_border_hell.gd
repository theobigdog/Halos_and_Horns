# Hellish world-border pieces (Ted, Dec 15: "Will you please add a few more border options - 2-3 for 'heavenly' borders
# and 2-3 for 'hellish' borders"; the hedges interest him most). Three ground kinds (GroundBlock.HELL_BORDERS), built
# exactly as world_border.gd's are: read its header for why they are stretchable edgings, how runs, ends and corners
# work, the 6 m card chunks that fade with distance and the budget. Its helpers are reused (_cards, _shoot_on, _inner)
# and its leaf cards (Flora.shoot). The +z side (before the piece is turned) faces the map.
#
#   hedge_tall_thorn  "Tall hedge, hellish briar" (6 x 2.6 x 1.0): a bramble hedge still clipped roughly to a hedge's
#       loaf, square-cut ends like the other tall hedges. A dark body under blackened-crimson leaf sprays; thorny
#       canes weave in and out of the leaves (both ends of each buried in the body), arch out of it in loops, and
#       stand out of it as whips with leaves and berries on them; old thorny stems come up out of the ground at its
#       foot; clusters of ember-red berries (on stalks out of the body, or hanging off the canes) glow a little; charred
#       hell-leaves lie at its foot. Canes, berries and leaves are 6 m chunks that fade out past DETAIL_END.
#   border_obsidian   "Border: obsidian and lava crags" (12 x 8 x 4): a ridge of basalt (big flat broken facets, cracks,
#       gas holes, ash on what faces up) with blades and spires of obsidian jutting out of its face and top (flat glassy
#       facets, ripple rings round the point each face broke from, faint flow bands), a cluster or two of basalt
#       columns at its foot, obsidian and basalt scree. Lava glows in the cracks where it runs hot (UV.x on the rock:
#       the foot, veins, round the clefts), runs down a cleft or two and pools at the foot, crusted at the edges. The
#       top is lower and jagged in the middle and eases back to the plain height near each end, as the cliff's does.
#       The rock stands 0.6 m back from the front of its box, so pools and scree lie inside it.
#   border_bones      "Border: iron spikes and bones" (6 x 3.4 x 0.8): a wrought-iron fence on a bank of brimstone rubble
#       charred at its foot: square pickets (every fourth twisted) with spear points, plain spikes, a snapped one or a
#       slit where one is gone, the tips bent a little this way and that; three rails, a ring between every two pickets
#       in the frieze; heavy posts every ~2 m with a three-pronged finial, forged scroll stays down to the bank front
#       and back, scroll brackets under the top rail. At each end a half pier of rough brimstone blocks the piece's
#       full thickness (two pieces end to end make one square pier; turned at a corner, the two halves close the
#       corner), a skull or an iron finial on it. Here and there a skull on a spike (the iron through its crown, the
#       bone cracked round it: the Den's skulls, den_skull.gd), a chain sagging between posts, a rib cage propped
#       against the bars, long bones jammed through them or lying on the bank. All of it seeded, as the palisade is.
#
# Materials: one shader (SHADER) for everything that isn't a leaf card or the Den's bone: a vertex colour's alpha says
# what it is (BASALT, OBSIDIAN, LAVA...; world_border.gd's rule), its colour is as seen and turned to linear once at the
# end. MultiMesh instance colours keep alpha 1 (Godot multiplies them into the vertex colour, alpha too). Lava and
# berries glow by EMISSION, at most ~0.75 linear (under the 0.95 glow threshold: they read in daylight without
# blooming); the lava's crust drifts slowly by TIME. No particles, no lights, no instance uniforms. Hashes are the
# fract-of-products kind (never the sin hash: map_fx v0.9.3). The Den's skulls and bones bring the Den's materials.
extends RefCounted

const WB = preload("res://scripts/world_border.gd")
const Flora = preload("res://scripts/flora.gd")
const StoneGlsl = preload("res://scripts/stone_glsl.gd")

const KINDS := ["hedge_tall_thorn", "border_obsidian", "border_bones"]

# What a surface is made of: a vertex colour's alpha = (mode + 0.5) / 16
const BASALT := 0     # rough volcanic rock; UV.x how hot it runs (lava alight in its cracks)
const OBSIDIAN := 1   # volcanic glass; UV = metres across the face from the point it broke from
const LAVA := 2       # UV.x 1 the heart of a pool or fall, 0 its crusted edge
const IRON := 3       # wrought iron
const RUBBLE := 4     # brimstone rubble, charred at the foot
const BLOCK := 5      # rough-hewn blocks in courses
const BERRY := 6      # an ember berry (its own space)
const CANE := 7       # a bramble cane; UV = round 0..1, metres along
const THORN := 8      # UV.y 0 at its root, 1 at its point

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
global uniform float snow_cover;
uniform float bump = 1.0;
varying vec3 wp;
varying vec3 wn;
varying flat vec3 fn;   // the face's own normal (the pattern's across-the-face coordinate comes from it)
varying vec3 lp;        // the mesh's own space (a berry's drupes)
varying float ly;       // height over the piece's foot
varying flat float bmode;   // flat, and +0.5 (world_border.gd: a smooth 6.9999 truncated to the mode below)

float bh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float bn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(bh(i), bh(i + vec2(1.0, 0.0)), f.x), mix(bh(i + vec2(0.0, 1.0)), bh(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * bn(p); p = p * 2.03 + 17.1; a *= 0.5; }
	return s / 0.9375;
}
float bh3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float bn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(bh3(i), bh3(i + vec3(1, 0, 0)), f.x), mix(bh3(i + vec3(0, 1, 0)), bh3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(bh3(i + vec3(0, 0, 1)), bh3(i + vec3(1, 0, 1)), f.x), mix(bh3(i + vec3(0, 1, 1)), bh3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm3(vec3 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 3; i++) { s += a * bn3(p); p = p * 2.03 + 17.1; a *= 0.5; }
	return s / 0.875;
}
""" + StoneGlsl.LIB + """
// How far (metres) p is from the nearest crack: stone_glsl's straight, kinked cell borders, most of them left out.
// (st_crack's own search, returning the distance, so one search gives the crack and the warm rock beside it.)
float hl_crack(vec2 p, float scale, float keep) {
	p *= scale;
	p += 0.05 * (abs(fract(p.yx * 3.1 + 0.2) - 0.5) - 0.25) + 0.022 * (abs(fract(p.yx * 8.7) - 0.5) - 0.25);
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 mr = vec2(0.0);
	vec2 mg = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + 0.12 + 0.76 * st_h2(n + g) - f;
			float d = dot(r, r);
			if (d < md) { md = d; mr = r; mg = g; }
		}
	}
	float best = 8.0;
	vec2 me = st_h2(n + mg + 7.7);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + 0.12 + 0.76 * st_h2(n + g) - f;
			vec2 dr = r - mr;
			if (dot(dr, dr) > 0.00001) {
				vec2 he = st_h2(n + g + 7.7);
				if (fract((me.x + he.x) * 3.7) < keep) {
					float d = dot(0.5 * (mr + r), normalize(dr));
					float along = abs(dot(0.5 * (mr + r), vec2(-dr.y, dr.x)) / length(dr));
					best = min(best, max(d, 0.0) + max(0.0, along - 0.55) * 0.12);
				}
			}
		}
	}
	return best / scale;
}
// lava as seen at heat t (0 a dull red, 1 orange-yellow), and the light it gives (linear; at most 0.75, under the
// game's 0.95 glow threshold)
vec3 lava_seen(float t) {
	vec3 a = mix(vec3(0.5, 0.05, 0.02), vec3(0.95, 0.28, 0.04), smoothstep(0.0, 0.55, t));
	return mix(a, vec3(1.0, 0.62, 0.2), smoothstep(0.55, 1.0, t));
}
vec3 lava_light(float t) { return pow(lava_seen(t), vec3(2.2)) * (0.3 + 0.45 * clamp(t, 0.0, 1.0)); }
// a crack drawn `w` wide (metres), widened to a pixel and a half far off so it never shimmers (its light kept the same)
float hl_line(float d, float w, float px) {
	float ww = max(w, px * 1.5);
	return (1.0 - smoothstep(ww * 0.35, ww, d)) * (w / ww);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	fn = wn;
	lp = VERTEX;
	ly = wp.y - MODEL_MATRIX[3].y;
	bmode = floor(COLOR.a * 16.0) + 0.5;
}

void fragment() {
	vec3 n = normalize(wn);
	vec2 hz = vec2(-fn.z, fn.x);
	hz = length(hz) > 0.001 ? normalize(hz) : vec2(1.0, 0.0);
	bool top = n.y > 0.72;
	float px = length(fwidth(wp)) * 0.7 + 1e-5;
	float fine = 1.0 - smoothstep(0.004, 0.025, px);   // fine relief fades before it's under a pixel (no crawl)
	vec3 base = COLOR.rgb;
	vec3 col = base;
	vec3 emit = vec3(0.0);
	float hgt = 0.0;
	float rough = 0.9;
	float spec = 0.3;
	float metal = 0.0;
	float snow = 1.0;
	float heat = clamp(UV.x, 0.0, 1.0);
	int m = int(bmode);
	if (m == 0) {
		// basalt: dark and rough, pitted with gas holes; cracks through it, lava alight in them where it runs hot.
		// Cracks on whichever of the piece's two upright planes the face looks along (or the ground plane on top).
		vec3 ax = normalize(MODEL_MATRIX[0].xyz);
		vec3 az = normalize(MODEL_MATRIX[2].xyz);
		vec2 qd = abs(dot(n, az)) > abs(dot(n, ax)) ? vec2(dot(wp, ax), wp.y) : vec2(dot(wp, az), wp.y);
		if (n.y > 0.7) { qd = wp.xz; }
		float big = fbm3(wp * 0.5);
		float mid = fbm3(wp * 2.6 + 5.0);
		col = base * (0.72 + 0.5 * big) * (0.82 + 0.36 * mid) * mix(vec3(1.05, 0.98, 0.95), vec3(0.94, 0.97, 1.04), bn3(wp * 0.9 + 3.0));
		float ves = smoothstep(0.8, 0.87, bn3(wp * 75.0)) * fine;
		col *= 1.0 - 0.4 * ves;
		hgt = (big - 0.5) * 0.06 + (mid - 0.5) * 0.025 * fine - ves * 0.004;
		float hot = smoothstep(0.12, 0.7, heat + (fbm(qd * 0.8 + 3.0) - 0.5) * 0.5);
		float d1 = hl_crack(qd, 0.8, 0.5);
		float d2 = hl_crack(qd + 7.3, 2.4, 0.3);
		float crk = max(hl_line(d1, mix(0.012, 0.045, hot), px), hl_line(d2, mix(0.004, 0.013, hot), px) * 0.85 * max(fine, hot));
		col *= 1.0 - 0.72 * crk;
		hgt -= crk * 0.025;
		emit += lava_light(0.25 + 0.75 * hot) * crk * hot;
		// the rock beside a hot crack: warmer, crusted yellow with sulphur here and there
		float near = (1.0 - smoothstep(0.0, 0.16, min(d1, d2 * 1.6))) * hot * (1.0 - crk);
		col = mix(col, col * vec3(1.6, 0.85, 0.6), near * 0.45);
		float sul = smoothstep(0.64, 0.68, fbm3(wp * 6.0 + 9.0)) * smoothstep(0.2, 0.5, near);
		col = mix(col, vec3(0.78, 0.66, 0.24) * (0.8 + 0.3 * mid), sul * 0.5);
		float ash = smoothstep(0.5, 0.9, n.y) * smoothstep(0.35, 0.65, fbm3(wp * 1.3 + 2.0));
		col = mix(col, vec3(0.36, 0.34, 0.33) * (0.85 + 0.3 * mid), ash * 0.35);
		rough = 0.88;
		spec = 0.28;
	} else if (m == 1) {
		// obsidian: near black glass, faint grey flow bands, ripple rings round the point each face broke from (a
		// shell's rings, spreading as they go), a purple sheen at a grazing look, warm light from the lava low down
		float r = length(UV);
		float ring = 0.5 + 0.5 * cos(sqrt(r) * 46.0 + bn(UV * 3.0) * 2.0);
		float fade = (1.0 - smoothstep(0.1, 1.6, r)) * fine;
		hgt = ring * 0.0006 * fade + (fbm3(wp * 1.5) - 0.5) * 0.003;
		vec3 fl = normalize(vec3(0.3, 1.0, 0.2));
		float band = smoothstep(0.45, 0.78, fbm(vec2(dot(wp, fl) * 7.0, dot(wp, vec3(1.0, 0.0, 0.3)) * 0.4)));
		col = base * (0.85 + 0.25 * bn3(wp * 2.0));
		col = mix(col, base * 2.4 + vec3(0.02), band * 0.35);
		col *= 0.92 + 0.12 * ring * fade;
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		col += vec3(0.05, 0.035, 0.08) * fres;
		emit += lava_light(0.3) * 0.07 * (1.0 - smoothstep(0.0, 1.4, ly)) * clamp(0.6 - n.y, 0.0, 1.0);
		rough = 0.07 + 0.08 * band;
		spec = 0.75;
		snow = 0.6;
	} else if (m == 2) {
		// lava: a crust of plates drifting slowly over it, the molten stuff showing where they part; a pool drifts
		// across the ground, a fall runs down the face
		float u = UV2.y > 0.5 ? UV2.x : dot(wp.xz - MODEL_MATRIX[3].xz, hz);   // (a bent run: run_bend.gd)
		vec2 lq = top ? wp.xz * 0.9 + vec2(TIME * 0.018, TIME * 0.011) : vec2(u * 1.3, wp.y * 0.55 + TIME * 0.07);
		vec2 wv = vec2(fbm(lq * 0.5 + vec2(0.0, TIME * 0.008)), fbm(lq * 0.5 + vec2(5.2, -TIME * 0.01)));
		vec2 r = lq + (wv - 0.5) * 1.3;
		float nn = fbm(r * 1.4);
		float molten = smoothstep(0.42, 0.56, nn + heat * 0.5 - 0.22);
		float t = clamp(molten * (0.5 + 0.5 * fbm(r * 3.2 + 4.0)) * (0.85 + 0.15 * bn(lq * 0.3 + vec2(TIME * 0.025, 0.0))), 0.0, 1.0);
		vec3 crust = vec3(0.06, 0.05, 0.045) * (0.75 + 0.6 * bn(r * 6.0));
		col = mix(crust, lava_seen(t) * 0.3, molten);
		emit += lava_light(t) * molten;
		hgt = (1.0 - molten) * 0.012 * fbm(r * 4.0);
		rough = mix(0.9, 0.45, molten);
		spec = mix(0.2, 0.4, molten);
		snow = 0.0;
	} else if (m == 3) {
		// wrought iron: black, hammered, rust where the rain sits, sooty near the ground
		float hm = fbm3(wp * 26.0);
		col = base * (0.82 + 0.36 * hm);
		float rust = smoothstep(0.58, 0.8, fbm3(wp * vec3(4.0, 1.4, 4.0) + 3.0)) * (0.45 + 0.55 * (1.0 - smoothstep(0.2, 1.8, ly)));
		rust = max(rust, smoothstep(0.55, 0.9, n.y) * smoothstep(0.45, 0.7, fbm3(wp * 9.0)) * 0.7);
		col = mix(col, vec3(0.32, 0.14, 0.06) * (0.75 + 0.5 * hm), rust * 0.7);
		col *= mix(0.5, 1.0, smoothstep(0.0, 0.6, ly + (hm - 0.5) * 0.4));
		hgt = (hm - 0.5) * 0.0012 * fine + rust * 0.0006;
		metal = 0.35 * (1.0 - rust);
		rough = mix(0.48, 0.9, rust);
		spec = 0.5;
	} else if (m == 4) {
		// brimstone rubble: broken dark rock crusted yellow with sulphur in places, ash on top, charred black at the
		// foot with the odd ember still alight in the char
		float a = fbm3(wp * 2.3);
		float b2 = fbm3(wp * 8.0 + 3.0);
		col = base * (0.7 + 0.5 * a) * (0.85 + 0.3 * b2);
		float sul = smoothstep(0.7, 0.8, fbm3(wp * 3.4 + 11.0) + n.y * 0.08);
		col = mix(col, vec3(0.8, 0.68, 0.25) * (0.75 + 0.4 * b2), sul * 0.55);
		float ash = smoothstep(0.55, 0.9, n.y) * smoothstep(0.42, 0.7, fbm3(wp * 1.7 + 6.0));
		col = mix(col, vec3(0.38, 0.36, 0.34) * (0.85 + 0.3 * b2), ash * 0.5);
		float burnt = 1.0 - smoothstep(0.04, 0.3, ly + (a - 0.5) * 0.25);
		col = mix(col, vec3(0.035, 0.03, 0.028) * (0.8 + 0.5 * b2), burnt * 0.9);
		float ember = smoothstep(0.88, 0.95, bn3(wp * 22.0)) * burnt * fine;
		emit += lava_light(0.4) * ember * 0.6 * (0.7 + 0.3 * bn(vec2(TIME * 0.2, wp.x * 3.0 + wp.z)));
		hgt = (a - 0.5) * 0.02 + (b2 - 0.5) * 0.008 * fine;
		rough = 0.93;
	} else if (m == 5) {
		// rough-hewn blocks in courses, measured from the world's own origin (two piers meeting carry one pattern),
		// the joints stained with sulphur, scorched at the foot
		vec2 qw = top ? wp.xz : vec2(UV2.y > 0.5 ? UV2.x : dot(wp.xz, hz), wp.y);
		float ch = 0.24;
		float row = floor(qw.y / ch);
		float bw = 0.3 + 0.22 * bh(vec2(row, 9.1));
		float xs = qw.x / bw + bh(vec2(row, 5.3)) * 13.0;
		float ci = floor(xs);
		vec2 f = vec2(fract(xs) * bw, fract(qw.y / ch) * ch);
		float edge = min(min(f.x, bw - f.x), min(f.y, ch - f.y));
		float sid = bh(vec2(ci, row) + 0.37);
		float face = fbm(qw * 6.0 + sid * 31.0);
		float joint = top ? 1.0 : smoothstep(0.004, 0.025, edge + (face - 0.5) * 0.02);
		col = base * (0.72 + 0.4 * sid) * (0.8 + 0.4 * face);
		col = mix(vec3(0.34, 0.28, 0.12) * (0.6 + 0.4 * face), col, joint);
		hgt = joint * 0.015 + (face - 0.5) * 0.01 * fine;
		col = mix(col, vec3(0.03), (1.0 - smoothstep(0.0, 0.45, ly + (face - 0.5) * 0.2)) * 0.75);
		rough = 0.9;
	} else if (m == 6) {
		// an ember berry: a cluster of glossy drupes, each a coal glowing through a dark skin (lit + glow stay under the
		// 0.95 bloom threshold: the skin is kept dark so the light is mostly its own)
		float d = bn3(lp * 300.0);
		float dome = smoothstep(0.35, 0.75, d);
		col = mix(base * 0.1, base * 0.5, dome);
		float breathe = 0.85 + 0.15 * sin(TIME * 0.9 + dot(MODEL_MATRIX[3].xyz, vec3(3.1, 1.7, 2.3)));
		emit += pow(max(base, vec3(0.0)), vec3(2.2)) * (0.25 + 0.6 * dome) * breathe;
		hgt = dome * 0.0008;
		rough = 0.16;
		spec = 0.75;
		snow = 0.0;
	} else if (m == 7) {
		// a bramble cane: near black, a little glossy, faint stripes along it and a trace of bloom (round it by cos/sin: no seam)
		float a = UV.x * 6.2832;
		vec3 cq = vec3(cos(a) * 1.6, sin(a) * 1.6, UV.y * 2.5);
		float str = bn3(vec3(cq.xy * 2.0, UV.y * 1.2));
		col = base * (0.8 + 0.5 * str);
		float bloom = smoothstep(0.5, 0.78, fbm3(cq + 3.0));
		col = mix(col, vec3(0.3, 0.26, 0.29), bloom * 0.12);
		float spot = smoothstep(0.78, 0.9, bn3(vec3(cq.xy * 6.0, UV.y * 30.0))) * fine;
		col = mix(col, vec3(0.42, 0.1, 0.05), spot * 0.25);
		hgt = (str - 0.5) * 0.0006 * fine;
		rough = 0.42;
		spec = 0.38;
	} else {
		// a thorn: its colour at the root darkening to a black, glossy point
		col = mix(base, vec3(0.03, 0.02, 0.02), smoothstep(0.2, 1.0, UV.y));
		rough = 0.22;
		spec = 0.6;
	}
	float sn = smoothstep(0.55, 0.85, n.y + (bn(wp.xz * 2.5) - 0.5) * 0.3 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * snow;
	col = mix(col, vec3(0.86, 0.89, 0.95), sn);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = emit * (1.0 - sn);
	ROUGHNESS = mix(rough, 0.8, sn);
	SPECULAR = spec;
	METALLIC = metal * (1.0 - sn);
	// relief from `hgt` (metres) without tangents: the surface gradient of the height (world_border.gd's)
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float hx = dFdx(hgt);
	float hy = dFdy(hgt);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	if (abs(det) > 1e-14) {
		vec3 grad = sign(det) * (hx * r1 + hy * r2) * bump;
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
}
"""

static var _mat: ShaderMaterial
static var _meshes := {}


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


static func m(c: Color, mode: int) -> Color:
	return Color(c.r, c.g, c.b, (float(mode) + 0.5) / 16.0)


# The parts of one piece, as world_border.gd's parts() gives them (ground_block.gd's edgings): [mesh, material, shadow,
# Transform3D] and [MultiMesh, material, shadow] / [MultiMesh, material, shadow, fade-out distance].
static func parts(kind: String, len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	thick = minf(thick, 40.0)
	match kind:
		"border_obsidian":
			return _crags(len, tall, thick, base, rng, q, turn, shadow)
		"border_bones":
			return _bones(len, tall, thick, base, own, rng, q, turn, shadow)
	return _briar(len, tall, thick, base, own, rng, q, turn, shadow)


# ---- geometry ----

class B:
	var st := SurfaceTool.new()
	var uv := Vector2.ZERO   # what corners carry when not given one each (how hot basalt runs)

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# one triangle facing `face` (Godot's front faces wind clockwise seen from the front); normal, colour, UV per corner
	func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, ua: Vector2, ub: Vector2, uc: Vector2, face: Vector3) -> void:
		if (b - a).cross(c - a).dot(face) > 0.0:
			var t := b
			b = c
			c = t
			var tn := nb
			nb = nc
			nc = tn
			var tc := cb
			cb = cc
			cc = tc
			var tu := ub
			ub = uc
			uc = tu
		st.set_color(ca)
		st.set_normal(na)
		st.set_uv(ua)
		st.add_vertex(a)
		st.set_color(cb)
		st.set_normal(nb)
		st.set_uv(ub)
		st.add_vertex(b)
		st.set_color(cc)
		st.set_normal(nc)
		st.set_uv(uc)
		st.add_vertex(c)

	func flat(a: Vector3, b: Vector3, c: Vector3, col: Color, face: Vector3) -> void:
		var f := face.normalized()
		tri(a, b, c, f, f, f, col, col, col, uv, uv, uv, face)

	# a flat triangle with its own true normal (turned to face `face`)
	func facet(a: Vector3, b: Vector3, c: Vector3, col: Color, face: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
		var f := (b - a).cross(c - a)
		if f.length() < 1e-12:
			return
		f = f.normalized()
		if f.dot(face) < 0.0:
			f = -f
		tri(a, b, c, f, f, f, col, col, col, ua, ub, uc, f)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, face: Vector3) -> void:
		flat(a, b, c, col, face)
		flat(a, c, d, col, face)

	# a box `s` big round `c`, turned by `bas`; `skip` lists faces left out (0 -x, 1 +x, 2 -y, 3 +y, 4 -z, 5 +z)
	func box(c: Vector3, s: Vector3, col: Color, bas := Basis(), skip := []) -> void:
		var h := s * 0.5
		var fi := 0
		for ax in 3:
			for sg in [-1.0, 1.0]:
				if not fi in skip:
					var nrm := Vector3.ZERO
					nrm[ax] = sg
					var u := Vector3.ZERO
					var v := Vector3.ZERO
					u[(ax + 1) % 3] = 1.0
					v[(ax + 2) % 3] = 1.0
					var o := nrm * h[ax]
					var hu := u * h[(ax + 1) % 3]
					var hv := v * h[(ax + 2) % 3]
					quad(c + bas * (o - hu - hv), c + bas * (o + hu - hv), c + bas * (o + hu + hv), c + bas * (o - hu + hv), col, bas * nrm)
				fi += 1

	# A bar swept along `pts` (radius radii[i]), `sides` round. o: "sq" Vector2 (squash: x along `side`, y the other
	# way across), "side" (where angle 0 starts), "spin" (start angle), "twist" (radians over its whole length), "hard"
	# (each side flat: square and flat bars), "cane" (UV = round 0..1, metres along), "cap0" / "cap1" (close that end),
	# "tip" (the colour at its far end)
	func tube(pts: Array, radii: Array, sides: int, col: Color, o := {}) -> void:
		var n := pts.size()
		if n < 2:
			return
		var sq: Vector2 = o.get("sq", Vector2.ONE)
		var twist: float = o.get("twist", 0.0)
		var hard: bool = o.get("hard", false)
		var cane: bool = o.get("cane", false)
		var spin: float = o.get("spin", 0.0)
		var tip: Color = o.get("tip", col)
		var side: Vector3 = o.get("side", Vector3.ZERO)
		var p0: Vector3 = pts[0]
		var p1: Vector3 = pts[1]
		var tg := (p1 - p0).normalized()
		if side == Vector3.ZERO or absf(side.normalized().dot(tg)) > 0.98:
			side = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT)
		var along := PackedFloat32Array()
		along.resize(n)
		var total := 0.0
		for i in range(1, n):
			total += (pts[i] as Vector3).distance_to(pts[i - 1])
			along[i] = total
		total = maxf(total, 0.0001)
		var rings := []
		var norms := []
		for i in n:
			var pi: Vector3 = pts[i]
			tg = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			side = side - tg * side.dot(tg)
			if side.length() < 0.001:
				side = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT)
			side = side.normalized()
			var up := tg.cross(side)
			var r: float = radii[i]
			var ring := []
			var nring := []
			for j in sides:
				var a := spin + TAU * j / sides + twist * along[i] / total
				ring.append(pi + (side * cos(a) * sq.x + up * sin(a) * sq.y) * r)
				nring.append((side * cos(a) / sq.x + up * sin(a) / sq.y).normalized())
			rings.append(ring)
			norms.append(nring)
		for i in n - 1:
			var ca := col.lerp(tip, along[i] / total)
			var cb := col.lerp(tip, along[i + 1] / total)
			var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
			for j in sides:
				var j1 := (j + 1) % sides
				var a: Vector3 = rings[i][j]
				var b: Vector3 = rings[i + 1][j]
				var c: Vector3 = rings[i + 1][j1]
				var d: Vector3 = rings[i][j1]
				var face := (a + c) * 0.5 - mid
				var ua := uv
				var ub := uv
				var uc := uv
				var ud := uv
				if cane:
					ua = Vector2(float(j) / sides, along[i])
					ub = Vector2(float(j) / sides, along[i + 1])
					uc = Vector2(float(j + 1) / sides, along[i + 1])
					ud = Vector2(float(j + 1) / sides, along[i])
				if hard:
					facet(a, b, c, ca, face, ua, ub, uc)
					facet(a, c, d, ca, face, ua, uc, ud)
				else:
					tri(a, b, c, norms[i][j], norms[i + 1][j], norms[i + 1][j1], ca, cb, cb, ua, ub, uc, face)
					tri(a, c, d, norms[i][j], norms[i + 1][j1], norms[i][j1], ca, cb, ca, ua, uc, ud, face)
		for e in [0, n - 1]:
			if not o.get("cap0" if e == 0 else "cap1", false):
				continue
			var away: Vector3 = ((pts[0] as Vector3) - (pts[1] as Vector3)) if e == 0 else ((pts[n - 1] as Vector3) - (pts[n - 2] as Vector3))
			var ring: Array = rings[e]
			var cc := col if e == 0 else tip
			var ue := Vector2(0.0, along[e]) if cane else uv
			for j in range(1, sides - 1):
				tri(ring[0], ring[j], ring[j + 1], away.normalized(), away.normalized(), away.normalized(), cc, cc, cc, ue, ue, ue, away)

	# A thorn on a cane: from just inside its skin (the cane's axis point `at`, radius r, running along `tg` from its
	# root) out along `out`, `ln` long, hooked back toward the cane's root. 9 triangles hooked, 3 not; UV.y 0 at its root, 1 its point.
	func thorn(at: Vector3, tg: Vector3, out: Vector3, r: float, ln: float, col: Color, hooked := false) -> void:
		var o := (out - tg * out.dot(tg)).normalized()
		var s1 := o.cross(tg).normalized()
		var root := at + o * r * 0.55
		var mid := root + o * ln * 0.5 - tg * ln * 0.15
		var tipp := root + o * ln - tg * ln * 0.42
		var rb := r * 0.55 + 0.0012
		var b0 := []
		var b1 := []
		for k in 3:
			var a := TAU * k / 3.0
			var d := tg * cos(a) * 1.3 + s1 * sin(a)   # (longer along the cane: a bramble thorn's foot is)
			b0.append(root + d * rb)
			b1.append(mid + d * rb * 0.42)
		for k in 3:
			var k1 := (k + 1) % 3
			var f: Vector3 = ((b0[k] as Vector3) + (b0[k1] as Vector3)) * 0.5 - root + o * rb * 0.3
			if hooked:
				facet(b0[k], b1[k], b1[k1], col, f, Vector2(0, 0), Vector2(0, 0.5), Vector2(0, 0.5))
				facet(b0[k], b1[k1], b0[k1], col, f, Vector2(0, 0), Vector2(0, 0.5), Vector2(0, 0))
				facet(b1[k], tipp, b1[k1], col, f + o * rb, Vector2(0, 0.5), Vector2(0, 1), Vector2(0, 0.5))
			else:   # (3 triangles: a leaning cone, the hook too small to see from further than arm's length)
				facet(b0[k], tipp, b0[k1], col, f + o * rb, Vector2(0, 0), Vector2(0, 1), Vector2(0, 0))

	# A ring of round wire round c, long along `d` (a chain link `ln` long and `wid` across; a ring when they match),
	# its loop in the plane of d and s; wire radius r. seg x sides x 2 triangles.
	func link(c: Vector3, d: Vector3, s: Vector3, ln: float, wid: float, r: float, col: Color, seg := 8, sides := 3) -> void:
		d = d.normalized()
		s = (s - d * s.dot(d)).normalized()
		var w := d.cross(s)
		var rows := []
		var nrows := []
		for k in seg:
			var a := TAU * k / seg
			var ca := cos(a)
			var straight := (ln - wid) * 0.5 * (signf(ca) if absf(ca) > 0.01 else 0.0)
			var p := c + d * (ca * wid * 0.5 + straight) + s * sin(a) * wid * 0.5
			var radial := (d * ca + s * sin(a)).normalized()
			var row := []
			var nrow := []
			for j in sides:
				var bb := TAU * j / sides
				var nn := radial * cos(bb) + w * sin(bb)
				row.append(p + nn * r)
				nrow.append(nn)
			rows.append(row)
			nrows.append(nrow)
		for k in seg:
			var k1 := (k + 1) % seg
			for j in sides:
				var j1 := (j + 1) % sides
				var a: Vector3 = rows[k][j]
				var b: Vector3 = rows[k1][j]
				var cc: Vector3 = rows[k1][j1]
				var dd: Vector3 = rows[k][j1]
				var face: Vector3 = (nrows[k][j] as Vector3) + (nrows[k1][j1] as Vector3)
				tri(a, b, cc, nrows[k][j], nrows[k1][j], nrows[k1][j1], col, col, col, uv, uv, uv, face)
				tri(a, cc, dd, nrows[k][j], nrows[k1][j1], nrows[k][j1], col, col, col, uv, uv, uv, face)

	func mesh() -> ArrayMesh:
		return st.commit()


# Meshes built one per CHUNK of run (canes, stalks), as MultiMeshes of one instance so each fades out past DETAIL_END
# on its own distance, as world_border.gd's cards do.
static func _chunked(out: Array, chunks: Array, mat: Material, shadow: int, turn: Basis) -> void:
	for cb: B in chunks:
		var mesh := cb.mesh()
		if mesh.get_surface_count() == 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = 1
		load("res://scripts/multi_fill.gd").fill(mm, [Transform3D(turn, Vector3.ZERO)], [Color.WHITE])
		out.append([mm, mat, shadow, WB.DETAIL_END])


static func _chunk_of(x: float, len: float, n: int) -> int:
	return clampi(int((x + len * 0.5) / maxf(len, 0.01) * n), 0, n - 1)


# n points on the smooth curve through three (a parabola through the middle one)
static func _curve(a: Vector3, mid: Vector3, c: Vector3, n: int) -> Array:
	var k := mid * 2.0 - (a + c) * 0.5
	var out := []
	for i in n:
		var t := float(i) / (n - 1)
		out.append(a * (1.0 - t) * (1.0 - t) + k * 2.0 * t * (1.0 - t) + c * t * t)
	return out


# A curl of `turns` turns round c in the plane of u (where it starts, from c) and v, its radius going r0 to r1
static func _curl(c: Vector3, u: Vector3, v: Vector3, r0: float, r1: float, turns: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var t := float(i) / n
		var a := TAU * turns * t
		out.append(c + (u * cos(a) + v * sin(a)) * r0 * pow(r1 / r0, t))
	return out


# ---- the hellish briar ----

# The thorny canes' colours, and the leaves': blackened crimson (a block's Colour tints them instead)
const BRIAR_LEAVES := [Color(0.72, 0.07, 0.13), Color(0.8, 0.1, 0.17), Color(0.6, 0.05, 0.1), Color(0.86, 0.16, 0.2), Color(0.5, 0.04, 0.09)]
const BRIAR_CANES := [Color(0.075, 0.03, 0.035), Color(0.1, 0.035, 0.04), Color(0.055, 0.025, 0.03), Color(0.13, 0.045, 0.045)]
const CHAR := Color(0.08, 0.06, 0.055)
const THORN_ROOT := Color(0.4, 0.09, 0.06)
const EMBERS := [Color(0.9, 0.18, 0.05), Color(0.78, 0.1, 0.04), Color(0.96, 0.32, 0.07), Color(0.62, 0.06, 0.03)]


static func _briar(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var lo := q == 0
	var CP: GDScript = load("res://scripts/classic_props.gd")
	var w := thick * 0.5
	var r := minf(0.17, minf(w * 0.45, tall * 0.3))   # the rounded shoulders
	var batter := minf(0.05, 0.05 * tall / maxf(thick, 0.3))
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 1.0
	var lump_a := 0.06   # (the overgrown hedge's 0.055 and more: unkempt, but still clipped to a hedge's loaf)
	var top_a := 0.16
	# the profile across the hedge (z, y) with its outward normals, foot to foot over the top (world_border.gd's)
	var prof := []
	var wt := w * (1.0 - batter)
	var side_n := maxi(2, ceili((tall - r) / 0.3))
	var side_nrm := Vector2(-1.0, batter * w / tall).normalized()
	for i in side_n:
		var y := (tall - r) * i / side_n
		prof.append([Vector2(-lerpf(w, wt, y / tall), y), side_nrm])
	for i in 4:
		var a := PI - PI * 0.5 * i / 3.0
		prof.append([Vector2(-(wt - r) + cos(a) * r, tall - r + sin(a) * r), Vector2(cos(a), sin(a))])
	var top_n := clampi(ceili(2.0 * (wt - r) / 0.3), 1, 12)   # (a hedge stretched very wide keeps a light body)
	for i in range(1, top_n):
		prof.append([Vector2(-(wt - r) + 2.0 * (wt - r) * i / top_n, tall), Vector2(0, 1)])
	for i in 4:
		var a := PI * 0.5 - PI * 0.5 * i / 3.0
		prof.append([Vector2((wt - r) + cos(a) * r, tall - r + sin(a) * r), Vector2(cos(a), sin(a))])
	for i in range(side_n - 1, -1, -1):
		var y := (tall - r) * i / side_n
		prof.append([Vector2(lerpf(w, wt, y / tall), y), Vector2(-side_nrm.x, side_nrm.y)])
	var np := prof.size()
	var ec := minf(0.018, r * 0.2)
	var xs := PackedFloat32Array([-len * 0.5])
	var inner_n := maxi(2, ceili((len - ec * 2.0) / (0.16 if lo else 0.13)))
	for i in inner_n + 1:
		xs.append(-len * 0.5 + ec + (len - ec * 2.0) * i / inner_n)
	xs.append(len * 0.5)
	var nr := xs.size()
	var grid := []
	var shades := []   # how charred it is there (0..1)
	var char_n := FastNoiseLite.new()
	char_n.seed = noise.seed + 7
	char_n.frequency = 0.5
	for ri in nr:
		var x: float = xs[ri]
		var e := WB._inner(x, len, 0.9)
		var pin := ec if (ri == 0 or ri == nr - 1) else 0.0
		var row := []
		var srow := []
		for k in np:
			var p: Vector2 = prof[k][0]
			var pn: Vector2 = prof[k][1]
			var off := 0.0
			if p.y > 0.001:
				off = lump_a * lerpf(0.45, 1.0, WB._inner(x, len, 0.5)) * noise.get_noise_3d(x * 2.4, p.y * 2.4, p.x * 2.0)
				off += 0.012 * noise.get_noise_3d(x * 11.0, p.y * 11.0, p.x * 11.0 + 40.0)
				off += 0.07 * WB._inner(x, len, 0.6) * noise.get_noise_3d(x * 0.9 + 17.0, p.y * 0.9, p.x * 0.9)   # (big bulges and hollows)
			var lift := top_a * e * (0.5 + 0.5 * noise.get_noise_1d(x * 0.7 + 90.0)) * smoothstep(tall * 0.6, tall, p.y)
			var v := Vector3(x, p.y + pn.y * off + lift, p.x + pn.x * off)
			if pin > 0.0:
				v.z -= signf(v.z) * pin * smoothstep(0.0, 0.2, v.y)
				v.y -= pin * 0.6 * smoothstep(tall - r, tall, v.y)
			row.append(v)
			srow.append(clampf((char_n.get_noise_2d(x, p.y * 1.5 + p.x) - 0.45) * 4.0, 0.0, 1.0))
		grid.append(row)
		shades.append(srow)
	var nrm := []
	for ri in nr:
		var row := []
		for k in np:
			var a: Vector3 = grid[mini(ri + 1, nr - 1)][k] - grid[maxi(ri - 1, 0)][k]
			var b: Vector3 = grid[ri][mini(k + 1, np - 1)] - grid[ri][maxi(k - 1, 0)]
			var nn := b.cross(a).normalized()
			var want := Vector3(0, (prof[k][1] as Vector2).y, (prof[k][1] as Vector2).x)
			if nn.dot(want) < 0.0:
				nn = -nn
			if nn == Vector3.ZERO:
				nn = want
			row.append(nn)
		nrm.append(row)
	# light and shade across the face, as a real hedge has: big soft patches where the leaves stand out into the light
	# and hollows where they sink into near-black (the body and the leaves on it follow the same patches)
	var patch_n := FastNoiseLite.new()
	patch_n.seed = noise.seed + 13
	patch_n.frequency = 0.55
	var patch := func(v: Vector3) -> float:
		return clampf(0.5 + 1.0 * patch_n.get_noise_3d(v.x, v.y * 1.2, v.z) + 0.45 * patch_n.get_noise_3d(v.x * 3.1 + 50.0, v.y * 3.4, v.z * 3.1), 0.0, 1.0)
	# the body: a crimson mass under the leaves (the leaf shader draws its own leaves on it), darker in the hollows,
	# charred in patches
	var body_c := Color(0.56, 0.05, 0.09) if own else base.darkened(0.2)
	var g := WB.G.new()
	for ri in nr - 1:
		for k in np - 1:
			var ix := [[ri, k], [ri, k + 1], [ri + 1, k + 1], [ri + 1, k]]
			var pts := []
			var ns := []
			var cs := []
			for c in ix:
				pts.append(grid[c[0]][c[1]])
				ns.append(nrm[c[0]][c[1]])
				var pv: float = patch.call(grid[c[0]][c[1]])
				var kb := lerpf(0.3, 0.88, pv)
				cs.append(Color(body_c.r * kb, body_c.g * kb, body_c.b * kb).lerp(CHAR, shades[c[0]][c[1]] * 0.8))
			var face: Vector3 = (ns[0] as Vector3) + (ns[2] as Vector3)
			g.tri(pts[0], pts[1], pts[2], ns[0], ns[1], ns[2], cs[0], cs[1], cs[2], face)
			g.tri(pts[0], pts[2], pts[3], ns[0], ns[2], ns[3], cs[0], cs[2], cs[3], face)
	for ri in [0, nr - 1]:   # the ends: cut square, a fan from the middle of the end ring, the foot closed
		var sx := -1.0 if ri == 0 else 1.0
		var mid := Vector3(sx * len * 0.5, tall * 0.5, 0.0)
		var fnn := Vector3(sx, 0, 0)
		for k in np - 1:
			var a: Vector3 = grid[ri][k]
			var b: Vector3 = grid[ri][k + 1]
			g.tri(a, b, mid, (fnn * 2.0 + nrm[ri][k]).normalized(), (fnn * 2.0 + nrm[ri][k + 1]).normalized(), fnn, body_c, body_c, body_c, fnn)
		g.flat(grid[ri][0], grid[ri][np - 1], mid, body_c, fnn)
	WB._underside(g, grid, body_c)
	out.append([g.mesh(), CP.clump_mat(0.26, true), shadow, Transform3D(turn, Vector3.ZERO)])
	# where things go on the body: (x along the run, s along the profile) -> [point, normal, charred]
	var cum := PackedFloat32Array([0.0])
	for k in np - 1:
		cum.append(cum[k] + ((prof[k + 1][0] as Vector2) - (prof[k][0] as Vector2)).length())
	var total: float = cum[np - 1]
	var on_body := func(x: float, s: float) -> Array:
		var ri := clampi(xs.bsearch(x) - 1, 0, nr - 2)
		var tx := clampf((x - xs[ri]) / maxf(xs[ri + 1] - xs[ri], 1e-5), 0.0, 1.0)
		var k := clampi(cum.bsearch(s) - 1, 0, np - 2)
		var ts := clampf((s - cum[k]) / maxf(cum[k + 1] - cum[k], 1e-5), 0.0, 1.0)
		var pa: Vector3 = (grid[ri][k] as Vector3).lerp(grid[ri][k + 1], ts)
		var pb: Vector3 = (grid[ri + 1][k] as Vector3).lerp(grid[ri + 1][k + 1], ts)
		var na: Vector3 = (nrm[ri][k] as Vector3).lerp(nrm[ri][k + 1], ts)
		var nb: Vector3 = (nrm[ri + 1][k] as Vector3).lerp(nrm[ri + 1][k + 1], ts)
		return [pa.lerp(pb, tx), na.lerp(nb, tx).normalized(), shades[ri][k]]
	# the profile's arc above 0.2 m on each side (nothing is put lower, where the foot's stems are)
	var s_lo := 0.0
	for k in np:
		if (prof[k][0] as Vector2).y >= 0.2:
			s_lo = cum[k]
			break
	var s_hi := total - s_lo
	var greens := []
	if own:
		greens = BRIAR_LEAVES
	else:
		greens = [base.lightened(0.12), base, base.darkened(0.2), base.lightened(0.25), base.darkened(0.4)]
	var leaf_c := func(x: float, y: float, z: float, nn: Vector3, lift: float, shade: float) -> Color:
		var c: Color = greens[rng.randi() % greens.size()]
		var p: float = patch.call(Vector3(x, y, z))
		var v := lerpf(0.4, 1.12, p) * lerpf(0.75, 1.12, clampf((lift - 0.2) / 0.4, 0.0, 1.0)) * rng.randf_range(0.72, 1.1)
		c = Color(clampf(c.r * v, 0.0, 1.0), clampf(c.g * v, 0.0, 1.0), clampf(c.b * v, 0.0, 1.0))
		c = c.lightened(0.06 * maxf(nn.y, 0.0))
		if shade > 0.0:
			c = c.lerp(CHAR, shade * 0.8)
		return c
	var area := len * total + 2.0 * thick * tall * 0.9
	var per_m2 := 100.0 * (0.45 if lo else 1.0)
	var count := mini(int(area * per_m2), int(len * 520.0 * (0.45 if lo else 1.0)) + 260)   # (capped: a hedge stretched tall or wide keeps its budget)
	var end_share := (2.0 * thick * tall * 0.9) / area
	var xf := []
	var cols := []
	for i in count:
		var at: Vector3
		var nn: Vector3
		var shade := 0.0
		if rng.randf() < end_share:
			var sx := -1.0 if rng.randf() < 0.5 else 1.0
			var ri := 0 if sx < 0.0 else nr - 1
			var k := rng.randi_range(1, np - 3)
			var p: Vector3 = (grid[ri][k] as Vector3).lerp(grid[ri][k + 1], rng.randf())
			at = p.lerp(Vector3(sx * len * 0.5, tall * 0.5, 0.0), rng.randf() * 0.85)
			nn = Vector3(sx, 0.15, 0.0).normalized()
			shade = shades[ri][k]
		else:
			var hit: Array = on_body.call(rng.randf_range(-len * 0.5, len * 0.5), rng.randf() * total)
			at = hit[0]
			nn = hit[1]
			shade = hit[2]
		if at.y < 0.04:
			continue
		var lift := rng.randf_range(0.2, 0.6)
		xf.append(WB._shoot_on(at, nn, rng, lift, rng.randf_range(0.9, 1.3), rng.randf_range(0.015, 0.035)))
		cols.append(leaf_c.call(at.x, at.y, at.z, nn, lift, shade))
	# the thorny canes, a mesh for each 6 m of run
	var nch := maxi(1, ceili(len / WB.CHUNK))
	var chunks := []
	for i in nch:
		chunks.append(B.new())
	var canes: Array = BRIAR_CANES if own else [base.darkened(0.6), base.darkened(0.7), base.darkened(0.5)]
	var bxf := []   # berries
	var bcols := []
	var berry := func(at: Vector3, stalk_to: Vector3, sc: float) -> void:
		var yb := (stalk_to - at).normalized()
		var xb := yb.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized())
		if xb.length() < 0.01:
			xb = yb.cross(Vector3.RIGHT)
		xb = xb.normalized()
		bxf.append(Transform3D(Basis(xb, yb, xb.cross(yb)).scaled(Vector3.ONE * sc), at))
		var ec2: Color = EMBERS[rng.randi() % EMBERS.size()]
		bcols.append(ec2 if rng.randf() < 0.94 else Color(0.3, 0.05, 0.04))
	# a cluster of berries hanging from `knot` (a short stalk to it from `from`)
	var cluster := func(cb: B, from: Vector3, knot: Vector3, n: int) -> void:
		cb.tube([from, from.lerp(knot, 0.5) + Vector3.UP * 0.012, knot], [0.005, 0.0045, 0.004], 3, m(Color(0.08, 0.035, 0.035), CANE), {"cane": true})
		for j in n:
			var a := TAU * j / n + rng.randf() * 0.6
			var rr := 0.018 + 0.016 * float(j % 3) / 2.0
			var at := knot + Vector3(cos(a) * rr, -0.024 - rng.randf_range(0.0, 0.024), sin(a) * rr)
			berry.call(at, knot, rng.randf_range(1.9, 2.4))
	# (a) old canes plunging in and out of the leaf mass: two or three humps out of it, diving back in between
	# (you see where each one goes in), both ends in the body
	var nw := int(len * (0.45 if lo else 0.8))
	# (on the sides only, below the shoulders: humped over the top or the skyline they read as hoops)
	var s_sh := s_lo
	for k in np:
		if (prof[k][0] as Vector2).y >= maxf(tall - r - 0.3, tall * 0.5):
			s_sh = cum[k]
			break
	for i in nw:
		var x0 := rng.randf_range(-len * 0.5 + 0.3, len * 0.5 - 0.3)
		var far := rng.randf() < 0.5
		var sa := total - s_sh if far else s_lo
		var sb := s_hi if far else s_sh
		var s0 := rng.randf_range(sa, sb)
		var ang := rng.randf() * TAU
		var ln := rng.randf_range(1.0, 1.8)
		var humps := rng.randi_range(2, 3)
		var npt := maxi(8, ceili(ln / (0.09 if lo else 0.06)))
		var ph := rng.randf() * TAU
		var wob := rng.randf_range(0.15, 0.3)
		var proud := rng.randf_range(0.16, 0.28)
		var pts := []
		var offs := []
		for k in npt + 1:
			var t := float(k) / npt
			var x := clampf(x0 + cos(ang) * ln * t + wob * sin(t * 5.0 + ph), -len * 0.5 + 0.08, len * 0.5 - 0.08)
			var s := clampf(s0 + sin(ang) * ln * t * 0.6 + wob * cos(t * 4.0 + ph), sa, sb)
			var hit: Array = on_body.call(x, s)
			var off := -0.09 + (proud + 0.09) * pow(maxf(0.0, sin(PI * t * humps)), 0.7)
			pts.append((hit[0] as Vector3) + (hit[1] as Vector3) * off)
			offs.append(off)
		var cb: B = chunks[_chunk_of((pts[npt / 2] as Vector3).x, len, nch)]
		_cane(cb, pts, rng.randf_range(0.017, 0.023), 0.012, canes[rng.randi() % canes.size()], rng, 0.06, 0.034, false, lo, offs)
	# (b) long whips leaning and curling out of the top and upper sides at odd angles, leaves along them, rooted
	# deep in the body
	var lxf := []
	var lcols := []
	var nwh := int(len * (0.5 if lo else 1.0))
	var s_up := 0.0
	for k in np:
		if (prof[k][0] as Vector2).y >= tall * 0.55:
			s_up = cum[k]
			break
	for i in nwh:
		var x0 := rng.randf_range(-len * 0.5 + 0.5, len * 0.5 - 0.5)
		var hit: Array = on_body.call(x0, rng.randf_range(s_up, total - s_up))
		var hn: Vector3 = hit[1]
		var p: Vector3 = (hit[0] as Vector3) - hn * 0.12
		var side := Vector3(0, 0, signf(hn.z) if absf(hn.z) > 0.2 else (1.0 if rng.randf() < 0.5 else -1.0))
		# (up out of it, leaning out and along at its own angle, then arching over under its own weight, as a
		# bramble's new canes do, with a twist of its own)
		var d := (side * rng.randf_range(0.35, 0.9) + Vector3.UP * rng.randf_range(0.6, 1.3) + Vector3(rng.randf_range(-0.8, 0.8), 0, 0)).normalized()
		var flat := Vector3(d.x, 0.0, d.z).normalized()
		var over := flat.cross(Vector3.UP)   # (turning about this bends it over toward `flat`)
		var bend := rng.randf_range(0.035, 0.09)   # (at most ~60 degrees over: more and it came back down as a hoop)
		var twist := rng.randf_range(-0.12, 0.12)
		var ln := rng.randf_range(0.9, 1.6)
		var steps := 9 if lo else 13
		var pts := [p]
		for k in steps:
			var t := float(k) / steps
			d = d.rotated(over, -bend * (0.3 + 1.2 * t)).rotated(Vector3.UP, twist).normalized()
			p += d * ln / steps
			if absf(p.x) > len * 0.5 - 0.05 or p.y < tall * 0.35:
				break
			pts.append(p)
		if pts.size() < 6:
			continue
		var cb: B = chunks[_chunk_of((pts[0] as Vector3).x, len, nch)]
		_cane(cb, pts, 0.02, 0.004, canes[rng.randi() % canes.size()], rng, 0.055, 0.032, true, lo)
		for k in range(3, pts.size() - 1):   # leaves along the whip, each rooted on it, mostly facing up and out
			var a: Vector3 = pts[k]
			var tgk: Vector3 = ((pts[k + 1] as Vector3) - (pts[k - 1] as Vector3)).normalized()
			for j in (1 if lo else 2):
				var up := (Vector3.UP + side * 0.4 - tgk * tgk.dot(Vector3.UP)).normalized()
				var cn := up.rotated(tgk, rng.randf_range(0.5, 1.3) * (1.0 if j == 0 else -1.0))
				var lift := rng.randf_range(0.35, 0.7)
				lxf.append(WB._shoot_on(a, cn, rng, lift, rng.randf_range(0.85, 1.15), 0.0))
				lcols.append(leaf_c.call(a.x, a.y, a.z, cn, 0.7, 0.0))
		if rng.randf() < 0.6:
			var tp: Vector3 = pts[pts.size() - 3]
			cluster.call(cb, tp, tp + Vector3.DOWN * 0.012, rng.randi_range(3, 5))
	# (c) old stems coming up out of the ground at its foot into the body
	var nf := int(len * (0.25 if lo else 0.45))
	for i in nf:
		var zs := -1.0 if rng.randf() < 0.5 else 1.0
		var x := rng.randf_range(-len * 0.5 + 0.15, len * 0.5 - 0.15)
		var a := Vector3(x, -0.05, zs * (w - rng.randf_range(0.0, 0.05)))
		var c := Vector3(clampf(x + rng.randf_range(0.08, 0.25) * (-1.0 if rng.randf() < 0.5 else 1.0), -len * 0.5 + 0.1, len * 0.5 - 0.1), rng.randf_range(0.55, 0.95), zs * (w - 0.22))
		var mid := Vector3((a.x + c.x) * 0.5 + rng.randf_range(-0.05, 0.05), (a.y + c.y) * 0.45, zs * (w + rng.randf_range(0.0, 0.04)))
		var cb: B = chunks[_chunk_of(x, len, nch)]
		_cane(cb, _curve(a, mid, c, 8), rng.randf_range(0.022, 0.028), 0.016, canes[rng.randi() % canes.size()], rng, 0.07, 0.034, false, lo)
	# (d) berry clusters on short stalks out of the leaves
	var nclu := int(len * (1.6 if lo else 3.2))
	var s_b := 0.0
	for k in np:
		if (prof[k][0] as Vector2).y >= 0.4:
			s_b = cum[k]
			break
	for i in nclu:
		var x := rng.randf_range(-len * 0.5 + 0.12, len * 0.5 - 0.12)
		var hit: Array = on_body.call(x, rng.randf_range(s_b, total - s_b))
		var p: Vector3 = hit[0]
		var nn: Vector3 = hit[1]
		var knot := p + nn * rng.randf_range(0.08, 0.11) + Vector3.UP * 0.02
		cluster.call(chunks[_chunk_of(x, len, nch)], p - nn * 0.03, knot, rng.randi_range(3, 5))
	var hm := material()
	_chunked(out, chunks, hm, shadow, turn)
	WB._cards(out, Flora.shoot(0.11), Flora.material(), shadow, xf + lxf, cols + lcols, len, turn)
	WB._cards(out, _berry_mesh(), hm, shadow, bxf, bcols, len, turn)
	# charred hell-leaves lying at its foot, a little each side (evil_flora's burning leaf: its veins faintly alight)
	var fxf := []
	var fcols := []
	var nl := int(len * (5.0 if lo else 10.0))
	for i in nl:
		var zs := -1.0 if rng.randf() < 0.5 else 1.0
		var at := Vector3(rng.randf_range(-len * 0.5 + 0.05, len * 0.5 - 0.05), 0.004 + rng.randf() * 0.008, zs * (w - 0.02 + pow(rng.randf(), 2.0) * 0.35))
		var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
		fxf.append(Transform3D(bas.scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), at))
		fcols.append(Color.WHITE.darkened(rng.randf_range(0.0, 0.35)))
	var EF: GDScript = load("res://scripts/evil_flora.gd")
	WB._cards(out, _char_leaf(), EF.material(0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, fxf, fcols, len, turn)
	return out


# A thorny cane along pts (radius r0 tapering to r1) into `b`: hooked thorns every `every` metres or so, round it,
# `thorn` long on a cane 18 mm thick. `offs` (if given) is how far out of the leaves each point stands: no thorns are
# spent where it runs inside them.
static func _cane(b: B, pts: Array, r0: float, r1: float, col: Color, rng: RandomNumberGenerator, every: float, thorn: float, tip_cap: bool, lo: bool, offs := []) -> void:
	var n := pts.size()
	var radii := []
	for i in n:
		radii.append(lerpf(r0, r1, float(i) / (n - 1)))
	b.tube(pts, radii, 4 if lo else 6, m(col, CANE), {"cane": true, "cap1": tip_cap, "spin": rng.randf() * TAU})
	var lens := [0.0]
	for i in range(1, n):
		lens.append(float(lens[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var total: float = lens[n - 1]
	var at := every * rng.randf_range(0.3, 1.0)
	var k := 0
	var turn := rng.randf() * TAU
	var tc := m(THORN_ROOT, THORN)
	while at < total - 0.02:
		while k < n - 2 and float(lens[k + 1]) < at:
			k += 1
		var t := (at - float(lens[k])) / maxf(float(lens[k + 1]) - float(lens[k]), 1e-5)
		var inside := offs.size() == n and lerpf(float(offs[k]), float(offs[k + 1]), t) < -0.015
		if not inside:
			var p: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], t)
			var tg: Vector3 = ((pts[k + 1] as Vector3) - (pts[k] as Vector3)).normalized()
			var o := tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized().rotated(tg, turn)
			var rr := lerpf(r0, r1, at / total)
			b.thorn(p, tg, o, rr, thorn * rng.randf_range(0.8, 1.2) * clampf(rr / 0.018, 0.45, 1.2), tc, not lo)
		turn += 2.4 + rng.randf_range(-0.4, 0.4)
		at += every * rng.randf_range(0.7, 1.3) * (1.6 if lo else 1.0)


# An ember berry, about 2 cm across and a little longer (hung at 1.5-1.8x: a drupe as big as a bramble's), its stalk end at +y
static func _berry_mesh() -> ArrayMesh:
	if _meshes.has("berry"):
		return _meshes["berry"]
	var b := B.new()
	var col := m(Color.WHITE, BERRY)
	var sides := 6
	var rings := 3
	var rx := 0.0095
	var ry := 0.0115
	var pts := []
	for j in range(1, rings):
		var t := PI * j / rings
		var row := []
		for i in sides:
			var a := TAU * i / sides
			row.append(Vector3(sin(t) * cos(a) * rx, cos(t) * ry, sin(t) * sin(a) * rx))
		pts.append(row)
	var top := Vector3(0, ry, 0)
	var bot := Vector3(0, -ry, 0)
	var nn := func(p: Vector3) -> Vector3:
		return Vector3(p.x / (rx * rx), p.y / (ry * ry), p.z / (rx * rx)).normalized()
	var z := Vector2.ZERO
	for i in sides:
		var i1 := (i + 1) % sides
		var a: Vector3 = pts[0][i]
		var c: Vector3 = pts[0][i1]
		b.tri(top, a, c, Vector3.UP, nn.call(a), nn.call(c), col, col, col, z, z, z, (a + c + top) / 3.0)
		var a2: Vector3 = pts[rings - 2][i]
		var c2: Vector3 = pts[rings - 2][i1]
		b.tri(bot, a2, c2, Vector3.DOWN, nn.call(a2), nn.call(c2), col, col, col, z, z, z, (a2 + c2 + bot) / 3.0)
		for j in rings - 2:
			var p0: Vector3 = pts[j][i]
			var p1: Vector3 = pts[j][i1]
			var p2: Vector3 = pts[j + 1][i1]
			var p3: Vector3 = pts[j + 1][i]
			b.tri(p0, p1, p2, nn.call(p0), nn.call(p1), nn.call(p2), col, col, col, z, z, z, (p0 + p2) * 0.5)
			b.tri(p0, p2, p3, nn.call(p0), nn.call(p2), nn.call(p3), col, col, col, z, z, z, (p0 + p2) * 0.5)
	_meshes["berry"] = b.mesh()
	return _meshes["berry"]


# A charred leaf lying on the ground, curled a little (Flora's burning hell-leaf, kind 10, its veins faintly alight)
static func _char_leaf() -> ArrayMesh:
	return Flora.cached("hell_border_char_leaf", func(bag: Flora.Bag) -> void:
		bag.glow = 0.3
		bag.leaf(Vector3(0, 0, -0.055), Vector3(0, 0, 1), Vector3.UP, 0.11, 0.065, 10, Color(0.1, 0.08, 0.07), Color(0.22, 0.07, 0.05), 2, -0.35, 0.35)
		bag.glow = 0.0)


# ---- the obsidian and lava crags ----

# The ridge's shape, worked out once per piece: how far the face stands back at (x, y), its top, how hot it runs.
class Crag:
	var len := 12.0
	var tall := 8.0
	var zfront := 1.4
	var zback := -2.0
	var lean := 0.12
	var seed := 0
	var noise := FastNoiseLite.new()
	var fine := FastNoiseLite.new()
	var clefts := []   # [x, half width, depth, top, lava top (0: none)]
	var veins := []    # [Vector2 from, Vector2 to]

	func e(x: float, d := 1.6) -> float:
		return smoothstep(0.0, d, len * 0.5 - absf(x))

	func _h(i: int, j: int, k: int) -> float:
		return float(posmod(hash(Vector3i(i, j, seed + k)), 10007)) / 10007.0

	# Broken faces: random depths on a lattice `cx` x `cy`, each cell cut corner to corner into two flat triangles
	func facet(x: float, y: float, cx: float, cy: float, k: int) -> float:
		var gx := (x + len) / cx
		var gy := y / cy
		var i := floori(gx)
		var j := floori(gy)
		var fx := gx - i
		var fy := gy - j
		var v00 := _h(i, j, k)
		var v10 := _h(i + 1, j, k)
		var v01 := _h(i, j + 1, k)
		var v11 := _h(i + 1, j + 1, k)
		if _h(i, j, k + 99) < 0.5:
			if fx > fy:
				return v00 + (v10 - v00) * fx + (v11 - v10) * fy
			return v00 + (v01 - v00) * fy + (v11 - v01) * fx
		if fx + fy < 1.0:
			return v00 + (v10 - v00) * fx + (v01 - v00) * fy
		return v11 + (v01 - v11) * (1.0 - fx) + (v10 - v11) * (1.0 - fy)

	func depth(x: float, y: float) -> float:
		var k := e(x)
		var d := lean * y
		d += k * (1.5 * (facet(x, y, 1.15, 1.35, 0) - 0.5) + 0.4 * (facet(x, y, 0.5, 0.55, 7) - 0.5))
		d += k * 0.14 * noise.get_noise_2d(x * 0.5, y * 0.5)
		d += k * 0.035 * fine.get_noise_2d(x, y)
		for c in clefts:
			var a := absf(x - float(c[0])) / float(c[1])
			if a < 1.0:
				d += k * float(c[2]) * pow(1.0 - a, 1.5) * smoothstep(0.0, 0.4, y) * (1.0 - smoothstep(float(c[3]) - 1.2, float(c[3]), y))
		return clampf(d, -0.05, zfront - zback - 0.5)

	func top(x: float) -> float:
		return tall * lerpf(0.86, 0.64 + 0.16 * (0.5 + 0.5 * noise.get_noise_1d(x * 0.22 + 50.0)), e(x, 1.8))

	func heat(x: float, y: float) -> float:
		var h := 0.45 * (1.0 - smoothstep(0.0, 1.0, y))   # (the foot: the same at every end, so joins match)
		var k := e(x)
		for c in clefts:
			if float(c[4]) > 0.0:
				h = maxf(h, k * exp(-pow((x - float(c[0])) / (float(c[1]) * 0.8), 2.0)) * (1.0 - smoothstep(float(c[4]), float(c[4]) + 1.2, y)))
		for v in veins:
			var a: Vector2 = v[0]
			var b: Vector2 = v[1]
			var p := Vector2(x, y)
			var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1e-5), 0.0, 1.0)
			h = maxf(h, k * 0.95 * exp(-pow(p.distance_to(a.lerp(b, t)) / 0.4, 2.0)))
		return clampf(h, 0.0, 1.0)

	func at(x: float, y: float) -> Vector3:
		return Vector3(x, y, zfront - depth(x, y))


static func _crags(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var lo := q == 0
	var cr := Crag.new()
	cr.len = len
	cr.tall = tall
	cr.zfront = thick * 0.5 - clampf(thick * 0.15, 0.1, 0.8)
	cr.zback = -thick * 0.5
	cr.lean = clampf(thick * 0.24 / maxf(tall, 1.0), 0.04, 0.22)
	cr.seed = rng.randi()
	cr.noise.seed = cr.seed
	cr.noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	cr.noise.fractal_octaves = 3
	cr.noise.frequency = 0.5
	cr.fine.seed = cr.seed + 3
	cr.fine.frequency = 2.2
	for i in int(len / 6.0 * rng.randf_range(0.8, 1.3) + rng.randf()):
		var cx := rng.randf_range(-len * 0.5 + 2.2, len * 0.5 - 2.2)
		if len < 4.6:
			break
		cr.clefts.append([cx, rng.randf_range(0.35, 0.7), rng.randf_range(0.45, 0.9), rng.randf_range(3.5, maxf(3.6, cr.top(cx))),
				rng.randf_range(1.2, 3.0) if rng.randf() < 0.65 else 0.0])
	for i in int(len / 5.0):
		var a := Vector2(rng.randf_range(-len * 0.5 + 1.8, len * 0.5 - 1.8), rng.randf_range(0.5, 2.5))
		cr.veins.append([a, a + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(1.5, 3.5))])
	var basalt_c := base.lightened(0.08)
	var glass_c := base.darkened(0.55)
	var b := B.new()
	var rock := m(basalt_c, BASALT)
	# the face: a grid up from the foot to the top line, each point set back by depth()
	var step := 0.4 if lo else 0.17
	var nx := maxi(2, ceili(len / step)) + 1
	var ny := maxi(2, ceili(tall / step)) + 1
	var pts := []
	var hts := []
	var tops := []
	for i in nx:
		var x := -len * 0.5 + len * i / (nx - 1)
		var tp := cr.top(x)
		tops.append(tp)
		var row := []
		var hrow := []
		for j in ny:
			var y := tp * j / (ny - 1)
			row.append(cr.at(x, y))
			hrow.append(cr.heat(x, y))
		pts.append(row)
		hts.append(hrow)
	var nrm := []
	for i in nx:
		var row := []
		for j in ny:
			var a: Vector3 = pts[mini(i + 1, nx - 1)][j] - pts[maxi(i - 1, 0)][j]
			var c: Vector3 = pts[i][mini(j + 1, ny - 1)] - pts[i][maxi(j - 1, 0)]
			var nn := a.cross(c).normalized()
			if nn.z < 0.0:
				nn = -nn
			row.append(nn)
		nrm.append(row)
	for i in nx - 1:
		for j in ny - 1:
			var a: Vector3 = pts[i][j]
			var bb: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			var ua := Vector2(hts[i][j], 0)
			var ub := Vector2(hts[i + 1][j], 0)
			var uc := Vector2(hts[i + 1][j + 1], 0)
			var ud := Vector2(hts[i][j + 1], 0)
			var f: Vector3 = (nrm[i][j] as Vector3) + (nrm[i + 1][j + 1] as Vector3)
			b.tri(a, bb, c, nrm[i][j], nrm[i + 1][j], nrm[i + 1][j + 1], rock, rock, rock, ua, ub, uc, f)
			b.tri(a, c, d, nrm[i][j], nrm[i + 1][j + 1], nrm[i][j + 1], rock, rock, rock, ua, uc, ud, f)
	# the top: over the front's top edge, a jagged crest, back to the back face; the back plain and upright
	b.uv = Vector2.ZERO
	var crest := []
	for i in nx:
		var x := -len * 0.5 + len * i / (nx - 1)
		var a: Vector3 = pts[i][ny - 1]
		var tp: float = tops[i]
		var jag := cr.e(x, 1.8) * 0.4 * absf(cr.noise.get_noise_1d(x * 1.4 + 9.0)) * 2.0
		crest.append(Vector3(x, tp + 0.15 + jag, minf(a.z - 0.4, cr.zback + 0.2 + (a.z - 0.4 - cr.zback) * 0.6)))
	for i in nx - 1:
		var a: Vector3 = pts[i][ny - 1]
		var bb: Vector3 = pts[i + 1][ny - 1]
		var a2: Vector3 = crest[i]
		var b2: Vector3 = crest[i + 1]
		var ta: float = tops[i]
		var tb: float = tops[i + 1]
		b.quad(a, bb, b2, a2, rock, Vector3(0, 0.6, 0.8))
		b.quad(a2, b2, Vector3(bb.x, tb + 0.1, cr.zback), Vector3(a.x, ta + 0.1, cr.zback), rock, Vector3.UP)
		b.quad(Vector3(a.x, 0, cr.zback), Vector3(bb.x, 0, cr.zback), Vector3(bb.x, tb + 0.1, cr.zback), Vector3(a.x, ta + 0.1, cr.zback), rock, Vector3.FORWARD)
	for i in [0, nx - 1]:   # the ends: from the front's line straight back
		var f := Vector3(-1, 0, 0) if i == 0 else Vector3(1, 0, 0)
		b.uv = Vector2(0.0, 0.0)
		for j in ny - 1:
			var a: Vector3 = pts[i][j]
			var c: Vector3 = pts[i][j + 1]
			b.quad(a, c, Vector3(a.x, c.y, cr.zback), Vector3(a.x, a.y, cr.zback), rock, f)
		var t: Vector3 = pts[i][ny - 1]
		var tt: float = tops[i]
		var cc: Vector3 = crest[i]
		b.quad(t, cc, Vector3(t.x, cc.y, cr.zback + 0.001), Vector3(t.x, t.y, cr.zback), rock, f)
		b.flat(cc, Vector3(t.x, tt + 0.1, cr.zback), Vector3(t.x, cc.y, cr.zback + 0.001), rock, f)
	# obsidian spires along the top (none near the ends), tips no higher than the piece
	var x := -len * 0.5 + rng.randf_range(1.3, 2.0)
	while x < len * 0.5 - 1.3:
		var e := cr.e(x, 1.8)
		var tp := cr.top(x)
		var fz: float = cr.at(x, tp).z - 0.45
		for c in (2 if rng.randf() < 0.35 else 1):
			var bx := x + rng.randf_range(-0.25, 0.25)
			var base_p := Vector3(bx, tp - 0.6, lerpf(cr.zback + 0.35, fz, rng.randf_range(0.25, 0.95)))
			var up := Vector3(rng.randf_range(-0.28, 0.28), 1.0, rng.randf_range(-0.1, 0.35)).normalized()
			var tip_y := lerpf(tp + 0.4, tall * rng.randf_range(0.86, 1.0), e) * (1.0 if c == 0 else 0.92)
			var ln := maxf(0.6, (tip_y - base_p.y) / up.y)
			_shard(b, base_p, up, ln, rng.randf_range(0.5, 1.3), rng.randf_range(0.3, 0.75), m(_vary(glass_c, rng, 0.25), OBSIDIAN), rng, 5 if lo else 6)
		x += rng.randf_range(0.55, 1.2)
	# blades of obsidian jutting up and out of the face
	for i in int(len * rng.randf_range(2.6, 3.2) * (0.6 if lo else 1.0)):
		var bx := rng.randf_range(-len * 0.5 + 1.0, len * 0.5 - 1.0)
		var e := cr.e(bx)
		if e < 0.35:
			continue
		var by := rng.randf_range(0.3, cr.top(bx) * 0.82)
		var p := cr.at(bx, by)
		var n1 := (cr.at(bx + 0.15, by) - cr.at(bx - 0.15, by)).cross(cr.at(bx, by + 0.15) - cr.at(bx, by - 0.15)).normalized()
		if n1.z < 0.0:
			n1 = -n1
		var up := (n1 * rng.randf_range(0.15, 0.5) + Vector3.UP * rng.randf_range(0.6, 1.2) + Vector3(rng.randf_range(-0.35, 0.35), 0, 0)).normalized()
		var ln := rng.randf_range(0.8, 2.4) * (0.6 + 0.4 * e)
		var base_p := p - n1 * 0.6
		var tipz := base_p.z + up.z * ln
		if tipz > thick * 0.5 - 0.08:
			ln *= (thick * 0.5 - 0.08 - base_p.z) / maxf(tipz - base_p.z, 0.01)
		if ln < 0.4:
			continue
		_shard(b, base_p, up, ln, rng.randf_range(0.4, 1.1), rng.randf_range(0.12, 0.35), m(_vary(glass_c, rng, 0.25), OBSIDIAN), rng, 5)
	# basalt columns against the foot, stepped down toward the front
	for i in int(len / 7.0 + rng.randf() * 0.8):
		var cx := rng.randf_range(-len * 0.5 + 2.0, len * 0.5 - 2.0)
		if cr.e(cx) < 0.6:
			continue
		var c0 := cr.at(cx, 0.0)
		var col_c := basalt_c.darkened(0.12)
		b.uv = Vector2(0.12, 0.0)
		for gx in range(-2, 3):
			for gz in range(0, 3):
				if rng.randf() < 0.25:
					continue
				var px := cx + (gx + 0.5 * (gz % 2)) * 0.52
				var pz := c0.z - 0.3 + gz * 0.45
				if pz > thick * 0.5 - 0.3 or absf(px) > len * 0.5 - 1.2:
					continue
				var front := clampf(float(gz) / 2.0, 0.0, 1.0)
				var h := rng.randf_range(0.6, 2.4) * (1.0 - 0.55 * front) * (1.0 - 0.15 * absf(gx))
				_column(b, Vector3(px, 0.0, pz), rng.randf_range(0.25, 0.3), h, Vector2(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.1, 0.25)), m(_vary(col_c, rng, 0.1), BASALT), rng)
	# lava down the clefts that have it, into a pool at the foot; and a pool or two besides
	var pools := []
	for c in cr.clefts:
		if float(c[4]) <= 0.0:
			continue
		var cx: float = c[0]
		var ltop: float = c[4]
		var n := maxi(4, ceili(ltop / 0.2))
		var rows := []
		for k in n + 1:
			var y := ltop * (1.0 - float(k) / n) + 0.02 * float(k) / n
			var mid := cr.at(cx + 0.04 * sin(y * 2.3), y) + Vector3(0, 0, 0.035)
			if k == 0:
				mid.z -= 0.15
			var ww := lerpf(0.14, 0.34, float(k) / n)
			rows.append([mid - Vector3(ww * 0.5, 0, 0), mid, mid + Vector3(ww * 0.5, 0, 0)])
		var lava := m(Color.WHITE, LAVA)
		for k in n:
			for s in 2:
				var a: Vector3 = rows[k][s]
				var bb: Vector3 = rows[k][s + 1]
				var cc: Vector3 = rows[k + 1][s + 1]
				var d: Vector3 = rows[k + 1][s]
				var ua := Vector2(0.55 if s == 0 else 1.0, 0)
				var ub := Vector2(1.0 if s == 0 else 0.55, 0)
				var f := (bb - a).cross(d - a)
				if f.z < 0.0:
					f = -f
				b.tri(a, bb, cc, f.normalized(), f.normalized(), f.normalized(), lava, lava, lava, ua, ub, ub, f)
				b.tri(a, cc, d, f.normalized(), f.normalized(), f.normalized(), lava, lava, lava, ua, ub, ua, f)
		pools.append(Vector3(cx, 0.0, cr.at(cx, 0.0).z + 0.12))
	for i in rng.randi_range(0, 2) if len >= 6.0 else 0:
		var px := rng.randf_range(-len * 0.5 + 2.0, len * 0.5 - 2.0)
		pools.append(Vector3(px, 0.0, cr.at(px, 0.0).z + rng.randf_range(0.05, 0.2)))
	for p: Vector3 in pools:
		var rx := rng.randf_range(0.6, 1.25) * clampf(cr.e(p.x, 2.5) + 0.3, 0.4, 1.0)
		var rz := minf(rng.randf_range(0.45, 0.9), thick * 0.5 - 0.04 - p.z)
		if rz > 0.15:
			_pool(b, p, rx, rz, rng)
	# scree: obsidian chips and basalt lumps fallen at the foot, a few big slabs of glass
	for i in int(len * (2.0 if lo else 3.6)):
		var sx := rng.randf_range(-len * 0.5 + 0.3, len * 0.5 - 0.3)
		var fz: float = cr.at(sx, 0.0).z
		var room := thick * 0.5 - fz
		var big := rng.randf() < 0.06
		var s := rng.randf_range(0.5, 1.2) if big else rng.randf_range(0.1, 0.45) * (0.5 + 0.5 * pow(rng.randf(), 2.0) + 0.3)
		var sz := fz + rng.randf_range(-0.2, maxf(room - s * 0.5, 0.0))
		if sz + s * 0.4 > thick * 0.5:
			continue
		var at := Vector3(sx, 0.0, sz)
		if big or rng.randf() < 0.55:
			var up := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
			_shard(b, at - up * s * 0.25 + Vector3(0, -0.04, 0), up, s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.6, 1.0), s * rng.randf_range(0.35, 0.7), m(_vary(glass_c, rng, 0.3), OBSIDIAN), rng, 4)
		else:
			var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
			b.uv = Vector2(0.15, 0.0)
			_chunk(b, at + Vector3(0, s * 0.18, 0), Vector3(s * rng.randf_range(1.0, 1.5), s * rng.randf_range(0.55, 0.85), s), bas, m(_vary(basalt_c, rng, 0.15), BASALT), rng)
	out.append([b.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	return out


static func _vary(c: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	var v := rng.randf_range(1.0 - amount, 1.0 + amount)
	return Color(clampf(c.r * v * rng.randf_range(0.96, 1.04), 0.0, 1.0), clampf(c.g * v, 0.0, 1.0), clampf(c.b * v * rng.randf_range(0.95, 1.06), 0.0, 1.0), c.a)


# A blade of obsidian from `base` (buried a little) along `up`, `ln` long, `wid` x `thin` across: an irregular section
# narrowing through a kink to a chisel edge and a point. Every face flat, its UV the metres across that face from the
# corner it broke from (the shader's ripple rings).
static func _shard(b: B, base: Vector3, up: Vector3, ln: float, wid: float, thin: float, col: Color, rng: RandomNumberGenerator, sides := 5) -> void:
	up = up.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized().rotated(up, rng.randf_range(-0.6, 0.6))
	var fwd := side.cross(up).normalized()
	var sec := []
	for k in sides:
		var a := TAU * (k + rng.randf_range(-0.28, 0.28)) / sides
		var rr := rng.randf_range(0.72, 1.0)
		sec.append(Vector2(cos(a) * rr * wid * 0.5, sin(a) * rr * thin * 0.5))
	var lv := [[-0.15, Vector2(1.0, 1.0), Vector2.ZERO],
			[rng.randf_range(0.35, 0.55), Vector2(rng.randf_range(0.72, 0.95), rng.randf_range(0.75, 1.0)), Vector2(rng.randf_range(-0.12, 0.12) * wid, rng.randf_range(-0.1, 0.1) * thin)],
			[rng.randf_range(0.7, 0.85), Vector2(rng.randf_range(0.28, 0.5), rng.randf_range(0.2, 0.45)), Vector2(rng.randf_range(-0.2, 0.2) * wid, rng.randf_range(-0.15, 0.15) * thin)]]
	var rings := []
	for l in lv:
		var ring := []
		var sc: Vector2 = l[1]
		var o: Vector2 = l[2]
		for s: Vector2 in sec:
			ring.append(base + up * (float(l[0]) * ln) + side * (s.x * sc.x + o.x) + fwd * (s.y * sc.y + o.y))
		rings.append(ring)
	var apex := base + up * ln + side * (rng.randf_range(-0.25, 0.25) * wid) + fwd * (rng.randf_range(-0.2, 0.2) * thin)
	for li in 2:
		var axis := base + up * ln * (0.2 + 0.4 * li)
		for k in sides:
			var k1 := (k + 1) % sides
			var a: Vector3 = rings[li][k]
			var bb: Vector3 = rings[li][k1]
			var c: Vector3 = rings[li + 1][k1]
			var d: Vector3 = rings[li + 1][k]
			var face := (a + bb + c + d) * 0.25 - axis
			var imp: Vector3 = [a, bb, c, d][rng.randi() % 4]
			_glass(b, a, bb, c, face, imp, col)
			_glass(b, a, c, d, face, imp, col)
	var top_axis := base + up * ln * 0.85
	for k in sides:
		var k1 := (k + 1) % sides
		var a: Vector3 = rings[2][k]
		var bb: Vector3 = rings[2][k1]
		_glass(b, a, bb, apex, (a + bb) * 0.5 - top_axis + up * 0.05, a if rng.randf() < 0.5 else bb, col)
	for k in range(1, sides - 1):
		_glass(b, rings[0][0], rings[0][k], rings[0][k + 1], -up, rings[0][0], col)


static func _glass(b: B, p0: Vector3, p1: Vector3, p2: Vector3, face: Vector3, imp: Vector3, col: Color) -> void:
	var f := (p1 - p0).cross(p2 - p0)
	if f.length() < 1e-10:
		return
	f = f.normalized()
	if f.dot(face) < 0.0:
		f = -f
	var t1 := f.cross(Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := f.cross(t1)
	b.tri(p0, p1, p2, f, f, f, col, col, col, Vector2((p0 - imp).dot(t1), (p0 - imp).dot(t2)), Vector2((p1 - imp).dot(t1), (p1 - imp).dot(t2)),
			Vector2((p2 - imp).dot(t1), (p2 - imp).dot(t2)), f)


# A basalt column: six-sided (a little irregular), from under the ground to h, its top cut on a slight slant
static func _column(b: B, foot: Vector3, r: float, h: float, tilt: Vector2, col: Color, rng: RandomNumberGenerator) -> void:
	var bot := []
	var top := []
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.12, 0.12)
		var rr := r * rng.randf_range(0.88, 1.06)
		var p := Vector2(cos(a) * rr, sin(a) * rr)
		bot.append(foot + Vector3(p.x, -0.1, p.y))
		top.append(foot + Vector3(p.x, h + p.x * tilt.x + p.y * tilt.y, p.y))
	for k in 6:
		var k1 := (k + 1) % 6
		var mid: Vector3 = ((bot[k] as Vector3) + (bot[k1] as Vector3)) * 0.5 - foot
		mid.y = 0.0
		b.facet(bot[k], bot[k1], top[k1], col, mid, b.uv, b.uv, b.uv)
		b.facet(bot[k], top[k1], top[k], col, mid, b.uv, b.uv, b.uv)
	for k in range(1, 5):
		b.facet(top[0], top[k], top[k + 1], col, Vector3.UP, b.uv, b.uv, b.uv)


# A pool of lava on the ground round c (rx along the run, rz across): its outline wavers; UV.x 0 at its crusted rim, 1
# in its heart, which stands a couple of centimetres proud.
static func _pool(b: B, c: Vector3, rx: float, rz: float, rng: RandomNumberGenerator) -> void:
	var n := 14
	var rim := []
	var mid := []
	for k in n:
		var a := TAU * k / n
		var rr := rng.randf_range(0.78, 1.08)
		var p := Vector3(cos(a) * rx * rr, 0.0, sin(a) * rz * rr)
		rim.append(c + p + Vector3(0, 0.012, 0))
		mid.append(c + p * rng.randf_range(0.5, 0.65) + Vector3(0, 0.026, 0))
	var cen := c + Vector3(0, 0.032, 0)
	var col := m(Color.WHITE, LAVA)
	var u0 := Vector2(0.0, 0)
	var u1 := Vector2(0.6, 0)
	var u2 := Vector2(1.0, 0)
	for k in n:
		var k1 := (k + 1) % n
		b.tri(rim[k], rim[k1], mid[k1], Vector3.UP, Vector3.UP, Vector3.UP, col, col, col, u0, u0, u1, Vector3.UP)
		b.tri(rim[k], mid[k1], mid[k], Vector3.UP, Vector3.UP, Vector3.UP, col, col, col, u0, u1, u1, Vector3.UP)
		b.tri(mid[k], mid[k1], cen, Vector3.UP, Vector3.UP, Vector3.UP, col, col, col, u1, u1, u2, Vector3.UP)


const ICO_V := [Vector3(-1, 1.618, 0), Vector3(1, 1.618, 0), Vector3(-1, -1.618, 0), Vector3(1, -1.618, 0), Vector3(0, -1, 1.618),
		Vector3(0, 1, 1.618), Vector3(0, -1, -1.618), Vector3(0, 1, -1.618), Vector3(1.618, 0, -1), Vector3(1.618, 0, 1),
		Vector3(-1.618, 0, -1), Vector3(-1.618, 0, 1)]
const ICO_F := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]


# A broken lump of rock round c, `s` big, turned by bas: a knocked-about icosahedron, flat underneath; 20 flat faces
static func _chunk(b: B, c: Vector3, s: Vector3, bas: Basis, col: Color, rng: RandomNumberGenerator) -> void:
	var v := []
	for p: Vector3 in ICO_V:
		var d := p.normalized() * 0.5 * rng.randf_range(0.75, 1.12)
		d.y = maxf(d.y, -0.3)
		v.append(c + bas * Vector3(d.x * s.x, d.y * s.y, d.z * s.z))
	for f: Array in ICO_F:
		var a: Vector3 = v[f[0]]
		var bb: Vector3 = v[f[1]]
		var cc: Vector3 = v[f[2]]
		b.facet(a, bb, cc, col, (a + bb + cc) / 3.0 - c, b.uv, b.uv, b.uv)


# ---- the iron spikes and bones ----

const RUBBLE_COLS := [Color(0.28, 0.19, 0.13), Color(0.17, 0.15, 0.14), Color(0.36, 0.24, 0.14), Color(0.55, 0.47, 0.2), Color(0.12, 0.1, 0.1)]


static func _bones(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var lo := q == 0
	var DDs: GDScript = load("res://scripts/demon_den.gd")
	var DSs: GDScript = load("res://scripts/den_skull.gd")
	var BBs: GDScript = load("res://scripts/bone_bridge.gd")
	var b := B.new()
	var k := {}   # the Den's buckets (bone, tooth, soot): its skulls and bones in its own materials
	var w := thick * 0.5
	var iron_c := base.darkened(0.25) if own else base
	var iron := m(iron_c, IRON)
	var pl := minf(clampf(thick * 0.5, 0.2, 0.5), len * 0.25)   # a half pier's length along the run
	var bank_h := clampf(tall * 0.1, 0.16, 0.42)
	var pier_h := clampf(tall * 0.42, bank_h + 0.5, 2.0)
	var cap_t := 0.1
	var x_a := -len * 0.5 + pl
	var x_b := len * 0.5 - pl
	var span := x_b - x_a
	var y_b := bank_h + 0.2
	var y_t1 := maxf(tall - 0.62, y_b + 0.5)
	var y_t2 := maxf(y_t1 - 0.28, y_b + 0.25)
	var rail_h := 0.045
	# ---- the bank of rubble (between the piers), lumpy, charred at its foot (the shader)
	var bprof := [Vector2(-w, 0.0), Vector2(-w * 0.72, bank_h * 0.5), Vector2(-w * 0.36, bank_h * 0.9), Vector2(0.0, bank_h),
			Vector2(w * 0.36, bank_h * 0.92), Vector2(w * 0.72, bank_h * 0.52), Vector2(w, 0.0)]
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 2.0
	var bxs := []
	var nbx := maxi(2, ceili((span + 0.06) / (0.2 if lo else 0.14)))
	for i in nbx + 1:
		bxs.append(x_a - 0.03 + (span + 0.06) * i / nbx)
	var bgrid := []
	for xx: float in bxs:
		var row := []
		for kk in bprof.size():
			var p: Vector2 = bprof[kk]
			var lump := 0.0 if (kk == 0 or kk == bprof.size() - 1) else noise.get_noise_2d(xx * 1.3, kk * 3.1) * 0.05 * minf(1.0, bank_h / 0.3)
			row.append(Vector3(xx, maxf(p.y + lump, 0.0), p.x + lump * signf(p.x) * 0.5))
		bgrid.append(row)
	var rub := m(Color(0.26, 0.18, 0.13), RUBBLE)
	var npf := bprof.size()
	for i in bxs.size() - 1:
		for kk in npf - 1:
			var a: Vector3 = bgrid[i][kk]
			var bb: Vector3 = bgrid[i + 1][kk]
			var c: Vector3 = bgrid[i + 1][kk + 1]
			var d: Vector3 = bgrid[i][kk + 1]
			var pn: Vector2 = (bprof[kk + 1] as Vector2) - (bprof[kk] as Vector2)
			var f := Vector3(0, absf(pn.x), -pn.y * signf(pn.x) if pn.x != 0.0 else 0.0)
			b.facet(a, bb, c, rub, f)
			b.facet(a, c, d, rub, f)
	for i in [0, bxs.size() - 1]:
		var f := Vector3(-1 if i == 0 else 1, 0, 0)
		for kk in range(1, npf - 1):
			b.flat(bgrid[i][0], bgrid[i][kk], bgrid[i][kk + 1], rub, f)
	# rubble on the bank and along its toes: knocked-about lumps, some crusted with sulphur
	var bank_y := func(z: float) -> float:
		var az := absf(z)
		for kk in range(3, npf - 1):
			var p0: Vector2 = bprof[kk]
			var p1: Vector2 = bprof[kk + 1]
			if az <= p1.x:
				return lerpf(p0.y, p1.y, (az - p0.x) / maxf(p1.x - p0.x, 1e-4))
		return 0.0
	for i in int(span * (7.0 if lo else 13.0)):
		var rx := rng.randf_range(x_a + 0.04, x_b - 0.04)
		var rz := rng.randf_range(-w + 0.04, w - 0.04)
		var s := rng.randf_range(0.05, 0.2) * (1.6 if rng.randf() < 0.12 else 1.0)
		var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
		var c: Color = RUBBLE_COLS[rng.randi() % RUBBLE_COLS.size()]
		_chunk(b, Vector3(rx, float(bank_y.call(rz)) + s * 0.12, rz), Vector3(s * rng.randf_range(0.9, 1.4), s * rng.randf_range(0.55, 0.9), s), bas, m(_vary(c, rng, 0.15), RUBBLE), rng)
	# ---- the half piers at each end: rough brimstone blocks the piece's full thickness, a slab on top
	var block_c := Color(0.2, 0.16, 0.14)
	var supports := []   # where chains and brackets may hang from: [x of the face, which way it faces]
	for sx: float in [-1.0, 1.0]:
		var x_end := sx * len * 0.5
		var x_in := sx * (len * 0.5 - pl)
		var c_mid := (x_end + x_in) * 0.5
		var plinth_h := minf(0.22, pier_h * 0.2)
		b.box(Vector3((x_end + x_in - sx * 0.015) * 0.5, plinth_h * 0.5, 0), Vector3(pl - 0.015, plinth_h, thick - 0.03), m(block_c.darkened(0.1), BLOCK), Basis(), [2])
		b.box(Vector3((x_end + x_in - sx * 0.04) * 0.5, (plinth_h + pier_h) * 0.5, 0), Vector3(pl - 0.04, pier_h - plinth_h, thick - 0.08), m(block_c, BLOCK), Basis(), [2, 3])
		b.uv = Vector2.ZERO
		b.box(Vector3(c_mid, pier_h + cap_t * 0.5, 0), Vector3(pl, cap_t, thick), m(block_c.lightened(0.05), BASALT))
		supports.append([x_in - sx * 0.04, -sx])
		var roll := rng.randf()
		if roll < 0.45:
			var v := rng.randi() % 5
			var bas := Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)) * Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.12))
			var lowp: Vector3 = DSs.on_surface(bas.inverse() * Vector3.DOWN, v)
			DSs.skull(k, Transform3D(bas, Vector3(c_mid, pier_h + cap_t, rng.randf_range(-0.08, 0.1)) - bas * lowp), 1.0, v)
		elif roll < 0.8:
			var top := Vector3(c_mid, pier_h + cap_t, 0)
			b.box(top + Vector3(0, 0.04, 0), Vector3(0.09, 0.08, 0.09), iron)
			_spear(b, top + Vector3(0, 0.07, 0), 0.32, 0.1, 0.022, iron)
	# ---- posts, every ~2 m
	var nb := maxi(1, roundi(span / 2.0))
	var posts := []
	for i in range(1, nb):
		posts.append(x_a + span * i / nb)
	for px: float in posts:
		var y0 := bank_h - 0.25
		var yt := tall - 0.3
		b.box(Vector3(px, (y0 + yt) * 0.5, 0), Vector3(0.065, yt - y0, 0.065), iron, Basis(), [2])
		b.box(Vector3(px, yt + 0.02, 0), Vector3(0.09, 0.04, 0.09), iron)
		_spear(b, Vector3(px, yt + 0.03, 0), 0.27, 0.085, 0.02, iron)
		for s2: float in [-1.0, 1.0]:   # two short side prongs, splayed
			_spike(b, Vector3(px + s2 * 0.03, yt + 0.03, 0), Basis(Vector3.BACK, -s2 * 0.42), 0.012, 0.13, iron)
		supports.append([px + 0.0325, 1.0])
		supports.append([px - 0.0325, -1.0])
	# ---- rails
	for y in [y_b, y_t2, y_t1]:
		b.box(Vector3((x_a + x_b) * 0.5, y, 0), Vector3(span + 0.14, rail_h, 0.016), iron)
	# ---- pickets: spears, spikes, every fourth twisted, a snapped one, a gap, tips bent this way and that; skulls
	var sp := 0.125
	var npk := maxi(1, int(floor(span / sp)))
	var sp2 := span / npk
	var picks := []   # [x, tip height, kind]
	for i in npk:
		var px := x_a + sp2 * (i + 0.5)
		var near_post := false
		for pp: float in posts:
			if absf(px - pp) < 0.06:
				near_post = true
		if near_post:
			continue
		var roll := rng.randf()
		var kind := "spear" if roll < 0.62 else ("spike" if roll < 0.9 else ("broken" if roll < 0.97 else "gone"))
		picks.append([px, tall - 0.03 - rng.randf_range(0.0, 0.16), kind, i % 4 == 2])
	# skulls on a few of them, apart from each other
	var nsk := roundi(len / 6.0 * rng.randf_range(0.8, 2.2))
	var tries := 0
	while nsk > 0 and tries < 30 and picks.size() > 2:
		tries += 1
		var pi := rng.randi_range(1, picks.size() - 2)
		var ok := (picks[pi][2] as String) in ["spear", "spike"]
		for j in range(maxi(0, pi - 4), mini(picks.size(), pi + 5)):
			if picks[j][2] == "skull":
				ok = false
		if ok:
			picks[pi][2] = "skull"
			nsk -= 1
	for i in picks.size():
		var px: float = picks[i][0]
		var h: float = picks[i][1]
		var kind: String = picks[i][2]
		if kind == "gone":
			continue
		var y0 := bank_h - 0.25
		var twisted: bool = picks[i][3]
		if twisted:
			var ya := (y_b + y_t2) * 0.5 - 0.12
			var yb := (y_b + y_t2) * 0.5 + 0.12
			b.box(Vector3(px, (y0 + ya) * 0.5, 0), Vector3(0.02, ya - y0, 0.02), iron, Basis(), [2, 3])
			var tp := []
			var tr := []
			var segs := 12 if lo else 24
			for s in segs + 1:
				tp.append(Vector3(px, lerpf(ya, yb, float(s) / segs), 0))
				tr.append(0.01 * sqrt(2.0))
			b.tube(tp, tr, 4, iron, {"hard": true, "twist": TAU * 1.5, "spin": PI * 0.25, "side": Vector3.RIGHT})
			b.box(Vector3(px, (yb + y_t1) * 0.5, 0), Vector3(0.02, y_t1 - yb, 0.02), iron, Basis(), [2, 3])
		else:
			b.box(Vector3(px, (y0 + y_t1) * 0.5, 0), Vector3(0.02, y_t1 - y0, 0.02), iron, Basis(), [2, 3])
		# above the top rail: bent a little, as the years have
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.035, 0.035)) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03))
		if kind == "skull":
			lean = Basis()
		var pivot := Vector3(px, y_t1, 0)
		var head := 0.0
		match kind:
			"spear":
				head = 0.16
			"spike", "skull":
				head = 0.12
			"broken":
				h = y_t1 + rng.randf_range(0.12, 0.4)
		var up_len := h - head - y_t1
		b.box(pivot + lean * Vector3(0, up_len * 0.5, 0), Vector3(0.02, up_len, 0.02), iron, lean, [2] if kind == "broken" else [2, 3])
		var neck := pivot + lean * Vector3(0, up_len, 0)
		match kind:
			"spear":
				b.box(neck + lean * Vector3(0, 0.0, 0), Vector3(0.032, 0.022, 0.032), iron, lean)
				_spear(b, neck + lean * Vector3(0, 0.008, 0), head, 0.055, 0.014, iron, lean)
			"spike":
				_spike(b, neck, lean, 0.01, head, iron)
			"skull":
				_spike(b, neck, Basis(), 0.01, head, iron)
				var v := rng.randi() % 5
				var bas := Basis(Vector3.UP, rng.randf_range(-0.55, 0.55)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.15)) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
				var up_in := bas.inverse() * Vector3.UP
				var crown: Vector3 = DSs.on_surface(up_in, v)
				var xf := Transform3D(bas, Vector3(px, h - 0.055, 0) - bas * crown)
				DSs.skull(k, xf, 1.0, v)
				DDs._skull_cracks(k, xf, 1.0, v, up_in, rng.randf() * 10.0)
			"broken":
				# (snapped: a slanted, torn end)
				var t := neck
				b.flat(t + lean * Vector3(-0.01, 0.0, -0.01), t + lean * Vector3(0.01, 0.025, -0.01), t + lean * Vector3(0.01, 0.025, 0.01), iron, lean * Vector3(-0.5, 1, 0))
				b.flat(t + lean * Vector3(-0.01, 0.0, -0.01), t + lean * Vector3(0.01, 0.025, 0.01), t + lean * Vector3(-0.01, 0.0, 0.01), iron, lean * Vector3(-0.5, 1, 0))
				b.box(t + lean * Vector3(0, 0.0125, 0), Vector3(0.02, 0.025, 0.02), iron, lean, [2, 3])
	# ---- the frieze: a ring between every two pickets (not across a post or a gap)
	var ring_r := minf(sp2 * 0.5 - 0.012, (y_t1 - y_t2) * 0.5 - 0.03)
	for i in picks.size() - 1:
		var xa: float = picks[i][0]
		var xb2: float = picks[i + 1][0]
		if picks[i][2] == "gone" or picks[i + 1][2] == "gone" or xb2 - xa > sp2 * 1.5 or ring_r < 0.02:
			continue
		b.link(Vector3((xa + xb2) * 0.5, (y_t1 + y_t2) * 0.5, 0), Vector3.RIGHT, Vector3.UP, ring_r * 2.0, ring_r * 2.0, 0.0055, iron, 8 if lo else 10, 3)
	# ---- forged scrolls: stays from each post down to the bank front and back, brackets under the top rail
	var flat_bar := {"hard": true, "sq": Vector2(0.016, 0.005) / 0.7071, "spin": PI * 0.25}
	for px: float in posts:
		if w < 0.2:
			break
		for sz: float in [-1.0, 1.0]:
			var yt := y_t2 - 0.04
			var yf := bank_h - 0.06
			var zf := w - 0.1
			var arc := []
			for i in 11:
				var ph := PI * 0.5 * i / 10.0
				arc.append(Vector3(px, yf + (yt - yf) * cos(ph), sz * (0.0325 + (zf - 0.0325) * sin(ph))))
			var o := flat_bar.duplicate()
			o["side"] = Vector3.RIGHT
			b.tube(arc, _ones(arc.size()), 4, iron, o)
			# the volute between it and the post
			var r0 := minf(0.13, (yt - yf) * 0.3)
			var cv := Vector3(px, yt - r0 - 0.03, sz * (0.0325 + r0))
			var curl := _curl(cv, Vector3(0, 0, -sz), Vector3.UP, r0, r0 * 0.18, 1.3, 14 if lo else 20)
			b.tube(curl, _ones(curl.size()), 4, iron, o)
	var bracket := func(px: float, sx: float) -> void:
		var rb := minf(0.17, (y_t2 - y_b) * 0.4)
		var yr := y_t2 - rail_h * 0.5 - 0.004
		var pts := []
		for i in 9:
			var ph := PI * 0.5 * i / 8.0
			pts.append(Vector3(px + sx * sin(ph) * rb, yr - cos(ph) * rb, 0))
		var tip: Vector3 = pts[8]
		var c1 := _curl(tip + Vector3(-sx * 0.03, -0.03, 0), Vector3(sx, 1, 0).normalized(), Vector3(sx, -1, 0).normalized(), 0.03 * sqrt(2.0), 0.008, 0.85, 8)
		var o := {"hard": true, "sq": Vector2(0.012, 0.0045) / 0.7071, "spin": PI * 0.25, "side": Vector3.BACK}
		b.tube(pts, _ones(pts.size()), 4, iron, o)
		b.tube(c1, _ones(c1.size()), 4, iron, o)
	for s2 in supports:
		bracket.call(float(s2[0]), float(s2[1]))
	# ---- chains sagging between supports, on the front of the bars
	var stops := [x_a - 0.04] + posts + [x_b + 0.04]
	var nchain := rng.randi_range(0, 2) if len <= 7.0 else roundi(len / 6.0 * rng.randf_range(0.6, 1.4))
	var used := {}
	for i in nchain:
		var si := rng.randi_range(0, stops.size() - 2)
		if used.has(si):
			continue
		used[si] = true
		var xa: float = float(stops[si]) + (0.0 if si == 0 else 0.0325)
		var xb2: float = float(stops[si + 1]) - (0.0 if si + 1 == stops.size() - 1 else 0.0325)
		var yc := rng.randf_range(y_b + 0.5, y_t2 - 0.12)
		var sag := minf(rng.randf_range(0.18, 0.4), yc - y_b - 0.15)
		var a := Vector3(xa, yc, 0.045)
		var c := Vector3(xb2, yc + rng.randf_range(-0.12, 0.12), 0.045)
		_chain(b, a, c, sag, iron, lo)
	# ---- bones: a rib cage propped against the bars, long bones jammed through them or lying on the bank
	var bone_st: SurfaceTool = DDs._st(k, "bone")
	if span > 1.4 and rng.randf() < clampf(len / 9.0, 0.35, 0.85):
		# lying on its back on the bank in front of the bars, its spine along the run, the ribs arching up
		var rx := rng.randf_range(x_a + 0.4, x_b - 0.4)
		var lie := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0) * (1.0 if rng.randf() < 0.5 else -1.0), Vector3(0, 1, 0))
		if lie.determinant() < 0.0:
			lie = Basis(Vector3(0, 0, -1), lie.y, Vector3(0, 1, 0))
		var bas := (Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, -0.1)) * lie).scaled(Vector3.ONE * 1.35)   # (a big one)
		var rz := minf(w * 0.5, 0.2)
		_ribcage(DDs, BBs, bone_st, Transform3D(bas, Vector3(rx, float(bank_y.call(rz)) - 0.045, rz)), rng)
	for i in roundi(len / 6.0 * rng.randf_range(1.0, 2.6)):
		if picks.size() < 3:
			break
		var col: Color = (DSs.OLD as Color).lerp(DSs.PALE, rng.randf_range(0.2, 0.6))
		if rng.randf() < 0.3:
			col = col.lerp(Color(0.24, 0.19, 0.14), 0.5)
		var ln := rng.randf_range(0.38, 0.47)
		if rng.randf() < 0.6:
			var pi := rng.randi_range(0, picks.size() - 2)
			var gx: float = (float(picks[pi][0]) + float(picks[pi + 1][0])) * 0.5
			var d := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12), 1.0).normalized()
			var c := Vector3(gx, y_b + rail_h * 0.5 + 0.017, rng.randf_range(-0.05, 0.05))
			BBs._strut(bone_st, c - d * ln * 0.5, c + d * ln * 0.5, 0.0135, col, Vector3.UP)
		else:
			var c := Vector3(rng.randf_range(x_a + 0.3, x_b - 0.3), 0.0, rng.randf_range(-w * 0.6, w * 0.6))
			c.y = float(bank_y.call(c.z)) + 0.008
			var d := Vector3(cos(rng.randf() * TAU), rng.randf_range(-0.1, 0.1), sin(rng.randf() * TAU)).normalized()
			BBs._strut(bone_st, c - d * ln * 0.5, c + d * ln * 0.5, 0.0135, col, Vector3.UP)
	out.append([b.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	var names: Array = k.keys()
	names.sort()
	for nm: String in names:
		var st: SurfaceTool = k[nm]
		st.generate_normals()
		st.index()
		var mesh := st.commit()
		if mesh.get_surface_count() > 0:
			out.append([mesh, DDs.part_material(nm, lo), shadow, Transform3D(turn, Vector3.ZERO)])
	return out


static func _ones(n: int) -> Array:
	var a := []
	a.resize(n)
	a.fill(1.0)
	return a


# A spearhead standing on `at` (turned by bas): a flat diamond `hgt` tall, `wid` across (x) and `th` thick (z), its
# widest a third of the way up; 8 flat faces
static func _spear(b: B, at: Vector3, hgt: float, wid: float, th: float, col: Color, bas := Basis()) -> void:
	var y := hgt * 0.36
	var ring := [at + bas * Vector3(wid * 0.5, y, 0), at + bas * Vector3(0, y, th * 0.5), at + bas * Vector3(-wid * 0.5, y, 0), at + bas * Vector3(0, y, -th * 0.5)]
	var tip := at + bas * Vector3(0, hgt, 0)
	var foot := at + bas * Vector3(0, -0.004, 0)
	var mid := at + bas * Vector3(0, y, 0)
	for k in 4:
		var k1 := (k + 1) % 4
		var a: Vector3 = ring[k]
		var c: Vector3 = ring[k1]
		var out := (a + c) * 0.5 - mid
		b.facet(a, c, tip, col, out + bas * Vector3(0, 0.1, 0) * th)
		b.facet(a, c, foot, col, out - bas * Vector3(0, 0.1, 0) * th)


# A plain square spike: `half` across at its foot `at`, a point `hgt` up (turned by bas); 4 faces
static func _spike(b: B, at: Vector3, bas: Basis, half: float, hgt: float, col: Color) -> void:
	var tip := at + bas * Vector3(0, hgt, 0)
	var c := [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)]
	for k in 4:
		var a: Vector3 = at + bas * (c[k] as Vector3)
		var d: Vector3 = at + bas * (c[(k + 1) % 4] as Vector3)
		b.facet(a, d, tip, col, (a + d) * 0.5 - at)


# A chain from a to c, sagging `sag` in the middle: oval links, each turned a quarter from the last
static func _chain(b: B, a: Vector3, c: Vector3, sag: float, col: Color, lo: bool) -> void:
	var path := []
	for i in 41:
		var t := i / 40.0
		path.append(a.lerp(c, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	var lens := [0.0]
	for i in range(1, path.size()):
		lens.append(float(lens[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var total: float = lens[lens.size() - 1]
	var pitch := 0.062
	var n := maxi(1, floori(total / pitch))
	var j := 0
	for i in n:
		var at := (i + 0.5) * total / n
		while j < path.size() - 2 and float(lens[j + 1]) < at:
			j += 1
		var t := (at - float(lens[j])) / maxf(float(lens[j + 1]) - float(lens[j]), 1e-5)
		var p: Vector3 = (path[j] as Vector3).lerp(path[j + 1], t)
		var d: Vector3 = ((path[j + 1] as Vector3) - (path[j] as Vector3)).normalized()
		var s := Vector3.BACK if i % 2 == 0 else d.cross(Vector3.BACK)
		b.link(p, d, s, 0.085, 0.045, 0.0075, col, 6 if lo else 8, 3)


# A rib cage, life size, standing on xf's origin (the foot of its spine), its front along xf's +z: a spine with the
# knobs of its vertebrae behind, seven pairs of ribs (the two lowest short and free), a breastbone.
static func _ribcage(DDs: GDScript, BBs: GDScript, st: SurfaceTool, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var col := Color(0.7, 0.62, 0.46).lerp(Color(0.9, 0.86, 0.72), rng.randf_range(0.25, 0.55))
	var spine := [Vector3(0, -0.02, -0.01), Vector3(0, 0.1, 0.004), Vector3(0, 0.22, 0.0), Vector3(0, 0.34, -0.014), Vector3(0, 0.42, -0.03)]
	var sp := []
	for p: Vector3 in spine:
		sp.append(xf * p)
	BBs._bone_sweep(st, sp, [0.019, 0.02, 0.018, 0.016, 0.014], 7, col, {"round0": true, "round1": true, "uv": Vector2(0.56, 0.64)})
	for i in 9:
		var y := 0.0 + i * 0.045
		DDs._blob(st, xf * Vector3(0, y, -0.03 - 0.004 * sin(i * 1.3)), Vector3(0.011, 0.013, 0.02), col, {"lat": 3, "lon": 5}, xf.basis)
	var widths := [0.075, 0.095, 0.11, 0.12, 0.125, 0.125, 0.12]
	var depths := [0.11, 0.14, 0.16, 0.17, 0.175, 0.15, 0.12]
	var front := []   # (where the upper ribs end, in the cage's own space)
	for i in 7:
		var y := 0.36 - i * 0.043
		var free := i >= 5
		for sx: float in [-1.0, 1.0]:
			var pts := []
			var radii := []
			var reach := 0.62 if free else 0.92
			var p := Vector3.ZERO
			for j in 8:
				var t := j / 7.0
				var a := t * PI * reach
				p = Vector3(sx * (0.018 + float(widths[i]) * sin(a)), y - 0.07 * t * t, float(depths[i]) * 0.5 * (1.0 - cos(a)) - 0.01)
				pts.append(xf * p)
				radii.append(lerpf(0.0085, 0.0065, t))
			if not free and sx > 0.0:
				front.append(p)
			BBs._bone_sweep(st, pts, radii, 5, col.darkened(rng.randf_range(0.0, 0.1)), {"squash": Vector2(1.0, 0.48), "side": xf.basis * Vector3.UP, "round1": true, "uv": Vector2(0.57, 0.65)})
	# the breastbone down the front, between the upper ribs' ends
	var top: Vector3 = front[0]
	var bot: Vector3 = front[front.size() - 1]
	var c0 := Vector3(0, top.y + 0.02, top.z + 0.004)
	var c1 := Vector3(0, bot.y - 0.01, bot.z + 0.004)
	BBs._bone_sweep(st, [xf * c0, xf * c0.lerp(c1, 0.5), xf * c1], [0.014, 0.012, 0.009], 6, col, {"squash": Vector2(1.0, 0.45), "side": xf.basis * Vector3.RIGHT, "round0": true, "round1": true, "uv": Vector2(0.57, 0.64)})
