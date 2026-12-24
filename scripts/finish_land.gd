# Rocks, hills and pines at the finish of the hand-built crowns (Ted, Dec 23: "the same level of finish please").
# They replace refined_village_c.gd's `_land` and refined_trees.gd's `_pine`, with the same sizes, footprints and heights
# to stand on.
#
#   Stone    a block is a convex shape cut from planes, every edge of it broken off (_solid): flat faces, worn edges. Loose
#            rocks are the old boulder's own planes, split along its bedding and joints. A hill's side is hundreds of
#            blocks out of a small quarry of shapes (_quarry), laid in beds over a dark core that closes every gap.
#   Turf     the old top, to the centimetre, with a rolled, ragged lip over a band of soil.
#   Needles  boughs, grass, fern and ivy are cards cut from one drawing (tools/make_land_textures.gd). They hang in a
#            MultiMeshInstance3D of one instance: Models lays its overlay (grime, looks, snow) on every MeshInstance3D and
#            would paint the holes too. Looks and Colour reach them through `dress` (Models._add_grime / tint call it).
# Everything is seeded by the model's id: every copy, on every screen, is the same.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Timber = preload("res://scripts/refined_timber.gd")
const FK = preload("res://scripts/fine_kit.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")

const BUILDERS := {
	"medieval/rock_single_A": "_rock", "medieval/rock_single_B": "_rock", "medieval/rock_single_C": "_rock",
	"medieval/rock_single_D": "_rock", "medieval/rock_single_E": "_rock",
	"medieval/resource_stone": "_stone_pile", "medieval/building_bridge_A": "_bridge", "medieval/building_bridge_B": "_bridge",
	"halloween/tree_pine_green_large": "_pine", "halloween/tree_pine_green_medium": "_pine", "halloween/tree_pine_green_small": "_pine",
	"halloween/tree_pine_orange_large": "_pine", "halloween/tree_pine_orange_medium": "_pine", "halloween/tree_pine_orange_small": "_pine",
	"halloween/tree_pine_yellow_large": "_pine", "halloween/tree_pine_yellow_medium": "_pine", "halloween/tree_pine_yellow_small": "_pine",
	"medieval/tree_single_A": "_pine", "medieval/trees_A_large": "_grove", "medieval/trees_A_medium": "_grove", "medieval/trees_A_small": "_grove",
	"medieval/hill_single_A": "_land", "medieval/hill_single_B": "_land", "medieval/hill_single_C": "_land",
	"medieval/hills_A": "_land", "medieval/hills_B": "_land", "medieval/hills_C": "_land",
	"medieval/hills_A_trees": "_land", "medieval/hills_B_trees": "_land", "medieval/hills_C_trees": "_land",
	"medieval/mountain_A": "_land", "medieval/mountain_A_grass": "_land", "medieval/mountain_A_grass_trees": "_land",
	"medieval/mountain_B": "_land", "medieval/mountain_B_grass": "_land", "medieval/mountain_B_grass_trees": "_land",
	"medieval/mountain_C": "_land", "medieval/mountain_C_grass": "_land", "medieval/mountain_C_grass_trees": "_land",
}

const DIR := "res://assets/textures/land/"
# Where each thing is in cards.png, in metres of its 4 x 2 (y down from the top)
const CARDS := {
	"bough_a": Rect2(0.0, 0.0, 1.0, 2.0), "bough_b": Rect2(1.0, 0.0, 1.0, 2.0), "leader": Rect2(2.0, 0.0, 0.5, 1.0),
	"ivy": Rect2(2.5, 0.0, 0.5, 1.0), "fern": Rect2(3.0, 0.0, 0.5, 1.0),
	"tuft_0": Rect2(3.5, 0.0, 0.5, 0.5), "tuft_1": Rect2(3.5, 0.5, 0.5, 0.5), "tuft_2": Rect2(2.0, 1.0, 0.5, 0.5), "tuft_3": Rect2(2.5, 1.0, 0.5, 0.5),
	"fringe": Rect2(2.0, 1.5, 2.0, 0.5),
}

const GRANITE := Color(0.435, 0.43, 0.41)
const SANDSTONE := Color(0.555, 0.48, 0.38)
const LIME := Color(0.6, 0.585, 0.535)     # dressed limestone
const GRASS := Color(0.29, 0.445, 0.165)
const SOIL := Color(0.33, 0.235, 0.155)
const NEEDLES := {
	"green": [Color(0.165, 0.325, 0.165), Color(0.21, 0.375, 0.17), Color(0.135, 0.285, 0.16)],
	"yellow": [Color(0.86, 0.6, 0.14), Color(0.94, 0.72, 0.22), Color(0.72, 0.5, 0.12)],
	"orange": [Color(0.8, 0.36, 0.09), Color(0.88, 0.47, 0.13), Color(0.64, 0.26, 0.08)],
}


static func _village() -> GDScript:
	return RM.village_c()


# ---------------------------------------------------------------- materials

const STONE_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// Vertex colour: the stone's own colour, alpha how worn (1 a broken-off edge). UV: x which stone it is, y how open to the sky (0 in a joint)
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float beds = 0.0;
uniform float mossy = 1.0;
uniform float dressed = 0.0;       // 1: cut by a mason (his chisel's strokes on it, no mica, fewer cracks)
uniform float foot = 0.0;          // how far up from the ground it is green, metres
uniform vec2 drill = vec2(-1.0);   // the tops of two courses that still carry the quarry's drill holes
varying vec3 lp;
varying vec3 ln;
varying vec2 kk;
""" + MossGL.LIB + """
void vertex() { lp = VERTEX; ln = NORMAL; kk = UV; }
vec4 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z; }
vec3 trin(vec3 p, vec3 w) {
	vec2 a = texture(rock_n, p.zy).xy * 2.0 - 1.0;
	vec2 b = texture(rock_n, p.xz).xy * 2.0 - 1.0;
	vec2 c = texture(rock_n, p.xy).xy * 2.0 - 1.0;
	return vec3(0.0, -a.y, a.x) * w.x + vec3(b.x, 0.0, -b.y) * w.y + vec3(c.x, -c.y, 0.0) * w.z;
}
void fragment() {
	vec3 n0 = normalize(ln);
	vec3 w = pow(abs(n0), vec3(6.0));
	w /= w.x + w.y + w.z;
	float sd = floor(kk.x + 0.5);
	vec3 off = vec3(fract(sd * 0.371), fract(sd * 0.613), fract(sd * 0.837));
	vec3 p = lp * 0.5 + off;
	vec4 a = tri(rock, p, w);
	vec4 f = tri(rock, p * 3.3 + 0.37, w);
	vec4 m = tri(rock, lp * 0.13 + 0.2, w);
	// (a mason's face is flat: with the wide hollows of a broken one, a low sun turned it to dark blotches)
	vec3 bump = trin(p, w) * mix(1.25, 0.4, dressed) + trin(p * 3.3 + 0.37, w) * mix(0.6, 0.5, dressed);
	float open = kk.y;
	vec3 c = COLOR.rgb;
	float worn = COLOR.a;
	vec4 g = tri(rock, lp * 4.3 + off.zxy, w);
	c *= mix(0.5 + 0.7 * a.r + 0.3 * f.r, 0.76 + 0.32 * a.r + 0.16 * f.r, dressed);
	c *= 0.8 + 0.4 * m.r;
	float px = length(fwidth(lp));
	vec3 chis = vec3(0.0);
	float near = 1.0 - smoothstep(0.002, 0.01, px);
	if (beds > 0.5) {
		// sandstone: fine laminae, rusty and pale by turns, wandering a little
		float y = lp.y + (m.r - 0.5) * 0.35 + off.y * 0.3;
		float lam = texture(rock, vec2((lp.x + lp.z) * 0.05 + off.x, y * 0.9)).r;
		float lam2 = texture(rock, vec2((lp.x - lp.z) * 0.11, y * 2.7)).r;
		float side = 1.0 - w.y;
		c = mix(c, c * vec3(1.1, 0.88, 0.68), smoothstep(0.5, 0.75, lam) * 0.6 * side);
		c = mix(c, c * vec3(1.12, 1.12, 1.08), smoothstep(0.5, 0.3, lam) * 0.7 * side);
		c *= 1.0 - 0.2 * smoothstep(0.55, 0.7, lam2) * side * near;
	} else if (dressed > 0.5) {
		// a mason's stone: rows of short slanting strokes, every block its own way, worn away in places
		vec2 fq = w.y > 0.5 ? lp.xz : (w.x > w.z + 0.002 ? lp.zy : lp.xy);
		float ang = (fract(sd * 0.471) - 0.5) * 0.7 + (fract(sd * 0.317) < 0.5 ? 0.75 : 2.4);
		vec2 dr = vec2(cos(ang), sin(ang));
		float t = (dot(fq, dr) + (a.r - 0.5) * 0.05 + (m.r - 0.5) * 0.1) / 0.03;
		float fr = fract(t);
		float stroke = texture(rock, vec2(floor(t) * 0.137 + off.x, dot(fq, vec2(-dr.y, dr.x)) * 0.8 + floor(t) * 0.31)).r;
		float tool = smoothstep(0.46, 0.64, stroke) * (1.0 - smoothstep(0.01, 0.026, px)) * (1.0 - worn) * step(0.6, max(w.x, max(w.y, w.z)));
		float sl = (fr < 0.28 ? -1.0 : 0.42) * 0.2 * tool;
		chis = (w.y > 0.5 ? vec3(dr.x, 0.0, dr.y) : (w.x > w.z + 0.002 ? vec3(0.0, dr.y, dr.x) : vec3(dr.x, dr.y, 0.0))) * sl;
		c *= 1.0 - 0.13 * tool * (1.0 - smoothstep(0.0, 0.34, fr)) + 0.04 * tool;
		c = mix(c, c * vec3(1.1, 1.0, 0.84), smoothstep(0.42, 0.7, m.r) * 0.9);
		c = mix(c, c * vec3(0.9, 0.93, 0.95), smoothstep(0.5, 0.3, m.r) * 0.7);
		// the rain's own streaks down its sides
		float hor = w.x > w.z + 0.002 ? lp.z : lp.x;
		float run = texture(rock, vec2(hor * 0.7, lp.y * 0.045 + 0.3)).r;
		c *= 1.0 - 0.17 * smoothstep(0.52, 0.72, run) * (1.0 - w.y);
		// half of each hole the quarry drilled to split the block off
		for (int i = 0; i < 2; i++) {
			float top = i == 0 ? drill.x : drill.y;
			float dn = top - lp.y;
			if (dn > 0.0 && dn < 0.3 && w.x > 0.8 && fract(sd * 0.619) > 0.3) {
				float hx = (fract(hor / 0.21 + sd * 0.3) - 0.5) * 0.21;
				float r = 0.017;
				if (abs(hx) < r) {
					chis += vec3(0.0, 0.0, -hx / r * 1.1);
					c *= mix(0.55, 0.9, abs(hx) / r) * mix(1.0, 0.75, smoothstep(0.25, 0.3, dn));
				}
			}
		}
	} else {
		// granite: dark mica and pale feldspar in the grain, warmer and cooler blocks
		c = mix(c, c * vec3(1.08, 1.0, 0.9), smoothstep(0.45, 0.7, m.r) * 0.8);
		c = mix(c, c * 0.62, smoothstep(0.62, 0.78, g.a) * 0.45 * near);
		c = mix(c, c * 1.32, smoothstep(0.36, 0.22, g.a) * 0.4 * near);
	}
	c *= 1.0 - (0.5 * a.g + 0.22 * f.g * near) * (1.0 - 0.7 * dressed);
	// the broken edges: fresher and paler, scuffed, not a drawn line
	c = mix(c, c * 1.22 + 0.03, worn * smoothstep(0.25, 0.75, a.r + 0.3 * (f.a - 0.5)) * 0.75);
	// lichen: pale crusts, now and then orange
	float li = mix(1.0, mossy * 0.7, dressed) * a.b * smoothstep(0.35, 0.6, open) * smoothstep(-0.5, 0.2, n0.y);
	vec3 crust = mix(vec3(0.68, 0.7, 0.58), vec3(0.8, 0.52, 0.16), step(0.62, m.g + fract(sd * 0.29 + off.x) * 0.75));
	c = mix(c, crust * (0.82 + 0.3 * f.r), li * 0.6);
	// joints and undersides: dark and damp
	c *= mix(0.3, 1.0, smoothstep(0.0, 0.85, open));
	vec3 n = normalize(n0 + bump * (1.0 - 0.35 * dressed) + chis);
	// moss: in hollows and cracks, on what faces the sky, in patches that end raggedly
	vec2 q = moss_q(lp, n0);
	float damp = m.b * 0.25 + (1.0 - m.r) * 0.9 + (0.5 - a.r) * 0.55 + a.g * 0.28 + (0.75 - open) * 0.5;
	float wet = smoothstep(0.1, 0.85, n.y) * mossy;
	c = mix(c, c * vec3(0.72, 0.8, 0.5), wet * smoothstep(0.3, 0.6, damp) * 0.7);   // (a green stain round it)
	float cover = smoothstep(0.3, 0.85, n.y) * smoothstep(0.42, 0.8, damp + (g.r - 0.5) * 0.3) * mossy;
	if (foot > 0.0) {   // (standing in damp ground: green from the foot up, thinning out)
		float low = 1.0 - clamp(lp.y / foot, 0.0, 1.0);
		c = mix(c, c * vec3(0.62, 0.74, 0.44), smoothstep(0.1, 0.9, low + (0.5 - m.r) * 0.9) * 0.8);
		cover = max(cover, smoothstep(0.62, 1.0, low * 0.75 + a.g * 0.35 + (0.5 - m.r) * 0.8 + (g.r - 0.5) * 0.3));
	}
	float mh;
	vec4 mo = moss_fuzz(q, cover, max(fwidth(q.x), fwidth(q.y)), vec3(0.15, 0.21, 0.065), vec3(0.31, 0.39, 0.13), mh);
	c = mix(c, mo.rgb * mix(0.55, 1.0, open), mo.a);
	n = normalize(mix(n, normalize(n0 + bump * 0.25), mo.a));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.86 - 0.12 * f.a, 0.97, mo.a);
	SPECULAR = mix(0.32, 0.1, mo.a);
	NORMAL = normalize(mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * n));
}
"""

const TURF_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// Vertex colour: rgb the grass's or soil's colour, alpha 1 grass .. 0 soil. UV.y how open to the sky.
uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 lp;
varying vec3 ln;
varying float open;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = VERTEX; ln = NORMAL; open = UV.y; }
void fragment() {
	vec3 n0 = normalize(ln);
	vec3 an = abs(n0);
	bool flat_ = an.y > max(an.x, an.z) * 0.8;
	vec2 q = flat_ ? lp.xz : (an.x > an.z + 0.002 ? lp.zy : lp.xy);
	float big = vn(lp.xz * 0.45 + 3.0) * 0.7 + vn(lp.xz * 1.3) * 0.3;
	float mid = vn(lp.xz * 1.1 + 17.0) * 0.65 + vn(lp.xz * 3.1) * 0.35;
	vec4 t = texture(turf, q * 0.5);
	vec4 t2 = texture(turf, vec2(q.y, -q.x) * 0.31 + 0.4);
	float two = smoothstep(0.4, 0.6, mid);
	vec4 g = mix(t, t2, two * 0.6);
	vec3 base = COLOR.rgb;
	vec3 c = base * (0.42 + 1.5 * g.r);
	c = mix(c, c * vec3(1.3, 1.12, 0.7), smoothstep(0.5, 0.8, big) * 0.6);
	c = mix(c, c * vec3(0.74, 0.92, 0.78), smoothstep(0.5, 0.28, mid) * 0.6);
	c = mix(c, vec3(0.6, 0.56, 0.3) * (0.5 + 1.1 * g.r), g.g * 0.6);
	c = mix(c, base * vec3(0.72, 1.0, 0.95) * (0.4 + 1.1 * g.r), g.b * 0.8);
	vec2 tn = (texture(turf_n, q * 0.5).xy * 2.0 - 1.0) * 0.7;
	// soil: loam with grit and small stones in it
	vec4 a = texture(rock, q * 0.9);
	vec4 b = texture(rock, q * 2.6 + 0.3);
	vec3 s = SOILC * (0.55 + 0.5 * a.r + 0.4 * b.r) * (1.0 - 0.4 * a.g);
	s = mix(s, vec3(0.52, 0.47, 0.4) * (0.7 + 0.5 * b.r), smoothstep(0.62, 0.78, b.b) * 0.7);
	vec2 sn = (texture(rock_n, q * 0.9).xy * 2.0 - 1.0) * 0.9 + (texture(rock_n, q * 2.6 + 0.3).xy * 2.0 - 1.0) * 0.6;
	float k = smoothstep(0.42, 0.58, COLOR.a + (g.r - 0.4) * 0.5 + (b.r - 0.5) * 0.35);
	c = mix(s, c, k);
	c *= mix(0.32, 1.0, open);
	vec2 bn = mix(sn, tn, k);
	vec3 n = n0 + (flat_ ? vec3(bn.x, 0.0, -bn.y) : (an.x > an.z + 0.002 ? vec3(0.0, -bn.y, bn.x) : vec3(bn.x, -bn.y, 0.0)));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * n));
}
"""

