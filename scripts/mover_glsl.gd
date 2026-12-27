# What the conveyor belt and the big wheel are painted with (mover_geo.gd puts it on them): paint, gilt, wrought iron, boards, and
# panels that the shader carves, gilds and cuts through, a design of its own for each of the four looks. One shader for each
# piece and look (`code`), so a map only makes the ones it shows. The carousel keeps ride_geo.gd's.
#
# A vertex says: COLOR.rgb its color as seen, COLOR.a its finish (mover_geo.gd), UV metres (a panel: from its middle), UV2.x 1 = takes
# the piece's "color", UV2.y a shade under it, CUSTOM0 (`par`) what the finish wants: a panel's (half width, half height, design, seed).
# A panel's shapes are distances in metres, < 0 inside; `aa` is a pixel's size there, so nothing on it is ever finer than one.
extends RefCounted


static func code(kind: String, look: int) -> String:
	return HEAD.replace("%LOOK%", str(look)) + (WHEEL if kind == "wheel" else BELT) + TAIL


const HEAD := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;
#define LOOK %LOOK%

uniform vec3 tint = vec3(1.0);
uniform float use_tint = 0.0;
uniform float wear = 0.0;
uniform float clock = 0.0;
uniform vec3 bright = vec3(0.93, 0.74, 0.34);   // the look's trim metal
uniform vec3 pal_b = vec3(0.97, 0.92, 0.8);     // its second color
uniform vec3 pal_c = vec3(0.14, 0.3, 0.55);     // its third
uniform vec3 pal_d = vec3(0.1, 0.09, 0.1);      // its darkest
uniform vec3 pal_e = vec3(1.0, 0.82, 0.5);      // its light

varying vec3 lp;
varying flat vec4 par;

float hh(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2654435761u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 lin(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2)); }
vec2 spun(vec2 p, float a) { return vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y); }

// ---- shapes (m, < 0 inside)
float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float sd_ell(vec2 p, vec2 r) {
	float k0 = length(p / r);
	return k0 * (k0 - 1.0) / max(length(p / (r * r)), 0.0001);
}
float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 e = b - a;
	return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0));
}
// a band wound inward, clockwise from straight up at radius R
float volute(vec2 q, float R) {
	float r = max(length(q), 0.0001);
	float a = mod(atan(q.x, q.y), 6.2831853);
	float th = a + 6.2831853 * max(0.0, round((log(R / r) / 0.155 - a) / 6.2831853));
	float rr = R * exp(-0.155 * th);
	return min(abs(r - rr) - rr * 0.14, r - R * 0.17);
}
// two of them end to end, through (0, 0): 4 R high, 2 R wide
float s_scroll(vec2 p, float R) {
	p = p.y > 0.0 ? -p : p;
	return volute(p + vec2(0.0, R), R);
}
// a leaf from (0, 0) along `a`, `len` long and `wid` to either side
float leaf(vec2 p, float a, float len, float wid) {
	p = spun(p, a);
	float t = clamp(p.x / len, 0.0, 1.0);
	return 0.8 * max(abs(p.y) - wid * sin(3.14159 * pow(t, 0.6)), max(-p.x, p.x - len));
}
// a scroll lying along x from 0 to 4 R, leaves in its bends
float flourish(vec2 p, float R) {
	vec2 q = p - vec2(2.0 * R, 0.0);
	float d = s_scroll(q.yx, R);
	d = min(d, leaf(q, 0.75, R * 1.25, R * 0.24));
	d = min(d, leaf(q, 0.75 + 3.14159, R * 1.25, R * 0.24));
	d = min(d, leaf(q, 1.45, R * 0.95, R * 0.2));
	return min(d, leaf(q, 1.45 + 3.14159, R * 0.95, R * 0.2));
}
float rosette(vec2 p, float r, float n) {
	return length(p) - r * (0.74 + 0.26 * abs(cos(atan(p.y, p.x) * n * 0.5)));
}
float star(vec2 p, float r, float n) {
	float a = mod(atan(p.x, p.y) + 3.14159 / n, 6.2831853 / n) - 3.14159 / n;
	vec2 q = length(p) * vec2(abs(sin(a)), cos(a));
	return dot(q - vec2(0.0, r), normalize(vec2(cos(3.14159 / n) + 0.75, 0.9)));
}

// The game's sign: a halo over a pair of horns, thick at their roots, joined to nothing. About 0.95 either way of (0, 0).
float egg(vec2 p, float r, float flat_) {      // an ellipse r wide, r / flat_ high
	float l = length(p * vec2(1.0, flat_));
	return (l - r) * l / max(length(p * vec2(1.0, flat_ * flat_)), 0.001);
}
float emblem(vec2 p) {
	float ring = abs(sd_ell(p - vec2(0.0, 0.5), vec2(0.38, 0.15))) - 0.077;
	vec2 q = vec2(abs(p.x), p.y);
	float root = -dot(q - vec2(0.26, -0.76), vec2(0.9864, 0.1644));
	float up = max(q.y - 0.01, 0.0);
	q.x -= 0.35 * up * up;       // (the tips lean out)
	return min(ring, max(root, max(egg(q - vec2(0.1533, -0.02), 0.7786, 0.8), -egg(q - vec2(0.1394, 0.366), 0.559, 0.5486))) - 0.025);
}

// ---- what lies on a surface
struct Surf {
	float full;    // how much of a pixel its open work may fill (below 1: lines thinner than a pixel, seen from far away)
	vec3 c;        // color as seen
	float gold;    // how much of it is the trim metal
	float h;       // relief, m
	float sh;      // shade: what stands up beside it throws some
	float rough;
	float metal;
	vec3 glow;     // light of its own (linear)
	float cut;     // > 0: nothing here
};

// a gilt shape standing `hgt` up, its edge rolled over `rim`
void raised(inout Surf s, float d, float hgt, float rim, float aa) {
	float k = smoothstep(aa, -aa, d);
	float q = clamp(-d / rim, 0.0, 1.0);
	s.sh = mix(s.sh * (1.0 - 0.5 * smoothstep(0.013, 0.0, d)), 1.0, k);
	s.h = mix(s.h, hgt * sqrt(q * (2.0 - q)), k);
	s.gold = max(s.gold, k);
	s.glow *= 1.0 - k;
}
// ...or a painted one
void boss(inout Surf s, float d, float hgt, float rim, vec3 col, float aa) {
	float g = s.gold;
	raised(s, d, hgt, rim, aa);
	float k = smoothstep(aa, -aa, d);
	s.gold = g * (1.0 - k);
	s.c = mix(s.c, col, k);
}
// flat, another color
void inlay(inout Surf s, float d, vec3 col, float aa) {
	float k = smoothstep(aa, -aa, d);
	s.c = mix(s.c, col, k);
	s.gold *= 1.0 - k;
	s.h *= 1.0 - k;
	s.sh = mix(s.sh, 1.0, k);
	s.glow *= 1.0 - k;
}
// sunk: dark in its corners, its bottom `deep` down
void sunk(inout Surf s, float d, float deep, float aa) {
	float k = smoothstep(aa, -aa, d);
	s.h = mix(s.h, -deep * smoothstep(0.0, 0.006, -d), k);
	s.sh *= mix(1.0, mix(0.55, 0.9, smoothstep(0.0, 0.02, -d)), k);
}
void groove(inout Surf s, float d, float w, float deep, float aa) {
	float k = smoothstep(w + aa, 0.0, abs(d)) * w / (w + aa);
	s.h -= deep * k;
	s.sh *= 1.0 - 0.5 * k;
}
// a gilt moulding `w` wide just inside a rectangle; `pitch` > 0: beads along it
void moulding(inout Surf s, vec2 p, vec2 b, float r, float w, float pitch, float hgt, float aa) {
	float d = abs(sd_box(p, b, r) + w * 0.5) - w * 0.5;
	vec2 q = b - abs(p);
	float along = q.x < q.y ? p.y : p.x;
	float bead = pitch > 0.0 ? mix(0.8, 0.45 + 0.55 * abs(cos(along * 3.14159 / pitch)), smoothstep(pitch * 0.5, pitch * 0.2, aa)) : 1.0;
	raised(s, d, hgt * bead, w * 0.5, aa);
	s.sh *= mix(1.0, 0.72 + 0.28 * bead, smoothstep(aa, -aa, d));
}
void rivet(inout Surf s, vec2 q, float r, float aa) {   // (q: from its middle)
	float d = length(q) - r;
	float k = smoothstep(aa, -aa, d);
	s.sh *= 1.0 - 0.45 * smoothstep(r * 0.8, 0.0, d) * (1.0 - k);
	s.h = mix(s.h, s.h + r * 0.4 * sqrt(max(0.0, 1.0 - dot(q, q) / (r * r))), k);
}
// buttoned upholstery
void quilt(inout Surf s, vec2 p, float size, float aa) {
	vec2 q = vec2(p.x + p.y, p.y - p.x) / size;
	vec2 f = fract(q) - 0.5;
	float e = max(abs(f.x), abs(f.y));
	s.h += 0.011 * (1.0 - smoothstep(0.05, 0.5, e));
	s.sh *= 1.0 - 0.5 * smoothstep(0.38, 0.5, e);
	float d = (length(0.5 - abs(f)) - 0.13) * size * 0.7;
	raised(s, d, 0.004, 0.006, aa);
}
// old paint: blisters down to primer and rust, thickest `e` metres from an edge. A little of it on every painted thing.
void worn(inout Surf s, vec3 q, float e, float much) {
	float n = n3(q * 8.0) * 0.44 + n3(q * 21.0) * 0.31 + n3(q * 58.0) * 0.25 + 0.17 * exp(-max(e, 0.0) / 0.03);
	float at = mix(0.9, 0.62, much);
	float chip = smoothstep(at, at + 0.012, n);
	float prime = smoothstep(at - 0.014, at - 0.006, n);
	float gray = dot(s.c, vec3(0.3, 0.55, 0.15));
	vec3 rust = mix(vec3(0.47, 0.25, 0.13), vec3(0.24, 0.13, 0.085), n3(q * 70.0) * 0.6 + n3(q * 9.0) * 0.4);
	vec3 c = mix(s.c, vec3(gray) * vec3(1.06, 1.0, 0.9), 0.22 * much) * (0.88 + 0.2 * n3(q * 2.3));
	c = mix(c, c * vec3(0.86, 0.72, 0.58), smoothstep(at - 0.13, at, n) * 0.75);      // (rust has crept under it)
	c = mix(c, mix(c, vec3(0.62, 0.55, 0.47), 0.45), prime);
	s.c = mix(c, rust, chip);
	s.h -= 0.0006 * prime + 0.0006 * chip;
	s.gold *= 1.0 - 0.85 * chip;
	s.metal *= 1.0 - chip;
	s.rough = mix(s.rough + 0.2 * much, 0.92, chip);
}
// sawn wood: u across, v along (m)
vec3 timber(vec3 c, vec2 uv, float seed, inout float h, float fine) {
	float wave = n3(vec3(uv.y * 1.3, uv.x * 5.0, seed)) * 0.06;
	float rings = n3(vec3((uv.x + wave) * 42.0, uv.y * 0.9, seed + 3.0));
	float hair = n3(vec3((uv.x + wave * 0.6) * 260.0, uv.y * 7.0, seed + 9.0));
	float knot = smoothstep(0.86, 0.95, n3(vec3(uv.x * 9.0, uv.y * 2.2, seed + 21.0)));
	c *= 0.76 + 0.34 * rings + 0.16 * (hair - 0.5) * fine;
	c = mix(c, c * vec3(0.62, 0.52, 0.45), knot * 0.6);
	h -= 0.0008 * smoothstep(0.55, 0.2, hair) * fine;
	return c * (0.88 + 0.24 * hh(vec3(seed * 17.0, 3.0, 5.0)));
}
// hammered iron
void iron(inout Surf s, vec3 q, float fine) {
	float n = n3(q * 38.0);
	s.h += 0.0011 * n * fine;
	s.c *= 0.82 + 0.3 * n3(q * 7.0) + 0.12 * (n - 0.5);
	s.metal = 0.45;
	s.rough = 0.5 + 0.14 * n3(q * 22.0);
}
// coals: black lumps, the fire between them
vec3 embers(vec2 p) {
	vec2 g = p * 16.0;
	vec2 i = floor(g);
	float a = 9.0;
	float own = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = i + vec2(float(x), float(y));
			float d = length(g - o - 0.15 - 0.7 * vec2(hh(vec3(o, 1.0)), hh(vec3(o, 2.0))));
			if (d < a) {
				a = d;
				own = hh(vec3(o, 7.0));
			}
		}
	}
	float slow = 0.75 + 0.25 * sin(clock * 0.6283185 + own * 6.2831853);
	float heat = (0.25 + 1.1 * n3(vec3(p * 3.1, 4.0))) * slow;
	float gap = smoothstep(0.22, 0.72, a);
	return vec3(0.12, 0.012, 0.002) * own * slow + heat * (vec3(0.95, 0.13, 0.012) * gap + vec3(0.7, 0.4, 0.05) * gap * gap * gap);
}
// a fire seen through an opening; `up` 0 at its foot, 1 where it dies
vec3 flames(vec2 p, float up, float seed) {
	float n = n3(vec3(p.x * 10.0, p.y * 5.0 - clock * 0.7, seed)) * 0.6 + n3(vec3(p.x * 25.0, p.y * 11.0 - clock * 1.3, seed + 5.0)) * 0.4;
	float f = clamp(n * 1.7 - up * 1.15 + 0.22, 0.0, 1.0);
	return vec3(0.035, 0.004, 0.001) + vec3(0.62, 0.07, 0.006) * smoothstep(0.0, 0.5, f) + vec3(0.6, 0.27, 0.02) * smoothstep(0.4, 0.85, f)
			+ vec3(0.35, 0.35, 0.1) * smoothstep(0.8, 1.05, f);
}
// a slot with fire behind it, hottest in its middle
void lit_slot(inout Surf s, float d, float aa) {
	float k = smoothstep(aa, -aa, d);
	s.c = mix(s.c, vec3(0.12, 0.03, 0.02), k);
	s.gold *= 1.0 - k;
	s.metal *= 1.0 - k;
	s.glow = mix(s.glow, vec3(0.6, 0.075, 0.006) + vec3(0.65, 0.27, 0.03) * smoothstep(0.002, -0.02, d), k);
}
"""

# ---------------------------------------------------------------- the wheel's panels
const WHEEL := """
#define OPEN_WORK (int(par.z + 0.5) == 6 || int(par.z + 0.5) == 13)
#define WALL_OUT 0
#define WALL_IN 1
#define VALANCE 2
#define CEILING 3
#define FLOOR 4
#define ROOF 5
#define BRACKET 6
#define RING 7
#define FRET 8
#define LEG 9
#define APRON 10
#define MEDAL 11
#define FLANGE 12
#define ARCH 13

