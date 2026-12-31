# Tall hedges and world-border pieces (Ted, Dec 14: "extendable hedges... full-size so I could use them along the world
# border... maybe even make a maze out of them someday", and "a few options for structures to place along the world
# border, so it doesn't look like you should be able to continue in the direction of the border").
#
# Every piece here is a ground kind (ground_block.gd KINDS, listed in GroundBlock.BORDERS, which are also EDGINGS), not a
# "building" kind, because that is what stretches best: an edging is sized in metres per axis (the longer of x and z is
# the run, the shorter how thick, y how tall), Creative's slab pull tabs stretch it from either end and swing out
# sideways to turn a corner (a new run the same width, flush with this one's end: the maze corner), it is one box to bump
# into, it bends over sculpted land (drape.gd), and it is built from a seed of its kind and size with MultiMeshes, so the
# same piece is the same on every screen. A "building" kind only scales its whole model, which would stretch a hedge's
# leaves and a wall's stones along with it.
#
# The pieces (first guesses at sizes, all stretchable):
#   hedge_tall, _wild, _autumn, _snow  a clipped hedge 2.4 m tall and 0.9 m thick, in four looks: trimmed (a battered
#       loaf, square-cut ends so a run turned 90 degrees meets the next cleanly), overgrown (lumpy, uneven top, stray
#       whips), autumn (copper leaves, some fallen at its foot), snowy (a lumpy cap of snow, frosted leaves)
#   border_wall      a tall coursed-stone wall: plinth, buttresses on the +z side, saddleback coping; sections of
#                    different heights, missing coping and face stones, cracks, moss, ivy
#   border_palisade  a stockade of sharpened logs on an earth bank, rails behind; uneven heights, a few broken or
#                    charred logs
#   border_trees     a dense tree line: staggered broadleaf crowns and conifers over an undergrowth of bushes, too
#                    thick to see through
#   border_houses    a terrace of house backs: plaster or brick, pitched roofs with chimneys, windows (some shuttered or
#                    boarded), gutters and downpipes, back extensions
#   border_cottages  the same with medieval cottages, each with a yard (border_cottages.gd)
#   ("rough": either row in a rough neighborhood, GroundBlock.ROUGHS; the houses' in border_rough.gd. #ifdef ROUGH in the
#   SHADER below is that look alone; mode 13 to 15 are its graffiti, cloth and lamp)
#   border_cliff     a rock face: strata ledges, crags and clefts, a grassy top, boulders at its foot
# The +z side (before the piece is turned) is the side meant to face the map: houses show their backs that way, the
# wall its buttresses. Turn a piece 180 degrees to face it the other way.
#
# Ends: the hedges' ends are cut square and every height variation (an overgrown top, a wall's lower sections, a
# cliff's crags) eases back to the plain size within about a metre of each end, so two runs of one kind meet cleanly
# end to end or at a corner.
#
# Budget: STRUCTURE_TRIANGLES (40,000) per 12 m of run (test_models builds 12 m of each). Small leafy cards are split
# into chunks along the run that fade out past DETAIL_END: far off, the hedge's body and the trees' crowns (the leafy
# clump shader) carry the look, so a whole map's edge lined with them costs far less than its triangle count.
# Materials: one shader (SHADER) for everything that isn't leaves or snow; a vertex colour's alpha says what it is
# (STONE, BARK...), its colour is as seen. Patterns are measured in world metres, so two wall pieces side by side carry
# the same courses across the join. No instance uniforms, no particles.
extends RefCounted

const Flora = preload("res://scripts/flora.gd")
const MossGlsl = preload("res://scripts/moss_glsl.gd")
const StoneGlsl = preload("res://scripts/stone_glsl.gd")
const Solids = preload("res://scripts/border_solids.gd")

const KINDS := ["hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "border_wall", "border_palisade",
		"border_trees", "border_houses", "border_cliff"]
const HEDGES := ["hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow"]
const DETAIL_END := 55.0     # m: leaf cards (shoots, sprays, ivy) fade out from here... (first guess)
const DETAIL_FADE := 10.0    # ...over this many metres (dithered: nothing pops)
const CHUNK := 6.0           # m of run per MultiMesh of cards, so each fades on its own distance