const CARD_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Vertex colour: rgb the plant's colour, alpha how open to the sky (0 deep in the tree). UV2: x how far it swings, y its own beat
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform int look = 0;
uniform float much = 1.0;   // how strongly the look takes (grass follows the turf it stands in, which the overlay only stains)
uniform vec3 tint = vec3(1.0);
global uniform float snow_cover;
varying vec3 lp;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.3 + w.x * 0.7 + w.z * 0.5 + UV2.y * 6.3) * 0.6 + sin(TIME * 2.7 + w.x * 1.9 + UV2.y * 17.0) * 0.3;
	VERTEX += vec3(s * 0.05, s * 0.025, s * 0.04) * UV2.x;
	lp = VERTEX;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 sz = vec2(textureSize(tex, 0));
	vec2 dx = dFdx(UV) * sz; vec2 dy = dFdy(UV) * sz;
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	// (cut-outs thin away as they get small: hold on to more of them the further off they are)
	if (t.a * (1.0 + min(lod, 4.0) * 0.2) < 0.4) { discard; }
	float open = COLOR.a;
	vec3 c = COLOR.rgb * (0.45 + 1.15 * t.r);
	c = mix(c, c * vec3(1.3, 1.25, 0.9) + vec3(0.015, 0.02, 0.0), t.b * 0.45);
	c = mix(c, vec3(0.4, 0.29, 0.19) * (0.45 + 0.9 * t.r), smoothstep(0.35, 0.8, t.g) * 0.9);
	c *= mix(0.3, 1.0, open);
	// (a picked colour: green needles times red are black, so a strong one takes the needles' own light and shade instead.
	// Grass is only multiplied, like the turf under it.)
	float strong = much > 0.5 ? smoothstep(0.1, 0.45, max(tint.r, max(tint.g, tint.b)) - min(tint.r, min(tint.g, tint.b))) : 0.0;
	c = mix(c * tint, tint * dot(c, vec3(0.5, 0.75, 0.35)) * 1.5, strong * 0.85);
	vec3 was = c;
	if (look == 2) { c *= vec3(0.8, 1.05, 0.7); }
	else if (look == 3) { c = mix(c * 0.25, vec3(0.07, 0.06, 0.055), 0.6); }
	else if (look == 4) { c = mix(c, dot(c, vec3(0.4, 0.5, 0.1)) * vec3(1.25, 0.95, 0.55), 0.75); }
	else if (look == 5) { c *= vec3(0.5, 0.46, 0.58); }
	else if (look == 6) { c = mix(c, vec3(0.86, 0.93, 1.0) * (0.55 + 0.6 * t.r), 0.55 * open); }
	else if (look == 7) {   // (splattered in the same way and as finely as the stain on the stone: Models' overlay)
		float bl = smoothstep(0.68, 0.76, n3(lp * 2.6 + 7.0) * 0.55 + n3(lp * 6.1) * 0.3 + n3(lp * 14.0) * 0.15) + smoothstep(0.84, 0.88, n3(lp * 17.0 + 3.0)) * 0.8;
		c = mix(c, vec3(0.36, 0.025, 0.025) * (0.6 + 0.6 * t.r) * mix(0.4, 1.0, open), clamp(bl, 0.0, 1.0));
	}
	c = mix(was, c, much);
	vec3 N = FRONT_FACING ? NORMAL : -NORMAL;
	vec2 tn = texture(tex_n, UV).xy * 2.0 - 1.0;
	N = normalize(N + (TANGENT * tn.x + BINORMAL * tn.y) * 0.75);
	float up = (INV_VIEW_MATRIX * vec4(N, 0.0)).y;
	float sn = smoothstep(0.1, 0.7, up + (t.r - 0.5) * 0.5 - (1.0 - snow_cover) * 0.5) * clamp(snow_cover * 1.4, 0.0, 1.0) * open;
	c = mix(c, vec3(0.93, 0.95, 1.0), sn);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * 0.35 * open;
	NORMAL = N;
}
"""

static var _mats := {}


static func _tex(n: String) -> Texture2D:
	return load(DIR + n + ".png")


static func material(m: String) -> ShaderMaterial:
	if _mats.has(m):
		return _mats[m]
	var sm := ShaderMaterial.new()
	var kind := m.get_slice("|", 0)
	var sh_key := "sh_" + ("stone" if kind in ["granite", "sandstone", "scree", "ashlar", "quarried"] else kind)
	if not _mats.has(sh_key):
		var sh := Shader.new()
		sh.code = {"sh_stone": STONE_SHADER, "sh_turf": TURF_SHADER.replace("SOILC", "vec3(%f, %f, %f)" % [SOIL.r, SOIL.g, SOIL.b]), "sh_cards": CARD_SHADER}[sh_key]
		_mats[sh_key] = sh
	sm.shader = _mats[sh_key]
	match kind:
		"cards":
			load("res://scripts/models.gd").grime_material()   # (it registers snow_cover, which the shader reads)
			sm.set_shader_parameter("tex", _tex("cards"))
			sm.set_shader_parameter("tex_n", _tex("cards_n"))
			if m.contains("|"):
				sm.set_shader_parameter("look", int(m.get_slice("|", 1)))
				var c := Color(m.get_slice("|", 2))
				sm.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
				sm.set_shader_parameter("much", 0.35 if m.ends_with("|grass") else 1.0)
		"turf":
			sm.set_shader_parameter("turf", _tex("turf"))
			sm.set_shader_parameter("turf_n", _tex("turf_n"))
			sm.set_shader_parameter("rock", _tex("rock"))
			sm.set_shader_parameter("rock_n", _tex("rock_n"))
		_:
			sm.set_shader_parameter("rock", _tex("rock"))
			sm.set_shader_parameter("rock_n", _tex("rock_n"))
			sm.set_shader_parameter("beds", 1.0 if kind == "sandstone" else 0.0)
			if kind in ["ashlar", "quarried"]:
				sm.set_shader_parameter("dressed", 1.0)
				sm.set_shader_parameter("foot", 1.3 if kind == "ashlar" else 0.4)
				sm.set_shader_parameter("mossy", 0.8 if kind == "ashlar" else 0.25)
				if kind == "quarried":
					sm.set_shader_parameter("drill", Vector2(0.8, 1.62))
	_mats[m] = sm
	return sm


# Models._add_grime and Models.tint: the look and colour picked for a piece, on its needles and grass too.
static func dress(node: Node, look: int, color := Color.WHITE) -> void:
	if color != Color.WHITE:
		load("res://scripts/finish2_b19_built.gd").paint(node, look, color)   # (Dec 24: a building's painted parts, not its stone and glass)
	for c in node.find_children("*", "MultiMeshInstance3D", true, false):
		if c.has_meta("cards"):
			(c as MultiMeshInstance3D).material_override = material("cards" if look <= 1 and color == Color.WHITE else "cards|%d|%s%s" % [look, color.to_html(false), "|grass" if c.name.begins_with("Tufts") else ""])


# ---------------------------------------------------------------- collecting triangles

# Plain arrays, filled a whole stone at a time (Transform3D * array is the engine's own loop, not ours).
class Bag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var t := PackedFloat32Array()

	func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ca: Color, cb: Color, cd: Color, ua := Vector2(0, 1), ub := Vector2(0, 1), ud := Vector2(0, 1)) -> void:
		if (b - a).cross(d - a).dot(na + nb + nd) > 0.0:   # (the engine's fronts wind clockwise)
			v.append_array([a, d, b]); n.append_array([na, nd, nb]); c.append_array([ca, cd, cb]); uv.append_array([ua, ud, ub])
		else:
			v.append_array([a, b, d]); n.append_array([na, nb, nd]); c.append_array([ca, cb, cd]); uv.append_array([ua, ub, ud])

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		for i in v.size():   # (nothing under the ground: refined_models._stand would lift the whole piece by it)
			if v[i].y < 0.0:
				v[i].y = 0.0
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		if uv2.size() == v.size():
			arr[Mesh.ARRAY_TEX_UV2] = uv2
		if t.size() == v.size() * 4:
			arr[Mesh.ARRAY_TANGENT] = t
		var st := SurfaceTool.new()   # (corners that are the same shared: a third of the memory)
		st.create_from_arrays(arr)
		st.index()
		st.commit(m)
		return m


# ---------------------------------------------------------------- stone

# The faces of the convex shape inside `planes`: [[which plane, its corners], ...]
static func _faces_of(planes: Array) -> Array:
	var out := []
	for i in planes.size():
		var pl: Plane = planes[i]
		var s := pl.normal.cross(Vector3.UP if absf(pl.normal.y) < 0.9 else Vector3.RIGHT).normalized()
		var u := pl.normal.cross(s)
		var c := pl.normal * pl.d
		var poly := PackedVector3Array([c + (s + u) * 20.0, c + (s - u) * 20.0, c - (s + u) * 20.0, c + (u - s) * 20.0])
		for j in planes.size():
			if j != i:
				poly = Geometry3D.clip_polygon(poly, planes[j])
				if poly.size() < 3:
					break
		if poly.size() >= 3:
			out.append([i, poly])
	return out


# A stone: the shape inside `planes` with its edges broken off, between w0 and w1 deep.
# {"v", "n", "e" (1 on a broken edge)}: loose triangles. `drop`: leave out faces looking this way (never seen;
# with `back` they stay, only their edges are plain).
static func _solid(planes: Array, w0: float, w1: float, rng: RandomNumberGenerator, drop := Vector3.ZERO, back := false) -> Dictionary:
	var faces := _faces_of(planes)
	var all := planes.duplicate()
	var own := {}   # which two faces each broken edge lies between
	for x in faces.size():
		for y in range(x + 1, faces.size()):
			var a: Plane = planes[faces[x][0]]
			var b: Plane = planes[faces[y][0]]
			if a.normal.dot(b.normal) > 0.94 or (drop != Vector3.ZERO and a.normal.dot(drop) > -0.35 and b.normal.dot(drop) > -0.35):
				continue   # (nearly one face; or an edge running back into the hill)
			var ends := []
			for q: Vector3 in faces[x][1]:
				if absf(b.distance_to(q)) < 0.0006:
					ends.append(q)
			if ends.size() < 2 or (ends[0] as Vector3).distance_to(ends[ends.size() - 1]) < 0.01:
				continue
			var nn := (a.normal + b.normal).normalized()
			var w := minf(rng.randf_range(w0, w1), (ends[0] as Vector3).distance_to(ends[ends.size() - 1]) * 0.2)
			own[all.size()] = [faces[x][0], faces[y][0]]
			all.append(Plane(nn, nn.dot(ends[0]) - w))
	var out := {"v": PackedVector3Array(), "n": PackedVector3Array(), "e": PackedFloat32Array()}
	for f: Array in _faces_of(all):
		var pl: Plane = all[f[0]]
		if drop != Vector3.ZERO and not back and pl.normal.dot(drop) > 0.6:
			continue
		var edge: bool = f[0] >= planes.size()
		var poly: PackedVector3Array = f[1]
		var ns := PackedVector3Array()
		for q in poly:
			if not edge:
				ns.append(pl.normal)
				continue
			var sum := Vector3.ZERO
			# (rounded into the two faces it lies between and no other: a ridge that ran into the stone's end took the end's
			# normal there, a dark wedge along it)
			for i: int in own[f[0]]:
				if absf((all[i] as Plane).distance_to(q)) < 0.0006:
					sum += (all[i] as Plane).normal
			ns.append(sum.normalized() if sum.length() > 0.01 else pl.normal)
		var area := Vector3.ZERO
		for i in range(1, poly.size() - 1):
			area += (poly[i] - poly[0]).cross(poly[i + 1] - poly[0])
		var turn := area.dot(pl.normal) > 0.0
		for i in range(1, poly.size() - 1):
			var ids := [0, i + 1, i] if turn else [0, i, i + 1]
			if (poly[i] - poly[0]).cross(poly[i + 1] - poly[0]).length() < 1e-9:
				continue
			for k: int in ids:
				out["v"].append(poly[k])
				out["n"].append(ns[k])
				out["e"].append(1.0 if edge else 0.0)
	return out


# The same without broken edges, for the little ones: corners shared by eye, a bit rounder than flat.
static func _flat_solid(planes: Array) -> Dictionary:
	var out := {"v": PackedVector3Array(), "n": PackedVector3Array(), "e": PackedFloat32Array()}
	for f: Array in _faces_of(planes):
		var pn: Vector3 = (planes[f[0]] as Plane).normal
		if pn.y < -0.9:
			continue
		var poly: PackedVector3Array = f[1]
		for i in range(1, poly.size() - 1):
			var flip := (poly[i] - poly[0]).cross(poly[i + 1] - poly[0]).dot(pn) > 0.0
			for k: int in ([0, i + 1, i] if flip else [0, i, i + 1]):
				out["v"].append(poly[k])
				out["n"].append((pn * 1.6 + (poly[k] - Vector3.UP * 0.2).normalized()).normalized())
				out["e"].append(0.25)
	return out


# Roughs up a big stone: cut finer (no side longer than `l`), then broken in shallow steps `amp` deep; what faces straight up
# only a third as much (you stand on it).
static func _rough(s: Dictionary, l: float, amp: float, seed: int) -> Dictionary:
	var v: PackedVector3Array = s["v"]
	var n: PackedVector3Array = s["n"]
	var e: PackedFloat32Array = s["e"]
	for pass_ in 6:
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var e2 := PackedFloat32Array()
		var again := false
		for i in range(0, v.size(), 3):
			var long := [v[i].distance_to(v[i + 1]) > l, v[i + 1].distance_to(v[i + 2]) > l, v[i + 2].distance_to(v[i]) > l]
			var cnt := int(long[0]) + int(long[1]) + int(long[2])
			if cnt == 0:
				for k in 3:
					v2.append(v[i + k]); n2.append(n[i + k]); e2.append(e[i + k])
				continue
			again = true
			var m := []
			var mn := []
			for k in 3:
				m.append((v[i + k] + v[i + (k + 1) % 3]) * 0.5)
				mn.append((n[i + k] + n[i + (k + 1) % 3]).normalized())
			var pts := [v[i], v[i + 1], v[i + 2], m[0], m[1], m[2]]
			var ns := [n[i], n[i + 1], n[i + 2], mn[0], mn[1], mn[2]]
			var tris := []
			if cnt == 3:
				tris = [0, 3, 5, 3, 1, 4, 5, 4, 2, 3, 4, 5]
			elif cnt == 1:
				var k: int = long.find(true)
				tris = [k, 3 + k, (k + 2) % 3, 3 + k, (k + 1) % 3, (k + 2) % 3]
			else:
				var k: int = long.find(false)   # (the short side k..k+1, the far corner k+2)
				var a := k
				var b := (k + 1) % 3
				var c := (k + 2) % 3
				tris = [3 + b, c, 3 + c, a, b, 3 + b, a, 3 + b, 3 + c]
			for q: int in tris:
				v2.append(pts[q]); n2.append(ns[q]); e2.append(e[i])
		v = v2; n = n2; e = e2
		if not again:
			break
	# broken, not sanded: the face falls into flat facets, each with a tilt of its own (the nearest of a scatter of points says which)
	var no := FastNoiseLite.new()
	no.seed = seed
	no.frequency = 1.0
	var cell := maxf(l * 2.6, 0.12)
	var at := {}
	for i in v.size():
		var key := Vector3i((v[i] * 2000.0).round())
		if at.has(key):
			continue
		var p := v[i]
		var c0 := Vector3i((p / cell).floor())
		var best := INF
		var d := 0.0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					var h := hash(c0 + Vector3i(x, y, z) + Vector3i(seed, 0, 0))
					var q := (Vector3(c0 + Vector3i(x, y, z)) + Vector3((h & 255) / 255.0, ((h >> 8) & 255) / 255.0, ((h >> 16) & 255) / 255.0)) * cell
					var dd := p.distance_squared_to(q)
					if dd < best:
						best = dd
						var h2 := hash(h)
						var t := Vector3((h2 & 255) / 127.5 - 1.0, ((h2 >> 8) & 255) / 127.5 - 1.0, ((h2 >> 16) & 255) / 127.5 - 1.0)
						d = (p - q).dot(t) / cell * 1.3 + ((h2 >> 24) & 127) / 127.0 - 0.6
		d = (d + no.get_noise_3dv(p * 7.0) * 0.35) * amp
		d = clampf(d, -amp * 1.3, amp * 0.7) * lerpf(1.0, 0.3, smoothstep(0.8, 0.97, n[i].y))
		at[key] = p + n[i] * d
	var out := PackedVector3Array()
	var fn := PackedVector3Array()
	var round_ := {}
	var keys := []
	for i in range(0, v.size(), 3):
		for k in 3:
			var key := Vector3i((v[i + k] * 2000.0).round())
			keys.append(key)
			out.append(at[key])
		var cr := -(out[i + 1] - out[i]).cross(out[i + 2] - out[i])
		fn.append(cr)
		for k in 3:
			if not round_.has(keys[i + k]):
				round_[keys[i + k]] = []
			round_[keys[i + k]].append(i / 3)
	# (each corner is smoothed only with the faces that carry on the same way: creases stay creases)
	var nout := PackedVector3Array()
	for i in keys.size():
		var own := fn[i / 3].normalized()
		var sum := Vector3.ZERO
		for f: int in round_[keys[i]]:
			if fn[f].normalized().dot(own) > 0.86:
				sum += fn[f]
		nout.append(sum.normalized() if sum.length() > 0.0 else own)
	return {"v": out, "n": nout, "e": e}


# Lay a stone into the bag. shade(p) (0..1): how open to the sky each corner is. roof(p): the height it must stay under.
# taper: how wide its top is against its foot. fence(p): where a corner goes that would stick out of the whole rock.
static func _lay(bag: Bag, s: Dictionary, xf: Transform3D, col: Color, id: float, shade: Callable, roof := Callable(), taper := 1.0, fence := Callable()) -> void:
	var own: PackedVector3Array = s["v"]
	if taper < 0.97:
		own = own.duplicate()
		for i in own.size():
			own[i].x *= lerpf(1.0, taper, clampf(own[i].y * 2.0 + 0.5, 0.0, 1.0))
	var v: PackedVector3Array = xf * own
	if fence.is_valid():
		var out := false
		for i in 8:
			var q := xf * Vector3((0.5 if i & 1 else -0.5) * (taper if i & 2 else 1.0), 0.25 if i & 2 else -0.25, 0.3 if i & 4 else -0.3)
			out = out or (fence.call(q) as Vector3).distance_squared_to(q) > 0.0009
		if out:
			var moved := {}
			for i in v.size():
				var key := Vector3i((v[i] * 500.0).round())
				if not moved.has(key):
					moved[key] = fence.call(v[i])
				v[i] = moved[key]
	if roof.is_valid():
		var seen := {}
		for i in v.size():
			var key := Vector2i((Vector2(v[i].x, v[i].z) * 200.0).round())
			if not seen.has(key):
				seen[key] = roof.call(v[i])
			v[i].y = minf(v[i].y, seen[key])
	var nb := xf.basis.inverse().transposed()
	var n: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (s["n"] as PackedVector3Array)
	var e: PackedFloat32Array = s["e"]
	for i in v.size():
		n[i] = n[i].normalized()
		bag.c.append(Color(col.r, col.g, col.b, e[i]))
		bag.uv.append(Vector2(id, shade.call(v[i])))
	bag.v.append_array(v)
	bag.n.append_array(n)


# The quarry: a few shapes cut once and used over and over, turned and stretched.
#   "bed"    1 m long, half a metre high, its broken front to +z (no back, it is never seen)
#   "crag"   the same for a mountain: its breaks slope (it has a back: some columns are thin);  "slab" the same, level on top
#   "field"  a loose stone about 1 m across, lying on y = 0;  "chip" a plainer one, for sizes under a hand and a half
static var _shapes := {}


static func _quarry(kind: String) -> Array:
	if _shapes.has(kind):
		return _shapes[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) % 9973
	var out := []
	for i in 12 if kind in ["bed", "crag", "slab"] else 9:
		var pl := []
		if kind in ["bed", "crag", "slab"]:
			var tall := kind != "bed"
			var j := func(d: Vector3, off: float, wob: float) -> Plane:
				var n := (d + Vector3(rng.randf_range(-wob, wob), rng.randf_range(-wob, wob), rng.randf_range(-wob, wob))).normalized()
				return Plane(n, n.dot(d * off))
			pl = [j.call(Vector3.BACK, 0.3, 0.17), j.call(Vector3.RIGHT, 0.5, 0.15), j.call(Vector3.LEFT, 0.5, 0.15),
					j.call(Vector3.UP, 0.25, 0.24 if kind == "crag" else 0.055), j.call(Vector3.DOWN, 0.25, 0.24 if kind == "crag" else 0.055), Plane(Vector3.FORWARD, 0.3)]
			# what frost has split off it: a corner or two, now and then a slice of its face
			for q in rng.randi_range(2, 4):
				var n := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.5, 0.9), rng.randf_range(0.5, 1.1)).normalized()
				var far := n.dot(Vector3(signf(n.x) * 0.5, signf(n.y) * 0.25, 0.3))
				pl.append(Plane(n, far - rng.randf_range(0.03, 0.12)))
			out.append(_solid(pl, 0.012, 0.034, rng, Vector3.FORWARD, tall))
		else:
			pl = [Plane(Vector3.DOWN, 0.0)]
			var m := rng.randi_range(8, 11) if kind == "field" else 7
			for q in m:
				var y := lerpf(-0.12 if kind == "field" else 0.12, 1.0, (q + 0.5) / m)
				var a := q * 2.39996 + rng.randf_range(-0.3, 0.3)
				var r := sqrt(maxf(1.0 - y * y, 0.0))
				var n := Vector3(cos(a) * r, y, sin(a) * r).normalized()
				pl.append(Plane(n, rng.randf_range(0.36, 0.5) * (0.78 if n.y > 0.75 else 1.0)))
			out.append(_solid(pl, 0.015, 0.045, rng) if kind == "field" else _flat_solid(pl))
	_shapes[kind] = out
	return out


# ---------------------------------------------------------------- cards

static func _card_v(b: Bag, p: Vector3, n: Vector3, tan: Vector3, c: Color, uv: Vector2, sw: Vector2) -> void:
	b.v.append(p)
	b.n.append(n)
	b.t.append_array([tan.x, tan.y, tan.z, 1.0])
	b.c.append(c)
	b.uv.append(uv)
	b.uv2.append(sw)


# Rows of corners (each [left .. right]) joined into a bent card. Every corner: [place, normal, colour, u 0..1, v 0..1 (foot to tip), swing]
static func _sheet(b: Bag, rows: Array, rect: Rect2, beat: float) -> void:
	for i in rows.size() - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		for j in r0.size() - 1:
			var tan := ((r0[j + 1][0] as Vector3) - (r0[j][0] as Vector3) + (r1[j + 1][0] as Vector3) - (r1[j][0] as Vector3)).normalized()
			for q: Array in [r0[j], r0[j + 1], r1[j + 1], r0[j], r1[j + 1], r1[j]]:
				_card_v(b, q[0], q[1], tan, q[2], Vector2((rect.position.x + rect.size.x * float(q[3])) / 4.0, (rect.end.y - rect.size.y * float(q[4])) / 2.0), Vector2(q[5], beat))


# A flat card standing on `at`, leaning by `lean`.
static func _stand_card(b: Bag, what: String, at: Vector3, right: Vector3, up: Vector3, w: float, h: float, col: Color, shade: float, n: Vector3, beat: float, swing := 0.6, bend := 0.12) -> void:
	var c0 := Color(col.r, col.g, col.b, shade * 0.45)
	var c1 := Color(col.r, col.g, col.b, 1.0)
	var bow := (n - up * n.dot(up)) * h * bend
	_sheet(b, [[[at - right * w * 0.5, n, c0, 0.0, 0.0, 0.0], [at + right * w * 0.5, n, c0, 1.0, 0.0, 0.0]],
			[[at - right * w * 0.5 + up * h * 0.5 + bow * 0.3, n, c1, 0.0, 0.5, swing * 0.3], [at + right * w * 0.5 + up * h * 0.5 + bow * 0.3, n, c1, 1.0, 0.5, swing * 0.3]],
			[[at - right * w * 0.5 + up * h + bow, n, c1, 0.0, 1.0, swing], [at + right * w * 0.5 + up * h + bow, n, c1, 1.0, 1.0, swing]]], CARDS[what], beat)


# A tuft: two or three cards crossed.
static func _tuft(b: Bag, at: Vector3, s: float, rng: RandomNumberGenerator, col := GRASS, n := 2, up := Vector3.UP, low := false) -> void:
	var a := rng.randf() * TAU
	var tone := rng.randf_range(0.82, 1.12)
	var c := Color(col.r * tone * rng.randf_range(0.95, 1.2), col.g * tone, col.b * tone)
	for i in n:
		var d := Vector3(cos(a + PI * i / n), 0, sin(a + PI * i / n))
		var nn := (Vector3.UP + Vector3(-d.z, 0, d.x) * 0.35).normalized()
		var what := "tuft_%d" % ([0, 2, 0, 2, 1, 3][rng.randi() % 6])   # (one in three in seed)
		if low:
			var h := s * rng.randf_range(0.8, 1.05)
			var c0 := Color(c.r, c.g, c.b, 0.62)
			_sheet(b, [[[at - d * s * 0.5, nn, c0, 0.0, 0.0, 0.0], [at + d * s * 0.5, nn, c0, 1.0, 0.0, 0.0]], [[at - d * s * 0.5 + up * h, nn, c, 0.0, 1.0, 0.5], [at + d * s * 0.5 + up * h, nn, c, 1.0, 1.0, 0.5]]], CARDS[what], rng.randf())
		else:
			_stand_card(b, what, at + Vector3.DOWN * 0.012, d, up, s, s * rng.randf_range(0.85, 1.1), c, 1.0, nn, rng.randf())


# A fern: fronds arching out of one crown.
static func _fern(b: Bag, at: Vector3, s: float, rng: RandomNumberGenerator, out := Vector3.ZERO, n := 7) -> void:
	var a0 := rng.randf() * TAU
	for i in n:
		var a := a0 + TAU * i / n + rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		if out != Vector3.ZERO and d.dot(out) < -0.25:
			d = (d - out * d.dot(out) * 1.6).normalized()
		var side := Vector3(-d.z, 0, d.x)
		var l := s * rng.randf_range(0.8, 1.15)
		var tone := rng.randf_range(0.85, 1.2)
		var rows := []
		for r in 5:
			var f := r / 4.0
			var p := at + d * l * (0.75 * f + 0.1 * f * f) + Vector3.UP * l * (0.95 * f - 0.85 * f * f)
			var nn := (Vector3.UP * (0.6 + f) + d * (f - 0.3) * 0.8).normalized()
			var c := Color(0.18 * tone, 0.32 * tone, 0.1, 0.35 + 0.65 * smoothstep(0.0, 0.5, f))
			var w := l * 0.24
			rows.append([[p - side * w + Vector3.DOWN * w * 0.25, (nn - side * 0.4).normalized(), c, 0.0, f, f * 0.5], [p, nn, c, 0.5, f, f * 0.5], [p + side * w + Vector3.DOWN * w * 0.25, (nn + side * 0.4).normalized(), c, 1.0, f, f * 0.5]])
		_sheet(b, rows, CARDS["fern"], rng.randf())


# ---------------------------------------------------------------- putting it together

# made: {"granite" / "sandstone" / "turf": Bag, "cards": Bag, "crown": spots, "timber": ArrayMesh, "core": ArrayMesh}
static func _build(root: Node3D, id: String, make: Callable, at := Transform3D.IDENTITY, bounds := true) -> void:
	var made: Array = RM._cached("fl_" + id, func() -> Array:
		var k := {}
		make.call(k)
		var out := []
		for m: String in k:
			if k[m] is Bag:
				var mesh: ArrayMesh = (k[m] as Bag).mesh()
				if mesh.get_surface_count() == 0:
					continue
				if m.begins_with("cards"):
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.mesh = mesh
					mm.instance_count = 1
					mm.set_instance_transform(0, Transform3D.IDENTITY)
					out.append([m, mm])
				else:
					out.append([m, mesh])
			elif k[m] is SurfaceTool:
				out.append([m, CP._end(k[m], true)])
			else:
				out.append([m, k[m]])
		return out)
	var quality: int = load("res://scripts/nature_look.gd")._quality()
	for e: Array in made:
		var m: String = e[0]
		if e[1] is MultiMesh:
			if m == "cards_grass" and quality < 1:
				continue   # (grass is only dressing: Low goes without, as it does for the old tufts)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Needles" if m == "cards" else "Tufts"
			mmi.multimesh = e[1]
			mmi.material_override = material("cards")
			mmi.set_meta("cards", true)
			mmi.set_meta("no_collide", true)
			if m == "cards_grass":
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.transform = at
			root.add_child(mmi)
		elif FK.owns(m):   # (the small things' kit: iron, rope, oak)
			var fi := RM._put(root, e[1], FK.material(m), false, at)
			fi.name = "m_" + m
			FK.dress(fi, m)
		elif e[1] is ArrayMesh:
			var mt := m.trim_suffix("_loose")
			var mi := RM._put(root, e[1], Timber.material() if m in ["timber", "unseen"] else (CP.clump_mat(1.0, true) if m == "core" else (CP._vmat("wood", 0.95) if m.begins_with("roots") else material(mt))), mt == m and m != "core" and not m.begins_with("roots"), at)
			mi.name = "m_" + m
			mi.visible = m != "unseen"
			if mt in ["granite", "sandstone", "turf", "ashlar", "quarried"]:
				mi.set_meta("clean", true)   # (its wear is in its own shader: no blotches on top; looks, colour and snow still settle)
	for e: Array in made:
		if e[0] == "crown":
			for c in root.get_children():
				if c is MultiMeshInstance3D and c.name == "Needles":
					c.set_meta("crown", e[1])
	if bounds:
		_village()._bounds(root, id)


static func _bag(k: Dictionary, m: String) -> Bag:
	if not k.has(m):
		k[m] = Bag.new()
	return k[m]


# ---------------------------------------------------------------- loose rocks

# A boulder of the old one's own planes, split into a few pieces along its bedding and a joint or two.
static func _boulder(bag: Bag, r: Dictionary, seed: int, col: Color, coarse := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lo: Vector3 = r["lo"]
	var hi: Vector3 = r["hi"]
	var size := hi - lo
	var sl := size.length()
	var ctr := (lo + hi) * 0.5
	var seen := {}
	var planes := []
	for t: Array in r["tris"]:
		var cr := -((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
		if cr.length() < 1e-6:
			continue
		var n := cr.normalized()
		if n.dot((t[0] as Vector3) - ctr) < 0.0:
			n = -n
		var key := Vector3i((n * 12.0).round())
		if seen.has(key):
			continue
		seen[key] = true
		if n.y < -0.9:
			planes.append(Plane(Vector3.DOWN, -lo.y))
		else:
			planes.append(Plane(n, n.dot(t[0]) - (0.012 if n.y > 0.98 else 0.014) * sl))
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:   # (never past its box: the old ones have no underside)
		if not planes.any(func(p: Plane) -> bool: return p.normal.dot(d) > 0.97):
			planes.append(Plane(d, maxf(d.dot(lo), d.dot(hi))))
	# where it splits: along the bedding, tilted, and across it
	var big := maxf(size.x, size.z)
	var tilt := rng.randf() * TAU
	var bed := (Vector3.UP + Vector3(cos(tilt), 0, sin(tilt)) * rng.randf_range(0.15, 0.32)).normalized()
	var ja := rng.randf() * TAU
	var joint := (Vector3(cos(ja), rng.randf_range(-0.12, 0.25), sin(ja))).normalized()
	var pieces := [planes]
	if big > 0.5:
		var cut := bed.dot(ctr + Vector3.UP * size.y * rng.randf_range(-0.2, 0.08))
		var top := planes.duplicate()
		top.append(Plane(-bed, -(cut + 0.004)))
		var low := planes.duplicate()
		low.append(Plane(bed, cut - 0.004))
		pieces = [low, top]
	if big > 1.0:
		var which := rng.randi() % 2
		var base: Array = pieces[which]
		var cut := joint.dot(ctr + Vector3(cos(ja), 0, sin(ja)) * big * rng.randf_range(-0.12, 0.18))
		var one := base.duplicate()
		one.append(Plane(joint, cut - 0.005))
		var two := base.duplicate()
		two.append(Plane(-joint, -(cut + 0.005)))
		pieces[which] = one
		pieces.append(two)
	for i in pieces.size():
		var pl: Array = pieces[i]
		var mid := Vector3.ZERO
		var cnt := 0
		var pts := PackedVector3Array()
		for f: Array in _faces_of(pl):
			for p: Vector3 in f[1]:
				mid += p
				pts.append(p)
				cnt += 1
		if cnt < 4:
			continue
		mid /= cnt
		# a corner or two split off it, on its outer side; and it has slipped a finger's width
		var out_ := atan2(mid.z - ctr.z, mid.x - ctr.x)
		for q in rng.randi_range(2, 3):
			var a := out_ + rng.randf_range(-1.3, 1.3)
			var n := Vector3(cos(a), rng.randf_range(0.15, 0.9), sin(a)).normalized()
			var far := -INF
			for p in pts:
				far = maxf(far, n.dot(p))
			pl.append(Plane(n, far - rng.randf_range(0.015, 0.04) * sl))
		var st := _solid(pl, 0.006 * sl, 0.018 * sl, rng)
		if (st["v"] as PackedVector3Array).is_empty():
			continue
		st = _rough(st, clampf(0.13 * sl, 0.1, 0.34) * coarse, 0.016 * sl, seed + i * 7)
		var slip := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * 0.009 * sl
		var tone := rng.randf_range(0.9, 1.08)
		var warm := rng.randf_range(0.97, 1.03)
		_lay(bag, st, Transform3D(Basis(), slip), Color(col.r * tone * warm, col.g * tone, col.b * tone / warm), seed % 50 + i, func(p: Vector3) -> float:
			return clampf(0.5 + 1.5 * (p.y - lo.y) / maxf(size.y, 0.2), 0.0, 1.0))
	# what is between the pieces: dark
	var inner := []
	for p: Plane in planes:
		inner.append(Plane(p.normal, p.d - (0.0 if p.normal.y < -0.9 else 0.05) * sl))
	_lay(bag, _solid(inner, 0.01, 0.02, rng), Transform3D(), Color(col.r * 0.85, col.g * 0.83, col.b * 0.8), 0.0, func(_p: Vector3) -> float: return 0.42)


static func _rock(root: Node3D, id: String) -> void:
	var seed := hash(id) % 100000
	_build(root, id, func(k: Dictionary) -> void:
		var sv: Dictionary = _village()._survey(id)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed + 3
		var bag := _bag(k, "granite")
		var grass := _bag(k, "cards_grass")
		var s: Vector3 = _village()._models().size(id)
		var rocks: Array = sv["rocks"]
		for i in rocks.size():
			_boulder(bag, rocks[i], seed + i * 37, GRANITE)
		var fields := _quarry("chip")
		# at its foot: chips that came off it, grass in its lee, a fern
		var low := PackedVector2Array()
		for p in bag.v:
			if p.y < 0.14:
				low.append(Vector2(p.x, p.z))
		var hull := Geometry2D.convex_hull(low)
		var c := Vector3.ZERO
		for p in hull:
			c += Vector3(p.x, 0, p.y) / hull.size()
		var n := 15
		for i in n:
			var a := TAU * i / n + rng.randf_range(-0.2, 0.2)
			var d := Vector3(cos(a), 0, sin(a))
			var reach: float = _village()._reach(hull, Vector2(c.x, c.z), a)
			var lim := minf(s.x * 0.5 / maxf(absf(d.x), 0.01), s.z * 0.5 / maxf(absf(d.z), 0.01))
			if rng.randf() < 0.55:
				var sz := rng.randf_range(0.07, 0.2)
				var at := Vector3(c.x, 0, c.z) + d * minf(reach + sz * 0.25, lim - sz * 0.5)
				_lay(_bag(k, "granite_loose"), fields[rng.randi() % fields.size()], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sz, sz * rng.randf_range(0.95, 1.4), sz)), Vector3(at.x, -sz * 0.08, at.z)),
						GRANITE * rng.randf_range(0.95, 1.12), 20.0 + i, func(p: Vector3) -> float: return clampf(0.55 + p.y * 9.0, 0.0, 1.0))
			if rng.randf() < 0.75:
				var at := Vector3(c.x, 0, c.z) + d * (reach + rng.randf_range(-0.02, 0.06))
				_tuft(grass, at, rng.randf_range(0.22, 0.38), rng, GRASS, 2, (Vector3.UP + d * 0.25).normalized())
		var fa := rng.randf() * TAU
		for q in 2:
			var d := Vector3(cos(fa + q * 2.3), 0, sin(fa + q * 2.3))
			var reach: float = _village()._reach(hull, Vector2(c.x, c.z), fa + q * 2.3)
			_fern(grass, Vector3(c.x, 0, c.z) + d * reach, minf(0.42, 0.13 + 0.13 * maxf(s.x, s.z)) * (1.0 - 0.25 * q), rng, d))


static func _flat(tris: Array) -> Array:
	var out := []
	for t: Array in tris:
		out.append_array([t[0], t[1], t[2]])
	return out


# ---------------------------------------------------------------- hills

static func _land(root: Node3D, id: String) -> void:
	var seed := hash(id.trim_suffix("_trees")) % 100000   # (with or without its trees it is the same hill)
	_build(root, id, func(k: Dictionary) -> void:
		var sv: Dictionary = _village()._survey(id)
		var cols: Array = sv["cols"]
		for i in cols.size():
			_column(k, cols[i], seed + i * 101, cols)
		var rocks: Array = sv["rocks"]
		var tint := GRANITE if not id.contains("hill") else Color(0.46, 0.435, 0.39)
		for i in rocks.size():
			_boulder(_bag(k, "granite"), rocks[i], seed + 7 + i * 13, tint, 1.6)
		var trees: Array = sv["trees"]
		if trees.is_empty():
			return
		var wood := SurfaceTool.new()
		wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		var core := CP._begin()
		var body := P.begin()
		for i in trees.size():
			var t: Dictionary = trees[i]
			_conifer(k, wood, core, t["at"], float(t["h"]) * 0.97, float(t["w"]) * 1.05, "green", seed + i * 31, false, body)
		k["core"] = CP._end(core, true)
		k["timber"] = wood.commit()
		k["unseen"] = CP._end(body, false))


# Where a column stands: its middle, and how far out its outline is all round, at the foot and at the top.
static func _prof(col: Dictionary) -> Dictionary:
	if not col.has("fl_prof"):
		var VC := _village()
		var top: PackedVector2Array = col["top"]
		var bot: PackedVector2Array = col["bot"] if (col["bot"] as PackedVector2Array).size() > 2 else top
		var c := Vector2.ZERO
		for p in top:
			c += p / top.size()
		var rt: PackedFloat32Array = VC._radii(top, c, 96, 6)
		var rb: PackedFloat32Array = VC._radii(bot, c, 96, 6)
		var ym := INF
		for i in 24:
			var a := TAU * i / 24.0
			ym = minf(ym, VC._top_at(col["tops"], c.x + cos(a) * rt[i * 4] * 0.97, c.y + sin(a) * rt[i * 4] * 0.97))
		col["fl_prof"] = {"c": c, "rt": rt, "rb": rb, "foot": (col["lo"] as Vector3).y, "top": ym}
	return col["fl_prof"]


# Is p inside one of the other columns (so nobody will ever see it)?
static func _buried(p: Vector3, col: Dictionary, others: Array) -> bool:
	for o: Dictionary in others:
		if is_same(o, col) or (o["top"] as PackedVector2Array).size() < 3:
			continue
		var f := _prof(o)
		if p.y < float(f["foot"]) - 0.05 or p.y > (o["hi"] as Vector3).y:
			continue
		var d := Vector2(p.x, p.z) - (f["c"] as Vector2)
		var i := int(fposmod(atan2(d.y, d.x) / TAU, 1.0) * 96.0) % 96
		var r := lerpf(f["rb"][i], f["rt"][i], clampf((p.y - float(f["foot"])) / maxf(float(f["top"]) - float(f["foot"]), 0.01), 0.0, 1.0))
		if d.length() < r - 0.22 and p.y < float(_village()._top_at(o["tops"], p.x, p.z)) - 0.02:
			return true
	return false


# One column of a hill. Its top is refined_village_c's own (built there and taken over, so nobody stands a hair higher or
# lower); below it a rolled lip of turf, soil with stones and roots in it, and beds of broken sandstone down to the foot.
static func _column(k: Dictionary, col: Dictionary, seed: int, others: Array) -> void:
	var VC := _village()
	if (col["top"] as PackedVector2Array).size() < 3:
		return
	var lawn: bool = col["grass"]
	var many := others.size() > 1   # (a group: each a little plainer, or it would add up)
	var old := {}
	VC._column(old, col, seed, others)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 9
	var no := FastNoiseLite.new()
	no.seed = seed
	no.frequency = 1.0
	var turf := _bag(k, "turf")
	var kind := "sandstone" if col["hill"] else "granite"
	var stone := _bag(k, kind)
	var loose := _bag(k, kind + "_loose")   # (underfoot they would only trip you)
	var grass := _bag(k, "cards_grass")
	var rock_col := SANDSTONE if col["hill"] else GRANITE
	# the old top's triangles are the ones in a smoothing group of their own
	var arr: Array = (old["land"] as SurfaceTool).commit_to_arrays()
	var ov: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var og: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var top_n := {}
	for i in range(0, ov.size(), 3):
		if og[i].x != 0.0:
			var cr := -(ov[i + 1] - ov[i]).cross(ov[i + 2] - ov[i])
			for q in 3:
				var key := Vector3i((ov[i + q] * 500.0).round())
				top_n[key] = (top_n.get(key, Vector3.ZERO) as Vector3) + cr
	var rim: Array = col["rim"]
	var rn := rim.size()
	var c := Vector3.ZERO
	for p: Vector3 in rim:
		c += p / rn
	var skin := PackedVector3Array()
	for i in range(0, ov.size(), 3):
		if og[i].x != 0.0:
			skin.append_array([ov[i], ov[i + 1], ov[i + 2]])
			var ns := []
			for q in 3:
				ns.append((top_n[Vector3i((ov[i + q] * 500.0).round())] as Vector3).normalized())
			var g := Color(GRASS.r, GRASS.g, GRASS.b, 1.0) if lawn else Color(rock_col.r, rock_col.g, rock_col.b, 0.2)
			var u := Vector2(seed % 40, 1.0)
			(turf if lawn else stone).tri(ov[i], ov[i + 1], ov[i + 2], ns[0], ns[1], ns[2], g, g, g, u, u, u)
	# which way is out, at each corner of the rim
	var outs := PackedVector3Array()
	for i in rn:
		var t := (rim[(i + 1) % rn] as Vector3) - (rim[(i - 1 + rn) % rn] as Vector3)
		var o := Vector3(t.z, 0, -t.x).normalized()
		outs.append(o if o.dot((rim[i] as Vector3) - c) > 0.0 else -o)
	# the lip: rolled over, its lower edge ragged; then the soil under it, set back
	var ymin := INF
	for p: Vector3 in rim:
		ymin = minf(ymin, p.y)
	var foot: float = (col["lo"] as Vector3).y
	var soil := minf(0.46, (ymin - foot) * 0.34) if lawn else 0.07
	var sub := 2
	var m := rn * sub
	var rows := []   # per row: [points, normals, colour, open]
	for q in 7:
		rows.append([[], [], Color(), 1.0])
	var g1 := Color(GRASS.r, GRASS.g, GRASS.b, 1.0)
	var so := Color(GRASS.r, GRASS.g, GRASS.b, 0.0)
	# (a spire: everything that reaches inward does so less)
	var thin := 1.0
	for i in rn:
		thin = minf(thin, clampf(Vector2((rim[i] as Vector3).x - c.x, (rim[i] as Vector3).z - c.z).length() / 1.2, 0.15, 1.0))
	if not lawn:
		g1 = Color(rock_col.r, rock_col.g, rock_col.b, 0.5)
	for i in m:
		var f := float(i % sub) / sub
		var p: Vector3 = (rim[i / sub] as Vector3).lerp(rim[(i / sub + 1) % rn], f)
		var o := outs[i / sub].lerp(outs[(i / sub + 1) % rn], f).normalized()
		var rag := 0.5 + 0.5 * no.get_noise_2d(i * 0.9, 3.0)
		var hang := 0.09 + 0.07 * rag
		hang = minf(hang, soil * 0.6)
		var dirt := 0.05 * no.get_noise_2d(i * 0.5, 9.0)
		var set_ := [[0.0, 0.0, 1.0, g1, 1.0], [0.032, -0.02, 0.62, g1, 1.0], [0.045 + 0.02 * rag, -0.07, 0.1, g1, 0.95], [0.035, -hang, -0.25, g1, 0.7],
				[-0.06, -hang - 0.01, -0.8, so, 0.3], [-0.1 + dirt, -soil * 0.72, 0.05, so, 0.85], [-0.17 + dirt, -soil - 0.12, 0.1, so, 0.5]]
		if not lawn:   # (bare rock: its edge broken off)
			set_ = [[0.0, 0.0, 1.0, g1, 1.0], [0.01 + 0.03 * rag, -0.03, 0.6, g1, 1.0], [0.02 + 0.04 * rag, -0.1, 0.1, g1, 1.0], [0.0, -0.17 - 0.1 * rag, -0.1, g1, 0.8],
					[-0.1 * thin, -0.25 - 0.1 * rag, -0.4, g1, 0.4], [-0.2 * thin, -0.3 - 0.1 * rag, -0.4, g1, 0.2], [-0.3 * thin, -0.42, -0.2, g1, 0.1]]
		for q in 7:
			var s: Array = set_[q]
			(rows[q][0] as Array).append(p + o * float(s[0]) + Vector3.UP * float(s[1]))
			(rows[q][1] as Array).append((o * (1.0 - absf(float(s[2])) * 0.8) + Vector3.UP * float(s[2])).normalized())
			rows[q][2] = s[3]
			rows[q][3] = s[4]
	for q in 6:
		var A: Array = rows[q][0]
		var B: Array = rows[q + 1][0]
		var na: Array = rows[q][1]
		var nb: Array = rows[q + 1][1]
		var ua := Vector2(seed % 40, rows[q][3])
		var ub := Vector2(seed % 40, rows[q + 1][3])
		var lip := turf if lawn else stone
		for i in m:
			var j := (i + 1) % m
			if many and q > 1 and _buried((A[i] as Vector3) + outs[i / sub] * 0.1, col, others) and _buried((A[j] as Vector3) + outs[(j / sub) % rn] * 0.1, col, others):
				continue
			var ca: Color = rows[q][2]
			var cb: Color = rows[q + 1][2]
			lip.tri(A[i], A[j], B[j], na[i], na[j], nb[j], ca, ca, cb, ua, ua, ub)
			lip.tri(A[i], B[j], B[i], na[i], nb[j], nb[i], ca, cb, cb, ua, ub, ub)
	# the outline at the foot, and between
	var cc := Vector2(c.x, c.z)
	var bot: PackedVector2Array = col["bot"] if (col["bot"] as PackedVector2Array).size() > 2 else col["top"]
	var top: PackedVector2Array = col["top"]
	var na_ := 96
	var r_top: PackedFloat32Array = VC._radii(top, cc, na_, 6)
	var r_bot: PackedFloat32Array = VC._radii(bot, cc, na_, 6)
	var at := func(a: float, y: float) -> Vector3:
		var x := fposmod(a / TAU, 1.0) * na_
		var i := int(x) % na_
		var f := x - floorf(x)
		var rt := lerpf(r_top[i], r_top[(i + 1) % na_], f)
		var rb := lerpf(r_bot[i], r_bot[(i + 1) % na_], f)
		var r := lerpf(rb, rt, clampf((y - foot) / maxf(ymin - foot, 0.01), 0.0, 1.0)) - 0.05
		return Vector3(cc.x + cos(a) * r, y, cc.y + sin(a) * r)
	var rock_top := ymin - soil
	# (a top that slopes: how high the rock goes, all round)
	var tops_at := PackedFloat32Array()
	var ymax := -INF
	for i in na_:
		var best := INF
		var yb := ymin
		var d := Vector2.from_angle(TAU * i / na_)
		for p: Vector3 in rim:
			var q := Vector2(p.x - cc.x, p.z - cc.y).normalized().distance_squared_to(d)
			if q < best:
				best = q
				yb = p.y
		tops_at.append(yb - soil)
		ymax = maxf(ymax, yb - soil)
	var top_at := func(a: float) -> float: return tops_at[int(roundf(fposmod(a / TAU, 1.0) * na_)) % na_]
	# the core: what shows in a joint, closed against the soil above it by a ledge
	var core_n := 40
	var sunk := 0.24 if col["hill"] else 0.36 * thin   # (granite's pillars stand further in and out)
	for i in core_n:
		var a0 := TAU * i / core_n
		var a1 := TAU * (i + 1) / core_n
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		var t0: float = float(top_at.call(a0)) + (0.06 if lawn else -0.3 * thin)
		var t1: float = float(top_at.call(a1)) + (0.06 if lawn else -0.3 * thin)
		var q0: Vector3 = at.call(a0, t0)
		var q1: Vector3 = at.call(a1, t1)
		var f0: Vector3 = at.call(a0, foot)
		var f1: Vector3 = at.call(a1, foot)
		if many and col["hill"] and _buried(q0 + Vector3.DOWN * 0.1, col, others) and _buried(q1 + Vector3.DOWN * 0.1, col, others) and _buried(f0, col, others) and _buried(f1, col, others):
			continue
		var o := (o0 + o1).normalized()
		var dk := Color(rock_col.r * 0.8, rock_col.g * 0.76, rock_col.b * 0.72, 0.0)
		var u0 := Vector2(1, 0.3)
		if col["hill"]:
			stone.tri(f0 - o0 * sunk, f1 - o1 * sunk, q1 - o1 * sunk, o, o, o, dk, dk, dk, u0, u0, u0)
			stone.tri(f0 - o0 * sunk, q1 - o1 * sunk, q0 - o0 * sunk, o, o, o, dk, dk, dk, u0, u0, u0)
		else:   # (granite's own face: where a pillar has fallen away you see more rock, not a hole)
			var fc := Color(rock_col.r * 0.93, rock_col.g * 0.92, rock_col.b * 0.9, 0.0)
			var uf := Vector2(seed % 40, 0.72)
			var bump := func(at_: int, h: int) -> float: return 0.0 if h == 0 or h == 3 else no.get_noise_2d((at_ % core_n) * 3.7, h * 5.1) * 0.22 * thin
			for h in 3:
				var A := f0.lerp(q0, h / 3.0) - o0 * (sunk + float(bump.call(i, h)))
				var B := f1.lerp(q1, h / 3.0) - o1 * (sunk + float(bump.call(i + 1, h)))
				var C := f1.lerp(q1, (h + 1) / 3.0) - o1 * (sunk + float(bump.call(i + 1, h + 1)))
				var D := f0.lerp(q0, (h + 1) / 3.0) - o0 * (sunk + float(bump.call(i, h + 1)))
				if many and _buried(A, col, others) and _buried(B, col, others) and _buried(C + Vector3.DOWN * 0.1, col, others) and _buried(D + Vector3.DOWN * 0.1, col, others):
					continue
				for t: Array in [[A, B, C], [A, C, D]]:
					var tn := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).normalized()
					if tn.dot(o) < 0.0:
						tn = -tn
					stone.tri(t[0], t[1], t[2], tn, tn, tn, fc, fc, fc, uf, uf, uf)
		var sd := Color(SOIL.r, SOIL.g, SOIL.b, 0.0) if lawn else dk
		stone.tri(q0 - o0 * (sunk + 0.06), q1 - o1 * (sunk + 0.06), q1 - o1 * 0.08, Vector3.UP, Vector3.UP, Vector3.UP, sd, sd, sd, u0, u0, u0)
		stone.tri(q0 - o0 * (sunk + 0.06), q1 - o1 * 0.08, q0 - o0 * 0.08, Vector3.UP, Vector3.UP, Vector3.UP, sd, sd, sd, u0, u0, u0)
	var phase := rng.randf() * TAU
	if not col["hill"]:
		_crag(stone, grass if lawn else null, at, top_at, cc, foot, rock_col, seed, rng, col, others, thin)
	# the beds: courses of broken blocks, dipping a little to one side, some split into thinner slabs
	var beds := _quarry("bed")
	var dip := func(a: float) -> float: return 0.055 * sin(a + phase)
	var y := foot - 0.06
	var bed := 0
	while col["hill"] and y < ymax - 0.05:
		var th := lerpf(0.45 if many else 0.3, clampf((rock_top - foot) * 0.46, 0.66, 1.05), pow(rng.randf(), 1.1))
		if ymax - (y + th) < 0.24:
			th = ymax - y + 0.07
		var back := rng.randf_range(0.0, 0.1)
		var tone := rng.randf_range(0.88, 1.08)
		var warm := rng.randf_range(0.96, 1.05)
		var a := rng.randf() * TAU
		var end := a + TAU
		var n := 0
		while a < end - 0.01:
			var ym := y + th * 0.5
			var here: Vector3 = at.call(a, ym)
			var r := maxf(Vector2(here.x - cc.x, here.z - cc.y).length(), 0.5)
			var da := clampf(th * rng.randf_range(1.3 if many else 0.9, 2.8), 0.5, 2.3) / r
			var p0 := here
			var p1 := here
			for go in 6:   # (no block spans a corner of the hill: it would leave a hole behind it or stick out)
				if end - (a + da) < 0.4 / r:
					da = (end - a) * (1.0 if go < 2 else 0.5)
				p1 = at.call(a + da, ym)
				if (at.call(a + da * 0.5, ym) as Vector3).distance_to((p0 + p1) * 0.5) < 0.085 or da * r < 0.42:
					break
				da *= 0.66
			var t := p1 - p0
			var o := Vector3(t.z, 0, -t.x).normalized()
			if o.dot((p0 + p1) * 0.5 - Vector3(cc.x, ym, cc.y)) < 0.0:
				o = -o
			var drop: float = dip.call(a + da * 0.5)
			var room: float = float(top_at.call(a + da * 0.5)) + 0.07 - y
			if room < 0.1 or (many and _buried(p0.lerp(p1, 0.2), col, others) and _buried(p0.lerp(p1, 0.8), col, others)):
				a += da
				continue
			var slabs := [[0.0, minf(th, room)]]
			if room > th and th > 0.3 and rng.randf() < (0.16 if many else 0.3):
				var f := rng.randf_range(0.34, 0.66)
				slabs = [[0.0, th * f], [th * f, th * (1.0 - f)]]
				if th > 0.5 and rng.randf() < 0.4:
					slabs = [[0.0, th * 0.3], [th * 0.3, th * 0.42], [th * 0.72, th * 0.28]]
			for sl: Array in slabs:
				var inset := back + 0.16 * absf(no.get_noise_2d(a * r * 0.7, (y + float(sl[0])) * 3.0)) + 0.16 * clampf(no.get_noise_2d(a * r * 0.33 + 40.0, y * 0.5) + 0.35, 0.0, 1.0)
				inset = minf(inset, 0.18)
				var mid := (p0 + p1) * 0.5 - o * (inset + 0.27)
				mid.y = y + float(sl[0]) + float(sl[1]) * 0.5 + drop
				var bs := Basis(Vector3.UP.cross(o), Vector3.UP, o) * Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)) * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04))
				var ct := tone * rng.randf_range(0.95, 1.05)
				var colr := Color(rock_col.r * ct * warm, rock_col.g * ct, rock_col.b * ct / warm)
				var face := (p0 + p1) * 0.5
				_lay(stone, beds[rng.randi() % beds.size()], Transform3D(bs * Basis.from_scale(Vector3(t.length() + 0.09, (float(sl[1]) - 0.008) * 2.0, 1.0)), mid), colr, float(seed % 40 + bed * 3), func(p: Vector3) -> float:
					# deeper in is darker, and so is the foot of the cliff
					var deep := (face - p).dot(o) - inset
					return clampf(1.0 - deep * 3.6, 0.05, 1.0) * lerpf(0.66, 1.0, clampf((p.y - foot) / 0.4, 0.0, 1.0)))
				n += 1
			if bed > 0 and rng.randf() < 0.13:   # grass in the joints
				_tuft(grass, p0 - o * (back + 0.04) + Vector3.UP * (drop - th * 0.5), rng.randf_range(0.14, 0.22), rng, GRASS, 2, (Vector3.UP + o * 0.7).normalized())
			a += da
		y += th
		bed += 1
	# here and there a bigger block stands across the courses, so it is a cliff and not a wall
	for i in int(TAU * Vector2((at.call(0.0, foot) as Vector3).x - cc.x, (at.call(0.0, foot) as Vector3).z - cc.y).length() * (0.22 if many else 0.42)) if col["hill"] else 0:
		var a := rng.randf() * TAU
		var hh := minf(rng.randf_range(0.6, 1.25), (rock_top - foot) * 0.75)
		var y0 := lerpf(foot - 0.05, rock_top - hh, rng.randf())
		var p0: Vector3 = at.call(a, y0 + hh * 0.5)
		var r := maxf(Vector2(p0.x - cc.x, p0.z - cc.y).length(), 0.5)
		var p1: Vector3 = at.call(a + hh * rng.randf_range(0.7, 1.3) / r, y0 + hh * 0.5)
		var t := p1 - p0
		var o := Vector3(t.z, 0, -t.x).normalized()
		var mid := (p0 + p1) * 0.5
		if o.dot(mid - Vector3(cc.x, mid.y, cc.y)) < 0.0:
			o = -o
		if (at.call(a + 0.5 * hh / r, y0 + hh * 0.5) as Vector3).distance_to(mid) > 0.12 or (many and _buried(mid, col, others)):
			continue
		var ct := rng.randf_range(0.92, 1.04)
		var bs := Basis(Vector3.UP.cross(o), Vector3.UP, o) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.UP, rng.randf_range(-0.1, 0.1))
		_lay(stone, beds[rng.randi() % beds.size()], Transform3D(bs * Basis.from_scale(Vector3(t.length(), hh * 2.0, 1.0)), mid - o * 0.26), Color(rock_col.r * ct, rock_col.g * ct, rock_col.b * ct), float(seed % 40 + 1), func(p: Vector3) -> float:
			return clampf(1.0 - ((mid - p).dot(o) - 0.02) * 3.0, 0.05, 1.0) * lerpf(0.66, 1.0, clampf((p.y - foot) / 0.4, 0.0, 1.0)))
	# the foot: soil banked against it, loose stones, grass and ferns
	var fields := _quarry("field")
	var chips := _quarry("chip")
	var fm := 56
	var gr := Color(GRASS.r, GRASS.g, GRASS.b, 0.5)
	var up := foot > 0.3   # (it stands on another: no foot of its own)
	for i in 0 if up else fm:
		var ps := []
		if many and _buried(at.call(TAU * i / fm, foot + 0.05), col, others) and _buried(at.call(TAU * (i + 1) / fm, foot + 0.05), col, others):
			continue
		for a: float in [TAU * i / fm, TAU * ((i + 1) % fm) / fm]:
			var p: Vector3 = at.call(a, foot)
			var o := Vector3(cos(a), 0, sin(a))
			var w := no.get_noise_2d(cos(a) * 3.0, sin(a) * 3.0)
			var hgt := 0.12 + 0.1 * w
			ps.append([Vector3(p.x, foot, p.z) + o * 0.05 * (0.2 + 1.6 * absf(w)), Vector3(p.x, foot + hgt * 0.55, p.z) - o * 0.1, Vector3(p.x, foot + hgt, p.z) - o * 0.34, (o * 0.6 + Vector3.UP * 0.8).normalized()])
		for q in 2:
			var ca := gr if q == 0 else Color(gr.r, gr.g, gr.b, 0.4)
			var cb := Color(gr.r, gr.g, gr.b, 0.4 if q == 0 else 0.1)
			var u0 := Vector2(0, 0.9 if q == 0 else 0.75)
			var u1 := Vector2(0, 0.75 if q == 0 else 0.35)
			turf.tri(ps[0][q], ps[1][q], ps[1][q + 1], ps[0][3], ps[1][3], ps[1][3], ca, ca, cb, u0, u0, u1)
			turf.tri(ps[0][q], ps[1][q + 1], ps[0][q + 1], ps[0][3], ps[1][3], ps[0][3], ca, cb, cb, u0, u1, u1)
	var perim := 0.0
	for i in 24:
		perim += (at.call(TAU * i / 24.0, foot) as Vector3).distance_to(at.call(TAU * (i + 1) / 24.0, foot))
	if up:
		perim = 0.0
	for i in int(perim * (1.4 if many else 2.1)):
		var a := rng.randf() * TAU
		var sz := rng.randf_range(0.1, 0.24)
		if rng.randf() < 0.2:
			sz = rng.randf_range(0.3, 0.48) * (1.0 if col["hill"] else 1.5)
		var o := Vector3(cos(a), 0, sin(a))
		var p: Vector3 = (at.call(a, foot) as Vector3) - o * (sz * 0.44 + rng.randf_range(-0.04, 0.05))
		if many and _buried(p + o * 0.2, col, others):
			continue
		var ct := rng.randf_range(0.82, 1.05)
		_lay(stone if sz > 0.3 else loose, fields[rng.randi() % fields.size()] if sz > 0.3 else chips[rng.randi() % chips.size()], Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(sz, sz * rng.randf_range(0.6, 0.95), sz * rng.randf_range(0.75, 1.1))), Vector3(p.x, foot - 0.02, p.z)),
				Color(rock_col.r * ct, rock_col.g * ct, rock_col.b * ct), 900.0 + i, func(q: Vector3) -> float: return clampf(0.45 + (q.y - foot) * 4.0, 0.0, 1.0))
	for i in int(perim * (1.3 if many else 2.2)):
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var p: Vector3 = (at.call(a, foot) as Vector3) + o * rng.randf_range(-0.1, 0.02)
		if many and _buried(p + Vector3.UP * 0.05, col, others):
			continue
		_tuft(grass, Vector3(p.x, foot + 0.02, p.z), rng.randf_range(0.2, 0.38), rng, GRASS, 2, (Vector3.UP + o * 0.2).normalized())
	for i in int(perim * 0.25):
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var p: Vector3 = (at.call(a, foot) as Vector3) - o * 0.12
		if many and _buried(p + o * 0.15 + Vector3.UP * 0.05, col, others):
			continue
		_fern(grass, Vector3(p.x, foot + 0.05, p.z), rng.randf_range(0.32, 0.5), rng, o)
	if not lawn:
		return
	perim = 0.0
	for i in rn:
		perim += (rim[i] as Vector3).distance_to(rim[(i + 1) % rn])
	# stones and roots in the soil
	for i in int(perim * 1.3):
		var j := rng.randi() % m
		var p: Vector3 = (rows[5][0] as Array)[j]
		if many and _buried(p + outs[j / sub] * 0.2, col, others):
			continue
		var sz := rng.randf_range(0.06, 0.17)
		var ct := rng.randf_range(0.8, 1.05)
		_lay(loose, chips[rng.randi() % chips.size()], Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * sz), Vector3(p.x, p.y + rng.randf_range(-0.05, 0.08), p.z) - outs[j / sub] * sz * 0.3),
				Color(rock_col.r * ct, rock_col.g * ct, rock_col.b * ct), 700.0 + i, func(_q: Vector3) -> float: return 0.75)
	var wood := P.begin()
	for i in int(perim * 0.6):
		var j := rng.randi() % m
		var o := outs[j / sub]
		var p: Vector3 = ((rows[4][0] as Array)[j] as Vector3) - o * 0.05
		if many and _buried(p + o * 0.2, col, others):
			continue
		var side := Vector3(-o.z, 0, o.x) * rng.randf_range(-1.0, 1.0)
		var l := rng.randf_range(0.2, 0.42)
		CP._tube(wood, [p, p + o * 0.07 + side * l * 0.25 + Vector3.DOWN * l * 0.3, p + o * 0.055 + side * l * 0.6 + Vector3.DOWN * l * 0.65, p + side * l * 0.7 + Vector3.DOWN * l], [0.017, 0.014, 0.009, 0.003], Color(0.4, 0.29, 0.2), 5)
	var wm: ArrayMesh = CP._end(wood, true)
	if wm.get_surface_count() > 0:
		k["roots_%d" % (seed % 1000)] = wm
	# the turf's edge: tufts leaning out over it, and blades hanging down it
	for i in m:
		var j := (i + 1) % m
		var A: Array = rows[0][0]
		var B: Array = rows[2][0]
		var oa := outs[i / sub]
		var ob := outs[(j / sub) % rn]
		var seg := (A[i] as Vector3).distance_to(A[j])
		if many and _buried((A[i] as Vector3) + Vector3.UP * 0.05 + oa * 0.05, col, others):
			continue
		for q in 1 + int(rng.randf() < seg * (0.6 if many else 1.6)):
			var f := rng.randf()
			var o := oa.lerp(ob, f).normalized()
			_tuft(grass, (A[i] as Vector3).lerp(A[j], f) + o * rng.randf_range(-0.09, 0.04) + Vector3.DOWN * 0.012, rng.randf_range(0.13, 0.27), rng, GRASS, 2, (Vector3.UP + o * rng.randf_range(0.1, 0.8)).normalized())
		var tone := rng.randf_range(0.86, 1.08)
		var g := Color(GRASS.r * tone, GRASS.g * tone, GRASS.b * tone, 1.0)
		var full: Rect2 = CARDS["fringe"]
		var span := minf(seg * 1.3, 1.9)
		var rect := Rect2(full.position.x + rng.randf_range(0.0, 2.0 - span), full.position.y, span, full.size.y)
		var h := rng.randf_range(0.2, 0.3)
		var lift := rng.randf_range(0.025, 0.06)
		var pa: Vector3 = (B[i] as Vector3) + Vector3.UP * lift - oa * 0.014
		var pb: Vector3 = (B[j] as Vector3) + Vector3.UP * lift - ob * 0.014
		var da := oa * 0.34 + Vector3.DOWN * 0.93
		var db := ob * 0.34 + Vector3.DOWN * 0.93
		var nn := (Vector3.UP + (oa + ob) * 0.4).normalized()
		_sheet(grass, [[[pa, nn, g, 0.0, 0.0, 0.0], [pb, nn, g, 1.0, 0.0, 0.0]], [[pa + da * h, nn, g, 0.0, 1.0, 0.4], [pb + db * h, nn, g, 1.0, 1.0, 0.4]]], rect, rng.randf())
	# ivy over the edge here and there
	for i in int(perim * 0.17):
		var j := rng.randi() % m
		var o := outs[j / sub]
		var side := Vector3(-o.z, 0, o.x)
		var p: Vector3 = ((rows[2][0] as Array)[j] as Vector3) + Vector3.UP * 0.05
		if many and _buried(p + o * 0.1 + Vector3.DOWN * 0.3, col, others):
			continue
		var l := minf(rng.randf_range(0.7, 1.25), (ymin - foot) * 0.8)
		var w := l * 0.27
		var ivy := []
		for r in 4:
			var f := r / 3.0
			var q := p + Vector3.DOWN * l * f + o * (0.02 + 0.03 * sin(f * 5.0))
			var cl := Color(0.15, 0.27, 0.1, 0.95)
			ivy.append([[q + side * w, (o - side * 0.3 + Vector3.UP * 0.3).normalized(), cl, 0.0, 1.0 - f, f * 0.25], [q + o * 0.03, (o + Vector3.UP * 0.3).normalized(), cl, 0.5, 1.0 - f, f * 0.25], [q - side * w, (o + side * 0.3 + Vector3.UP * 0.3).normalized(), cl, 1.0, 1.0 - f, f * 0.25]])
		_sheet(grass, ivy, CARDS["ivy"], rng.randf())
	# the lawn
	var ring: PackedVector2Array = col["ring"]
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in ring:
		lo = lo.min(p)
		hi = hi.max(p)
	# (the turf cuts across the bumps that _top_at follows: a tuft stands on the turf, or it hangs in the air)
	var ground := TriangleMesh.new()
	if lawn:
		ground.create_from_faces(skin)
	for i in int(absf(VC._area(ring)) * (5.5 if many else 9.0)):
		var q := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		if not Geometry2D.is_point_in_polygon(q, ring):
			continue
		var thick := no.get_noise_2d(q.x * 0.5, q.y * 0.5 + 20.0)
		if thick < -0.1 and rng.randf() < 0.75:
			continue
		var ty: float = VC._top_at(col["tops"], q.x, q.y)
		if many and _buried(Vector3(q.x, ty + 0.05, q.y), col, others):
			continue
		var hit := ground.intersect_ray(Vector3(q.x, 90.0, q.y), Vector3.DOWN)
		_tuft(grass, Vector3(q.x, (ty if hit.is_empty() else float((hit["position"] as Vector3).y)) - 0.012, q.y), rng.randf_range(0.13, 0.22) * (1.0 + maxf(thick, 0.0)), rng, GRASS, 2, Vector3.UP, true)


# ---------------------------------------------------------------- pines

# One bough: a bent card along it, its sides hanging, and a half card under it. `dir` out from the trunk (level), l long;
# rise: how it leaves the trunk (1 up at 45 degrees, -1 down); segs: how finely it bends.
static func _bough(b: Bag, at: Vector3, dir: Vector3, l: float, wide: float, rise: float, col: Color, inner: float, rng: RandomNumberGenerator, segs := 4, keel := true) -> void:
	var side := Vector3(-dir.z, 0, dir.x)
	var rect: Rect2 = CARDS["bough_a" if rng.randf() < 0.55 else "bough_b"]
	var beat := rng.randf()
	var roll := rng.randf_range(-0.16, 0.16)
	var rows := []
	var under := []
	for i in segs + 1:
		var f := float(i) / segs
		# leaves the trunk, sags under its own weight, and its tip lifts again
		var y := rise * f - (0.75 + rise * 0.35) * f * f + 0.42 * f * f * f
		var p := at + dir * l * f * 0.97 + Vector3.UP * l * y * 0.62
		var w := wide * 0.5
		var open := lerpf(inner, 1.0, smoothstep(0.1, 0.75, f))
		var c := Color(col.r, col.g, col.b, open)
		var nn := (Vector3.UP * 0.75 + dir * (0.25 + 0.55 * f)).normalized()
		var s2 := side.rotated(dir, roll)
		var droop := Vector3.DOWN * w * (0.3 + 0.2 * f)
		var sw := f * 0.8
		rows.append([[p - s2 * w + droop, (nn - side * 0.55).normalized(), c, 0.0, f, sw], [p, nn, c, 0.5, f, sw], [p + s2 * w + droop, (nn + side * 0.55).normalized(), c, 1.0, f, sw]])
		if keel:
			var cu := Color(col.r * 0.8, col.g * 0.8, col.b * 0.8, open * 0.72)
			var nu := (dir * 0.7 + side * 0.3 + Vector3.UP * 0.15).normalized()
			under.append([[p, nu, cu, 0.5, f, sw], [p + (Vector3.DOWN * 0.9 + side * 0.25 * signf(roll)) * w * 0.85, nu, cu, 1.0, f, sw]])
	_sheet(b, rows, rect, beat)
	if keel:
		_sheet(b, under, rect, beat)


# A conifer h tall and w across. full: a tree that stands alone (more, finer boughs, roots, dead twigs).
static func _conifer(k: Dictionary, wood: SurfaceTool, core: SurfaceTool, at: Vector3, h: float, w: float, pal: String, seed: int, full: bool, bump: SurfaceTool = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cols: Array = NEEDLES[pal]
	var b := _bag(k, "cards")
	var r := maxf(w * 0.036, 0.035)
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * h * 0.006
	Timber.trunk(wood, [at, at + Vector3(0, h * 0.1, 0), at + lean + Vector3(0, h * 0.45, 0), at + Vector3(0, h * 0.9, 0)], [r * 1.35, r * 1.05, r * 0.72, r * 0.16], Color(0.46, 0.35, 0.27, 1.0), seed % 91, 10 if full else 6, 0.5 if full else 0.0, 5)
	if full:
		Timber.roots(wood, at, r * 1.3, seed % 37, 5, Color(0.42, 0.32, 0.25, 1.0), 2.4)
		for i in 7:   # dead twigs under the lowest boughs
			var a := rng.randf() * TAU
			var d := Vector3(cos(a), rng.randf_range(-0.25, 0.1), sin(a))
			var p := at + Vector3(0, h * rng.randf_range(0.055, 0.13), 0)
			var l := w * rng.randf_range(0.08, 0.17)
			Timber.trunk(wood, [p + d * r * 0.7, p + d * (r + l * 0.6) + Vector3.UP * 0.01, p + d * (r + l) + Vector3.DOWN * l * 0.15], [0.011, 0.007, 0.002], Color(0.5, 0.46, 0.42, 0.5), i, 4)
	var levels := clampi(int(h * 2.0) + 9, 14, 21) if full else clampi(int(h * 2.4), 8, 13)
	var turn := rng.randf() * TAU
	for t in levels:
		var f := float(t) / (levels - 1)
		var y := lerpf(h * 0.13, h * 0.9, pow(f, 0.82))
		var reach := w * 0.61 * lerpf(1.0, 0.15, pow(f, 0.82)) * (0.88 if t == 0 else 1.0)
		var n := maxi(5 if full else 3, int(round(lerpf(9.0 if full else 6.0, 6.0 if full else 4.0, f))))
		turn += 2.4
		for i in n:
			var a := turn + TAU * (i + rng.randf_range(-0.22, 0.22)) / n
			var d := Vector3(cos(a), 0, sin(a))
			var l := reach * rng.randf_range(0.84, 1.06)
			var tone := rng.randf_range(0.82, 1.14) * lerpf(0.9, 1.1, f)
			var c: Color = cols[rng.randi() % cols.size()]
			# low boughs hang, those near the top reach up
			var rise := lerpf(0.12, 1.25, pow(f, 1.6)) + rng.randf_range(-0.1, 0.1)
			_bough(b, at + Vector3(0, y + rng.randf_range(-0.4, 0.4) * h * 0.8 / levels, 0) + d * r * 0.4, d, l, l * lerpf(0.66 if full else 0.85, 1.1, f), rise, Color(c.r * tone, c.g * tone, c.b * tone), 0.3, rng, 3 if full and l > 0.5 else 2, full and i % 2 == 0)
	# the leader: crossed cards, to the very tip
	for i in 3 if full else 2:
		var a := turn + PI * i / (3.0 if full else 2.0)
		var d := Vector3(cos(a), 0, sin(a))
		var lc: Color = (cols[1] as Color)
		_stand_card(b, "leader", at + Vector3(0, h * 0.8, 0), d, Vector3.UP, h * 0.11, h * 0.225, lc, 1.0, (Vector3.UP * 0.6 + Vector3(-d.z, 0, d.x)).normalized(), 0.3, 0.25, 0.0)
	if full or bump != null:   # what you bump into: the boughs' own outline (they are cards, and hang where nothing collides)
		var body := bump if bump != null else P.begin()
		CP._lathe(body, [[0.0, h * 0.13], [w * 0.44, h * 0.13], [w * 0.41, h * 0.24], [w * 0.1, h * 0.86], [0.0, h]], 10, func(_i, _a): return cols[2] as Color, at)
		if bump == null:
			k["unseen"] = CP._end(body, false)
	# the shade inside: dark skirts well under the boughs
	var ct := 6 if full else 4
	var dark: Color = (cols[2] as Color).darkened(0.2)
	var sides := 9 if full else 6
	for t in ct:
		var f := float(t) / ct
		var y1 := lerpf(h * 0.3, h * (0.985 if t == ct - 1 else 0.88), pow(float(t) / (ct - 1), 0.9))
		var y0 := lerpf(h * 0.13, h * 0.74, f)
		var rr := w * 0.5 * lerpf(0.42, 0.035, pow(f, 0.6))
		CP._lathe(core, [[rr, y0], [rr * 0.55, lerpf(y0, y1, 0.45)], [rr * 0.06, y1]], sides, func(_i, _a): return dark, at)
		CP._lathe(core, [[rr * 0.25, y0 + rr * 0.35], [rr, y0]], sides, func(_i, _a): return dark, at)


static func _pine(root: Node3D, id: String) -> void:
	var s: Vector3 = _village()._models().size(id)
	var pal := "yellow" if "yellow" in id else ("orange" if "orange" in id else "green")
	_build(root, id, func(k: Dictionary) -> void:
		var wood := SurfaceTool.new()
		wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		var core := CP._begin()
		_conifer(k, wood, core, Vector3.ZERO, s.y, minf(s.x, s.z) * 1.06, pal, hash(id) % 1000, true)
		k["core"] = CP._end(core, true)
		k["timber"] = wood.commit()
		# (the leafy mass you can land on is the old tree's, so it is where it was)
		var spots := []
		load("res://scripts/refined_trees.gd")._conifer(CP._begin(), CP._begin(), Vector3.ZERO, s.y, minf(s.x, s.z) * 1.05, pal, hash(id) % 1000, spots)
		k["crown"] = spots)


# A grove of them, each tree where the old one stood and as tall. Maps plant groves by the dozen, so each is a light one.
static func _grove(root: Node3D, id: String) -> void:
	var s: Vector3 = _village()._models().size(id)
	_build(root, id, func(k: Dictionary) -> void:
		var wood := SurfaceTool.new()
		wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		var core := CP._begin()
		var body := P.begin()
		var spots := []
		var old := load("res://scripts/refined_trees.gd")
		var a := CP._begin()
		var b := CP._begin()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var count := int(s.x * s.z / 4.2)
		var placed := []
		for q in count * 4:   # (the same draws as refined_trees.gd's _grove)
			if placed.size() >= count:
				break
			var p := Vector3(rng.randf_range(-0.42, 0.42) * s.x, 0, rng.randf_range(-0.42, 0.42) * s.z)
			if placed.any(func(o: Vector3) -> bool: return o.distance_to(p) < 1.3):
				continue
			placed.append(p)
			var centre := 1.0 - 0.45 * Vector2(p.x / s.x, p.z / s.z).length() * 2.0
			var h := s.y * clampf(centre, 0.55, 1.0) * rng.randf_range(0.85, 1.0)
			var sd := rng.randi() % 1000
			_conifer(k, wood, core, p, h, h * 0.46, "green", sd, false, body)
			old._conifer(a, b, p, h, h * 0.42, "green", sd, spots, false)
		k["core"] = CP._end(core, true)
		k["timber"] = wood.commit()
		k["unseen"] = CP._end(body, false)
		k["crown"] = spots)


# ---------------------------------------------------------------- mountains

# A granite face: tall jointed pillars side by side, each split across by breaks that slope their own way, some standing
# out and some sunk, up to the edge of the top. (A hill lies in beds; granite doesn't.)
static func _crag(stone: Bag, green: Variant, at: Callable, top_at: Callable, cc: Vector2, foot: float, rock_col: Color, seed: int, rng: RandomNumberGenerator, col: Dictionary, others: Array, thin: float) -> void:
	var many := others.size() > 1
	var crags := _quarry("crag")
	var flats := _quarry("slab")
	var a := rng.randf() * TAU
	var end := a + TAU
	var n := 0
	var last := 0.0
	var VC := _village()
	# (a top that slopes: a pillar reaches in under it, and must not come out through it)
	var roof := func(p: Vector3) -> float:
		var ang := atan2(p.z - cc.y, p.x - cc.x)
		var edge: Vector3 = at.call(ang, p.y)
		var rim_y: float = float(top_at.call(ang)) + (0.05 if green != null else 0.0)
		if Vector2(p.x - cc.x, p.z - cc.y).length() > Vector2(edge.x - cc.x, edge.z - cc.y).length() * 0.93:
			return rim_y
		return minf(rim_y + 0.02, float(VC._top_at(col["tops"], p.x, p.z)) - 0.06)
	while a < end - 0.01:
		var tall: float = float(top_at.call(a)) - foot
		var here: Vector3 = at.call(a, foot + tall * 0.5)
		var r := maxf(Vector2(here.x - cc.x, here.z - cc.y).length(), 0.3)
		var da := minf(rng.randf_range(0.6, 1.15) * clampf(0.75 + tall * 0.11, 0.8, 1.55) / r, 1.2)
		if end - (a + da) < 0.45 / r:
			da = end - a
			if da * r > 1.7:
				da *= 0.5
		var mid_a := a + da * 0.5
		var T: float = top_at.call(mid_a)
		# neighbors never stand level: out, in, out
		var set_ := rng.randf_range(0.1, 0.27) if last < 0.1 else rng.randf_range(0.0, 0.09)
		last = set_
		var tone := rng.randf_range(0.9, 1.07)
		var warm := rng.randf_range(0.97, 1.03)
		var lean := rng.randf_range(-0.05, 0.05)
		var y := foot - 0.12
		while y < T - 0.05:
			var h := rng.randf_range(0.8, 2.1) * clampf(0.7 + tall * 0.07, 0.75, 1.35)
			var top := T - (y + h) < 0.55
			if top:
				h = T + (0.05 if green != null else -0.07) - y
				if h < 0.1:
					break
			var ym := clampf(y + h * 0.5, foot, T)
			var p0: Vector3 = at.call(a, ym)
			var p1: Vector3 = at.call(a + da, ym)
			var mid := (p0 + p1) * 0.5
			if many:
				var gone := true
				for q: Vector3 in [at.call(a + da * 0.15, maxf(y + 0.1, foot)), at.call(a + da * 0.85, maxf(y + 0.1, foot)), at.call(a + da * 0.15, minf(y + h - 0.1, T)), at.call(a + da * 0.85, minf(y + h - 0.1, T))]:
					gone = gone and _buried(q, col, others)
				if gone:
					y += h
					continue
			var t := p1 - p0
			var o := Vector3(t.z, 0, -t.x).normalized()
			if o.dot(mid - Vector3(cc.x, mid.y, cc.y)) < 0.0:
				o = -o
			# (it leans with the outline: some columns spread at the foot)
			var b0: Vector3 = at.call(mid_a, maxf(y, foot))
			var b1: Vector3 = at.call(mid_a, minf(y + h, T))
			var rise := (b1 - b0).normalized() if b1.y > b0.y + 0.05 else Vector3.UP
			var across := rise.cross(o).normalized()
			var front := across.cross(rise).normalized()
			var inset := (set_ + rng.randf_range(0.0, 0.07)) * thin
			# (deep enough to reach the core behind the ones that stand out, never so deep that it comes out at the far side)
			var far: Vector3 = at.call(mid_a + PI, b1.y)
			var dep := clampf((Vector2(b1.x - cc.x, b1.z - cc.y).length() + Vector2(far.x - cc.x, far.z - cc.y).length()) * 0.95, 0.12, 1.35)
			var low: Vector3 = at.call(a, maxf(y, foot))   # (as wide as it is at its foot)
			var wide := maxf(t.length(), low.distance_to(at.call(a + da, maxf(y, foot))))
			var b2: Vector3 = at.call(a, b1.y)
			var ct := tone * rng.randf_range(0.96, 1.04)
			var under := 0.0 if y < foot else 0.14
			var bs := Basis(across, rise, front) * Basis(Vector3.BACK, lean) * Basis(Vector3.UP, rng.randf_range(-0.09, 0.09)) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03))
			var place := Vector3(mid.x, y + (h - under) * 0.5, mid.z) - front * (inset + 0.3 * dep)
			var shapes := flats if top or h < 0.7 else crags
			# (a pillar is often deeper than a narrow tower is thick: past its own stretch of the outline it stays behind its
			# neighbors' faces, or its back comes out at the far side like a board)
			var fence := func(p: Vector3) -> Vector3:
				var d := Vector2(p.x - cc.x, p.z - cc.y)
				var l := d.length()
				var edge: Vector3 = at.call(d.angle(), clampf(p.y, foot, T))
				var reach := Vector2(edge.x - cc.x, edge.z - cc.y).length()
				var past := (absf(wrapf(d.angle() - mid_a, -PI, PI)) - da * 0.5) * reach
				var lim := lerpf(reach + 0.08, maxf(reach - 0.05 - 0.2 * thin, reach * 0.5), smoothstep(0.12, 0.35, past))
				return p if l <= lim else Vector3(cc.x + d.x / l * lim, p.y, cc.y + d.y / l * lim)
			_lay(stone, shapes[rng.randi() % shapes.size()], Transform3D(bs * Basis.from_scale(Vector3(wide + 0.1 * thin, (h + under) * 2.0 / maxf(rise.y, 0.4), dep)), place), Color(rock_col.r * ct * warm, rock_col.g * ct, rock_col.b * ct / warm), float(seed % 40 + n / 2), func(p: Vector3) -> float:
				return clampf(1.0 - ((mid - p).dot(front) - inset) * 2.4, 0.3, 1.0) * lerpf(0.62, 1.0, clampf((p.y - foot) / 0.6, 0.0, 1.0)), roof if y + h > T - 0.6 else Callable(), clampf(b2.distance_to(at.call(a + da, b1.y)) / maxf(wide, 0.05), 0.2, 1.0), fence)
			if green != null and y > foot + 0.3 and rng.randf() < 0.22:   # something always finds a crack to grow in
				_tuft(green, mid - o * (inset + 0.06) + Vector3.UP * (y - mid.y), rng.randf_range(0.18, 0.3), rng, GRASS, 2, (Vector3.UP + o * 0.6).normalized())
			y += h
		a += da
		n += 1


# ---------------------------------------------------------------- dressed stone

const NO_SHADE := 1.0


# A cut block, any shape with six sides: b its four lower corners, t the four over them. w: how deep its edges are knocked off.
# drop: the way its back faces, where nobody sees it (left out; with `back` it is drawn, with plain edges).
static func _hex(bag: Bag, b: Array, t: Array, w: Vector2, col: Color, id: float, rng: RandomNumberGenerator, shade := Callable(), more: Array = [], drop := Vector3.ZERO, back := false) -> void:
	var mid := Vector3.ZERO
	for q: Vector3 in b + t:
		mid += q / 8.0
	var planes := []
	for f: Array in [[b[0], b[1], b[2], b[3]], [t[0], t[1], t[2], t[3]], [b[0], b[1], t[1], t[0]], [b[1], b[2], t[2], t[1]], [b[2], b[3], t[3], t[2]], [b[3], b[0], t[0], t[3]]]:
		var n := ((f[2] as Vector3) - (f[0] as Vector3)).cross((f[3] as Vector3) - (f[1] as Vector3)).normalized()
		var c: Vector3 = ((f[0] as Vector3) + f[1] + f[2] + f[3]) * 0.25 - mid
		if n.dot(c) < 0.0:
			n = -n
		planes.append(Plane(n, n.dot(c)))
	if not more.is_empty():   # (these are its top)
		planes.remove_at(1)
	_lay(bag, _solid(planes + more, w.x, w.y, rng, drop, back), Transform3D(Basis.IDENTITY, mid), col, id, shade if shade.is_valid() else func(_p: Vector3) -> float: return NO_SHADE)


# One stone of a wall's face: pts its four corners in the wall's own plane (o, u along, v up, n out), standing `proud` of it,
# a joint's width in from them all round, and the mortar behind it. (18 + 2 triangles: a wall is hundreds of these.)
# bed: the mortar's own four corners where they aren't the stone's (two walls' mortar meets at a corner), [] for none.
static func _ashlar(bag: Bag, o: Vector3, u: Vector3, v: Vector3, n: Vector3, pts: Array, proud: float, col: Color, id: float, rng: RandomNumberGenerator, open := 1.0, joint := 0.008, bed: Array = pts) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p * 0.25
	var at := func(p: Vector2, z: float) -> Vector3: return o + u * p.x + v * p.y + n * z
	var outer := []
	var inner := []
	for i in 4:
		var p: Vector2 = pts[i]
		var a: Vector2 = ((pts[(i + 3) % 4] as Vector2) - p).normalized()
		var b: Vector2 = ((pts[(i + 1) % 4] as Vector2) - p).normalized()
		var into := (a + b) / maxf(absf(a.cross(b)), 0.35)
		var q := p + into * joint
		outer.append(q)
		var knock := rng.randf_range(0.01, 0.018) if rng.randf() > 0.12 else rng.randf_range(0.03, 0.055)   # (a corner gone here and there)
		# (never more than a thin stone has: its corners crossed over and turned its face inside out)
		var side_ := minf(p.distance_to(pts[(i + 3) % 4]), p.distance_to(pts[(i + 1) % 4])) - joint * 2.0
		inner.append(q + into * minf(knock, maxf(side_ * 0.35, 0.002)))
	var ch := 0.013
	var uo := Vector2(id, open)
	var ud := Vector2(id, 0.12)
	var face := Color(col.r, col.g, col.b, 0.0)
	var edge := Color(col.r, col.g, col.b, 0.85)
	bag.tri(at.call(inner[0], proud), at.call(inner[1], proud), at.call(inner[2], proud), n, n, n, face, face, face, uo, uo, uo)
	bag.tri(at.call(inner[0], proud), at.call(inner[2], proud), at.call(inner[3], proud), n, n, n, face, face, face, uo, uo, uo)
	for i in 4:
		var j := (i + 1) % 4
		var e := ((outer[j] as Vector2) - (outer[i] as Vector2)).normalized()
		var side := u * e.y - v * e.x
		if side.dot(u * (((outer[i] as Vector2) + (outer[j] as Vector2)) * 0.5 - c).x + v * (((outer[i] as Vector2) + (outer[j] as Vector2)) * 0.5 - c).y) < 0.0:
			side = -side
		var i0: Vector3 = at.call(inner[i], proud)
		var i1: Vector3 = at.call(inner[j], proud)
		var o0: Vector3 = at.call(outer[i], proud - ch)
		var o1: Vector3 = at.call(outer[j], proud - ch)
		var d0: Vector3 = at.call(outer[i], -0.03)
		var d1: Vector3 = at.call(outer[j], -0.03)
		var m := (n + side * 0.7).normalized()
		bag.tri(i0, i1, o1, n, n, m, edge, edge, edge, uo, uo, uo)
		bag.tri(i0, o1, o0, n, m, m, edge, edge, edge, uo, uo, uo)
		bag.tri(o0, o1, d1, side, side, side, face, face, face, uo, uo, ud)
		bag.tri(o0, d1, d0, side, side, side, face, face, face, uo, ud, ud)
	# the mortar
	if bed.is_empty():
		return
	var mc := Color(col.r * 0.92, col.g * 0.88, col.b * 0.8, 0.0)
	var um := Vector2(3.0, 0.42 * open)
	bag.tri(at.call(bed[0], -0.022), at.call(bed[1], -0.022), at.call(bed[2], -0.022), n, n, n, mc, mc, mc, um, um, um)
	bag.tri(at.call(bed[0], -0.022), at.call(bed[2], -0.022), at.call(bed[3], -0.022), n, n, n, mc, mc, mc, um, um, um)


# A plain sheet of mortar deep in the joints, its four corners in order round it, facing n.
static func _mortar(bag: Bag, q: Array, n: Vector3, open: float) -> void:
	var c := Color(LIME.r * 0.86, LIME.g * 0.83, LIME.b * 0.76, 0.0)
	var u := Vector2(3.0, open)
	bag.tri(q[0], q[1], q[2], n, n, n, c, c, c, u, u, u)
	bag.tri(q[0], q[2], q[3], n, n, n, c, c, c, u, u, u)


# Blocks fresh from the quarry, three and two, a sling still round the top pair: split along drilled holes, one face of each
# dressed, oak packers between the courses, iron dogs across the top joint. The old pile's blocks, to the centimetre.
static func _stone_pile(root: Node3D, id: String) -> void:
	_build(root, id, func(k: Dictionary) -> void:
		var bag := _bag(k, "quarried")
		var old := RandomNumberGenerator.new()   # (the old pile's own draws: the same lengths)
		old.seed = 6113
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var blocks := []
		for i in 5:
			var low := i < 3
			var ln := old.randf_range(1.96, 2.06) if low else old.randf_range(1.9, 1.98)
			var zc := old.randf_range(-0.03, 0.03) if low else old.randf_range(-0.04, 0.04)
			old.randf()
			blocks.append([-0.835 + i * 0.835, 0.0, 0.815, 0.8, zc, ln] if low else [-0.42 + (i - 3) * 0.84, 0.834, 0.8, 0.814, zc, ln])
		for i in 5:
			var b: Array = blocks[i]
			var h := Vector3(float(b[2]) * 0.5, float(b[3]) * 0.5, float(b[5]) * 0.5)
			var pl := [Plane(Vector3.UP, h.y), Plane(Vector3.DOWN, h.y)]
			for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				var n := (d + Vector3(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.02, 0.02), rng.randf_range(-0.012, 0.012))).normalized()
				pl.append(Plane(n, absf(d.dot(h)) - 0.004))
			for q in 3:   # corners it lost on the way here
				var n := Vector3([-1.0, 1.0][rng.randi() % 2] * rng.randf_range(0.6, 1.2), [-1.0, 1.0, 1.0][rng.randi() % 3] * rng.randf_range(0.6, 1.2), [-1.0, 1.0][rng.randi() % 2] * rng.randf_range(0.6, 1.2)).normalized()
				pl.append(Plane(n, n.abs().dot(h) - rng.randf_range(0.03, 0.09)))
			var tone := rng.randf_range(0.94, 1.08)
			var warm := rng.randf_range(0.98, 1.03)
			var top := float(b[1]) + float(b[3])
			var mid := Vector3(b[0], float(b[1]) + h.y, b[4])
			var s := _rough(_solid(pl, 0.014, 0.03, rng), 0.33, 0.011, i * 13 + 5)
			_lay(bag, s, Transform3D(Basis.IDENTITY, mid), Color(LIME.r * 1.12 * tone * warm, LIME.g * 1.12 * tone, LIME.b * 1.1 * tone / warm), i * 7.0 + 2.0, func(p: Vector3) -> float:
				# (dark where two of them meet)
				var o := 1.0
				for q in 5:
					if q == i:
						continue
					var e: Array = blocks[q]
					var gap := maxf(maxf(absf(p.x - float(e[0])) - float(e[2]) * 0.5, absf(p.z - float(e[4])) - float(e[5]) * 0.5), maxf(float(e[1]) - p.y, p.y - float(e[1]) - float(e[3])))
					o = minf(o, clampf(gap / 0.16, 0.12, 1.0))
				return o * lerpf(0.55, 1.0, clampf(p.y / 0.3, 0.0, 1.0)) if p.y < top - 0.02 or i < 3 else maxf(o, 0.75), func(_p: Vector3) -> float: return top)
		var iron := FK.s(k, "x_iron")
		# the dogs: a bar over the joint, its ends turned down into the stone, set in lead
		for z: float in [-0.52, 0.6]:
			var y := 1.648
			FK.sweep(iron, [Vector3(-0.19, y - 0.02, z), Vector3(-0.187, y + 0.012, z), Vector3(-0.165, y + 0.021, z + 0.002), Vector3(0.0, y + 0.02, z + 0.004), Vector3(0.165, y + 0.021, z), Vector3(0.187, y + 0.012, z), Vector3(0.19, y - 0.02, z)], [0.013, 0.015, Vector2(0.012, 0.018), Vector2(0.01, 0.022), Vector2(0.012, 0.018), 0.015, 0.013], Color(0.2, 0.17, 0.155), 8, 0.3, Vector3.UP)
			for e: float in [-1.0, 1.0]:
				FK.chunk(FK.s(k, "x_pewter"), Vector3(e * 0.19, y + 0.002, z), Vector3(0.062, 0.01, 0.052), 0.004, Color(0.4, 0.41, 0.43), Basis(), 0.4)
		# the packers: what keeps a finger's room for the sling under the top course
		var oak := FK.s(k, "x_beam")
		for x: float in [-0.7, -0.14, 0.14, 0.7]:
			for z: float in [-0.93, 0.93]:
				FK.chunk(oak, Vector3(x, 0.819, z + (0.03 if x < 0.0 else -0.02)), Vector3(0.11, 0.034, 0.2), 0.006, Color(0.5, 0.36, 0.22), Basis(Vector3.UP, x * 0.2), absf(x) + z)
		# the sling: hemp, twice round the pair, its ends in a knot on top
		var hemp := FK.s(k, "x_rope")
		for q: Array in [[-0.16, 0.0], [0.2, 0.03]]:
			var z: float = q[0]
			var r := 0.019
			var x := 0.82 + r * 0.7
			var y0 := 0.834 - r * 0.6
			var y1 := 1.648 + r * 0.8
			var path := []
			for c: Array in [[-0.3, y1], [-x + 0.05, y1], [-x + 0.012, y1 - 0.012], [-x, y1 - 0.05], [-x - 0.004, 1.24], [-x, y0 + 0.05], [-x + 0.012, y0 + 0.01], [-x + 0.05, y0], [0.0, y0 + 0.002],
					[x - 0.05, y0], [x - 0.012, y0 + 0.01], [x, y0 + 0.05], [x + 0.004, 1.24], [x, y1 - 0.05], [x - 0.012, y1 - 0.012], [x - 0.05, y1], [0.3, y1], [-0.3, y1]]:
				path.append(Vector3(c[0], c[1], z + sin(float(c[0]) * 2.3 + float(q[1]) * 9.0) * 0.012))
			_rope(hemp, path, r, z)
		_rope(hemp, [Vector3(0.02, 1.67, -0.16), Vector3(0.05, 1.7, -0.1), Vector3(-0.02, 1.705, 0.0), Vector3(0.05, 1.7, 0.1), Vector3(0.02, 1.67, 0.2)], 0.018, 0.7)
		_rope(hemp, [Vector3(-0.02, 1.69, 0.0), Vector3(-0.05, 1.725, 0.03), Vector3(0.03, 1.73, 0.05), Vector3(0.07, 1.69, 0.02), Vector3(0.03, 1.67, -0.04), Vector3(-0.05, 1.68, -0.02), Vector3(-0.14, 1.668, 0.05), Vector3(-0.24, 1.667, 0.03), Vector3(-0.33, 1.667, 0.1)], 0.018, 0.9))


# Laid rope along pts: u once round, v in metres (fine_shaders.gd's rope reads them so).
static func _rope(st: SurfaceTool, pts: Array, r: float, seed: float) -> void:
	var len := 0.0
	var at := [0.0]
	for i in range(1, pts.size()):
		len += (pts[i] as Vector3).distance_to(pts[i - 1])
		at.append(len)
	var sd := Vector3.FORWARD
	var rings := []
	for i in pts.size():
		var t := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		sd = (sd if sd.length() > 0.05 else t.cross(Vector3.UP)).normalized()
		var up := t.cross(sd)
		var ring := []
		for j in 8:
			var a := TAU * (j % 7) / 7.0
			ring.append([(pts[i] as Vector3) + (sd * cos(a) + up * sin(a)) * r, Color(0.66, 0.53, 0.35, r * 10.0), Vector2(j / 7.0, at[i])])
		rings.append(ring)
	FK.grp(st, seed)
	for i in pts.size() - 1:
		for j in 7:
			FK.quad(st, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], (rings[i][j][0] as Vector3) - (pts[i] as Vector3) + (rings[i + 1][j + 1][0] as Vector3) - (pts[i + 1] as Vector3))


# ---------------------------------------------------------------- bridges

# refined_village_b.gd's bridge, stone by stone: coursed limestone with long and short corner stones, two rings of wedge
# stones with a keystone, a string course on brackets, a coped parapet and worn flags. What you walk on and bump into is the
# old bridge itself, unseen (nothing here stands more than 3 cm off it), so its deck is where it was. B has lost the same
# three coping stones, and ivy has it.
static func _bridge(root: Node3D, id: String) -> void:
	var VB: GDScript = load("res://scripts/refined_village_b.gd")
	var worn := id.ends_with("B")
	_build(root, id, func(k: Dictionary) -> void:
		var old := {}
		VB._bridge_body(old, worn)
		var solid := SurfaceTool.new()
		for m: String in ["stone", "flag"]:
			solid.append_from(CP._end(old[m], true), 0, Transform3D.IDENTITY)
		k["unseen"] = solid.commit()
		var bag := _bag(k, "ashlar_loose")
		var green := _bag(k, "cards_grass")
		var rng := RandomNumberGenerator.new()
		rng.seed = 517 if worn else 211
		var BL: float = VB.BL
		var BF: float = VB.BF
		var BW: float = VB.BW
		var P0: float = VB.BP0
		var P1: float = VB.BP1
		var AX: float = VB.ARCH_X
		var R: float = VB.ARCH_R
		var SP: float = VB.ARCH_SPRING
		var R1 := R + 0.4
		var deck := func(x: float) -> float: return VB._deck(x)
		var num := [0]
		var tint := func(k_ := 1.0) -> Color:
			# (gray for the most part, a warm one or a dark one here and there)
			var t := rng.randf_range(0.88, 1.08) * k_ * (0.84 if rng.randf() < 0.12 else 1.0)
			var w := rng.randf_range(0.96, 1.0) if rng.randf() < 0.75 else rng.randf_range(1.02, 1.07)
			return Color(LIME.r * t * w * 0.97, LIME.g * t * 0.98, LIME.b * t / w * 1.02)
		var next := func() -> float:
			num[0] += 1
			return float(num[0])
		# the courses: thick at the foot, thinner higher up
		var ys := [0.0, 0.5]
		while float(ys[-1]) < 7.0:
			ys.append(float(ys[-1]) + rng.randf_range(0.3, 0.46) * lerpf(1.12, 0.86, float(ys[-1]) / 7.0))
		# cut a run of wall into stones, never joint over joint
		var last := []
		var cut := func(x0: float, x1: float, lo: float, hi: float) -> Array:
			var out := [x0]
			var x := x0
			while x1 - x > hi * 1.25:
				x += rng.randf_range(lo, hi)
				for q: float in last:
					if absf(q - x) < 0.1:
						x += 0.13
				out.append(x)
			if x1 - x > hi:
				out.append((x + x1) * 0.5)
			out.append(x1)
			return out
		var shade := func(y: float) -> float: return lerpf(0.72, 1.0, clampf(y / 0.8, 0.0, 1.0))
		# (the courses of the arches' sides and the ends lie a hair higher than the faces': where two walls meet at a corner,
		# both their stones' tops were in one plane there)
		var hair := 0.004
		var deep := BF - 0.022   # (their mortar)
		for sgn: float in [1.0, -1.0]:
			var o := Vector3(0, 0, BF * sgn)
			var cuts := []   # (the upright joints where the arches spring)
			last = []
			for c in ys.size() - 1:
				var y0: float = ys[c]
				var y1: float = ys[c + 1]
				var joints := []
				var runs := []
				# (where the arches leave wall in this course: it runs in behind their wedge stones, never into the opening)
				var w := R
				if y0 >= SP + R:
					w = 0.0
				elif y0 > SP:
					w = (sqrt(R * R - (y0 - SP) * (y0 - SP)) + 0.02 + sqrt(maxf(R1 * R1 - (y1 - SP) * (y1 - SP), 0.0))) * 0.5
				if w == 0.0:
					runs = [[-BL, BL]]
				else:
					runs = [[-BL, -AX - w], [-AX + w, AX - w], [AX + w, BL]]
				for r: Array in runs:
					var xs: Array = cut.call(r[0], r[1], 0.46, 0.95)
					# (long and short by turns at the corners)
					if xs.size() > 3:
						var q := 0.62 if c % 2 == 0 else 0.36
						xs[1] = lerpf(xs[1], float(xs[0]) + q, 0.8) if float(xs[0]) + q < float(xs[2]) - 0.25 else xs[1]
						xs[-2] = lerpf(xs[-2], float(xs[-1]) - q, 0.8) if float(xs[-1]) - q > float(xs[-3]) + 0.25 else xs[-2]
					# (where the slope cuts through a course's top there is a joint, or the stone falls short of it)
					for q in range(xs.size() - 1, 0, -1):
						var ha := float(deck.call(xs[q - 1])) - 0.27 - y1
						var hb := float(deck.call(xs[q])) - 0.27 - y1
						if ha * hb < 0.0:
							var la: float = xs[q - 1]
							var lb: float = xs[q]
							for step in 12:
								var lm := (la + lb) * 0.5
								if (float(deck.call(lm)) - 0.27 - y1) * ha > 0.0:
									la = lm
								else:
									lb = lm
							if la - float(xs[q - 1]) > 0.1 and float(xs[q]) - la > 0.1:
								xs.insert(q, la)
							elif la - float(xs[q - 1]) <= 0.1 and q > 1:
								xs[q - 1] = la
							elif float(xs[q]) - la <= 0.1 and q < xs.size() - 1:
								xs[q] = la
					for i in xs.size() - 1:
						var a0: float = xs[i]
						var b0: float = xs[i + 1]
						joints.append(a0)
						# (the top follows the string course)
						var ta := minf(y1, float(deck.call(a0)) - 0.27)
						var tb := minf(y1, float(deck.call(b0)) - 0.27)
						if maxf(ta, tb) < y0 + 0.05:
							continue
						# (it ends where the slope comes down to its foot: run on, it stood up through the string course into the parapet)
						var to: Bag = bag
						if minf(ta, tb) < y0 + 0.03:
							var falls_left := ta < tb
							var hi: float = b0 if falls_left else a0
							var lo: float = a0 if falls_left else b0
							for step in 14:
								var lm := (hi + lo) * 0.5
								if float(deck.call(lm)) - 0.27 > y0 + 0.03:
									hi = lm
								else:
									lo = lm
							if falls_left:
								a0 = hi
								ta = y0 + 0.03
							else:
								b0 = hi
								tb = y0 + 0.03
							if b0 - a0 < 0.06:
								to = Bag.new()   # (nothing left of it; its draws are taken all the same, or every stone after it would change)
						if y0 < SP - 0.01 and y1 > SP - 0.2:
							cuts.append_array([a0, b0])
						# (at a corner its mortar stops where the other wall's begins)
						var turns := func(q: float) -> bool: return (absf(q) > BL - 0.001 or w == R) and (absf(q - float(r[0])) < 0.001 or absf(q - float(r[1])) < 0.001)
						var m0 := a0 + (0.022 if turns.call(a0) else 0.0)
						var m1 := b0 - (0.022 if turns.call(b0) else 0.0)
						_ashlar(to, o, Vector3.RIGHT, Vector3.UP, Vector3(0, 0, sgn), [Vector2(a0, y0), Vector2(b0, y0), Vector2(b0, tb), Vector2(a0, ta)], rng.randf_range(0.002, 0.026) + (0.03 if c == 0 else 0.0), tint.call(), next.call(), rng, shade.call(y0 + 0.2), 0.008,
								[Vector2(m0, y0), Vector2(m1, y0), Vector2(m1, tb), Vector2(m0, ta)])
				last = joints
			# (and a backing behind it, under the string course: never a chink to look through)
			for i in 48:
				var q := []
				for bq: float in [-BL + 2.0 * BL * i / 48.0, -BL + 2.0 * BL * (i + 1) / 48.0]:
					var bx_ := clampf(bq, -BL + 0.022, BL - 0.022)   # (to the end walls' mortar and no further)
					var hi := float(deck.call(bx_)) - 0.16
					var lo := hi - 0.7
					var da := absf(absf(bx_) - AX)
					if da < R1:
						lo = maxf(lo, SP + sqrt(R1 * R1 - da * da))
					q.append_array([Vector3(bx_, minf(lo, hi), (BF - 0.03) * sgn), Vector3(bx_, hi, (BF - 0.03) * sgn)])
				_mortar(bag, [q[0], q[2], q[3], q[1]], Vector3(0, 0, sgn), 0.6)
			# the arches: two rings of wedge stones, a keystone proud of them, a moulded block where they spring
			for ax: float in [-AX, AX]:
				var mid := Vector3(ax, SP, BF * sgn)
				var nv := 13
				for i in nv:
					var g0 := PI * i / nv
					var g1 := PI * (i + 1) / nv
					var key := i == nv / 2
					var r1 := R + (0.5 if key else 0.41)
					var r0 := R - (0.03 if key else 0.0)
					var d0 := Vector3(cos(g0), sin(g0), 0)
					var d1 := Vector3(cos(g1), sin(g1), 0)
					var gap := 0.007
					var tn := Vector3(-sin((g0 + g1) * 0.5), cos((g0 + g1) * 0.5), 0) * gap
					var zf := (0.085 if key else 0.045 + 0.008 * (i % 2)) * sgn
					var zb := -0.16 * sgn
					_hex(bag, [mid + d0 * r0 + tn + Vector3(0, 0, zb), mid + d1 * r0 - tn + Vector3(0, 0, zb), mid + d1 * r0 - tn + Vector3(0, 0, zf), mid + d0 * r0 + tn + Vector3(0, 0, zf)],
							[mid + d0 * r1 + tn + Vector3(0, 0, zb), mid + d1 * r1 - tn + Vector3(0, 0, zb), mid + d1 * r1 - tn + Vector3(0, 0, zf), mid + d0 * r1 + tn + Vector3(0, 0, zf)], Vector2(0.01, 0.024), tint.call(1.08), next.call(), rng, Callable(), [], Vector3(0, 0, -sgn), true)
				for sx: float in [-1.0, 1.0]:
					var xa := ax + sx * (R - 0.02)
					var xb := ax + sx * (R + 0.42)
					for q: float in cuts:   # (its end not in one plane with a stone's behind it)
						if absf(absf(xb - q) - 0.008) < 0.005:
							xb += sx * 0.012
					var zi := (BF - 0.1) * sgn
					var zo := (BF + 0.03) * sgn
					var zt := (BF + 0.07) * sgn
					_hex(bag, [Vector3(xa, SP - 0.2, zi), Vector3(xb, SP - 0.2, zi), Vector3(xb, SP - 0.2, zo), Vector3(xa, SP - 0.2, zo)], [Vector3(xa, SP - 0.01, zi), Vector3(xb, SP - 0.01, zi), Vector3(xb, SP - 0.01, zt), Vector3(xa, SP - 0.01, zt)], Vector2(0.01, 0.02), tint.call(1.05), next.call(), rng, Callable(), [], Vector3(0, 0, -sgn), true)
			# the string course: long slabs, their undersides hollowed away, each on a bracket or two
			var x := -BL
			var ends := []
			while x < BL - 0.01:
				var l := minf(rng.randf_range(0.5, 0.74), BL - x)
				if BL - x - l < 0.25:
					l = BL - x
				ends.append(x)
				var xa := x + 0.004
				var xb := x + l - 0.004
				var ya: float = float(deck.call(xa)) - 0.28
				var yb: float = float(deck.call(xb)) - 0.28
				_hex(bag, [Vector3(xa, ya, 0.94 * sgn), Vector3(xb, yb, 0.94 * sgn), Vector3(xb, yb + 0.03, (BW - 0.02) * sgn), Vector3(xa, ya + 0.03, (BW - 0.02) * sgn)],
						[Vector3(xa, ya + 0.155, 0.94 * sgn), Vector3(xb, yb + 0.155, 0.94 * sgn), Vector3(xb, yb + 0.125, BW * sgn), Vector3(xa, ya + 0.125, BW * sgn)], Vector2(0.01, 0.022), tint.call(1.06), next.call(), rng, Callable(), [], Vector3(0, 0, -sgn))
				var bx := x + l * 0.5
				var by: float = float(deck.call(bx)) - 0.29
				if absf(bx) < BL - 0.2:
					_hex(bag, [Vector3(bx - 0.055, by - 0.2, (BF - 0.02) * sgn), Vector3(bx + 0.055, by - 0.2, (BF - 0.02) * sgn), Vector3(bx + 0.055, by - 0.17, (BF + 0.028) * sgn), Vector3(bx - 0.055, by - 0.17, (BF + 0.028) * sgn)],
							[Vector3(bx - 0.065, by, (BF - 0.02) * sgn), Vector3(bx + 0.065, by, (BF - 0.02) * sgn), Vector3(bx + 0.065, by, (BW - 0.025) * sgn), Vector3(bx - 0.065, by, (BW - 0.025) * sgn)], Vector2(0.007, 0.014), tint.call(1.0), next.call(), rng, func(p: Vector3) -> float: return lerpf(1.0, 0.6, clampf((p.y - by + 0.2) / 0.2, 0.0, 1.0)), [], Vector3(0, 0, -sgn))
				x += l
			# the parapet, a course of blocks right through (never joint on joint with the string course)
			var part := func(q: float) -> float:
				for e: float in ends:
					if absf(e - q) < 0.005 and absf(q) < BL - 0.46:
						return q + 0.012
				return q
			x = -BL + 0.45
			while x < BL - 0.46:
				var l := minf(rng.randf_range(0.5, 0.86), BL - 0.45 - x)
				if BL - 0.45 - x - l < 0.3:
					l = BL - 0.45 - x
				var xa: float = float(part.call(x)) + 0.005
				var xb: float = float(part.call(x + l)) - 0.005
				var ya: float = float(deck.call(xa)) - 0.2
				var yb: float = float(deck.call(xb)) - 0.2
				var out_ := rng.randf_range(-0.008, 0.008)
				_hex(bag, [Vector3(xa, ya, P0 * sgn), Vector3(xb, yb, P0 * sgn), Vector3(xb, yb, (P1 + out_) * sgn), Vector3(xa, ya, (P1 + out_) * sgn)], [Vector3(xa, ya + 0.375, P0 * sgn), Vector3(xb, yb + 0.375, P0 * sgn), Vector3(xb, yb + 0.375, (P1 + out_) * sgn), Vector3(xa, ya + 0.375, (P1 + out_) * sgn)],
						Vector2(0.01, 0.026), tint.call(), next.call(), rng, func(p: Vector3) -> float: return lerpf(0.5, 1.0, clampf((p.y - float(deck.call(p.x)) + 0.02) / 0.12, 0.0, 1.0)) if absf(p.z) < 0.9 else 1.0)
				x += l
			# (and mortar in its joints: they were open right through)
			var bends := [-BL + 0.4]
			for q in range(VB.DECK.size() - 1, 0, -1):
				if float(VB.DECK[q][0]) < BL - 0.4:
					bends.append(-float(VB.DECK[q][0]))
			for q in range(bends.size() - 1, -1, -1):
				bends.append(-float(bends[q]))
			for q in bends.size() - 1:
				var ka: float = bends[q]
				var kb: float = bends[q + 1]
				var ha: float = deck.call(ka)
				var hb: float = deck.call(kb)
				var ki := (P0 + 0.045) * sgn
				var ko := (P1 - 0.065) * sgn
				_mortar(bag, [Vector3(ka, ha - 0.24, ki), Vector3(kb, hb - 0.24, ki), Vector3(kb, hb + 0.13, ki), Vector3(ka, ha + 0.13, ki)], Vector3(0, 0, -sgn), 0.4)
				_mortar(bag, [Vector3(ka, ha - 0.24, ko), Vector3(kb, hb - 0.24, ko), Vector3(kb, hb + 0.13, ko), Vector3(ka, ha + 0.13, ko)], Vector3(0, 0, sgn), 0.4)
				_mortar(bag, [Vector3(ka, ha + 0.13, ki), Vector3(kb, hb + 0.13, ki), Vector3(kb, hb + 0.13, ko), Vector3(ka, ha + 0.13, ko)], Vector3(ha - hb, kb - ka, 0).normalized(), 0.4)
		# the copings, where the old ones lie (its own draws, so the lost ones are the same)
		var od := RandomNumberGenerator.new()
		od.seed = 4021 if worn else 1187
		for sgn: float in [1.0, -1.0]:
			for q in 50:   # (its two rings of wedge stones)
				od.randf()
			var at := -BL
			while at < BL - 0.01:
				var l := minf(0.5 + 0.2 * od.randf(), BL - at)
				if BL - (at + l) < 0.2:
					l = BL - at
				at += l
			var cs := []
			at = -BL + 0.45
			while at < BL - 0.46:
				var l := minf(0.55 + 0.25 * od.randf(), BL - 0.45 - at)
				if BL - 0.45 - (at + l) < 0.25:
					l = BL - 0.45 - at
				cs.append([at, at + l])
				at += l
			var lost := func(j: int) -> bool: return worn and ((sgn > 0.0 and (j == 3 or j == 4)) or (sgn < 0.0 and j == cs.size() - 6))
			for j in cs.size():
				if lost.call(j):
					var gx: float = (float(cs[j][0]) + float(cs[j][1])) * 0.5
					for q in 5:   # (grass has moved in where they lay)
						_tuft(green, Vector3(gx + rng.randf_range(-0.25, 0.25), float(deck.call(gx)) + 0.17, sgn * rng.randf_range(P0 + 0.08, P1 - 0.06)), rng.randf_range(0.14, 0.24), rng)
					continue
				var tilt := -od.randf() * 0.012
				od.randf()
				var xa: float = float(cs[j][0]) + 0.005
				var xb: float = float(cs[j][1]) - 0.005
				var ya: float = deck.call(xa)
				var yb: float = deck.call(xb)
				var zi := (P0 - 0.03) * sgn
				var zo := (P1 + 0.035) * sgn
				var up := Vector3(ya - yb, xb - xa, 0).normalized()
				var top := (up + Vector3(0, 0, -0.2 * sgn)).normalized()
				var c0 := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 + 0.235, (zi + zo) * 0.5)
				# (its top falls away to both sides from a ridge along the middle)
				_hex(bag, [Vector3(xa, ya + 0.18, zi), Vector3(xb, yb + 0.18, zi), Vector3(xb, yb + 0.18, zo), Vector3(xa, ya + 0.18, zo)], [Vector3(xa, ya + 0.3 + tilt, zi), Vector3(xb, yb + 0.3, zi), Vector3(xb, yb + 0.29, zo), Vector3(xa, ya + 0.29 + tilt, zo)],
						Vector2(0.012, 0.03), tint.call(1.05), next.call(), rng, Callable(), [_through(top, Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 + 0.262, zi) - c0), _through((up + Vector3(0, 0, 0.2 * sgn)).normalized(), Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 + 0.246, zo) - c0)])
				# (and mortar under it and up its joints, which you saw through)
				var ka: float = cs[j][0] if j > 0 and not lost.call(j - 1) else xa + 0.01
				var kb: float = cs[j][1] if j < cs.size() - 1 and not lost.call(j + 1) else xb - 0.01
				var ha: float = deck.call(ka)
				var hb: float = deck.call(kb)
				var ki := (P0 + 0.055) * sgn
				var ko := (P1 - 0.075) * sgn
				_mortar(bag, [Vector3(ka, ha + 0.1, ki), Vector3(kb, hb + 0.1, ki), Vector3(kb, hb + 0.23, ki), Vector3(ka, ha + 0.23, ki)], Vector3(0, 0, -sgn), 0.4)
				_mortar(bag, [Vector3(ka, ha + 0.1, ko), Vector3(kb, hb + 0.1, ko), Vector3(kb, hb + 0.23, ko), Vector3(ka, ha + 0.23, ko)], Vector3(0, 0, sgn), 0.4)
				_mortar(bag, [Vector3(ka, ha + 0.23, ki), Vector3(kb, hb + 0.23, ki), Vector3(kb, hb + 0.23, ko), Vector3(ka, ha + 0.23, ko)], Vector3(ha - hb, kb - ka, 0).normalized(), 0.4)
			# a pier at each end of it, capped
			for sx: float in [-1.0, 1.0]:
				var x0 := (BL - 0.45) * sx
				var x1 := BL * sx
				var z0 := 0.72 * sgn
				var z1 := BW * sgn
				var yy := [float(deck.call(BL)) - 0.4, float(deck.call(BL)) - 0.02, 6.12]
				for h in 2:
					# (the lower one a little proud of the end wall's stones, which it lay level with)
					var xe := x1 + (0.016 * sx if h == 0 else 0.0)
					_hex(bag, [Vector3(x0, yy[h], z0), Vector3(xe, yy[h], z0), Vector3(xe, yy[h], z1), Vector3(x0, yy[h], z1)], [Vector3(x0, float(yy[h + 1]) - 0.008, z0), Vector3(xe, float(yy[h + 1]) - 0.008, z0), Vector3(xe, float(yy[h + 1]) - 0.008, z1), Vector3(x0, float(yy[h + 1]) - 0.008, z1)], Vector2(0.012, 0.03), tint.call(1.04), next.call(), rng)
				# (and mortar in the joints between them and under the cap)
				var core := [Vector2(x0 + 0.05 * sx, z0 + 0.05 * sgn), Vector2(x1 - 0.05 * sx, z0 + 0.05 * sgn), Vector2(x1 - 0.05 * sx, z1 - 0.05 * sgn), Vector2(x0 + 0.05 * sx, z1 - 0.05 * sgn)]
				for q in 4:
					var ca: Vector2 = core[q]
					var cb: Vector2 = core[(q + 1) % 4]
					_mortar(bag, [Vector3(ca.x, 5.55, ca.y), Vector3(cb.x, 5.55, cb.y), Vector3(cb.x, 6.16, cb.y), Vector3(ca.x, 6.16, ca.y)], [Vector3(0, 0, -sgn), Vector3(sx, 0, 0), Vector3(0, 0, sgn), Vector3(-sx, 0, 0)][q], 0.4)
				var m := Vector3((x0 + x1) * 0.5, 6.22, (z0 + z1) * 0.5)
				var e := Vector3(0.12, 0, 0.1)
				var lo := Vector3(minf(x0, x1), 6.12, minf(z0, z1))
				var hi := Vector3(maxf(x0, x1), 6.12, maxf(z0, z1))
				# (a slab, its top falling away to all four sides from a flat in the middle)
				lo += Vector3(-0.02, -0.004, -0.02)
				hi += Vector3(0.02, -0.004, 0.02)
				var tall := Vector3.UP * 0.14
				var c1 := (lo + hi) * 0.5 + tall * 0.5
				var falls := [Plane(Vector3.UP, m.y - c1.y)]
				for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
					var rim_ := absf(d.dot(hi - lo)) * 0.5
					var flat_ := absf(d.dot(e))
					falls.append(_through((d * 0.055 + Vector3.UP * (rim_ - flat_)).normalized(), Vector3(m.x, m.y, m.z) + d * flat_ - c1))
				_hex(bag, [lo, Vector3(hi.x, lo.y, lo.z), hi, Vector3(lo.x, lo.y, hi.z)], [lo + tall, Vector3(hi.x, lo.y, lo.z) + tall, hi + tall, Vector3(lo.x, lo.y, hi.z) + tall], Vector2(0.008, 0.016), tint.call(1.08), next.call(), rng, Callable(), falls)
		# through the arches: their sides and their vaults, three stones deep
		for ax: float in [-AX, AX]:
			for sx: float in [-1.0, 1.0]:
				last = []
				for c in ys.size() - 1:
					if float(ys[c]) > SP - 0.06:
						break
					var y1 := minf(ys[c + 1], SP)
					var zs: Array = cut.call(-BF, BF, 0.5, 0.9)
					y1 += hair
					for i in zs.size() - 1:
						var y0: float = float(ys[c]) + hair
						var f0 := y0 if c > 0 else 0.0   # (the mortar goes down to the ground)
						var m0 := clampf(zs[i], -deep, deep)
						var m1 := clampf(zs[i + 1], -deep, deep)
						_ashlar(bag, Vector3(ax + sx * R, 0, 0), Vector3.BACK, Vector3.UP, Vector3(-sx, 0, 0), [Vector2(zs[i], y0), Vector2(zs[i + 1], y0), Vector2(zs[i + 1], y1), Vector2(zs[i], y1)], rng.randf_range(0.0, 0.016), tint.call(0.94), next.call(), rng, float(shade.call(y0 + 0.2)) * (1.0 if i == 0 or i == zs.size() - 2 else 0.8), 0.008,
								[Vector2(m0, f0), Vector2(m1, f0), Vector2(m1, y1), Vector2(m0, y1)])
					last = zs
			for i in 13:
				var g0 := PI * i / 13.0
				var g1 := PI * (i + 1) / 13.0
				var p0 := Vector3(ax + cos(g0) * R, SP + sin(g0) * R, 0)
				var p1 := Vector3(ax + cos(g1) * R, SP + sin(g1) * R, 0)
				var ln := p0.distance_to(p1)
				# (one sheet of mortar over the whole vault and up behind the wedge stones: stone by stone it left the joints open to the sky)
				var d0 := Vector3(cos(g0), sin(g0), 0)
				var d1 := Vector3(cos(g1), sin(g1), 0)
				var c := Vector3(ax, SP, 0)
				var zm := Vector3(0, 0, BF - 0.04)
				_mortar(bag, [c + d0 * (R + 0.022) - zm, c + d1 * (R + 0.022) - zm, c + d1 * (R + 0.022) + zm, c + d0 * (R + 0.022) + zm], -(d0 + d1).normalized(), 0.3)
				for sgn: float in [1.0, -1.0]:
					_mortar(bag, [c + d0 * (R + 0.022) + zm * sgn, c + d1 * (R + 0.022) + zm * sgn, c + d1 * (R + 0.42) + zm * sgn, c + d0 * (R + 0.42) + zm * sgn], Vector3(0, 0, sgn), 0.3)
				var zs := [-BF + 0.17, -0.42 + 0.3 * (i % 2), 0.2 + 0.25 * (i % 2), BF - 0.17]
				for q in 3:
					_ashlar(bag, p0, Vector3.BACK, (p1 - p0) / ln, Vector3(-cos((g0 + g1) * 0.5), -sin((g0 + g1) * 0.5), 0), [Vector2(zs[q], 0), Vector2(zs[q + 1], 0), Vector2(zs[q + 1], ln), Vector2(zs[q], ln)], rng.randf_range(0.0, 0.01), tint.call(0.92), next.call(), rng, 0.72, 0.008, [])
		# the ends, against the banks
		for sx: float in [-1.0, 1.0]:
			last = []
			for c in ys.size() - 1:
				var y0: float = ys[c]
				var y1 := minf(ys[c + 1], float(deck.call(BL)))
				if y1 < y0 + 0.05:
					break
				var zs: Array = cut.call(-BF, BF, 0.45, 0.9)
				var top := y1 >= float(deck.call(BL)) - 0.001   # (its mortar stops under the deck's)
				y0 += hair
				y1 += 0.0 if top else hair
				var f0 := y0 if c > 0 else 0.0
				for i in zs.size() - 1:
					var m0 := clampf(zs[i], -deep, deep)
					var m1 := clampf(zs[i + 1], -deep, deep)
					var m2 := y1 - (0.022 if top else 0.0)
					_ashlar(bag, Vector3(BL * sx, 0, 0), Vector3.BACK, Vector3.UP, Vector3(sx, 0, 0), [Vector2(zs[i], y0), Vector2(zs[i + 1], y0), Vector2(zs[i + 1], y1), Vector2(zs[i], y1)], rng.randf_range(0.0, 0.012), tint.call(), next.call(), rng, shade.call(y0 + 0.2), 0.008,
							[Vector2(m0, f0), Vector2(m1, f0), Vector2(m1, m2), Vector2(m0, m2)])
				last = zs
		# under it, between the arches: a slope can fall away beneath its edge
		for seg: Array in [[-BL, -AX - R], [-AX + R, AX - R], [AX + R, BL]]:
			_mortar(bag, [Vector3(seg[0], 0, -BF), Vector3(seg[1], 0, -BF), Vector3(seg[1], 0, BF), Vector3(seg[0], 0, BF)], Vector3.DOWN, 0.3)
		# the deck: flags in rows across it, worn hollow and dirty at their edges
		var xs := []
		for q in 13:
			xs.append(-3.0 + 6.0 * q / 13.0)
		var stops: Array = VB.DECK
		for q in range(1, stops.size()):
			xs.append(float(stops[q][0]))
			if q > 1:
				xs.append(-float(stops[q][0]))
		xs.append(-3.0 if not xs.has(-3.0) else 3.0)
		xs.sort()
		last = []
		for q in xs.size() - 1:
			var xa: float = xs[q]
			var xb: float = xs[q + 1]
			if xb - xa < 0.02:
				continue
			var ya: float = deck.call(xa)
			var yb: float = deck.call(xb)
			var u := Vector3(xb - xa, yb - ya, 0)
			var ln := u.length()
			u /= ln
			var up := Vector3(-u.y, u.x, 0)
			var zs: Array = cut.call(-P0, P0, 0.34, 0.66)
			for i in zs.size() - 1:
				_ashlar(bag, Vector3(xa, ya, 0), u, Vector3.BACK, up, [Vector2(0, zs[i]), Vector2(ln, zs[i]), Vector2(ln, zs[i + 1]), Vector2(0, zs[i + 1])], 0.0, tint.call(0.8), next.call(), rng, 0.8 if i == 0 or i == zs.size() - 2 else 1.0)
				if rng.randf() < (0.3 if worn else 0.12):
					_tuft(green, Vector3(xa, ya, zs[i]) + up * -0.01, rng.randf_range(0.08, 0.14), rng, GRASS, 2, Vector3.UP, true)
			last = zs
		# iron ties through the middle pier: a cross of straps with a nut on it
		var iron := FK.s(k, "x_iron")
		for sgn: float in [1.0, -1.0]:
			for d: float in [-1.0, 1.0]:
				var a := Vector3(cos(PI * 0.25 * d), sin(PI * 0.25 * d), 0)
				var c := Vector3(0, 4.25, (BF + 0.034) * sgn)
				var pts := []
				var rad := []
				for q: Array in [[-0.36, 0.03], [-0.31, 0.042], [-0.27, 0.028], [-0.1, 0.03], [0.0, 0.034], [0.1, 0.03], [0.27, 0.028], [0.31, 0.042], [0.36, 0.03]]:
					pts.append(c + a * float(q[0]) + Vector3(0, 0, 0.006 * sgn * (1.0 if d > 0.0 else -0.4)))
					rad.append(Vector2(q[1], 0.011))
				FK.sweep(iron, pts, rad, Color(0.27, 0.19, 0.15), 8, d, a.cross(Vector3.BACK))
			FK.chunk(iron, Vector3(0, 4.25, (BF + 0.055) * sgn), Vector3(0.1, 0.1, 0.04), 0.008, Color(0.25, 0.18, 0.15), Basis(Vector3.BACK, 0.3), 0.6)
		# what grows at its feet, and on B up its side
		for sgn: float in [1.0, -1.0]:
			for seg: Array in [[-BL, -AX - R], [-AX + R, AX - R], [AX + R, BL]]:
				var gx: float = float(seg[0]) + 0.1
				while gx < float(seg[1]):
					if rng.randf() < 0.75:
						_tuft(green, Vector3(gx, 0, (BF + 0.05) * sgn), rng.randf_range(0.14, 0.3), rng)
					gx += rng.randf_range(0.12, 0.34)
		for e: Array in [[-AX - 0.7, 0.75, 0.42], [-AX + 0.72, -0.7, 0.34], [AX + 0.72, 0.8, 0.4], [AX - 0.7, -0.85, 0.32]]:
			_fern(green, Vector3(e[0], 0, e[1]), e[2], rng, Vector3(-signf(float(e[0]) - signf(e[0]) * AX), 0, 0))
		if worn:
			_hex(bag, _boxed(Vector3(-AX + 0.15, 0.06, 0.25), Vector3(0.62, 0.0, 0.42), 0.5, 0.0), _boxed(Vector3(-AX + 0.15, 0.13, 0.25), Vector3(0.62, 0.0, 0.42), 0.5, 0.05), Vector2(0.015, 0.035), tint.call(1.0), next.call(), rng)
			for e: Array in [[4.3, 1.0, 14, 2.4], [-4.9, 1.0, 8, 1.4], [0.1, 1.0, 8, 1.3], [-4.2, -1.0, 14, 2.3], [4.8, -1.0, 8, 1.5]]:   # ivy, in curtains down from the parapet
				for q in int(e[2]):
					var f := (q + 0.5) / float(e[2]) * 2.0 - 1.0
					var gx: float = float(e[0]) + f * 0.8 + rng.randf_range(-0.1, 0.1)
					var l: float = float(e[3]) * (1.0 - 0.6 * f * f) * rng.randf_range(0.65, 1.15)
					if absf(absf(gx) - AX) < R1:
						l = minf(l, 0.7)
					_vine(green, Vector3(gx, float(deck.call(gx)) + 0.3 + 0.005 * (q % 3), (P1 + 0.05) * float(e[1])), Vector3(0, 0, e[1]), l + 0.12, rng, BW + 0.012 - P1 - 0.05, rng.randf_range(0.1, 0.26), (float(deck.call(gx + 0.15)) - float(deck.call(gx - 0.15))) / 0.3)
		, Transform3D(Basis(Vector3.UP, deg_to_rad(60.0 if worn else -60.0)), Vector3.ZERO), false)


static func _through(n: Vector3, p: Vector3) -> Plane:
	return Plane(n, n.dot(p))


# Four corners round `at`, s across, turned by `yaw`; tip: how much one side is higher.
static func _boxed(at: Vector3, s: Vector3, yaw: float, tip: float) -> Array:
	var b := Basis(Vector3.UP, yaw)
	var out := []
	for q: Array in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]]:
		out.append(at + b * Vector3(s.x * float(q[0]), tip * float(q[1]), s.z * float(q[1])))
	return out


# A strand of ivy hanging l long down a wall that faces `o`, from `at`; step: how far the wall steps out just under it;
# over: how far back over the wall's top it comes from; slope: how the wall's top climbs, to +x.
static func _vine(b: Bag, at: Vector3, o: Vector3, l: float, rng: RandomNumberGenerator, step := 0.0, over := 0.0, slope := 0.0) -> void:
	var side := Vector3.UP.cross(o)
	var w := l * rng.randf_range(0.24, 0.34)
	var tone := rng.randf_range(0.6, 0.92)
	var rows := []
	var sway := rng.randf_range(-0.12, 0.12)
	if over > 0.0:   # (lying on the coping, narrow where it starts)
		var c0 := Color(0.17 * tone, 0.33 * tone, 0.1, 1.0)
		var up := (Vector3.UP + o * 0.2).normalized()
		var r0 := at - o * over
		var s0 := (side + Vector3.UP * slope * side.x) * w * 0.22
		rows.append([[r0 + s0, up, c0, 0.2, 1.0, 0.0], [r0 + Vector3.UP * 0.012, up, c0, 0.5, 1.0, 0.0], [r0 - s0, up, c0, 0.8, 1.0, 0.0]])
	for i in 5:
		var f := i / 4.0
		var q := at + Vector3.DOWN * l * f + o * (0.015 + 0.035 * sin(f * 3.0) + step * minf(f * 4.0, 1.0)) + side * sway * l * f * f
		var cl := Color(0.17 * tone, 0.33 * tone, 0.1, 1.0 - 0.15 * f)
		var g := 1.0 - f if over == 0.0 else 0.88 * (1.0 - f)
		var lift := Vector3.UP * slope * side.x * w * 0.5 * maxf(1.0 - f * 1.5, 0.0)
		rows.append([[q + lift + side * w * 0.5, (o - side * 0.3 + Vector3.UP * 0.3).normalized(), cl, 0.0, g, f * 0.12], [q + o * 0.025, (o + Vector3.UP * 0.3).normalized(), cl, 0.5, g, f * 0.12], [q - lift - side * w * 0.5, (o + side * 0.3 + Vector3.UP * 0.3).normalized(), cl, 1.0, g, f * 0.12]])
	_sheet(b, rows, CARDS["ivy"], rng.randf())


# ---------------------------------------------------------------- the coconut palm

# trees.gd's palm (`_make_evergreen` asks here first): the same trunk line, fronds, body and coconut spots. UV2 on the
# leaves: how far they swing, their own beat. On the trunk UV2.y says what it is (0 bark, 1 leaf bases, 2 their fibre, 3 roots).
const PALM_TRUNK_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// UV: metres round and along; UV2.x: 0 just over a leaf scar .. 1 at the next one's lip; COLOR.a how open to the sky
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 lp;
varying vec3 ln;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float kind = floor(UV2.y + 0.5);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	vec3 c = COLOR.rgb;
	float g = texture(wood, vec2(UV.x / 0.42, UV.y / 1.1)).r;
	vec4 a = texture(rock, UV * vec2(0.9, 0.7));
	vec4 b = texture(rock, UV * vec2(3.1, 2.3) + 0.3);
	float near = 1.0 - smoothstep(0.002, 0.009, px);
	float height = 0.0;
	float rough = 0.92;
	if (kind < 0.5) {
		// grey corky bark: fine cracks running up it, from scar to scar, never across one
		float ring = floor(UV2.x * 0.0 + UV.y * 7.0);
		float x = UV.x * 26.0 + (vn(vec2(UV.x * 9.0, UV.y * 6.0)) - 0.5) * 2.2;
		float cell = h1(vec2(floor(x), ring));
		float crack = (1.0 - smoothstep(0.03, 0.17, abs(fract(x) - 0.5))) * step(0.42, cell) * smoothstep(0.02, 0.25, UV2.x) * smoothstep(1.0, 0.8, UV2.x);
		c *= 0.72 + 0.42 * a.r + 0.2 * (g - 0.5);
		c = mix(c, c * vec3(1.07, 1.0, 0.92), smoothstep(0.45, 0.7, vn(vec2(UV.x * 1.7, UV.y * 1.1 + 4.0))));
		c *= 1.0 - 0.5 * crack * mix(0.4, 1.0, near);
		// the scar's lip: paler and worn; what is under it in its own shade
		c = mix(c, c * 1.3 + 0.025, smoothstep(0.8, 0.98, UV2.x) * (0.5 + 0.5 * b.r));
		c *= mix(0.52, 1.0, smoothstep(0.0, 0.3, UV2.x));
		float li = smoothstep(0.56, 0.72, vn(UV * 5.0 + 20.0) * 0.7 + b.r * 0.35) * smoothstep(0.2, 0.5, UV2.x);
		c = mix(c, vec3(0.6, 0.62, 0.52) * (0.75 + 0.4 * b.r), li * 0.5);
		float low = smoothstep(1.1, 0.0, lp.y + (a.r - 0.5) * 0.9);
		c = mix(c, c * vec3(0.66, 0.75, 0.46), low * 0.7);
		height = a.r * 0.004 + g * 0.003 - crack * 0.006;
	} else if (kind < 1.5) {
		// a leaf's old base: long pale fibres, dry and split
		float f = vn(vec2(UV.x * 210.0, UV.y * 7.0)) * 0.6 + vn(vec2(UV.x * 90.0 + 5.0, UV.y * 3.0)) * 0.4;
		c *= 0.66 + 0.6 * mix(0.5, f, near);
		c = mix(c, c * vec3(0.55, 0.47, 0.4), smoothstep(0.55, 0.8, vn(UV * vec2(16.0, 5.0) + 9.0)) * 0.7);
		height = f * 0.002;
		rough = 0.78;
	} else if (kind < 2.5) {
		// the cloth palms wrap their young leaves in: coarse brown threads crossing, frayed through to dark
		vec2 q = vec2(UV.x + UV.y * 0.35, UV.y - UV.x * 0.35) * 95.0;
		q += (vec2(vn(UV * 22.0), vn(UV * 22.0 + 7.0)) - 0.5) * 3.5;
		float th = max(1.0 - abs(fract(q.x) - 0.5) * 2.4, (1.0 - abs(fract(q.y) - 0.5) * 2.4) * 0.85);
		th = mix(0.5, clamp(th, 0.0, 1.0), near);
		c *= 0.35 + 0.95 * th;
		c *= 0.75 + 0.5 * vn(UV * vec2(14.0, 9.0));
		height = th * 0.003;
		rough = 0.97;
	} else {
		c *= 0.6 + 0.4 * a.r + 0.4 * g;
		c = mix(c, c * vec3(0.72, 0.78, 0.5), smoothstep(0.12, 0.0, lp.y) * 0.6);
		height = g * 0.003;
	}
	c *= mix(0.3, 1.0, COLOR.a);
	// the height tilts the light: how it runs across the screen, turned back onto the face
	vec3 vp = VERTEX;
	vec3 r1 = cross(dFdy(vp), NORMAL);
	vec3 r2 = cross(NORMAL, dFdx(vp));
	float det = dot(dFdx(vp), r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * near);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
"""