void panel(inout Surf s, vec2 p, vec2 b, int design, float seed, float aa, float fine) {
	vec2 ap = abs(p);
	if (design == WALL_OUT) {
#if LOOK == 0
		// a cream field with bitten corners, scrolls either side of the sign on a blue oval
		float d = max(sd_box(p, b - 0.04, 0.0), 0.085 - length(ap - b + 0.04));
		inlay(s, d, pal_b, aa);
		groove(s, d + 0.045, 0.004, 0.0008, aa);
		inlay(s, abs(d + 0.045) - 0.0035, bright * 0.85, aa);
		raised(s, abs(d) - 0.011, 0.005, 0.011, aa);
		raised(s, rosette(ap - b + 0.047, 0.036, 6.0), 0.006, 0.02, aa);
		raised(s, max(flourish(vec2(ap.x - 0.285, p.y), 0.085), 0.285 - ap.x), 0.006, 0.011, aa);
		float o = sd_ell(p, vec2(0.285, 0.315));
		inlay(s, o, pal_c * (0.6 + 0.45 * smoothstep(-0.24, 0.0, o)), aa);
		float turn = atan(p.y, p.x);
		raised(s, abs(o) - 0.017, 0.007 * mix(0.8, 0.5 + 0.5 * abs(cos(turn * 22.0)), fine), 0.017, aa);
		raised(s, emblem((p - vec2(0.0, 0.026)) / 0.195) * 0.195, 0.009, 0.022, aa);
#elif LOOK == 1
		// an arcade: five niches of sky between fluted piers, the middle one wide, clouds along their foot
		float w = b.x / 3.2;
		float n = clamp(round(p.x / w), -2.0, 2.0);
		float half_w = w * 0.5 - 0.028;
		vec2 q = vec2(p.x - n * w, p.y);
		if (ap.x < w * 1.0) {
			q.x = p.x;
			half_w = w * 1.0 - 0.034;
			n = 0.0;
		} else {
			q.x = ap.x - w * 1.5 - (ap.x > w * 2.0 ? w : 0.0) - 0.0;
			half_w = w * 0.5 - 0.03;
		}
		float top = b.y - 0.05 - half_w * (n == 0.0 ? 0.8 : 1.0);
		float d = q.y > top ? length(vec2(q.x, (q.y - top) / (n == 0.0 ? 0.8 : 1.0))) - half_w : abs(q.x) - half_w;
		d = max(d, -b.y + 0.07 - q.y);
		groove(s, mod(ap.x + 0.004, 0.0135) - 0.00675, 0.003, step(half_w * 1.02, abs(q.x)) * 0.0015, aa);
		vec3 sky = mix(vec3(0.9, 0.95, 1.0), s.c, smoothstep(-b.y, b.y * 0.6, p.y));
		inlay(s, d, sky, aa);
		sunk(s, d, 0.012, aa);
		raised(s, abs(d - 0.004) - 0.0085, 0.006, 0.0085, aa);
		if (ap.x < w) {
			float r = length(p - vec2(0.0, 0.04));
			float ray = smoothstep(0.1, 0.9, cos(atan(p.x, p.y - 0.04) * 20.0));
			raised(s, max(d + 0.03, max(0.19 - r, (0.5 - ray) * 0.03)), 0.003, 0.005, aa);
			raised(s, emblem((p - vec2(0.0, 0.03)) / 0.165) * 0.165, 0.008, 0.02, aa);
		} else {
			raised(s, abs(length(q - vec2(0.0, 0.11)) - 0.048) - 0.0105, 0.006, 0.0105, aa);
			raised(s, star(q - vec2(0.0, -0.03), 0.05, 4.0), 0.005, 0.014, aa);
		}
		float puff = 9.0;
		for (int i = 0; i < 2; i++) {
			float pitch = i == 0 ? 0.13 : 0.092;
			float k = floor(p.x / pitch + 0.5 * float(i));
			float r = pitch * (0.52 + 0.2 * hh(vec3(k, float(i), seed)));
			puff = min(puff, length(p - vec2((k + 0.5 - 0.5 * float(i)) * pitch, -b.y + 0.035 + 0.03 * float(1 - i))) - r);
		}
		boss(s, puff, 0.012, 0.05, vec3(0.99, 0.985, 0.97), aa);
#elif LOOK == 2
		// wrought iron: pointed windows with fire behind their bars, straps and rivets, the sign between horns
		iron(s, vec3(p, seed) * 1.0, fine);
		float w = (b.x - 0.2) / 2.0;
		vec2 q = vec2(mod(ap.x - 0.2, w) - w * 0.5, p.y);
		float hw = w * 0.5 - 0.03;
		float arch = max(length(vec2(abs(q.x) + hw * 0.75, max(q.y - 0.08, 0.0))) - hw * 1.75, -b.y + 0.075 - p.y);
		if (ap.x > 0.2 && ap.x < b.x) {
			float bar = min(abs(q.x), abs(p.y + 0.06));
			float hole = max(arch, max(0.009, aa * 0.6) - bar);
			sunk(s, arch, 0.01, aa);
			float k = smoothstep(aa, -aa, hole);
			s.c = mix(s.c, vec3(0.07, 0.02, 0.015), k);
			s.glow += flames(p, (p.y + b.y) / (b.y * 1.75), seed) * k;
			raised(s, abs(arch - 0.006) - 0.008, 0.006, 0.008, aa);
		}
		float o = max(ap.x * 0.75 + ap.y * 0.62 - 0.21, ap.y - 0.27);
		boss(s, o, 0.006, 0.006, vec3(0.42, 0.04, 0.035), aa);
		raised(s, abs(o) - 0.009, 0.008, 0.009, aa);
		raised(s, emblem((p - vec2(0.0, 0.016)) / 0.16) * 0.16, 0.009, 0.018, aa);
		float e = min(b.x - ap.x, b.y - ap.y);
		groove(s, e - 0.045, 0.004, 0.002, aa);
		vec2 rv = vec2(mod(ap.x, 0.11) - 0.055, ap.y - b.y + 0.022);
		rivet(s, b.x - ap.x < 0.045 ? vec2(b.x - ap.x - 0.022, mod(ap.y + 0.055, 0.11) - 0.055) : rv, 0.011, aa);
#else
		// a painted fairground panel that has had its day: faded, a sheet riveted over the hole in it
		float d = sd_box(p, b - 0.05, 0.05);
		inlay(s, d, pal_b, aa);
		inlay(s, abs(d + 0.022) - 0.005, pal_c, aa);
		float o = sd_ell(p, vec2(0.28, 0.305));
		inlay(s, o, pal_c * 0.62, aa);
		inlay(s, abs(o + 0.016) - 0.004, pal_b, aa);
		inlay(s, max(emblem((p - vec2(0.0, 0.026)) / 0.185) * 0.185, 0.02 * (n3(vec3(p * 22.0, seed)) - 0.72)), pal_b, aa);
		worn(s, vec3(p * 1.2, seed * 3.1), min(b.x - ap.x, b.y - ap.y), mix(0.8, 0.35, smoothstep(0.03, -0.02, o)));
		vec2 q = spun(p - vec2(0.5, -0.17), 0.13);
		float m = sd_box(q, vec2(0.17, 0.12), 0.012);
		boss(s, m, 0.004, 0.003, vec3(0.6, 0.59, 0.56) * (0.8 + 0.25 * n3(vec3(q * vec2(9.0, 60.0), 2.0))), aa);
		if (m < 0.0) {
			s.metal = 0.6;
			s.rough = 0.45;
			vec2 rq = vec2(abs(abs(q.x) - 0.075) - 0.075, abs(q.y) - 0.105);
			rivet(s, rq, 0.009, aa);
		}
#endif
		return;
	}
	if (design == WALL_IN) {
#if LOOK == 2
		// riveted scales of iron, a strap across
		iron(s, vec3(p, seed + 4.0), fine);
		vec2 g = p / vec2(0.17, 0.13);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = fract(g) - vec2(0.5, 1.0);
		f *= vec2(0.17, 0.13);
		float tip = abs(f.x) * 0.95 - f.y - 0.152;
		groove(s, tip, 0.006, 0.004, aa);
		s.c *= 0.75 + 0.4 * smoothstep(-0.13, 0.0, tip * -1.0 - 0.13);
		rivet(s, f + vec2(0.0, 0.05), 0.01, aa);
#elif LOOK == 3
		s.c = pal_b * 0.85;
		vec2 g = vec2(mod(p.x, 0.19) - 0.095, p.y);
		groove(s, abs(g.x) - 0.095, 0.004, 0.003, aa);
		s.c = timber(s.c, vec2(g.x, p.y), floor(p.x / 0.19) + 11.0, s.h, fine);
		worn(s, vec3(p * 1.4, 7.0), b.y - ap.y, 0.6);
#else
		// buttoned upholstery in a gilt frame
		inlay(s, sd_box(p, b - 0.03, 0.03), pal_b, aa);
		quilt(s, p, 0.155, aa);
		float d = sd_box(p, b - 0.03, 0.03);
		if (d > -0.004) {
			s.gold = 0.0;
			s.h = 0.0;
			s.sh = 1.0;
		}
#endif
		moulding(s, p, b, 0.03, LOOK == 3 ? 0.02 : 0.034, LOOK == 3 ? 0.0 : 0.026, 0.006, aa);
		return;
	}
	if (design == VALANCE) {
		// hangs all round the canopy: b.x half a side, cut to shape along its lower edge
		float lobes = round(b.x * 2.0 / 0.2);
		float L = b.x * 2.0 / lobes;
		float id = floor(p.x / L + (mod(lobes, 2.0) < 0.5 ? 0.0 : 0.5));
		float x = p.x - (id + (mod(lobes, 2.0) < 0.5 ? 0.5 : 0.0)) * L;
#if LOOK == 0 || LOOK == 3
		float yc = -b.y + L * 0.5;
		float d = length(vec2(x, min(p.y - yc, 0.0))) - L * 0.5;
		bool odd = mod(id, 2.0) > 0.5;
		if (odd) {
			s.c = pal_b;
		}
		s.sh *= 0.78 + 0.22 * smoothstep(L * 0.5, L * 0.3, abs(x));
		s.h += 0.004 * cos(x / L * 6.2831853);
#if LOOK == 0
		vec2 q = vec2(x, p.y + b.y - 0.085);
		float fl = min(leaf(q, 1.5708, 0.055, 0.013), min(leaf(vec2(abs(q.x), q.y), 0.75, 0.045, 0.011), length(q) - 0.011));
		raised(s, fl, 0.003, 0.008, aa);
		raised(s, abs(d + 0.013) - 0.008, 0.004 * mix(0.8, 0.5 + 0.5 * abs(cos(atan(x, p.y - yc) * 16.0)), fine), 0.008, aa);
		raised(s, abs(p.y - b.y + 0.052) - 0.011, 0.005 * mix(0.8, 0.55 + 0.45 * sin((p.x + p.y) * 6.2831853 / 0.022), fine), 0.011, aa);
		if (b.x > 0.9) {
			float o = length(p - vec2(0.0, -0.002)) - 0.1;
			inlay(s, o, pal_c, aa);
			raised(s, abs(o) - 0.01, 0.006, 0.01, aa);
			raised(s, emblem((p - vec2(0.0, 0.004)) / 0.079) * 0.079, 0.005, 0.01, aa);
			d = min(d, o);
		}
#else
		// (one lobe torn off, holes, a darn)
		inlay(s, abs(d + 0.012) - 0.005, pal_c, aa);
		inlay(s, abs(p.y - b.y + 0.05) - 0.007, pal_c, aa);
		float gone = hh(vec3(id, b.x * 9.0, seed));
		if (gone > 0.86) {
			d = max(d, yc + 0.03 + 0.03 * n3(vec3(x * 30.0, 1.0, id)) - p.y);
		}
		d = max(d, 0.016 * step(0.45, gone) - length(vec2(x - 0.03, p.y + 0.045) * vec2(1.0, 0.8 + gone)));
		s.c *= 0.82 + 0.2 * n3(vec3(p * 14.0, seed));
		s.rough = 0.85;
#endif
		s.cut = d;
#elif LOOK == 1
		// cloud along the edge, gold stars on the blue over it
		float d = 9.0;
		float low = 9.0;
		for (int i = -1; i <= 1; i++) {
			float k = id + float(i);
			float r = L * (0.5 + 0.16 * hh(vec3(k, 3.0, b.x)));
			vec2 q = p - vec2((k + (mod(lobes, 2.0) < 0.5 ? 0.5 : 0.0)) * L, -b.y + r + 0.012 * hh(vec3(k, 5.0, b.x)));
			float one = length(q) - r;
			low = min(low, one);
			d = min(d, abs(one + 0.006) - 0.006 + (one > 0.0 ? 0.0 : 0.0));
		}
		vec3 cloud = mix(vec3(1.0, 0.995, 0.98), vec3(0.8, 0.88, 0.97), smoothstep(-b.y * 0.2, -b.y, p.y));
		boss(s, low, 0.012, 0.06, cloud, aa);
		raised(s, abs(low + 0.007) - 0.007, 0.006, 0.007, aa);
		vec2 q = vec2(x, p.y - b.y + 0.05);
		raised(s, star(q - vec2(L * 0.5 * (x > 0.0 ? 1.0 : -1.0), 0.0), 0.026, 5.0), 0.003, 0.008, aa);
		raised(s, abs(p.y - b.y + 0.018) - 0.007, 0.004, 0.007, aa);
		if (b.x > 0.9) {
			float o = length(p) - 0.1;
			inlay(s, o, vec3(0.99, 0.98, 0.95), aa);
			raised(s, abs(o) - 0.01, 0.006, 0.01, aa);
			raised(s, emblem((p - vec2(0.0, 0.004)) / 0.079) * 0.079, 0.005, 0.01, aa);
			low = min(low, o);
		}
		s.cut = p.y > 0.0 ? -1.0 : low;
#else
		// iron lambrequins, a glowing slot over each
		iron(s, vec3(p, seed + 2.0), fine);
		float d = max(abs(x) * 0.86 - (p.y + b.y) * 0.52, 0.0) - 0.0;
		d = abs(x) * 0.8 - (p.y + b.y + 0.0) * 0.62;
		d = min(d, max(abs(x) - L * 0.5, -p.y - 0.012));
		raised(s, abs(d + 0.012) - 0.006, 0.004, 0.006, aa);
		vec2 q = vec2(x, p.y - 0.018);
		float slot = max(length(vec2(abs(q.x) + 0.03, q.y)) - 0.052, -9.0);
		sunk(s, slot, 0.006, aa);
		lit_slot(s, slot, aa);
		raised(s, abs(slot - 0.003) - 0.004, 0.003, 0.004, aa);
		rivet(s, vec2(L * 0.5 - abs(x), p.y - 0.05), 0.01, aa);
		raised(s, abs(p.y - b.y + 0.028) - 0.008, 0.004, 0.008, aa);
		if (b.x > 0.9) {
			float o = ap.x * 0.8 + ap.y * 0.75 - 0.105;
			boss(s, o, 0.005, 0.006, vec3(0.42, 0.04, 0.035), aa);
			raised(s, abs(o) - 0.008, 0.006, 0.008, aa);
			raised(s, emblem((p - vec2(0.0, 0.004)) / 0.07) * 0.07, 0.005, 0.01, aa);
			d = min(d, o);
		}
		s.cut = d;
#endif
		return;
	}
	if (design == CEILING) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float lit = exp(-r * r / 0.22);
#if LOOK == 0
		s.c = mix(pal_c, vec3(0.45, 0.66, 0.92), smoothstep(0.85, 0.15, r));
		raised(s, max(abs(sin(a * 4.0)) * r / 4.0 - 0.009, 0.3 - r), 0.005, 0.009, aa);
		raised(s, abs(sd_ell(p, vec2(0.36, 0.3))) - 0.012, 0.006, 0.012, aa);
		raised(s, max(rosette(p, 0.27, 12.0), 0.13 - r), 0.007, 0.03, aa);
		raised(s, max(flourish(spun(ap - b + 0.05, 3.9) + vec2(0.0, 0.0), 0.05), 0.0), 0.004, 0.008, aa);
#elif LOOK == 1
		s.c = mix(vec3(0.3, 0.52, 0.86), vec3(0.76, 0.89, 1.0), smoothstep(0.85, 0.1, r));
		vec2 g = p / 0.16;
		vec2 i = floor(g);
		vec2 o = 0.25 + 0.5 * vec2(hh(vec3(i, 4.0)), hh(vec3(i, 5.0)));
		float sz = 0.014 + 0.016 * hh(vec3(i, 6.0));
		if (r > 0.36) {
			raised(s, star((fract(g) - o) * 0.16, sz, 5.0), 0.003, 0.006, aa);
		}
		float ray = cos(a * 24.0);
		raised(s, max((0.35 - ray) * 0.02, max(r - 0.3 - 0.05 * step(0.0, cos(a * 12.0)), 0.17 - r)), 0.004, 0.006, aa);
		raised(s, abs(r - 0.17) - 0.014, 0.007, 0.014, aa);
#elif LOOK == 2
		iron(s, vec3(p, 9.0), fine);
		raised(s, max(abs(sin(a * 4.0)) * r / 4.0 - 0.011, 0.12 - r), 0.007, 0.011, aa);
		float web = abs(mod(r - 0.05 * abs(sin(a * 4.0)), 0.17) - 0.085) - 0.006;
		raised(s, max(web, 0.15 - r), 0.005, 0.006, aa);
#else
		s.c = timber(pal_b * 0.8, vec2(mod(p.y, 0.16) - 0.08, p.x), floor(p.y / 0.16) + 40.0, s.h, fine);
		groove(s, abs(mod(p.y, 0.16) - 0.08) - 0.08, 0.004, 0.004, aa);
		float damp = smoothstep(0.56, 0.62, n3(vec3(p * 2.6, 2.0)) * 0.8 + n3(vec3(p * 11.0, 2.0)) * 0.2);
		s.c *= mix(vec3(1.0), vec3(0.74, 0.64, 0.52), damp * 0.7);
#endif
		moulding(s, p, b, 0.0, 0.035, LOOK == 3 ? 0.0 : 0.028, 0.007, aa);
		if (seed > 0.0) {      // (the lamp's light; a cabin's belly is this too, without one)
			s.glow += mix(lin(s.c) * 0.75 * lit, lin(bright) * (0.1 + 0.8 * lit), s.gold) * pal_e * s.sh;
		}
		return;
	}
	if (design == FLOOR) {
		float e = min(b.x - ap.x, b.y - ap.y);
#if LOOK == 0
		// parquet: diamonds of two woods, a star let into the middle, a painted border between brass strips
		vec2 g = vec2(p.x + p.y, p.y - p.x) / 0.2;
		vec2 i = floor(g);
		vec2 f = (fract(g) - 0.5) * 0.2;
		bool odd = mod(i.x + i.y, 2.0) > 0.5;
		s.c = timber(odd ? vec3(0.8, 0.58, 0.34) : vec3(0.5, 0.29, 0.15), odd ? f.yx : f, i.x * 3.0 + i.y * 7.0, s.h, fine);
		s.h *= 0.35;       // (waxed)
		s.rough = 0.55;
		groove(s, 0.1 - max(abs(f.x), abs(f.y)), 0.0015, 0.0008, aa);
		float d = 0.0;
		float r = length(p);
		inlay(s, r - 0.36, vec3(0.32, 0.17, 0.09) * (0.85 + 0.2 * n3(vec3(p * vec2(12.0, 90.0), 1.0))), aa);
		inlay(s, star(p, 0.33, 8.0), pal_c, aa);
		inlay(s, star(spun(p, 0.3927), 0.24, 8.0), pal_b, aa);
		inlay(s, r - 0.075, s.c * 0.0 + vec3(0.72, 0.12, 0.1), aa);
		inlay(s, abs(r - 0.36) - 0.006, bright, aa);
		inlay(s, e - 0.1, pal_c, aa);
		vec2 q = e == b.x - ap.x ? vec2(p.y, e) : vec2(p.x, e);
		inlay(s, max(abs(abs(mod(q.x, 0.12) - 0.06) + abs(q.y - 0.05) - 0.03) - 0.005, -9.0), pal_b, aa);
		inlay(s, abs(e - 0.1) - 0.005, bright, aa);
#elif LOOK == 1
		// pale marble: a halo and its rays let into it, cloud round the edge
		float vein = abs(n3(vec3(p * 3.1, 2.0)) + 0.5 * n3(vec3(p * 9.0, 5.0)) - 0.75);
		s.c = mix(vec3(0.96, 0.95, 0.93), vec3(0.78, 0.82, 0.88), smoothstep(0.09, 0.0, vein) * 0.8);
		float r = length(p);
		float a = atan(p.y, p.x);
		float ray = max((0.45 - cos(a * 16.0)) * r * 0.05, max(0.3 - r, r - 0.5 - 0.1 * step(0.0, cos(a * 8.0))));
		inlay(s, r - 0.25, vec3(0.62, 0.8, 0.97), aa);
		inlay(s, ray, vec3(0.62, 0.8, 0.97), aa);
		raised(s, abs(r - 0.27) - 0.016, 0.001, 0.016, aa);
		raised(s, star(p, 0.19, 8.0), 0.001, 0.01, aa);
		vec2 q = e == b.x - ap.x ? vec2(p.y, e) : vec2(p.x, e);
		float puff = length(vec2(mod(q.x, 0.14) - 0.07, q.y - 0.03)) - 0.075;
		puff = min(puff, length(vec2(mod(q.x + 0.07, 0.14) - 0.07, q.y - 0.02)) - 0.055);
		inlay(s, min(puff, e - 0.05), vec3(0.62, 0.8, 0.97), aa);
		raised(s, abs(puff) - 0.005, 0.001, 0.005, aa);
		s.rough = 0.4;
#elif LOOK == 2
		// a grate: round holes between bars, coals a hand below it
		iron(s, vec3(p, 3.0), fine);
		vec2 g = p / 0.115;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = (fract(g) - 0.5) * 0.115;
		float hole = max(abs(f.x) + abs(f.y) * 0.62, abs(f.y) * 1.2) - 0.045;
		hole = max(hole, 0.13 - e);
		float o = sd_ell(p, vec2(0.36));
		hole = max(hole, 0.03 - o);
		float k = smoothstep(aa, -aa, hole);
		s.sh *= 1.0 - 0.35 * smoothstep(0.012, 0.0, hole) * (1.0 - k);
		s.c = mix(s.c, vec3(0.03, 0.015, 0.01), k);
		s.h = mix(s.h, -0.004, k);
		s.glow = vec3(k);     // (the coals are put in where the eye's line is known: below)
		raised(s, abs(o) - 0.012, 0.004, 0.012, aa);
		raised(s, emblem((p - vec2(0.0, 0.012)) / 0.29) * 0.29, 0.003, 0.012, aa);
		raised(s, abs(e - 0.11) - 0.008, 0.003, 0.008, aa);
		vec2 q = e == b.x - ap.x ? vec2(p.y, e) : vec2(p.x, e);
		rivet(s, vec2(mod(q.x, 0.14) - 0.07, q.y - 0.055), 0.011, aa);
#else
		// planks, one of them new, a tread plate screwed over the worst
		float n = floor(p.y / 0.16);
		vec2 q = vec2(p.y - (n + 0.5) * 0.16, p.x);
		s.c = timber(n == 1.0 ? vec3(0.76, 0.6, 0.4) : vec3(0.5, 0.42, 0.34), q, n + 60.0, s.h, fine);
		s.h *= 0.5;
		s.rough = 0.8;
		groove(s, 0.08 - abs(q.x), 0.005, 0.005, aa);
		rivet(s, vec2(abs(ap.x - 0.42) - 0.42, abs(q.x) - 0.045), 0.006, aa);
		s.c *= 0.85 + 0.25 * n3(vec3(p * 4.0, 3.0));
		vec2 m = spun(p - vec2(-0.32, -0.22), 0.05);
		float d = sd_box(m, vec2(0.34, 0.27), 0.02);
		boss(s, d, 0.004, 0.003, vec3(0.5, 0.49, 0.47), aa);
		if (d < 0.0) {
			vec2 t = spun(m, 0.7854) / 0.06;
			vec2 f = fract(t) - 0.5;
			bool odd = mod(floor(t.x) + floor(t.y), 2.0) > 0.5;
			f = odd ? f.yx : f;
			float bump = smoothstep(0.1, -0.05, abs(f.x) * 0.4 + abs(f.y) * 1.6 - 0.2);
			s.h += 0.0015 * bump;
			s.c *= 0.85 + 0.25 * bump;
			s.metal = 0.6;
			s.rough = 0.45;
			rivet(s, vec2(abs(abs(m.x) - 0.155) - 0.155, abs(m.y) - 0.245), 0.009, aa);
			worn(s, vec3(m * 1.3, 4.0), -d, 0.6);
		}
#endif
		return;
	}
	if (design == ROOF) {
#if LOOK == 2
		iron(s, vec3(p, 5.0), fine);
		vec2 g = vec2(p.x / 0.2, abs(p.y) / 0.17);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = (fract(g) - vec2(0.5, 0.0)) * vec2(0.2, 0.17);
		float tip = abs(f.x) * 0.8 + f.y - 0.17;
		groove(s, tip, 0.006, 0.005, aa);
		s.c *= 0.8 + 0.3 * smoothstep(-0.17, 0.0, tip);
		rivet(s, f - vec2(0.0, 0.05), 0.01, aa);
#elif LOOK == 3
		// corrugated sheets, one of them another
		float n = floor((p.x + 2.0) / 0.45);
		vec3 sheet = n == 5.0 ? vec3(0.62, 0.61, 0.58) : s.c;
		s.c = sheet * (0.9 + 0.14 * hh(vec3(n, 2.0, 1.0)));
		float w = sin(p.x * 6.2831853 / 0.075);
		s.h += 0.006 * w * smoothstep(0.04, 0.012, aa);
		s.sh *= 0.86 + 0.14 * w;
		groove(s, abs(mod(p.x + 2.0, 0.45) - 0.225) - 0.225, 0.004, 0.003, aa);
		rivet(s, vec2(mod(p.x, 0.15) - 0.075, abs(abs(p.y) - 0.4) - 0.28), 0.009, aa);
		worn(s, vec3(p, 13.0), b.y - ap.y, 0.85);
#else
		// striped cloth (or enamelled leaf) between gilt battens
		float w = b.x * 2.0 / 9.0;
		float n = floor((p.x + b.x) / w);
		float x = mod(p.x + b.x, w) - w * 0.5;
		if (mod(n, 2.0) > 0.5) {
			s.c = pal_b;
		}
		s.sh *= 0.86 + 0.14 * smoothstep(w * 0.5, w * 0.25, abs(x));
		if (n > 0.5 || x > 0.0) {
			raised(s, w * 0.5 - abs(x) - 0.007, 0.003, 0.007, aa);
		}
#endif
		moulding(s, p, b, 0.0, 0.028, 0.0, 0.004, aa);
		return;
	}
	if (design == BRACKET) {
		// from a post up to the roof: p from the corner between them, x out along the roof, y down the post; the rest is cut away
		float w = max(0.0075, aa * 0.7);
		float R = b.x;
		float d = min(p.x, p.y) - w * 1.3;
#if LOOK == 0
		d = min(d, abs(length(p - vec2(R)) - R * 0.86) - w);
		d = min(d, volute(vec2(p.y, p.x) - vec2(R * 0.27), R * 0.2));
#elif LOOK == 1
		d = min(d, abs(length(p - vec2(R)) - R * 0.86) - w);
		d = min(d, abs(length(p - vec2(R * 0.24)) - R * 0.17) - w);
#elif LOOK == 2
		// a horn, from the post up to the roof; a stud in the corner
		d = min(d, max(length(p - vec2(R)) - R * 0.98, R * 0.78 - length(p - vec2(R * 1.08, R * 0.98))));
		d = min(d, length(p - vec2(R * 0.2)) - 0.017);
#else
		d = min(d, abs(p.x + p.y - R * 0.86) * 0.7 - w * 1.2);
#endif
		s.gold = LOOK == 3 ? 0.0 : 1.0;
		s.h = 0.004 * sqrt(clamp(-d / 0.009, 0.0, 1.0));
		s.cut = max(d, max(p.x, p.y) - R);
#if LOOK == 3
		worn(s, vec3(p * 2.0, seed), 0.02, 0.7);
#endif
		return;
	}
	if (design == RING) {
		// p.x along the rim, a lamp in the middle of every b.x * 2
		float x = mod(p.x, b.x * 2.0) - b.x;
		float id = floor(p.x / (b.x * 2.0));
		vec2 q = vec2(x, p.y);
		vec2 g = vec2(b.x - abs(x), p.y);      // from half way to the next lamp
#if LOOK == 0
		raised(s, abs(ap.y - b.y + 0.02) - 0.004, 0.002, 0.004, aa);
		float d = abs(g.x) * 0.42 + abs(g.y) - 0.055;
		inlay(s, d, vec3(0.78, 0.13, 0.12), aa);
		raised(s, abs(d) - 0.007, 0.004, 0.007, aa);
		raised(s, length(g) - 0.013, 0.005, 0.013, aa);
		raised(s, leaf(vec2(abs(q.x) - 0.066, abs(q.y)), 0.45, 0.075, 0.015), 0.004, 0.01, aa);
#elif LOOK == 1
		for (int k = 0; k < 3; k++) {
			float t = float(k);
			raised(s, leaf(vec2(abs(q.x) - 0.06, q.y + 0.012 - 0.014 * t), 0.42 - 0.3 * t, 0.15 - 0.026 * t, 0.019), 0.005, 0.014, aa);
		}
		raised(s, star(g, 0.042, 4.0), 0.004, 0.012, aa);
		raised(s, abs(ap.y - b.y + 0.018) - 0.0045, 0.002, 0.0045, aa);
#elif LOOK == 2
		iron(s, lp, fine);
		float fl = min(leaf(vec2(abs(q.x) - 0.05, q.y), 0.0, 0.17, 0.028), leaf(vec2(abs(q.x) - 0.045, abs(q.y)), 0.62, 0.09, 0.015));
		raised(s, fl, 0.004, 0.012, aa);
		float slot = abs(g.x) + abs(g.y) * 0.8 - 0.026;
		lit_slot(s, slot, aa);
		raised(s, abs(slot - 0.004) - 0.005, 0.003, 0.005, aa);
		rivet(s, vec2(mod(x, b.x * 0.25) - b.x * 0.125, ap.y - b.y + 0.022), 0.0095, aa);
#else
		inlay(s, abs(ap.y - b.y + 0.03) - 0.007, pal_b, aa);
		groove(s, g.x * step(0.7, hh(vec3(id + (x > 0.0 ? 1.0 : 0.0), 3.0, seed))) + 0.0001, 0.003, 0.002, aa);
		worn(s, lp, b.y - ap.y, 0.75);
		rivet(s, vec2(abs(abs(g.x) - 0.045), ap.y - 0.05), 0.011, aa);
#endif
		// the lamp's collar
		float r = length(q);
		inlay(s, r - 0.05, pal_d, aa);
		raised(s, abs(r - 0.055) - 0.011, 0.007, 0.011, aa);
		s.glow += pal_e * 0.35 * exp(-max(r - 0.05, 0.0) / 0.03) * (1.0 - s.gold) * step(0.05, r);
		return;
	}
	if (design == FRET) {
		// the open work between a ring and its hoop: p.x along it, b.x half of what repeats, p.y outward
		float w = max(0.0125, aa * 0.75);
		float x = mod(p.x, b.x * 2.0) - b.x;
		float id = floor(p.x / (b.x * 2.0));
		vec2 q = vec2(abs(x), p.y);
		float R = b.y;
#if LOOK == 0
		// a pair of scrolls back to back, a stay between each pair and the next
		float d = b.x - q.x - w;
		vec2 v = vec2(q.x - b.x * 0.5, p.y);
		d = min(d, max(s_scroll(v * vec2(-1.0, 1.0), R * 0.485), -9.0));
		float r = length(vec2(q.x, p.y)) ;
		d = min(d, abs(r - R * 0.26) - w * 0.8);
		d = min(d, max(q.x - w * 0.8, R * 0.26 - ap.y));
		d = min(d, leaf(q - vec2(0.0, R * 0.26), 0.9, R * 0.5, R * 0.09));
		d = min(d, leaf(q - vec2(0.0, -R * 0.26), -0.9, R * 0.5, R * 0.09));
#elif LOOK == 1
		// halos side by side, rays between them
		float r = length(vec2(x, p.y));
		float d = abs(r - R * 0.95) - w * 1.1;
		d = min(d, abs(r - R * 0.42) - w * 0.9);
		float a = mod(atan(p.y, x) + 0.3927, 0.7854) - 0.3927;
		d = min(d, max(abs(a) * r - w * 0.7, max(R * 0.42 - r, r - R * 0.95)));
		d = min(d, abs(length(q - vec2(b.x, 0.0)) - (b.x - R) - 0.012) - w * 0.8);
		d = min(d, max(b.x - q.x - w * 0.8, (b.x - R) + 0.012 - ap.y));
#elif LOOK == 2
		// pairs of lancets, a ring in the head of each, points standing on the hoop between
		float d = b.x - q.x - w * 1.2;
		vec2 v = vec2(abs(q.x - b.x * 0.5), p.y);
		d = min(d, max(abs(length(v - vec2(-b.x * 0.3, -R * 0.1)) - b.x * 0.8) - w, -R * 0.1 - p.y));
		d = min(d, max(b.x * 0.5 - v.x - w * 0.8, p.y + R * 0.1));
		d = min(d, q.x - w);
		d = min(d, abs(length(v - vec2(0.0, R * 0.12)) - R * 0.2) - w * 0.8);
		d = min(d, max(v.x * 0.95 + (p.y + R * 0.3) * 0.12, v.x - 0.4) - 0.012 + step(p.y, -R) * 9.0 + step(-R * 0.1, p.y) * 9.0);
#else
		// a plain cross in every bay: one arm of some of them gone, one mended with a rod
		float gone = hh(vec3(id, 1.0, seed));
		float d = b.x - q.x - w * 1.2;
		float one = sd_seg(vec2(x, p.y), vec2(-b.x, -R), vec2(b.x, R)) - w;
		float two = sd_seg(vec2(x, p.y), vec2(-b.x, R), vec2(b.x, -R)) - (gone < 0.2 ? w * 0.55 : w);
		d = min(d, one);
		if (gone < 0.82) {
			d = min(d, two);
		}
		d = min(d, length(vec2(x, p.y)) - 0.055);
#endif
		s.gold = LOOK == 3 ? 0.0 : (LOOK == 2 ? 0.35 : 1.0);
		s.h = 0.006 * sqrt(clamp(-d / w, 0.0, 1.0));
		s.sh *= 0.7 + 0.3 * smoothstep(0.0, w * 0.6, -d);
#if LOOK == 2
		iron(s, lp, fine);
#elif LOOK == 3
		worn(s, lp, 0.02, 0.7);
#endif
		s.cut = max(d, -9.0);
		s.full = min(1.0, 0.021 / (aa * 0.75));   // (its lines never get thinner than a pixel: they grow fainter instead)
		return;
	}
	if (design == LEG) {
		// a face of a leg: p.x across it, p.y along it from its foot
		float y = p.y;
		float cell = mod(y, 1.3) - 0.65;
		s.rough = 0.56;
#if LOOK == 0
		float d = sd_box(vec2(p.x, cell), vec2(b.x - 0.022, 0.5), b.x - 0.022);
		inlay(s, d, pal_c, aa);
		sunk(s, d, 0.003, aa);
		raised(s, abs(d) - 0.0055, 0.003, 0.0055, aa);
		raised(s, rosette(vec2(p.x, 0.65 - abs(cell)), 0.05, 8.0), 0.007, 0.03, aa);
		inlay(s, abs(p.x) + abs(cell) * 0.12 - 0.03, pal_b, aa);
#elif LOOK == 1
		float f = mod(p.x + 0.0175, 0.035) - 0.0175;
		float in_run = step(abs(cell), 0.56);
		s.h -= 0.006 * in_run * sqrt(max(0.0, 1.0 - f * f / 0.00022));
		s.sh *= 1.0 - 0.28 * in_run * smoothstep(0.013, 0.0, abs(f));
		raised(s, abs(abs(cell) - 0.6) - 0.014, 0.006, 0.014, aa);
		raised(s, abs(length(vec2(p.x, 0.65 - abs(cell))) - 0.026) - 0.008, 0.005, 0.008, aa);
#elif LOOK == 2
		iron(s, lp, fine);
		float c2 = mod(y, 0.34) - 0.17;
		float in_w = b.x - 0.034;
		float open = max(ap.x - in_w, abs(c2) - 0.15);
		float lat = abs(abs(p.x) - abs(c2) * in_w / 0.15) * 0.92 - 0.011;
		float hole = max(open, -lat);
		sunk(s, hole, 0.008, aa);
		s.c *= 1.0 - 0.6 * smoothstep(aa, -aa, hole);
		s.glow += vec3(1.0, 0.24, 0.03) * 0.28 * smoothstep(0.0, -0.03, hole) * smoothstep(3.6, 0.3, y);
		rivet(s, vec2(ap.x - b.x + 0.017, mod(y, 0.085) - 0.0425), 0.0085, aa);
#else
		vec2 rq = vec2(ap.x - b.x + 0.022, mod(y, 0.17) - 0.085);
		float m = floor(y / 1.3);
		float mend = step(0.55, hh(vec3(m, seed, 4.0)));
		float d = sd_box(vec2(p.x, cell + 0.2), vec2(b.x - 0.004, 0.16), 0.008);
		worn(s, lp * 1.3, b.x - ap.x, 0.8);
		if (mend > 0.5) {
			boss(s, d, 0.004, 0.003, vec3(0.52, 0.5, 0.47), aa);
			rivet(s, vec2(ap.x - b.x + 0.03, abs(cell + 0.2) - 0.12), 0.011, aa);
		} else {
			rivet(s, rq, 0.009, aa);
		}
#endif
		return;
	}
	if (design == APRON) {
		// the board along the deck's edge: p.x along it, cut to shape below
		float n = max(1.0, round(b.x * 2.0 / 0.5));
		float L = b.x * 2.0 / n;
		float id = floor((p.x + b.x) / L);
		float x = mod(p.x + b.x, L) - L * 0.5;
		float up = p.y + b.y;
#if LOOK == 0
		float d = max(sd_box(vec2(x, p.y - 0.012), vec2(L * 0.5 - 0.02, b.y - 0.045), 0.02), 0.03 - length(vec2(abs(x) - L * 0.5 + 0.02, abs(p.y - 0.012) - b.y + 0.045)));
		inlay(s, d, pal_c, aa);
		raised(s, abs(d) - 0.005, 0.003, 0.005, aa);
		raised(s, flourish(vec2(abs(x) - 0.03, p.y - 0.012), 0.043), 0.004, 0.007, aa);
		raised(s, rosette(vec2(x, p.y - 0.012), 0.034, 6.0), 0.006, 0.018, aa);
		float k = mod(x, L / 5.0) - L * 0.1;
		s.cut = max(-9.0, length(vec2(k, min(up - L * 0.1, 0.0))) - L * 0.1);
		raised(s, abs(s.cut + 0.006) - 0.004, 0.002, 0.004, aa);
#elif LOOK == 1
		float low = 9.0;
		for (int i = -1; i <= 1; i++) {
			float k = floor(p.x / 0.13) + float(i);
			float r = 0.13 * (0.5 + 0.2 * hh(vec3(k, 1.0, 8.0)));
			low = min(low, length(p - vec2((k + 0.5) * 0.13, -b.y + r)) - r);
		}
		s.c = vec3(0.62, 0.8, 0.97);
		boss(s, low, 0.01, 0.05, vec3(0.99, 0.985, 0.97), aa);
		raised(s, abs(low + 0.006) - 0.006, 0.004, 0.006, aa);
		raised(s, abs(length(vec2(x, p.y - 0.052)) - 0.026) - 0.007, 0.004, 0.007, aa);
		s.cut = p.y > 0.0 ? -1.0 : low;
#elif LOOK == 2
		iron(s, vec3(p, 6.0), fine);
		float k = mod(x, L / 4.0) - L * 0.125;
		float d = abs(k) * 0.85 - up * 0.5;
		d = min(d, 0.075 - up);
		raised(s, abs(d + 0.009) - 0.005, 0.003, 0.005, aa);
		float slot = max(length(vec2(abs(k) + 0.022, p.y - 0.045)) - 0.04, -9.0);
		lit_slot(s, slot, aa);
		raised(s, abs(slot - 0.003) - 0.004, 0.003, 0.004, aa);
		s.cut = d;
#else
		s.c = timber(s.c, vec2(p.y, p.x), 77.0 + b.x, s.h, fine);
		worn(s, vec3(p * 1.2, 6.0), b.y - ap.y, 0.6);
		rivet(s, vec2(abs(x) - L * 0.5 + 0.04, abs(p.y - 0.01) - 0.05), 0.007, aa);
		float k = mod(x, L / 5.0) - L * 0.1;
		float lobe = length(vec2(k, min(up - L * 0.1, 0.0))) - L * 0.1;
		s.cut = lobe;
		if (hh(vec3(floor((p.x + b.x) / (L / 5.0)), b.x, 2.0)) > 0.8) {
			s.cut = max(lobe, 0.055 + 0.02 * n3(vec3(p.x * 40.0, 1.0, 1.0)) - up);
		}
#endif
		return;
	}
	if (design == MEDAL) {
		// the disc before the hub (the sign on it stands out as a shape of its own)
		float r = length(p);
		float a = atan(p.y, p.x);
#if LOOK == 0
		s.c = mix(s.c * 1.25, s.c * 0.7, smoothstep(0.1, 0.62, r));
		float ray = abs(mod(a, 0.2618) - 0.1309) * r;
		groove(s, ray - 0.004, 0.004, 0.0015, aa);
		raised(s, star(spun(p, 0.0), 0.0, 5.0) + 9.0, 0.0, 0.01, aa);
		vec2 q = spun(p, floor(a / 0.3927 + 0.5) * 0.3927) - vec2(0.565, 0.0);
		raised(s, star(q.yx, 0.034, 5.0), 0.004, 0.01, aa);
#elif LOOK == 1
		s.c = mix(vec3(0.95, 0.98, 1.0), s.c, smoothstep(0.05, 0.6, r));
		float ray = cos(a * 18.0);
		inlay(s, max((0.1 - ray) * 0.05, 0.2 - r), mix(s.c, vec3(1.0, 0.97, 0.85), 0.55), aa);
		float puff = 9.0;
		for (int i = 0; i < 3; i++) {
			float t = float(i);
			puff = min(puff, length(vec2(abs(p.x) - 0.14 - 0.17 * t, p.y + 0.6 - 0.1 * t)) - 0.13 + 0.012 * t);
		}
		boss(s, puff, 0.012, 0.06, vec3(1.0, 0.995, 0.98), aa);
#elif LOOK == 2
		iron(s, vec3(p, 3.0), fine);
		s.c *= 0.75;
		float turn = mod(a + (0.66 - r) * 0.9, 6.2831853) / 0.4487990;      // (fourteen, each bent over a little)
		float t = fract(turn);
		float high = mod(floor(turn), 2.0) < 0.5 ? 0.165 : 0.105;
		float tongue = 0.63 - high * pow(max(1.0 - abs(2.0 * t - 1.0), 0.0), 1.5) - r;
		float d = tongue * 0.62;
		sunk(s, d, 0.01, aa);
		float k = smoothstep(aa, -aa, d);
		float beat = 0.85 + 0.15 * sin(clock * 1.2566371 + floor(turn) * 2.4);
		s.c = mix(s.c, vec3(0.12, 0.03, 0.02), k);
		s.glow = mix(s.glow, (vec3(0.55, 0.06, 0.005) + vec3(0.65, 0.29, 0.03) * smoothstep(0.0, 0.075, -d)) * beat, k);
		s.glow += vec3(0.35, 0.035, 0.003) * smoothstep(0.09, 0.0, d) * (1.0 - k);
		raised(s, abs(d - 0.004) - 0.0055, 0.005, 0.0055, aa);
#else
		float ray = abs(mod(a, 0.5236) - 0.2618) * r;
		inlay(s, ray - 0.13 * r, pal_c * 0.8, aa);
		worn(s, vec3(p * 1.1, 2.0), 0.7 - r, 0.85);
#endif
		return;
	}
	if (design == FLANGE) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float step_a = 6.2831853 / 16.0;
		vec2 q = spun(p, floor(a / step_a + 0.5) * step_a);
