# The Master Crafter's materials (theo_angel.gd): MAIN paints the clothes, armor and gear, WING the wings, CAT the cat, HALO and
# HALO_GLOW his halo, CURRENT what runs round it and round the cat's. His head has its own (theo_angel_head.gd).
# The red light: a slow pulse running outward along every line (UV2.x: metres from his chest), brighter at the round nodes. One
# round of it takes PERIOD seconds, by the game's own clock (`clock` stays below 0; a tool making a looping picture sets it).
# Colours are written as seen and turned linear once at the end (L).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const PERIOD := 3.0

# How strong the current in the Circuit halo is: the one number to turn it up or down. 0 only the slow swell under it, 1 as made,
# 0.6 quiet, 1.4 a lot. His cat's small one runs at CAT_ENERGY of it.
const ENERGY := 1.0
const CAT_ENERGY := 0.6

const P_CLOTH := 0.0     # dark gray, the oilslick over it. COLOR.g the edge band: 0 none, 0.1 the collar's gold, 0.25 a thin line,
                         # 0.5 knotwork, 0.75 the front panel's figures. Its back faces are the lining
const P_METAL := 1.0     # engraved green metal. COLOR.g: 0 arcs, 0.5 lines along the edge only, 1 plain
const P_KNOT := 2.0      # a strip of pale knotwork
const P_LEATHER := 3.0   # COLOR.g: 0 brown, 0.5 dark, 1 light; .b 1: stitches along the edges
const P_GEM := 4.0
const P_GLOW := 5.0      # COLOR.r 1 a node, .b 1 a cut crystal; UV2.x how far along
const P_STONE := 6.0
const P_TROUSER := 7.0
const P_SKIN := 8.0      # COLOR.g: 0 a hand in its fingerless glove, 1 his neck
const P_STEEL := 9.0     # COLOR.g: 0 steel, 0.5 dark iron, 1 gold; .b 1 a ring of beads round it (UV.x round, UV2.x the radius)
const P_RED := 10.0      # the dark red shirt. COLOR.b 1: a collar with its darker edge
const P_BADGE := 11.0
const P_GLASS := 12.0    # COLOR.r how brightly it is lit
const P_BOOT := 13.0     # COLOR.g 1 the sole, .b 1 the shaft (its straps painted)


# two_sided: for cloth seen from both sides (the coat's skirts).
static func main(skin: String, two_sided := false) -> ShaderMaterial:
	return K.material("theo_angel" + ("_2" if two_sided else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "") + COMMON + (MAIN.replace("//BACK", "if (!FRONT_FACING) { discard; }") if two_sided else MAIN), {"skin_col": Color(skin)})   # (the red lines don't show through to the lining)


static func wing() -> ShaderMaterial:
	return K.material("theo_angel_wing", "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley;\n" + COMMON + WING)


static func cat(phase := 0.0) -> ShaderMaterial:
	return K.material("theo_angel_cat", "shader_type spatial;\nrender_mode diffuse_burley;\n" + COMMON + CURRENT + CAT, {"phase": phase, "energy": ENERGY * CAT_ENERGY})


# The halo's wires, stones and grains (theo_angel_halo.gd ring), and the soft light that goes round it with the waves. r, tilt: its own.
static func halo(r: float, tilt: float) -> ShaderMaterial:
	return K.material("theo_angel_halo", "shader_type spatial;\nrender_mode diffuse_burley;\n" + COMMON + CURRENT + HALO, {"ring_r": r, "ring_tilt": tilt, "energy": ENERGY})


static func halo_glow(r: float, tilt: float) -> ShaderMaterial:
	return K.material("theo_angel_halo_glow", "shader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled;\n" + COMMON + CURRENT + HALO_GLOW,
			{"ring_r": r, "ring_tilt": tilt, "energy": ENERGY})


# (fx_warmup.gd: drawn once before a round, so nobody's first sight of him makes them)
static func materials() -> Array:
	return [main("#ecd0bb"), main("#ecd0bb", true), wing(), cat(), halo(0.142, 0.3), halo_glow(0.142, 0.3)]


const COMMON := """
uniform float clock = -1.0;
varying vec3 rp;
varying float part;
varying vec4 vc;
const float PERIOD = 3.0;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
uint _vh(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float _vr(ivec3 c) { return float(_vh(uvec3(c + ivec3(4096))) & 16777215u) / 16777215.0; }
float vn(vec3 p) {
	ivec3 i = ivec3(floor(p)); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(_vr(i), _vr(i + ivec3(1, 0, 0)), f.x), mix(_vr(i + ivec3(0, 1, 0)), _vr(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(_vr(i + ivec3(0, 0, 1)), _vr(i + ivec3(1, 0, 1)), f.x), mix(_vr(i + ivec3(0, 1, 1)), _vr(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
// the pulse at s metres from his chest, t seconds in: a soft swell running outward, and a fine shimmer riding on it
float pulse(float s, float t) {
	float w = fract(s / 0.95 - t / PERIOD);
	float p = exp(-pow(abs((w - 0.5) * 6.2), 2.0));
	return clamp(p + 0.1 * sin(6.2832 * (t * 5.0 / PERIOD) + s * 60.0) * (0.35 + p), 0.0, 1.3);
}
vec3 redlight(float s, float node, float t) {
	float p = pulse(s, t);
	vec3 c = mix(vec3(1.0, 0.006, 0.006), vec3(1.0, 0.03, 0.018), clamp(p * 0.75 + node * 0.2, 0.0, 1.0));
	return c * (mix(0.42, 0.6, node) + p * mix(1.9, 2.9, node));
}
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos); vec3 dy = dFdy(pos);
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}
float line(float d, float w) { float fw = fwidth(d); return 1.0 - smoothstep(w - fw * 0.5, w + fw, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
"""

