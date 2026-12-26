# What is on the flat screen TV (flat_tv.gd): four little shows painted by its shader, each going round by the clock. show(p, t, w): p the
# picture (1 high, 1.78 wide, 0 in its middle, y up), t seconds, w how much one dot covers (every edge is that soft: nothing crawls from
# afar). Colors as a painter's, 0 to 1 in the eye's steps. No letters or numbers of any kind, only pictures: made-up ones look like runes.
# Nothing blinks fast or fills the screen with light at once.
extends RefCounted

const PICTURE := """
float hash2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
// how far outside a shape: a disc, an oval, a box with round corners, a stick
float disc(vec2 p, float r) { return length(p) - r; }
float oval(vec2 p, vec2 r) {
	float a = length(p / r);
	float b = max(length(p / (r * r)), 0.0001);
	return a * (a - 1.0) / b;
}
float box(vec2 p, vec2 h, float r) {
	vec2 d = abs(p) - h + r;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r;
}
float stick(vec2 p, vec2 a, vec2 b, float r) {
	vec2 e = b - a;
	return length(p - a - e * clamp(dot(p - a, e) / max(dot(e, e), 0.00001), 0.0, 1.0)) - r;
}
vec2 turned(vec2 p, float a) { return vec2(p.x * cos(a) + p.y * sin(a), p.y * cos(a) - p.x * sin(a)); }
// a horn standing on the origin, s high, its tip bent over to the right
float horn(vec2 p, float s) {
	p /= s;
	float d = max(disc(p - vec2(0.62, 0.12), 0.98), -disc(p - vec2(0.98, 0.34), 0.92));
	return max(max(d, -p.y), p.x - 0.75) * s;
}
void ink(inout vec3 c, vec3 col, float d, float w) { c = mix(c, col, clamp(0.5 - d / w, 0.0, 1.0)); }
void wash(inout vec3 c, vec3 col, float d, float w, float a) { c = mix(c, col, clamp(0.5 - d / w, 0.0, 1.0) * a); }
float bump01(float a, float b, float x) { return smoothstep(a, mix(a, b, 0.35), x) * (1.0 - smoothstep(mix(a, b, 0.65), b, x)); }

const vec3 GOLD = vec3(1.0, 0.80, 0.30);
const vec3 SKIN = vec3(0.80, 0.56, 0.42);
const vec3 RED = vec3(0.80, 0.16, 0.13);

// a cloud 0.2 wide, flat underneath
float cloud(vec2 p) {
	float d = min(disc(p - vec2(-0.058, 0.022), 0.043), disc(p - vec2(0.0, 0.045), 0.060));
	d = min(d, disc(p - vec2(0.063, 0.026), 0.042));
	return min(d, box(p - vec2(0.0, 0.002), vec2(0.105, 0.024), 0.024));
}
void puffy(inout vec3 c, vec2 p, float s, vec3 col, float w) {
	p /= s;
	w /= s;
	ink(c, col * vec3(0.72, 0.80, 0.92), cloud(p), w);
	ink(c, col, max(cloud(p), -cloud(p + vec2(0.014, -0.026)) * -1.0 - 0.0), w);
}
void sun(inout vec3 c, vec2 p, float s, float t, float w) {
	p /= s;
	w /= s;
	float a = atan(p.y, p.x) + t * 0.35;
	float r = length(p);
	float ray = abs(fract(a * 1.9099) - 0.5) * 0.5236 * r - (0.112 - r) * 0.42;     // (twelve of them, pointed)
	ink(c, vec3(1.0, 0.70, 0.18), max(ray, 0.074 - r), w);
	ink(c, vec3(1.0, 0.72, 0.22), r - 0.066, w);
	ink(c, vec3(1.0, 0.86, 0.38), length(p - vec2(-0.004, 0.005)) - 0.058, w);
	ink(c, vec3(1.0, 0.97, 0.78), abs(oval(p - vec2(0.0, 0.128), vec2(0.058, 0.017))) - 0.0062, w);
}
void little_flame(inout vec3 c, vec2 p, float s, float t, float w) {
	p /= s;
	w /= s;
	p.x += 0.012 * sin(p.y * 38.0 - t * 7.0) * smoothstep(-0.05, 0.10, p.y);
	for (int i = 0; i < 3; i++) {
		float k = 1.0 - 0.3 * float(i);
		vec2 q = (p + vec2(0.0, 0.055)) / k;
		float d = max(disc(q - vec2(0.045, 0.045), 0.098), disc(q - vec2(-0.045, 0.045), 0.098)) ;
		d = min(d, disc(q - vec2(0.0, 0.032), 0.050));
		ink(c, i == 0 ? vec3(0.92, 0.24, 0.08) : (i == 1 ? vec3(1.0, 0.58, 0.14) : vec3(1.0, 0.90, 0.46)), d * k, w);
	}
}
// halos coming down out of a cloud instead of rain
void halo_rain(inout vec3 c, vec2 p, float s, float t, float w) {
	p /= s;
	w /= s;
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		float k = fract(t * 0.40 + f * 0.618);
		vec2 at = vec2(-0.082 + 0.041 * f, -0.02 - 0.15 * k);
		wash(c, GOLD, abs(oval(turned(p - at, 0.5 * sin(t * 2.0 + f * 2.0)), vec2(0.017, 0.0075))) - 0.0028, w, smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.8, 1.0, k)));
	}
}

// ---- 0: the weather, from above
vec3 weather(vec2 p, float t, float w) {
	vec3 c = mix(vec3(0.58, 0.80, 0.98), vec3(0.18, 0.40, 0.78), smoothstep(-0.5, 0.55, p.y + 0.12 * p.x));
	// clouds going by behind it all
	float far = noise2(p * vec2(2.2, 4.0) + vec2(t * 0.05, 0.0)) * 0.6 + noise2(p * vec2(5.0, 9.0) + vec2(t * 0.08, 4.0)) * 0.4;
	c = mix(c, vec3(0.92, 0.96, 1.0), 0.55 * smoothstep(0.50, 0.78, far - p.y * 0.25));
	// the map: a board with a slim gold edge, a land of clouds on it with the lines weather maps have
	vec2 m = p - vec2(-0.29, 0.075);
	wash(c, vec3(0.05, 0.12, 0.30), box(m - vec2(0.008, -0.012), vec2(0.505, 0.350), 0.03), w * 10.0, 0.45);
	ink(c, vec3(0.96, 0.82, 0.46), box(m, vec2(0.505, 0.350), 0.028), w);
	float board = box(m, vec2(0.496, 0.341), 0.022);
	vec3 sky = mix(vec3(0.12, 0.34, 0.70), vec3(0.22, 0.52, 0.86), smoothstep(-0.34, 0.34, m.y));
	float land = noise2(m * 5.2 + vec2(9.0, 3.0)) * 0.65 + noise2(m * 11.0 + 21.0) * 0.35;
	land -= 0.55 * smoothstep(0.24, 0.52, length(m * vec2(0.72, 1.0)));
	float lw = w * 9.0;
	sky = mix(sky, vec3(0.86, 0.92, 0.99), smoothstep(0.40, 0.40 + lw, land));
	sky = mix(sky, vec3(0.66, 0.79, 0.95), smoothstep(0.52, 0.52 + lw, land) * 0.8);
	float iso = abs(fract((noise2(m * 2.6 + vec2(t * 0.04, 40.0)) + 0.4 * m.x) * 6.0) - 0.5);
	sky = mix(sky, vec3(1.0), 0.30 * (1.0 - smoothstep(0.03, 0.03 + w * 26.0, iso)));
	c = mix(c, sky, clamp(0.5 - board / w, 0.0, 1.0));
	// what to expect where, one after the other a little livelier: the presenter points at it
	float turn = mod(t * 0.25, 3.0);
	float s0 = 1.0 + 0.16 * bump01(0.0, 1.0, turn);
	float s1 = 1.0 + 0.16 * bump01(1.0, 2.0, turn);
	float s2 = 1.0 + 0.16 * bump01(2.0, 3.0, turn);
	sun(c, m - vec2(-0.31, 0.14), 1.05 * s0, t, w);
	halo_rain(c, m - vec2(0.03, 0.10), 1.25 * s1, t, w);
	puffy(c, m - vec2(0.03, 0.125 + 0.006 * sin(t * 1.3)), 1.25 * s1, vec3(1.0), w);
	// (down there: storms, and the usual heat)
	vec2 st = m - vec2(-0.19, -0.17);
	float zap = step(0.72, fract(t * 0.31)) * bump01(0.72, 0.84, fract(t * 0.31));
	vec2 z = st / s2;
	float bolt = min(stick(z, vec2(0.012, -0.012), vec2(-0.020, -0.070), 0.008), min(stick(z, vec2(-0.020, -0.066), vec2(0.016, -0.066), 0.007), stick(z, vec2(0.014, -0.066), vec2(-0.016, -0.128), 0.0055)));
	ink(c, mix(vec3(0.98, 0.72, 0.22), vec3(1.0, 0.95, 0.66), zap), bolt * s2, w);
	puffy(c, st, 1.05 * s2, vec3(0.62, 0.60, 0.72), w);
	little_flame(c, m - vec2(0.24, -0.16), 0.95, t, w);
	// five days ahead, along the foot
	float bar = box(p - vec2(-0.235, -0.405), vec2(0.625, 0.075), 0.024);
	wash(c, vec3(0.06, 0.15, 0.36), bar, w, 0.88);
	float day = floor(mod(t * 0.4, 5.0));
	for (int i = 0; i < 5; i++) {
		vec2 q = p - vec2(-0.725 + 0.245 * float(i), -0.405);
		wash(c, vec3(1.0, 0.86, 0.45), abs(box(q, vec2(0.113, 0.060), 0.016)) - 0.003, w, float(i) == day ? 1.0 : 0.0);
		wash(c, vec3(1.0), box(q, vec2(0.113, 0.060), 0.016), w, float(i) == day ? 0.22 : 0.08);
		if (i == 0 || i == 2) { sun(c, q - vec2(i == 2 ? -0.035 : 0.0, -0.012), 0.44, t, w); }
		if (i == 1 || i == 2) { puffy(c, q - vec2(i == 2 ? 0.035 : 0.0, -0.012), 0.55, vec3(1.0), w); }
		if (i == 3) { halo_rain(c, q - vec2(0.0, 0.022), 0.5, t, w); puffy(c, q - vec2(0.0, 0.020), 0.5, vec3(1.0), w); }
		if (i == 4) { little_flame(c, q + vec2(0.0, 0.002), 0.62, t, w); }
	}
	// the presenter: wings folded behind, a robe with a sash, curls, a halo that bobs
	vec2 a = p - vec2(0.56, -0.33 + 0.003 * sin(t * 1.7));
	vec2 b = vec2(abs(a.x), a.y);
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		vec2 q = turned(b - vec2(0.105 + 0.022 * f, 0.335 - 0.030 * f), 0.30 + 0.17 * f + 0.02 * sin(t * 1.4));
		float d = oval(q, vec2(0.036, 0.175 - 0.018 * f));
		ink(c, vec3(0.70, 0.78, 0.90), d, w);
		ink(c, vec3(0.97, 0.98, 1.0), oval(q - vec2(-0.004, 0.006), vec2(0.030, 0.165 - 0.018 * f)), w);
	}
	float half_w = mix(0.155, 0.078, smoothstep(-0.12, 0.30, a.y));
	float robe = max(abs(a.x) - half_w, a.y - 0.265);
	robe = min(robe, oval(a - vec2(0.0, 0.262), vec2(0.088, 0.052)));
	vec3 cloth = mix(vec3(0.82, 0.85, 0.94), vec3(1.0), smoothstep(-0.10, 0.06, a.x + 0.025 * sin(a.y * 9.0)));
	cloth *= 1.0 - 0.10 * smoothstep(0.4, 1.0, sin(a.x * 95.0 + a.y * 6.0)) * smoothstep(0.22, 0.0, a.y);
	ink(c, cloth, robe, w);
	c = mix(c, vec3(0.98, 0.78, 0.30), clamp(0.5 - max(robe, abs(a.y - 0.13 - a.x * 0.9) - 0.021) / w, 0.0, 1.0));
	ink(c, SKIN * 0.88, box(a - vec2(0.0, 0.312), vec2(0.024, 0.036), 0.012), w);
	// the arm that points, sleeve and all
	vec2 aim = turn < 1.0 ? vec2(-0.86, 0.30) : (turn < 2.0 ? vec2(-0.66, 0.34) : vec2(-0.84, 0.08));
	vec2 was = turn < 1.0 ? vec2(-0.84, 0.08) : (turn < 2.0 ? vec2(-0.86, 0.30) : vec2(-0.66, 0.34));
	vec2 way = normalize(mix(was, aim, smoothstep(0.0, 0.22, fract(turn))) - vec2(-0.075, 0.262));
	vec2 sh = vec2(-0.066, 0.262);
	vec2 el = sh + turned(way, 0.25) * 0.115;
	vec2 hd = el + way * (0.115 + 0.006 * sin(t * 5.0));
	ink(c, SKIN, stick(a, el, hd, 0.0125), w);
	ink(c, SKIN, stick(a, hd, hd + way * 0.030, 0.0065), w);
	ink(c, vec3(0.80, 0.84, 0.93), min(stick(a, sh, el, 0.033), stick(a, el, el + way * 0.045, 0.030)), w);
	ink(c, vec3(0.97, 0.98, 1.0), min(stick(a + vec2(0.0, -0.004), sh, el, 0.028), stick(a + vec2(0.0, -0.004), el, el + way * 0.040, 0.025)), w);
	// and the one with the notes in it
	ink(c, vec3(0.86, 0.89, 0.96), min(stick(a, vec2(0.066, 0.258), vec2(0.105, 0.160), 0.030), stick(a, vec2(0.105, 0.160), vec2(0.062, 0.115), 0.026)), w);
	ink(c, vec3(1.0, 0.98, 0.90), box(turned(a - vec2(0.030, 0.125), -0.15), vec2(0.034, 0.044), 0.004), w);
	ink(c, SKIN, disc(a - vec2(0.052, 0.112), 0.016), w);
	// head
	vec2 h = a - vec2(0.004 * sin(t * 0.9), 0.402 + 0.002 * sin(t * 6.0) * step(0.4, fract(t * 0.23)));
	vec3 hair = vec3(0.36, 0.20, 0.12);
	for (int i = 0; i < 9; i++) {
		float f = (float(i) - 4.0) * 0.46;
		ink(c, hair * (0.92 + 0.16 * mod(float(i), 2.0)), disc(h - vec2(sin(f) * 0.064, 0.012 + cos(f) * 0.058), 0.027), w);
	}
	ink(c, SKIN, oval(h - vec2(0.0, -0.004), vec2(0.056, 0.064)), w);
	ink(c, hair, max(oval(h - vec2(0.0, 0.040), vec2(0.060, 0.032)), -oval(h - vec2(0.014, 0.010), vec2(0.052, 0.034))), w);
	float shut = smoothstep(0.965, 0.985, fract(t * 0.27)) ;
	ink(c, vec3(0.12, 0.08, 0.08), oval(vec2(abs(h.x + 0.004) - 0.021, h.y - 0.002), vec2(0.0062, mix(0.0085, 0.0015, shut))), w);
	ink(c, vec3(0.90, 0.48, 0.42) , oval(vec2(abs(h.x + 0.004) - 0.034, h.y + 0.020), vec2(0.010, 0.006)), w);
	float talk = step(0.4, fract(t * 0.23)) * (0.5 + 0.5 * sin(t * 13.0)) * (0.5 + 0.5 * sin(t * 5.3));
	ink(c, vec3(0.50, 0.13, 0.13), oval(h - vec2(-0.004, -0.030), vec2(0.0165, 0.0045 + 0.008 * talk)), w);
	ink(c, vec3(1.0), max(oval(h - vec2(-0.004, -0.030), vec2(0.0145, 0.0035 + 0.007 * talk)), -(h.y + 0.0275)), w);
	float ring = oval(turned(h - vec2(0.0, 0.112 + 0.004 * sin(t * 2.1)), 0.09), vec2(0.060, 0.0165));
	c += vec3(0.55, 0.38, 0.10) * exp(-max(ring, 0.0) * 34.0) * 0.55;
	ink(c, vec3(1.0, 0.90, 0.52), abs(ring) - 0.0052, w);
	return c;
}

// ---- 1: cooking with a demon
vec3 cooking(vec2 p, float t, float w) {
	// tiles, a hood, a glow from the fire
	vec2 g = p * vec2(9.0, 15.0);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 e = abs(fract(g) - 0.5);
	float gw = w * 15.0;
	vec3 tile = mix(vec3(0.46, 0.13, 0.12), vec3(0.60, 0.20, 0.15), hash2(floor(g)));
	tile *= 1.0 + 0.16 * smoothstep(0.2, 0.5, fract(g.y));
	vec3 c = mix(tile, vec3(0.22, 0.07, 0.07), max(smoothstep(0.46 - gw, 0.47, e.x), smoothstep(0.44 - gw, 0.46, e.y)));
	float flick = 0.85 + 0.15 * sin(t * 9.0) * sin(t * 5.3);
	c *= mix(0.55, 1.25, exp(-length(p - vec2(-0.22, -0.22)) * 2.2) * flick);
	// a shelf: jars, a pepper mill, something looking out of the third
	vec2 s = p - vec2(-0.47, 0.235);
	wash(c, vec3(0.10, 0.03, 0.03), box(s - vec2(0.01, -0.030), vec2(0.33, 0.02), 0.01), w * 8.0, 0.6);
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		vec2 q = s - vec2(-0.235 + 0.155 * f, 0.075);
		vec3 inside = i == 0 ? vec3(0.86, 0.62, 0.20) : (i == 1 ? vec3(0.40, 0.62, 0.24) : (i == 2 ? vec3(0.62, 0.78, 0.66) : vec3(0.74, 0.20, 0.16)));
		float tall = 0.066 + 0.014 * hash2(vec2(f, 8.0));
		ink(c, vec3(0.86, 0.80, 0.76) * 0.72, box(q - vec2(0.0, tall - 0.066), vec2(0.050, tall), 0.016), w);
		ink(c, inside, box(q - vec2(0.0, tall - 0.080), vec2(0.044, tall - 0.020), 0.012), w);
		ink(c, inside * 1.35 + 0.08, box(q - vec2(-0.028, tall - 0.080), vec2(0.005, tall - 0.034), 0.005), w);
		ink(c, vec3(0.24, 0.15, 0.12), box(q - vec2(0.0, 2.0 * tall - 0.062), vec2(0.046, 0.012), 0.005), w);
		if (i == 2) {
			float wake = 1.0 - smoothstep(0.92, 0.95, fract(t * 0.21)) * (1.0 - smoothstep(0.97, 1.0, fract(t * 0.21)));
			vec2 y = vec2(abs(q.x) - 0.018, q.y + 0.006);
			ink(c, vec3(1.0, 0.98, 0.90), oval(y, vec2(0.0125, 0.0125 * wake + 0.001)), w);
			ink(c, vec3(0.1), oval(q - vec2(sign(q.x) * 0.018 + 0.005 * sin(t * 0.8), -0.006), vec2(0.0055, 0.0055 * wake + 0.0005)), w);
		}
	}
	ink(c, vec3(0.36, 0.22, 0.15), box(s - vec2(0.0, -0.006), vec2(0.34, 0.013), 0.003), w);
	ink(c, vec3(0.52, 0.34, 0.22), box(s - vec2(0.0, 0.004), vec2(0.34, 0.004), 0.002), w);
	// the pot leaps with fire now and then, and the cook leans back
	float flare = bump01(0.70, 0.98, fract(t * 0.13));
	// the cook: broad, a white coat with two rows of buttons, horns either side of the hat
	vec2 a = p - vec2(0.36 + 0.035 * flare + 0.006 * sin(t * 2.6), -0.33 + 0.004 * sin(t * 2.6));
	a = turned(a, -0.10 * flare);
	vec2 b = vec2(abs(a.x), a.y);
	vec3 coat = mix(vec3(0.80, 0.77, 0.76), vec3(0.99, 0.97, 0.94), smoothstep(-0.19, 0.03, a.x));
	float body = min(max(b.x - mix(0.215, 0.165, smoothstep(-0.05, 0.25, a.y)), a.y - 0.25), oval(b - vec2(0.09, 0.245), vec2(0.105, 0.062)));
	ink(c, vec3(0.52, 0.46, 0.46), body - 0.004, w);
	ink(c, coat, body, w);
	wash(c, vec3(0.60, 0.55, 0.55), max(body, abs(a.x + 0.055 - 0.02 * a.y) - 0.0022), w, 0.8);
	for (int i = 0; i < 4; i++) {
		ink(c, vec3(0.80, 0.60, 0.22), disc(b - vec2(0.040, 0.18 - 0.062 * float(i)), 0.0088), w);
	}
	ink(c, vec3(0.92, 0.55, 0.12), max(oval(a - vec2(0.0, 0.292), vec2(0.082, 0.026)), -a.y + 0.27), w);
	vec2 h = a - vec2(0.004 * sin(t * 1.3), 0.395 + 0.004 * sin(t * 2.6 + 0.6));
	vec2 hb = vec2(abs(h.x), h.y);
	// ears, horns, head
	ink(c, RED * 0.85, max(oval(turned(hb - vec2(0.098, 0.012), -0.9), vec2(0.016, 0.040)), -hb.x + 0.05), w);
	ink(c, vec3(0.20, 0.13, 0.12), horn(turned(vec2(hb.x - 0.062, h.y - 0.050), -0.55), 0.088), w);
	ink(c, vec3(0.86, 0.74, 0.58), horn(turned(vec2(hb.x - 0.066, h.y - 0.052), -0.55), 0.076), w);
	ink(c, RED * 0.74, oval(h, vec2(0.086, 0.092)), w);
	ink(c, RED * 1.08, oval(h - vec2(0.006, 0.006), vec2(0.077, 0.083)), w);
	// the hat
	vec2 q = h - vec2(0.0, 0.082);
	float hat = min(min(disc(q - vec2(-0.050, 0.092), 0.046), disc(q - vec2(0.050, 0.092), 0.046)), disc(q - vec2(0.0, 0.108), 0.054));
	hat = min(hat, max(abs(q.x) - 0.060 - 0.14 * q.y, abs(q.y - 0.045) - 0.055));
	ink(c, vec3(0.66, 0.62, 0.62), hat - 0.004, w);
	ink(c, vec3(1.0, 0.985, 0.96), hat, w);
	wash(c, vec3(0.72, 0.68, 0.68), max(hat, min(abs(q.x - 0.024 - 0.1 * q.y), abs(q.x + 0.024 + 0.1 * q.y)) - 0.002), w, step(q.y, 0.085));
	ink(c, vec3(0.88, 0.85, 0.84), box(q - vec2(0.0, 0.002), vec2(0.066, 0.014), 0.006), w);
	// brows that go up at the flames, yellow eyes on the pot, a mustache, a grin
	float up = 0.016 * flare;
	ink(c, vec3(1.0, 0.86, 0.30), oval(turned(hb - vec2(0.034, 0.012), 0.25), vec2(0.0165, 0.0125 + 0.4 * up)), w);
	ink(c, vec3(0.10, 0.04, 0.03), oval(vec2(hb.x - 0.034, h.y - 0.011) - vec2(h.x > 0.0 ? -0.006 : 0.006, -0.002), vec2(0.0042, 0.0098)), w);
	ink(c, vec3(0.16, 0.06, 0.05), stick(hb, vec2(0.012, 0.028 + up * 1.4), vec2(0.056, 0.044 + up), 0.0062), w);
	ink(c, RED * 0.72, oval(h - vec2(0.0, -0.016), vec2(0.017, 0.012)), w);
	vec2 k = h - vec2(0.0, -0.050);
	ink(c, vec3(0.22, 0.03, 0.03), max(oval(k, vec2(0.046, 0.026)), k.y - 0.002), w);
	ink(c, vec3(1.0, 0.96, 0.86), max(max(oval(k, vec2(0.042, 0.022)), k.y), -k.y - 0.0085), w);
	ink(c, vec3(1.0, 0.96, 0.86), max(abs(abs(k.x) - 0.026) - 0.0055 * (1.0 + k.y * 60.0), max(k.y, -k.y - 0.017)), w);
	ink(c, vec3(0.16, 0.06, 0.05), max(disc(vec2(abs(k.x) - 0.026, k.y - 0.020), 0.026), -disc(vec2(abs(k.x) - 0.034, k.y - 0.036), 0.032)), w);
	// steam, the stew, the pot, the ring of fire under it
	vec2 o = p - vec2(-0.22, -0.20);
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float r = fract(t * 0.22 + f / 3.0);
		float puff = noise2(o * vec2(13.0, 9.0) - vec2(f * 7.0, t * 1.4));
		float d = length((o - vec2(0.05 * sin(r * 5.0 + f * 2.0), 0.10 + 0.42 * r)) / vec2(0.09 + 0.08 * r, 0.10));
		c = mix(c, vec3(0.92, 0.95, 0.82), 0.34 * smoothstep(1.0, 0.1, d + (puff - 0.5) * 0.9) * (1.0 - r));
	}
	float leap = flare * (0.8 + 0.2 * sin(t * 21.0));
	vec2 fl = o - vec2(0.02 * sin(t * 6.0), 0.07);
	float tongue = abs(fl.x + 0.045 * sin(fl.y * 17.0 - t * 11.0) * fl.y * 4.0) / 0.15 + fl.y / max(0.40 * leap, 0.001) + 0.5 * (noise2(fl * vec2(17.0, 9.0) - vec2(0.0, t * 5.0)) - 0.5);
	if (fl.y > -0.02 && leap > 0.01) {
		c = mix(c, vec3(0.94, 0.30, 0.07), smoothstep(1.0, 0.82, tongue));
		c = mix(c, vec3(1.0, 0.66, 0.16), smoothstep(0.72, 0.52, tongue));
		c = mix(c, vec3(1.0, 0.92, 0.56), smoothstep(0.42, 0.24, tongue));
	}
	ink(c, vec3(0.11, 0.10, 0.12), oval(o - vec2(0.0, 0.070), vec2(0.198, 0.046)), w);
	ink(c, vec3(0.30, 0.29, 0.33), max(oval(o - vec2(0.0, 0.070), vec2(0.198, 0.046)), -oval(o - vec2(0.0, 0.074), vec2(0.190, 0.044))), w);
	float brew = oval(o - vec2(0.0, 0.064), vec2(0.180, 0.036));
	ink(c, mix(vec3(0.30, 0.52, 0.10), vec3(0.66, 0.82, 0.22), noise2(o * vec2(12.0, 40.0) + vec2(t * 0.7, 0.0))), brew, w);
	for (int i = 0; i < 7; i++) {
		float f = float(i);
		float r = fract(t * (0.5 + 0.25 * hash2(vec2(f, 1.0))) + hash2(vec2(f, 2.0)));
		vec2 at = vec2((hash2(vec2(f, 4.0)) - 0.5) * 0.28, 0.064 + (hash2(vec2(f, 5.0)) - 0.5) * 0.036);
		float br = 0.019 * smoothstep(0.0, 0.7, r) * step(r, 0.86);
		wash(c, vec3(0.42, 0.62, 0.14), disc(o - at, br), w, step(0.001, br));
		wash(c, vec3(0.84, 0.95, 0.46), disc(o - at - vec2(-0.004, 0.005), br * 0.55), w, step(0.001, br));
	}
	// the arm that stirs, and its ladle
	float go = t * 2.6;
	vec2 dip = vec2(0.075 * cos(go), 0.066 + 0.020 * sin(go));
	vec2 hd = vec2(0.17 + 0.050 * cos(go) + 0.05 * flare, 0.235 + 0.014 * sin(go) + 0.04 * flare);
	ink(c, vec3(0.30, 0.18, 0.12), max(stick(o, dip, hd + (hd - dip) * 0.12, 0.0085), 0.045 - o.y), w);
	ink(c, vec3(0.72, 0.86, 0.34), abs(oval(o - dip, vec2(0.026, 0.008))) - 0.002, w);
	vec2 sh = vec2(0.43 + 0.03 * flare, 0.105);
	vec2 el = vec2(0.315 + 0.02 * cos(go), 0.060);
	ink(c, vec3(0.52, 0.46, 0.46), min(stick(o, sh, el, 0.046), stick(o, el, hd + vec2(0.020, -0.020), 0.038)), w);
	ink(c, vec3(0.97, 0.95, 0.92), min(stick(o, sh, el, 0.042), stick(o, el, hd + vec2(0.020, -0.020), 0.034)), w);
	ink(c, vec3(0.86, 0.84, 0.83), stick(o, hd + vec2(0.026, -0.026), hd + vec2(0.014, -0.012), 0.036), w);
	ink(c, RED, disc(o - hd, 0.027), w);
	ink(c, RED * 0.8, min(disc(o - hd - vec2(-0.016, 0.010), 0.010), disc(o - hd - vec2(-0.019, -0.006), 0.010)), w);
	// the pot itself
	float pot = max(oval(o - vec2(0.0, 0.0), vec2(0.215, 0.165)), o.y - 0.070 + 0.0 * o.x);
	pot = max(pot, -oval(o - vec2(0.0, 0.074), vec2(0.196, 0.046)));
	vec3 iron = mix(vec3(0.10, 0.09, 0.11), vec3(0.30, 0.28, 0.32), smoothstep(0.10, -0.16, o.x) * smoothstep(-0.16, 0.05, o.y));
	iron += vec3(0.65, 0.22, 0.05) * smoothstep(-0.05, -0.16, o.y) * flick;
	ink(c, iron, pot, w);
	ink(c, vec3(0.38, 0.36, 0.41), max(abs(oval(o - vec2(0.0, 0.070), vec2(0.198, 0.046))) - 0.0065, o.y - 0.072), w);
	ink(c, vec3(0.20, 0.19, 0.22), abs(disc(vec2(abs(o.x) - 0.215, o.y - 0.012), 0.026)) - 0.007, w);
	// flames licking up its sides
	vec2 fr = o - vec2(0.0, -0.185);
	for (int i = 0; i < 9; i++) {
		float f = float(i) - 4.0;
		float tall = 0.050 + 0.030 * noise2(vec2(f * 3.0, t * 4.5));
		vec2 v = fr - vec2(f * 0.040 + 0.16 * sin(t * 7.0 + f * 2.0) * max(fr.y, 0.0), 0.0);
		float k1 = clamp(1.0 - v.y / tall, 0.0, 1.0);
		float k2 = clamp(1.0 - v.y / (tall * 0.60), 0.0, 1.0);
		ink(c, vec3(0.98, 0.42, 0.08), max(abs(v.x) - 0.036 * k1 * sqrt(1.02 - k1 * 0.62), v.y - tall), w);
		ink(c, vec3(1.0, 0.84, 0.34), max(abs(v.x) - 0.019 * k2 * sqrt(1.02 - k2 * 0.62), v.y - tall * 0.60), w);
	}
	// the counter: a chopping board, two peppers, a tomato with little horns
	vec3 wood = mix(vec3(0.34, 0.19, 0.12), vec3(0.46, 0.27, 0.16), noise2(p * vec2(3.0, 42.0)));
	ink(c, wood * (0.72 + 0.35 * smoothstep(-0.52, -0.38, p.y)), p.y + 0.385, w);
	wash(c, vec3(1.0, 0.45, 0.12), p.y + 0.385, w, 0.35 * exp(-abs(p.x + 0.22) * 5.0) * flick);
	ink(c, vec3(0.62, 0.42, 0.28), abs(p.y + 0.385) - 0.0045, w);
	vec2 cb = p - vec2(0.30, -0.432);
	ink(c, vec3(0.46, 0.30, 0.18), box(cb - vec2(0.0, -0.008), vec2(0.20, 0.022), 0.012), w);
	ink(c, vec3(0.80, 0.60, 0.40), box(cb, vec2(0.20, 0.018), 0.012), w);
	vec2 tm = cb - vec2(-0.09, 0.044);
	ink(c, vec3(0.42, 0.10, 0.07), horn(vec2(abs(tm.x) - 0.016, tm.y - 0.022), 0.024), w);
	ink(c, vec3(0.70, 0.10, 0.07), oval(tm, vec2(0.040, 0.034)), w);
	ink(c, vec3(0.92, 0.22, 0.13), oval(tm - vec2(-0.004, 0.004), vec2(0.034, 0.028)), w);
	ink(c, vec3(1.0, 0.70, 0.60), oval(tm - vec2(-0.016, 0.014), vec2(0.007, 0.005)), w);
	for (int i = 0; i < 2; i++) {
		vec2 pp = turned(cb - vec2(0.035 + 0.085 * float(i), 0.028), i == 0 ? 0.25 : -0.35);
		float bend = pp.y + 5.0 * pp.x * pp.x;
		ink(c, i == 0 ? vec3(0.86, 0.14, 0.08) : vec3(0.96, 0.62, 0.10), max(abs(bend) - 0.0145 * (1.0 - smoothstep(-0.01, 0.050, pp.x)), abs(pp.x) - 0.050), w);
		ink(c, vec3(0.28, 0.50, 0.16), stick(pp, vec2(-0.048, -0.012), vec2(-0.062, -0.006), 0.0055), w);
	}
	return c;
}

// ---- 2: a goal. The field from behind the one who takes it, at t seconds of it (the kick is at 1.6, the net at 2.5)
vec3 the_goal(vec2 p, float t, float w) {
	float joy = smoothstep(2.55, 2.9, t);
	// the crowd: two sides of it, and one of them has a better evening
	vec2 g = p * vec2(30.0, 25.0);
	float row = floor(g.y);
	g.x += 0.5 * mod(row, 2.0);
	vec2 id = vec2(floor(g.x), row);
	float who = hash2(id + 5.0);
	bool below = p.x + 0.02 * sin(row * 4.0) > 0.0;
	float hop = abs(sin(t * (5.0 + 2.0 * who) + who * 6.3)) * (below ? 0.10 + 0.42 * joy : 0.10 * (1.0 - joy));
	vec2 q = fract(g) - vec2(0.5, 0.42 + hop * 0.6);
	vec3 shirt = below ? (who < 0.45 ? vec3(0.78, 0.14, 0.10) : (who < 0.75 ? vec3(0.20, 0.12, 0.14) : vec3(0.95, 0.52, 0.12))) : (who < 0.45 ? vec3(0.94, 0.95, 1.0) : (who < 0.75 ? vec3(0.96, 0.78, 0.30) : vec3(0.46, 0.68, 0.94)));
	vec3 face = below ? vec3(0.74, 0.28, 0.22) : vec3(0.80, 0.60, 0.48) * (0.6 + 0.5 * hash2(id));
	vec3 c = mix(vec3(0.13, 0.12, 0.19), vec3(0.20, 0.18, 0.26), hash2(id + 1.0));
	float gw = w * 30.0;
	c = mix(c, shirt * 0.72, 1.0 - smoothstep(0.30 - gw * 0.5, 0.30 + gw * 0.5, length(vec2(q.x, max(q.y + 0.42, 0.0)))));
	c = mix(c, face * 0.86, 1.0 - smoothstep(0.17 - gw * 0.5, 0.17 + gw * 0.5, length(q - vec2(0.0, 0.10))));
	c *= mix(1.0, 0.45, smoothstep(0.20, 0.52, p.y));
	c += vec3(0.30, 0.32, 0.38) * exp(-length((p - vec2(-0.62, 0.52)) * vec2(1.0, 1.6)) * 5.0) + vec3(0.30, 0.32, 0.38) * exp(-length((p - vec2(0.62, 0.52)) * vec2(1.0, 1.6)) * 5.0);
	// boards along the line: a halo, horns, a halo...
	float slide = p.x + t * 0.03;
	vec2 bd = vec2((fract(slide * 4.0) - 0.5) / 4.0, p.y - 0.185);
	bool gold = mod(floor(slide * 4.0), 2.0) < 0.5;
	ink(c, gold ? vec3(0.16, 0.34, 0.62) : vec3(0.30, 0.06, 0.07), p.y - 0.212, w);
	if (p.y < 0.215) {
		if (gold) {
			ink(c, GOLD, abs(oval(bd, vec2(0.036, 0.012))) - 0.0035, w);
		} else {
			ink(c, vec3(0.98, 0.50, 0.14), horn(vec2(abs(bd.x) - 0.010, bd.y + 0.013), 0.027), w);
		}
	}
	// the grass, mown in stripes, and its lines
	float far = 0.15 / max(0.31 - p.y, 0.01);
	vec2 f = vec2(p.x * far, far);
	vec3 grass = mix(vec3(0.20, 0.50, 0.17), vec3(0.27, 0.60, 0.21), smoothstep(-0.12, 0.12, sin(f.y * 28.0)));
	grass *= 0.92 + 0.12 * noise2(vec2(f.x * 90.0, f.y * 260.0));
	float lw = w * 1.6;
	float line = abs(abs(f.x) - 0.46) / far - 0.0032;
	line = max(line, 0.52 - f.y);
	line = min(line, max(abs(p.y - (0.31 - 0.15 / 0.52)) - 0.0042, abs(f.x) - 0.462));
	line = min(line, abs(p.y - 0.158) - 0.0028);
	line = min(line, max(abs(length((f - vec2(0.0, 0.52)) * vec2(1.0, 1.3)) - 0.15) / far - 0.003, f.y - 0.52));
	grass = mix(grass, vec3(0.93, 0.96, 0.92), clamp(0.5 - line / lw, 0.0, 1.0) * 0.9);
	c = mix(c, grass, clamp(0.5 - (p.y - 0.162) / w, 0.0, 1.0));
	// the goal, its net giving where the ball hits it
	vec2 mark = vec2(0.175, 0.315);
	float give = t > 2.5 ? exp(-(t - 2.5) * 2.2) * cos((t - 2.5) * 11.0) : 0.0;
	vec2 n = p - vec2(0.0, 0.158);
	vec2 to = p - mark;
	n -= to * give * 0.55 * exp(-dot(to, to) * 130.0);
	float mouth = box(p - vec2(0.0, 0.265), vec2(0.265, 0.107), 0.002);
	vec2 mesh = abs(fract(vec2(n.x + n.y, n.x - n.y) * 38.0) - 0.5);
	float nw = w * 38.0;
	float net = 1.0 - smoothstep(0.055, 0.055 + nw, 0.5 - max(mesh.x, mesh.y));
	wash(c, vec3(0.10, 0.12, 0.16), mouth, w, 0.30);
	wash(c, vec3(0.95), mouth, w, 0.62 * net / (1.0 + nw * 1.5));
	// the keeper: an angel, and it guesses wrong
	float dive = smoothstep(1.72, 2.4, t);
	vec2 kp = p - vec2(mix(0.02 * sin(t * 3.0), -0.085, dive), 0.158 + 0.055 * sin(3.14159 * clamp(dive, 0.0, 1.0)) + 0.030 * dive);
	kp = turned(kp, 1.25 * dive);
	vec2 kb = vec2(abs(kp.x), kp.y);
	ink(c, vec3(0.90, 0.94, 1.0), min(oval(turned(kb - vec2(0.030, 0.092), 0.5), vec2(0.011, 0.040)), oval(turned(kb - vec2(0.036, 0.078), 0.95), vec2(0.009, 0.032))), w);
	ink(c, vec3(0.22, 0.30, 0.52), stick(kb, vec2(0.010, 0.045), vec2(0.016, 0.006), 0.0068), w);
	ink(c, vec3(0.98, 0.80, 0.26), box(kp - vec2(0.0, 0.074), vec2(0.019, 0.032), 0.010), w);
	vec2 kh = vec2(mix(0.042, 0.022, dive), mix(0.085 + 0.006 * sin(t * 9.0), 0.158, dive));
	ink(c, vec3(0.98, 0.80, 0.26), stick(kb, vec2(0.016, 0.095), kh, 0.0070), w);
	ink(c, vec3(1.0), disc(kb - kh, 0.0095), w);
	ink(c, SKIN, disc(kp - vec2(0.0, 0.122), 0.0155), w);
	ink(c, vec3(0.92, 0.72, 0.30), max(disc(kp - vec2(0.0, 0.126), 0.0165), 0.122 - kp.y), w);
	ink(c, vec3(1.0, 0.92, 0.55), abs(oval(kp - vec2(0.0, 0.150), vec2(0.017, 0.0050))) - 0.0022, w);
	// posts and bar
	float post = min(box(p - vec2(0.0, 0.374), vec2(0.272, 0.0058), 0.004), max(abs(abs(p.x) - 0.267) - 0.0055, abs(p.y - 0.265) - 0.110));
	ink(c, vec3(0.55, 0.57, 0.62), post - 0.0015, w);
	ink(c, vec3(0.98), post, w);
	// the ball
	vec2 rest = vec2(-0.060, -0.215);
	float k = clamp((t - 1.6) / 0.9, 0.0, 1.0);
	vec2 ball = mix(rest, mark, k) + vec2(0.075 * sin(k * 3.14159), 0.070 * sin(k * 3.14159));
	float br = mix(0.033, 0.0125, sqrt(k));
	if (t > 2.5) {
		float fall = min(t - 2.5, 0.52);
		ball = mark + vec2(0.012 * give, -0.50 * fall * fall) + vec2(-0.02, 0.0) * smoothstep(0.3, 0.9, t - 2.5);
	}
	wash(c, vec3(0.05, 0.14, 0.05), oval(p - vec2(mix(rest.x, mark.x, k), mix(rest.y - 0.030, 0.160, k)), vec2(br * 1.1, br * 0.34)), w * 3.0, 0.55 * step(t, 2.5));
	vec2 bp = turned((p - ball) / br, -t * 9.0 * step(1.6, t) * step(t, 3.0));
	ink(c, vec3(0.42, 0.44, 0.50), disc(p - ball, br), w);
	ink(c, vec3(0.99), disc(p - ball - vec2(-0.10, 0.12) * br, br * 0.88), w);
	float spots = disc(bp, 0.30);
	for (int i = 0; i < 5; i++) {
		float a = 1.2566 * float(i);
		spots = min(spots, disc(bp - vec2(cos(a), sin(a)) * 0.88, 0.24));
	}
	ink(c, vec3(0.13, 0.13, 0.17), max(spots * br, disc(p - ball, br * 0.96)), w);
	// the one who takes it: a demon from behind, in black and gold, a flame on its back
	float run = clamp(t / 1.6, 0.0, 1.0);
	vec2 me = mix(vec2(-0.58, -0.66), vec2(-0.200, -0.306), run * run * (3.0 - 2.0 * run));
	float after = smoothstep(1.6, 2.1, t);
	me += vec2(-0.02, 0.012) * after + vec2(0.0, 0.050 * abs(sin(t * 6.5)) * joy);
	float big = mix(1.30, 1.0, run);
	vec2 a = (p - me) / big;
	float step_ = sin(t * 11.0) * (1.0 - after) * step(t, 1.45);
	float kick = smoothstep(1.38, 1.60, t) * (1.0 - smoothstep(1.75, 2.15, t));
	float back = smoothstep(1.05, 1.38, t) * (1.0 - smoothstep(1.42, 1.58, t));
	a = turned(a, -0.06 * step_ + 0.12 * kick);
	vec3 skin = vec3(0.78, 0.20, 0.15);
	vec2 hip = vec2(0.030, 0.155);
	vec2 fl = vec2(-0.040 - 0.018 * step_, 0.0 + 0.035 * max(step_, 0.0));
	vec2 fr = vec2(0.045 + 0.10 * kick - 0.05 * back, 0.0 + 0.035 * max(-step_, 0.0) + 0.085 * kick + 0.05 * back);
	vec2 sway = vec2(0.030 * sin(t * 5.0), 0.0);
	ink(c, skin * 0.8, min(stick(a, vec2(0.0, 0.150), vec2(-0.065, 0.105) + sway, 0.0062), stick(a, vec2(-0.065, 0.105) + sway, vec2(-0.115, 0.150) + sway * 1.6, 0.0052)), w / big);
	vec2 tip = a - vec2(-0.122, 0.158) - sway * 1.6;
	ink(c, skin * 0.6, max(abs(tip.x) + abs(tip.y) - 0.015, -0.1), w / big);
	ink(c, skin, min(stick(a, vec2(-hip.x, hip.y), fl + vec2(0.0, 0.055), 0.0165), stick(a, hip, fr + vec2(0.0, 0.055), 0.0165)), w / big);
	ink(c, vec3(0.92, 0.70, 0.22), min(stick(a, fl + vec2(0.0, 0.060), fl + vec2(0.0, 0.020), 0.0160), stick(a, fr + vec2(0.0, 0.060), fr + vec2(0.0, 0.020), 0.0160)), w / big);
	ink(c, vec3(0.10), min(oval(a - fl - vec2(0.0, 0.006), vec2(0.020, 0.012)), oval(a - fr - vec2(0.004, 0.006), vec2(0.022, 0.012))), w / big);
	ink(c, vec3(0.92, 0.70, 0.22), max(box(a - vec2(0.0, 0.148), vec2(0.054, 0.034), 0.016), -max(abs(a.x) - 0.007, a.y - 0.135)), w / big);
	float cheer = joy;
	vec2 hl = mix(vec2(-0.092, 0.185 + 0.045 * step_), vec2(-0.100, 0.400), cheer);
	vec2 hr = mix(vec2(0.092, 0.185 - 0.045 * step_), vec2(0.100, 0.400), cheer);
	vec2 jl = mix(vec2(-0.084, 0.235), vec2(-0.094, 0.325), cheer);
	vec2 jr = mix(vec2(0.084, 0.235), vec2(0.094, 0.325), cheer);
	ink(c, skin, min(stick(a, jl, hl, 0.0125), stick(a, jr, hr, 0.0125)), w / big);
	ink(c, skin, min(disc(a - hl, 0.0165), disc(a - hr, 0.0165)), w / big);
	vec3 jersey = mix(vec3(0.10, 0.09, 0.12), vec3(0.24, 0.22, 0.28), smoothstep(-0.05, 0.05, a.x));
	ink(c, jersey, min(stick(a, vec2(-0.046, 0.290), jl, 0.0185), stick(a, vec2(0.046, 0.290), jr, 0.0185)), w / big);
	ink(c, jersey, box(a - vec2(0.0, 0.238), vec2(0.060, 0.076), 0.026), w / big);
	ink(c, vec3(0.92, 0.70, 0.22), max(box(a - vec2(0.0, 0.238), vec2(0.060, 0.076), 0.026), abs(a.y - 0.176) - 0.005), w / big);
	little_flame(c, (a - vec2(0.0, 0.245)), 0.42, 0.0, w / big);
	vec2 hh = a - vec2(0.0, 0.352);
	ink(c, vec3(0.90, 0.78, 0.60), horn(turned(vec2(abs(hh.x) - 0.018, hh.y - 0.024), -0.35), 0.050), w / big);
	ink(c, skin * 0.92, min(oval(hh, vec2(0.036, 0.040)), max(oval(turned(vec2(abs(hh.x) - 0.040, hh.y), -0.9), vec2(0.007, 0.017)), 0.02 - abs(hh.x))), w / big);
	ink(c, vec3(0.13, 0.08, 0.09), max(oval(hh - vec2(0.0, 0.006), vec2(0.037, 0.038)), -hh.y - 0.012 - 0.006 * sin(hh.x * 300.0)), w / big);
	// paper coming down
	if (joy > 0.0) {
		vec2 cf = vec2(p.x + 0.02 * sin(p.y * 9.0 + t * 2.0), p.y + (t - 2.5) * 0.30) * vec2(17.0, 14.0);
		vec2 ci = floor(cf);
		float ch = hash2(ci + 70.0);
		vec2 cq = turned(fract(cf) - vec2(0.3 + 0.4 * ch, 0.5), t * (2.0 + 3.0 * ch) + ch * 9.0);
		vec3 cc = ch < 0.35 ? GOLD : (ch < 0.7 ? vec3(0.88, 0.18, 0.12) : vec3(0.98));
		wash(c, cc, max(abs(cq.x) - 0.13, abs(cq.y) - 0.07 * (0.4 + 0.6 * abs(sin(t * 4.0 + ch * 20.0)))), w * 17.0, joy * step(0.45, fract(ch * 7.3)) * step(0.5 - (t - 2.5) * 0.5, p.y));
	}
	return c;
}

vec3 goal(vec2 p, float clock, float w) {
	float t = mod(clock, 10.5);
	// a halo opens over the picture: what is inside it is the next one
	float r1 = 2.0 * smoothstep(4.5, 5.3, t) * smoothstep(4.5, 5.3, t);
	float r2 = 2.0 * smoothstep(9.6, 10.4, t) * smoothstep(9.6, 10.4, t);
	float at = length(p * vec2(0.8, 1.0));
	bool again = t > 4.5 && at < r1 && !(t > 9.6 && at < r2);
	float then = t;
	vec2 q = p;
	float w2 = w;
	if (again) {
		// the same goal, slowly, from close by
		float zoom = mix(1.7, 2.3, smoothstep(4.8, 9.0, t));
		q = p / zoom + mix(vec2(0.0, 0.10), vec2(0.13, 0.24), smoothstep(5.0, 8.0, t));
		w2 = w / zoom;
		then = 1.72 + (t - 5.0) * 0.27;
	} else if (t > 9.6 && at < r2) {
		then = 0.0;
	}
	vec3 c = the_goal(q, then, w2);
	// how it stands: a halo and its goals, horns and theirs
	vec2 s = p - vec2(-0.60, 0.405);
	wash(c, vec3(0.05, 0.06, 0.12), box(s, vec2(0.215, 0.043), 0.043), w, 0.86);
	ink(c, GOLD, abs(oval(s - vec2(-0.165, 0.0), vec2(0.026, 0.010))) - 0.0036, w);
	ink(c, vec3(0.95, 0.34, 0.16), horn(vec2(abs(s.x - 0.165) - 0.007, s.y + 0.016), 0.032), w);
	bool scored = again || (then >= 2.5);
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		wash(c, i < 2 ? GOLD : vec3(0.24, 0.25, 0.32), disc(s - vec2(-0.110 + 0.034 * f, 0.0), 0.0105), w, 1.0);
		wash(c, (i == 2 || i == 1 || (i == 0 && scored)) ? vec3(0.95, 0.34, 0.16) : vec3(0.24, 0.25, 0.32), disc(s - vec2(0.042 + 0.034 * f, 0.0), 0.0105), w, 1.0);
	}
	if (again) {
		// (seen again: two arrows going back)
		vec2 b = p - vec2(0.70, 0.405);
		wash(c, vec3(0.05, 0.06, 0.12), box(b, vec2(0.085, 0.043), 0.043), w, 0.86);
		float pulse = 0.65 + 0.35 * sin(clock * 3.0);
		for (int i = 0; i < 2; i++) {
			vec2 e = b - vec2(-0.018 + 0.036 * float(i), 0.0);
			wash(c, vec3(1.0), max(abs(e.y) - 0.62 * (e.x + 0.016), e.x - 0.014), w, pulse);
		}
	}
	float edge = (t > 4.5 && t < 5.4) ? abs(at - r1) : ((t > 9.6) ? abs(at - r2) : 9.0);
	ink(c, vec3(1.0, 0.86, 0.42), edge - 0.034, w);
	ink(c, vec3(1.0, 0.97, 0.80), edge - 0.014, w);
	return c;
}

// ---- 3: nothing on. Or is there?
vec3 untuned(vec2 p, float t, float w) {
	float tick = floor(t * 15.0);
	vec2 cell = vec2(floor(p.x * 150.0), floor(p.y * 118.0));
	float n = hash2(cell + vec2(tick * 37.0, tick * 91.0));
	n = mix(n, hash2(vec2(floor(p.x * 34.0), cell.y) + tick * 53.0), 0.35);
	float fine = clamp(w * 100.0, 0.0, 1.0);   // (from afar: an even gray, not sparkle)
	n = mix(n, 0.46, fine);
	float band = 0.5 + 0.5 * sin((p.y + t * 0.17) * 6.2832);
	float v = 0.16 + 0.42 * n + 0.10 * pow(band, 6.0);
	v *= 0.86 + 0.14 * sin(p.y * 740.0) * (1.0 - fine);
	// somebody is standing there, a while
	float seen = bump01(0.35, 0.95, fract(t * 0.07));
	vec2 q = p - vec2(0.10 * sin(floor(t * 0.07) * 2.4), -0.06);
	q.x += 0.012 * (hash2(vec2(cell.y, tick)) - 0.5) + 0.05 * step(0.93, hash2(vec2(floor(p.y * 24.0), tick)));
	vec2 b = vec2(abs(q.x), q.y);
	float d = min(oval(q - vec2(0.0, 0.06), vec2(0.105, 0.130)), oval(q - vec2(0.0, -0.32), vec2(0.27, 0.27)));
	d = min(d, horn(turned(vec2(b.x - 0.052, q.y - 0.150), -0.4), 0.15));
	v *= 1.0 - 0.52 * seen * smoothstep(0.03, -0.03, d);
	vec3 c = vec3(v) * vec3(0.92, 0.97, 1.06);
	float look = seen * (1.0 - bump01(0.60, 0.63, fract(t * 0.07)));
	float eye = oval(turned(b - vec2(0.040, 0.075), 0.3), vec2(0.018, 0.0085));
	c += vec3(0.95, 0.42, 0.10) * look * (smoothstep(0.004, -0.004, eye) * 0.75 + 0.22 * exp(-max(eye, 0.0) * 40.0));
	return c;
}

vec3 show(vec2 p, float t, float w) {
	if (program == 0) {
		return weather(p, t, w);
	}
	if (program == 1) {
		return cooking(p, t, w);
	}
	if (program == 2) {
		return goal(p, t, w);
	}
	return untuned(p, t, w);
}
"""
