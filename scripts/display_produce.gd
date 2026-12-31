# The fruit, vegetables and heaven's bread in the market bins (Ted, Dec 23: the goods on display did not match the rest of
# the builds; the fruit had six flat sides). Round shapes, and a shader of their own for the skin of each: streaks and
# lenticels on an apple, russet on a pear, the veins of a cabbage, the rings of a carrot, papery onions, dirty potatoes,
# and the heavenly market's golden apples, pomegranates, star fruit, pearls, manna and honeycomb.
#
# A bin is laid out as a Heap first and written out at the end: a triangle that lies inside a neighbor or under the bed, or
# that no view from above or from the side reaches, is never drawn, which pays for the rounder shapes. Everything goes into one bucket whose corners say what they are:
#   UV2.y  the substance (the numbers below) + a seed      COLOR  the color as seen, its alpha per substance
#   UV     where on the thing it is
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const DG = preload("res://scripts/display_goods.gd")

const BED := 0        # more of the same, down in the dark between the pieces: alpha their radius in metres
const APPLE := 1      # turned: UV once round and up; alpha how much of its ground color shows
const PEAR := 2       # the same; alpha its blush
const CABBAGE := 3    # a leaf: UV.x -1..1 across it, UV.y up it
const CARROT := 4     # turned, its crown at 0
const ONION := 5      # turned
const BEET := 6       # turned, its tail at 0
const POTATO := 7     # turned
const GREENS := 8     # leaf or stalk: UV.x -1..1 across, UV.y along
const STEM := 9
const GOLDEN := 10    # heaven's apple: turned, it glows a little; alpha how pale
const POME := 11      # a pomegranate's skin: turned; alpha its blush
const ARILS := 12     # its cut face: UV from the middle, 1 at the rim
const STAR := 13      # a star fruit: UV.y 0 in a groove, 1 on a ridge
const STARCUT := 14   # a slice of one: UV from the middle, 1 at a point
const PEARL := 15
const MANNA := 16     # a round loaf: UV from the middle of its top, 1 at its foot
const CLOUD := 17     # cloud-bread: alpha how toasted
const COMB := 18      # honeycomb: UV in metres across the slab