# The current in a ring of light (Dec 28): soft waves going round it along its two wires, each wire with its own, wide and slow ones
# and narrower ones that catch them up, each with a ripple or two in its wake; a slow swell of the whole ring under them. The wires
# swell where a wave is; a stone takes it in, lights up from inside, lifts and turns a little, and a small ripple runs out from it
# both ways along the wire. The loose grains drift round with it. One round of it all takes ROUND seconds (a whole number of them
# goes into the hour after which the game's TIME starts over). No spot brightens more often than about twice a second.
# The ring's points (theo_angel_halo.gd ring): UV2.x how far round (0..1), COLOR.r 0 a wire, 1 a stone, 0.3 a grain, COLOR.g which
# wire, UV: a stone's half size, a grain's own number.
const CURRENT := """
uniform float energy = 1.0;
const float ROUND = 9.0;
const float STONES = 8.0;

// A wave at spot u (all in turns round the ring), its crest at `at`, m of them evenly round, w wide: up softly, down slower, ripples behind
float wave(float u, float at, float m, float w) {
	float d = (fract((at - u) * m + 0.5) - 0.5) / m;
	float x = d / (d < 0.0 ? w * 0.9 : w * 1.25);
	return exp(-x * x) + step(0.0, d) * 0.34 * (0.5 - 0.5 * cos(d * TAU / 0.125)) * exp(-d / 0.16);
}
// a crest dwells at each of the n stones and hurries on to the next
float hop(float at, float n) { return at - 0.05 * sin(at * TAU * n) / n; }
// how much light is at u on wire k (0 or 1), t seconds in: about 0.15 at rest, 1 on a crest, 1.4 where two meet
float current(float u, float k, float t, float n) {
	float r = t / ROUND;
	float rest = 0.15 + 0.05 * sin(TAU * 2.0 * r) + 0.05 * sin(TAU * (u - r));
	float a = hop(k < 0.5 ? 2.0 * r : 1.5 * r + 0.31, n);
	float e = 0.85 * wave(u, a, 2.0, k < 0.5 ? 0.044 : 0.052);
	e += k < 0.5 ? 0.48 * wave(u, hop(3.0 * r + 0.2, n), 1.0, 0.042) : 0.34 * wave(u, r + 0.6, 1.0, 0.09);
	// (out of the stone the crest has just gone through, and the one it is coming to, both ways along the wire)
	float s = floor(u * n + 0.5) / n;
	float gone = (fract((a - s) * 2.0 + 0.5) - 0.5) / 2.0;
	float x = (abs(u - s) - max(gone, 0.0) * 0.6) / 0.017;
	e += 0.26 * exp(-x * x) * smoothstep(0.0, 0.04, gone) * exp(-gone / 0.06);
	e = rest + energy * e;
	return e * 1.3 / (1.0 + 0.3 * e);
}
// what a stone or a grain at u has of it: both wires, softer
float taken(float u, float t, float n) {
	float r = t / ROUND;
	float e = 0.7 * wave(u, 2.0 * r - 0.015, 2.0, 0.055) + 0.6 * wave(u, 1.5 * r + 0.295, 2.0, 0.062) + 0.25 * wave(u, 3.0 * r + 0.18, 1.0, 0.045);
	e = 0.15 + 0.05 * sin(TAU * 2.0 * r) + energy * e;
	return e * 1.3 / (1.0 + 0.3 * e);
}
// deep red, hot orange, pale gold (linear light)
vec3 heat(float e) {
	vec3 c = mix(vec3(0.42, 0.002, 0.004), vec3(1.25, 0.022, 0.008), smoothstep(0.0, 0.5, e));
	c = mix(c, vec3(2.0, 0.23, 0.008), smoothstep(0.45, 0.95, e));
	return mix(c, vec3(2.1, 0.98, 0.24), smoothstep(0.98, 1.38, e));
}
vec3 turn(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }
vec3 ring_out(float u, float tilt) { return vec3(sin(u * TAU), -sin(tilt) * cos(u * TAU), cos(tilt) * cos(u * TAU)); }

// Moves a point of the ring round c with the current; returns how much light it has (a wire works its own out again, pixel by pixel).
float ring_move(inout vec3 v, inout vec3 n, vec3 c, float r, float tilt, float count, vec3 col, vec2 uv, float u, float t) {
	vec3 up = vec3(0.0, cos(tilt), sin(tilt));
	vec3 o = ring_out(u, tilt);
	vec3 p = c + o * r;
	if (col.r < 0.15) {
		float e = current(u, col.g, t, count);
		v = p + (v - p) * (0.94 + 0.3 * e) + n * r * 0.017 * e;
		return e;
	}
	float e = taken(u, t, count);
	if (col.r > 0.6) {
		float a = 0.45 * (e - 0.2);
		v = p + turn(v - p, o, a) * (0.98 + 0.1 * e) + up * r * 0.055 * (e - 0.2);
		n = turn(n, o, a);
		return e;
	}
	float lap = t / ROUND * (uv.x > 0.7 ? 2.0 : 1.0) + 0.02 * sin(TAU * (2.0 * t / ROUND + uv.x));
	e = taken(fract(u + lap), t, count);
	v = c + turn(v - c, up, lap * TAU) + up * r * (0.05 * sin(TAU * (t / ROUND * 2.0 + uv.x * 3.0)) + 0.06 * e);
	n = turn(n, up, lap * TAU);
	return e;
}
vec3 ring_light(float e, float facing, vec3 col, float core) {
	// a wire is hottest along its middle, a stone in the middle of its faces: the light is inside
	float k = col.r < 0.15 ? mix(0.78, 1.08, smoothstep(0.3, 0.95, facing)) : (col.r > 0.6 ? mix(0.42, 1.04, core) : 0.9);
	return heat(e * k) * (col.r > 0.6 ? mix(0.5, 1.0, facing) * mix(0.6, 1.0, core) : 1.0);
}
"""

const HALO := """
uniform float ring_r;
uniform float ring_tilt;
varying float lit;
varying vec3 from;
varying vec2 ab;
void vertex() {
	rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR;
	float t = clock < 0.0 ? TIME : clock;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	from = (v - ring_out(UV2.x, ring_tilt) * ring_r) / max(UV.x, 0.0001);
	ab = vec2(UV2.x, COLOR.g);
	lit = ring_move(v, n, vec3(0.0), ring_r, ring_tilt, STONES, COLOR.rgb, UV, UV2.x, t);
	if (COLOR.r < 0.15) {
		// (from far off the wires stay about a pixel and a half wide, so the waves in them can be seen)
		float px = -(MODELVIEW_MATRIX * vec4(v, 1.0)).z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) / length(MODEL_MATRIX[0].xyz);
		v += n * clamp(0.75 * px - 0.0029, 0.0, 0.0045);
	}
	VERTEX = v;
	NORMAL = n;
}
void fragment() {
	float t = clock < 0.0 ? TIME : clock;
	vec3 n = normalize(NORMAL);
	float f = clamp(dot(n, VIEW), 0.0, 1.0);
	float e = vc.r < 0.15 ? current(ab.x, ab.y, t, STONES) : lit;
	ALBEDO = L(vec3(0.42, 0.02, 0.015));
	EMISSION = ring_light(e, f, vc.rgb, 1.0 - smoothstep(1.0, 1.5, length(from)));
	ROUGHNESS = 0.6;
	SPECULAR = 0.15;
}
"""

const HALO_GLOW := """
uniform float ring_r;
uniform float ring_tilt;
varying float lit;
void vertex() {
	float t = clock < 0.0 ? TIME : clock;
	float u = UV2.x;
	float e = max(current(u, 0.0, t, STONES), current(u, 1.0, t, STONES));
	vec3 p = ring_out(u, ring_tilt) * ring_r;
	VERTEX = p + (VERTEX - p) * (0.6 + 0.4 * min(e, 1.3));
	lit = e;
}
void fragment() {
	// (only its far side is drawn: the light stands behind the wires and stones and never veils them)
	float f = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float k = smoothstep(0.35, 1.2, lit);
	// (as much laid over as lit: light only added is lost against a bright sky, and is a black square on a Wardrobe card)
	ALBEDO = mix(vec3(1.25, 0.04, 0.006), vec3(1.7, 0.27, 0.012), k * f);
	ALPHA = clamp(k * pow(f, 2.6) * 0.62, 0.0, 1.0);
}
"""

