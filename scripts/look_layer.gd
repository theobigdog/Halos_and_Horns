# What a look lays ON a piece (Models.LOOK_NAMES): the moss of "Mossy", the soot of "Charred", the snow, rime and ice of
# "Icy", the splats of "Bloodstained"; and how "Clean" reaches the dirt a piece's own shader draws.
#
# Why this file (Dec 24, the looks that did nothing): the shared overlay (Models.GRIME_SHADER) can only multiply, so
# it could darken a piece and never lighten it (no frost), red times green came out black (no blood on blue, green or
# dark things), and moss was a green tint with every joint showing through. And no look ever reached a piece's own
# material, so Clean kept the moss, cracks and stains those shaders draw. Now:
#   - `lk_lay` (GLSL below) works out what lies on one point: a thin wash (damp, smoke, a film of frost) and the body on
#     it (cushions of moss, soot, snow, dried blood), both with a color of their own, a height and a finish.
#   - A piece whose own shader calls `lk_wear` (inside `#ifdef LOOK`, just before it sets ALBEDO) gets a copy of its
#     material that lays it itself (`own`): it knows its joints, so moss, soot, ice and blood gather in them, and it costs
#     no extra pass. Without a look that line is not compiled at all: a plain piece draws exactly the shader it always did.
#   - Everything else (paint, wood, cloth) gets LAYER_SHADER as its material_overlay (`layer`), drawn over it and lit.
#   - Clean hands a copy of the material with its weather off: `cond` just under 0 (the village, the stone and the timber
#     shaders: see refined_village_a.gd) or `clean` 1.
# All of it is worked out from where a point is on the piece and where the piece stands: no per-instance values, no
# textures, nothing random, the same at every distance and on every graphics setting.
extends RefCounted

const LAID := [2, 3, 6, 7]        # the looks that lay something on a piece (the others only tone it: GRIME_SHADER)
const SEATS := 12                 # as many openings as the fire can come out of (lk_seat)
const CLEAN_COND := -0.6          # `cond` for Clean: no weather at all, about half of heaven's polish

const LOOK := "uniform int lk_look = 0;   // 2 mossy, 3 charred, 6 icy, 7 bloodstained\n"