const PALM_LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// UV: across the leaflet 0..1, along it 0..1 (across + 2: a frond's rib, along it 0..1). COLOR.a: how dry it is; UV2: swing, beat
varying vec3 lp;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float beat = floor(UV2.y);          // the frond's own
	float leafy = fract(UV2.y);         // the leaflet's own
	float s = sin(TIME * 0.9 + w.x * 0.7 + w.z * 0.5 + beat * 1.7) * 0.6 + sin(TIME * 2.1 + w.x * 1.9 + beat * 2.9) * 0.25;
	float f = sin(TIME * 4.3 + leafy * 40.0 + beat) * 0.12 * (UV.x < 1.5 ? UV.y : 0.0);
	VERTEX += vec3(s * 0.07, s * 0.05 + f * 0.3, s * 0.05 + f * 0.2) * UV2.x;
	lp = VERTEX;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float dry = COLOR.a;
	float rough = 0.5;
	float spec = 0.42;
	float thin = 1.0;
	vec3 N = FRONT_FACING ? NORMAL : -NORMAL;
	if (UV.x < 1.5) {
		float x = UV.x * 2.0 - 1.0;
		float px = fwidth(UV.x);
		float near = 1.0 - smoothstep(0.05, 0.3, px);
		// folded down the middle like a roof; a pale rib in the fold, fine veins beside it
		float rib = 1.0 - smoothstep(0.05, 0.05 + max(0.1, px * 2.0), abs(x));
		float vein = mix(0.5, 0.5 + 0.5 * sin(x * 19.0), 1.0 - smoothstep(0.02, 0.07, px));
		N = normalize(N + TANGENT * sign(x) * 0.42 * smoothstep(0.0, 0.3, abs(x)) * near);
		c *= 0.86 + 0.14 * vein * near + 0.16 * (x > 0.0 ? 1.0 : 0.0) * near;
		c = mix(c, c * vec3(1.35, 1.25, 0.95) + vec3(0.05, 0.06, 0.02), rib * 0.6 * near);
		// darker where it leaves the frond's rib, lighter toward the tip; the tip itself scorched and dry
		c *= 0.62 + 0.46 * smoothstep(0.0, 0.4, UV.y);
		float sear = smoothstep(0.9 - 0.45 * dry, 1.02, UV.y + (vn(lp.xz * 40.0) - 0.5) * 0.12 + abs(x) * 0.05);
		vec3 straw = vec3(0.62, 0.47, 0.24) * (0.75 + 0.35 * vein);
		c = mix(c, vec3(0.62, 0.6, 0.22), smoothstep(0.35, 0.0, abs(UV.y - 0.92 + 0.4 * dry)) * dry * 0.6);
		c = mix(c, straw, sear * 0.85);
		c = mix(c, vec3(0.6, 0.48, 0.3) * (0.6 + 0.5 * vein) * (0.7 + 0.5 * vn(lp.xy * 30.0)), smoothstep(0.85, 1.0, dry));
		rough = mix(0.46, 0.85, max(sear, smoothstep(0.7, 1.0, dry)));
	} else {
		// the rib: green and waxy out along the frond, straw at its foot
		thin = 0.0;
		float f = vn(vec2(UV.x * 60.0, UV.y * 60.0));
		c *= 0.8 + 0.3 * f;
		rough = 0.55;
	}
	if (!FRONT_FACING) { c = mix(c, c * vec3(1.05, 1.05, 1.0) + 0.02, 0.6); rough = 0.75; }   // (paler and duller underneath)
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = ALBEDO * vec3(0.75, 0.85, 0.4) * thin * 0.8;
	NORMAL = N;
}
"""


static func _palm_material(leaf: bool) -> ShaderMaterial:
	var key := "palm_leaf" if leaf else "palm_trunk"
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = PALM_LEAF_SHADER if leaf else PALM_TRUNK_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		if not leaf:
			m.set_shader_parameter("rock", _tex("rock"))
			m.set_shader_parameter("wood", load(Timber.DEAD_TEX))
		_mats[key] = m
	return _mats[key]


# One corner of the palm: place, normal, colour, UV, UV2, tangent.
static func _pv(b: Bag, p: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2, tan := Vector3.RIGHT) -> void:
	b.v.append(p)
	b.n.append(n)
	b.t.append_array([tan.x, tan.y, tan.z, 1.0])
	b.c.append(c)
	b.uv.append(uv)
	b.uv2.append(uv2)


# Rows of corners [place, normal, colour, UV, UV2, tangent] joined into a skin, wound the way its normals face.
static func _skin(b: Bag, rows: Array) -> void:
	for i in rows.size() - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		for j in r0.size() - 1:
			var q := [r0[j], r0[j + 1], r1[j + 1], r0[j], r1[j + 1], r1[j]]
			for t in [0, 3]:
				var x: Array = q[t]
				var y: Array = q[t + 1]
				var z: Array = q[t + 2]
				if (x[0] as Vector3).is_equal_approx(y[0]) or (y[0] as Vector3).is_equal_approx(z[0]) or (x[0] as Vector3).is_equal_approx(z[0]):
					continue
				if ((y[0] as Vector3) - x[0]).cross((z[0] as Vector3) - x[0]).dot((x[1] as Vector3) + y[1] + z[1]) > 0.0:
					var s := y
					y = z
					z = s
				for e: Array in [x, y, z]:
					_pv(b, e[0], e[1], e[2], e[3], e[4], e[5])


# A tube, oval across if you like (`flat`: how thick against how wide, its flat side toward `up`). radii: half its width.
# mark(f, a) gives [colour, UV2] at f along and a round.
static func _pipe(b: Bag, pts: Array, radii: Array, up: Vector3, flat: float, sides: int, uvx: float, mark: Callable) -> void:
	var rows := []
	var run := 0.0
	var m := pts.size()
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := t.cross(up).normalized()
		var u := side.cross(t)
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var mk: Array = mark.call(float(i) / (m - 1), a)
			var r: float = radii[i]
			row.append([(pts[i] as Vector3) + (side * cos(a) + u * sin(a) * flat) * r, (side * cos(a) * flat + u * sin(a)).normalized(), mk[0], Vector2(uvx + (a * 0.12 if uvx == 0.0 else float(j) / sides), run), mk[1], side])
		rows.append(row)
	_skin(b, rows)


static func _palm(root: Node3D) -> void:
	var street: GDScript = load("res://scripts/finish_street.gd")
	var made: Array = RM._cached("fl_palm", func() -> Array:
		var bark := Bag.new()
		var leaf := Bag.new()
		_palm_trunk(bark)
		_palm_crown(bark, leaf)
		# (its coconuts are the prop's own, so Creative shows what a game hangs there)
		var tmp := Node3D.new()
		street.coconut(tmp)
		var st := SurfaceTool.new()
		for at: Vector3 in load("res://scripts/trees.gd").coconut_spots():
			for c in tmp.get_children():
				st.append_from((c as MeshInstance3D).mesh, 0, Transform3D(Basis(), at - Vector3(0, 0.11, 0)))
		tmp.free()
		return [bark.mesh(), leaf.mesh(), st.commit()])
	var mats := [_palm_material(false), _palm_material(true), street.material("s_stalk")]
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.name = ["Trunk", "Green", "Coconuts"][k]
		mi.mesh = made[k]
		mi.material_override = mats[k]
		root.add_child(mi)


# Where the trunk's middle is, t of the way up (the old palm's own line).
static func _palm_at(t: float) -> Vector3:
	return Vector3(1.05 * pow(t, 1.6), 5.3 * t, 0.06 * sin(t * 4.0))


static func _palm_trunk(b: Bag) -> void:
	const SIDES := 16
	const RINGS := 38
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var bark := Color(0.5, 0.45, 0.385)
	var ts := []
	for k in RINGS + 1:
		ts.append(pow(float(k) / RINGS, 0.92))
	var tilt0 := [0.0, 0.0]
	for k in RINGS:
		var lo := []
		var hi := []
		var top := []
		var t0: float = ts[k]
		var t1: float = ts[k + 1]
		var tone := rng.randf_range(0.9, 1.08)
		var tilt := [rng.randf() * TAU, rng.randf_range(0.004, 0.016)]
		var nick := rng.randf() * TAU   # where the leaf's stalk was: its scar dips and is chipped there
		for j in SIDES + 1:
			var a := TAU * (j % SIDES) / SIDES
			var d := Vector3(cos(a), 0, sin(a))
			var bump := 1.0 + 0.022 * sin(a * 3.0 + k * 0.4) + 0.016 * sin(a * 5.0 + k * 1.9)
			var near := maxf(0.0, cos(a - nick))
			var r0 := (lerpf(0.26, 0.15, t0) + 0.14 * pow(1.0 - t0, 5.0)) * bump
			var r1 := (lerpf(0.26, 0.15, t1) + 0.14 * pow(1.0 - t1, 5.0)) * bump
			var y0: float = float(tilt0[1]) * sin(a + float(tilt0[0]))
			var y1: float = float(tilt[1]) * sin(a + float(tilt[0])) - 0.012 * pow(near, 6.0)
			var lip := r1 * (1.115 - 0.05 * pow(near, 8.0) * rng.randf_range(0.6, 1.4) + 0.02 * sin(a * 7.0 + k * 2.7))
			var u := TAU * j / SIDES * 0.2
			var c := Color(bark.r * tone, bark.g * tone, bark.b * tone, 1.0)
			var n := (d + Vector3.DOWN * 0.12).normalized()
			lo.append([_palm_at(t0) + d * r0 * 0.985 + Vector3(0, y0 + (0.012 if k > 0 else 0.0), 0), n, c, Vector2(u, t0 * 5.4), Vector2(0.0, 0.0), Vector3.RIGHT])
			hi.append([_palm_at(t1) + d * lip + Vector3(0, y1, 0), n, c, Vector2(u, t1 * 5.4), Vector2(1.0, 0.0), Vector3.RIGHT])
			top.append([_palm_at(t1) + d * r1 * 0.985 + Vector3(0, y1 + 0.012, 0), (Vector3.UP + d * 0.7).normalized(), Color(c.r, c.g, c.b, 0.8), Vector2(u, t1 * 5.4 + 0.03), Vector2(0.6, 0.0), Vector3.RIGHT])
		tilt0 = tilt
		_skin(b, [lo, hi])
		var lip_row := []
		for e: Array in hi:
			lip_row.append([e[0], (Vector3.UP + (e[1] as Vector3) * 0.9).normalized(), e[2], e[3], Vector2(0.95, 0.0), Vector3.RIGHT])
		_skin(b, [lip_row, top])
	# the foot: a skirt of finger-thick roots going into the ground all round it
	for i in 34:
		var a := TAU * (i + rng.randf_range(-0.35, 0.35)) / 34.0
		var d := Vector3(cos(a), 0, sin(a))
		var h := rng.randf_range(0.07, 0.24)
		var out := rng.randf_range(0.1, 0.2)
		var r := rng.randf_range(0.016, 0.028)
		var tone := rng.randf_range(0.75, 1.05)
		var c := Color(0.42 * tone, 0.34 * tone, 0.26 * tone, 1.0)
		var bend := Vector3(-d.z, 0, d.x) * rng.randf_range(-0.05, 0.05)
		_pipe(b, [d * 0.36 + Vector3(0, h, 0), d * (0.41 + out * 0.45) + Vector3(0, h * 0.62, 0) + bend * 0.4, d * (0.41 + out) + bend], [r, r, r * 1.1], d, 1.0, 5, 0.0,
				func(f: float, _a: float) -> Array: return [Color(c.r, c.g, c.b, lerpf(0.9, 0.55, f)), Vector2(0.5, 3.0)])


static func _palm_crown(bark: Bag, leaf: Bag) -> void:
	var crown := _palm_at(1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var fronds := []   # [turn, length, rise, colour, how dry, leaflets a side, how far they hang]
	for f in 13:   # (the old palm's own thirteen, the same draws: they reach as far and hang as low)
		var a := TAU * f / 13.0 + rng.randf_range(-0.12, 0.12)
		var l := rng.randf_range(2.8, 3.3)
		var rise := rng.randf_range(0.75, 1.25) if f % 3 == 0 else rng.randf_range(0.2, 0.6)
		var col := Color(0.2, 0.47, 0.14).lerp(Color(0.34, 0.58, 0.18), rng.randf())
		fronds.append([a, l, rise, col, lerpf(0.55, 0.12, smoothstep(0.2, 1.0, rise)), 33, lerpf(1.25, 0.8, smoothstep(0.2, 1.2, rise))])
	var own := RandomNumberGenerator.new()
	own.seed = 4711
	for f in 5:   # the young ones, standing up in the middle
		fronds.append([TAU * f / 5.0 + own.randf_range(-0.2, 0.2) + 0.3, own.randf_range(1.7, 2.3), own.randf_range(1.7, 2.4), Color(0.36, 0.6, 0.2).lerp(Color(0.44, 0.66, 0.24), own.randf()), 0.05, 24, 0.45])
	for f in 2:   # two dead ones, hanging by the trunk between the coconuts
		fronds.append([0.4 + PI * 0.25 + PI * f + 0.1, 2.0 - 0.3 * f, -9.0, Color(0.52, 0.4, 0.23), 1.0, 17, 1.7])
	for k in fronds.size():
		_frond(bark, leaf, crown, fronds[k], k, own)
	# the spear: the next leaf, still folded shut
	_pipe(leaf, [crown + Vector3(0, 0.1, 0), crown + Vector3(0.02, 0.6, 0.01), crown + Vector3(0.05, 1.15, 0.0), crown + Vector3(0.09, 1.55, -0.02)], [0.035, 0.03, 0.02, 0.003], Vector3.RIGHT, 1.0, 6, 2.0,
			func(f: float, _a: float) -> Array: return [Color(0.55, 0.68, 0.28, 0.0), Vector2(f * f * 0.5, 40.0)])
	# old leaf bases, cut or fallen away, standing round the top of the trunk
	for i in 11:
		var a := i * 2.39996 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var y := -0.62 + 0.045 * i
		var l := own.randf_range(0.16, 0.26)
		var at := crown + Vector3(-0.045 * (0.5 - y), y, 0) + d * 0.135
		var c := Color(0.5, 0.37, 0.22).lerp(Color(0.62, 0.5, 0.32), own.randf())
		var steep := own.randf_range(0.3, 0.5)
		_pipe(bark, [at, at + Vector3(0, l * 0.5, 0) + d * l * 0.12, at + Vector3(0, l, 0) + d * l * steep, at + Vector3(0, l * 1.01, 0) + d * (l * steep - 0.012)], [0.085, 0.062, 0.04, 0.002], d, 0.42, 7, 0.0,
				func(f: float, _a: float) -> Array: return [Color(c.r, c.g, c.b, lerpf(0.5, 1.0, minf(f * 1.6, 1.0))), Vector2(0.5, 1.0)])
	# the heart: the brown cloth the leaves come up through, in ragged wraps
	for w in 3:
		var rows := []
		var y0 := -0.3 + 0.16 * w
		for i in 4:
			var f := i / 3.0
			var row := []
			for j in 15:
				var a := TAU * (j % 14) / 14.0
				var d := Vector3(cos(a), 0, sin(a))
				var r := lerpf(0.165, 0.235 - 0.045 * w, f) * (1.0 + 0.05 * sin(a * 4.0 + w * 2.0))
				var ragged := (0.045 * sin(a * 5.0 + w) + 0.035 * sin(a * 11.0 + w * 3.0)) * f
				row.append([crown + d * r + Vector3(0, y0 + 0.24 * f + ragged, 0), (d + Vector3.DOWN * 0.2).normalized(), Color(0.44, 0.3, 0.17, lerpf(0.55, 1.0, f)), Vector2(TAU * j / 14.0 * 0.2, f * 0.24 + w), Vector2(0.5, 2.0), Vector3.RIGHT])
			rows.append(row)
		_skin(bark, rows)
	var cap := []
	for i in 4:   # (closed over on top, under the leaves' feet)
		var row := []
		for j in 13:
			var a := TAU * (j % 12) / 12.0
			var f := i / 3.0
			var d := Vector3(cos(a), 0, sin(a))
			row.append([crown + d * 0.17 * cos(f * PI * 0.5) + Vector3(0, 0.12 + 0.16 * sin(f * PI * 0.5), 0), (d * cos(f * PI * 0.5) + Vector3.UP * (0.2 + sin(f * PI * 0.5))).normalized(), Color(0.42, 0.3, 0.17, 0.7), Vector2(TAU * j / 12.0 * 0.17, f * 0.25), Vector2(0.5, 2.0), Vector3.RIGHT])
		cap.append(row)
	_skin(bark, cap)
	# the stalk each coconut hangs by, and a few that have dropped theirs
	for i in 8:
		var nut: bool = i < 4
		var a := TAU * i / 4.0 + 0.4 if nut else 0.4 + PI * 0.25 + PI * 0.5 * i + 0.25
		var d := Vector3(cos(a), 0, sin(a))
		var y := (-0.44 - 0.1 * (i % 2) + 0.1) if nut else own.randf_range(-0.42, -0.3)
		var r := 0.3 if nut else own.randf_range(0.3, 0.38)
		var pts := [crown + d * 0.13 + Vector3(0, -0.02, 0), crown + d * 0.25 + Vector3(0, 0.03, 0), crown + d * (r + 0.005) + Vector3(0, y * 0.45, 0), crown + d * r + Vector3(0, y, 0)]
		_pipe(leaf, pts, [0.022, 0.017, 0.013, 0.016 if nut else 0.009], d, 1.0, 5, 2.0, func(f: float, _a: float) -> Array: return [Color(0.66, 0.56, 0.24).lerp(Color(0.5, 0.42, 0.22), f), Vector2(0, 41.0)])
		if not nut:   # bare twigs of it, with the scars of small nuts
			for q in 4:
				var tw := d.rotated(Vector3.UP, (q - 1.5) * 0.55)
				var from: Vector3 = (pts[2] as Vector3).lerp(pts[3], q / 4.0)
				_pipe(leaf, [from, from + tw * 0.07 + Vector3(0, -0.03, 0), from + tw * 0.11 + Vector3(0, -0.12, 0)], [0.007, 0.006, 0.004], tw, 1.0, 4, 2.0, func(_f: float, _a: float) -> Array: return [Color(0.6, 0.5, 0.24), Vector2(0, 41.0)])


# One frond: a rib that is broad where it clasps the trunk, and leaflets down both sides, each its own bent blade.
static func _frond(bark: Bag, leaf: Bag, crown: Vector3, fr: Array, k: int, rng: RandomNumberGenerator) -> void:
	var out := Vector3(cos(float(fr[0])), 0, sin(float(fr[0])))
	var side := out.cross(Vector3.UP)
	var l: float = fr[1]
	var rise: float = fr[2]
	var dead := rise < -5.0
	var young := k >= 13 and not dead
	var bend := rng.randf_range(-0.1, 0.1)
	var at := func(t: float) -> Vector3:
		if dead:   # over the edge and straight down
			var o := 0.16 + 0.34 * sin(minf(t * 4.0, 1.0) * PI * 0.5) - 0.1 * t
			return crown + out * o + side * bend * t * t * l + Vector3.UP * (0.02 + 0.1 * sin(minf(t * 5.0, 1.0) * PI) - l * maxf(t - 0.06, 0.0))
		return crown + Vector3.UP * 0.12 + out * l * t * (1.0 - 0.15 * t) + side * bend * t * t * l + Vector3.UP * l * (rise * t - (rise + 0.38) * t * t)
	var segs := 9
	var pts := []
	var radii := []
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(at.call(t))
		radii.append(lerpf(0.032, 0.005, t) + 0.055 * pow(1.0 - t, 9.0) * (0.45 if young else 1.0))
	var col: Color = fr[3]
	var dry: float = fr[4]
	var rib := Color(0.5, 0.6, 0.26).lerp(Color(0.6, 0.52, 0.27), dry) if not dead else Color(0.5, 0.37, 0.22)
	_pipe(leaf, pts, radii, Vector3.UP if not dead else out, 0.6, 5, 2.0, func(f: float, _a: float) -> Array:
		return [Color(0.6, 0.48, 0.27).lerp(rib, smoothstep(0.03, 0.2, f)) * lerpf(0.6, 1.0, smoothstep(0.0, 0.12, f)), Vector2(f * f, float(k))])
	var n: int = fr[5]
	for i in n:
		var t0 := lerpf(0.17 if not young else 0.12, 0.985, pow((i + 0.5) / n, 0.93))
		for sd: float in [-1.0, 1.0]:
			var t := t0 + rng.randf_range(-0.3, 0.3) / n * 0.8
			if rng.randf() < (0.3 if dead else 0.035):
				continue   # (torn off)
			var p: Vector3 = at.call(t)
			var along := ((at.call(t + 0.02) as Vector3) - (at.call(t - 0.02) as Vector3)).normalized()
			var s := (side - along * side.dot(along)).normalized()
			var u := s.cross(along)
			var f := (t - 0.12) / 0.88
			# longest a third of the way out, sweeping forward more and more toward the tip
			var ln := 0.76 * pow(sin(PI * clampf(f * 0.86 + 0.1, 0.0, 1.0)), 0.7) * rng.randf_range(0.86, 1.08) * (l / 3.05)
			var sweep := lerpf(0.5, 1.12, f) + rng.randf_range(-0.09, 0.09)
			var d := (s * sd * cos(sweep) + along * sin(sweep) + u * (0.34 - 0.2 * f)).normalized()
			var hang: float = float(fr[6]) * rng.randf_range(0.75, 1.25)
			var d1 := (d + Vector3.DOWN * 0.42 * hang).normalized()
			var d2 := (d1 + Vector3.DOWN * 0.75 * hang).normalized()
			var face := (u + along * -0.25 + s * sd * rng.randf_range(-0.1, 0.3)).normalized()
			var hw := lerpf(0.042, 0.027, f) * rng.randf_range(0.85, 1.1) * (0.7 if dead else 1.0)
			var tone := rng.randf_range(0.84, 1.14)
			var dr := 1.0 if dead else clampf(dry * rng.randf_range(0.6, 1.4) + 0.25 * maxf(f - 0.75, 0.0), 0.0, 0.8)
			var c := Color(col.r * tone * (1.0 + 0.3 * dr), col.g * tone, col.b * tone, dr)
			var sw := t * t * 1.0
			var beat := float(k) + rng.randf() * 0.95
			var rows := []
			var q := p
			for e: Array in [[0.0, 0.3, d, 0.0], [0.3, 1.0, d, 0.3], [0.68, 0.72, d1, 0.38], [1.0, 0.0, d2, 0.32]]:
				q += (e[2] as Vector3) * ln * float(e[3])
				var dd: Vector3 = e[2]
				var w := dd.cross(face).normalized()
				var nn := w.cross(dd).normalized()
				if nn.dot(face) < 0.0:
					nn = -nn
				var uv2 := Vector2(sw + 0.35 * float(e[0]) * (0.4 + t), beat)
				if float(e[1]) == 0.0:
					rows.append([[q, nn, c, Vector2(0.5, 1.0), uv2, w], [q, nn, c, Vector2(0.5, 1.0), uv2, w]])
				else:
					rows.append([[q - w * hw * float(e[1]), nn, c, Vector2(0.0, e[0]), uv2, w], [q + w * hw * float(e[1]), nn, c, Vector2(1.0, e[0]), uv2, w]])
			_skin(leaf, rows)


# ---------------------------------------------------------------- the pustule puffballs

# evil_flora.gd's puffballs (its `make` asks here first): every globe, wart, bud and split where it was and as big. The skin
# is cracked into scales, the split is a real torn mouth over the smoldering spores, the warts are boils grown out of the skin.
const PUFF_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// COLOR.rgb the skin's colour, alpha how open to the sky. UV: x what it is (0 skin, 1 a boil, 2 the spores, 3 torn flesh),
// y: skin 0 at the foot .. 1 at the mouth; a boil 0 at its rim .. 1 its head; torn flesh 0 outside .. 1 inside
uniform vec3 fire = vec3(1.0, 0.22, 0.03);
uniform vec3 fire2 = vec3(1.0, 0.55, 0.1);
varying vec3 lp;
varying vec3 ln;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 h33(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// scales: x how far from the nearest crack, y which scale
vec2 scales(vec3 p) {
	vec3 b = floor(p - 0.5);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 c = b + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
		float d = length(c + 0.2 + 0.6 * h33(c) - p);
		if (d < d1) { d2 = d1; d1 = d; id = h3(c + 3.0); } else if (d < d2) { d2 = d; }
	}
	return vec2(d2 - d1, id);
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float kind = floor(UV.x + 0.5);
	vec3 c = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float px = length(fwidth(lp));
	float near = 1.0 - smoothstep(0.0012, 0.005, px);
	float height = 0.0;
	float rough = 0.94;
	float spec = 0.1;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.2);
	float mott = vn(lp * 28.0) * 0.6 + vn(lp * 70.0) * 0.4;
	float fib = vn(lp * vec3(420.0, 160.0, 420.0));
	if (kind < 1.5 || kind > 2.5) {
		// scales the size of a thumbnail round the mouth, breaking up to grains toward the foot (a boil's foot and the
		// outside of a torn lip are the same skin)
		float y = kind < 0.5 ? UV.y : (kind < 1.5 ? 0.6 : 0.9);
		vec3 wp = lp + (vec3(vn(lp * 60.0), vn(lp * 60.0 + 9.0), vn(lp * 60.0 + 21.0)) - 0.5) * 0.014;
		vec2 big = scales(wp * 56.0);
		vec2 small = scales(wp * 125.0 + 5.0);
		float up = smoothstep(0.35, 0.8, y + (mott - 0.5) * 0.5);
		float open = mix(small.x, big.x, up);
		float crack = 1.0 - smoothstep(0.015, 0.1, open);
		float plate = mix(small.y, big.y, up);
		c *= 0.62 + 0.62 * mott;
		c *= mix(1.0, 0.86 + 0.28 * plate, near);
		c = mix(c, c * vec3(1.3, 1.08, 1.12), smoothstep(0.5, 0.75, vn(lp * 17.0 + 4.0)) * 0.6);
		c = mix(c, c * vec3(0.62, 0.6, 0.72), smoothstep(0.52, 0.3, vn(lp * 13.0 + 40.0)) * 0.7);
		// a little raw flesh in the cracks; only right by the mouth does the fire show through them
		c = mix(c, vec3(0.4, 0.21, 0.31) * (0.5 + 0.5 * mott), crack * mix(0.15, 0.5, near) * (0.25 + 0.75 * up));
		if (kind < 0.5) { emit = mix(fire, fire2, 0.2) * crack * smoothstep(0.88, 1.0, y + (vn(lp * 40.0 + 13.0) - 0.5) * 0.16) * 0.55; }
		height = smoothstep(0.0, 0.22, open) * mix(0.0005, 0.0013, up) + fib * 0.0005;
		// a short pale down over it all, that catches the light edge-on
		c *= 0.8 + 0.36 * fib * near + 0.14 * (1.0 - near);
		c = mix(c, c * 1.5 + vec3(0.075, 0.05, 0.075), edge * (0.5 + 0.35 * fib));
		if (kind < 0.5) { c *= mix(0.5, 1.0, smoothstep(0.0, 0.25, UV.y)); }
	}
	if (kind > 0.5 && kind < 1.5) {
		// a boil: sore round its foot, drawn tight on top, a small dull head on it
		float y = UV.y + (mott - 0.5) * 0.16;
		float tight = smoothstep(0.35, 0.8, y);
		c = mix(c, vec3(0.42, 0.13, 0.22) * (0.7 + 0.5 * mott), smoothstep(0.1, 0.5, y) * 0.75);
		c = mix(c, vec3(0.58, 0.33, 0.37) * (0.8 + 0.3 * mott), tight * 0.85);
		c = mix(c, vec3(0.74, 0.62, 0.42) * (0.85 + 0.25 * mott), smoothstep(0.86, 0.98, y));
		height *= 1.0 - tight;
		rough = mix(0.94, 0.55, tight);
		spec = mix(0.1, 0.32, tight);
	} else if (kind > 1.5 && kind < 2.5) {
		// spores: a heaped mass of grains, black crust between coals, breathing slowly
		vec2 g = scales(lp * 150.0);
		vec2 lump = scales(lp * 58.0 + 2.0);
		float breath = 0.85 + 0.15 * sin(TIME * 1.1 + lp.x * 9.0 + lp.z * 7.0);
		float heat = clamp(0.25 + 0.85 * vn(lp * 46.0 + vec3(0.0, TIME * 0.06, 0.0)) + 0.35 * (g.y - 0.5), 0.0, 1.0) * UV.y;
		float seam = 1.0 - smoothstep(0.02, 0.22, lump.x);
		c = vec3(0.1, 0.045, 0.03) * (0.6 + 0.8 * g.y);
		emit = mix(fire, fire2, clamp(heat * 1.2 - 0.25 + 0.4 * seam, 0.0, 1.0)) * (0.3 + 1.05 * heat + 0.35 * seam) * breath * (0.55 + 0.45 * smoothstep(0.0, 0.35, g.x));
		height = smoothstep(0.0, 0.4, g.x) * 0.0014 + smoothstep(0.0, 0.5, lump.x) * 0.002;
	} else if (kind > 2.5) {
		// the torn edge: its own skin outside, pale flesh within, scorched where it meets the fire
		float y = UV.y + (mott - 0.5) * 0.3;
		float pull = vn(vec3(lp.x * 300.0, lp.y * 60.0, lp.z * 300.0));   // (fibres torn apart, running up and down)
		c = mix(c, vec3(0.52, 0.27, 0.35) * (0.55 + 0.45 * mott + 0.25 * pull), smoothstep(0.3, 0.5, y));
		c = mix(c, vec3(0.13, 0.05, 0.05), smoothstep(0.62, 0.95, y) * 0.85);
		emit = fire * smoothstep(0.7, 1.0, UV.y) * 0.35;
		height = mix(height, pull * 0.0012, smoothstep(0.3, 0.5, y));
	}
	c *= mix(0.35, 1.0, COLOR.a);
	vec3 r1 = cross(dFdy(VERTEX), NORMAL);
	vec3 r2 = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(height) * r1 + dFdy(height) * r2) * near);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(1.6));
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""


static func _puffballs(root: Node3D) -> void:
	var made: Array = RM._cached("fl_puffballs", func() -> Array:
		var b := Bag.new()
		_puffs(b)
		return [b.mesh()])
	if not _mats.has("puff"):
		var sh := Shader.new()
		sh.code = PUFF_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats["puff"] = m
	var mi := MeshInstance3D.new()
	mi.name = "Plant"
	mi.mesh = made[0]
	mi.material_override = _mats["puff"]
	root.add_child(mi)


static func _puffs(b: Bag) -> void:
	# (evil_flora.gd's own places, sizes and draws)
	var rng: RandomNumberGenerator = load("res://scripts/evil_flora.gd")._rng("evil_puffballs")
	var spots := [[Vector3(0.0, 0, 0.0), 0.13], [Vector3(0.15, 0, 0.08), 0.09], [Vector3(-0.13, 0, 0.1), 0.1], [Vector3(0.02, 0, -0.15), 0.08], [Vector3(-0.15, 0, -0.08), 0.06], [Vector3(0.16, 0, -0.1), 0.05]]
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var r: float = spots[i][1]
		var bas := Basis(Vector3.UP, i * 1.7)
		var mid := at + Vector3(0, r * 0.82, 0)
		var sides := clampi(int(r * 220.0), 16, 28)
		_puff(b, mid, r, bas, sides, i, true)
		_puff(b, at + Vector3(r * 0.95, r * 0.22, r * 0.2), r * 0.24, bas, 10, i + 10, false)
		for k in 9:
			var a := rng.randf() * TAU
			var y := rng.randf_range(0.1, 0.85)
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var wr := r * rng.randf_range(0.06, 0.11)
			var n := (d / Vector3(1.0, 0.86, 1.0)).normalized()
			_boil(b, mid + Vector3(d.x * r, d.y * r * 0.86, d.z * r) * 0.985, n, wr, 10 if r > 0.085 else 7, Color(0.2, 0.08, 0.2).lerp(Color(0.32, 0.14, 0.28), 0.5 + 0.35 * d.y))



# One globe. torn: with its mouth. Rows run from the middle of the mouth out over the lip and down to the ground.
static func _puff(b: Bag, mid: Vector3, r: float, bas: Basis, sides: int, seed: int, torn: bool) -> void:
	var low := Color(0.2, 0.08, 0.2)
	var high := Color(0.32, 0.14, 0.28)
	# the point toward polar angle th from the top, a round: the old globe, its three soft lobes too, pinched into pleats at its foot
	var on := func(th: float, a: float, k: float) -> Vector3:
		var t := 1.0 - th / PI
		var lump := 1.0 + 0.05 * sin(a * 3.0 + t * 5.0) * sin(th)
		var pleat := 1.0 - 0.035 * smoothstep(0.42, 0.15, t) * (0.5 + 0.5 * sin(a * 9.0 + seed)) * sin(th)
		return mid + bas * (Vector3(sin(th) * cos(a), cos(th) * 0.86, sin(th) * sin(a)) * r * lump * pleat * k)
	var mouth := func(a: float) -> float:   # how far the mouth reaches that way (polar angle), its edge torn
		var e := 1.0 / sqrt(pow(cos(a) / 0.44, 2.0) + pow(sin(a) / 0.25, 2.0))
		return e * (1.0 + 0.1 * sin(a * 7.0 + seed * 1.3) + 0.07 * sin(a * 13.0 + seed))
	# rows: [share of the mouth (or minus the polar angle past it), how far out from the skin, what it is, its y]
	var plan := []
	if torn:
		plan = [[0.0, -0.1, 2.0, 1.0], [0.5, -0.115, 2.0, 0.95], [0.94, -0.17, 2.0, 0.55], [0.94, -0.17, 3.0, 1.0], [0.98, 0.0, 3.0, 0.7], [1.08, 0.055, 3.0, 0.38], [1.3, 0.045, 3.0, 0.12], [1.42, 0.0, 3.0, 0.0], [1.42, 0.0, 0.0, 1.0]]
	else:
		plan = [[0.0, -0.05, 0.0, 0.95]]
	var down := int(sides * 0.55)
	var rows := []
	for e in plan.size() + down:
		var row := []
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			var m: float = mouth.call(a) if torn else 0.0
			var th: float
			var k := 1.0
			var what := 0.0
			var y := 0.0
			if e < plan.size():
				var pl: Array = plan[e]
				th = m * float(pl[0])
				k = 1.0 + float(pl[1]) * (1.0 + (0.55 * sin(a * 5.0 + seed) + 0.45 * sin(a * 11.0 + seed * 2.0) if float(pl[1]) > 0.0 else 0.0))
				what = pl[2]
				y = pl[3]
			else:
				var f := float(e - plan.size() + 1) / down
				th = lerpf(m * 1.42, PI * 0.96, pow(f, 0.94))
				y = clampf(1.0 - (th - m * 1.42) / 2.3, 0.0, 1.0)
			var p: Vector3 = on.call(th, a, k)
			var t := clampf(1.0 - th / PI, 0.0, 1.0)
			var c := low.lerp(high, t)
			c.a = smoothstep(-0.02, 0.5, t) if what != 2.0 else 1.0
			row.append([p, Vector3.UP, c, Vector2(what, y), Vector2.ZERO, Vector3.RIGHT])
		rows.append(row)
	# normals from the skin itself, round the seam; a change of substance keeps its own row
	for e in rows.size():
		for j in sides + 1:
			var row: Array = rows[e]
			var du := (row[(j + 1) % sides][0] as Vector3) - (row[(j - 1 + sides) % sides][0] as Vector3)
			var ea := maxi(e - 1, 0)
			var eb := mini(e + 1, rows.size() - 1)
			if (rows[ea][j][0] as Vector3).is_equal_approx(row[j][0]) and e > 1:
				ea = e - 2
			if (rows[eb][j][0] as Vector3).is_equal_approx(row[j][0]) and e + 2 < rows.size():
				eb = e + 2
			var dv := (rows[eb][j][0] as Vector3) - (rows[ea][j][0] as Vector3)
			var n := dv.cross(du)
			if e == 0 or n.length() < 1e-9:
				n = Vector3.UP
			n = n.normalized()
			if n.dot((row[j][0] as Vector3) - mid) < 0.0 and not (torn and e < 5):
				n = -n
			row[j][1] = n
	if torn:   # (the well of the mouth: its walls face in, its floor up)
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			var inw := bas * Vector3(-cos(a), 0.0, -sin(a))
			rows[1][j][1] = Vector3.UP
			rows[2][j][1] = (Vector3.UP + inw * 0.4).normalized()
			rows[3][j][1] = (inw + Vector3.UP * 0.4).normalized()
			rows[4][j][1] = (inw + Vector3.UP * 0.9).normalized()
	_skin(b, rows)


# A boil standing on the skin at p, wr across half its dome.
static func _boil(b: Bag, p: Vector3, n: Vector3, wr: float, sides: int, skin: Color) -> void:
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.FORWARD).normalized()
	var w := n.cross(u)
	var rows := []
	for e: Array in [[1.9, -0.2, 0.0, 0.97], [1.3, 0.12, 0.15, 0.85], [0.9, 0.55, 0.45, 0.5], [0.45, 0.9, 0.8, 0.78], [0.0, 1.02, 1.0, 1.0]]:
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := u * cos(a) + w * sin(a)
			row.append([p + (d * float(e[0]) + n * float(e[1])) * wr, (d * (1.0 - float(e[3])) + n * float(e[3])).normalized(), skin, Vector2(1.0, e[2]), Vector2.ZERO, Vector3.RIGHT])
		rows.append(row)
	_skin(b, rows)