# What a surface is made of: a vertex colour's alpha = (mode + 0.5) / 16
const STONE := 0      # coursed rubble stone (walls)
const BARK := 1       # logs and trunks
const PLASTER := 2    # rendered walls, a little stained, the odd patch fallen off to the brick
const BRICK := 3
const TILE := 4       # roof tiles or slates, in rows down the slope
const PAINT := 5      # painted timber (window frames, doors, shutters)
const GLASS := 6
const ROCK := 7       # cliffs and boulders: strata, lichen, grass on what faces up
const IRON := 8       # gutters, downpipes
const CUT := 9        # axe-cut wood: weathered, pale
const PLAIN := 10     # just the colour (chimney pots)
const DRESSED := 11   # one cut stone, no joints (coping, sills)
const EARTH := 12     # a bank of earth with grass on it

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
global uniform float snow_cover;
uniform float bump = 1.0;
varying vec3 wp;
varying vec3 wn;
varying flat vec3 fn;   // the face's own normal, not interpolated: a pattern's across-the-face coordinate comes from it
varying float ly;
varying flat float bmode;   // flat, and +0.5: an interpolated 6.9999995 truncated to the mode below at scattered pixels (black speckle)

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
// 3D value noise: for curved faces (logs, trunks, rock), where a 2D coordinate taken from the normal jumps about
float bh3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float bn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(bh3(i), bh3(i + vec3(1, 0, 0)), f.x), mix(bh3(i + vec3(0, 1, 0)), bh3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(bh3(i + vec3(0, 0, 1)), bh3(i + vec3(1, 0, 1)), f.x), mix(bh3(i + vec3(0, 1, 1)), bh3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm3(vec3 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * bn3(p); p = p * 2.03 + 17.1; a *= 0.5; }
	return s / 0.9375;
}
// rock on one flat projection (q: metres across, metres up); xyz colour, w height
vec4 rock_on(vec2 q, vec3 base) {
	float warp = fbm(q * 0.3 + 2.0);
	float bed = q.y * 1.4 + warp * 2.2;
	float layer = bh(vec2(floor(bed), 2.0));
	float bf = fract(bed);
	vec3 col = base * (0.74 + 0.36 * layer) * (0.8 + 0.4 * fbm(q * 2.6 + layer * 9.0));
	col *= 0.72 + 0.28 * smoothstep(0.0, 0.09, bf);
	float hgt = (fbm(q * 2.2) - 0.5) * 0.08 + smoothstep(0.0, 0.12, bf) * 0.025;
	float lich = smoothstep(0.64, 0.7, fbm(q * 1.6 + 9.0));
	col = mix(col, vec3(0.62, 0.62, 0.44) * (0.85 + 0.3 * fbm(q * 9.0)), lich * 0.5);
	return vec4(col, hgt);
}
""" + MossGlsl.LIB + StoneGlsl.LIB + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef ROUGH
	wp.y += UV.y;   // (a sagged roof: its courses sag with it)
#endif
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	fn = wn;
	ly = wp.y - MODEL_MATRIX[3].y;   // height over the piece's foot (an instance's own foot for MultiMeshes)
	bmode = floor(COLOR.a * 16.0) + 0.5;
}

void fragment() {
	vec3 n = normalize(wn);
	vec2 hz = vec2(-fn.z, fn.x);
	hz = length(hz) > 0.001 ? normalize(hz) : vec2(1.0, 0.0);
	float u = dot(wp.xz - MODEL_MATRIX[3].xz, hz);   // metres along the face (from the piece's own origin: a short lever, no per-pixel wobble)
	if (UV2.y > 0.5) { u = UV2.x; }   // (a bent run: metres along it, run_bend.gd)
	bool top = n.y > 0.72;
	vec2 q = top ? wp.xz : vec2(u, wp.y);
	float px = length(fwidth(wp)) * 0.7 + 1e-5;   // (from the position: q's own fwidth is huge on a curved face)
	bool curved = false;   // a curved face's moss is mixed plainly (moss_fuzz works on q)
	float fine = 1.0 - smoothstep(0.004, 0.025, px);   // fine relief fades before it's under a pixel (no crawl)
	vec3 base = COLOR.rgb;
	vec3 col = base;
	float hgt = 0.0;
	float rough = 0.9;
	float spec = 0.3;
	float metal = 0.0;
	float moss = 0.0;
	int m = int(bmode);
#ifdef ROUGH
	vec3 glow = vec3(0.0);
#endif
	if (m == 0) {
		// coursed rubble: rows of stones of uneven length, mortar set back between them
		float ch = 0.27;
		float row = floor(q.y / ch);
		float bw = 0.4 + 0.38 * bh(vec2(row, 9.1));
		float xs = q.x / bw + bh(vec2(row, 5.3)) * 13.0;
		float ci = floor(xs);
		vec2 f = vec2(fract(xs) * bw, fract(q.y / ch) * ch);
		float edge = min(min(f.x, bw - f.x), min(f.y, ch - f.y));
		float sid = bh(vec2(ci, row) + 0.37);
		float face = fbm(q * 7.0 + sid * 31.0);
		float joint = smoothstep(0.004, 0.03, edge + (fbm(q * 3.0 + sid * 7.0) - 0.5) * 0.04);
		col = base * (0.68 + 0.44 * sid) * (0.78 + 0.44 * face) * mix(vec3(1.04, 1.0, 0.94), vec3(0.95, 0.98, 1.04), bh(vec2(ci, row) + 7.7));
		col = mix(base * vec3(0.7, 0.68, 0.63) * (0.85 + 0.3 * face), col, joint);
		hgt = joint * 0.02 + (face - 0.5) * 0.012 * fine;
		float gone = step(0.975, bh(vec2(ci * 1.7 + 3.0, row * 3.1)));   // a stone fallen out of the face
		col = mix(col, col * 0.5, gone * joint);
		hgt -= gone * joint * 0.05;
		float cr = st_crack(q, 1.3, 0.2, 0.004) * fine * joint;
		col *= 1.0 - 0.6 * cr;
		hgt -= cr * 0.008;
		col *= 1.0 - 0.18 * smoothstep(0.55, 0.85, fbm(vec2(q.x * 3.0, q.y * 0.4)));   // rain streaks
		moss = smoothstep(0.52, 0.78, fbm(q * 0.7 + 3.0)) * (0.3 + 0.7 * (1.0 - smoothstep(0.0, 1.3, ly)));
		if (top) { moss = max(moss, smoothstep(0.35, 0.65, fbm(q * 1.1))); }
		rough = 0.92;
	} else if (m == 1) {
		// bark: furrows running up the log
		float fur = fbm3(vec3(wp.x * 9.0, wp.y * 1.2, wp.z * 9.0));
		float ridge = smoothstep(0.38, 0.66, fbm3(vec3(wp.x * 14.0, wp.y * 0.7, wp.z * 14.0) + 4.0));
		col = base * (0.6 + 0.5 * ridge) * (0.88 + 0.24 * fur);
		hgt = ridge * 0.008 * fine;
		moss = smoothstep(0.58, 0.8, fbm3(wp * vec3(2.5, 0.9, 2.5) + 2.0)) * (1.0 - smoothstep(0.0, 1.1, ly)) * 0.8;
		curved = true;
	} else if (m == 2) {
		// render: mottled, rain streaks, damp at the foot, patches fallen off to the brick under it
		float mott = fbm(q * 1.3);
		col = base * (0.86 + 0.2 * mott) * (0.96 + 0.06 * bn(q * 38.0) * fine);
		col *= 1.0 - 0.2 * smoothstep(0.5, 0.82, fbm(vec2(q.x * 5.0, q.y * 0.3)));
		col *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.8, ly)) * smoothstep(0.3, 0.6, fbm(q * 2.0 + 5.0));
		float off = smoothstep(0.735, 0.75, fbm(q * 0.8 + 11.0));
#ifdef ROUGH
		// run down: render off in sheets, black with rain, green at the foot
		off = max(off, smoothstep(0.575, 0.587, fbm(q * 0.8 + 11.0) * 0.86 + fbm(q * 4.0) * 0.14));
		col *= mix(vec3(1.0), vec3(0.5, 0.48, 0.42), smoothstep(0.44, 0.72, fbm(vec2(q.x * 2.4, q.y * 0.22) + 3.0)));
		col *= mix(vec3(1.0), vec3(0.55, 0.62, 0.42), (1.0 - smoothstep(0.1, 1.3, ly)) * smoothstep(0.3, 0.6, fbm(q * 2.0 + 5.0)));
#endif
		float br = floor(q.y / 0.075);
		vec2 bf = vec2(fract(q.x / 0.225 + 0.5 * mod(br, 2.0)) * 0.225, fract(q.y / 0.075) * 0.075);
		float bj = smoothstep(0.004, 0.01, min(min(bf.x, 0.225 - bf.x), min(bf.y, 0.075 - bf.y)));
		vec3 brick = mix(vec3(0.62, 0.6, 0.55), vec3(0.55, 0.27, 0.2) * (0.8 + 0.4 * bh(vec2(floor(q.x / 0.225 + 0.5 * mod(br, 2.0)), br))), bj);
		col = mix(col, brick, off);
		hgt = mott * 0.004 * fine - off * 0.012 + off * bj * 0.004;
		float cr = st_crack(q, 1.8, 0.18, 0.003) * fine * (1.0 - off);
		col *= 1.0 - 0.45 * cr;
		rough = 0.95;
	} else if (m == 3) {
		float br = floor(q.y / 0.075);
		float xs = q.x / 0.225 + 0.5 * mod(br, 2.0);
		vec2 f = vec2(fract(xs) * 0.225, fract(q.y / 0.075) * 0.075);
		float edge = min(min(f.x, 0.225 - f.x), min(f.y, 0.075 - f.y));
		float id = bh(vec2(floor(xs), br) + 0.5);
		float joint = smoothstep(0.004, 0.011, edge);
		col = base * (0.72 + 0.42 * id) * (0.9 + 0.2 * bn(q * 30.0) * fine);
		col = mix(vec3(0.6, 0.58, 0.53), col, joint);
#ifdef ROUGH
		// run down: bricks gone, the pointing washed out, soot and salts
		float bgone = step(0.955, bh(vec2(floor(xs) * 1.7, br * 2.3)));
		col = mix(col * vec3(0.8, 0.78, 0.76), vec3(0.09, 0.07, 0.06), bgone * joint);
		col = mix(col, vec3(0.16, 0.14, 0.13), (1.0 - joint) * 0.7 * fine);
		joint *= 1.0 - bgone;
		col = mix(col, vec3(0.72, 0.68, 0.62), 0.4 * smoothstep(0.58, 0.7, fbm(q * 0.9 + 21.0)) * bn(q * 14.0));
		col *= mix(vec3(1.0), vec3(0.42, 0.4, 0.38), smoothstep(0.46, 0.74, fbm(vec2(q.x * 2.2, q.y * 0.25) + 8.0)));
		col *= mix(vec3(1.0), vec3(0.6, 0.68, 0.46), (1.0 - smoothstep(0.1, 1.2, ly)) * smoothstep(0.3, 0.6, fbm(q * 2.0 + 5.0)));
#endif
		hgt = joint * 0.006 * fine;
		col *= 1.0 - 0.2 * smoothstep(0.55, 0.85, fbm(vec2(q.x * 4.0, q.y * 0.35)));
	} else if (m == 4) {
		// roof tiles: rows down the slope, each lower edge proud and shadowed, the odd one slipped or gone
		float rh = 0.13;
		float r = floor(wp.y / rh * 1.25);
		float xs = u / 0.24 + 0.5 * mod(r, 2.0);
		float id = bh(vec2(floor(xs), r) + 0.21);
		float fy = fract(wp.y / rh * 1.25);
		float fx = fract(xs);
		col = base * (0.74 + 0.38 * id) * (0.9 + 0.2 * fbm(q * 6.0));
		col *= 0.62 + 0.38 * smoothstep(0.0, 0.25, fy);
		col *= 0.8 + 0.2 * smoothstep(0.0, 0.06, min(fx, 1.0 - fx));
		hgt = (1.0 - fy) * 0.014 * fine;
		float gone = step(0.985, bh(vec2(floor(xs) * 3.3, r * 1.9)));
		col = mix(col, vec3(0.12, 0.1, 0.09), gone);
		moss = smoothstep(0.6, 0.82, fbm(q * 0.9 + 6.0)) * 0.9;
#ifdef ROUGH
		float patch_ = smoothstep(0.56, 0.6, fbm(vec2(floor(xs) * 0.24, r * 0.17) * 0.8 + 40.0)) * step(0.35, fract(id * 17.0));
		float bat = step(0.25, fy) * step(fy, 0.55);
		col = mix(col * 0.86, mix(vec3(0.05, 0.045, 0.04), vec3(0.3, 0.24, 0.17), bat), max(patch_, step(0.95, fract(id * 31.0)) * 0.9));
		moss = smoothstep(0.52, 0.72, fbm(q * 0.9 + 6.0)) * (1.0 - patch_);
#endif
		rough = 0.82;
	} else if (m == 5) {
		float g = bn(vec2(u * 3.0, wp.y * 38.0));
		col = base * (0.9 + 0.12 * g * fine);
		float worn = smoothstep(0.72, 0.8, fbm(q * 3.0 + 1.0));
#ifdef ROUGH
		worn = max(worn, smoothstep(0.47, 0.51, fbm(vec2(u * 17.0, wp.y * 6.0) + 1.0)));   // paint coming off in flakes
#endif
		col = mix(col, vec3(0.42, 0.38, 0.33), worn * 0.8);
		hgt = -worn * 0.002;
		rough = 0.62;
		spec = 0.4;
	} else if (m == 6) {
		col = base * (0.85 + 0.3 * bn(q * 2.0));
		rough = 0.06;
		spec = 0.8;
#ifdef ROUGH
		float grime = 0.35 + 0.65 * smoothstep(0.35, 0.65, fbm(q * 3.0));
		col = mix(col, vec3(0.3, 0.29, 0.25), grime * 0.55);
		rough = 0.06 + 0.6 * grime;
		spec = 0.45;
#endif
	} else if (m == 7) {
		// rock: beds of different stone, crags, cracks, lichen; grass on what faces up. Drawn on the piece's two
		// upright planes and blended by how the face looks (a crag's normal swings about: one plane smears)
		vec3 ax = normalize(MODEL_MATRIX[0].xyz);
		vec3 az = normalize(MODEL_MATRIX[2].xyz);
		vec2 qa = vec2(dot(wp, ax), wp.y);
		vec2 qb = vec2(dot(wp, az), wp.y);
		float wa = pow(abs(dot(n, az)), 4.0);
		float wb = pow(abs(dot(n, ax)), 4.0);
		float ws = wa + wb + 1e-4;
		wa /= ws;
		wb /= ws;
		vec4 ra = rock_on(qa, base);
		vec4 rb = rock_on(qb, base);
		col = ra.rgb * wa + rb.rgb * wb;
		hgt = ra.w * wa + rb.w * wb;
		vec2 qd = wa > wb ? qa : qb;
		float cr = st_crack(qd, 0.7, 0.32, 0.012) * smoothstep(0.75, 0.95, max(wa, wb));
		col *= 1.0 - 0.65 * cr;
		hgt -= cr * 0.03;
		moss = smoothstep(0.6, 0.85, fbm3(wp * 0.8 + 4.0)) * 0.6 + cr * 0.4;
		curved = true;
		float grass = smoothstep(0.55, 0.85, n.y);
		if (grass > 0.0) {
			float gn = fbm(wp.xz * 4.0);
			vec3 gc = mix(vec3(0.26, 0.38, 0.12), vec3(0.42, 0.5, 0.2), gn) * (0.85 + 0.3 * bn(wp.xz * 45.0) * fine);
			col = mix(col, gc, grass);
			hgt = mix(hgt, gn * 0.02, grass);
		}
		rough = 0.93;
	} else if (m == 8) {
		col = base * (0.9 + 0.15 * bn(q * 8.0));
		float rust = smoothstep(0.62, 0.8, fbm(vec2(q.x * 6.0, q.y * 0.8)));
		col = mix(col, vec3(0.36, 0.2, 0.1), rust * 0.6);
		rough = 0.5;
		spec = 0.5;
	} else if (m == 9) {
		// axe-cut, weathered wood: grey, the grain along it, the facets' edges darker
		float g = fbm(vec2(u * 30.0, wp.y * 2.0));
		col = mix(base, vec3(0.6, 0.57, 0.52), 0.35) * (0.8 + 0.35 * g);
		hgt = g * 0.004 * fine;
	} else if (m == 10) {
		col = base * (0.9 + 0.15 * fbm(q * 5.0));
	} else if (m == 11) {
		float face = fbm(q * 6.0 + 7.0);
		col = base * (0.82 + 0.32 * face);
		hgt = (face - 0.5) * 0.008 * fine;
		float pit = smoothstep(0.8, 0.9, bn(q * 9.0)) * fine * 0.6;
		col *= 1.0 - 0.3 * pit;
		hgt -= pit * 0.003;
		moss = top ? smoothstep(0.5, 0.75, fbm(q * 1.4 + 2.0)) * 0.8 : 0.0;
#ifdef ROUGH
		col *= vec3(0.7, 0.69, 0.64);
	} else if (m == 13) {
		// sprayed paint: fat, a little uneven, thin where it soaked in
		col = base * (0.9 + 0.16 * bn(q * 5.0));
		col = mix(col, col * 0.72, smoothstep(0.62, 0.8, fbm(q * 5.0 + 3.0)) * 0.6);
		rough = 0.7;
	} else if (m == 14) {
		// ticking, upholstery, card: creased, and stained by things best not asked about
		col = base * (0.84 + 0.2 * fbm(q * 5.0)) * (0.94 + 0.1 * bn(vec2(q.x * 160.0, q.y * 160.0)) * fine);
		float ring = fbm(wp.xy * 2.6 + wp.z * 2.6 + 4.0);
		col = mix(col, col * vec3(0.66, 0.5, 0.3), smoothstep(0.46, 0.68, ring) * 0.6);
		col = mix(col, col * vec3(0.6, 0.46, 0.3), smoothstep(0.02, 0.0, abs(ring - 0.6)) * 0.35);
		col *= mix(1.0, 0.7, 1.0 - smoothstep(0.0, 0.5, ly));
		rough = 0.97;
		spec = 0.1;
	} else if (m == 15) {
		// a bulkhead light on its last legs: mostly on, with fits of flicker, each lamp in its own time
		float lt = TIME + base.r * 40.0;
		float fit = step(0.55, bn(vec2(lt * 0.35, 3.0)));
		float on = mix(1.0, step(0.45, bh(vec2(floor(lt * 11.0), 7.0))), fit);
		col = vec3(0.8, 0.6, 0.3) * (0.4 + 0.6 * on);
		glow = vec3(1.0, 0.5, 0.13) * (0.12 + 0.9 * on);
#endif
	} else {
		// earth: soil showing through grass, greener the more it faces up
		float gn = fbm(q * 3.0);
		vec3 soil = base * (0.8 + 0.4 * fbm(q * 9.0));
		vec3 gc = mix(vec3(0.25, 0.36, 0.11), vec3(0.4, 0.48, 0.18), gn);
		col = mix(soil, gc, smoothstep(0.35, 0.8, n.y + (gn - 0.5) * 0.6));
		hgt = gn * 0.02;
	}
	if (moss > 0.0 && curved) {
		float mv = fbm3(wp * 11.0);
		float ma = smoothstep(0.25, 0.6, moss + (mv - 0.5) * 0.5);
		col = mix(col, mix(vec3(0.2, 0.27, 0.08), vec3(0.42, 0.52, 0.17), mv), ma * 0.8);
		hgt += ma * 0.004;
	} else if (moss > 0.0) {
		float mh;
		vec4 mz = moss_fuzz(q, clamp(moss, 0.0, 1.0), px, vec3(0.2, 0.27, 0.08), vec3(0.42, 0.52, 0.17), mh);
		col = mix(col, mz.rgb, mz.a * 0.85);
		hgt += mh * 0.85 * mz.a;
	}
	float sn = smoothstep(0.55, 0.85, n.y + (bn(wp.xz * 2.5) - 0.5) * 0.3 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0);
	col = mix(col, vec3(0.86, 0.89, 0.95), sn);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
#ifdef ROUGH
	EMISSION = glow;
#endif
	// relief from `hgt` (metres) without tangents: the surface gradient of the height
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


# The parts of one piece, as ground_block's edgings give them: [mesh, material, shadow, Transform3D] and
# [MultiMesh, material, shadow] / [MultiMesh, material, shadow, fade-out distance]. `len` along x, `tall` up, `thick`
# across (z), all turned by `turn`; `base` its main colour (the kind's own, or the block's Colour when `own` is false).
# `rough`: the run-down look of a kind that has one (GroundBlock.ROUGHS).
static func parts(kind: String, len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int, rough := false) -> Array:
	thick = minf(thick, 40.0)
	match kind:
		"border_wall":
			return _wall(len, tall, thick, base, rng, q, turn, shadow)
		"border_palisade":
			return _palisade(len, tall, thick, base, rng, q, turn, shadow)
		"border_trees":
			return _trees(len, tall, thick, base, own, rng, q, turn, shadow)
		"border_houses":
			return _houses(len, tall, thick, base, own, rng, q, turn, shadow, rough)
		"border_cottages":   # (preloads this script: loaded when asked for)
			return load("res://scripts/border_cottages.gd").parts(len, tall, thick, base, own, rng, q, turn, shadow, rough)
		"border_cliff":
			return _cliff(len, tall, thick, base, rng, q, turn, shadow)
	return _hedge(kind, len, tall, thick, base, rng, q, turn, shadow)


# ---- geometry ----

class G:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# one triangle facing `face` (Godot's front faces wind clockwise seen from the front), a normal per corner
	func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, face: Vector3) -> void:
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
		st.set_color(ca)
		st.set_normal(na)
		st.add_vertex(a)
		st.set_color(cb)
		st.set_normal(nb)
		st.add_vertex(b)
		st.set_color(cc)
		st.set_normal(nc)
		st.add_vertex(c)

	func flat(a: Vector3, b: Vector3, c: Vector3, col: Color, face: Vector3) -> void:
		var fn := face.normalized()
		tri(a, b, c, fn, fn, fn, col, col, col, face)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, face: Vector3) -> void:
		flat(a, b, c, col, face)
		flat(a, c, d, col, face)

	# a box `s` big round `c`, turned by `b`
	func box(c: Vector3, s: Vector3, col: Color, b := Basis()) -> void:
		var h := s * 0.5
		for ax in 3:
			for sg in [-1.0, 1.0]:
				var nrm := Vector3.ZERO
				nrm[ax] = sg
				var u := Vector3.ZERO
				var v := Vector3.ZERO
				u[(ax + 1) % 3] = 1.0
				v[(ax + 2) % 3] = 1.0
				var o := nrm * h[ax]
				var hu := u * h[(ax + 1) % 3]
				var hv := v * h[(ax + 2) % 3]
				quad(c + b * (o - hu - hv), c + b * (o + hu - hv), c + b * (o + hu + hv), c + b * (o - hu + hv), col, b * nrm)

	# an outline in (z, y) pushed along x from x0 to x1; the end faces fanned from pts[0] (so star-shaped from there)
	func prism(x0: float, x1: float, pts: Array, col: Color, ends := true) -> void:
		var cen := Vector2.ZERO
		for p in pts:
			cen += p
		cen /= pts.size()
		for i in pts.size():
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			var e := b - a
			var nn := Vector2(e.y, -e.x).normalized()
			if nn.dot((a + b) * 0.5 - cen) < 0.0:
				nn = -nn
			quad(Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x), col, Vector3(0, nn.y, nn.x))
		if ends:
			for sx in [x0, x1]:
				var f := Vector3(-1, 0, 0) if sx == x0 else Vector3(1, 0, 0)
				var p0: Vector2 = pts[0]
				for i in range(1, pts.size() - 1):
					var a: Vector2 = pts[i]
					var b: Vector2 = pts[i + 1]
					flat(Vector3(sx, p0.y, p0.x), Vector3(sx, a.y, a.x), Vector3(sx, b.y, b.x), col, f)

	# a tapered round from p0 (radius r0) to p1 (r1), smooth sides
	func cyl(p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int, col: Color, cap := false) -> void:
		var ax := (p1 - p0).normalized()
		var side := ax.cross(Vector3.FORWARD if absf(ax.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(ax).normalized()
		var slope := (r0 - r1) / maxf((p1 - p0).length(), 0.001)
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var d0 := side * cos(a0) + up * sin(a0)
			var d1 := side * cos(a1) + up * sin(a1)
			var n0 := (d0 + ax * slope).normalized()
			var n1 := (d1 + ax * slope).normalized()
			var f := (d0 + d1).normalized()
			tri(p0 + d0 * r0, p0 + d1 * r0, p1 + d1 * r1, n0, n1, n1, col, col, col, f)
			tri(p0 + d0 * r0, p1 + d1 * r1, p1 + d0 * r1, n0, n1, n0, col, col, col, f)
			if cap:
				flat(p1, p1 + d0 * r1, p1 + d1 * r1, col, ax)

	func mesh() -> ArrayMesh:
		return st.commit()


# A shoot of leaves rooted just inside a surface at `at` (normal `nrm`), lying along it and a little out (flora_hedge.gd's
# rule): `lift` how far it stands off (0 flat on it), `sc` its size.
static func _shoot_on(at: Vector3, nrm: Vector3, rng: RandomNumberGenerator, lift: float, sc: float, depth: float) -> Transform3D:
	var tang := nrm.cross(Vector3.UP if absf(nrm.y) < 0.7 else Vector3.RIGHT).normalized()
	tang = tang.rotated(nrm, rng.randf_range(-1.2, 1.2) if absf(nrm.y) < 0.7 else rng.randf() * TAU)
	if absf(nrm.y) < 0.7 and tang.y < 0.0:
		tang = -tang
	var yax := (tang + nrm * lift).normalized()
	var zax := (nrm - tang * lift).normalized()
	var xax := yax.cross(zax).normalized()
	return Transform3D(Basis(xax, yax, xax.cross(yax)).scaled(Vector3.ONE * sc), at - nrm * depth)


# Cards (leaves, ivy...) as MultiMeshes, one per CHUNK of run, each fading out past DETAIL_END on its own distance.
# `xf` in build space (x along the run), turned by `turn` here.
static func _cards(out: Array, mesh: Mesh, mat: Material, shadow: int, xf: Array, cols: Array, len: float, turn: Basis) -> void:
	if xf.is_empty():
		return
	var n := maxi(1, ceili(len / CHUNK))
	var places: Array[Array] = []
	var tints: Array[Array] = []
	for i in n:
		places.append([])
		tints.append([])
	var tb := Transform3D(turn, Vector3.ZERO)
	var long := maxf(len, 0.01)
	for i in xf.size():
		var t: Transform3D = xf[i]
		var k := clampi(int((t.origin.x + len * 0.5) / long * n), 0, n - 1)
		places[k].append(tb * t)
		tints[k].append(cols[i])
	for k in n:
		if places[k].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = places[k].size()
		load("res://scripts/multi_fill.gd").fill(mm, places[k], tints[k])
		out.append([mm, mat, shadow, DETAIL_END])


static func _multi(mesh: Mesh, xf: Array, cols: Array, turn: Basis) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	var tb := Transform3D(turn, Vector3.ZERO)
	load("res://scripts/multi_fill.gd").fill(mm, xf.map(func(t): return tb * (t as Transform3D)), cols)
	return mm


# 1 at least `d` metres in from either end of the run, easing to 0 at the end: anything that varies along a run is
# scaled by it, so every piece of a kind ends at its plain size and meets the next one cleanly.
static func _inner(x: float, len: float, d := 1.0) -> float:
	return smoothstep(0.0, d, len * 0.5 - absf(x))


static func _vary(c: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	var v := rng.randf_range(1.0 - amount, 1.0 + amount)
	return Color(clampf(c.r * v * rng.randf_range(0.96, 1.04), 0.0, 1.0), clampf(c.g * v, 0.0, 1.0), clampf(c.b * v * rng.randf_range(0.95, 1.05), 0.0, 1.0), c.a)


# ---- the tall hedge ----

static func _hedge(kind: String, len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var wild := kind == "hedge_tall_wild"
	var autumn := kind == "hedge_tall_autumn"
	var snowy := kind == "hedge_tall_snow"
	var CP: GDScript = load("res://scripts/classic_props.gd")
	var w := thick * 0.5
	var r := minf(0.16, minf(w * 0.45, tall * 0.3))   # the rounded shoulders
	var batter := 0.0 if wild else minf(0.06, 0.06 * tall / maxf(thick, 0.3))   # a clipped hedge narrows a little to the top
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 1.0
	var lump_a := 0.055 if wild else 0.013
	var top_a := 0.16 if wild else 0.0
	# the profile across the hedge (z, y) with its outward normals, foot to foot over the top
	var prof := []    # [Vector2 point, Vector2 normal]
	var wt := w * (1.0 - batter)
	var side_n := maxi(2, ceili((tall - r) / 0.3))
	var side_nrm := Vector2(-1.0, batter * w / tall).normalized()
	for i in side_n:   # up the -z side
		var y := (tall - r) * i / side_n
		prof.append([Vector2(-lerpf(w, wt, y / tall), y), side_nrm])
	for i in 4:        # over its shoulder
		var a := PI - PI * 0.5 * i / 3.0
		prof.append([Vector2(-(wt - r) + cos(a) * r, tall - r + sin(a) * r), Vector2(cos(a), sin(a))])
	var top_n := maxi(1, ceili(2.0 * (wt - r) / 0.3))
	for i in range(1, top_n):   # across the top
		prof.append([Vector2(-(wt - r) + 2.0 * (wt - r) * i / top_n, tall), Vector2(0, 1)])
	for i in 4:        # the +z shoulder
		var a := PI * 0.5 - PI * 0.5 * i / 3.0
		prof.append([Vector2((wt - r) + cos(a) * r, tall - r + sin(a) * r), Vector2(cos(a), sin(a))])
	for i in range(side_n - 1, -1, -1):   # and down the +z side
		var y := (tall - r) * i / side_n
		prof.append([Vector2(lerpf(w, wt, y / tall), y), Vector2(-side_nrm.x, side_nrm.y)])
	var np := prof.size()
	# rings along the run; the last ones pulled in a few cm to round the end's upright edges
	var ec := minf(0.018, r * 0.2)   # (small: a run that butts another's side at a maze corner shows no groove)
	var xs := [-len * 0.5]
	var inner_n := maxi(2, ceili((len - ec * 2.0) / (0.09 if wild else 0.1)))
	for i in inner_n + 1:
		xs.append(-len * 0.5 + ec + (len - ec * 2.0) * i / inner_n)
	xs.append(len * 0.5)
	var nr := xs.size()
	var grid := []    # [ring][k] = Vector3
	var shades := []  # [ring][k] = how dead/brown it is there (0..1), for the body's colour and the shoots'
	var dead_n := FastNoiseLite.new()
	dead_n.seed = noise.seed + 7
	dead_n.frequency = 0.45
	for ri in nr:
		var x: float = xs[ri]
		var e := _inner(x, len, 0.9)
		var pin := ec if (ri == 0 or ri == nr - 1) else 0.0
		var row := []
		var srow := []
		for k in np:
			var p: Vector2 = prof[k][0]
			var pn: Vector2 = prof[k][1]
			var off := 0.0
			if p.y > 0.001:
				off = lump_a * noise.get_noise_3d(x * (1.6 if wild else 3.2), p.y * (1.6 if wild else 3.2), p.x * 2.0)
				off += 0.006 * noise.get_noise_3d(x * 11.0, p.y * 11.0, p.x * 11.0 + 40.0)
			var lift := top_a * e * (0.5 + 0.5 * noise.get_noise_1d(x * 0.55 + 90.0)) * smoothstep(tall * 0.6, tall, p.y)
			var v := Vector3(x, p.y + pn.y * off + lift, p.x + pn.x * off)
			if pin > 0.0:
				v.z -= signf(v.z) * pin * smoothstep(0.0, 0.2, v.y)
				v.y -= pin * 0.6 * smoothstep(tall - r, tall, v.y)
			row.append(v)
			srow.append(clampf((dead_n.get_noise_2d(x, p.y * 1.5 + p.x) - (0.42 if wild else 0.55)) * 4.0, 0.0, 1.0))
		grid.append(row)
		shades.append(srow)
	# normals from the bent grid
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
	var body_c := base.darkened(0.22)
	var dead_c := Color(0.36, 0.27, 0.15) if not autumn else Color(0.32, 0.2, 0.12)
	var g := G.new()
	for ri in nr - 1:
		for k in np - 1:
			var ix := [[ri, k], [ri, k + 1], [ri + 1, k + 1], [ri + 1, k]]
			var pts := []
			var ns := []
			var cs := []
			for c in ix:
				pts.append(grid[c[0]][c[1]])
				ns.append(nrm[c[0]][c[1]])
				cs.append(body_c.lerp(dead_c, shades[c[0]][c[1]] * 0.8))
			var face: Vector3 = (ns[0] as Vector3) + (ns[2] as Vector3)
			g.tri(pts[0], pts[1], pts[2], ns[0], ns[1], ns[2], cs[0], cs[1], cs[2], face)
			g.tri(pts[0], pts[2], pts[3], ns[0], ns[2], ns[3], cs[0], cs[2], cs[3], face)
	# the ends: cut square, a fan from the middle of the end ring
	for ri in [0, nr - 1]:
		var sx := -1.0 if ri == 0 else 1.0
		var mid := Vector3(sx * len * 0.5, tall * 0.5, 0.0)
		var fn := Vector3(sx, 0, 0)
		for k in np - 1:
			var a: Vector3 = grid[ri][k]
			var b: Vector3 = grid[ri][k + 1]
			g.tri(a, b, mid, (fn * 2.0 + nrm[ri][k]).normalized(), (fn * 2.0 + nrm[ri][k + 1]).normalized(), fn, body_c, body_c, body_c, fn)
		# (and the foot closed along the bottom)
		g.flat(grid[ri][0], grid[ri][np - 1], mid, body_c, fn)
	_underside(g, grid, body_c)
	out.append([g.mesh(), CP.clump_mat(0.24 if not wild else 0.3, true), shadow, Transform3D(turn, Vector3.ZERO)])
	# shoots over the body: picked by area (rings are even; along the profile by each step's length)
	var seg_len := []
	var total := 0.0
	for k in np - 1:
		var d := ((prof[k + 1][0] as Vector2) - (prof[k][0] as Vector2)).length()
		total += d
		seg_len.append(total)
	var area := len * total + 2.0 * thick * tall * 0.9
	var per_m2 := (105.0 if wild else 125.0) * (0.4 if q == 0 else 1.0)
	if snowy:
		per_m2 *= 0.8
	var count := mini(int(area * per_m2), int(len * 850.0) + 400)
	var greens := []
	if autumn:
		greens = [Color(0.72, 0.36, 0.1), Color(0.8, 0.5, 0.14), Color(0.6, 0.22, 0.08), Color(0.85, 0.62, 0.2), Color(0.5, 0.42, 0.14), Color(0.66, 0.3, 0.12)]
	else:
		greens = [base, base.lightened(0.16), base.darkened(0.16), base.lerp(Color(0.5, 0.62, 0.2), 0.35), base.lerp(Color(0.12, 0.3, 0.1), 0.35)]
	var xf := []
	var cols := []
	var end_share := (2.0 * thick * tall * 0.9) / area
	for i in count:
		var at: Vector3
		var nn: Vector3
		var shade := 0.0
		if rng.randf() < end_share:
			var sx := -1.0 if rng.randf() < 0.5 else 1.0
			var ri := 0 if sx < 0.0 else nr - 1
			var k := rng.randi_range(1, np - 3)
			var t := rng.randf()
			var p: Vector3 = (grid[ri][k] as Vector3).lerp(grid[ri][k + 1], rng.randf())
			at = p.lerp(Vector3(sx * len * 0.5, tall * 0.5, 0.0), t * 0.85)
			nn = Vector3(sx, 0.15, 0.0).normalized()
			shade = shades[ri][k]
		else:
			var ri := rng.randi_range(0, nr - 2)
			var s := rng.randf() * total
			var k := 0
			while k < np - 2 and s > seg_len[k]:
				k += 1
			var t := rng.randf()
			var a: Vector3 = (grid[ri][k] as Vector3).lerp(grid[ri][k + 1], t)
			var b: Vector3 = (grid[ri + 1][k] as Vector3).lerp(grid[ri + 1][k + 1], t)
			var t2 := rng.randf()
			at = a.lerp(b, t2)
			nn = ((nrm[ri][k] as Vector3).lerp(nrm[ri][k + 1], t)).lerp((nrm[ri + 1][k] as Vector3).lerp(nrm[ri + 1][k + 1], t), t2).normalized()
			shade = shades[ri][k]
		if at.y < 0.04:
			continue
		if snowy and nn.y > 0.55:
			continue   # (the top is under the snow)
		var lift := rng.randf_range(0.3, 0.95) if wild else rng.randf_range(0.15, 0.45)
		var sc := rng.randf_range(1.0, 1.7) if wild else rng.randf_range(0.8, 1.2)
		xf.append(_shoot_on(at, nn, rng, lift, sc, rng.randf_range(0.015, 0.035)))
		var c: Color = greens[rng.randi() % greens.size()]
		c = c.darkened(rng.randf_range(0.0, 0.15)).lightened(0.1 * maxf(nn.y, 0.0))
		if shade > 0.0:
			c = c.lerp(Color(0.46, 0.34, 0.18), shade * 0.85)
		if snowy:
			c = c.lerp(Color(0.86, 0.9, 0.95), clampf(nn.y + 0.35, 0.0, 1.0) * rng.randf_range(0.2, 0.6))
		cols.append(c)
	# overgrown: stray whips standing out of the top and sides, a few shoots along each
	if wild:
		var whips := int(len * 2.6 * (0.5 if q == 0 else 1.0))
		for i in whips:
			var x := rng.randf_range(-len * 0.5 + 0.2, len * 0.5 - 0.2)
			var on_top := rng.randf() < 0.6
			var zs := -1.0 if rng.randf() < 0.5 else 1.0
			var root := Vector3(x, tall - 0.05 + top_a * _inner(x, len, 0.9) * 0.5, rng.randf_range(-wt * 0.6, wt * 0.6)) if on_top \
					else Vector3(x, rng.randf_range(0.6, tall - 0.3), zs * (w - 0.05))
			var dir := (Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.4, 0.4)) if on_top else Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.3, 0.9), zs)).normalized()
			var steps := rng.randi_range(3, 5)
			for s in steps:
				var at := root + dir * (0.07 * (s + 1)) + Vector3(0, 0.012 * s * s, 0)
				var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
				var b := Basis(side, dir, side.cross(dir)).rotated(dir, rng.randf_range(-1.0, 1.0))
				xf.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.9, 1.3)), at))
				cols.append((greens[rng.randi() % greens.size()] as Color).lightened(0.08))
	_cards(out, Flora.shoot(0.11), Flora.material(), shadow, xf, cols, len, turn)
	if autumn:
		# fallen leaves round its foot (flat shoots on the ground, a little each side)
		var lxf := []
		var lcols := []
		var nl := int(len * (14.0 if q == 0 else 34.0))
		for i in nl:
			var zs := -1.0 if rng.randf() < 0.5 else 1.0
			var at := Vector3(rng.randf_range(-len * 0.5, len * 0.5), 0.006 + rng.randf() * 0.01, zs * (w + pow(rng.randf(), 2.0) * 0.45))
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.15, 0.15))
			lxf.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), at))
			lcols.append((greens[rng.randi() % greens.size()] as Color).darkened(rng.randf_range(0.05, 0.3)))
		_cards(out, Flora.shoot(0.11), Flora.material(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, lxf, lcols, len, turn)
	if snowy:
		out.append([_snow_cap(grid, nrm, prof, nr, np, len, tall, rng), CP._snow_mat(), shadow, Transform3D(turn, Vector3.ZERO)])
	return out


# A hedge's underside, foot to foot: open, it was seen into wherever a hedge stands higher than you (Dec 22).
static func _underside(g: G, grid: Array, col: Color) -> void:
	for ri in grid.size() - 1:
		g.quad(grid[ri][0], grid[ri][-1], grid[ri + 1][-1], grid[ri + 1][0], col, Vector3.DOWN)


# Snow lying on the hedge's top and shoulders: a sheet over the body (lumpy, deepest in the middle of the top), its edges
# coming down to meet the leaves on the shoulders, and closed at the ends.
static func _snow_cap(grid: Array, nrm: Array, prof: Array, nr: int, np: int, len: float, tall: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var ks := []
	for k in np:
		if (prof[k][1] as Vector2).y > 0.25:
			ks.append(k)
	var g := G.new()
	if ks.size() < 2:
		return g.mesh()
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 2.2
	var pts := []
	for ri in nr:
		var row := []
		for j in ks.size():
			var k: int = ks[j]
			var p: Vector3 = grid[ri][k]
			var edge := minf(j, ks.size() - 1 - j) / maxf(1.0, ks.size() * 0.25)
			var d := (0.035 + 0.035 * (0.5 + 0.5 * noise.get_noise_2d(p.x, p.z))) * clampf(edge, 0.12, 1.0)
			var nn: Vector3 = nrm[ri][k]
			row.append(p + Vector3(0, 1, 0) * d + nn * 0.012 - Vector3(0, 0.02 * (1.0 - clampf(edge, 0.0, 1.0)), 0))
		pts.append(row)
	var white := Color(0.94, 0.96, 1.0)
	for ri in nr - 1:
		for j in ks.size() - 1:
			var a: Vector3 = pts[ri][j]
			var b: Vector3 = pts[ri][j + 1]
			var c: Vector3 = pts[ri + 1][j + 1]
			var d: Vector3 = pts[ri + 1][j]
			var f := (c - a).cross(b - d)
			if f.y < 0.0:
				f = -f
			var na: Vector3 = (nrm[ri][ks[j]] as Vector3).lerp(Vector3.UP, 0.6).normalized()
			var nb: Vector3 = (nrm[ri][ks[j + 1]] as Vector3).lerp(Vector3.UP, 0.6).normalized()
			g.tri(a, b, c, na, nb, nb, white, white, white, f)
			g.tri(a, c, d, na, nb, na, white, white, white, f)
	for ri in [0, nr - 1]:
		var sx := -1.0 if ri == 0 else 1.0
		for j in ks.size() - 1:
			var a: Vector3 = pts[ri][j]
			var b: Vector3 = pts[ri][j + 1]
			g.flat(a, b, grid[ri][ks[j]], white, Vector3(sx, 0, 0))
			g.flat(b, grid[ri][ks[j + 1]], grid[ri][ks[j]], white, Vector3(sx, 0, 0))
	return g.mesh()


# ---- the tall stone wall ----

static func _wall(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var g := G.new()
	var core := clampf(thick * 0.7, 0.3, maxf(0.3, thick - 0.15))
	var zb := -thick * 0.5                 # the back face (outside the map)
	var zf := zb + core                    # the core's front face
	var cope_h := minf(0.17, tall * 0.08)
	var plinth_h := minf(0.45, tall * 0.18)
	var stone := m(base, STONE)
	# sections: lengths 2.2-5 m, a little lower now and then; full height near the ends
	var secs := []
	var x := -len * 0.5
	while x < len * 0.5 - 0.001:
		var sl := rng.randf_range(2.2, 5.0)
		if len * 0.5 - (x + sl) < 1.4:
			sl = len * 0.5 - x
		var k := minf(_inner(x, len, 1.2), _inner(x + sl, len, 1.2))
		var drop := rng.randf_range(0.0, 0.14) if rng.randf() < 0.55 else 0.0
		secs.append([x, x + sl, tall * (1.0 - drop * k)])
		x += sl
	var batter := minf(0.05, core * 0.12)
	for s in secs:
		var x0: float = s[0]
		var x1: float = s[1]
		var h: float = s[2] - cope_h
		g.prism(x0, x1, [Vector2(zb, 0.0), Vector2(zf, 0.0), Vector2(zf - batter, h), Vector2(zb + batter * 0.5, h)], stone)
	# the plinth: a deeper course along the foot, its top sloped off
	# (12 mm proud of the core's back and 6 mm short of its ends: no face shares a plane with the core's)
	var pf := minf(zf + 0.09, thick * 0.5 - 0.02)
	g.prism(-len * 0.5 + 0.006, len * 0.5 - 0.006, [Vector2(zb - 0.012, 0.0), Vector2(pf, 0.0), Vector2(pf, plinth_h * 0.8), Vector2(zf - 0.005, plinth_h),
			Vector2(zb - 0.012, plinth_h)], m(base.darkened(0.06), DRESSED))
	# buttresses on the front, every 3.5-5 m, clear of the ends
	var bd := thick * 0.5 - zf
	if bd > 0.12:
		var bx := -len * 0.5 + rng.randf_range(1.6, 3.0)
		while bx < len * 0.5 - 1.2:
			var hw := rng.randf_range(0.26, 0.34)
			var h := tall * 0.82
			g.prism(bx - hw, bx + hw, [Vector2(zf - 0.01, 0.0), Vector2(zf + bd, 0.0), Vector2(zf + bd, h * 0.48), Vector2(zf + bd * 0.55, h * 0.56),
					Vector2(zf + bd * 0.55, h * 0.84), Vector2(zf - 0.01, h)], m(base.darkened(0.03), STONE))
			bx += rng.randf_range(3.5, 5.0)
	out.append([g.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	# coping: saddleback stones a little wider than the wall, some gone, some knocked askew
	var cxf := []
	var ccols := []
	var cw := core - batter * 1.5 + 0.08
	var cz := (zb + batter * 0.5 + zf - batter) * 0.5
	for s in secs:
		var x0: float = s[0]
		var x1: float = s[1]
		var top: float = s[2] - cope_h
		var cx := x0
		while cx < x1 - 0.02:
			var cl := rng.randf_range(0.42, 0.68)
			if x1 - (cx + cl) < 0.2:
				cl = x1 - cx
			var mid := cx + cl * 0.5
			var inner := _inner(mid, len, 0.8)
			if rng.randf() < 0.05 * inner:
				cx += cl
				continue   # (a stone gone: the core's top shows)
			var sk := rng.randf() < 0.07 * inner
			var b := Basis(Vector3.UP, rng.randf_range(-0.012, 0.012) + (rng.randf_range(-0.08, 0.08) if sk else 0.0))
			b = b * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03) if sk else 0.0)
			cxf.append(Transform3D(b.scaled(Vector3(cl - 0.012, cope_h, cw)), Vector3(mid, top, cz + (rng.randf_range(-0.03, 0.03) if sk else 0.0))))
			ccols.append(_vary(m(base.lightened(0.04), DRESSED), rng, 0.08))
			cx += cl
	out.append([_multi(_coping(), cxf, ccols, turn), material(), shadow])
	# ivy: a few patches climbing the front from the ground
	var ixf := []
	var icols := []
	var patches := int(len / 12.0 * rng.randf_range(1.0, 3.0) + rng.randf())
	var ivy := [Color(0.16, 0.3, 0.1), Color(0.2, 0.36, 0.12), Color(0.12, 0.24, 0.08), Color(0.26, 0.4, 0.14)]
	for pi in patches:
		var px := rng.randf_range(-len * 0.5 + 0.8, len * 0.5 - 0.8)
		var pw := rng.randf_range(0.6, 1.5)
		var ph := rng.randf_range(0.35, 0.8) * tall
		var nn := int(pw * ph * (90.0 if q == 0 else 230.0))
		for i in nn:
			var y := pow(rng.randf(), 0.8) * ph
			var spread := pw * (0.4 + 0.6 * (1.0 - y / ph))
			var ix := px + rng.randf_range(-1.0, 1.0) * spread
			if absf(ix) > len * 0.5 - 0.05:
				continue
			var at := Vector3(ix, y + 0.05, zf - batter * y / tall + 0.005)
			ixf.append(_shoot_on(at, Vector3(0, 0, 1), rng, rng.randf_range(0.1, 0.4), rng.randf_range(0.9, 1.3), 0.0))
			icols.append((ivy[rng.randi() % ivy.size()] as Color).lightened(rng.randf_range(0.0, 0.12)))
	_cards(out, Flora.shoot(0.1), Flora.material(), shadow, ixf, icols, len, turn)
	return out


# A saddleback coping stone, 1 x 1 x 1 standing on the origin: square sides to 0.55, a pitched top with a drip lip.
static func _coping() -> ArrayMesh:
	if _meshes.has("coping"):
		return _meshes["coping"]
	var g := G.new()
	var w := Color.WHITE   # (the instance colour carries the mode: a mode here too multiplied to ~8, iron, not dressed stone)
	g.prism(-0.5, 0.5, [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 0.5), Vector2(0.44, 0.58), Vector2(0.0, 1.0), Vector2(-0.44, 0.58), Vector2(-0.5, 0.5)], w)
	_meshes["coping"] = g.mesh()
	return _meshes["coping"]


# ---- the stockade ----

static func _palisade(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var dia := clampf(thick * 0.6, 0.16, 0.34)
	var lz := thick * 0.5 - dia * 0.5 - 0.03        # the logs' line
	var berm_h := minf(0.32, tall * 0.1)
	var sxf := []
	var scols := []
	var txf := []
	var tcols := []
	var bxf := []
	var bcols := []
	var x := -len * 0.5
	while x < len * 0.5 - dia * 0.3:
		var d := dia * rng.randf_range(0.82, 1.15)
		if len * 0.5 - (x + d) < dia * 0.45:
			d = len * 0.5 - x
		var cx := x + d * 0.5
		var inner := _inner(cx, len, 0.6)
		x += d + rng.randf_range(0.0, 0.012)
		if rng.randf() < 0.02 * inner:
			x += rng.randf_range(0.02, 0.05)
			continue   # (one gone: a slit of daylight)
		var h := tall * rng.randf_range(0.88, 1.0)
		var tip := d * rng.randf_range(1.3, 1.9)
		var broken := rng.randf() < 0.05 * inner
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02)) * Basis(Vector3.RIGHT, rng.randf_range(-0.015, 0.012))
		var spin := Basis(Vector3.UP, rng.randf() * TAU)
		var col := _vary(base, rng, 0.14)
		if rng.randf() < 0.04 * inner:
			col = col.darkened(0.55)   # (charred)
		var at := Vector3(cx, -0.1, lz + rng.randf_range(-0.02, 0.02))
		var shaft := (h - tip + 0.1) if not broken else (h * rng.randf_range(0.55, 0.8))
		sxf.append(Transform3D(lean * spin.scaled(Vector3(d, shaft, d)), at))
		scols.append(col)
		var top := at + lean * Vector3(0, shaft, 0)
		if broken:
			bxf.append(Transform3D(lean * spin.scaled(Vector3(d, d * 0.8, d)), top))
			bcols.append(col.lerp(Color(0.62, 0.55, 0.45), 0.4))
		else:
			txf.append(Transform3D(lean * spin.scaled(Vector3(d, tip, d)), top))
			tcols.append(col.lerp(Color(0.66, 0.6, 0.5), 0.45))
	var sm := _log_shaft(q)
	out.append([_multi(sm, sxf, scols, turn), material(), shadow])
	out.append([_multi(_log_tip(), txf, tcols, turn), material(), shadow])
	if not bxf.is_empty():
		out.append([_multi(_log_broken(), bxf, bcols, turn), material(), shadow])
	var g := G.new()
	# rails behind the logs (split timbers), pegged on
	var rz := lz - dia * 0.5 - 0.06
	var wood := m(base.darkened(0.1), CUT)
	for ry in [0.3, 0.72]:
		var y := tall * float(ry)
		g.box(Vector3(0, y, rz), Vector3(len - 0.04, 0.2, 0.11), wood)
	# an earth bank along the foot, both sides
	var e := m(Color(0.42, 0.33, 0.22), EARTH)
	var bw := minf(thick * 0.5, 0.55)
	g.prism(-len * 0.5, len * 0.5, [Vector2(lz - dia * 0.5 - bw, 0.0), Vector2(lz + dia * 0.5 + minf(bw, thick * 0.5 - lz - dia * 0.5 + 0.001), 0.0),
			Vector2(lz + dia * 0.45, berm_h), Vector2(lz - dia * 0.45, berm_h * 1.05)], e)
	out.append([g.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	return out


# A log's shaft: 1 across, 1 tall, standing on the origin, a little out of round.
static func _log_shaft(q: int) -> ArrayMesh:
	var key := "log_%d" % q
	if _meshes.has(key):
		return _meshes[key]
	var g := G.new()
	var sides := 7 if q == 0 else 10
	var rings := 3
	var col := Color(1, 1, 1, (BARK + 0.5) / 16.0)
	var pts := []
	for j in rings + 1:
		var row := []
		for i in sides:
			var a := TAU * i / sides
			var rr := 0.5 * (1.0 + 0.05 * sin(a * 3.0 + j * 1.7) + 0.03 * sin(a * 5.0 - j))
			row.append(Vector3(cos(a) * rr, float(j) / rings, sin(a) * rr))
		pts.append(row)
	for j in rings:
		for i in sides:
			var i2 := (i + 1) % sides
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i2]
			var c: Vector3 = pts[j + 1][i2]
			var d: Vector3 = pts[j + 1][i]
			var na := Vector3(a.x, 0, a.z).normalized()
			var nb := Vector3(b.x, 0, b.z).normalized()
			g.tri(a, b, c, na, nb, nb, col, col, col, na + nb)
			g.tri(a, c, d, na, nb, na, col, col, col, na + nb)
	_meshes[key] = g.mesh()
	return _meshes[key]


# A sharpened point: five axe-cut facets from the log's round to a point 1 up.
static func _log_tip() -> ArrayMesh:
	if _meshes.has("tip"):
		return _meshes["tip"]
	var g := G.new()
	var col := Color(1, 1, 1, (CUT + 0.5) / 16.0)
	var n := 10   # (the shaft's round, each facet flat: axe cuts)
	var apex := Vector3(0.04, 1.0, -0.03)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0) * 0.53, 0.0, sin(a0) * 0.53)
		var p1 := Vector3(cos(a1) * 0.53, 0.0, sin(a1) * 0.53)
		var f := (p1 - p0).cross(apex - p0).normalized()
		if f.dot(p0 + p1) < 0.0:
			f = -f
		g.flat(p0, p1, apex, col, f)
	_meshes["tip"] = g.mesh()
	return _meshes["tip"]


# A snapped top: a jagged crown of splinters.
static func _log_broken() -> ArrayMesh:
	if _meshes.has("broken"):
		return _meshes["broken"]
	var g := G.new()
	var col := Color(1, 1, 1, (CUT + 0.5) / 16.0)
	var n := 8
	var hs := [0.0, 0.7, 0.25, 0.9, 0.15, 0.55, 0.05, 0.8]
	var mid := Vector3(0, 0.3, 0)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0) * 0.53, 0.0, sin(a0) * 0.53)
		var p1 := Vector3(cos(a1) * 0.53, 0.0, sin(a1) * 0.53)
		var t0 := Vector3(cos(a0) * 0.42, hs[i], sin(a0) * 0.42)
		var t1 := Vector3(cos(a1) * 0.42, hs[(i + 1) % n], sin(a1) * 0.42)
		var o := (p0 + p1).normalized()
		g.quad(p0, p1, t1, t0, col, o)
		g.flat(t0, t1, mid, col, Vector3.UP + o * 0.3)
	_meshes["broken"] = g.mesh()
	return _meshes["broken"]


# ---- the dense tree line ----

static func _trees(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var CP: GDScript = load("res://scripts/classic_props.gd")
	var broad := []    # [centre, radius] crown clumps
	var conif := []
	var brush := []    # undergrowth
	var g := G.new()
	var rows := 2 if thick >= 2.4 else 1
	var green := base if not own else Color(0.24, 0.4, 0.16)
	var low := clampf(tall * 0.2, 1.4, 2.4)   # crowns come down to here; the undergrowth fills below
	var tree_cols := []
	for row in rows:
		var z := 0.0 if rows == 1 else lerpf(-thick * 0.22, thick * 0.22, float(row))
		var x := -len * 0.5 + rng.randf_range(0.2, 1.3) + row * 1.1
		while x < len * 0.5 + 0.4:
			var tx := clampf(x, -len * 0.5 + 0.4, len * 0.5 - 0.4)
			var tz := z + rng.randf_range(-0.25, 0.25) * minf(thick, 3.0)
			var cr := clampf(thick * 0.32, 1.0, 2.3) * rng.randf_range(0.85, 1.15)
			var top := tall * rng.randf_range(0.8, 1.0)
			var conifer := rng.randf() < 0.28
			var trunk_r := rng.randf_range(0.12, 0.2) * clampf(tall / 9.0, 0.6, 1.4)
			if conifer:
				var ch := tall * rng.randf_range(0.92, 1.12)
				var cb := minf(clampf(thick * 0.42, 1.0, 1.8), cr * 1.05)
				# tiers closer together toward the tip (t^0.75), each overlapping the next: no ball left floating
				var steps := 11
				var yb := low * 0.75 + cb * 0.6
				var yt := ch - 0.3
				for s in steps:
					var t := float(s) / (steps - 1)
					var rr := lerpf(cb, 0.3, pow(t, 1.3))
					var y := lerpf(yb, yt, pow(t, 0.75))
					conif.append([Vector3(tx + rng.randf_range(-0.06, 0.06), y, tz + rng.randf_range(-0.06, 0.06)), rr])
				g.cyl(Vector3(tx, 0, tz), Vector3(tx, ch * 0.85, tz), trunk_r, trunk_r * 0.3, 6, m(Color(0.33, 0.24, 0.17), BARK))
			else:
				var cy := maxf(low + cr * 0.75, top - cr * 0.95)
				broad.append([Vector3(tx, cy, tz), cr])
				var n := rng.randi_range(7, 10)   # (many smaller clumps: a broken outline, not a ball)
				for i in n:
					var a := TAU * i / n + rng.randf() * 0.6
					var rr := cr * rng.randf_range(0.42, 0.66)
					var y := lerpf(low + rr * 0.7, top - rr * 0.85, rng.randf())
					var off := Vector3(cos(a), 0, sin(a)) * cr * rng.randf_range(0.4, 0.78)
					off.z *= 0.7
					broad.append([Vector3(tx, y, tz) + off, rr])
				var lean := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.1, 0.1))
				g.cyl(Vector3(tx, 0, tz), Vector3(tx, cy, tz) + lean, trunk_r, trunk_r * 0.5, 7, m(Color(0.36, 0.3, 0.24), BARK))
				# two boughs up into the crown
				for b in 2:
					var a := rng.randf() * TAU
					var from := Vector3(tx, cy * rng.randf_range(0.55, 0.75), tz) + lean * 0.6
					g.cyl(from, from + Vector3(cos(a) * cr * 0.55, cr * 0.6, sin(a) * cr * 0.4), trunk_r * 0.5, trunk_r * 0.2, 5, m(Color(0.36, 0.3, 0.24), BARK))
			x += rng.randf_range(1.9, 2.9)
		# undergrowth all along this row
		var ux := -len * 0.5 + rng.randf_range(0.0, 0.4)
		while ux < len * 0.5:
			var rr := rng.randf_range(0.6, 1.05) * clampf(thick / 4.0, 0.6, 1.0)
			brush.append([Vector3(clampf(ux, -len * 0.5 + rr * 0.5, len * 0.5 - rr * 0.5), rr * 0.75, z + rng.randf_range(-0.4, 0.4) * minf(thick, 3.0) * 0.5), rr])
			if rng.randf() < 0.6:
				var r2 := rr * rng.randf_range(0.6, 0.85)
				brush.append([Vector3(clampf(ux + rng.randf_range(-0.3, 0.3), -len * 0.5 + 0.3, len * 0.5 - 0.3), rr * 1.3 + r2 * 0.4, z + rng.randf_range(-0.3, 0.3)), r2])
			ux += rng.randf_range(0.7, 1.05)
	out.append([g.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	var sides := 7 if q == 0 else 9
	var rings := 4 if q == 0 else 6
	var conif_c := green.lerp(Color(0.1, 0.22, 0.14), 0.55)
	var brush_c := green.lerp(Color(0.3, 0.42, 0.14), 0.3)
	if not broad.is_empty():
		out.append([CP._clumps(broad, green, 3, sides, rings), CP.clump_mat(0.55, true), shadow, Transform3D(turn, Vector3.ZERO)])
	if not conif.is_empty():
		out.append([CP._clumps(conif, conif_c, 5, sides, rings - 1), CP.clump_mat(0.4, true), shadow, Transform3D(turn, Vector3.ZERO)])
	if not brush.is_empty():
		out.append([CP._clumps(brush, brush_c, 7, sides - 2, rings - 2), CP.clump_mat(0.45, true), shadow, Transform3D(turn, Vector3.ZERO)])
	# leafy sprays over every clump's outer surface (not where another clump covers it)
	var all := []
	for b in broad:
		all.append([b[0], b[1], 0])
	for b in conif:
		all.append([b[0], b[1], 1])
	for b in brush:
		all.append([b[0], b[1], 2])
	var per_m2 := 9.0 if q == 0 else 21.0
	var budget := int(len * 1050.0) + 400   # (cards ~26k of the 40k a 12 m piece may have)
	var area := 0.0
	for c in all:
		area += 4.0 * PI * float(c[1]) * float(c[1]) * 0.55
	var keep := minf(1.0, budget / maxf(area * per_m2, 1.0))
	var xf := []
	var cols := []
	var shades := [[green, green.lightened(0.15), green.darkened(0.15), green.lerp(Color(0.45, 0.55, 0.18), 0.35)],
			[conif_c, conif_c.lightened(0.12), conif_c.darkened(0.12)],
			[brush_c, brush_c.lightened(0.15), brush_c.darkened(0.12)]]
	var near := _covers(all)
	var end := len * 0.5 + 0.3
	for ci in all.size():
		var c: Array = all[ci]
		var cen: Vector3 = c[0]
		var rr: float = c[1]
		var n := int(4.0 * PI * rr * rr * 0.55 * per_m2 * keep)
		var mids: PackedVector3Array = near[ci][0]
		var covers: PackedFloat64Array = near[ci][1]
		var others := mids.size()
		var sh: Array = shades[c[2]]
		for i in n:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
			var at := cen + Vector3(d.x * 0.92, d.y * 0.85, d.z * 0.92) * rr
			if absf(at.x) > end:
				continue
			var hidden := false
			for k in others:
				if at.distance_to(mids[k]) < covers[k]:
					hidden = true
					break
			if hidden:
				continue
			xf.append(_shoot_on(at, d, rng, rng.randf_range(0.3, 0.8), rng.randf_range(1.0, 1.5), 0.03))
			cols.append((sh[rng.randi() % sh.size()] as Color).lightened(0.08 * maxf(d.y, 0.0)))
	_cards(out, Flora.shoot(0.3), Flora.material(), shadow, xf, cols, len, turn)
	out.append(["crowns", (broad + conif).map(func(c: Array) -> Array: return [turn * (c[0] as Vector3), c[1], c[1]])])   # (what you land on: border_solids.gd)
	return out


# For each clump of a tree line ([centre, radius, kind]) the others that can cover a leaf on it: [their middles, how far round each
# hides a leaf], the likeliest first. (Leaves sit at 0.92 of a clump's radius at most and a clump hides what is within 0.86 of its
# own, so only near ones count. Each leaf asked every clump for 10 m around, 200 of them: three quarters of a tree line's time.)
static func _covers(all: Array) -> Array:
	var mids := PackedVector3Array()
	var rads := PackedFloat64Array()
	var order := PackedVector2Array()   # (x, which), along the run
	var most := 0.0
	for i in all.size():
		mids.append(all[i][0])
		rads.append(all[i][1])
		order.append(Vector2(mids[i].x, i))
		most = maxf(most, rads[i])
	order.sort()
	var out := []
	out.resize(all.size())
	var first := 0
	for o in order.size():
		var i := int(order[o].y)
		var reach := rads[i] * 0.92 + 0.01   # (a centimetre to spare)
		while order[first].x < order[o].x - most * 1.78 - 0.01:
			first += 1
		var found := PackedVector2Array()   # (how much of the clump it leaves uncovered, which)
		for j in range(first, order.size()):
			if order[j].x > order[o].x + reach + most * 0.86:
				break
			var k := int(order[j].y)
			var far := mids[i].distance_to(mids[k]) - rads[k] * 0.86
			if k != i and far < reach:
				found.append(Vector2(far, k))
		found.sort()
		var at := PackedVector3Array()
		var covers := PackedFloat64Array()
		for f in found:
			var k := int(f.y)
			at.append(mids[k])
			covers.append(rads[k] * 0.86)
		out[i] = [at, covers]
	return out


# ---- the house backs ----

# `rough`: the same houses gone to seed (border_rough.gd). Every choice there comes from `r2`; `rng` is used exactly as before.
static func _houses(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int, rough := false) -> Array:
	var out := []
	var g := G.new()
	var R = load("res://scripts/border_rough.gd") if rough else null
	var r2 := RandomNumberGenerator.new()
	var weeds := []
	var tags := []
	var sol := Solids.Row.new()         # (what there is to bump into and stand on: border_solids.gd)
	if rough:
		r2.seed = rng.seed + 7177
		g.st.set_uv(Vector2.ZERO)
		tags = R.deck(r2)
	var zfront := -thick * 0.5          # the houses' fronts face out of the map: plain
	var renders := [Color(0.86, 0.8, 0.66), Color(0.9, 0.86, 0.76), Color(0.84, 0.72, 0.62), Color(0.76, 0.78, 0.74), Color(0.8, 0.82, 0.7), Color(0.88, 0.76, 0.56)]
	var bricks := [Color(0.62, 0.3, 0.22), Color(0.56, 0.32, 0.25), Color(0.66, 0.4, 0.28)]
	var roofs := [Color(0.55, 0.28, 0.18), Color(0.36, 0.36, 0.38), Color(0.48, 0.24, 0.16), Color(0.3, 0.3, 0.33)]
	var paints := [Color(0.2, 0.3, 0.24), Color(0.92, 0.92, 0.88), Color(0.24, 0.28, 0.42), Color(0.5, 0.16, 0.14), Color(0.9, 0.9, 0.86)]
	var units := []
	var x := -len * 0.5
	while x < len * 0.5 - 0.01:
		var uw := rng.randf_range(3.8, 5.8)
		if len * 0.5 - (x + uw) < 3.0:
			uw = len * 0.5 - x
		units.append([x, x + uw])
		x += uw
	var ixf := []
	var icols := []
	for ui in units.size():
		var x0: float = units[ui][0]
		var x1: float = units[ui][1]
		var uw := x1 - x0
		var storeys := 3 if tall >= 7.6 and rng.randf() < 0.45 else 2
		var sh := rng.randf_range(2.55, 2.85)
		var eaves := 0.3 + storeys * sh
		var ext := thick >= 4.2 and rng.randf() < 0.45 and uw > 3.0
		var ext_d := rng.randf_range(1.6, 2.3) if ext else 0.0
		var zb := thick * 0.5 - (ext_d if ext else rng.randf_range(0.0, 0.45))
		if rough and not ext and thick >= 4.0:
			zb = minf(zb, thick * 0.5 - 1.05)   # (room behind it for what has piled up)
		var depth := zb - zfront
		var pitch := deg_to_rad(rng.randf_range(32.0, 42.0))
		var rise := depth * 0.5 * tan(pitch)
		var room := tall * 1.06 - eaves
		if rise > room:
			rise = maxf(room, depth * 0.5 * tan(deg_to_rad(20.0)))
		if eaves + rise > tall * 1.12:
			eaves = maxf(tall * 1.12 - rise, 3.0)
			sh = (eaves - 0.3) / storeys
		var is_brick := rng.randf() < 0.38
		var wall_c: Color = (bricks[rng.randi() % bricks.size()] as Color) if is_brick else (renders[rng.randi() % renders.size()] as Color)
		if not own and not is_brick:
			wall_c = _vary(base, rng, 0.06)
		var wall := m(wall_c, BRICK if is_brick else PLASTER)
		var roof := m(roofs[rng.randi() % roofs.size()], TILE)
		var paint := m(paints[rng.randi() % paints.size()], PAINT)
		var stone := m(Color(0.74, 0.72, 0.66), DRESSED)
		var iron := m(Color(0.16, 0.17, 0.18), IRON)
		# the block
		g.box(Vector3((x0 + x1) * 0.5, eaves * 0.5, (zfront + zb) * 0.5), Vector3(uw, eaves, depth), wall)
		# the roof: two slopes from the eaves to the ridge (along the run), the back one over the eaves, gables
		var zm := (zfront + zb) * 0.5
		var over := minf(0.3, thick * 0.5 - zb + 0.001) if not ext else 0.3
		var slope_len := sqrt(pow(depth * 0.5 + over, 2.0) + pow(rise * (1.0 + over / (depth * 0.5)), 2.0))
		var sag := 0.0
		if rough:
			sag = R.roof(g, x0, x1, eaves, rise, zm, depth * 0.5, over, roof, r2, q)
		var out_up := Vector2(rise * (1.0 + over / (depth * 0.5)), depth * 0.5 + over) / slope_len   # (z, y: straight out of the back slope)
		var lip := Vector2(zb + over, eaves - rise * over / (depth * 0.5))
		sol.block(x0, x1, eaves, zfront, zb)
		sol.keep_in(x0, x1, zfront, Vector2(zm, eaves + rise + 0.15), eaves - 0.6)
		var lengths := 3 if rough else 1    # (a sagging ridge: a few straight lengths of it)
		var rl := []
		for i in lengths + 1:
			var t := float(i) / lengths
			rl.append(Solids.roof(zfront, eaves, zm, eaves + rise + 0.15 - sag * 4.0 * t * (1.0 - t), 0.1, lip + out_up * 0.12, lip))
		for i in lengths:
			sol.loft(lerpf(x0, x1, float(i) / lengths), rl[i], lerpf(x0, x1, float(i + 1) / lengths), rl[i + 1])
		for sd in ([] if rough else [-1.0, 1.0]):
			var oz: float = over if sd > 0.0 else 0.0
			var a := Vector3(0, eaves - rise * oz / (depth * 0.5), zm + sd * (depth * 0.5 + oz))
			var b := Vector3(0, eaves + rise, zm)
			var mid := (a + b) * 0.5
			var dir := (b - a).normalized()
			var nn := Vector3.RIGHT.cross(dir).normalized()
			if nn.y < 0.0:
				nn = -nn
			var bs := Basis(Vector3.RIGHT, nn, Vector3.RIGHT.cross(nn))
			g.box(Vector3((x0 + x1) * 0.5, 0, 0) + mid + nn * 0.06, Vector3(uw, 0.12, (b - a).length() + 0.04), roof, bs)
		if not rough:
			g.box(Vector3((x0 + x1) * 0.5, eaves + rise + 0.09, zm), Vector3(uw, 0.12, 0.2), m((roof as Color).darkened(0.15), TILE))
		for sx in [x0, x1]:
			var f := Vector3(-1, 0, 0) if sx == x0 else Vector3(1, 0, 0)
			g.flat(Vector3(sx, eaves, zfront), Vector3(sx, eaves, zb), Vector3(sx, eaves + rise, zm), wall, f)
		# a chimney stack on the ridge at one end, with pots
		if rng.randf() < 0.7:
			var cx := x0 + 0.5 if rng.randf() < 0.5 else x1 - 0.5
			var ch := rng.randf_range(0.9, 1.4)
			var cw := rng.randf_range(0.55, 0.9)
			var brick_c := m((bricks[rng.randi() % bricks.size()] as Color), BRICK)
			g.box(Vector3(cx, eaves + rise * 0.5 + ch * 0.5 + 0.2, zm), Vector3(cw, rise + ch + 0.4, 0.55), brick_c)
			g.box(Vector3(cx, eaves + rise + ch + 0.45, zm), Vector3(cw + 0.08, 0.1, 0.63), stone)
			sol.box(cx - cw * 0.5 - 0.04, cx + cw * 0.5 + 0.04, eaves, eaves + rise + ch + 0.5, zm - 0.315, zm + 0.315)
			var pots := rng.randi_range(1, 3)
			for pi in pots:
				var px := cx - cw * 0.5 + cw * (pi + 0.5) / pots
				var pt := eaves + rise + ch + 0.5
				g.cyl(Vector3(px, pt, zm), Vector3(px, pt + rng.randf_range(0.3, 0.5), zm), 0.1, 0.085, 8, m(Color(0.66, 0.36, 0.24), PLAIN), true)
		# windows on the back, a storey at a time; now and then shuttered or boarded up
		var per := 1 if uw < 4.4 else 2
		var door := rng.randf() < 0.45 and not ext
		var door_x := INF
		for s in storeys:
			for wi in per:
				var wx := x0 + uw * (wi + 0.5) / per + rng.randf_range(-0.15, 0.15)
				if s == 0 and door and wi == per - 1:
					# a back door with a step
					g.box(Vector3(wx, 1.02, zb + 0.03), Vector3(0.92, 2.04, 0.06), paint)
					g.box(Vector3(wx, 1.06, zb + 0.015), Vector3(1.08, 2.14, 0.035), m(Color(0.9, 0.9, 0.86), PAINT))
					g.box(Vector3(wx, 0.08, zb + 0.2), Vector3(1.2, 0.16, 0.4), stone)
					sol.box(wx - 0.6, wx + 0.6, 0.0, 0.16, zb, zb + 0.4)
					door_x = wx
					if rough:
						R.door(g, wx, zb, r2)
					continue
				var wy := 0.3 + s * sh + sh * 0.52
				var ww := rng.randf_range(0.8, 1.05)
				var wh := rng.randf_range(1.1, 1.35) if s < storeys - 1 or storeys == 2 else 0.95
				_window(G.new() if rough else g, Vector3(wx, wy, zb), ww, wh, rng, paint, stone, is_brick)
				if rough:
					R.window(g, Vector3(wx, wy, zb), ww, wh, r2, paint, stone, is_brick)
		# a gutter at the back eaves and a downpipe at one end
		var gz := zb + over - 0.05
		var gy := eaves - rise * over / (depth * 0.5) - 0.06
		var dx := x0 + 0.18 if ui % 2 == 0 else x1 - 0.18
		if rough:
			R.gutter(g, x0, x1, gy, gz, zb, dx, iron, r2)
		else:
			g.box(Vector3((x0 + x1) * 0.5, gy, gz), Vector3(uw - 0.02, 0.1, 0.11), iron)
			g.box(Vector3(dx, gy * 0.5, zb + 0.06), Vector3(0.075, gy, 0.075), iron)
		var free := [x0, x1]   # (the back wall no extension covers)
		# a back extension: one storey, a lean-to roof, one window
		if ext:
			var ex0 := x0 + 0.25 if rng.randf() < 0.5 else x0 + uw * 0.45
			var ex1 := minf(ex0 + uw * 0.5, x1 - 0.25)
			var eh := rng.randf_range(2.6, 3.0)
			var ez1 := thick * 0.5
			g.box(Vector3((ex0 + ex1) * 0.5, eh * 0.5, (zb + ez1) * 0.5), Vector3(ex1 - ex0, eh, ez1 - zb), wall)
			var a := Vector3(0, eh + 0.45, zb)
			var b := Vector3(0, eh - 0.05, ez1)
			var dir := (b - a).normalized()
			var nn := dir.cross(Vector3.RIGHT).normalized()
			if nn.y < 0.0:
				nn = -nn
			g.box(Vector3((ex0 + ex1) * 0.5, 0, 0) + (a + b) * 0.5 + nn * 0.06, Vector3(ex1 - ex0 + 0.1, 0.12, (b - a).length()), roof, Basis(Vector3.RIGHT, nn, Vector3.RIGHT.cross(nn)))
			sol.prism(ex0 - 0.05, ex1 + 0.05, [Vector2(zb, 0), Vector2(zb, eh + 0.575), Vector2(ez1, eh + 0.075), Vector2(ez1, 0)])
			_window(G.new() if rough else g, Vector3((ex0 + ex1) * 0.5, 1.45, ez1), 0.8, 1.0, rng, paint, stone, is_brick)
			free = [x0, ex0] if ex0 - x0 > x1 - ex1 else [ex1, x1]
			if rough:
				R.window(g, Vector3((ex0 + ex1) * 0.5, 1.45, ez1), 0.8, 1.0, r2, paint, stone, is_brick)
		if rough:
			R.tag(g, free[0], free[1], zb, 0.3 + sh, ui, tags, r2, q)
			R.yard(g, free[0], free[1], zb, thick * 0.5, door_x, r2, q, weeds, sol)
		# ivy up some of them
		if rng.randf() < 0.3:
			var px := rng.randf_range(x0 + 0.4, x1 - 0.4)
			var ph := rng.randf_range(0.4, 0.85) * eaves
			var ivy := [Color(0.16, 0.3, 0.1), Color(0.2, 0.36, 0.12), Color(0.12, 0.24, 0.08)]
			for i in int(ph * 1.2 * 200.0):   # (Low throws the same dice and leaves most out: fewer throws there gave it other houses past an ivied one)
				var y := pow(rng.randf(), 0.8) * ph
				var ix := px + rng.randf_range(-1.0, 1.0) * (0.3 + 0.9 * (1.0 - y / ph))
				if ix < x0 + 0.05 or ix > x1 - 0.05:
					continue
				ixf.append(_shoot_on(Vector3(ix, y + 0.05, zb + 0.004), Vector3(0, 0, 1), rng, rng.randf_range(0.1, 0.4), rng.randf_range(0.9, 1.3), 0.0))
				icols.append((ivy[rng.randi() % ivy.size()] as Color).lightened(rng.randf_range(0.0, 0.1)))
				if (rough and y > 2.2) or (q == 0 and i % 5 > 1):   # (torn down from over the graffiti)
					ixf.pop_back()
					icols.pop_back()
	out.append([g.mesh(), R.material() if rough else material(), shadow, Transform3D(turn, Vector3.ZERO)])
	_cards(out, Flora.shoot(0.1), Flora.material(), shadow, ixf, icols, len, turn)
	if rough:
		_cards(out, Flora.shoot(0.24), Flora.material(), shadow, weeds.map(func(e: Array) -> Transform3D: return e[0]), weeds.map(func(e: Array) -> Color: return e[1]), len, turn)
	out.append(sol.entry(turn))
	return out


# One back window `w` x `h` round `c` (its middle, on the wall face at c.z, facing +z): frame, a glazing bar, a sill,
# a lintel on brick; or closed shutters, or boards nailed over it.
static func _window(g: G, c: Vector3, w: float, h: float, rng: RandomNumberGenerator, paint: Color, stone: Color, brick: bool) -> void:
	var z := c.z
	var t := 0.07
	var roll := rng.randf()
	if roll < 0.12:
		# boarded up
		g.box(Vector3(c.x, c.y, z + 0.01), Vector3(w - 0.02, h - 0.02, 0.02), m(Color(0.12, 0.11, 0.1), PLAIN))      # (inside the frame's edge: flush with it, it flickered)
		for i in 3:
			var by := c.y - h * 0.32 + h * 0.32 * i + rng.randf_range(-0.05, 0.05)
			g.box(Vector3(c.x, by, z + 0.04), Vector3(w + 0.16, 0.16, 0.03), m(Color(0.55, 0.48, 0.38), CUT), Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)))
	elif roll < 0.3:
		# shutters closed
		for sd in [-1.0, 1.0]:
			g.box(Vector3(c.x + sd * w * 0.25, c.y, z + 0.035), Vector3(w * 0.5 - 0.01, h, 0.04), paint)
	else:
		var glass := m(Color(0.1, 0.13, 0.17) if rng.randf() < 0.7 else Color(0.5, 0.42, 0.3).lerp(Color(0.62, 0.3, 0.3), rng.randf()), GLASS)
		g.box(Vector3(c.x, c.y, z + 0.008), Vector3(w - t, h - t, 0.016), glass)
		g.box(Vector3(c.x, c.y, z + 0.04), Vector3(0.045, h - t, 0.05), paint)
		g.box(Vector3(c.x, c.y + h * 0.08, z + 0.04), Vector3(w - t, 0.045, 0.05), paint)
	for sd in [-1.0, 1.0]:
		g.box(Vector3(c.x + sd * (w * 0.5 - t * 0.5), c.y, z + 0.035), Vector3(t, h, 0.07), paint)
		g.box(Vector3(c.x, c.y + sd * (h * 0.5 - t * 0.5), z + 0.035), Vector3(w - t * 2.0 - 0.004, t, 0.07), paint)
	g.box(Vector3(c.x, c.y - h * 0.5 - 0.05, z + 0.06), Vector3(w + 0.16, 0.08, 0.12), stone)
	if brick:
		g.box(Vector3(c.x, c.y + h * 0.5 + 0.09, z + 0.012), Vector3(w + 0.2, 0.18, 0.024), stone)


# ---- the cliff ----

static func _cliff(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var step := 0.36 if q == 0 else 0.2
	var nx := maxi(2, ceili(len / step)) + 1
	var ny := maxi(2, ceili(tall / step)) + 1
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	noise.frequency = 0.55
	var fine := FastNoiseLite.new()
	fine.seed = noise.seed + 3
	fine.frequency = 2.6
	var zfront := thick * 0.5 - 0.1
	var zback := -thick * 0.5
	var lean := clampf(thick * 0.3 / maxf(tall, 1.0), 0.04, 0.22)
	# beds: [y bottom, how far this bed is set back]
	var beds := []
	var by := 0.0
	while by < tall:
		beds.append([by, rng.randf_range(0.0, minf(0.35, thick * 0.12))])
		by += rng.randf_range(0.6, 1.5)
	var clefts := []
	for i in int(len / 6.0 + rng.randf()):
		clefts.append([rng.randf_range(-len * 0.5 + 1.5, len * 0.5 - 1.5), rng.randf_range(0.18, 0.4), rng.randf_range(0.25, 0.6)])
	var top_of := func(x: float) -> float:
		return tall * lerpf(0.95, 0.86 + 0.14 * (0.5 + 0.5 * noise.get_noise_1d(x * 0.35 + 50.0)), _inner(x, len, 1.5))
	var depth_at := func(x: float, y: float) -> float:
		var e := _inner(x, len, 1.5)
		var d := lean * y
		var set := 0.0
		for b in beds:
			if y >= float(b[0]):
				set = b[1]
		# (each bed's foot is cut in a little: an overhang)
		var into := 0.0
		for b in beds:
			var dy := y - float(b[0])
			if dy >= 0.0 and dy < 0.12:
				into = 0.05 * (1.0 - dy / 0.12)
		d += (set + into) * e
		d += e * (0.22 * noise.get_noise_2d(x, y) + 0.05 * fine.get_noise_2d(x, y))
		for c in clefts:
			d += e * float(c[2]) * exp(-pow((x - float(c[0])) / float(c[1]), 2.0)) * smoothstep(0.0, 1.0, y)
		return clampf(d, -0.08, zfront - zback - 0.25)
	var pts := []
	var tops := []
	for i in nx:
		var x := -len * 0.5 + len * i / (nx - 1)
		var top: float = top_of.call(x)
		tops.append(top)
		var row := []
		for j in ny:
			var y := top * j / (ny - 1)
			row.append(Vector3(x, y, zfront - float(depth_at.call(x, y))))
		pts.append(row)
	var nrm := []
	for i in nx:
		var row := []
		for j in ny:
			var a: Vector3 = pts[mini(i + 1, nx - 1)][j] - pts[maxi(i - 1, 0)][j]
			var b: Vector3 = pts[i][mini(j + 1, ny - 1)] - pts[i][maxi(j - 1, 0)]
			var nn := a.cross(b).normalized()
			if nn.z < 0.0:
				nn = -nn
			row.append(nn)
		nrm.append(row)
	var g := G.new()
	var rock := m(base, ROCK)
	for i in nx - 1:
		for j in ny - 1:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			var f: Vector3 = (nrm[i][j] as Vector3) + (nrm[i + 1][j + 1] as Vector3)
			g.tri(a, b, c, nrm[i][j], nrm[i + 1][j], nrm[i + 1][j + 1], rock, rock, rock, f)
			g.tri(a, c, d, nrm[i][j], nrm[i + 1][j + 1], nrm[i][j + 1], rock, rock, rock, f)
	# the top: from the front's top edge, rounded over, back to the back face
	for i in nx - 1:
		var a: Vector3 = pts[i][ny - 1]
		var b: Vector3 = pts[i + 1][ny - 1]
		var ta: float = tops[i]
		var tb: float = tops[i + 1]
		var a2 := Vector3(a.x, ta + 0.08, a.z - 0.25)
		var b2 := Vector3(b.x, tb + 0.08, b.z - 0.25)
		g.quad(a, b, b2, a2, rock, Vector3(0, 0.6, 0.8))
		g.quad(a2, b2, Vector3(b.x, tb + 0.1, zback), Vector3(a.x, ta + 0.1, zback), rock, Vector3.UP)
		# the back: plain and upright (it faces out of the map)
		g.quad(Vector3(a.x, 0, zback), Vector3(b.x, 0, zback), Vector3(b.x, tb + 0.1, zback), Vector3(a.x, ta + 0.1, zback), rock, Vector3.BACK * -1.0)
	# the ends: from the front's line straight back
	for i in [0, nx - 1]:
		var sx := -1.0 if i == 0 else 1.0
		var f := Vector3(sx, 0, 0)
		for j in ny - 1:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			g.quad(a, b, Vector3(a.x, b.y, zback), Vector3(a.x, a.y, zback), rock, f)
		var t: Vector3 = pts[i][ny - 1]
		var tt: float = tops[i]
		g.quad(t, Vector3(t.x, tt + 0.08, t.z - 0.25), Vector3(t.x, tt + 0.1, zback), Vector3(t.x, tt, zback), rock, f)
	out.append([g.mesh(), material(), shadow, Transform3D(turn, Vector3.ZERO)])
	# boulders fallen at the foot
	var bxf := []
	var bcols := []
	var bx := -len * 0.5 + rng.randf_range(0.2, 0.6)
	while bx < len * 0.5 - 0.3:
		var s := rng.randf_range(0.25, 0.75) * clampf(thick / 4.0, 0.6, 1.2)
		var fz: float = zfront - float(depth_at.call(bx, 0.0)) + s * rng.randf_range(0.2, 0.7)
		fz = minf(fz, thick * 0.5 - s * 0.5)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		var sy := s * rng.randf_range(0.6, 0.9)
		bxf.append(Transform3D(b.scaled(Vector3(s * rng.randf_range(0.9, 1.4), sy, s)), Vector3(bx, 0.18 * sy - 0.04, fz)))
		bcols.append(_vary(base, rng, 0.12))
		bx += rng.randf_range(0.5, 1.3)
	out.append([_multi(_boulder(), bxf, bcols, turn), material(), shadow])
	# tufts and small shrubs on ledges and along the top
	var gxf := []
	var gcols := []
	var greens := [Color(0.3, 0.42, 0.14), Color(0.24, 0.36, 0.12), Color(0.38, 0.46, 0.18), Color(0.2, 0.3, 0.1)]
	var tufts := int(len * (5.0 if q == 0 else 12.0))
	for t in tufts:
		var i := rng.randi_range(1, nx - 2)
		var j := rng.randi_range(1, ny - 1)
		var nn: Vector3 = nrm[i][j]
		var on_top := rng.randf() < 0.35
		if on_top:
			j = ny - 1
		elif nn.y < 0.3:
			continue
		var at: Vector3 = pts[i][j]
		for k in rng.randi_range(3, 6):
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.0), rng.randf_range(-0.2, 1.0)).normalized()
			gxf.append(_shoot_on(at + Vector3(rng.randf_range(-0.12, 0.12), 0.02, rng.randf_range(-0.1, 0.02)), d, rng, rng.randf_range(0.5, 1.0), rng.randf_range(0.9, 1.5), 0.0))
			gcols.append(greens[rng.randi() % greens.size()])
	_cards(out, Flora.shoot(0.12), Flora.material(), shadow, gxf, gcols, len, turn)
	return out


# A boulder, about 1 across, sitting on the origin: a jittered low sphere, flat underneath.
static func _boulder() -> ArrayMesh:
	if _meshes.has("boulder"):
		return _meshes["boulder"]
	var g := G.new()
	var col := Color(1, 1, 1, (ROCK + 0.5) / 16.0)
	var sides := 8
	var rings := 5
	var pts := []
	for j in rings + 1:
		var row := []
		var t := -PI * 0.5 + PI * j / rings
		for i in sides:
			var a := TAU * i / sides
			var v := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a)) * 0.5
			var hsh := hash(Vector3i(i, j, 7))
			v *= 0.82 + float(hsh % 1000) / 1000.0 * 0.32
			v.y = maxf(v.y, -0.18)
			row.append(v)
		pts.append(row)
	for j in rings:
		for i in sides:
			var i2 := (i + 1) % sides
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i2]
			var c: Vector3 = pts[j + 1][i2]
			var d: Vector3 = pts[j + 1][i]
			var f := (a + b + c + d)
			if f.length() < 0.001:
				f = Vector3.UP if j > rings / 2 else Vector3.DOWN
			g.quad(a, b, c, d, col, f)
	_meshes["boulder"] = g.mesh()
	return _meshes["boulder"]


# ---- placement helpers ----

# Where random props must keep off a border piece (main._random_spot), as off a structure: circles along its run.
static func keep_clear(size: Vector3, pos: Vector3, rot: Vector3) -> Array:
	var out := []
	var len := maxf(size.x, size.z)
	var thick := minf(size.x, size.z)
	var along := Basis.from_euler(rot) * (Vector3.RIGHT if size.x >= size.z else Vector3.BACK)
	along.y = 0.0
	along = along.normalized() if along.length() > 0.001 else Vector3.RIGHT
	var step := maxf(thick, 1.2)
	var n := maxi(1, ceili(len / step))
	for i in n + 1:
		var at := pos + along * (-len * 0.5 + len * i / n)
		out.append([Vector2(at.x, at.z), thick * 0.5 + 0.9])
	return out