const CODE := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
COMMON
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	sub = int(floor(UV2.y + 0.004));
	sd = fract(UV2.y + 0.004) * 37.0;
}
// small round spots, one to a cell
float spots(vec3 p, float size) {
	vec3 i = floor(p);
	vec3 o = vec3(h3(i + 0.3), h3(i + 7.7), h3(i + 13.1)) * 0.5 + 0.25;
	return 1.0 - smoothstep(size * 0.45, size, length(p - i - o));
}
// packed cells: how far to the nearest middle, how far from its edge, its number; and the way to that middle
vec3 cells(vec2 p, out vec2 to) {
	vec2 i = floor(p); vec2 f = p - i;
	float a = 9.0; float b = 9.0; float id = 0.0; to = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 n = vec2(float(x), float(y));
			vec2 d = n + vec2(h3(vec3(i + n, 1.7)), h3(vec3(i + n, 9.2))) * 0.7 + 0.15 - f;
			float l = dot(d, d);
			if (l < a) { b = a; a = l; id = h3(vec3(i + n, 5.5)); to = d; } else if (l < b) { b = l; }
		}
	}
	return vec3(sqrt(a), sqrt(b) - sqrt(a), id);
}
void fragment() {
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	vec2 q = UV;
	float w = length(fwidth(lp)) * 0.7;
	float rough = 0.5;
	float spec = 0.4;
	float metal = 0.0;
	float sss = 0.0;
	float ao = 1.0;
	float glow = 0.0;
	vec3 g = vec3(0.0);
	vec2 gq = vec2(0.0);
	float s90 = seen(95.0, w);
	float s300 = seen(320.0, w);
	vec4 n1 = nd(lp * 27.0 + sd);
	vec4 n2 = nd(lp * 95.0 + sd * 2.0);
	vec4 n3 = nd(lp * 320.0);
	n2.x = mix(0.5, n2.x, s90);
	n3.x = mix(0.5, n3.x, s300);
	vec2 dir = vec2(cos(q.x * 6.28318), sin(q.x * 6.28318));
	if (sub == 0) {
		// ---- more of the same down in the shadow
		vec2 p = (abs(ln.y) > 0.55 ? lp.xz : vec2(lp.x + lp.z, lp.y)) * (0.52 / max(a, 0.02));
		vec2 to;
		vec3 k = cells(p + sd, to);
		float dome = 1.0 - smoothstep(0.1, 0.75, k.x);
		c *= (0.16 + 0.34 * dome) * (0.8 + 0.4 * k.z) * (0.85 + 0.3 * n2.x);
		gq = to * 0.02;
		ao = 0.6;
		rough = 0.7;
		spec = 0.2;
	} else if (sub == 1 || sub == 10) {
		// ---- an apple: streaks from the stalk down, pale spots, russet in the hollow
		float st = nd(vec3(dir * 6.0 + sd, q.y * 1.3)).x * 0.4 + nd(vec3(dir * 17.0 + sd, q.y * 1.9)).x * 0.6;
		float top = smoothstep(0.85, 1.0, q.y);
		float bot = smoothstep(0.14, 0.0, q.y);
		float dot_ = spots(lp * 165.0 + sd, 0.17) * seen(110.0, w);
		if (sub == 1) {
			bool green = c.g > c.r;
			vec3 ground = green ? vec3(0.88, 0.55, 0.32) : vec3(0.93, 0.72, 0.28);
			float m = smoothstep(0.35, 0.95, a + (st - 0.5) * 0.7);
			c = mix(c, ground, m * (green ? 0.45 : 0.68));
			c *= 0.84 + 0.32 * st;
			c = mix(c, green ? vec3(0.9, 0.95, 0.7) : vec3(0.97, 0.84, 0.6), dot_ * 0.6);
			c = mix(c, vec3(0.5, 0.42, 0.16), top * (0.5 + 0.5 * n2.x));
			c = mix(c, vec3(0.26, 0.17, 0.09), bot * 0.85);
			rough = 0.27 + 0.14 * n1.x + 0.35 * max(top, bot);
			spec = 0.55;
		} else {
			c = mix(c, vec3(1.0, 0.94, 0.66), clamp(a * 0.8 + (st - 0.5) * 0.4, 0.0, 0.85));
			c = mix(c, c * vec3(0.86, 0.62, 0.32), smoothstep(0.5, 0.2, st) * 0.22 + 0.2 * smoothstep(0.55, 0.8, n1.x));
			c = mix(c, vec3(1.0, 0.97, 0.8), dot_ * 0.6);
			c = mix(c, vec3(0.55, 0.34, 0.08), top * 0.8 + bot * 0.6);
			metal = 0.45;
			rough = 0.24 + 0.12 * n1.x + 0.2 * max(top, bot);
			spec = 0.6;
			glow = 0.26 * (1.0 - 0.7 * max(top, bot));
		}
		ao = 1.0 - 0.45 * top - 0.3 * bot;
		g = n1.yzw * 27.0 * 0.0008;
	} else if (sub == 2) {
		// ---- a pear: russet round the stalk and the eye and in patches
		float rus = smoothstep(0.55, 0.78, n1.x * 0.6 + n2.x * 0.3 + 0.35 * smoothstep(0.75, 1.0, q.y) + 0.35 * smoothstep(0.2, 0.0, q.y));
		c = mix(c, vec3(0.86, 0.42, 0.17), clamp(a * 0.75 + (n1.x - 0.5) * 0.25, 0.0, 1.0) * 0.75);
		c *= 0.9 + 0.2 * n1.x;
		c = mix(c, vec3(0.6, 0.41, 0.19) * (0.85 + 0.3 * n3.x), rus * 0.78);
		c = mix(c, vec3(0.5, 0.36, 0.15), spots(lp * 190.0 + sd, 0.17) * 0.6 * seen(120.0, w));
		c = mix(c, vec3(0.2, 0.13, 0.07), smoothstep(0.1, 0.02, q.y) * 0.9);
		rough = 0.38 + 0.3 * rus;
		spec = 0.45;
		g = n1.yzw * 27.0 * 0.0016 + n3.yzw * 320.0 * 0.00006 * rus * s300;
		sss = 0.06;
	} else if (sub == 3) {
		// ---- a cabbage leaf: a thick pale rib, veins branching off it, puckered between, a waxy bloom
		float x = abs(q.x);
		float y = q.y;
		float wob = (n1.x - 0.5) * 0.5;
		float rib = smoothstep(0.1 * (1.15 - y) + 0.03, 0.02 * (1.1 - y), x);
		float s = y * 5.2 - x * (2.9 - y) + wob + (q.x > 0.0 ? 0.5 : 0.0);
		float l = abs(fract(s) - 0.5);
		float vein = smoothstep(0.1, 0.015, l) * smoothstep(1.05, 0.25, x);
		float s2 = x * 9.0 + y * 4.0 + n1.x * 1.4;
		float fine = smoothstep(0.1, 0.0, abs(fract(s2) - 0.5)) * seen(90.0, w) * 0.5;
		vec3 pale = vec3(0.84, 0.91, 0.68);
		c *= 0.82 + 0.34 * n1.x;
		c = mix(c, c * vec3(1.25, 1.2, 1.1), smoothstep(0.75, 1.0, y));
		c = mix(c, vec3(0.62, 0.74, 0.68), 0.2 * smoothstep(0.35, 0.7, nd(lp * 14.0 + sd).x));   // (the bloom)
		c = mix(c, pale, clamp(rib * 0.95 + vein * 0.55 + fine * 0.3, 0.0, 1.0));
		ao = 1.0 - 0.3 * smoothstep(0.25, 0.0, y) - 0.12 * smoothstep(0.1, 0.24, l) * (1.0 - rib);
		g = (n1.yzw * 27.0 * 0.0034 + n2.yzw * 95.0 * 0.0006 * s90) * (1.0 - rib);
		gq.y = (fract(s) - 0.5) * vein * -0.012;
		rough = 0.5;
		spec = 0.4;
		sss = 0.18;
	} else if (sub == 4) {
		// ---- a carrot: creases part way round, dirt in them, a green shoulder
		float t = q.y * 23.0 + (n1.x - 0.5) * 0.7;
		float id = floor(t);
		float on = step(0.6, h3(vec3(id, floor(q.x * 3.0 + h3(vec3(id, 3.0, sd)) * 3.0), floor(sd * 7.0))));
		float d = fract(t) - 0.5;
		float cr = smoothstep(0.13, 0.0, abs(d)) * on * seen(260.0, w);
		c = mix(c, vec3(0.99, 0.62, 0.22), n1.x * 0.32);
		c *= 0.93 + 0.14 * nd(vec3(dir * 9.0, q.y * 3.0) + sd).x;
		c = mix(c, vec3(0.55, 0.27, 0.08), cr * 0.5);
		c = mix(c, vec3(0.5, 0.45, 0.14), smoothstep(0.17, 0.02, q.y) * 0.75);
		c = mix(c, vec3(0.45, 0.3, 0.16), smoothstep(0.62, 0.8, n1.x) * 0.4);
		gq.y = d * cr * -0.02;
		rough = 0.42 + 0.3 * cr;
	} else if (sub == 5) {
		// ---- an onion: papery skin, fine lines from root to neck, a torn patch
		float ln1 = nd(vec3(dir * 12.0 + sd, q.y * 0.7)).x;
		float f = abs(fract(q.x * 34.0 + (ln1 - 0.5) * 0.5) - 0.5);
		c = mix(c * vec3(0.7, 0.6, 0.52), c * vec3(1.18, 1.14, 1.08), ln1);
		c *= 1.0 - 0.24 * smoothstep(0.15, 0.02, f) * seen(150.0, w);
		float torn = smoothstep(0.66, 0.7, n1.x * 0.8 + 0.2 * n2.x);
		c = mix(c, mix(c, vec3(0.95, 0.83, 0.6), 0.55), torn);
		ao = 1.0 - 0.25 * smoothstep(0.62, 0.67, n1.x * 0.8 + 0.2 * n2.x) * (1.0 - torn);
		float neck = smoothstep(0.7, 0.88, q.y);
		float root = smoothstep(0.17, 0.05, q.y);
		c = mix(c, vec3(0.7, 0.52, 0.3) * (0.65 + 0.6 * ln1), neck * 0.8);
		c = mix(c, vec3(0.55, 0.44, 0.3) * (0.5 + 0.9 * n3.x), root * 0.9);
		rough = 0.26 + 0.12 * ln1 + 0.4 * max(neck, root) - 0.06 * torn;
		spec = 0.55;
		g = n1.yzw * 27.0 * 0.0012;
		sss = 0.1;
	} else if (sub == 6) {
		// ---- a beet: scarred rings round its crown, earth still on it
		float top = smoothstep(0.62, 0.92, q.y);
		float ring = abs(fract(q.y * 17.0 + n1.x * 0.8) - 0.5);
		c *= 0.82 + 0.4 * nd(vec3(dir * 6.0 + sd, q.y * 3.0)).x;
		c = mix(c, vec3(0.42, 0.27, 0.2) * (0.7 + 0.6 * n2.x), top * 0.75);
		c *= 1.0 - 0.3 * smoothstep(0.2, 0.0, ring) * (0.25 + 0.75 * top) * seen(120.0, w);
		c = mix(c, vec3(0.42, 0.3, 0.2), smoothstep(0.56, 0.72, n1.x * 0.6 + n2.x * 0.4) * 0.6);
		c = mix(c, vec3(0.5, 0.25, 0.24), smoothstep(0.3, 0.05, q.y) * 0.5);
		rough = 0.55 + 0.2 * top;
		g = n1.yzw * 27.0 * 0.0016 + n2.yzw * 95.0 * 0.0003 * s90;
	} else if (sub == 7) {
		// ---- a potato: freckled, netted, eyes with a brow over each, dry earth
		vec2 to;
		vec2 e = vec2(q.x * 5.0, q.y * 3.4) + sd;
		vec3 k = cells(e, to);
		float eye = smoothstep(0.17, 0.04, length(to * vec2(0.75, 1.5))) * step(0.68, k.z) * smoothstep(0.02, 0.15, q.y) * smoothstep(0.98, 0.85, q.y);
		float brow = smoothstep(0.07, 0.02, abs(length(to * vec2(0.65, 1.4)) - 0.2)) * step(to.y, -0.05) * step(0.68, k.z);
		c *= 0.86 + 0.26 * n1.x;
		c = mix(c, c * vec3(0.74, 0.64, 0.52), smoothstep(0.5, 0.72, n2.x) * 0.6);
		c = mix(c, vec3(0.38, 0.26, 0.15), spots(lp * 130.0 + sd, 0.2) * 0.55 * seen(90.0, w));
		c = mix(c, vec3(0.34, 0.25, 0.17), smoothstep(0.55, 0.75, nd(lp * 19.0 + sd * 3.0).x) * 0.6);
		c = mix(c, c * 0.55, max(eye, brow * 0.5));
		ao = 1.0 - 0.3 * eye;
		gq = to * eye * -0.02;
		g = n1.yzw * 27.0 * 0.0022 + n2.yzw * 95.0 * 0.0005 * s90 + n3.yzw * 320.0 * 0.0001 * s300;
		rough = 0.86;
		spec = 0.25;
	} else if (sub == 8) {
		float rib = smoothstep(0.22, 0.04, abs(q.x));
		float cut = abs(fract(q.y * 7.0 + abs(q.x) * 1.6) - 0.5);
		c *= 0.75 + 0.5 * n1.x;
		c *= 1.0 - 0.3 * smoothstep(0.2, 0.0, cut) * (1.0 - rib);
		c = mix(c, c * 1.5 + 0.06, rib * 0.5);
		rough = 0.55;
		sss = 0.25;
	} else if (sub == 9) {
		c *= 0.65 + 0.7 * nd(vec3(dir * 4.0, q.y * 2.0) + sd).x;
		rough = 0.8;
		spec = 0.25;
	} else if (sub == 11) {
		// ---- a pomegranate: hard shiny leather, flushed and freckled, its crown dry
		float m = smoothstep(0.38, 0.85, a * 0.8 + (n1.x - 0.5) * 0.8 + 0.12);
		c = mix(c, vec3(0.93, 0.56, 0.3), m * 0.65);
		c *= 0.85 + 0.28 * n1.x;
		c = mix(c, vec3(0.5, 0.26, 0.14), spots(lp * 130.0 + sd, 0.2) * 0.5 * seen(90.0, w));
		c = mix(c, vec3(0.45, 0.2, 0.1), smoothstep(0.66, 0.8, n1.x * 0.5 + n2.x * 0.5) * 0.7);
		float cr = smoothstep(0.8, 0.92, q.y);
		c = mix(c, vec3(0.72, 0.4, 0.2) * (0.7 + 0.6 * n2.x), cr * 0.8);
		rough = 0.3 + 0.12 * n2.x + 0.35 * cr;
		spec = 0.5;
		g = n1.yzw * 27.0 * 0.0018 + n2.yzw * 95.0 * 0.00025 * s90;
	} else if (sub == 12) {
		// ---- its cut face: jewels, ruby and gold, packed in chambers of cream pith
		float r = length(q);
		float an = atan(q.y, q.x) + sd;
		float cham = abs(fract(an / 6.28318 * 6.0 + (n1.x - 0.5) * 0.12) - 0.5);
		vec2 to;
		vec3 k = cells(q * 4.3 + sd, to);
		float pith = max(smoothstep(0.84, 0.9, r), smoothstep(0.035, 0.012, cham * r) * step(0.12, r));
		pith = max(pith, smoothstep(0.1, 0.04, k.y));
		vec3 gem = k.z < 0.42 ? vec3(1.0, 0.72, 0.18) : mix(vec3(0.72, 0.02, 0.1), vec3(0.9, 0.12, 0.2), k.z);
		gem *= 0.55 + 0.6 * smoothstep(0.42, 0.0, k.x);
		gem = mix(gem, vec3(1.0, 0.9, 0.8), smoothstep(0.1, 0.03, length(to + vec2(0.1, 0.13))) * 0.8);
		vec3 rind = mix(vec3(0.98, 0.9, 0.7), vec3(0.72, 0.16, 0.13), smoothstep(0.94, 0.985, r));
		c = mix(gem, r > 0.86 ? rind : vec3(0.98, 0.9, 0.72), pith);
		gq = to * (1.0 - pith) * -0.018;
		rough = mix(0.1, 0.6, pith);
		spec = 0.6;
		sss = 0.3;
		glow = (1.0 - pith) * (k.z < 0.42 ? 0.35 : 0.12);
	} else if (sub == 13) {
		// ---- star fruit: waxy, light coming through it, browned along its ridges
		float ridge = smoothstep(0.8, 1.0, q.y);
		c = mix(c * vec3(0.86, 0.8, 0.5), c, smoothstep(0.0, 0.6, q.y));
		c *= 0.88 + 0.24 * nd(vec3(q.x * 22.0, q.y * 4.0, sd)).x;
		c = mix(c, vec3(0.62, 0.5, 0.14), smoothstep(0.93, 1.0, q.y) * (0.35 + 0.5 * n1.x));
		c = mix(c, vec3(0.7, 0.75, 0.25), smoothstep(0.55, 0.8, n1.x) * 0.35);
		c = mix(c, vec3(0.5, 0.36, 0.14), spots(lp * 150.0 + sd, 0.14) * 0.6 * seen(100.0, w));
		rough = 0.24 + 0.1 * n1.x;
		spec = 0.55;
		sss = 0.4;
		glow = 0.1 + 0.1 * ridge;
		g = n1.yzw * 27.0 * 0.0012;
	} else if (sub == 14) {
		// ---- a slice: five wet wedges, a pale heart, a flat seed or two in each
		float r = length(q);
		float an = atan(q.y, q.x) / 6.28318 * 5.0;
		float f = fract(an + 0.5) - 0.5;            // (0 along a point)
		float grain = nd(vec3(an * 9.0, r * 3.0, sd)).x;
		c = mix(vec3(1.0, 0.97, 0.8), c, smoothstep(0.05, 0.5, r)) * (0.88 + 0.24 * grain);
		c = mix(c, vec3(1.0, 0.98, 0.86), smoothstep(0.07, 0.0, abs(abs(f) - 0.5) * r) * 0.7);
		float seed = length(vec2(f * r * 5.0, r - 0.33) * vec2(1.0, 0.55));
		c = mix(c, vec3(0.42, 0.24, 0.09), smoothstep(0.075, 0.05, seed));
		ao = 1.0 - 0.25 * smoothstep(0.11, 0.07, seed) * smoothstep(0.05, 0.075, seed);
		rough = 0.18;
		spec = 0.55;
		sss = 0.45;
		glow = 0.16;
	} else if (sub == 15) {
		// ---- nacre
		float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float h = fract(f * 1.35 + n1.x * 0.5 + sd * 0.1);
		vec3 ir = 0.5 + 0.5 * cos(6.28318 * (h + vec3(0.0, 0.33, 0.62)));
		c = mix(c, mix(c, ir, 0.5) * 1.05, 0.3 + 0.3 * f);
		c *= 0.94 + 0.1 * n1.x;
		rough = 0.13;
		spec = 0.75;
		metal = 0.08;
		glow = 0.13;
		sss = 0.2;
	} else if (sub == 16) {
		// ---- manna: a floured round loaf, a cross cut in it that opened in the oven
		float r = length(q);
		vec2 e = abs(q + (n1.x - 0.5) * 0.05);
		float cutd = min(e.x, e.y);
		float open = 0.085 * smoothstep(0.62, 0.2, r);
		float cut = smoothstep(open, open * 0.6, cutd) * step(0.001, open);
		float ear = smoothstep(open * 1.9, open * 1.05, cutd) * (1.0 - cut) * step(0.004, open);
		float br = clamp(0.35 + 0.5 * smoothstep(0.45, 1.0, r) + (n1.x - 0.5) * 0.5 + 0.35 * ear, 0.0, 1.0);
		c = mix(c, c * vec3(0.78, 0.56, 0.34), br);
		float fl = smoothstep(0.42, 0.62, n1.x * 0.45 + n2.x * 0.35 + 0.32 * smoothstep(0.95, 0.3, r) + (n3.x - 0.5) * 0.25);
		c = mix(c, vec3(0.99, 0.975, 0.94), fl * 0.72 * (1.0 - cut));
		vec3 crumb = vec3(1.0, 0.93, 0.76) * (0.8 + 0.35 * n2.x);
		c = mix(c, crumb, cut);
		ao = 1.0 - 0.3 * cut * smoothstep(open, 0.0, cutd) - 0.2 * smoothstep(0.92, 1.0, r);
		gq = (e.x < e.y ? vec2(sign(q.x), 0.0) : vec2(0.0, sign(q.y))) * (cut + ear * 0.6) * 0.012;
		g = n1.yzw * 27.0 * 0.0014 + n2.yzw * 95.0 * mix(0.0003, 0.0011, cut) * s90;
		rough = 0.82;
		spec = 0.25;
	} else if (sub == 17) {
		// ---- cloud-bread: airy, white, just caught by the heat
		float t = smoothstep(0.3, 0.8, a + (n1.x - 0.5) * 0.5);
		c = mix(c, vec3(0.96, 0.78, 0.48), t * 0.8);
		c = mix(c, vec3(0.99, 0.9, 0.7), smoothstep(0.55, 0.75, n1.x) * 0.35);
		c *= 0.92 + 0.1 * n2.x;
		float pore = spots(lp * 120.0 + sd, 0.28) * seen(80.0, w);
		c *= 1.0 - 0.12 * pore;
		g = n1.yzw * 27.0 * 0.003 + n2.yzw * 95.0 * 0.0007 * s90;
		rough = 0.9;
		spec = 0.2;
		sss = 0.35;
	} else if (sub == 18) {
		// ---- honeycomb: wax walls, honey standing in the cells, some capped, a few empty
		vec2 p = q / 0.019;
		vec2 R = vec2(1.0, 1.7320508);
		vec2 ha = mod(p, R) - R * 0.5;
		vec2 hb = mod(p - R * 0.5, R) - R * 0.5;
		vec2 v = dot(ha, ha) < dot(hb, hb) ? ha : hb;
		vec2 id = p - v;
		float d = 0.5 - max(dot(abs(v), vec2(0.5, 0.8660254)), abs(v.x));
		float px = clamp(fwidth(p.x) + fwidth(p.y), 0.0, 1.0);
		float far = smoothstep(0.35, 1.0, px);
		float wall = smoothstep(0.075 + px * 0.5, 0.045 - min(px, 0.04), d);
		float k = h3(vec3(floor(id * 4.0 + 0.5), 2.0));
		vec3 wax = vec3(0.98, 0.8, 0.42) * (0.88 + 0.24 * n2.x);
		vec3 honey = mix(vec3(0.95, 0.56, 0.08), vec3(0.62, 0.24, 0.02), smoothstep(0.05, 0.4, d) * (0.5 + 0.7 * k));
		vec3 cap = vec3(0.95, 0.72, 0.36) * (0.85 + 0.3 * n2.x);
		vec3 hole = vec3(0.4, 0.2, 0.05) * mix(1.0, 0.4, smoothstep(0.05, 0.35, d));
		bool capped = k > 0.76;
		bool empty = k < 0.08;
		vec3 in_ = capped ? cap : (empty ? hole : honey);
		c = mix(in_, wax, wall);
		c = mix(c, vec3(0.86, 0.54, 0.14), far);
		ao = 1.0 - 0.45 * smoothstep(0.16, 0.05, d) * (1.0 - wall) * (1.0 - far) * (capped ? 0.3 : 1.0);
		gq = v * (capped ? -0.006 : 0.009) * (1.0 - wall) * smoothstep(0.3, 0.05, d) * (1.0 - far);
		rough = mix(capped ? 0.5 : 0.08, 0.55, wall);
		spec = 0.6;
		sss = 0.35;
		glow = capped || empty ? 0.04 : 0.16 * (1.0 - wall);
	}
	vec3 nn = NORMAL;
	vec3 gv = (MODEL_NORMAL_MATRIX * g);
	gv = (VIEW_MATRIX * vec4(gv, 0.0)).xyz;
	gv -= nn * dot(gv, nn);
	nn = normalize(nn - gv / max(1.0, length(gv) * 0.8));
	nn = tip(nn, VERTEX, q, gq);   // (always, never in a branch: derivatives go wrong at its edge and draw dark dashes there)
	NORMAL = nn;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * mix(ao * ao, 1.0, 0.15);
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = ALBEDO * sss;
	EMISSION = ALBEDO * glow;
}
"""

static var _mat: ShaderMaterial


static func material() -> Material:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(CODE.replace("COMMON", DG.COMMON))
	return _mat


static func tool(k: Dictionary, bucket := "produce") -> SurfaceTool:
	return FK.s(k, bucket)


# Things lying together. Each one's sheets are kept (as grids of corners) until emit(), which leaves out every triangle hidden
# inside another thing (each says where its solid middle is with ball()) or under the bed.
class Heap:
	const VIEWS := [Vector3(0, 1, 0), Vector3(0.95, 0.31, 0), Vector3(0, 0.31, 0.95), Vector3(-0.95, 0.31, 0), Vector3(0, 0.31, -0.95), Vector3(0.67, 0.31, 0.67), Vector3(-0.67, 0.31, 0.67),
		Vector3(-0.67, 0.31, -0.67), Vector3(0.67, 0.31, -0.67), Vector3(0.78, 0.6, 0.18), Vector3(-0.18, 0.6, 0.78), Vector3(-0.78, 0.6, -0.18), Vector3(0.18, 0.6, -0.78), Vector3(0.42, 0.6, 0.68), Vector3(-0.68, 0.6, 0.42), Vector3(-0.42, 0.6, -0.68), Vector3(0.68, 0.6, -0.42)]
	var under := Callable()   # (place) -> true under the bed
	var sheets := []          # [thing, substance + seed, places, colors, uvs (row after row), corners a row, flip, a leaf (seen from both sides)?]
	var balls := []           # [thing, middle, radius]
	var thing := 0
	var _views := PackedVector3Array(VIEWS)   # (those that reached the last triangles come first)

	func next() -> void:
		thing += 1

	func ball(c: Vector3, r: float) -> void:
		balls.append([thing, c, r])

	func sheet(xf: Transform3D, sub: float, rows: int, cols: int, at: Callable, flip := true, thin := false) -> void:
		var places := PackedVector3Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		for i in rows + 1:
			for j in cols + 1:
				var q: Array = at.call(i, j)
				places.append(xf * (q[0] as Vector3))
				colors.append(q[1])
				uvs.append(q[2])
		sheets.append([thing, sub, places, colors, uvs, cols + 1, flip, thin])

	# Turned round y: prof [[radius, height], ...] up the outside, times r. rad(v, a) scales the radius; col(v, a) the color;
	# uv(v, a) its place on the thing (once round and up it, if not given).
	func turn(xf: Transform3D, sub: float, prof: Array, r: float, n: int, col: Callable, rad := Callable(), uv := Callable()) -> void:
		var m := prof.size() - 1
		sheet(xf, sub, m, n, func(i: int, j: int) -> Array:
			var v := float(i) / m
			var a := TAU * (j % n) / n
			var k: float = float(prof[i][0]) * r * (float(rad.call(v, a)) if rad.is_valid() else 1.0)
			return [Vector3(cos(a) * k, float(prof[i][1]) * r, sin(a) * k), col.call(v, a), uv.call(v, a) if uv.is_valid() else Vector2(float(j) / n, v)])

	func rod(sub: float, a: Vector3, b: Vector3, r: float, r2: float, col: Color, n := 4) -> void:
		var t := (b - a).normalized()
		var u := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := t.cross(u)
		sheet(Transform3D.IDENTITY, sub, 1, n, func(i: int, j: int) -> Array:
			var an := TAU * (j % n) / n
			return [(a if i == 0 else b) + (u * cos(an) + w * sin(an)) * (r if i == 0 else r2), col, Vector2(float(j) / n * 2.0 - 1.0, i)], false)

	# A leaf, one sheet: from `at` along dir, bent down by droop, its face up.
	func leaf(sub: float, at: Vector3, dir: Vector3, up: Vector3, len: float, wide: float, col: Color, droop := 0.3) -> void:
		var d := dir.normalized()
		var sd := d.cross(up).normalized()
		var un := sd.cross(d)
		sheet(Transform3D.IDENTITY, sub, 3, 2, func(i: int, j: int) -> Array:
			var v := i / 3.0
			var x := j - 1.0
			var half := wide * 0.5 * sin(PI * pow(v, 0.75)) + wide * 0.04
			return [at + d * len * v + sd * x * half + un * (0.3 * half * absf(x) - droop * len * v * v), col.lightened(0.12 * v), Vector2(x, v)], false, true)

	# Which of these places are under the bed or inside another thing than `me`: 1.
	func _hid(at: PackedVector3Array, me: int) -> PackedByteArray:
		var lo := at[0]
		var hi := at[0]
		for p in at:
			lo = lo.min(p)
			hi = hi.max(p)
		var mids := PackedVector3Array()   # (of the balls that reach the box round them all: few do)
		var squares := PackedFloat64Array()
		for b: Array in balls:
			var c: Vector3 = b[1]
			var r: float = b[2]
			if b[0] != me and c.distance_to(c.clamp(lo, hi)) < r + 0.001:
				mids.append(c)
				squares.append(r * r)
		var out := PackedByteArray()
		out.resize(at.size())
		out.fill(0)
		var bed := under.is_valid()
		for i in at.size():
			var p := at[i]
			for k in mids.size():
				if p.distance_squared_to(mids[k]) < squares[k]:
					out[i] = 1
					break
			if bed and out[i] == 0 and under.call(p):
				out[i] = 1
		return out

	# in_bin: seen only from above or from the side, so every triangle that none of those views reaches is left out.
	func emit(st: SurfaceTool, map := Transform3D.IDENTITY, in_bin := true) -> void:
		var tris := []       # per sheet: its triangles' corners (numbers in places), wound to face out
		var walls := PackedVector3Array()
		for s: Array in sheets:
			var at: PackedVector3Array = s[2]
			var n: int = s[5]
			var flip: bool = s[6]
			var hid := _hid(at, s[0])
			var mine := PackedInt32Array()
			for row in range(0, at.size() - n, n):
				for a in range(row, row + n - 1):
					var b := a + n
					var c := b + 1
					var d := a + 1
					var pa := at[a]
					var pb := at[b]
					var pc := at[c]
					var pd := at[d]
					if (hid[a] + hid[c] == 2 and hid[b] + hid[d] == 2) or pa.is_equal_approx(pc):
						continue
					if hid[a] + hid[b] + hid[c] < 3 and not pa.is_equal_approx(pb) and not pb.is_equal_approx(pc):
						mine.append(a)
						mine.append(c if flip else b)
						mine.append(b if flip else c)
						walls.append(pa)
						walls.append(pb)
						walls.append(pc)
					if hid[a] + hid[c] + hid[d] < 3 and not pc.is_equal_approx(pd) and not pa.is_equal_approx(pd):
						mine.append(a)
						mine.append(d if flip else c)
						mine.append(c if flip else d)
						walls.append(pa)
						walls.append(pc)
						walls.append(pd)
			tris.append(mine)
		var mesh := TriangleMesh.new()
		if in_bin:
			mesh.create_from_faces(walls)
		for i in sheets.size():
			var s: Array = sheets[i]
			var at: PackedVector3Array = s[2]
			var colors: PackedColorArray = s[3]
			var uvs: PackedVector2Array = s[4]
			var thin: bool = s[7]
			var mine: PackedInt32Array = tris[i]
			FK.grp(st, s[1])
			for t in range(0, mine.size(), 3):
				if in_bin and not _seen(mesh, at[mine[t]], at[mine[t + 1]], at[mine[t + 2]], thin):
					continue
				for q in mine.slice(t, t + 3):
					st.set_color(colors[q])
					st.set_uv(uvs[q])
					st.add_vertex(map * at[q])

	# Does one of the views reach it, in its middle or near a corner? Those that reached the triangles before come first: what lies side by side
	# is mostly seen through the same gap.
	func _seen(mesh: TriangleMesh, a: Vector3, b: Vector3, c: Vector3, thin: bool) -> bool:
		var n := (c - a).cross(b - a).normalized()
		var m := (a + b + c) / 3.0
		var spots := PackedVector3Array()
		for k in _views.size():
			var v := _views[k]
			var d := n.dot(v)
			if (absf(d) if thin else d) <= 0.08:
				continue
			if mesh.intersect_ray(m + v * 0.0015, v).is_empty():
				_first(k)
				return true
			if spots.is_empty():
				spots = [m.lerp(a, 0.75), m.lerp(b, 0.75), m.lerp(c, 0.75)]
			for p in spots:
				if mesh.intersect_ray(p + v * 0.0015, v).is_empty():
					_first(k)
					return true
		return false

	func _first(k: int) -> void:
		if k > 0:
			var v := _views[k]
			_views.remove_at(k)
			_views.insert(0, v)


static func pose(rng: RandomNumberGenerator, tip: float) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tip, tip)) * Basis(Vector3.BACK, rng.randf_range(-tip, tip))


static func _sd(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(0.0, 0.95)


# ---------------------------------------------------------------- the fruit and vegetables (at: the middle)

const _APPLE := [[0.0, 0.2], [0.24, 0.07], [0.55, 0.07], [0.88, 0.45], [1.0, 0.95], [0.93, 1.42], [0.66, 1.7], [0.3, 1.66], [0.0, 1.4]]
const _PEAR := [[0.0, 0.1], [0.3, 0.02], [0.78, 0.26], [1.0, 0.82], [0.88, 1.35], [0.58, 1.85], [0.44, 2.25], [0.24, 2.46], [0.0, 2.42]]
const _ONION := [[0.0, 0.0], [0.2, -0.02], [0.66, 0.16], [0.98, 0.62], [0.96, 1.08], [0.64, 1.5], [0.26, 1.78], [0.13, 2.1], [0.17, 2.34]]
const _BEET := [[0.0, -0.95], [0.06, -0.5], [0.2, -0.04], [0.68, 0.28], [1.0, 0.82], [0.95, 1.25], [0.62, 1.6], [0.0, 1.68]]
const _CARROT := [[0.0, 0.12], [0.45, 0.0], [0.92, 0.18], [1.0, 0.7], [0.86, 2.3], [0.62, 4.3], [0.36, 6.1], [0.0, 7.5]]
const _POME := [[0.0, 0.05], [0.42, 0.0], [0.86, 0.36], [1.0, 0.85], [0.88, 1.32], [0.5, 1.6], [0.22, 1.66]]


# kind: "red", "green" or "gold". b: how it lies (upright on its base unless given).
static func apple(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, kind := "red", b := Basis(), n := 9) -> void:
	h.next()
	h.ball(at, r * 0.8)
	var xf := Transform3D(b, at - b.y * r * 0.84)
	var base: Color = {"red": Color(0.68, 0.06, 0.06), "green": Color(0.52, 0.7, 0.16), "gold": Color(0.95, 0.7, 0.2)}[kind]
	base = base.darkened(rng.randf_range(0.0, 0.14))
	var a0 := rng.randf() * TAU
	var ph := rng.randf() * TAU
	var much := rng.randf_range(0.45, 0.85)
	h.turn(xf, (GOLDEN if kind == "gold" else APPLE) + _sd(rng), _APPLE, r, n, func(v: float, a: float) -> Color:
		return Color(base, clampf(much * pow(maxf(cos(a - a0), 0.0), 1.5) * sin(clampf(v, 0.0, 1.0) * PI) + 0.12, 0.0, 1.0)),
		func(v: float, a: float) -> float: return 1.0 + 0.03 * cos(a * 5.0 + ph) * (1.0 - v) + 0.04 * cos(a - ph))
	if rng.randf() < 0.75:
		var top := xf * Vector3(0, r * 1.4, 0)
		var sd := (b.y + b.x * rng.randf_range(-0.4, 0.4)).normalized()
		h.rod(STEM + _sd(rng), top, top + sd * r * 0.55, r * 0.05, r * 0.075, Color(0.36, 0.25, 0.13))
		if rng.randf() < 0.45:
			h.leaf(GREENS + _sd(rng), top + sd * r * 0.3, sd * 0.35 + b.x, b.y, r * 1.15, r * 0.55, Color(0.27, 0.47, 0.15) if kind != "gold" else Color(0.5, 0.62, 0.2))


static func pear(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, n := 9) -> void:
	h.next()
	var b := pose(rng, 1.0)
	var xf := Transform3D(b, at - b.y * r * 0.85)
	h.ball(at, r * 0.82)
	var base := Color(0.78, 0.74, 0.24).darkened(rng.randf_range(0.0, 0.12))
	var a0 := rng.randf() * TAU
	var bend := rng.randf_range(-0.12, 0.12)
	var m := _PEAR.size() - 1
	h.sheet(xf, PEAR + _sd(rng), m, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var v := float(i) / m
		var k: float = float(_PEAR[i][0]) * r
		var y: float = float(_PEAR[i][1])
		return [Vector3(cos(a) * k + bend * y * y * 0.35 * r, y * r, sin(a) * k), Color(base, maxf(cos(a - a0), 0.0) * (1.0 - v * 0.7)), Vector2(float(j) / n, v)])
	var top := xf * Vector3(bend * 5.9 * 0.35 * r, 2.4 * r, 0)
	h.rod(STEM + _sd(rng), top, top + (b.y + b.z * rng.randf_range(-0.5, 0.5)).normalized() * r * 0.7, r * 0.05, r * 0.08, Color(0.33, 0.22, 0.11))


static func cabbage(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	h.next()
	h.ball(at, r * 0.82)
	var b := pose(rng, 0.35)
	var xf := Transform3D(b, at)
	var heart := Color(0.67, 0.8, 0.43).darkened(rng.randf_range(0.0, 0.1))
	# its heart: three leaves wrapped over one another at the top
	for i in 2:
		var a0 := PI * i + 0.4
		h.sheet(xf, CABBAGE + _sd(rng), 4, 5, func(p: int, q: int) -> Array:
			var v := p / 4.0
			var x := q / 2.5 - 1.0
			var th := lerpf(-0.2, 1.75, v)
			var a := a0 + x * (1.75 if v < 0.99 else 1.75)
			var k := r * (0.86 + 0.02 * i)
			return [Vector3(cos(a) * cos(th) * k, sin(th) * k * 0.96, sin(a) * cos(th) * k), heart.lightened(0.12 * v), Vector2(x, v)])
	# the wrapper leaves, darker, their edges ruffled and standing off
	var dark := Color(0.3, 0.52, 0.2).darkened(rng.randf_range(0.0, 0.14))
	for i in 4:
		var a0 := TAU * i / 4.0 + rng.randf_range(-0.25, 0.25)
		var ph := rng.randf() * TAU
		var hi := rng.randf_range(0.65, 1.0)
		var k0 := r * (0.93 + 0.035 * (i % 2))
		h.sheet(xf, CABBAGE + _sd(rng), 4, 6, func(p: int, q: int) -> Array:
			var v := p / 4.0
			var x := q / 3.0 - 1.0
			var th := lerpf(-1.0, hi, v * (1.0 - 0.2 * x * x))
			var a := a0 + x * lerpf(0.75, 1.0, sin(v * PI * 0.8))
			var e := maxf(v * v, x * x * 0.7)
			var k := k0 * (1.0 + 0.13 * e + 0.045 * e * sin(x * 7.0 + v * 5.0 + ph))
			return [Vector3(cos(a) * cos(th) * k, sin(th) * k, sin(a) * cos(th) * k), dark.lerp(heart, 0.25 * (1.0 - v)), Vector2(x, v)])


static func carrot(h: Heap, at: Vector3, dir: Vector3, r: float, rng: RandomNumberGenerator, n := 9) -> void:
	h.next()
	var y := dir.normalized()
	var x := y.cross(Vector3.UP).normalized()
	var b := Basis(x, y, x.cross(y)) * Basis(Vector3.UP, rng.randf() * TAU)
	var xf := Transform3D(b, at - y * r * 3.4)
	for e: Array in [[0.6, 0.85], [1.8, 0.8], [3.0, 0.7]]:
		h.ball(xf * Vector3(0, r * float(e[0]), 0), r * float(e[1]))
	var orange := Color(0.92, 0.42, 0.06).darkened(rng.randf_range(0.0, 0.12))
	var ph := rng.randf() * TAU
	var m := _CARROT.size() - 1
	h.sheet(xf, CARROT + _sd(rng), m, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var yy: float = _CARROT[i][1]
		var k: float = float(_CARROT[i][0]) * r * (1.0 + 0.05 * sin(a * 3.0 + ph + yy))
		return [Vector3(cos(a) * k + 0.02 * yy * yy * r * cos(ph), yy * r, sin(a) * k), orange, Vector2(float(j) / n, yy / 7.5)])
	# its tops, cut short
	var gr := Color(0.26, 0.47, 0.13)
	var root := xf * Vector3(0, r * 0.1, 0)
	for i in 3:
		var a := TAU * i / 3.0 + rng.randf_range(-0.3, 0.3)
		var out := (-y * 1.5 + (b.x * cos(a) + b.z * sin(a)) * 0.7 + Vector3.UP * 0.3).normalized()
		h.leaf(GREENS + _sd(rng), root + (b.x * cos(a) + b.z * sin(a)) * r * 0.25, out, Vector3.UP, r * rng.randf_range(3.2, 4.4), r * 1.1, gr.darkened(0.12 * i), 0.2)


static func onion(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, n := 9) -> void:
	h.next()
	h.ball(at, r * 0.82)
	var b := pose(rng, 0.8)
	var skin := Color(0.8, 0.5, 0.2).darkened(rng.randf_range(0.0, 0.15))
	if rng.randf() < 0.3:
		skin = Color(0.52, 0.13, 0.24)   # (a red one)
	var ph := rng.randf() * TAU
	h.turn(Transform3D(b, at - b.y * r * 0.85), ONION + _sd(rng), _ONION, r, n, func(_v: float, _a: float) -> Color: return skin,
		func(v: float, a: float) -> float: return 1.0 + 0.025 * sin(a * 4.0 + ph) + (0.25 * sin(a * 3.0 + ph) if v > 0.9 else 0.0))


static func beet(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, n := 10) -> void:
	h.next()
	h.ball(at, r * 0.8)
	var b := pose(rng, 0.9)
	var xf := Transform3D(b, at - b.y * r * 0.85)
	var deep := Color(0.36, 0.04, 0.13).darkened(rng.randf_range(0.0, 0.16))
	var ph := rng.randf() * TAU
	var m := _BEET.size() - 1
	h.sheet(xf, BEET + _sd(rng), m, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var y: float = _BEET[i][1]
		var k: float = float(_BEET[i][0]) * r * (1.0 + 0.04 * sin(a * 3.0 + ph))
		var o := minf(y, 0.0) * minf(y, 0.0) * 0.35 * r
		return [Vector3(cos(a) * k + o * cos(ph), y * r, sin(a) * k + o * sin(ph)), deep, Vector2(float(j) / n, float(i) / m)])
	for i in 4:   # (its stalks, cut to a finger's length)
		var a := TAU * i / 4.0 + ph
		var out := b.x * cos(a) + b.z * sin(a)
		var top := xf * Vector3(cos(a) * r * 0.16, r * 1.62, sin(a) * r * 0.16)
		h.rod(GREENS + _sd(rng), top, top + (b.y + out * 0.45).normalized() * r * rng.randf_range(0.7, 1.0), r * 0.1, r * 0.085, Color(0.5, 0.07, 0.17) if i % 2 == 0 else Color(0.42, 0.13, 0.15))


static func potato(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, rows := 5, n := 9) -> void:
	h.next()
	h.ball(at, r * 0.72)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, PI * 0.5 + rng.randf_range(-0.3, 0.3))
	var size := Vector3(rng.randf_range(0.85, 1.02), rng.randf_range(1.1, 1.4), rng.randf_range(0.72, 0.9)) * r
	var skin := Color(0.76, 0.6, 0.37).darkened(rng.randf_range(0.0, 0.15))
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	h.sheet(Transform3D(b, at), POTATO + _sd(rng), rows, n, func(i: int, j: int) -> Array:
		var th := PI * (float(i) / rows - 0.5)
		var a := TAU * (j % n) / n
		var k := cos(th) if i > 0 and i < rows else 0.0
		k *= 1.0 + 0.07 * sin(a * 2.0 + p1 + th * 1.7) + 0.05 * sin(a * 3.0 + p2 - th * 2.0)
		return [Vector3(cos(a) * k * size.x + 0.08 * r * sin(th * 2.0 + p1), sin(th) * size.y, sin(a) * k * size.z), skin, Vector2(float(j) / n, float(i) / rows)])


# ---------------------------------------------------------------- heaven's

static func pomegranate(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, split := false, n := 9) -> void:
	h.next()
	h.ball(at, r * 0.8)
	var skin := Color(0.74, 0.08, 0.13).darkened(rng.randf_range(0.0, 0.16))
	var a0 := rng.randf() * TAU
	var col := func(v: float, a: float) -> Color: return Color(skin, 0.7 * maxf(cos(a - a0), 0.0) * sin(v * PI * 0.8))
	var facet := func(_v: float, a: float) -> float: return 1.0 + 0.028 * cos(a * 5.0 + a0)
	if split:   # (a half lying cut side up)
		var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2))
		var xs := Transform3D(bs, at - bs.y * r * 0.42)
		h.turn(xs, POME + _sd(rng), _POME.slice(0, 4), r, n, col, facet)
		h.sheet(xs, ARILS + _sd(rng), 2, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var f := 1.0 - i / 2.0
			var k: float = f * r * float(facet.call(0.0, a))
			return [Vector3(cos(a) * k, r * (0.85 + 0.09 * (1.0 - f * f)), sin(a) * k), Color.WHITE, Vector2(cos(a), sin(a)) * f])
		return
	var b := pose(rng, 0.65)
	var xf := Transform3D(b, at - b.y * r * 0.8)
	h.turn(xf, POME + _sd(rng), _POME, r, n, func(v: float, a: float) -> Color: return col.call(v, a), facet, func(v: float, a: float) -> Vector2: return Vector2(a / TAU, v * 0.8))
	# its crown: six dry points
	h.sheet(xf, POME + _sd(rng), 1, 12, func(i: int, j: int) -> Array:
		var a := TAU * (j % 12) / 12.0
		var k := r * (0.2 if i == 0 else (0.36 if j % 2 == 0 else 0.27))
		return [Vector3(cos(a) * k, r * (1.6 if i == 0 else (2.02 if j % 2 == 0 else 1.8)), sin(a) * k), skin.lightened(0.1), Vector2(a / TAU, 0.9 + 0.1 * i)])


# A star fruit lying along a random way.
static func star_fruit(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	h.next()
	var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.15, 0.15), rng.randf_range(-1, 1)).normalized()
	var u := d.cross(Vector3.UP).normalized()
	var xf := Transform3D(Basis(u, d, u.cross(d)) * Basis(Vector3.UP, rng.randf() * TAU), at)
	var L := r * 2.8
	h.ball(at, r * 0.45)
	var sta := [[-0.5, 0.06], [-0.4, 0.55], [-0.12, 0.98], [0.2, 0.94], [0.42, 0.52], [0.5, 0.06]]
	var flesh := Color(1.0, 0.86, 0.3).darkened(rng.randf_range(0.0, 0.1))
	h.sheet(xf, STAR + _sd(rng), sta.size() - 1, 10, func(i: int, j: int) -> Array:
		var a := PI * (j % 10) / 5.0
		var ridge := j % 2 == 0
		var k: float = r * float(sta[i][1]) * (1.0 if ridge else 0.46)
		return [Vector3(cos(a) * k, float(sta[i][0]) * L, sin(a) * k), flesh, Vector2(float(i) / (sta.size() - 1), 1.0 if ridge else 0.0)])


static func star_slice(h: Heap, c: Vector3, r: float, b: Basis, rng: RandomNumberGenerator) -> void:
	h.next()
	var th := r * 0.22
	var flesh := Color(1.0, 0.84, 0.3)
	var xf := Transform3D(b, c)
	var pt := func(j: int, y: float) -> Vector3:
		var a := PI * (j % 10) / 5.0
		return Vector3(cos(a), 0, sin(a)) * r * (1.0 if j % 2 == 0 else 0.46) + Vector3(0, y, 0)
	h.sheet(xf, STARCUT + _sd(rng), 1, 10, func(i: int, j: int) -> Array:
		var p: Vector3 = pt.call(j, th * 0.5) if i == 0 else Vector3(0, th * 0.5, 0)
		return [p, flesh, Vector2(p.x, p.z) / r])
	h.sheet(xf, STAR + _sd(rng), 1, 10, func(i: int, j: int) -> Array:
		return [pt.call(j, th * (i - 0.5)), flesh, Vector2(0.5, 1.0 if j % 2 == 0 else 0.0)])


# A bunch of pearls from `top` along axis: rows [[how many, how far along, how far out], ...] in pearls.
static func pearls(h: Heap, top: Vector3, axis: Vector3, pr: float, rows: Array, L: float, rng: RandomNumberGenerator, n := 9, m := 4) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := axis.cross(u).normalized()
	h.next()
	h.rod(STEM + _sd(rng), top - axis * pr * 1.4, top + axis * L * 0.6, pr * 0.17, pr * 0.1, Color(0.56, 0.5, 0.24))
	h.leaf(GREENS + _sd(rng), top - axis * pr * 0.6, u * 0.8 + w * 0.5 + axis * 0.5, -axis if axis.y < -0.5 else Vector3.UP, pr * 3.0, pr * 2.2, Color(0.42, 0.6, 0.2), 0.35)
	for row: Array in rows:
		var off := rng.randf() * TAU
		for i in int(row[0]):
			h.next()
			var a := off + TAU * i / float(row[0])
			var c: Vector3 = top + axis * L * float(row[1]) + (u * cos(a) + w * sin(a)) * pr * float(row[2])
			var rr := pr * rng.randf_range(0.9, 1.1)
			h.ball(c, rr * 0.9)
			var tint := Color(0.98, 0.9, 0.9) if rng.randf() < 0.5 else Color(0.9, 0.93, 0.98)
			h.sheet(Transform3D(Basis(u, -axis, u.cross(-axis)), c), PEARL + _sd(rng), m, n, func(p: int, q: int) -> Array:
				var th := PI * (float(p) / m - 0.5)
				var an := TAU * (q % n) / n
				var k := cos(th) if p > 0 and p < m else 0.0
				return [Vector3(cos(an) * k, sin(th), sin(an) * k) * rr, tint, Vector2(float(q) / n, float(p) / m)])


# A round loaf of manna standing on y = 0 of xf.
static func manna(h: Heap, xf: Transform3D, r: float, rng: RandomNumberGenerator, n := 12) -> void:
	h.next()
	h.ball(xf * Vector3(0, r * 0.35, 0), r * 0.5)
	var crust := Color(0.96, 0.84, 0.6).darkened(rng.randf_range(0.0, 0.08))
	var prof := [[0.8, 0.0], [0.97, 0.1], [1.0, 0.27], [0.9, 0.52], [0.66, 0.74], [0.34, 0.87], [0.0, 0.92]]
	var ph := rng.randf() * TAU
	h.turn(xf * Transform3D(Basis(Vector3.UP, ph), Vector3.ZERO), MANNA + _sd(rng), prof, r, n, func(_v: float, _a: float) -> Color: return crust,
		func(_v: float, a: float) -> float: return 1.0 + 0.025 * sin(a * 3.0 + ph) + 0.02 * sin(a * 5.0),
		func(v: float, a: float) -> Vector2: return Vector2(cos(a), sin(a)) * [1.08, 1.0, 0.95, 0.84, 0.62, 0.32, 0.0][int(round(v * 6.0))])


# Cloud-bread: a cluster of soft puffs baked together.
static func cloud_bread(h: Heap, at: Vector3, r: float, rng: RandomNumberGenerator, n := 9) -> void:
	var yaw := rng.randf() * TAU
	var d := Vector3(cos(yaw), 0, sin(yaw))
	var s := Vector3(-d.z, 0, d.x)
	var tint := Color(1.0, 0.99, 0.96)
	for e: Array in [[-0.52, 0.08, 0.6], [0.12, 0.16, 0.68], [0.5, -0.3, 0.54]]:
		h.next()
		var rr: float = r * float(e[2])
		var c: Vector3 = at + d * r * float(e[0]) + s * r * float(e[1]) + Vector3.UP * (rr * 0.12 - r * 0.18)
		h.ball(c, rr * 0.9)
		var ph := rng.randf() * TAU
		h.sheet(Transform3D(Basis(Vector3.UP, ph), c), CLOUD + _sd(rng), 4, n, func(i: int, j: int) -> Array:
			var th := lerpf(-0.75, PI * 0.5, i / 4.0)
			var a := TAU * (j % n) / n
			var k := (cos(th) if i < 4 else 0.0) * (1.0 + 0.05 * sin(a * 3.0 + ph) + 0.04 * sin(a * 2.0 - th * 3.0))
			return [Vector3(cos(a) * k, sin(th) * 0.84, sin(a) * k) * rr, Color(tint, [0.95, 0.4, 0.12, 0.25, 0.45][i]), Vector2(float(j) / n, i / 4.0)])


# A slab of honeycomb, cut by hand: T's x across it, y up it, z out of its face; w x hg, th thick.
static func comb(h: Heap, T: Transform3D, w: float, hg: float, th: float, rng: RandomNumberGenerator) -> void:
	h.next()
	var wax := Color(1.0, 0.86, 0.5)
	var rim := []
	for e: Vector2 in [Vector2(-1, -1), Vector2(-0.4, -1), Vector2(0.3, -1), Vector2(1, -1), Vector2(1, -0.1), Vector2(1, 1), Vector2(0.45, 1), Vector2(-0.2, 1), Vector2(-1, 1), Vector2(-1, 0.2)]:
		rim.append(Vector2(e.x * w * 0.5, e.y * hg * 0.5) * Vector2(rng.randf_range(0.93, 1.0), rng.randf_range(0.93, 1.0)))
	var n := rim.size()
	var su := rng.randf()
	for side: float in [1.0, -1.0]:
		h.sheet(T, COMB + _sd(rng), 1, n, func(i: int, j: int) -> Array:
			var p: Vector2 = rim[j % n] * 0.985 if i == 0 else Vector2.ZERO
			return [Vector3(p.x, p.y, side * th * 0.5), wax, p + Vector2(su, su)], side < 0.0)
	var run := [0.0]
	for j in n:
		run.append(float(run[j]) + (rim[(j + 1) % n] as Vector2).distance_to(rim[j]))
	h.sheet(T, COMB + _sd(rng), 1, n, func(i: int, j: int) -> Array:
		var p: Vector2 = rim[j % n]
		return [Vector3(p.x, p.y, (i - 0.5) * th), wax.darkened(0.08), Vector2(run[j], i * th)], false)


# ---------------------------------------------------------------- a bin

# A bin's board: refined_models.gd's _board (the same place, normals, UVs and colors) with one facet on each long edge
# instead of three (28 triangles, not 60): 6 mm wide, it shades just as round, and the bins' boards paid more triangles
# than what lies in them.
static func board(st: SurfaceTool, xf: Transform3D, len: float, wide: float, thick: float, tint: Color, seed: float) -> void:
	var r := minf(0.008, thick * 0.3)
	var prof := []   # [z, y, normal z, normal y], round the section
	for corner in 4:
		var cz: float = (wide * 0.5 - r) * ([1.0, -1.0, -1.0, 1.0][corner] as float)
		var cy: float = (thick * 0.5 - r) * ([1.0, 1.0, -1.0, -1.0][corner] as float)
		for a: float in [PI * 0.5 * corner, PI * 0.5 * (corner + 1)]:
			prof.append([cz + cos(a) * r, cy + sin(a) * r, cos(a), sin(a)])
	var run := 0.0
	for i in prof.size():
		var a: Array = prof[i]
		var b: Array = prof[(i + 1) % prof.size()]
		var step := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).length()
		for v: Array in [[-0.5, a, run], [0.5, b, run + step], [0.5, a, run], [0.5, b, run + step], [-0.5, a, run], [-0.5, b, run + step]]:
			var pp: Array = v[1]
			st.set_normal(xf.basis * Vector3(0, pp[3], pp[2]))
			st.set_color(Color(tint, 1.0))
			st.set_uv(Vector2((float(v[0]) + 0.5) * len, float(v[2])))
			st.set_uv2(Vector2(seed, 0.0))
			st.add_vertex(xf * Vector3(float(v[0]) * len, pp[1], pp[0]))
		run += step
	for e: float in [-1.0, 1.0]:
		for i in range(1, prof.size() - 1):
			for pp: Array in ([prof[0], prof[i], prof[i + 1]] if e > 0.0 else [prof[0], prof[i + 1], prof[i]]):
				st.set_normal((xf.basis * Vector3(e, 0, 0)).normalized())
				st.set_color(Color(tint, 0.0))
				st.set_uv(Vector2(pp[0], pp[1]))
				st.set_uv2(Vector2(seed + e * 0.37, 0.0))
				st.add_vertex(xf * Vector3(e * len * 0.5, pp[1], pp[0]))


# The bed the produce lies on, filling the bin: top(u, v) its height over the floor at u, v (-1..1); its sides and its
# underside too, as the slats show them.
static func bed(st: SurfaceTool, map: Transform3D, floor_mid: Vector3, b: Basis, inner: Vector2, top: Callable, shade: Color, r: float, N := 4) -> void:
	var col := Color(shade, r)
	var at := func(u: float, v: float, y: float) -> Array:
		var p := floor_mid + b * Vector3(u * inner.x * 0.5, float(top.call(u, v)) if y < 0.0 else y, v * inner.y * 0.5)
		return [map * p, col, Vector2(u, v)]
	FK.sheet(st, N, N, func(i: int, j: int) -> Array: return at.call(i * 2.0 / N - 1.0, j * 2.0 / N - 1.0, -1.0), false, BED + 0.1)
	for side: Array in [[Vector2(-1, -1), Vector2(1, -1), Vector3.FORWARD], [Vector2(1, -1), Vector2(1, 1), Vector3.RIGHT], [Vector2(1, 1), Vector2(-1, 1), Vector3.BACK], [Vector2(-1, 1), Vector2(-1, -1), Vector3.LEFT]]:
		var s0: Vector2 = side[0]
		var s1: Vector2 = side[1]
		FK.grp(st, BED + 0.1)
		for i in N:
			var e0 := s0.lerp(s1, float(i) / N)
			var e1 := s0.lerp(s1, float(i + 1) / N)
			FK.quad(st, at.call(e0.x, e0.y, -1.0), at.call(e1.x, e1.y, -1.0), at.call(e1.x, e1.y, 0.003), at.call(e0.x, e0.y, 0.003), b * (side[2] as Vector3))
	FK.grp(st, BED + 0.1)
	FK.quad(st, at.call(-1, -1, 0.003), at.call(1, -1, 0.003), at.call(1, 1, 0.003), at.call(-1, 1, 0.003), b * Vector3.DOWN)


# A Heap over that bed: what is under it is not drawn.
static func over_bed(floor_mid: Vector3, b: Basis, inner: Vector2, top: Callable) -> Heap:
	var h := Heap.new()
	var inv := b.inverse()
	h.under = func(p: Vector3) -> bool:
		var q := inv * (p - floor_mid)
		var u := q.x / (inner.x * 0.5)
		var v := q.z / (inner.y * 0.5)
		return absf(u) < 1.0 and absf(v) < 1.0 and q.y < float(top.call(u, v)) - 0.001
	return h