const MAIN := """
uniform vec3 skin_col;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }

// the oilslick's colours in the order a thin film shows them: violet, blue, teal, green, gold, rose
vec3 slick(float x) {
	vec3 c = mix(vec3(0.42, 0.13, 0.85), vec3(0.1, 0.38, 0.92), smoothstep(0.18, 0.34, x));
	c = mix(c, vec3(0.0, 0.78, 0.76), smoothstep(0.32, 0.47, x));
	c = mix(c, vec3(0.22, 0.85, 0.32), smoothstep(0.47, 0.62, x));
	c = mix(c, vec3(1.0, 0.76, 0.18), smoothstep(0.62, 0.77, x));
	c = mix(c, vec3(0.92, 0.24, 0.62), smoothstep(0.8, 0.96, x));
	return c;
}

// plain interlace: three strands plaited. q.x across -1..1, q.y along (radians). x how much strand, y its shade
vec2 plait(vec2 q) {
	float best = -9.0; float m = 0.0; float sh = 0.0;
	for (int k = 0; k < 3; k++) {
		float f = q.y + float(k) * 2.0944;
		float x = 0.58 * sin(f);
		float z = sin(2.0 * f);
		float d = abs(q.x - x) / sqrt(1.0 + pow(abs(0.58 * cos(f) * 1.35), 2.0));
		float in_o = step(d, 0.3);
		if (in_o > 0.5 && z > best) { best = z; m = 1.0 - smoothstep(0.17, 0.23, d); sh = 0.72 + 0.28 * z; }
	}
	return vec2(m, sh);
}

// engraved figures, the same on both sides of the middle line: ringed eyes and long arcs sweeping past them. p metres, hw / len the plate
float arcline(vec2 p, vec2 c, float r) { return abs(length(p - c) - r); }
float figures(vec2 uv, float hw, float len) {
	vec2 p = vec2(abs(uv.x), uv.y);
	vec2 c1 = vec2(hw * 0.62, len * 0.36);
	float r = min(hw * 0.17, len * 0.13);
	float d = min(arcline(p, c1, r), arcline(p, c1, r * 0.56));
	d = min(d, length(p - c1) - r * 0.17);
	float keep = length(p - c1) - r * 1.35;
	vec2 c2 = vec2(hw * 0.05, len * 1.02);
	float sw = 9.0;
	for (int i = 0; i < 4; i++) { sw = min(sw, arcline(p, c2, hw * (0.62 + 0.1 * float(i)) + (i > 1 ? hw * 0.1 : 0.0))); }
	vec2 c3 = vec2(hw * 0.95, len * 0.02);
	for (int i = 0; i < 2; i++) { sw = min(sw, max(arcline(p, c3, hw * (0.62 + 0.09 * float(i))), p.y - len * 0.55)); }
	return keep > 0.0 ? min(d, sw) : d;
}
// part of a ring: only the side of it that faces `side`
float arc_part(vec2 p, vec2 c, float r, vec2 side, float cut) { vec2 q = p - c; return max(abs(length(q) - r), cut - dot(q, side)); }

float hexd(vec2 q) { q = abs(q); return max(q.x * 0.8660 + q.y * 0.5, q.x); }

void fragment() {
	float t = clock < 0.0 ? TIME : clock;
	vec3 c = vec3(0.2);
	float rough = 0.7;
	float spec = 0.4;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.12;
	vec3 n = normalize(NORMAL);
	float ao = 1.0;
	float dx = UV2.x - abs(UV.x);          // (plates: metres in from the side, the foot, the top)
	float dl = UV2.y - UV.y;
	float de = min(dx, min(dl, UV.y));
	if (part < 0.5) {
		// ------------------------------------------------ the dark gray cloth
		float lining = FRONT_FACING ? 0.0 : 1.0;
		float f1 = vn(rp * vec3(13.0, 3.2, 13.0) + 3.0);
		float f2 = vn(rp * vec3(31.0, 8.0, 31.0));
		float f3 = vn(vec3(rp.x * 9.0 + rp.y * 9.0, rp.y * 6.0 - rp.x * 5.0, rp.z * 12.0));
		n = bump(n, VERTEX, (f1 * 0.02 + f3 * 0.013 + f2 * 0.0045));
		float x = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
		vec3 g = vec3(0.17, 0.172, 0.192) * (0.78 + 0.3 * f1 + 0.14 * f2);
		g *= 0.94 + 0.1 * vn(rp * 420.0);
		// (the thin film: its colour by the angle it is seen at, and wandering over the cloth, so it shows a little from straight ahead too)
		float wander = vn(rp * vec3(7.0, 2.6, 7.0) + 9.0);
		float ph = 0.17 + x * 0.95 + 0.3 * (f1 - 0.5) + 0.9 * (wander - 0.45) * (1.0 - 0.75 * x);
		vec3 film = slick(ph);
		float k = mix(0.15 + 0.3 * smoothstep(0.42, 0.8, wander), 1.0, smoothstep(0.05, 0.62, x)) * (1.0 - 0.8 * lining);
		c = mix(g, film * 0.42 + g * 0.35, k * 0.66);
		emit += L(film) * k * 0.022;
		if (vc.g > 0.05 && vc.g < 0.15) { c = mix(c, g * vec3(0.55, 0.62, 0.85), 0.62); }   // (the collar: a dark navy, less of the sheen)
		rough = mix(0.66, 0.44, k);
		spec = mix(0.3, 0.48, k);
		metal = 0.12 * k;
		// (cloth, not foil: it does not flare up white where it is seen edge on)
		float edge = smoothstep(0.62, 0.95, x);
		c *= 1.0 - 0.4 * edge;
		rough = mix(rough, 0.8, edge);
		spec *= 1.0 - 0.75 * edge;
		metal *= 1.0 - edge;
		if (lining < 0.5) {
			// its pale borders
			float rimk = smoothstep(0.35, 0.8, vc.r);
			vec3 pale = vec3(0.6, 0.545, 0.51);
			vec3 trim = vec3(0.72, 0.665, 0.62);
			float bd = 0.0; float sh = 1.0;
			float ew = min(dx, dl);
			if (vc.g > 0.4 && vc.g < 0.6) {
				float in_b = step(0.012, ew) * step(ew, 0.046);
				float along = (dl < dx) ? UV.x : UV.y;
				vec2 pl = plait(vec2((ew - 0.029) / 0.0155, along * 128.0));
				bd = pl.x * in_b; sh = pl.y;
				bd = max(bd, line(ew - 0.05, 0.0014));
				c = mix(c, c * 0.5, in_b * (1.0 - bd) * 0.7);
			} else if (vc.g > 0.05 && vc.g < 0.15) {
				// the collar: a fine gold line inside its edge, a little scroll at each point
				vec2 q = vec2(UV.x + UV2.x, dl);          // (in from its front edge, up from its foot)
				bd = line(min(q.x, q.y) - 0.0125, 0.0011);
				// (three leaves fanned out of the corner, the same on both sides of its diagonal, two rings standing by them)
				vec2 d2 = vec2((q.x + q.y) * 0.7071 - 0.024, abs(q.x - q.y) * 0.7071);
				float sc = max(length(d2 - vec2(0.013, -0.0105)) - 0.0165, -d2.x);
				sc = abs(sc);
				vec2 d3 = vec2(d2.x * 0.809 + d2.y * 0.588, abs(-d2.x * 0.588 + d2.y * 0.809));
				sc = min(sc, max(abs(length(d3 - vec2(0.0165, -0.012)) - 0.0165), 0.0035 - d2.y));
				sc = min(sc, abs(length(d2 - vec2(0.0155, 0.0275)) - 0.0035));
				bd = max(bd, line(sc, 0.0013));
				pale = vec3(0.8, 0.61, 0.35); trim = vec3(0.72, 0.55, 0.33);
			} else if (vc.g > 0.15 && vc.g < 0.4) {
				bd = max(line(ew - 0.023, 0.0016), 0.0);
				// quarter rings in the corner by the hem
				vec2 cq = vec2(dx, dl);
				float cr = length(cq - vec2(0.03, 0.03));
				float cm = step(0.028, dx) * step(0.028, dl);
				bd = max(bd, cm * max(line(cr - 0.03, 0.0017), max(line(cr - 0.046, 0.0013), line(cr - 0.075, 0.0013))));
			} else if (vc.g > 0.6) {
				// the front panel: a double line round it, stepped chevrons and a diamond at its foot
				bd = line(de - 0.022, 0.0015);
				float y = dl; float ax = abs(UV.x);
				float ch = 9.0;
				ch = min(ch, max(abs(y - 0.175 + ax * 1.15), ax - 0.075) );
				ch = min(ch, max(abs(y - 0.148 + ax * 1.15), ax - 0.055) );
				ch = min(ch, abs((abs(y - 0.082) + ax * 1.25) - 0.044) * 0.7);
				ch = min(ch, abs((abs(y - 0.082) + ax * 1.25) - 0.024) * 0.7);
				ch = min(ch, max(abs(y - 0.235 + ax * 1.15), ax - 0.03));
				bd = max(bd, line(ch, 0.0015) * step(0.024, de));
				float jw = 1.0 - smoothstep(0.009, 0.0115, abs(y - 0.082) + ax * 1.25);
				emit += redlight(1.0, 1.0, t) * jw * 0.7;
			}
			c = mix(c, pale * sh, bd * 0.85);
			rough = mix(rough, 0.42, bd);
			vec3 rc = trim * mix(0.5, 1.0, vn(rp * 30.0));
			// (a gold V under the belt, over the panel's red lines)
			if (vc.g > 0.6) { float gv = line(UV.y - 0.178 + abs(UV.x) * 0.62, 0.0042) * step(0.012, dx); c = mix(c, vec3(0.86, 0.66, 0.36), gv); metal = mix(metal, 0.6, gv); }
			c = mix(c, rc, rimk);
			metal = mix(metal, 0.55, rimk);
			rough = mix(rough, 0.36, rimk);
			emit *= 1.0 - rimk;
			ao = 1.0 - 0.45 * smoothstep(0.02, 0.011, ew) * (1.0 - rimk) * step(0.1, vc.g);
		} else {
			c *= 0.62;
		}
		rim = 0.0;
	} else if (part < 1.5) {
		// ------------------------------------------------ the engraved green metal
		float rimk = smoothstep(0.3, 0.9, vc.r);
		float cut = 0.0;
		if (vc.g < 0.75) {
			cut = line(de - 0.0165, 0.0012);
			if (vc.g < 0.3) {
				cut = max(cut, line(figures(UV, UV2.x, UV2.y), 0.0012) * smoothstep(0.019, 0.022, de));
			} else {
				cut = max(cut, line(de - 0.0235, 0.0009));
			}
		}
		cut *= 1.0 - rimk;
		float wear = vn(rp * 26.0) * 0.6 + vn(rp * 90.0) * 0.4;
		n = bump(n, VERTEX, -cut * 0.0024 + wear * 0.0011);
		vec3 g = mix(vec3(0.165, 0.35, 0.185), vec3(0.37, 0.58, 0.31), smoothstep(0.25, 0.8, wear));
		g = mix(g, vec3(0.11, 0.225, 0.13), smoothstep(0.66, 0.3, vn(rp * 9.0 + 4.0)) * 0.7);
		g *= mix(1.0, 0.76, smoothstep(0.35, 1.0, UV.y / max(UV2.y, 0.001)) * (1.0 - rimk));
		c = mix(g, vec3(0.045, 0.13, 0.085), cut * 0.85);
		// a bright worn lip beside each cut, a pale rolled rim
		c = mix(c, vec3(0.64, 0.78, 0.52), rimk * (0.5 + 0.42 * wear));
		metal = 0.72;
		rough = mix(0.36, 0.27, rimk) + 0.12 * (1.0 - wear) + cut * 0.25;
		spec = 0.6;
		ao = 1.0 - 0.6 * (1.0 - rimk) * smoothstep(0.026, 0.011, de);
	} else if (part < 2.5) {
		float y = UV.y * 118.0;
		float hw = UV2.x;
		vec2 pl = plait(vec2(UV.x / (hw * 0.74), y));
		c = mix(vec3(0.15, 0.14, 0.16), vec3(0.7, 0.65, 0.62) * pl.y, pl.x);
		n = bump(n, VERTEX, pl.x * pl.y * 0.0022);
		float rimk = smoothstep(0.3, 0.9, vc.r);
		c = mix(c, vec3(0.6, 0.54, 0.5), rimk);
		metal = 0.35;
		rough = 0.45;
	} else if (part < 3.5) {
		// ------------------------------------------------ leather
		vec3 a = vc.g < 0.3 ? vec3(0.335, 0.19, 0.12) : (vc.g < 0.75 ? vec3(0.215, 0.13, 0.09) : vec3(0.43, 0.26, 0.155));
		float w = vn(rp * 34.0) * 0.5 + vn(rp * 110.0) * 0.5;
		float gr = vn(rp * 300.0);
		n = bump(n, VERTEX, w * 0.0016 + gr * 0.0005);
		c = a * (0.72 + 0.46 * w) * (0.94 + 0.1 * gr);
		float rimk = smoothstep(0.3, 0.9, vc.r);
		c = mix(c, a * 1.4 + 0.025, rimk * (0.3 + 0.35 * w));
		if (vc.b > 0.5) {
			float ew = min(dx, min(UV.y, dl));
			float al = (min(UV.y, dl) < dx) ? UV.x : UV.y;
			float st = line(ew - 0.0125, 0.0012) * smoothstep(0.3, 0.42, abs(fract(al * 85.0) - 0.5));
			c = mix(c, vec3(0.72, 0.55, 0.36), st * 0.8);
			ao = 1.0 - 0.4 * (1.0 - rimk) * smoothstep(0.014, 0.007, ew);
		}
		rough = 0.5 - 0.1 * w;
		spec = 0.45;
	} else if (part < 4.5) {
		vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		n = dot(fn, VIEW) < 0.0 ? -fn : fn;
		float f = clamp(dot(n, VIEW), 0.0, 1.0);
		c = mix(vec3(0.72, 0.35, 0.98), vec3(0.36, 0.08, 0.62), smoothstep(0.55, 1.0, f));
		emit = L(vec3(0.55, 0.16, 0.95)) * (0.35 + 0.8 * pow(1.0 - f, 1.5));
		rough = 0.12; spec = 0.8;
	} else if (part < 5.5) {
		//BACK
		c = vec3(0.42, 0.02, 0.015);
		emit = redlight(UV2.x, vc.r, t);
		float f = clamp(dot(n, VIEW), 0.0, 1.0);
		// a node: hot in the middle, deep red at its rim
		emit *= mix(1.0, mix(0.4, 1.25, smoothstep(0.35, 0.9, f)), vc.r);
		rough = 0.6; spec = 0.15;
		if (vc.b > 0.5) {
			vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			n = dot(fn, VIEW) < 0.0 ? -fn : fn;
			float fl = clamp(dot(n, normalize(vec3(-0.45, 0.6, 0.65))), 0.0, 1.0);
			emit = mix(vec3(0.28, 0.003, 0.004), vec3(1.0, 0.07, 0.04), pow(fl, 2.0)) * (0.7 + 0.8 * pulse(UV2.x, t));
			rough = 0.12; spec = 0.8;
		}
	} else if (part < 6.5) {
		float w = vn(rp * 60.0) * 0.55 + vn(rp * 190.0) * 0.45;
		n = bump(n, VERTEX, w * 0.0022);
		c = vec3(0.6, 0.6, 0.6) * (0.68 + 0.5 * w) * (1.0 - 0.45 * vc.g);
		rough = 0.85; spec = 0.25;
	} else if (part < 7.5) {
		float f1 = vn(rp * vec3(18.0, 9.0, 18.0)); float f2 = vn(rp * vec3(46.0, 22.0, 46.0));
		n = bump(n, VERTEX, f1 * 0.013 + f2 * 0.004);
		c = vec3(0.36, 0.285, 0.21) * (0.62 + 0.55 * f1 + 0.16 * f2) * (0.94 + 0.1 * vn(rp * 500.0));
		rough = 0.85; spec = 0.2;
	} else if (part < 8.5) {
		float w = vn(rp * 60.0);
		c = skin_col * (0.985 + 0.03 * vn(rp * 140.0));
		rough = 0.5; spec = 0.42; rim = 0.2;
		back = skin_col * vec3(0.9, 0.42, 0.3) * 0.28;
		if (vc.g < 0.5) {
			// a hand: a fingerless glove, bare fingertips
			float ed = 1.112 + 0.004 * (vn(rp * 90.0) - 0.5);
			float gl = 1.0 - smoothstep(ed - 0.001, ed + 0.001, abs(rp.x));
			c = mix(c, vec3(0.33, 0.19, 0.115) * (0.65 + 0.6 * w), gl);
			c *= 1.0 - 0.45 * exp(-pow(abs((abs(rp.x) - ed) / 0.004), 2.0));
			rough = mix(0.5, 0.55, gl);
			back *= 1.0 - gl;
		}
	} else if (part < 9.5) {
		float w = vn(rp * 80.0) * 0.6 + vn(rp * 230.0) * 0.4;
		c = vc.g < 0.25 ? vec3(0.7, 0.7, 0.71) : (vc.g < 0.75 ? vec3(0.3, 0.29, 0.3) : vec3(0.86, 0.66, 0.36));
		c *= 0.7 + 0.42 * w;
		float h = w * 0.0007;
		if (vc.b > 0.5) {
			// a ring of beads: twelve round it
			float bd = length(vec2((fract(UV.x * 12.0) - 0.5) * 0.5236 * UV2.x, UV2.x - 0.0345)) / 0.0042;
			h += 0.0035 * sqrt(max(1.0 - bd * bd, 0.0));
			c *= mix(0.5, 1.15, 1.0 - smoothstep(0.75, 1.15, bd)) * step(0.0295, UV2.x) * step(UV2.x, 0.0395) + 1.0 - step(0.0295, UV2.x) * step(UV2.x, 0.0395);
		}
		n = bump(n, VERTEX, h);
		metal = 0.85; rough = 0.3 + 0.15 * w; spec = 0.6;
	} else if (part < 10.5) {
		float f1 = vn(rp * vec3(40.0, 14.0, 40.0));
		n = bump(n, VERTEX, f1 * 0.006);
		c = vec3(0.42, 0.055, 0.06) * (0.6 + 0.7 * f1);
		if (vc.b > 0.5) {
			float ew = min(dx, UV.y);
			c = mix(c, vec3(0.2, 0.02, 0.03), line(ew - 0.0125, 0.0016) * 0.75);
			c = mix(c, vec3(0.5, 0.09, 0.085), smoothstep(0.35, 0.8, vc.r) * 0.6);
		}
		rough = 0.7; spec = 0.3;
	} else if (part < 11.5) {
		// ------------------------------------------------ the badge's face: slanted eyes, a plain arched frown
		vec2 q = UV; q.x = abs(q.x);
		float mot = vn(vec3(UV * 5.0, 2.0)); float mot2 = vn(vec3(UV * 11.0, 5.0));
		c = mix(vec3(0.3, 0.1, 0.3), vec3(0.6, 0.24, 0.55), smoothstep(0.3, 0.75, mot * 0.65 + mot2 * 0.35));
		// (an eye: a slab cut on a slant, its inner end low)
		float e1 = max(max(dot(q - vec2(0.3, 0.3), normalize(vec2(-0.42, 1.0))), dot(q - vec2(0.3, 0.115), vec2(0.0, -1.0))), max(0.125 - q.x, q.x - 0.5));
		e1 = max(e1, dot(q - vec2(0.44, 0.13), normalize(vec2(1.0, -1.0))));
		// (the mouth: one smooth arch, its ends down, rounded and a little thinner)
		vec2 mq = q - vec2(0.0, -0.515);
		float ma = atan(mq.x, mq.y);
		float mo = ma < 1.25 ? abs(length(mq) - 0.3) : length(mq - 0.3 * vec2(sin(1.25), cos(1.25)));
		mo -= mix(0.06, 0.042, smoothstep(0.3, 1.25, ma));
		float d = min(e1, mo);
		float fw = fwidth(d);
		c = mix(c, vec3(0.13, 0.03, 0.1), 1.0 - smoothstep(0.045 - fw, 0.045 + fw, d));
		float lit = 1.0 - smoothstep(-fw, fw, d);
		vec3 cream = mix(vec3(1.0, 0.7, 0.5), vec3(1.0, 0.94, 0.78), smoothstep(0.0, -0.045, d));
		// two frown lines over the nose
		float fr = seg(q, vec2(0.1, 0.36), vec2(0.27, 0.46));
		c = mix(c, vec3(0.16, 0.04, 0.13), (1.0 - smoothstep(0.016, 0.024, fr)));
		c = mix(c, cream, lit);
		emit = L(cream) * lit * 1.15 + L(vec3(0.6, 0.2, 0.5)) * 0.08;
		c *= 1.0 - 0.5 * smoothstep(0.7, 0.83, hexd(UV)) * (1.0 - lit);
		rough = 0.4;
	} else if (part < 12.5) {
		float f = clamp(dot(n, VIEW), 0.0, 1.0);
		float p = pulse(rp.y * 0.6 + rp.x, t);
		c = vec3(0.6, 0.04, 0.03);
		emit = mix(vec3(0.45, 0.003, 0.003), vec3(1.0, 0.045, 0.02), pow(f, 2.2)) * vc.r * (0.95 + 1.2 * p) + vec3(0.16, 0.1, 0.1) * pow(1.0 - f, 4.0);
		rough = 0.08; spec = 0.8;
	} else {
		float w = vn(rp * 30.0) * 0.55 + vn(rp * 100.0) * 0.45;
		float h = w * 0.0022;
		c = mix(vec3(0.29, 0.175, 0.11) * (0.65 + 0.55 * w), vec3(0.1, 0.075, 0.06), vc.g);
		if (vc.b > 0.5) {
			// three straps round the shaft
			float ys = min(abs(rp.y - 0.39), min(abs(rp.y - 0.3), abs(rp.y - 0.215)));
			float st = 1.0 - smoothstep(0.0125, 0.0135, ys);
			c = mix(c * (1.0 - 0.45 * smoothstep(0.02, 0.013, ys)), vec3(0.36, 0.225, 0.14) * (0.7 + 0.5 * w), st);
			c *= 1.0 - 0.4 * line(ys - 0.0095, 0.0009);
			h += 0.004 * (1.0 - smoothstep(0.0105, 0.0135, ys));
		} else if (vc.g < 0.5 && rp.y < 0.17) {
			float sm = max(line(rp.z - 0.13 - rp.y * 0.35, 0.002), line(rp.z - 0.022 + rp.y * 0.3, 0.002));
			c *= 1.0 - 0.6 * sm;
			c *= mix(0.55, 1.0, smoothstep(0.012, 0.045, rp.y));
		}
		n = bump(n, VERTEX, h);
		rough = 0.48; spec = 0.45;
	}
	NORMAL = n;
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
	AO = ao;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = emit;
	BACKLIGHT = L(back);
	RIM = rim;
	RIM_TINT = 0.5;
}
"""