# Pasted into every shader that lays a look, before its vertex(). Names start lk_ so they never meet the shader's own.
const LIB := """
uniform int lk_surf = 0;            // 0 stone, plaster, cloth; 1 wood; 2 paint and metal; 3 glass and lamps; 4 bars and poles
uniform bool lk_still = true;       // false: a thing that gets knocked about (its look can't come from where it stands)
uniform vec4 lk_tint : source_color = vec4(1.0);   // Creative's Color, under what lies on the piece
uniform int lk_seats = 0;           // charred: the openings fire came out of (xyz the middle of the head, w half the width);
                                    // icy: the water in it (xyz the middle of the surface, w its radius)
uniform vec4 lk_seat[12];
varying vec3 lk_lp;                 // where on the piece, in metres
varying vec3 lk_ln;
varying flat vec3 lk_at;            // where the piece stands, along its own axes: moss and soot run on from piece to piece

float lk_h(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float lk_h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float lk_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(lk_h(i), lk_h(i + vec3(1.0, 0.0, 0.0)), f.x), mix(lk_h(i + vec3(0.0, 1.0, 0.0)), lk_h(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(lk_h(i + vec3(0.0, 0.0, 1.0)), lk_h(i + vec3(1.0, 0.0, 1.0)), f.x), mix(lk_h(i + vec3(0.0, 1.0, 1.0)), lk_h(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
float lk_n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(lk_h2(i), lk_h2(i + vec2(1.0, 0.0)), f.x), mix(lk_h2(i + vec2(0.0, 1.0)), lk_h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float lk_fb(vec3 p) { return lk_n(p) * 0.55 + lk_n(p.zxy * 2.13 + 7.3) * 0.3 + lk_n(p * 4.7 + 2.9) * 0.15; }
// random cells: x how far to the nearest middle, y to the nearest border (0 on it), z the cell's own number
vec3 lk_cells(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = 8.0; float b = 8.0; vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(lk_h2(i + g), lk_h2(i + g + 19.1));
		float d = length(g + o - f);
		if (d < a) { b = a; a = d; id = i + g; } else if (d < b) { b = d; }
	}
	return vec3(a, b - a, lk_h2(id + 3.7));
}
// The way a face really looks (a smoothed normal swings over a flat side, and whatever lies on it would smear there).
vec3 lk_face(vec3 dx, vec3 dy, vec3 n) {
	vec3 g = cross(dx, dy);
	float l = length(g);
	return l > 1e-14 ? g / l * (dot(g, n) < 0.0 ? -1.0 : 1.0) : normalize(n);
}
// a flat place on any face: its position seen along the axis it looks along most
vec2 lk_q(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.y > max(a.x, a.z) + 0.002 ? p.xz : (a.x > a.z + 0.002 ? p.zy : p.xy);
}
// Splats that landed hard: a ragged round blot with a lobed edge, and the drops it threw, thick close to it, small and few
// further off, more of them on the side it was flung to. No two alike and never a drip.
// x: 1 inside one; y: how thick (its middle); z: how near a splat, for the stain round it.
// slim: 1 on bars and poles, which are nearly always hit.
vec3 lk_splats(vec2 p, float slim, float px) {
	const float SZ = 0.6;                                // at most one starts in each square of this size
	vec2 i = floor(p / SZ);
	vec3 best = vec3(0.0);
	float field = 0.0;                                   // how thick the drops fall here
	vec2 away = vec2(1.0, 0.0);
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y));
		vec2 ctr = (c + 0.15 + 0.7 * vec2(lk_h2(c + 1.7), lk_h2(c + 9.3))) * SZ;
		// (they fall in zones, bare wall between them: asked at its middle, once for the whole splat, or it is cut in two)
		float near = smoothstep(0.42, 0.62, lk_n2(ctr * 0.6 + 21.0));
		if (lk_h2(c + 5.1) > mix(0.15 + 0.62 * near, 0.9, slim)) { continue; }
		float grown = 1.0 + 0.5 * near + 0.9 * slim;
		float big = lk_h2(c + 7.7);
		float rad = (0.022 + 0.115 * big * big) * grown;
		vec2 d = p - ctr;
		float len = length(d);
		float l = len / rad;
		if (len > SZ) { continue; }
		vec2 dir = d / max(len, 0.0001);
		float turn = lk_h2(c + 3.3) * 6.2832;
		float flung = 0.5 + 0.5 * dot(dir, vec2(cos(turn), sin(turn)));
		// its edge: a few long lobes, then smaller ones
		float lobe = (lk_n2(dir * 2.7 + c * 3.1) - 0.5) * 1.1 + (lk_n2(dir * 7.0 + c * 1.7) - 0.5) * 0.45 + (lk_n2(d * 60.0 + c) - 0.5) * 0.25;
		float aa = px * 1.2 / rad + 0.03;
		float at_l = l + lobe * smoothstep(0.15, 1.0, l);
		float blot = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, at_l);
		float f = exp(-max(len - rad, 0.0) / (0.05 + rad * 1.1)) * (0.25 + 0.85 * flung) * (0.55 + 0.45 * big);
		if (f > field) { field = f; away = dir; }
		best = max(best, vec3(blot, blot * (1.0 - smoothstep(0.1, 1.05, at_l)), 1.0 - smoothstep(0.8, 1.9, l)));
	}
	// the drops: a square of each size holds one, if the splat's spray reaches it; stretched a little the way it flew
	mat2 rot = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83));
	for (int s = 0; s < 3; s++) {
		float w = s == 0 ? 0.052 : (s == 1 ? 0.027 : 0.013);
		vec2 g = rot * p / w + float(s) * 17.3;
		vec2 c = floor(g);
		float n = lk_h2(c + 4.4);
		float grow = smoothstep(0.0, 0.3, field * (s == 0 ? 0.8 : 1.15) - n);
		if (grow <= 0.0) { continue; }
		vec2 e = fract(g) - (0.32 + 0.36 * vec2(lk_h2(c + 1.1), lk_h2(c + 2.9)));
		vec2 rd = rot * away;
		e -= rd * dot(e, rd) * 0.35;
		float rr = (0.1 + 0.2 * lk_h2(c + 6.6)) * grow;
		float aa = px / w;
		float drop = (1.0 - smoothstep(rr - aa * 0.5, rr + aa * 0.5 + 0.03, length(e))) * min(1.0, rr * 2.2 / max(aa, 0.001));
		best = max(best, vec3(drop, drop * 0.45, 0.0));
	}
	return best;
}

// What lies on one point. p: where, in metres, running on from piece to piece; lkp: on the piece itself, y up from its foot;
// n: the way the face looks, on the piece; up: how far it looks up in the world; cav: 1 down in a joint or pit, 0 out on
// a face; px: metres a pixel. wash and body: color as seen, and how much of it; lift: metres.
void lk_lay(vec3 p, vec3 lkp, vec3 n, float up, float cav, float px, out vec4 wash, out vec4 body, out float lift, out float ro, out float sp) {
	wash = vec4(0.0); body = vec4(0.0); lift = 0.0; ro = 0.9; sp = 0.25;
	vec2 q = lk_q(p, n);
	float top = smoothstep(0.3, 0.75, up);                 // a ledge, a roof, the top of a thing
	float side = 1.0 - smoothstep(0.4, 0.85, abs(up));
	float under = smoothstep(0.25, 0.7, -up);
	float fk = 1.0 - smoothstep(0.0012, 0.004, px);        // a few mm still show
	float fm = 1.0 - smoothstep(0.005, 0.018, px);         // a few cm still show
	float big = lk_fb(p * 0.62 + 11.0);
	float mid = lk_n(p * 2.9 + 4.0);
	float slick = lk_surf >= 2 ? 1.0 : 0.0;
	float slim = lk_surf == 4 ? 1.0 : 0.0;
	if (lk_look == 2) {
		// ---------------- moss: full in the joints, in cushions on ledges and whatever faces the sky, climbing from the foot
		float damp = smoothstep(0.34, 0.6, big);
		float foot = smoothstep(0.85, 0.0, lkp.y + (mid - 0.5) * 1.1) * side;
		float grow = top * (0.2 + 0.42 * damp) + foot * (0.2 + 0.36 * damp) + side * (0.02 + 0.13 * damp);
		grow *= lk_surf == 3 ? 0.45 : 1.0 - 0.25 * slick * side;
		grow += slim * (0.14 + 0.2 * damp);
		float jt = cav * (0.34 + 0.4 * damp + 0.3 * foot + 0.3 * top);   // (joints first: from there it spills over the edges)
		float want = (max(grow, jt) + 0.12 * cav * top + (mid - 0.5) * 0.42) * (1.0 - under);
		vec2 w = vec2(lk_n2(q * 7.0 + 1.3), lk_n2(q * 7.0 + 8.1)) - 0.5;
		// ragged at every size, each fading out before it is smaller than a pixel or two
		float r1 = lk_n(p * 8.0 + 3.0) - 0.5;
		float r2 = mix(0.0, lk_n2(q * 23.0 + w * 0.7) - 0.5, 1.0 - smoothstep(0.012, 0.035, px));
		// cushions and tufts from warped noise (round cells read as bubble wrap: moss_glsl.gd), its strands lying two ways
		vec2 qw = q + w * 0.05;
		float dome = mix(0.5, smoothstep(0.22, 0.8, lk_n2(qw * 15.0) * 0.62 + lk_n2(qw * 34.0 + 5.0) * 0.38), fm);
		float tuft = 0.5 + (lk_n2(qw * 58.0) - 0.5) * 0.75 * (1.0 - smoothstep(0.005, 0.013, px)) + (lk_n2(qw * 130.0 + 3.0) - 0.5) * 0.5 * (1.0 - smoothstep(0.002, 0.005, px));
		float fib = mix(0.5, max(lk_n2(vec2(dot(q, vec2(0.8, 0.6)) * 480.0, dot(q, vec2(-0.6, 0.8)) * 85.0)), lk_n2(vec2(dot(q, vec2(-0.28, 0.96)) * 420.0, dot(q, vec2(0.96, 0.28)) * 70.0 + 4.0))), fk);
		float e = want + r1 * 0.36 + r2 * 0.3 + (dome - 0.45) * 0.1 + (tuft - 0.5) * 0.2 + (fib - 0.5) * 0.12;
		float cov = smoothstep(0.45, 0.52 + min(px * 2.0, 0.05), e);
		float deep = smoothstep(0.45, 0.8, e);               // how far in from its edge
		float tone = lk_n(p * 1.4 + 31.0);
		vec3 dark = mix(vec3(0.13, 0.175, 0.065), vec3(0.185, 0.195, 0.08), tone);
		vec3 lite = mix(vec3(0.31, 0.375, 0.165), vec3(0.44, 0.44, 0.215), smoothstep(0.35, 0.85, tone));
		float lit = clamp(0.08 + 0.85 * (dome - 0.18) * (0.45 + 0.55 * deep) + 0.65 * (tuft - 0.42) + 0.4 * (fib - 0.5) + 0.3 * r1 + 0.45 * r2, 0.0, 1.0);
		body = vec4(mix(dark, lite, lit), cov);
		body.rgb = mix(body.rgb, vec3(0.5, 0.5, 0.22), step(0.95, lk_h2(floor(q * 170.0))) * dome * 0.4 * fk);   // its fruiting tips
		// damp round every patch, and the shadow it throws on what it grows on: this is what gives it thickness
		float ring = smoothstep(0.3, 0.46, e) * (1.0 - under);
		wash = vec4(mix(vec3(0.19, 0.215, 0.105), vec3(0.09, 0.11, 0.05), smoothstep(0.38, 0.47, e)), max(ring * 0.5, damp * (0.1 + 0.12 * foot) * (1.0 - under)));
		lift = cov * (0.003 + 0.007 * dome * deep + 0.002 * tuft * fm + 0.0012 * fib * fk + 0.012 * r1 + 0.006 * r2) + smoothstep(0.42, 0.62, e) * 0.006;
		ro = 1.0;
		sp = 0.08;
	} else if (lk_look == 3) {
		// ---------------- soot: tongues of it up from where the fire stood, out over the head of every opening, under the eaves
		float reach = 0.5 + 2.7 * lk_n(vec3(p.x * 0.7, 3.0, p.z * 0.7));     // how high it got here
		vec3 d = vec3(p.x * 2.4, p.y * 0.62, p.z * 2.4) + (vec3(lk_n(p * 1.6), 0.0, lk_n(p * 1.6 + 9.0)) - 0.5) * 1.3;
		float t = lk_fb(d);                                 // drawn upward
		float fire = 0.98 - lkp.y / reach + (t - 0.5) * 1.7;
		fire = max(fire, under * (0.75 + (mid - 0.5) * 0.7));
		// on a roof it licks up the slope from the eaves; on a flat top it lies in scorched patches
		vec2 fall = n.xz / max(length(n.xz), 0.05);
		float across = dot(p.xz, vec2(-fall.y, fall.x));
		float lick = lk_fb(vec3(across * 1.9 + (lk_n2(q * 1.7) - 0.5) * 0.9, p.y * 0.55, 5.0)) + (lk_n(vec3(across * 5.0, p.y * 1.3, 2.0)) - 0.5) * 0.24;
		fire = mix(fire, mix(0.3 + (big - 0.45) * 2.4 + (mid - 0.5) * 0.7, 0.24 + (lick - 0.46) * 3.0, 0.65 * smoothstep(0.18, 0.4, length(n.xz))), top);
		for (int s = 0; s < lk_seats; s++) {
			vec4 o = lk_seat[s];
			vec3 v = lkp - o.xyz;
			float away = abs(dot(v, n));
			if (away > 0.45 + 0.5 * abs(n.y) || v.y < -1.7 || v.y > 3.6) { continue; }
			float ac = length(v - n * dot(v, n) - vec3(0.0, v.y, 0.0) * (1.0 - abs(n.y)));
			float hgt = 1.3 + o.w * 1.3;
			float wid = o.w * (1.0 + 0.4 * max(v.y, 0.0)) + 0.08;
			float side_t = (t - 0.5) * 1.5 + (lk_n(p * vec3(5.0, 1.6, 5.0)) - 0.5) * 0.7;      // (ragged, and drawn upward)
			float plume = smoothstep(1.75, 0.45, ac / wid + side_t) * smoothstep(1.2, 0.1, v.y / hgt + (t - 0.5) * 0.9);
			plume *= v.y > 0.0 ? 1.0 : smoothstep(1.35, 1.0, ac / o.w) * smoothstep(-1.7, 0.1, v.y);   // the frame, from its head down
			fire = max(fire, plume * 1.05);
		}
		float grit = mix(0.5, lk_n2(q * 60.0), fm);
		float e = fire + cav * 0.14 + (grit - 0.5) * 0.14 + (lk_n(p * 6.0) - 0.5) * 0.36 + (lk_n2(q * 17.0) - 0.5) * 0.34 * (1.0 - smoothstep(0.015, 0.045, px)) + (lk_n2(q * 41.0) - 0.5) * 0.24 * fm;
		float hard = lk_surf == 0 ? 0.0 : 1.0;               // (paint and wood burn with an edge, stone and plaster are smoked black)
		float burn = smoothstep(0.46, mix(0.76, 0.66, hard), e);
		float smoke = smoothstep(-0.25, 0.6, fire);
		vec3 k = lk_cells(q * (lk_surf == 1 ? vec2(17.0, 11.0) : vec2(26.0)) + (lk_n2(q * 9.0) - 0.5) * 0.8);
		float seam = (1.0 - smoothstep(0.03, 0.16, k.y)) * fm;
		vec3 coal = vec3(0.075, 0.068, 0.062) * (0.6 + 0.7 * grit) * (0.8 + 0.4 * lk_n(p * 9.0 + 5.0));
		wash = vec4(vec3(0.1, 0.085, 0.075), clamp((smoke * 0.68 + 0.14) * (0.78 + 0.3 * grit + 0.3 * (lk_n2(q * 24.0 + 5.0) - 0.4) * fm), 0.0, 0.9));
		body = vec4(coal, burn * mix(0.9, 0.94, hard));
		if (lk_surf == 1) {                                   // timber: burnt to coal, split into blocks across the grain
			body.rgb *= 1.0 - 0.75 * seam;
			body.rgb += vec3(0.09, 0.09, 0.095) * (1.0 - seam) * step(0.55, k.z) * fm;
			lift = burn * (1.0 - seam) * 0.004;
		} else if (lk_surf == 2 || lk_surf == 4) {                            // paint: blisters round the burn, gone to rusty bare metal in the middle of it
			float edge = smoothstep(0.26, 0.42, e) * (1.0 - smoothstep(0.55, 0.78, e));
			vec3 bl = lk_cells(q * 42.0);
			float bub = smoothstep(0.5, 0.18, bl.x) * step(0.35, bl.z) * edge * fm;
			lift = bub * 0.004 - burn * 0.001;
			float bare = smoothstep(0.72, 0.95, e + (lk_n2(q * 5.0) - 0.5) * 0.5);
			body.rgb = mix(body.rgb, mix(vec3(0.25, 0.16, 0.11), vec3(0.36, 0.32, 0.29), lk_n2(q * 21.0)) * (0.7 + 0.5 * grit), bare * 0.6);
			wash.rgb = mix(wash.rgb, vec3(0.05, 0.045, 0.04), bub);
			wash.a = max(wash.a, (edge * 0.5 + bub * 0.3) * 0.9);
		} else if (lk_surf == 3) {                            // glass and lamps: a brown film, thick at the burn, nothing on it is white any more
			wash = vec4(vec3(0.09, 0.07, 0.055), 0.55 + 0.35 * smoothstep(0.2, 0.7, big + (t - 0.5)));
			body.a *= 0.85;
		} else {
			lift = burn * 0.0008 * grit - burn * seam * step(0.6, lk_n(p * 1.7 + 21.0)) * 0.002;
		}
		// the edge of a burn is baked brown; ash lies in the joints and drifts on the tops
		float rim = smoothstep(0.2, 0.42, e) * (1.0 - smoothstep(0.42, 0.6, e));
		if (lk_surf != 3) { wash = mix(wash, vec4(mix(vec3(0.2, 0.14, 0.095), vec3(0.24, 0.13, 0.07), hard), 0.72), rim * mix(0.4, 0.6, hard)); }
		float ash = clamp(smoothstep(0.86, 0.97, up) * smoothstep(0.56, 0.78, lk_n(p * 2.3 + 41.0)) + cav * 0.3 * smoothstep(0.35, 0.65, mid) * (0.3 + 0.7 * burn), 0.0, 1.0);
		ash *= smoothstep(0.3, 0.7, lk_n2(q * 48.0) * 0.6 + ash * 0.5);
		body = mix(body, vec4(mix(vec3(0.34, 0.33, 0.32), vec3(0.56, 0.55, 0.53), grit), max(body.a, ash)), ash * 0.55);
		ro = mix(1.0, lk_surf == 1 ? 0.62 : 0.95, burn);
		sp = 0.18;
	} else if (lk_look == 6) {
		// ---------------- ice: snow lying on whatever can hold it, rime crusted on the faces, clear ice in the joints and in sheets
		float foot = smoothstep(0.7, 0.0, lkp.y + (mid - 0.5) * 0.5) * side;
		float lump = lk_n(p * 5.5 + 2.0);
		float grain = 0.5 + (lk_n2(q * 34.0 + mid * 3.0) - 0.5) * 0.55 * fm + (lk_n2(q * 72.0) - 0.5) * 0.6 * (1.0 - smoothstep(0.004, 0.01, px)) + (lk_n2(q * 190.0) - 0.5) * 0.5 * (1.0 - smoothstep(0.001, 0.0026, px));
		float se = top * (0.62 - 0.16 * smoothstep(0.95, 0.995, up) + 0.85 * (big - 0.42)) + (lump - 0.5) * 0.42 + foot * 0.26 + cav * 0.1 * top + (grain - 0.5) * 0.1;
		float snow = smoothstep(0.4, 0.5 + px * 3.0, se) * (1.0 - under);
		float sheet = smoothstep(0.655, 0.675 + px, lk_fb(p * vec3(1.7, 0.6, 1.7) + 27.0) + (lump - 0.5) * 0.1) * (1.0 - top);
		float ice = clamp(max(cav * (0.65 + 0.35 * mid), sheet), 0.0, 1.0);
		// rime: needles standing in little fans, thickest where the wind and the damp are, thin everywhere
		vec2 fr = q + (vec2(lk_n2(q * 5.0), lk_n2(q * 5.0 + 9.0)) - 0.5) * 0.12;
		float needle = mix(0.4, max(lk_n2(vec2(dot(fr, vec2(0.8, 0.6)) * 90.0, dot(fr, vec2(-0.6, 0.8)) * 14.0)), lk_n2(vec2(dot(fr, vec2(-0.35, 0.94)) * 80.0, dot(fr, vec2(0.94, 0.35)) * 12.0 + 4.0))) - 0.1, fm);
		float cold = big * 0.9 + mid * 0.4 + foot * 0.4 + cav * 0.25 + 0.12 * top;
		float rime = smoothstep(0.6, 1.04, cold + (lump - 0.5) * 0.35 + (lk_n2(q * 14.0 + 3.0) - 0.5) * 0.5 * (1.0 - smoothstep(0.02, 0.05, px)) + (grain - 0.5) * 0.6 + (needle - 0.35) * 0.16);
		float film = 0.1 + 0.16 * smoothstep(0.3, 0.7, big);
		wash = vec4(vec3(0.68, 0.77, 0.87), film * (1.0 - 0.6 * under));
		vec3 rc = mix(vec3(0.7, 0.78, 0.87), vec3(0.87, 0.9, 0.94), clamp(grain * 0.6 + needle * 0.6, 0.0, 1.0));
		body = vec4(rc, rime * (0.5 + 0.4 * grain) * (1.0 - 0.5 * under));
		vec3 fl = lk_cells(q * 5.0 + 3.0);
		float rimi = 1.0 - smoothstep(0.0, 0.03, abs(lk_fb(p * vec3(1.7, 0.6, 1.7) + 27.0) + (lump - 0.5) * 0.1 - 0.665));   // white where a sheet thins out
		vec3 ic = mix(vec3(0.42, 0.55, 0.66), vec3(0.66, 0.77, 0.86), smoothstep(0.25, 0.75, lk_n(p * vec3(6.0, 2.0, 6.0))));   // clear and milky in turn, as it ran and froze
		ic = mix(ic, vec3(0.86, 0.91, 0.95), rimi * (1.0 - top) * 0.7);
		ic += vec3(0.3, 0.26, 0.2) * smoothstep(0.03, 0.0, fl.y) * step(0.45, fl.z) * fm;      // white flaws where it has cracked
		body = mix(body, vec4(ic, 0.55 + 0.15 * cav + 0.2 * rimi), ice);
		vec3 sc = mix(vec3(0.74, 0.8, 0.88), vec3(0.88, 0.9, 0.93), smoothstep(0.42, 0.62, se + (lump - 0.5) * 0.2)) * (0.92 + 0.08 * grain + 0.1 * (lk_n(p * 2.2 + 13.0) - 0.4));
		body = mix(body, vec4(sc, 0.97), snow);
		if (lk_surf == 3) { body.a *= 0.75; }                 // panes: you can still see in
		for (int s = 0; s < lk_seats; s++) {                  // nothing lies or grows under water
			vec4 o = lk_seat[s];
			float wet = (lkp.y < o.y + 0.012 && lkp.y > o.y - 0.4 * o.w && length(lkp.xz - o.xz) < o.w + 0.03) ? 1.0 : 0.0;
			body.a *= 1.0 - wet; wash.a *= 1.0 - 0.5 * wet; ice *= 1.0 - wet; snow *= 1.0 - wet; rime *= 1.0 - wet;
		}
		body.rgb += vec3(step(0.994, lk_h2(floor(q * 210.0))) * fk * (rime + snow) * 0.35);   // a crystal catching the light
		lift = snow * (0.006 + 0.012 * smoothstep(0.42, 0.85, se)) + rime * (1.0 - ice) * (grain * 0.0012 * fk + needle * 0.0012 * fm) + ice * (0.002 + 0.003 * lk_n(p * vec3(6.0, 2.0, 6.0)));
		ro = mix(mix(0.8, 0.09, ice), 0.85, snow);
		sp = mix(mix(0.4, 0.6, ice), 0.35, snow);
	} else if (lk_look == 7) {
		// ---------------- blood: dried splats, never a drip; pools in the joints and on what lies flat; a stain soaked in round them
		float near = smoothstep(0.44, 0.62, big);
		vec3 a = lk_splats(q, slim, px);
		float pool = smoothstep(0.86, 0.97, up) * (1.0 - slim) * max(cav * near * smoothstep(0.45, 0.62, mid), smoothstep(0.68, 0.7 + px, big * 0.75 + mid * 0.3 + (lk_n(p * 7.0) - 0.5) * 0.16 + (lk_n2(q * 23.0) - 0.5) * 0.05));
		float m = max(a.x, pool);
		float thick = max(a.y, pool * 0.8);
		float grit = mix(0.5, lk_n2(q * 70.0), fm);
		// dry blood: red on whatever it is on, browner and crusted where it is thin, never black and never pink
		vec3 bc = mix(vec3(0.37, 0.06, 0.045), vec3(0.31, 0.024, 0.024), thick) * (0.86 + 0.26 * grit);
		body = vec4(bc, m * (0.9 + 0.08 * thick));
		float soak = smoothstep(0.5, 0.72, big + (mid - 0.5) * 0.3) * (0.55 + 0.45 * lk_n(p * 7.0));
		wash = vec4(vec3(0.3, 0.075, 0.055), max(soak * 0.14, a.z * 0.22) * (1.0 - slick));
		lift = -m * 0.0002;
		ro = mix(0.75, 0.48, thick);
		sp = 0.35;
	}
}
"""