#if LOOK == 2
		iron(s, vec3(p, 8.0), fine);
#endif
		float d = leaf(q - vec2(0.42, 0.0), 0.0, 0.3, 0.05);
		if (LOOK == 3) {
			inlay(s, d, pal_b, aa);
			worn(s, vec3(p, 21.0), b.x - r, 0.8);
		} else {
			raised(s, d, 0.006, 0.03, aa);
		}
		rivet(s, q - vec2(0.79, 0.0), 0.018, aa);
		raised(s, abs(r - 0.745) - 0.008, 0.004, 0.008, aa);
		return;
	}
	if (design == ARCH) {
		// between two posts over a cabin's end wall: p.y down from the roof, the opening cut out of it
		float w = max(0.008, aa * 0.7);
		float y = b.y - p.y;           // from the top down
#if LOOK == 0
		vec2 q = vec2(ap.x, y);
		float edge = sd_ell(q - vec2(0.0, b.y * 2.0), vec2(b.x, b.y * 1.72));
		float d = abs(edge) - w * 1.2;
		d = min(d, volute(vec2(b.x - 0.085 - q.x, 0.085 - q.y), 0.066));
		d = min(d, volute(vec2(b.x - 0.235 - q.x, 0.055 - q.y), 0.043));
		d = min(d, y - w);
		d = max(d, -edge - w * 1.2);
#elif LOOK == 1
		float L = b.x * 2.0 / 3.0;
		float x = mod(p.x + b.x, L) - L * 0.5;
		float edge = sd_ell(vec2(x, y - b.y * 2.0), vec2(L * 0.5 - 0.012, b.y * 1.55));
		float d = abs(edge) - w * 1.2;
		float r = length(vec2(L * 0.5 - abs(x), y - 0.052));
		d = min(d, abs(r - 0.036) - w * 0.8);
		d = min(d, y - w);
		d = max(d, -edge - w * 1.2);
		d = min(d, length(vec2(L * 0.5 - abs(x), y - b.y * 2.0 + 0.026)) - 0.017);
#elif LOOK == 2
		float L = b.x * 2.0 / 4.0;
		float x = mod(p.x + b.x, L) - L * 0.5;
		float edge = length(vec2(abs(x) + L * 0.2, max(b.y * 2.0 - y, 0.0) * 1.25)) - L * 0.7;
		float d = abs(edge) - w * 1.2;
		d = min(d, L * 0.5 - abs(x) - w);
		d = min(d, y - w * 1.5);
		d = min(d, abs(length(vec2(L * 0.5 - abs(x), y - 0.05)) - 0.03) - w * 0.8);
		d = max(d, -edge - w * 1.2);
		vec2 drop = vec2(L * 0.5 - abs(x), y - b.y * 2.0 + 0.06);
		d = min(d, max(drop.x * 0.95 + abs(drop.y) * 0.32 - 0.018, abs(drop.y) - 0.058));
#else
		float d = abs(y - 0.03) - 0.02;
#endif
		s.gold = LOOK == 3 ? 0.0 : 1.0;
		s.h = 0.004 * sqrt(clamp(-d / w, 0.0, 1.0));
		s.cut = d;
#if LOOK == 3
		worn(s, vec3(p, seed), 0.02, 0.7);
#endif
		return;
	}
}
"""

# ---------------------------------------------------------------- the belt's panels
const BELT := """
#define OPEN_WORK false
#define BAY_SIGN 0
#define BAY_WINDOW 1
#define BAY_ARROWS 2
#define ISLAND 3
#define PLINTH 4
#define PORT 5