# A feather: UV (across -1..1, along 0..1), UV2 (seed, length in m), COLOR (tone 0 dark .. 1 bright, where its red line starts,
# where it ends, how far from his chest its root is). The light lying on them: UV.x 4 a line, 5 a node; UV2.x how far along.
const WING := """
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }
void fragment() {
	float t = clock < 0.0 ? TIME : clock;
	vec3 n = normalize(NORMAL);
	vec3 c; vec3 emit;
	if (UV.x > 2.0) {
		if (!FRONT_FACING) { discard; }      // (not through the gaps between two feathers from behind)
		float node = clamp(UV.x - 4.0, 0.0, 1.0);
		c = vec3(0.42, 0.02, 0.015);
		emit = redlight(UV2.x, node, t) * mix(1.0, mix(0.4, 1.25, smoothstep(0.35, 0.9, clamp(dot(n, VIEW), 0.0, 1.0))), node);
	} else {
		float v = UV.x; float u = UV.y; float seed = UV2.x; float len = UV2.y;
		float av = abs(v);
		// a few splits in the vane, slanting out along the barbs
		float sl = u * len - av * 0.05;
		float cell = floor(sl * 24.0 + seed * 7.0);
		float has = step(0.84, _vr(ivec3(int(cell), int(seed * 997.0), v > 0.0 ? 1 : 2)));
		float gap = abs(fract(sl * 24.0 + seed * 7.0) - 0.5);
		if (has > 0.5 && u > 0.3 && u < 0.97 && gap < (av - 0.68) * 0.3) { discard; }
		float barb = 0.5 + 0.5 * sin((u * len - av * 0.055) * 700.0 + seed * 40.0);
		barb = mix(barb, 0.5, smoothstep(0.08, 0.3, fwidth(sl) * 110.0));
		float streak = vn(vec3((u * len - av * 0.06) * 60.0, v * 1.5, seed * 90.0));
		n = bump(n, VERTEX, streak * 0.0009);
		float tone = vc.r;
		vec3 deep = vec3(0.01, 0.085, 0.055);
		vec3 mid = mix(vec3(0.02, 0.26, 0.16), vec3(0.09, 0.47, 0.27), tone);
		vec3 hi = mix(vec3(0.08, 0.56, 0.34), vec3(0.3, 0.76, 0.43), tone);
		deep = mix(deep, mid * 0.62, smoothstep(0.6, 0.95, tone));
		c = mix(deep, mid, smoothstep(0.05, 0.75 - 0.5 * tone, u));
		c = mix(c, hi, smoothstep(0.35, 0.95, av) * smoothstep(0.35, 0.85, u) * 0.75 * (0.45 + 0.7 * streak));
		c = mix(c, deep, smoothstep(0.8, 1.0, -v) * 0.6 * (1.0 - tone));
		c = mix(c, vec3(0.05, 0.36, 0.33), smoothstep(0.55, 0.85, _vr(ivec3(int(seed * 997.0), 3, 9))) * 0.35);
		c *= (0.82 + 0.3 * streak) * (0.93 + 0.12 * barb);
		c = mix(c, vec3(0.3, 0.68, 0.33), smoothstep(0.72, 1.0, tone) * smoothstep(0.1, 0.7, u) * 0.4);
		// the quill
		float q = 1.0 - smoothstep(0.03, 0.075, av);
		c = mix(c, vec3(0.3, 0.6, 0.4), q * (1.0 - smoothstep(0.75, 1.0, u)) * 0.4);
		// red light from the line lying on it
		float s = vc.a * 1.6 + u * len;
		float on = smoothstep(vc.g - 0.08, vc.g + 0.04, u) * (1.0 - smoothstep(vc.b, vc.b + 0.13, u)) * step(0.01, vc.b);
		float near = exp(-av * av * 9.0) * on;
		float nd = exp(-(pow(abs(v * 0.045), 2.0) + pow(abs((u - vc.b) * len), 2.0)) / 0.0011) * step(0.01, vc.b);
		float p = pulse(s, t);
		emit = vec3(1.0, 0.012, 0.008) * (near * (0.02 + 0.08 * p) + nd * (0.04 + 0.16 * p)) * (FRONT_FACING ? 1.0 : 0.0);
	}
	ALBEDO = L(clamp(c, 0.0, 1.0));
	NORMAL = n;
	ROUGHNESS = 0.62;
	SPECULAR = 0.22;
	EMISSION = emit;
	BACKLIGHT = vec3(0.004, 0.025, 0.012);
	RIM = 0.15;
	RIM_TINT = 0.6;
}
"""