# Straight after LIB, for the shaders that call it: the point's own color, height and finish, with the look laid on.
const WEAR := """
void lk_wear(vec3 lkp, vec3 lkn, vec3 lka, float up, float cav, float px, inout vec3 col, inout float h, inout float rough, inout float spec, inout float metal) {
	col *= pow(lk_tint.rgb, vec3(1.0 / 2.2));
	vec4 wash; vec4 body; float lift; float ro; float sp;
	lk_lay(lkp + (lk_still ? lka : vec3(0.0)), lkp, lk_face(dFdx(lkp), dFdy(lkp), lkn), up, cav, px, wash, body, lift, ro, sp);
	col = mix(mix(col, wash.rgb, wash.a), body.rgb, body.a);
	h = h * (1.0 - (lk_look == 3 || lk_look == 7 ? 0.1 : 0.75) * body.a) + lift + 0.00001;   // (never just 0: some shaders skip their bump there)
	rough = mix(mix(rough, ro, wash.a * 0.4), ro, body.a);
	spec = mix(spec, sp, body.a);
	metal *= 1.0 - body.a;
}
vec3 lk_bump(vec3 v, vec3 n, vec3 dpx, vec3 dpy, float hx, float hy, float px) {
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2);
	grad *= min(1.0, abs(det) * 0.7 / max(length(grad), 1e-12));
	return normalize(abs(det) * n - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""
const VERTEX := """void vertex() {
	vec3 lk_s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lk_lp = VERTEX * lk_s;
	lk_ln = NORMAL;
	lk_at = floor(vec3(dot(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz) / lk_s.x, dot(MODEL_MATRIX[3].xyz, MODEL_MATRIX[1].xyz) / lk_s.y, dot(MODEL_MATRIX[3].xyz, MODEL_MATRIX[2].xyz) / lk_s.z) * 1000.0 + 0.5) / 1000.0;
"""

# Drawn over any other material, lit like it. (blend_mix: it can lighten as well as darken, which multiplying never could.)
const LAYER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley;
""" + LOOK + LIB + VERTEX + """}
void fragment() {
	float px = max(length(dFdx(lk_lp)), length(dFdy(lk_lp)));
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec4 wash; vec4 body; float lift; float ro; float sp;
	lk_lay(lk_lp + (lk_still ? lk_at : vec3(0.0)), lk_lp, lk_face(dFdx(lk_lp), dFdy(lk_lp), lk_ln), up, 0.0, px, wash, body, lift, ro, sp);
	float a = 1.0 - (1.0 - wash.a) * (1.0 - body.a);
	vec3 c = pow(max(wash.rgb, vec3(0.0)), vec3(2.2)) * wash.a * (1.0 - body.a) + pow(max(body.rgb, vec3(0.0)), vec3(2.2)) * body.a;
	ALBEDO = c / max(a, 0.001);
	ALPHA = a;
	ROUGHNESS = mix(0.9, ro, body.a);
	SPECULAR = mix(0.2, sp, body.a);
	METALLIC = 0.0;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(lift) * r1 + dFdy(lift) * r2);
	grad *= min(1.0, abs(det) * 0.7 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""

const FUZZ := "vec4 moss_fuzz(vec2 q, float cover, float px, vec3 dark, vec3 light, out float mh) {"   # (moss_glsl.gd)

static var _layer: Shader
static var _layers := {}     # "look|surf|still|seats" -> ShaderMaterial
static var _shaders := {}    # a piece's Shader (instance id) -> its copy with the look compiled in, or null
static var _owns := {}       # "material|look|color|seats" -> ShaderMaterial
static var _from := {}       # one of ours (instance id) -> the material it was made from


static func layer_shader() -> Shader:
	if _layer == null:
		_layer = load("res://scripts/shader_ahead.gd").of(LAYER_SHADER)
	return _layer


# The layer drawn over a material that can't lay a look itself. `look` is one of LAID.
static func layer(look: int, surf := 0, still := true, seats := PackedVector4Array()) -> ShaderMaterial:
	var key := "%d|%d|%d|%s" % [look, surf, int(still), hash(seats) if not seats.is_empty() else 0]
	if not _layers.has(key):
		var m := ShaderMaterial.new()
		m.shader = layer_shader()
		m.set_shader_parameter("look", look)   # (read by whoever asks an overlay which look it is; the shader has lk_look)
		_fill(m, look, surf, still, Color.WHITE, seats)
		_layers[key] = m
	return _layers[key]


static func _fill(m: ShaderMaterial, look: int, surf: int, still: bool, color: Color, seats: PackedVector4Array) -> void:
	m.set_shader_parameter("lk_look", look)
	m.set_shader_parameter("lk_surf", surf)
	m.set_shader_parameter("lk_still", still)
	m.set_shader_parameter("lk_tint", color)
	m.set_shader_parameter("lk_seats", mini(seats.size(), SEATS))
	if not seats.is_empty():
		var s := seats.duplicate()
		s.resize(SEATS)
		m.set_shader_parameter("lk_seat", s)


# The places on a piece a look has to know (lk_seat): where fire came out, or the water no frost lies under.
static func spots_of(node: Node, look: int) -> PackedVector4Array:
	return seats_of(node) if look == 3 else (_pools_of(node) if look == 6 else PackedVector4Array())


static func _pools_of(node: Node) -> PackedVector4Array:
	var out := PackedVector4Array()
	for c in node.find_children("*Water", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.mesh == null or out.size() == SEATS:
			continue
		var b := mi.mesh.get_aabb()
		var s := _scale_in(mi, node)
		out.append(Vector4((mi.position.x + b.get_center().x) * s.x, (mi.position.y + b.end.y) * s.y, (mi.position.z + b.get_center().z) * s.z, minf(b.size.x * s.x, b.size.z * s.z) * 0.5))
	return out


static func _scale_in(mi: Node3D, node: Node) -> Vector3:
	var s := mi.transform.basis.get_scale()
	var at: Node = mi if mi == node else mi.get_parent()
	while at is Node3D and at != mi:
		s *= (at as Node3D).transform.basis.get_scale()
		if at == node:
			break
		at = at.get_parent()
	return s


# Where fire came out of a piece: the heads of its windows (the panes are found in its glass meshes), about two in three of
# them. In the piece's own space, in metres; w is half the width.
static var _seats := {}
static func seats_of(node: Node) -> PackedVector4Array:
	var out := PackedVector4Array()
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var n := str(mi.name).to_lower()
		if not (n.begins_with("glass") or n.ends_with("_glass")) or n.begins_with("door") or mi.mesh == null:
			continue
		var s := _scale_in(mi, node)
		var key := "%d|%s" % [mi.mesh.get_instance_id(), s.snappedf(0.001)]
		if not _seats.has(key):
			_seats[key] = _openings(mi.mesh, s)
		out.append_array(_seats[key])
	return out


static func _openings(mesh: Mesh, s: Vector3) -> PackedVector4Array:
	var f := mesh.get_faces()
	var boxes: Array[AABB] = []
	for t in f.size() / 3:
		var b := AABB(f[t * 3] * s, Vector3.ZERO).expand(f[t * 3 + 1] * s).expand(f[t * 3 + 2] * s)
		var n := (f[t * 3 + 1] * s - f[t * 3] * s).cross(f[t * 3 + 2] * s - f[t * 3] * s).normalized()
		if absf(n.y) > 0.5:
			continue   # (a skylight)
		b = b.grow(0.07)   # (over a glazing bar)
		var i := 0
		while i < boxes.size():
			if boxes[i].intersects(b):
				b = b.merge(boxes[i])
				boxes.remove_at(i)
				i = 0
			else:
				i += 1
		boxes.append(b)
	boxes.sort_custom(func(a: AABB, b: AABB) -> bool: return a.position.y < b.position.y if absf(a.position.y - b.position.y) > 0.01 else (a.position.x < b.position.x if absf(a.position.x - b.position.x) > 0.01 else a.position.z < b.position.z))
	var out := PackedVector4Array()
	var room := boxes.size()
	for i in boxes.size():
		var b := boxes[i]
		if b.size.y < 0.3 or maxf(b.size.x, b.size.z) > 6.0:
			continue
		var c := b.get_center()
		var dice := fposmod(sin(c.x * 12.9 + c.y * 78.2 + c.z * 37.7) * 43758.5, 1.0)
		if boxes.size() > 2 and dice > (0.75 if room <= 16 else float(SEATS) / room):
			continue
		if out.size() < SEATS:
			out.append(Vector4(c.x, b.end.y - 0.07, c.z, maxf(b.size.x, b.size.z) * 0.5 - 0.07))
	return out


# The material a piece's own (`m`) becomes under a look: itself when the look changes nothing in it.
static func own(m: Material, look: int, color := Color.WHITE, seats := PackedVector4Array(), still := true) -> Material:
	if m != null and _from.has(m.get_instance_id()):
		m = _from[m.get_instance_id()]   # (dressed again: a color picked after the look)
	if m is BaseMaterial3D and look == 1:
		if not _owns.has(m.get_instance_id()):
			var p := m.duplicate() as BaseMaterial3D   # (Clean: paint and boards washed and waxed, a little brighter)
			p.roughness *= 0.6
			p.albedo_color = Color(p.albedo_color.r * 1.07, p.albedo_color.g * 1.07, p.albedo_color.b * 1.07, p.albedo_color.a)
			_owns[m.get_instance_id()] = p
			_from[p.get_instance_id()] = m
		return _owns[m.get_instance_id()]
	if not m is ShaderMaterial or (m as ShaderMaterial).shader == null or not (look == 1 or look in LAID):
		return m
	var src: ShaderMaterial = m
	var code := src.shader.code
	var weathers := "uniform float cond" in code
	var has_clean := "uniform float clean" in code
	var sh := _looked(src.shader) if look != 1 else null
	if look == 1 and not weathers and not has_clean:
		return src
	if look != 1 and sh == null:
		return src
	var key := "%d|%d|%s|%s|%d" % [src.get_instance_id(), look, color.to_html(false) if sh != null else "", hash(seats) if not seats.is_empty() else 0, int(still)]
	if not _owns.has(key):
		var c := src.duplicate() as ShaderMaterial
		if sh != null:
			c.shader = sh
			_fill(c, look, int(_num(src, "surf_kind")), still, color, seats)
		if weathers and look != 2 and look != 7 and _num(src, "cond") == 0.0:
			# (Clean: no weather. Burnt or frozen over, its own moss is gone too)
			c.set_shader_parameter("cond", CLEAN_COND if look == 1 else -0.02)
		if has_clean and look != 2 and look != 7:
			c.set_shader_parameter("clean", 1.0)
		_owns[key] = c
		_from[c.get_instance_id()] = src
	return _owns[key]


# Is a mesh all bars and poles (a swing's frame, a ladder)? Its own surface next to its box's.
static var _bars := {}
static func is_bars(mesh: Mesh) -> bool:
	if mesh == null:
		return false
	var id := mesh.get_instance_id()
	if not _bars.has(id):
		var b := mesh.get_aabb().size
		var box := 2.0 * (b.x * b.y + b.y * b.z + b.z * b.x)
		var f := mesh.get_faces()
		var area := 0.0
		var step := 3 * maxi(1, f.size() / 4500)   # (a sample of a big one: about 1,500 triangles tell enough)
		for t in range(0, f.size(), step):
			area += (f[t + 1] - f[t]).cross(f[t + 2] - f[t]).length() * 0.5
		_bars[id] = b.length() > 1.2 and area * step / 3 < box * 0.3
	return _bars[id]


# Does this material lay the look itself (no layer over it)?
static func lays(m: Material) -> bool:
	return m is ShaderMaterial and _from.has(m.get_instance_id()) and "#define LOOK\n" in (m as ShaderMaterial).shader.code


static func _num(m: ShaderMaterial, param: String) -> float:
	var v = m.get_shader_parameter(param)
	return float(v) if v != null else 0.0


# A piece's shader with the look compiled in, or null when it has no place for one.
static func _looked(sh: Shader) -> Shader:
	var id := sh.get_instance_id()
	if not _shaders.has(id):
		var out: Shader = null
		if "#ifdef LOOK" in sh.code:
			# (the line ends evened out: a script is CRLF on Windows and LF in a released game)
			out = load("res://scripts/shader_ahead.gd").of(sh.code.replace("\r", "").replace("shader_type spatial;", "shader_type spatial;\n#define LOOK\n" + LOOK) \
					.replace("void vertex() {", (LIB + WEAR + VERTEX).replace("\r", "")) \
					.replace(FUZZ, FUZZ + "\n\tif (lk_look == 2) { mh = 0.0; return vec4(0.0); }   // (Mossy brings its own)"))
		_shaders[id] = out
	return _shaders[id]


# For fx_warmup: the layer, each kind of surface once.
static func materials() -> Array:
	return [layer(2), layer(3), layer(6), layer(7)]