float arrows(vec2 p, float r) {   // three chevrons toward +x, `r` high either way
	float x = p.x + 0.0;
	float d = 9.0;
	for (int i = -1; i <= 1; i++) {
		vec2 q = vec2(x - float(i) * r * 1.15 + abs(p.y) * 0.72, p.y);
		d = min(d, max(abs(q.x - r * 0.3) - r * 0.26, abs(p.y) - r));
	}
	return d * 0.82;
}

void panel(inout Surf s, vec2 p, vec2 b, int design, float seed, float aa, float fine) {
	vec2 ap = abs(p);
	float u = min(b.y / 0.2, 1.0);        // (a low belt has small signs)
	if (design == ISLAND) {
		// p in the island's own plan, b: half its straight part, half its breadth; its ends are half circles
		vec2 q = vec2(max(ap.x - b.x, 0.0), p.y);
		float e = b.y - length(q);           // from its edge
		float way = ap.x < b.x ? p.x : b.x * sign(p.x) + sign(p.x) * atan(q.x, ap.y) * b.y;
		float n = max(1.0, floor((b.x * 2.0 + 0.6) / 2.3));     // round grates, a wheel turning under each
		float L = 2.0 * b.x / n;
		vec2 g = vec2(mod(p.x + b.x, L) - L * 0.5, p.y);
		if (ap.x > b.x) {
			g.x = 9.0;
		}
		float r = length(g);
		float R = min(0.43, b.y - 0.16);
		float hole = r - R;
		if (b.y < 0.42) {
			hole = 9.0;
		}
		float w = clamp(aa * 0.7, 0.009, 0.013);
		float a = atan(g.y, g.x);
#if LOOK == 0
		vec2 t = spun(p, 0.7854) / 0.085;
		vec2 f = fract(t) - 0.5;
		f = mod(floor(t.x) + floor(t.y), 2.0) > 0.5 ? f.yx : f;
		float bump = smoothstep(0.1, -0.05, abs(f.x) * 0.4 + abs(f.y) * 1.6 - 0.2);
		bump *= step(0.13, e) * step(0.09, hole);
		s.h += 0.0016 * bump;
		s.c *= 0.93 + 0.16 * bump;
		groove(s, min(L * 0.5 - abs(g.x), 1.0), 0.004, 0.003, aa);
		rivet(s, vec2(L * 0.5 - abs(g.x) - 0.045, mod(p.y, 0.2) - 0.1), 0.012, aa);
		// a yellow and black line along the edge
		float bar = abs(mod(way + e, 0.16) - 0.08) - 0.04;
		inlay(s, abs(e - 0.07) - 0.035, bright, aa);
		inlay(s, max(abs(e - 0.07) - 0.035, bar * 0.7), pal_d, aa);
		boss(s, abs(hole - 0.035) - 0.035, 0.003, 0.004, pal_c * 1.1, aa);
		rivet(s, spun(g, floor(a / 0.7854 + 0.5) * 0.7854) - vec2(R + 0.035, 0.0), 0.012, aa);
		float bars = abs(mod(g.y, 0.07) - 0.035) - w;
		bars = min(bars, abs(mod(g.x + 0.115, 0.23) - 0.115) - w * 1.3);
#elif LOOK == 1
		float vein = abs(n3(vec3(p * 2.3, 2.0)) + 0.5 * n3(vec3(p * 7.0, 5.0)) - 0.75);
		s.c = mix(vec3(0.97, 0.96, 0.94), vec3(0.8, 0.84, 0.9), smoothstep(0.1, 0.0, vein) * 0.8);
		vec3 blue = vec3(0.6, 0.78, 0.96);
		float puff = length(vec2(mod(way, 0.2) - 0.1, e - 0.035)) - 0.105;
		puff = min(puff, length(vec2(mod(way + 0.1, 0.2) - 0.1, e - 0.03)) - 0.075);
		inlay(s, puff, blue, aa);
		raised(s, abs(puff) - 0.005, 0.001, 0.005, aa);
		float ray = max((0.4 - cos(a * 16.0)) * r * 0.05, max(0.05 - hole, hole - 0.13 - 0.12 * step(0.0, cos(a * 8.0))));
		inlay(s, ray, blue, aa);
		vec2 gg = vec2(L * 0.5 - abs(g.x), p.y);
		if (ap.x < b.x) {
			raised(s, abs(length(gg) - 0.17) - 0.012, 0.001, 0.012, aa);
			raised(s, star(gg, 0.13, 8.0), 0.001, 0.01, aa);
		}
		raised(s, abs(hole - 0.022) - 0.02, 0.003, 0.02, aa);
		float bars = abs(mod(a + 0.2618, 0.5236) - 0.2618) * r - w;
		bars = min(bars, abs(r - R * 0.55) - w * 1.2);
		bars = min(bars, abs(length(spun(g, floor(a / 0.5236 + 0.5) * 0.5236) - vec2(R * 0.78, 0.0)) - R * 0.17) - w * 0.9);
#elif LOOK == 2
		// an iron grate over coals, end to end
		iron(s, vec3(p, 2.0), fine);
		vec2 k = p / 0.13;
		k.x += 0.5 * mod(floor(k.y), 2.0);
		vec2 f = (fract(k) - 0.5) * 0.13;
		float slot = max(max(abs(f.x) + abs(f.y) * 0.62, abs(f.y) * 1.2) - 0.05, 0.16 - e);
		slot = max(slot, 0.11 - hole);
		float kk = smoothstep(aa, -aa, slot);
		s.sh *= 1.0 - 0.35 * smoothstep(0.012, 0.0, slot) * (1.0 - kk);
		s.c = mix(s.c, vec3(0.03, 0.015, 0.01), kk);
		s.h = mix(s.h, -0.004, kk);
		s.glow = vec3(kk);
		raised(s, abs(e - 0.14) - 0.008, 0.003, 0.008, aa);
		rivet(s, vec2(mod(way, 0.17) - 0.085, e - 0.07), 0.015, aa);
		raised(s, abs(hole - 0.05) - 0.012, 0.003, 0.012, aa);
		float teeth = hole - 0.05 - 0.05 * (1.0 - abs(mod(a, 0.3927) - 0.19635) / 0.19635);
		raised(s, max(teeth, 0.05 - hole), 0.003, 0.012, aa);
		float bars = abs(mod(a + 0.3927, 0.7854) - 0.3927) * r - w * 1.2;
		bars = min(bars, abs(length(spun(g, floor(a / 0.7854 + 0.5) * 0.7854) - vec2(R * 1.02, 0.0)) - R * 0.56) - w);
		bars = min(bars, r - 0.05);
#else
		// boards and plates, whatever was at hand
		float m = floor((p.x + 0.35) / 1.15);
		vec2 q2 = vec2(p.x + 0.35 - (m + 0.5) * 1.15, p.y);
		float what = hh(vec3(m, 3.0, 1.0));
		if (what < 0.45) {
			float n2 = floor(p.x / 0.16);
			s.c = timber(mix(vec3(0.5, 0.42, 0.34), vec3(0.72, 0.58, 0.4), step(0.78, hh(vec3(n2, 8.0, 1.0)))), vec2(p.x - (n2 + 0.5) * 0.16, p.y), n2, s.h, fine);
			groove(s, 0.08 - abs(p.x - (n2 + 0.5) * 0.16), 0.006, 0.006, aa);
			rivet(s, vec2(abs(p.x - (n2 + 0.5) * 0.16) - 0.045, ap.y - b.y + 0.1), 0.007, aa);
		} else {
			s.c = mix(vec3(0.5, 0.48, 0.45), s.c, step(0.75, what));
			s.metal = 0.5;
			s.rough = 0.5;
			vec2 t = spun(p, 0.7854) / 0.085;
			vec2 f = fract(t) - 0.5;
			f = mod(floor(t.x) + floor(t.y), 2.0) > 0.5 ? f.yx : f;
			float bump = smoothstep(0.1, -0.05, abs(f.x) * 0.4 + abs(f.y) * 1.6 - 0.2);
			s.h += 0.0016 * bump;
			s.c *= 0.92 + 0.16 * bump;
			worn(s, vec3(p, 17.0), min(0.575 - abs(q2.x), e), 0.85);
			rivet(s, vec2(abs(q2.x) - 0.53, mod(p.y, 0.24) - 0.12), 0.012, aa);
		}
		groove(s, 0.575 - abs(q2.x), 0.005, 0.005, aa);
		boss(s, abs(hole - 0.03) - 0.03, 0.003, 0.004, vec3(0.42, 0.36, 0.31), aa);
		rivet(s, spun(g, floor(a / 1.0472 + 0.5) * 1.0472) - vec2(R + 0.03, 0.0), 0.012, aa);
		float bid = floor(g.y / 0.085);
		float bend = 0.03 * sin(g.x * 5.0) * step(0.7, hh(vec3(bid, 4.0, floor((p.x + b.x) / L))));
		float bars = abs(mod(g.y + bend, 0.085) - 0.0425) - w;
		if (hh(vec3(bid, 9.0, floor((p.x + b.x) / L))) > 0.85) {
			bars = 9.0;
		}
#endif
		if (hole < 0.0) {
			s.cut = bars;
			s.c = pal_c;
			s.gold = LOOK == 1 ? 1.0 : 0.0;
			s.sh = 1.0;
			s.glow = vec3(0.0);
			s.h = 0.004 * sqrt(clamp(-bars / w, 0.0, 1.0));
#if LOOK == 2
			iron(s, vec3(p, 1.0), fine);
#elif LOOK == 3
			worn(s, vec3(p, 1.0), 0.02, 0.8);
#endif
		}
		return;
	}
	if (design == PLINTH) {
		// the foot: p.x along it, p.y up
#if LOOK == 0
		float bar = abs(mod(p.x + p.y, 0.2) - 0.1) - 0.05;
		inlay(s, max(bar * 0.7, ap.y - b.y + 0.012), bright, aa);
#elif LOOK == 1
		float puff = length(vec2(mod(p.x, 0.17) - 0.085, p.y + b.y + 0.012)) - 0.075;
		puff = min(puff, length(vec2(mod(p.x + 0.085, 0.17) - 0.085, p.y + b.y + 0.02)) - 0.055);
		boss(s, puff, 0.008, 0.03, vec3(0.98, 0.98, 0.97), aa);
		raised(s, abs(puff) - 0.004, 0.003, 0.004, aa);
#elif LOOK == 2
		iron(s, lp, fine);
		rivet(s, vec2(mod(p.x, 0.14) - 0.07, p.y), 0.013, aa);
#else
		worn(s, lp, b.y - ap.y, 0.95);
#endif
		return;
	}
	// a bay of the side. Its plate first, then a sign, arrows, or an opening onto the works.
	float bs = 0.17 * u;                  // half the sign's height
	bool port = design == PORT;           // (an opening in a bend: narrower)
	bool open = design == BAY_WINDOW || port;
	float hole = 9.0;
	float bars = 9.0;
	float w = clamp(aa * 0.7, 0.0075, 0.018);
	vec2 o = vec2(port ? 0.22 : b.x - 0.1, b.y - 0.055 * u);     // half the opening
#if LOOK == 0
	groove(s, abs(sd_box(p, b - 0.03 * u, 0.03)) - 0.0, 0.006, 0.004, aa);
	s.h += 0.003 * smoothstep(0.0, -0.012, sd_box(p, b - 0.03 * u, 0.03));
	rivet(s, vec2(ap.x - b.x + 0.055, ap.y - b.y + 0.055 * u), 0.011, aa);
	if (open) {
		hole = sd_box(p, o, 0.05);
		boss(s, max(hole - 0.02, -hole), 0.006, 0.006, bright, aa);
		bars = abs(mod(p.x + 0.06, 0.12) - 0.06) - w;
		bars = min(bars, ap.y - w * 0.9);
	} else if (design == BAY_ARROWS) {
		float lou = sd_box(vec2(ap.x - b.x * 0.68, mod(p.y, 0.05 * u) - 0.025 * u), vec2(b.x * 0.17, 0.008 * u), 0.006);
		if (ap.y < b.y - 0.08 * u) {
			sunk(s, lou, 0.01, aa);
			s.c *= 1.0 - 0.55 * smoothstep(aa, -aa, lou);
		}
		inlay(s, arrows(p, 0.085 * u), bright, aa);
	} else {
		float r = length(p) - 0.16 * u;
		boss(s, r, 0.005, 0.01, pal_d * 1.6, aa);
		raised(s, abs(r) - 0.01, 0.006, 0.01, aa);
		boss(s, emblem((p - vec2(0.0, 0.014 * u)) / (0.11 * u)) * 0.11 * u, 0.004, 0.012, pal_b, aa);
		vec2 q = vec2(ap.x - b.x * 0.68, p.y);
		inlay(s, max(abs(q.x) - b.x * 0.17, abs(abs(p.y) - 0.03 * u) - 0.007 * u), bright, aa);
	}
#elif LOOK == 1
	// ivory: round arches of sky in gilt frames; clouds along the foot
	float N = open || design == BAY_ARROWS ? 3.0 : 5.0;
	float W = (b.x - 0.03) * 2.0 / N;
	float i = clamp(floor(p.x / W + 0.5), -(N - 1.0) * 0.5, (N - 1.0) * 0.5);
	vec2 q = vec2(p.x - i * W, p.y);
	float hw = W * 0.5 - 0.02;
	bool mid = N > 4.0 && ap.x < W * 1.5;
	if (mid) {
		q.x = p.x;
		hw = W * 1.5 - 0.02;
	}
	float rise = min(hw, b.y * 0.9);
	float top = b.y - 0.03 * u - rise;
	float d = q.y > top ? sd_ell(q - vec2(0.0, top), vec2(hw, rise)) : abs(q.x) - hw;
	d = max(d, -b.y + 0.04 * u - p.y);
	if (open) {
		hole = port && abs(i) > 0.5 ? 9.0 : d;
		if (hole > 8.0) {
			inlay(s, d, mix(vec3(0.93, 0.97, 1.0), pal_c, smoothstep(-b.y, b.y, p.y)), aa);
			sunk(s, d, 0.012, aa);
			raised(s, abs(length(q - vec2(0.0, 0.03 * u)) - 0.036 * u) - 0.0085, 0.005, 0.0085, aa);
		}
		bars = abs(q.x) - w;
		bars = min(bars, abs(length(q - vec2(0.0, top)) - hw * 0.52) - w);
		bars = min(bars, abs(p.y - top + hw * 0.52) - w + (abs(q.x) > hw ? 9.0 : 0.0));
	} else {
		inlay(s, d, mix(vec3(0.93, 0.97, 1.0), pal_c, smoothstep(-b.y, b.y, p.y)), aa);
		sunk(s, d, 0.012, aa);
		if (mid) {
			float ray = cos(atan(p.x, p.y) * 20.0);
			raised(s, max(d + 0.02, max(0.125 * u - length(p), (0.5 - ray) * 0.02)), 0.003, 0.004, aa);
			raised(s, emblem((p - vec2(0.0, 0.01 * u)) / (0.125 * u)) * 0.125 * u, 0.006, 0.014, aa);
		} else if (design == BAY_ARROWS) {
			raised(s, leaf(vec2(q.x - 0.1 * u, abs(p.y + 0.0)), 2.35, 0.16 * u, 0.03 * u), 0.005, 0.014, aa);
			raised(s, leaf(vec2(q.x - 0.02 * u, abs(p.y + 0.0)), 2.35, 0.13 * u, 0.026 * u), 0.005, 0.014, aa);
		} else {
			raised(s, abs(length(q - vec2(0.0, 0.03 * u)) - 0.036 * u) - 0.0085, 0.005, 0.0085, aa);
		}
	}
	raised(s, abs(d - 0.006) - 0.0085, 0.006, 0.0085, aa);
#elif LOOK == 2
	// iron: lancets with fire behind them
	iron(s, vec3(p, seed), fine);
	float N = 4.0;
	float W = (b.x - 0.03) * 2.0 / N;
	float x = mod(p.x + W * (N * 0.5), W) - W * 0.5;
	float hw = W * 0.5 - 0.022;
	float d = length(vec2(abs(x) + hw * 0.8, max(p.y - b.y * 0.05, 0.0) * 1.0)) - hw * 1.8;
	d = max(d, max(-b.y + 0.05 * u - p.y, ap.x - b.x + 0.03));
	d = max(d, p.y - b.y + 0.035 * u);
	if (open) {
		hole = port && ap.x > W ? 9.0 : d;
		if (hole > 8.0) {
			sunk(s, d, 0.012, aa);
			s.glow += flames(p, (p.y + b.y) / (b.y * 2.0), seed) * 0.6 * smoothstep(aa, -aa, d);
		}
		bars = min(abs(x) - w, abs(p.y - b.y * 0.05) - w);
	} else if (design == BAY_ARROWS) {
		// horns for arrows: three curved points the way it runs
		vec2 q = vec2(mod(p.x + 0.36 * u, 0.24 * u) - 0.12 * u, ap.y);
		float horn = max(length(q - vec2(-0.13 * u, 0.0)) - 0.2 * u, 0.185 * u - length(q - vec2(-0.2 * u, 0.0)));
		horn = max(horn, ap.y - 0.115 * u);
		if (ap.x < 0.36 * u) {
			sunk(s, horn, 0.006, aa);
			lit_slot(s, horn, aa);
			raised(s, abs(horn - 0.004) - 0.005, 0.004, 0.005, aa);
		}
	} else {
		float r = ap.x * 0.72 + ap.y * 0.8 - 0.19 * u;
		boss(s, r, 0.006, 0.008, vec3(0.4, 0.04, 0.035), aa);
		raised(s, abs(r) - 0.009, 0.007, 0.009, aa);
		raised(s, emblem((p - vec2(0.0, 0.01 * u)) / (0.12 * u)) * 0.12 * u, 0.007, 0.014, aa);
		vec2 q = vec2(ap.x - 0.38 * u, p.y);
		float side = max(length(vec2(abs(q.x) + 0.05 * u, q.y)) - 0.12 * u, -9.0);
		sunk(s, side, 0.006, aa);
		lit_slot(s, side, aa);
		raised(s, abs(side - 0.004) - 0.006, 0.004, 0.006, aa);
	}
	if (open) {
		raised(s, abs(d - 0.006) - 0.007, 0.005, 0.007, aa);
	}
	rivet(s, vec2(mod(p.x + 0.055, 0.11) - 0.055, ap.y - b.y + 0.017), 0.009, aa);
#else
	// plates that don't match: bare, corrugated, patched, the paint coming off
	float what = hh(vec3(seed, 5.0, 2.0));
	vec3 was = s.c;
	float much = 0.85;
	if (what > 0.82) {
		s.c = vec3(0.55, 0.53, 0.5);
		s.metal = 0.5;
	} else if (what > 0.6) {
		s.c = mix(s.c, vec3(0.62, 0.5, 0.33), 0.75);
	}
	bool ribbed = !open && what < 0.28;
	if (ribbed) {
		float wv = sin(p.x * 6.2831853 / 0.07);
		s.h += 0.005 * wv * smoothstep(0.04, 0.012, aa);
		s.sh *= 0.86 + 0.14 * wv;
	}
	if (open) {
		hole = sd_box(p, o, 0.02);
		// (its mesh is torn away in a corner)
		vec2 m = vec2(p.x + p.y, p.y - p.x) / 0.075;
		vec2 f = abs(fract(m) - 0.5);
		bars = (0.5 - max(f.x, f.y)) * 0.075 * 0.7071 - clamp(aa * 0.6, 0.0035, 0.009);
		if (length(p - vec2(o.x * 0.75, -o.y * 0.6)) < 0.15 + 0.04 * n3(vec3(p * 30.0, seed))) {
			bars = 9.0;
		}
		boss(s, max(hole - 0.022, -hole), 0.005, 0.005, vec3(0.45, 0.38, 0.32), aa);
	} else if (design == BAY_ARROWS) {
		inlay(s, max(arrows(p, 0.085 * u), 0.03 * (n3(vec3(p * 24.0, seed)) - 0.66)), pal_b, aa);
	} else {
		float r = length(p) - 0.16 * u;
		inlay(s, r, pal_b, aa);
		inlay(s, abs(r + 0.012) - 0.005, was * 0.6, aa);
		inlay(s, max(emblem((p - vec2(0.0, 0.013 * u)) / (0.11 * u)) * 0.11 * u, 0.03 * (n3(vec3(p * 26.0, seed)) - 0.7)), was * 0.55, aa);
		much = mix(0.85, 0.3, smoothstep(0.03, -0.02, r));      // (the sign has kept better)
	}
	worn(s, vec3(p * 1.15, seed * 7.0), min(b.x - ap.x, b.y - ap.y), open ? 0.65 : much);
	rivet(s, vec2(ap.x - b.x + 0.055, ap.y - b.y + 0.055 * u), hh(vec3(seed, sign(p.x), sign(p.y))) > 0.8 ? 0.004 : 0.011, aa);
	if (!open && what > 0.4 && what < 0.62) {
		vec2 q = spun(p - vec2(-0.27, -0.03), 0.16);
		float m = sd_box(q, vec2(0.14, 0.095) * u, 0.01);
		boss(s, m, 0.004, 0.003, vec3(0.58, 0.56, 0.53) * (0.8 + 0.25 * n3(vec3(q * vec2(9.0, 60.0), 2.0))), aa);
		if (m < 0.0) {
			s.metal = 0.6;
			s.rough = 0.45;
			rivet(s, vec2(abs(abs(q.x) - 0.06 * u) - 0.06 * u, abs(q.y) - 0.08 * u), 0.008, aa);
		}
	}
#endif
	if (open && hole < 0.0) {
		s.cut = max(hole, bars);
		s.sh = 1.0;
		s.c = pal_c;
		s.gold = LOOK == 1 ? 1.0 : 0.0;
		s.h = 0.004 * sqrt(clamp(-bars / w, 0.0, 1.0));
#if LOOK == 2
		iron(s, vec3(p, 3.0), fine);
#elif LOOK == 0
		s.c = bright;
#elif LOOK == 3
		s.c = vec3(0.45, 0.38, 0.32);
		s.metal = 0.4;
#endif
	}
}
"""

# ---------------------------------------------------------------- the rest of it, the same for both
const TAIL := """
void vertex() {
	lp = VERTEX;
	par = CUSTOM0;
}