# The cat (theo_angel_cat.gd: its part ids there). Its head's paint is laid out in the head's own space (hp).
const CAT := """
uniform float phase = 0.0;
uniform vec4 pose = vec4(0.0);     // (pictures only) w > 0.5 holds the head's yaw, pitch and the blink at x, y, z
varying vec3 hp;
varying vec2 u1;
varying vec2 u2;
const vec3 HEAD = vec3(-0.261, 2.104, 0.088);
const vec3 NECK = vec3(-0.2555, 2.042, 0.044);
const vec3 GEM = vec3(-0.246, 2.012, 0.108);
// (its ring of light: where theo_angel_cat.gd puts it, its radius, tilt and how many stones)
const vec3 RING_C = vec3(-0.2597, 2.2398, 0.0960);
const float RING_R = 0.072;
const float RING_TILT = 0.3;
const float CAT_STONES = 6.0;
varying float lit;
varying vec3 from;

vec3 rot_x(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }
vec3 rot_y(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c); }
vec3 rot_z(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }
float hf(float n) { return _vr(ivec3(int(floor(n)), 7, 3)); }

// holds, then an unhurried turn to the next: one value (-1..1) a look
float look(float t, float per, float seed) {
	float k = floor(t / per);
	float f = fract(t / per);
	return mix(hf(k * 7.0 + seed), hf((k + 1.0) * 7.0 + seed), smoothstep(0.8, 0.95, f)) * 2.0 - 1.0;
}
// a slow cat's blink now and then (0 open .. 1 shut), closing and opening over most of a second
float blink_at(float t) {
	float c = floor(t / 7.0);
	float bt = t - c * 7.0 - hf(c * 3.0 + 1.0) * 4.0;
	return smoothstep(0.0, 0.35, bt) * (1.0 - smoothstep(0.55, 0.95, bt)) * step(0.35, hf(c * 5.0 + 2.0));
}

// one eye, seen from in front of its face (e: from the eye's middle, x away from the nose; 1 = its half width): how far inside the
// lids (> 0 open), an almond with its outer corner raised, the lids sliding shut with `blink`
float lids(vec2 e, float blink, out float up) {
	float x = clamp(e.x, -1.0, 1.0);
	float a = pow(max(1.0 - x * x, 0.0), 0.72);
	float mid = 0.2 * x - 0.02;
	float lo = mid - 0.62 * a * (1.0 + 0.12 * x);
	up = mix(mid + 0.67 * a * (1.0 - 0.14 * x), lo + 0.02, blink);
	return abs(e.x) < 1.0 ? min(up - e.y, e.y - lo) : -length(vec2(abs(e.x) - 1.0, e.y - mid));
}

void vertex() {
	rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; u1 = UV; u2 = UV2;
	hp = rot_x(rot_y(rp - HEAD, -0.16), -0.06) / vec3(0.95, 1.12, 1.0);
	float t = (clock < 0.0 ? TIME : clock) + phase;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (part < 0.5) { v += n * 0.0013 * sin(t * 2.0944) * smoothstep(1.97, 2.0, rp.y); }      // (breathing)
	if (part > 2.5 && part < 3.5) {                                                           // (the tail's end)
		float k = smoothstep(0.45, 1.0, u2.y);
		float sw = sin(t * 1.0472) * (0.6 + 0.4 * sin(t * 0.21));
		v.x += 0.02 * k * k * sw;
		v.z += 0.008 * k * k * sin(t * 1.0472 + 0.9);
	}
	if (part > 1.5 && part < 2.5) {                                                           // (an ear's flick)
		float side = vc.r * 2.0 - 1.0;
		float c = floor((t + side * 2.3) / 6.0);
		float ft = t + side * 2.3 - c * 6.0 - hf(c * 9.0 + side + 40.0) * 3.5;
		float fl = smoothstep(0.0, 0.08, ft) * (1.0 - smoothstep(0.12, 0.3, ft)) * step(0.4, hf(c * 13.0 + side * 3.0 + 60.0)) * step(pose.w, 0.5);
		vec3 base = HEAD + rot_y(vec3(0.0375 * side, 0.026, -0.006), 0.16);
		float a = -side * 0.4 * fl * smoothstep(0.0, 0.5, u1.y);
		v = base + rot_y(v - base, a);
		n = rot_y(n, a);
	}
	float tw = t + 0.4 * sin(t * 0.23);
	float yaw = 0.3 * look(tw, 3.6, 3.0) - 0.05;
	float pitch = 0.1 * look(tw + 1.7, 5.3, 17.0);
	float tilt = 0.12 * look(tw + 0.8, 7.1, 41.0);
	if (pose.w > 0.5) { yaw = pose.x; pitch = pose.y; tilt = 0.0; }
	float hw = (part > 0.5 && part < 2.5) || (part > 4.5 && part < 6.5) || part > 8.5 ? 1.0 : 0.0;
	if (part < 0.5) { hw = smoothstep(2.035, 2.09, rp.y) * smoothstep(-0.02, 0.03, rp.z) * smoothstep(-0.17, -0.2, rp.x); }
	if (part > 8.5) {                                                                         // (its ring of light)
		from = (v - RING_C - ring_out(UV2.x, RING_TILT) * RING_R) / max(UV.x, 0.0001);
		lit = ring_move(v, n, RING_C, RING_R, RING_TILT, CAT_STONES, COLOR.rgb, UV, UV2.x, clock < 0.0 ? TIME : clock);
	}
	if (hw > 0.0) {
		vec3 q = v - NECK;
		q = rot_z(q, tilt * hw); n = rot_z(n, tilt * hw);
		q = rot_x(q, -pitch * hw); n = rot_x(n, -pitch * hw);
		q = rot_y(q, yaw * hw); n = rot_y(n, yaw * hw);
		v = NECK + q;
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	float tc = clock < 0.0 ? TIME : clock;
	float t = tc + phase;
	vec3 n = normalize(NORMAL);
	// black fur: fine hairs lying back from the nose (on the body: down and back), a cool sheen where it faces up and at its edges
	float face = part > 0.5 && part < 1.5 ? 1.0 : 0.0;
	vec3 fp = face > 0.5 ? vec3(atan(hp.x, hp.y + 0.012) * 42.0, length(hp.xy - vec2(0.0, -0.012)) * 130.0, hp.z * 90.0) : vec3(rp.x * 620.0, rp.y * 95.0, rp.z * 620.0);
	float g = 0.55 * vn(fp) + 0.45 * vn(fp * vec3(2.3, 1.4, 2.3) + 5.0);
	float g2 = vn(rp * vec3(70.0, 34.0, 70.0));
	float far = smoothstep(0.35, 1.1, fwidth(fp.y));
	g = mix(g, 0.5, far);
	n = bump(n, VERTEX, (g - 0.5) * 0.00045 * (1.0 - far) + g2 * 0.0011);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 fur = vec3(0.044, 0.04, 0.047);
	vec3 hi = vec3(0.27, 0.255, 0.295);
	float sheen = pow(1.0 - facing, 2.5) * 0.42 + 0.1 * smoothstep(0.15, 0.9, wn.y) * (0.2 + 1.3 * g);
	vec3 c = mix(fur * (0.7 + 0.6 * g), hi, sheen);
	float rough = 0.6;
	float spec = 0.2;
	float metal = 0.0;
	vec3 em = vec3(0.0);
	if (face > 0.5) {
		float ax = abs(hp.x);
		float front = smoothstep(0.012, 0.03, hp.z);
		// soft planes in the black: paler along the bridge, over the brows, on the pads and the cheeks; darker beside the nose
		float lift = 0.5 * exp(-pow(ax / 0.0075, 2.0)) * smoothstep(-0.012, 0.004, hp.y) * smoothstep(0.04, 0.016, hp.y);
		lift += 0.55 * exp(-pow(abs((hp.y - 0.0195 - 0.12 * ax) / 0.0042), 2.0)) * smoothstep(0.006, 0.014, ax) * smoothstep(0.046, 0.034, ax);
		lift += 0.6 * exp(-dot(vec2(ax - 0.0095, hp.y + 0.0235) / vec2(0.0075, 0.0052), vec2(ax - 0.0095, hp.y + 0.0235) / vec2(0.0075, 0.0052)));
		lift += 0.4 * exp(-pow(abs((hp.y + 0.017 + 0.25 * (ax - 0.04)) / 0.008), 2.0)) * smoothstep(0.024, 0.036, ax);
		lift += 0.45 * exp(-dot(vec2(ax, hp.y + 0.0395) / vec2(0.0085, 0.0045), vec2(ax, hp.y + 0.0395) / vec2(0.0085, 0.0045)));   // (the chin)
		c = mix(c, hi * 0.72, 0.5 * clamp(lift, 0.0, 1.0) * front * (0.45 + 1.1 * g));
		c *= 1.0 - 0.45 * front * exp(-dot(vec2(ax - 0.0125, hp.y + 0.009) / vec2(0.0055, 0.0075), vec2(ax - 0.0125, hp.y + 0.009) / vec2(0.0055, 0.0075)));
		// the line under its nose, parting round the two pads to the corners of the mouth
		float ml = -0.0318 + 0.0042 * sin(clamp((ax - 0.0095) / 0.0125, -0.76, 1.0) * 1.5708) * step(0.0, ax);
		float mo = max((1.0 - smoothstep(0.0003, 0.0011, ax)) * step(hp.y, -0.018) * step(-0.0358, hp.y), (1.0 - smoothstep(0.0004, 0.0013, abs(hp.y - ml))) * step(ax, 0.0215));
		c *= 1.0 - 0.8 * mo * step(0.04, hp.z);
		// the whiskers' roots
		vec2 wq = vec2(ax - 0.0135 - 0.2 * hp.y, hp.y + 0.0262) * 250.0;
		wq.x += 0.5 * floor(wq.y);
		c *= 1.0 - 0.6 * (1.0 - smoothstep(0.1, 0.24, length(fract(wq) - 0.5))) * step(0.006, ax) * step(ax, 0.0195) * step(-0.0305, hp.y) * step(hp.y, -0.0215) * step(0.045, hp.z);
		// ---- the eyes, painted on the round lying in each hollow: dark rims, lids, pale yellow-green; both look the same way
		float side = hp.x < 0.0 ? -1.0 : 1.0;
		vec2 e = vec2(ax - 0.0268, hp.y - 0.0003) / 0.0126;
		float blink = pose.w > 0.5 ? pose.z : blink_at(t);
		float up;
		float d = lids(e, blink, up);
		float fw = fwidth(e.y) + 0.001;
		float open = smoothstep(-0.5 * fw, 0.5 * fw + 0.01, d) * step(0.02, hp.z);
		float rimd = smoothstep(-0.3, -0.12, d) * step(0.02, hp.z);
		c = mix(c, vec3(0.012, 0.011, 0.014), rimd);
		c = mix(c, hi * 0.5, 0.35 * smoothstep(-0.62, -0.42, d) * (1.0 - smoothstep(-0.36, -0.28, d)) * step(0.0, e.y) * step(0.02, hp.z) * g);
		n = bump(n, VERTEX, 0.0006 * smoothstep(-0.34, -0.14, d) * (1.0 - smoothstep(-0.05, 0.05, d)) * step(0.02, hp.z));
		vec2 q = vec2(hp.x - 0.0268 * side, hp.y - 0.0003) / 0.0126 - vec2(0.06, 0.02);
		float r = length(q * vec2(1.0, 1.12));
		vec3 eye = mix(vec3(0.87, 0.9, 0.68), vec3(0.76, 0.82, 0.54), smoothstep(0.28, 0.62, r));
		eye = mix(eye, vec3(0.3, 0.37, 0.18), smoothstep(0.6, 0.98, r));
		eye *= 0.9 + 0.18 * vn(vec3(atan(q.y, q.x) * 9.0, r * 4.0, 1.0));
		float pup = 1.0 - smoothstep(0.9, 1.08, length(q / vec2(0.3, 0.46)));
		eye = mix(eye, vec3(0.012, 0.012, 0.016), pup);
		eye *= 1.0 - 0.55 * smoothstep(0.34, 0.0, up - e.y);                      // (the upper lid's shade)
		eye = mix(eye, vec3(0.97, 0.98, 0.95), 1.0 - smoothstep(0.075, 0.125, length(q - vec2(-0.2, 0.27))));
		c = mix(c, eye, open);
		em = L(eye) * 0.13 * open * (1.0 - pup);
		n = normalize(mix(n, normalize(NORMAL), open));
		rough = mix(rough, 0.16, open);
		spec = mix(mix(spec, 0.2, rimd), 0.4, open);
		sheen *= 1.0 - open;
	} else if (part > 1.5 && part < 2.5) {
		// an ear's inside: dusky pink-gray, fur along its edge and up from its foot
		if (vc.g < 0.5) {
			float ed = max(abs(u1.x), 0.0);
			float tuft = vn(vec3(u1.x * 9.0, u1.y * 3.0, 4.0 + vc.r));
			float in_e = (1.0 - smoothstep(0.76, 0.9, ed + 0.1 * (tuft - 0.5))) * smoothstep(0.02, 0.3, u1.y + 0.2 * (tuft - 0.4)) * (1.0 - smoothstep(0.88, 0.97, u1.y));
			vec3 pink = mix(vec3(0.25, 0.17, 0.18), vec3(0.5, 0.37, 0.375), smoothstep(0.05, 0.75, ed)) * (0.8 + 0.3 * vn(vec3(u1 * 14.0, 2.0)));
			c = mix(c, pink, in_e * 0.94);
			// (long hairs lying across it from the edge by its brow)
			float hr = vn(vec3((u1.y - 0.35 * u1.x) * 26.0, u1.x * 2.0, 9.0 + vc.r));
			c = mix(c, fur * 1.5, in_e * smoothstep(0.5, 0.75, hr) * smoothstep(0.35, -0.7, u1.x) * 0.85);
			em += L(vec3(0.5, 0.25, 0.24)) * 0.04 * in_e;
		}
	} else if (part > 4.5 && part < 5.5) {
		c = vec3(0.16, 0.12, 0.13);
		rough = 0.38;
	} else if (part > 5.5 && part < 6.5) {
		c = vec3(0.4, 0.39, 0.4);
		em = vec3(0.006);
		rough = 0.6;
	} else if (part > 6.5 && part < 7.5) {
		c = vec3(0.3, 0.035, 0.055) * (0.7 + 0.5 * vn(rp * 160.0));
		c = mix(c, c * 0.55, smoothstep(0.62, 0.8, abs(u2.x)));
		float st = (1.0 - smoothstep(0.4, 0.55, length(vec2((abs(fract(u1.x * 13.0) - 0.5)) * 5.2, u2.x)))) * step(0.001, u1.x);
		c = mix(c, vec3(0.55, 0.46, 0.47), st);
		metal = 0.7 * st;
		rough = mix(0.5, 0.3, st);
	} else if (part > 7.5 && part < 8.5) {
		vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		n = dot(fn, VIEW) < 0.0 ? -fn : fn;
		float fl = clamp(dot(n, normalize(vec3(-0.45, 0.6, 0.65))), 0.0, 1.0);
		c = vec3(0.36, 0.008, 0.008);
		em = mix(vec3(0.34, 0.0, 0.0), vec3(1.7, 0.006, 0.004), pow(fl, 1.5)) * (0.9 + 0.5 * pulse(0.5, tc));
		rough = 0.45; spec = 0.08;
	} else if (part > 8.5) {
		c = vec3(0.42, 0.02, 0.015);
		em = ring_light(vc.r < 0.15 ? current(u2.x, vc.g, tc, CAT_STONES) : lit, facing, vc.rgb, 1.0 - smoothstep(1.0, 1.5, length(from)));
	}
	// (the stone's light on the fur round it)
	if (part < 0.5) { em += vec3(0.075, 0.001, 0.001) * exp(-dot(rp - GEM, rp - GEM) / 0.0009) * (0.8 + 0.5 * pulse(0.5, tc)); }
	NORMAL = n;
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = em;
	RIM = part < 3.5 ? 0.25 : 0.0;
	RIM_TINT = 0.6;
}
"""