void fragment() {
	Surf s;
	s.c = use_tint > 0.5 && UV2.x > 0.5 ? tint * UV2.y : COLOR.rgb;
	s.gold = 0.0;
	s.h = 0.0;
	s.sh = 1.0;
	s.rough = 0.42;
	s.metal = 0.0;
	s.glow = vec3(0.0);
	s.cut = -1.0;
	s.full = 1.0;
	float f = COLOR.a;
	float px = max(length(dFdx(VERTEX)), length(dFdy(VERTEX)));      // a pixel's size here, m
	float aa = 0.6 * max(max(fwidth(UV.x), fwidth(UV.y)), 0.0002) + 0.0002;
	float fine = smoothstep(0.007, 0.0015, px);                      // (small things fade before they shimmer)
	float spec = 0.5;
	float glass = 0.0;
	float cover = 1.0;           // (how much of the pixel a cut-out fills: a hard edge sparkled from far away as the wheel turned)
	float dull = 0.0;            // (a broad face of it)
	float thin_open = OPEN_WORK ? (LOOK == 2 ? 0.03 : 0.014) : 0.0;
	if (f > 0.955) {             // paint (just under 1: with a little light of its own)
		s.rough = 0.4 + n3(lp * 33.0) * 0.08;
		s.glow = f < 0.985 ? lin(s.c) * 0.3 : vec3(0.0);
		if (wear > 0.0) {
			worn(s, lp * 1.1, 0.05, wear);
		}
	} else if (f > 0.875) {      // the look's trim metal; UV2.y: a moulding along it (UV.x round it 0..1, UV.y m along)
		s.gold = 1.0;
		float pat = UV2.x > 0.5 ? 1.0 : UV2.y;
		if (pat > 0.4 && pat < 0.6) {           // beads
			s.h = 0.0035 * abs(sin(UV.y * 3.14159 / 0.024)) * fine;
		} else if (pat > 0.25 && pat < 0.4) {   // rope
			s.h = 0.0035 * abs(sin(3.14159 * (UV.x * 2.0 + UV.y / 0.034))) * fine;
			s.sh = mix(0.9, 0.65 + 0.35 * abs(sin(3.14159 * (UV.x * 2.0 + UV.y / 0.034))), fine);
		} else if (pat < 0.2) {                 // the piece's own paint between two gilt edges
			float x = abs(UV.x - 0.5) * 2.0;
			float ax = fwidth(UV.x) * 1.2 + 0.001;
			s.gold = smoothstep(0.66 - ax, 0.66 + ax, x);
			s.h = 0.004 * s.gold * sqrt(clamp(1.0 - abs(x - 0.84) / 0.17, 0.0, 1.0)) * fine;
			s.sh = 1.0 - 0.3 * smoothstep(0.5, 0.66, x) * (1.0 - s.gold);
			if (LOOK == 2 && s.gold < 0.5) {
				iron(s, lp, fine);
			}
		} else if (pat > 0.6 && pat < 0.8) {    // flutes
			s.h = -0.003 * abs(sin(UV.x * 3.14159 * 9.0)) * fine;
		} else if (pat > 0.8 && pat < 0.98) {   // flat, or by lamplight
			dull = 1.0;
			s.glow = pat > 0.88 ? lin(bright) * pal_e * 0.2 : vec3(0.0);
		}
		if (wear > 0.0) {
			worn(s, lp * 1.4, 0.04, wear * 0.8);
		}
	} else if (f > 0.845) {      // a cut stone
		glass = 1.0;
	} else if (f > 0.75) {       // barley twist
		float g = abs(sin(3.14159 * (UV.x * 2.0 + UV.y * 3.2)));
		s.gold = 1.0;
		s.sh = mix(0.55, 1.0, smoothstep(0.0, 0.5, g));
		s.h = 0.006 * sqrt(g) * fine;
	} else if (f > 0.65) {       // a carved panel
		panel(s, UV, par.xy, int(par.z + 0.5), par.w, aa, fine);
		// (small open work has no thickness: seen along its plane it thins away instead of ending in needles)
		s.cut += thin_open * smoothstep(0.2, 0.06, abs(dot(normalize(NORMAL), normalize(VIEW))));
		if (IN_SHADOW_PASS) {
			cover = step(s.cut, 0.0);
		} else {
			cover = clamp(0.5 - s.cut / max(aa * 1.6667, 0.0004), 0.0, 1.0) * s.full;
			cover = mix(cover, 0.55, s.full < 1.0 ? smoothstep(0.03, 0.07, px) : 0.0);   // (an even tone, once a scroll is a pixel or two)
		}
		if (cover < 0.02) {
			discard;
		}
	} else if (f > 0.55) {       // wrought iron
		iron(s, lp, fine);
	} else if (f > 0.45) {       // lit glass
		s.glow = lin(s.c) * 2.2;
		s.rough = 0.25;
	} else if (f > 0.35) {       // steel
		s.metal = 0.6;
		s.rough = 0.42 + n3(lp * vec3(30.0, 30.0, 90.0)) * 0.12;
		s.c *= 0.9 + 0.16 * n3(lp * 11.0);
		if (wear > 0.0) {
			worn(s, lp * 1.3, 0.03, wear * 0.7);
		}
	} else if (f > 0.25) {       // matte: rubber, soot
		s.rough = 0.88;
		spec = 0.3;
	} else if (f > 0.15) {       // a board: UV.x across, UV.y along, from its middle; par (half width, half length, seed, nails from its ends)
		s.c = timber(s.c, UV, par.z, s.h, fine);
		s.rough = 0.72;
		spec = 0.35;
		float e = min(par.x - abs(UV.x), par.y - abs(UV.y));
		s.sh = 1.0 - 0.35 * smoothstep(0.012, 0.0, e);
		if (wear > 0.0) {
			s.c = mix(s.c, vec3(dot(s.c, vec3(0.33))) * vec3(1.05, 1.0, 0.92), 0.45) * (0.8 + 0.35 * n3(lp * 3.0));
		}
		if (par.w > 0.0) {
			vec2 q = vec2(abs(UV.x) - par.x * 0.55, par.y - abs(UV.y) - par.w);
			float d = length(q) - 0.0065;
			float k = smoothstep(aa, -aa, d);
			s.sh *= 1.0 - 0.4 * smoothstep(0.006, 0.0, abs(d));
			s.c = mix(s.c, vec3(0.36, 0.34, 0.33), k);
			s.metal = 0.5 * k;
			s.rough = mix(s.rough, 0.4, k);
		}
	} else if (f > 0.06) {       // the dark inside of the works: UV2.y how deep
		s.c *= 1.0 - 0.75 * UV2.y;
		s.rough = 0.85;
		spec = 0.2;
#if LOOK == 2
		s.glow = par.x > 0.5 ? flames(UV, UV.y / par.y, 3.0) * 0.8 : embers(UV);
		s.c *= 0.2;
#endif
	} else {                     // stone
		s.c *= 0.84 + 0.26 * n3(lp * 5.0) + 0.1 * (n3(lp * 34.0) - 0.5);
		s.h = 0.0012 * n3(lp * 26.0) * fine;
		s.rough = 0.9;
		spec = 0.3;
	}

	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
#if LOOK == 2
	if (f > 0.65 && f < 0.75 && s.glow.r > 0.0 && s.glow.r == s.glow.g) {
		// under a grate: where the line of sight meets the coals, a hand down
		vec3 du = dFdx(vec3(UV, 0.0));
		vec3 dv = dFdy(vec3(UV, 0.0));
		vec3 n = normalize(NORMAL);
		vec3 v = normalize(-VERTEX);
		float down = max(dot(n, v), 0.18);
		vec3 off = -(v - n * dot(n, v)) / down * 0.09;       // on the grate's plane, in the view's space
		// (turned to UV by how UV runs across the screen)
		float det = dot(cross(dpx, dpy), n);
		vec2 st = abs(det) > 1e-14 ? vec2(dot(cross(off, dpy), n), dot(cross(dpx, off), n)) / det : vec2(0.0);
		vec2 uv = UV + du.xy * st.x + dv.xy * st.y;
		s.glow = embers(uv) * s.glow.r;
	}
#endif

	// relief into the normal (outside every branch: a slope inside one is undefined at its edge)
	float hx = dFdx(s.h);
	float hy = dFdy(s.h);
	{
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 bn = abs(det) * NORMAL - sign(det) * (hx * r1 + hy * r2) * mix(0.35, 1.0, fine);
		if (dot(bn, bn) > 1e-24) {
			NORMAL = normalize(bn);
		}
	}
	vec3 emit = s.glow;
	vec3 c = s.c;
	if (s.gold > 0.0 || glass > 0.0) {
		// polished metal carries a little of the light it would mirror (as the carousel's gilt, ride_geo.gd)
		vec3 m = bright * mix(0.86, 1.06, n3(lp * 6.0));
		vec3 nn = normalize(NORMAL);
		vec3 vv = normalize(VIEW);
		vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-vv, nn), 0.0)).xyz;
		float nv = clamp(dot(nn, vv), 0.0, 1.0);
		float near = smoothstep(34.0, 12.0, length(VERTEX));
		float above = smoothstep(-0.3, 0.8, rw.y);
		if (glass > 0.5) {
			float flash = pow(0.5 + 0.5 * sin(rw.x * 9.0 + rw.y * 7.0 + rw.z * 5.0), 10.0);
			emit += lin(c) * (0.3 + 0.55 * nv) + vec3(0.9, 0.95, 1.0) * flash * 0.8 * near;
			s.rough = 0.05;
			spec = 1.0;
		} else {
			c = mix(c, m, s.gold);
			vec3 gem = lin(m) * (0.06 + 0.26 * above * above + 0.3 * pow(1.0 - nv, 3.0))
					+ vec3(0.95, 0.85, 0.6) * pow(0.5 + 0.5 * sin(rw.x * 6.0 + rw.z * 4.0 + rw.y * 2.0), 10.0) * above * 0.16 * near;
			emit += gem * s.gold * s.sh * (LOOK == 3 ? 0.35 : 1.0);
			s.metal = mix(s.metal, LOOK == 3 ? 0.5 : 0.62, s.gold);
			s.rough = mix(s.rough, max(LOOK == 3 ? 0.5 : (LOOK == 2 ? 0.38 : 0.32), dull * 0.58), s.gold);
			spec = mix(spec, 0.7, s.gold);
		}
	}
	ALBEDO = lin(c) * s.sh;
	ROUGHNESS = clamp(s.rough, 0.04, 1.0);
	METALLIC = s.metal;
	SPECULAR = spec;
	EMISSION = emit;
	// (the engine sharpens an edge again, (alpha - 0.52) / fwidth(alpha) + 0.5, but by no less than 0.0001: so `cover` comes through as it is)
	ALPHA = 0.52 + (cover - 0.5) * 0.0001;
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
}
"""

# A lamp: two triangles that always face you and draw a round glass bulb, so it is round from near and far (their corners:
# mover_geo.gd bulb_mesh). They chase by the rides' clock; INSTANCE_CUSTOM: when it is lit (< -0.5: it is dead), how big.
const BULB := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform vec3 light = vec3(1.0, 0.82, 0.5);
uniform float clock = 0.0;

varying flat vec2 own;

void vertex() {
	own = INSTANCE_CUSTOM.xy;
	vec3 mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 to = normalize(CAMERA_POSITION_WORLD - mid);
	// (it sits on a face that looks along its z: from the side it comes forward a little, or that face would cut it in half)
	float ahead = dot(to, normalize(MODEL_MATRIX[2].xyz));
	if (ahead > 0.0) {
		mid += to * min(max(length(VERTEX.xy) * 0.7071 * own.y * sqrt(1.0 - ahead * ahead) - 0.013, 0.0) / max(ahead, 0.05), 0.3);
	}
	vec3 side = normalize(cross(INV_VIEW_MATRIX[1].xyz, to));
	vec3 up = cross(to, side);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(up, 0.0), vec4(to, 0.0), vec4(mid, 1.0));
	VERTEX *= own.y;
	NORMAL = vec3(0.0, 0.0, 1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	if (r > 1.0) {
		discard;
	}
	float up = sqrt(max(0.0, 1.0 - r * r));
	vec3 side = normalize(dFdx(VERTEX));
	NORMAL = normalize(vec3(q.x, -q.y, up));
	bool dead = own.x < -0.5;
	float w = 0.5 + 0.5 * sin(6.2831853 * (clock * 0.5 - own.x));
	float on = dead ? 0.0 : 0.5 + 0.5 * smoothstep(0.2, 0.9, w);
	vec3 c = pow(light, vec3(2.2));
	// (a hot middle, the glass deeper in color to its edge)
	ALBEDO = dead ? vec3(0.16, 0.15, 0.13) : c * 0.12;
	EMISSION = mix(c * 0.9, light * 2.3, up * up * up) * on;
	ROUGHNESS = dead ? 0.15 : 0.25;
	SPECULAR = 0.6;
}
"""
