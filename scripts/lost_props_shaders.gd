# The one material of the lost things (lost_props.gd; the shapes are in lost_props_shapes.gd): a whole prop is one mesh and one draw, and the
# big umbrella that hangs in the hall wears it too (bucket "lp_thing"). What a face is made of sits in its vertex alpha (ink()), its color
# as seen in the rest. UV is in meters unless KIND says otherwise.
# No textures: cloth, knitting, zips, stickers and the glass of the marbles are drawn here, so they stay sharp from a hand's breadth away.
extends RefCounted

const W = preload("res://scripts/winter_shaders.gd")   # (its noise)

const KIND := {
	"wood": 0,       # u along the grain, v across it, u over 50 a sawn end; UV2.x 1, 2 or 3: a wall or the lid of the marble box with its painted band, 1 with its corners' fingers too, 3 of two boards; UV2.y its own seed
	"canopy": 1,     # umbrella cloth: UV across its panel and along it from the crown, both as parts of a rib's length; u + 10 for each pattern, v + 10 inside; UV2.y the rib's length
	"metal": 2,      # UV2.y how tarnished
	"plastic": 3,    # UV2.y how glossy
	"hide": 4,       # a suitcase's shell: UV from its face's middle; UV2.x which stickers (0 none), UV2.y how near an edge
	"leather": 5,    # u along, v across; UV2.x half its width (stitched along both sides; 0 plain), UV2.y how worn
	"web": 6,        # woven strap: u along, v across, UV2.x half its width
	"canvas": 7,     # UV2.y how rubbed
	"zip": 8,        # u along, v across
	"knit": 9,       # u stitches round, v rows; UV2.x the pattern (KNIT below), UV2.y how many stitches of the first row are drawn as one here
	"marble": 10,    # glass, worked out from the way it faces: only for whole balls; UV2.x its own seed, UV2.y which sort
	"cane": 11,      # polished wood: v along the grain
	"felt": 12,      # UV2.x 1: a woolly ball
	"mend": 13,      # a patch sewn on by hand: UV from its middle, UV2 half its size
	"yarn": 14,
	"cord": 15,      # u once round, v along; UV2.x its radius
}
const KNIT := {"plain": 0, "stripes": 1, "argyle": 2, "dots": 3, "rib": 4}


# A color carrying its substance.
static func ink(kind: String, c := Color.WHITE) -> Color:
	return Color(c.r, c.g, c.b, (KIND[kind] + 0.5) / 32.0)


const CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 lp;
varying vec3 ln;
varying flat vec3 eye;                                    // the camera, in the prop's own space
NOISE
const vec3 WHITE = vec3(0.965, 0.945, 0.895);
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }   // (is a pattern of f to the meter still wider than a dot?)
float ins(float d, float px) { return 1.0 - smoothstep(-px, px, d); }
vec2 spin(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
// a stripe `duty` wide in the middle of every p; its average once it is too fine to see
float every(float x, float p, float duty, float px) {
	float t = abs(fract(x / p) - 0.5) * p;
	return mix(ins(t - p * duty * 0.5, px * 0.7), duty, smoothstep(0.35, 1.1, px / p));
}
float line(float x, float at, float hw, float px) { return ins(abs(x - at) - hw, px * 0.7); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float box(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float tri(vec2 p, float w, float h) { return max((abs(p.x) - w * (1.0 - p.y / h)) * 0.8, -p.y); }   // (its foot on y 0)
float cloud(vec2 p) { return min(min(length(p + vec2(0.52, 0.02)) - 0.34, length(p - vec2(0.02, 0.2)) - 0.46), min(length(p - vec2(0.56, 0.0)) - 0.32, box(p + vec2(0.0, 0.16), vec2(0.72, 0.2), 0.18))); }

float grain(vec2 q, float s) {
	float a = fract(q.y * 46.0 + n3(vec3(q.x * 2.4, q.y * 6.0, s)) * 6.5 + n3(vec3(q.x * 9.0, q.y * 30.0, s + 4.0)) * 0.35);
	float ring = smoothstep(0.25, 0.9, a) * (1.0 - smoothstep(0.93, 1.0, a));
	return 0.24 + 0.46 * ring + 0.34 * n3(vec3(q.x * 15.0, q.y * 330.0, s + 9.0));
}

// what shiny things have to show: a bright sky above, tall windows round about, a warm floor
vec3 room(vec3 r, float b) {
	vec3 c = mix(vec3(0.34, 0.27, 0.2), vec3(0.8, 0.86, 0.92), smoothstep(-0.25 - b, 0.7 + b, r.y));
	float az = atan(r.z, r.x) * 1.2732;                    // (eight windows round)
	float win = smoothstep(0.3 + b, 0.24 - b, abs(fract(az) - 0.5)) * smoothstep(0.0, 0.1 + b, r.y) * smoothstep(0.72 + b, 0.6 - b, r.y);
	return mix(c, vec3(1.0, 0.985, 0.94), win * (1.0 - b * 1.4));
}

// ---- the umbrellas' cloth: q across the panel and out from the crown (a rib is 1 long), v the same measured to its scalloped hem
vec3 canopy(vec3 col, int k, vec2 q, float v, float px) {
	if (k == 0) {                                          // a cream border between two lines
		col = mix(col, WHITE, line(v, 0.845, 0.034, px));
		col = mix(col, WHITE, line(v, 0.782, 0.0055, px));
		col = mix(col, WHITE, line(v, 0.908, 0.0055, px));
	} else if (k == 1) {                                   // dots
		vec2 g = vec2(0.092, 0.08);
		float row = floor(q.y / g.y);
		vec2 f = vec2(fract(q.x / g.x + 0.5 * mod(row, 2.0)) - 0.5, fract(q.y / g.y) - 0.5) * g;
		col = mix(col, WHITE, ins(length(f) - 0.0205, px) * step(0.12, q.y));
	} else if (k == 2) {                                   // two blues, panel by panel; a white cord
		col = mix(col, WHITE, line(v, 0.945, 0.008, px));
	} else if (k == 3) {                                   // a big country check
		float a = every(q.x + 0.055, 0.11, 0.42, px);
		float b = every(q.y, 0.11, 0.42, px);
		col *= 1.0 - 0.27 * a - 0.27 * b;
		col = mix(col, vec3(0.95, 0.8, 0.35), max(every(q.x, 0.11, 0.05, px), every(q.y + 0.055, 0.11, 0.05, px)) * 0.85);
	} else {                                               // small clouds
		vec2 g = vec2(0.19, 0.155);
		float row = floor(q.y / g.y);
		vec2 f = vec2(fract(q.x / g.x + 0.5 * mod(row, 2.0)) - 0.5, fract(q.y / g.y) - 0.5) * g;
		col = mix(col, vec3(1.0, 0.97, 0.96), ins(cloud(f / vec2(0.05, -0.05)) * 0.05, px) * step(0.12, q.y));
	}
	return col;
}

// ---- the suitcases' stickers: pictures of places, about 1 out from the middle; how much of one is here in a
vec4 sticker(int w, vec2 p, float px) {
	vec3 c;
	float d;
	if (w == 0) {                                          // snowy mountains
		d = length(p) - 1.0;
		c = mix(vec3(0.98, 0.9, 0.72), vec3(0.3, 0.62, 0.86), smoothstep(-0.35, 0.8, p.y));
		c = mix(c, vec3(1.0, 0.82, 0.32), ins(length(p - vec2(0.42, 0.42)) - 0.17, px));
		float m = min(tri(p - vec2(-0.2, -0.45), 0.78, 1.12), tri(p - vec2(0.46, -0.45), 0.56, 0.72));
		c = mix(c, vec3(0.22, 0.28, 0.46), ins(m, px));
		float z = 0.055 * abs(fract(p.x * 3.6) - 0.5) * 2.0;
		c = mix(c, WHITE, ins(max(m, min(max(0.3 - p.y + z, p.x - 0.14), max(0.03 - p.y + z, 0.14 - p.x))), px));
		c = mix(c, vec3(0.16, 0.4, 0.28), ins(p.y + 0.42 + 0.07 * sin(p.x * 5.0), px));
		c = mix(c, vec3(0.11, 0.28, 0.21), ins(p.y + 0.66 - 0.05 * sin(p.x * 7.0 + 1.0), px));
		c = mix(c, vec3(0.8, 0.22, 0.16), ins(0.86 - length(p), px));
		c = mix(c, WHITE, ins(0.95 - length(p), px));
	} else if (w == 1) {                                   // a sail at sunset, its edge cut like a stamp's
		vec2 h = vec2(1.12, 0.82);
		vec2 a = abs(p);
		d = box(p, h, 0.02);
		vec2 t = (fract(p / 0.187 + 0.5) - 0.5) * 0.187;
		d = max(d, 0.055 - min(length(vec2(t.x, a.y - h.y)), length(vec2(a.x - h.x, t.y))));
		c = WHITE;
		float inn = box(p, h - 0.15, 0.02);
		vec3 s = mix(vec3(1.0, 0.77, 0.4), vec3(0.88, 0.36, 0.36), smoothstep(-0.3, 0.65, p.y));
		s = mix(s, vec3(1.0, 0.93, 0.66), ins(length(p - vec2(0.42, -0.12)) - 0.2, px));
		s = mix(s, vec3(0.07, 0.36, 0.46), ins(p.y + 0.24, px));
		s = mix(s, vec3(0.5, 0.78, 0.76), ins(abs(p.y + 0.4 + 0.022 * sin(p.x * 17.0)) - 0.014, px) + ins(abs(p.y + 0.54 + 0.022 * sin(p.x * 17.0 + 2.0)) - 0.014, px));
		vec2 b = p + vec2(0.24, 0.0);
		s = mix(s, vec3(0.32, 0.15, 0.1), ins(max(abs(b.x) - 0.42 - 0.6 * (b.y + 0.24), max(b.y + 0.16, -0.33 - b.y)), px));
		s = mix(s, WHITE, ins(max(max(-b.x + 0.02, b.y - 0.5 + 1.28 * b.x), -0.12 - b.y), px));
		s = mix(s, vec3(0.93, 0.86, 0.74), ins(max(max(b.x + 0.04, b.y - 0.34 - 1.15 * b.x), -0.12 - b.y), px));
		c = mix(c, s, ins(inn, px));
	} else if (w == 2) {                                   // a balloon over the hills
		vec2 e = p / vec2(0.8, 1.0);
		d = (length(e) - 1.0) * 0.8;
		c = mix(vec3(0.86, 0.95, 0.96), vec3(0.42, 0.76, 0.84), smoothstep(-0.5, 0.9, p.y));
		c = mix(c, WHITE, ins(cloud((p - vec2(0.42, 0.42)) / 0.2) * 0.2, px) + ins(cloud((p - vec2(-0.5, 0.02)) / 0.16) * 0.16, px));
		c = mix(c, vec3(0.42, 0.62, 0.3), ins(p.y + 0.5 + 0.09 * sin(p.x * 4.0), px));
		c = mix(c, vec3(0.27, 0.47, 0.24), ins(p.y + 0.68 - 0.07 * sin(p.x * 5.0 + 0.6), px));
		vec2 b = p - vec2(-0.06, 0.24);
		float bd = min(length(b) - 0.42, max(abs(b.x) - 0.36 - 0.62 * (b.y + 0.26), max(b.y + 0.2, -0.56 - b.y)));
		float ga = b.x / sqrt(max(0.19 - min(b.y * b.y, 0.12), 0.02));
		vec3 g = mix(vec3(0.86, 0.24, 0.16), vec3(1.0, 0.8, 0.34), step(0.0, sin(asin(clamp(ga, -1.0, 1.0)) * 5.0 + 0.6)));
		c = mix(c, g, ins(bd, px));
		c = mix(c, vec3(0.36, 0.2, 0.1), ins(box(b + vec2(0.0, 0.75), vec2(0.1, 0.075), 0.02), px));
		c = mix(c, vec3(0.36, 0.2, 0.1), ins(abs(abs(b.x) - 0.075) - 0.01, px) * step(-0.7, b.y) * step(b.y, -0.55));
		c = mix(c, WHITE, ins(-0.075 - d, px));
	} else if (w == 3) {                                   // a lighthouse by night, a pennant
		d = max(abs(p.y) - 0.62 + 0.36 * (p.x + 1.15) * 0.5, abs(p.x + 0.05) - 1.1);
		c = mix(vec3(0.16, 0.24, 0.48), vec3(0.07, 0.1, 0.26), smoothstep(-0.3, 0.5, p.y));
		vec2 l = p + vec2(0.62, 0.0);
		c = mix(c, vec3(1.0, 0.88, 0.45), ins(abs(l.y - 0.2 + l.x * 0.12) - 0.05 - 0.11 * l.x, px) * step(0.0, l.x) * 0.9);
		c = mix(c, vec3(0.05, 0.3, 0.38), ins(p.y + 0.3 + 0.02 * sin(p.x * 13.0), px));
		float tw = max(abs(l.x) - 0.13 + 0.09 * (l.y + 0.35), max(l.y - 0.13, -0.35 - l.y));
		c = mix(c, mix(WHITE, vec3(0.84, 0.16, 0.13), step(0.5, fract(l.y * 6.0 + 0.2))), ins(tw, px));
		c = mix(c, vec3(1.0, 0.95, 0.7), ins(box(l - vec2(0.0, 0.2), vec2(0.07, 0.07), 0.01), px));
		c = mix(c, vec3(0.84, 0.16, 0.13), ins(tri(l - vec2(0.0, 0.27), 0.11, 0.12), px));
		c = mix(c, vec3(1.0, 0.72, 0.24), ins(-0.07 - d, px));
	} else if (w == 4) {                                   // a whale
		vec2 e = p / vec2(1.05, 0.78);
		d = (length(e) - 1.0) * 0.78;
		c = mix(vec3(0.98, 0.78, 0.62), vec3(0.99, 0.93, 0.8), smoothstep(-0.2, 0.6, p.y));
		c = mix(c, vec3(0.2, 0.6, 0.66), ins(p.y + 0.28 + 0.035 * sin(p.x * 9.0), px));
		vec2 q = p + vec2(0.1, 0.12);
		float bo = max(length(q * vec2(0.8, 1.15)) - 0.42, -0.3 - q.y);
		float tail = max(length(q - vec2(0.55, 0.12)) - 0.3, 0.27 - length(q - vec2(0.42, 0.34)));
		tail = min(tail, length((q - vec2(0.74, 0.38)) * vec2(0.7, 1.4)) - 0.13);
		c = mix(c, vec3(0.2, 0.3, 0.5), ins(min(bo, tail), px));
		c = mix(c, vec3(0.82, 0.88, 0.92), ins(max(bo + 0.03, q.y + 0.14 + 0.1 * q.x), px));
		c = mix(c, WHITE, ins(length(q - vec2(-0.32, 0.02)) - 0.035, px));
		c = mix(c, vec3(0.32, 0.68, 0.76), ins(min(abs(length(q - vec2(-0.27, 0.46)) - 0.12), abs(length(q - vec2(-0.03, 0.46)) - 0.12)) - 0.024, px) * step(0.44, q.y));
		c = mix(c, vec3(0.2, 0.6, 0.66), ins(p.y + 0.4 + 0.035 * sin(p.x * 9.0 + 2.0), px));
		c = mix(c, vec3(0.93, 0.42, 0.28), ins(-0.08 - d, px));
		c = mix(c, WHITE, ins(-0.03 - d, px));
	} else {                                               // a rainbow coming out of a cloud, cut out along its shape
		vec2 q = p + vec2(0.05, 0.38);
		float r = length(q - vec2(0.1, 0.0));
		float bow = max(abs(r - 0.78) - 0.27, -q.y);
		float cl = min(cloud((q + vec2(0.42, 0.08)) / 0.62) * 0.62, cloud((q - vec2(0.72, -0.1)) / 0.44) * 0.44);
		d = min(bow, cl) - 0.075;
		float t = (r - 0.51) / 0.108;
		c = t > 4.0 ? vec3(0.87, 0.2, 0.18) : t > 3.0 ? vec3(0.97, 0.56, 0.16) : t > 2.0 ? vec3(1.0, 0.84, 0.3) : t > 1.0 ? vec3(0.3, 0.68, 0.42) : vec3(0.26, 0.45, 0.76);
		c = mix(WHITE, c, ins(bow, px));
		c = mix(c, mix(vec3(0.72, 0.84, 0.92), vec3(1.0), smoothstep(-0.35, 0.1, q.y)), ins(cl, px));
	}
	return vec4(c, ins(d, px));
}

// where they were stuck: place, how much askew, how big; which. Six a side of the shell at most (which < 0: none)
const vec4 STUCK[24] = vec4[24](
	vec4(-0.062, 0.062, 0.14, 0.074), vec4(0.082, -0.066, -0.24, 0.076), vec4(0.277, 0.05, 0.22, 0.046), vec4(-0.278, -0.055, -0.14, 0.06),
	vec4(-0.072, 0.045, -0.2, 0.084), vec4(0.085, -0.085, 0.16, 0.072), vec4(0.0), vec4(0.0),
	vec4(-0.2, 0.05, -0.16, 0.088), vec4(-0.055, -0.078, 0.2, 0.082), vec4(0.122, 0.05, -0.1, 0.086), vec4(0.235, -0.105, 0.3, 0.07),
	vec4(0.15, 0.03, 0.22, 0.09), vec4(-0.18, -0.08, -0.12, 0.08), vec4(0.0), vec4(0.0),
	vec4(-0.235, 0.035, 0.2, 0.08), vec4(0.236, -0.062, -0.18, 0.084), vec4(0.232, 0.092, 0.12, 0.06), vec4(-0.22, -0.115, -0.1, 0.062),
	vec4(-0.24, 0.03, -0.22, 0.086), vec4(0.24, -0.03, 0.14, 0.078), vec4(0.0), vec4(0.0));
const int WHICH[24] = int[24](1, 0, 5, 2, 4, 3, -1, -1, 0, 5, 1, 4, 2, 3, -1, -1, 2, 4, 3, 1, 0, 5, -1, -1);

// ---- knitting: the color of the stitch round p (stitches, rows)
vec3 pattern(vec3 col, int k, vec2 p, float px) {
	if (k == 1) {                                          // stripes of three wools
		float t = mod(p.y, 14.0);
		vec3 c = mix(vec3(0.95, 0.9, 0.78), vec3(0.13, 0.42, 0.44), ins(abs(t - 3.5) - 3.0, px));
		return mix(c, vec3(0.93, 0.58, 0.14), ins(abs(t - 10.5) - 1.0, px));
	}
	if (k == 2) {                                          // lozenges, a thin line crossing them
		vec2 q = vec2(p.x / 20.0, p.y / 24.0);
		vec2 f = abs(fract(q) - 0.5);
		float d = (f.x + f.y - 0.5) * 14.0;
		vec3 c = mix(col, vec3(0.66, 0.2, 0.24), ins(d, px) * step(0.5, fract(floor(q.y) * 0.5 + 0.25)));
		c = mix(c, vec3(0.84, 0.78, 0.68), ins(d, px) * step(0.5, fract(floor(q.y) * 0.5 + 0.75)));
		vec2 g = abs(fract(q + vec2(0.5, 0.0)) - 0.5);
		return mix(c, vec3(0.95, 0.8, 0.42), ins(abs(g.x + g.y - 0.5) * 14.0 - 0.5, px));
	}
	if (k == 3) {                                          // dots
		vec2 g = vec2(10.0, 11.0);
		float row = floor(p.y / g.y);
		vec2 f = (vec2(fract(p.x / g.x + 0.5 * mod(row, 2.0)), fract(p.y / g.y)) - 0.5) * g;
		vec3 c = mix(col, vec3(0.97, 0.94, 0.88), ins(length(f) - 2.6, px));
		vec2 h = vec2(abs(mod(p.x - 112.0 + 70.0, 140.0) - 70.0), abs(p.y - 33.0));   // (its heel: a wedge in the color of its toes, a pale row round it)
		float d = max(h.x * 0.45 + h.y - 14.0, h.x - 25.0);
		c = mix(c, vec3(0.97, 0.94, 0.88), ins(d - 1.6, px));
		return mix(c, vec3(0.93, 0.42, 0.34), ins(d, px));
	}
	return col;
}

// ---- a marble: p on it and rd the way one looks, both in its own space (radius 1)
vec4 glass(vec3 p, vec3 rd, vec3 col, float seed, int sort) {
	float a = seed * 6.28318; float b = seed * 41.0;
	mat3 m = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	p = m * p; rd = m * rd;
	vec3 t = refract(rd, p, 0.66);
	float len = max(-2.0 * dot(t, p), 0.0);
	vec3 far = p + t * len;
	vec3 clear = mix(vec3(0.8, 0.93, 0.9), col, sort == 2 ? 0.88 : 0.16);
	if (sort == 1) {                                       // milk glass with bands of color wound round it
		float s = atan(p.y, p.x) / 6.28318 * 2.0 + p.z * 0.9 + 0.35 * n3(p * 2.6 + seed * 30.0);
		float w = smoothstep(0.2, 0.3, abs(fract(s) - 0.5));
		vec3 c = mix(col, vec3(0.97, 0.95, 0.9), w);
		return vec4(mix(c, col * 0.55, smoothstep(0.2, 0.0, abs(abs(fract(s) - 0.5) - 0.24) * 4.0) * 0.7), 1.0);
	}
	// what is seen through it, upside down and small
	vec3 up = transpose(m) * far;
	vec3 c = clear * mix(0.62, 1.12, smoothstep(-0.7, 0.7, up.y));
	c += clear * 0.55 * pow(clamp(0.15 - (transpose(m) * p).y, 0.0, 1.0), 1.6);   // (the light it gathers at its foot)
	if (sort == 2) {
		float bub = smoothstep(0.62, 0.7, n3(far * 6.0 + seed * 50.0)) * 0.25;
		return vec4(c * (0.75 + bub + 0.45 * pow(clamp(len * 0.5, 0.0, 1.0), 2.0)), 0.35);
	}
	// the cat's eye: three blades of color, twisted, met one after the other along the way through
	float left = 1.0;
	vec3 sum = vec3(0.0);
	float blades = sort == 3 ? 4.0 : 3.0;
	for (int i = 0; i < 14; i++) {
		vec3 x = p + t * len * (float(i) + 0.5) / 14.0;
		float r = length(x.xy);
		float an = atan(x.y, x.x) / 6.28318 * blades + x.z * (sort == 3 ? 1.5 : 0.55);
		float off = abs(fract(an) - 0.5) * 6.28318 / blades * r;          // (how far from the nearest blade)
		float tip = 0.66 * sqrt(max(1.0 - x.z * x.z * 1.35, 0.0));
		float here = smoothstep(0.13, 0.05, off) * smoothstep(tip, tip - 0.1, r);
		vec3 k = mix(col, sort == 3 ? vec3(0.98, 0.95, 0.88) : col.gbr * 0.5 + col * 0.5, step(1.0, mod(floor(an), 2.0)));
		k *= 0.72 + 0.5 * smoothstep(-0.5, 0.6, (transpose(m) * x).y);
		sum += left * here * 0.62 * k;
		left *= 1.0 - here * 0.62;
	}
	return vec4(sum + left * c, 1.0 - left);
}

void fragment() {
	int kind = int(COLOR.a * 32.0);
	vec3 col = COLOR.rgb;
	vec2 q = UV;
	vec3 e1 = dFdx(VERTEX); vec3 e2 = dFdy(VERTEX);
	vec2 qx = dFdx(UV); vec2 qy = dFdy(UV);
	float w = length(fwidth(lp)) + 1e-6;
	float pq = max(length(qx), length(qy)) + 1e-6;
	vec3 N = NORMAL;
	float ndv = clamp(dot(N, VIEW), 0.0, 1.0);
	mat3 inv = mat3(INV_VIEW_MATRIX);
	vec3 rv = inv * reflect(-VIEW, N);
	float rim = pow(1.0 - ndv, 4.0);
	vec2 g = vec2(0.0);                                    // how a height drawn over q slopes
	vec3 g3 = vec3(0.0);                                   // how one drawn in the prop's own space does
	float rough = 0.7; float spec = 0.35; float metal = 0.0;
	vec3 glow = vec3(0.0);
	vec3 thru = vec3(0.0);

	if (kind == 0) {                                       // ---- plain wood, oiled by hands
		float sd = UV2.y * 57.0;
		bool cut = q.x > 50.0;
		float end = cut ? 1.0 : 0.0;
		float paint = 0.0;
		if (UV2.x > 0.5) {                                 // (the marble box: each other finger of its corners is the end of the wall next to it)
			float y = cut ? q.x - 100.0 : q.y;
			if (UV2.x < 1.5) {
				float row = fract(y / 0.0396 + 0.25);
				float in_end = ins(0.2 - 0.0145 - abs(q.x), pq);
				end = cut ? 1.0 - step(0.5, row) : in_end * step(0.5, row);
				float joint = max(in_end, end) * ins(min(min(row, 1.0 - row), abs(row - 0.5)) * 0.0396 - 0.0005, pq);
				joint = max(joint, cut ? 0.0 : line(abs(q.x), 0.2 - 0.0145, 0.0006, pq));
				col *= 1.0 - 0.55 * joint;
			}
			if (UV2.x > 2.5) { col *= 1.0 - 0.6 * line(y, 0.031, 0.0008, pq); sd += step(0.031, y) * 7.0; }   // (its lid, of two boards)
			paint = max(line(y, -0.066, 0.0115, pq), line(y, -0.0475, 0.002, pq)) * smoothstep(0.32, 0.42, n3(vec3(q * vec2(24.0, 70.0), sd)) * 0.6 + n3(lp * 130.0) * 0.4);
		}
		float a = grain(q, sd);
		float h = 0.0004;
		g.y = (grain(q + vec2(0.0, h), sd) - a) / h * 0.0004 * seen(310.0, w) * (1.0 - end);
		vec3 bare = col * (1.08 - 0.25 * smoothstep(0.35, 0.9, a) - 0.07 * n3(vec3(q * vec2(3.0, 9.0), sd)));
		float ring = 0.5 + 0.5 * sin(length(q * vec2(0.6, 1.0) + vec2(0.05, 0.13)) * 1300.0 + n3(vec3(q * 50.0, sd)) * 3.0);
		col = mix(bare, col * mix(0.68, 0.56 + 0.24 * ring, seen(200.0, w)), end);
		float dirt = smoothstep(0.5, 0.85, n3(lp * 21.0 + sd));
		col = mix(col, col * vec3(0.7, 0.62, 0.54), dirt * 0.3);
		col = mix(col, vec3(0.66, 0.15, 0.11) * (0.86 + 0.2 * n3(lp * 60.0)), paint * 0.92);
		rough = 0.62; spec = 0.3;
	} else if (kind == 1) {                                // ---- umbrella cloth
		int k = int(q.x * 0.1 + 0.5);
		bool in_side = q.y > 5.0;
		q -= vec2(10.0 * float(k), in_side ? 10.0 : 0.0);
		float f = clamp(q.x / max(q.y * 0.38268, 0.001), -1.0, 1.0);
		float v = q.y * (1.0 + 0.075 * (1.0 - f * f) * q.y * q.y * 1.1);
		vec3 c = canopy(col, k, q, v, pq);
		float big = UV2.y / 0.55;                             // (a big one has big seams)
		float side = (q.y * 0.38268 - abs(q.x)) * UV2.y / big;     // meters from the seam along the rib
		float hem = (1.0 - v) * UV2.y / big;
		float pm = pq * UV2.y / big;
		c *= 0.93 + 0.09 * n3(lp * 9.0 / big);
		// drawn tight from rib to rib: long soft folds near its corners and its crown
		float fold = sin(q.x / max(q.y, 0.05) * 62.0 + 3.0 * n3(vec3(q * 7.0, 1.0)));
		float tight = smoothstep(0.55, 1.0, q.y) * smoothstep(0.35, 1.0, abs(f)) + smoothstep(0.35, 0.08, q.y) * 0.6;
		g.x = cos(q.x / max(q.y, 0.05) * 62.0) * 0.16 * tight;
		c *= 1.0 + 0.05 * fold * tight;
		// seams: a fold, a row of thread
		float dash = every(q.y * UV2.y / big, 0.008, 0.62, pm);
		c *= 1.0 - 0.3 * ins(side - 0.0012, pm) - 0.12 * line(side, 0.0085, 0.0009, pm);
		c = mix(c, mix(c, WHITE, 0.4), line(side, 0.0058, 0.0008, pm) * dash * 0.8);
		c *= 1.0 - 0.2 * line(hem, 0.0105, 0.0008, pm);
		c = mix(c, mix(c, WHITE, 0.4), line(hem, 0.0085, 0.0008, pm) * every(q.x * UV2.y / big, 0.008, 0.62, pm) * 0.8);
		float th = seen(1300.0 / big, w);
		c *= mix(1.0, 0.92 + 0.14 * (0.5 + 0.25 * (sin(q.x * UV2.y * 8100.0) + sin(q.y * UV2.y * 8100.0))), th);
		vec3 lin = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
		if (in_side) {
			c *= 0.86;
			glow = lin * 0.1;
		}
		thru = lin * 0.55;                                    // (the light comes through it)
		col = c;
		col += col * rim * 0.25;
		rough = 0.62; spec = 0.3;
	} else if (kind == 2) {                                // ---- brass, steel
		float m = n3(lp * 70.0) * 0.6 + n3(lp * 210.0) * 0.4;
		float lum = dot(room(rv, 0.22), vec3(0.3, 0.5, 0.2));
		col *= 0.46 + 0.78 * lum * lum + 0.08 * m;
		col = mix(col, col * vec3(0.55, 0.47, 0.38), clamp(smoothstep(0.55, 0.9, m) * 0.3 + UV2.y * 0.7 * smoothstep(0.4, 0.75, m), 0.0, 0.6));
		col += col * rim * 0.4;
		rough = 0.27 + 0.25 * m; spec = 0.6; metal = 0.25;
	} else if (kind == 3) {                                // ---- plastic
		col = mix(col, room(rv, 0.2), (0.04 + 0.35 * rim) * UV2.y);
		rough = mix(0.66, 0.24, UV2.y); spec = 0.42;
	} else if (kind == 4) {                                // ---- a suitcase's shell
		float h = 0.0009;
		float a = n3(lp * 360.0) * 0.7 + n3(lp * 900.0) * 0.3;
		g3 = (vec3(n3((lp + vec3(h, 0.0, 0.0)) * 360.0), n3((lp + vec3(0.0, h, 0.0)) * 360.0), n3((lp + vec3(0.0, 0.0, h)) * 360.0)) - n3(lp * 360.0)) * 0.42 * seen(360.0, w);
		vec3 base = col;
		col *= 0.86 + 0.2 * n3(lp * 11.0) + 0.1 * (a - 0.5);
		// years of being carried: rubbed pale along its edges, scratched, a few dark marks
		float wear = UV2.y * 0.62 + 0.4 * n3(lp * 26.0) + 0.3 * n3(lp * 120.0) - 0.64;
		vec3 pale = mix(base, vec3(0.86, 0.73, 0.55), 0.62);
		col = mix(col, pale, smoothstep(0.1, 0.5, wear) * 0.72);
		float sc = smoothstep(0.71, 0.78, n3(vec3(q.x * 26.0 + q.y * 31.0, q.y * 210.0 - q.x * 160.0, 4.0))) * smoothstep(0.55, 0.75, n3(vec3(q * 9.0, 2.0)));
		float sc2 = smoothstep(0.72, 0.79, n3(vec3(q.x * 190.0 + q.y * 60.0, q.y * 21.0 - q.x * 12.0, 9.0))) * smoothstep(0.56, 0.76, n3(vec3(q * 8.0, 6.0)));
		col = mix(col, pale, max(sc, sc2) * 0.45 * seen(120.0, w));
		col *= 1.0 - 0.17 * smoothstep(0.62, 0.9, n3(lp * 17.0 + 7.0));
		rough = 0.5; spec = 0.4;
		if (UV2.x > 0.5) {
			// a stitched border
			float bd = box(q, vec2(0.37, 0.235), 0.034) + 0.0225;
			col *= 1.0 - 0.28 * line(bd, 0.0, 0.0016, pq);
			float along = abs(q.x) * 200.0 > abs(q.y) * 200.0 + 27.0 ? q.y : q.x;
			col = mix(col, vec3(0.93, 0.85, 0.66), line(bd, 0.0, 0.001, pq) * every(along, 0.009, 0.62, pq) * 0.85);
			int first = (int(UV2.x + 0.5) - 1) * 4;
			for (int i = first; i < first + 4; i++) {
				if (WHICH[i] < 0) { continue; }
				vec4 s = STUCK[i];
				vec2 p = spin(q - s.xy, -s.z) / s.w;
				if (max(abs(p.x), abs(p.y)) > 1.4) { continue; }
				float tear = (n3(vec3(p * 5.0, float(i))) - 0.5) * 0.10 + (n3(vec3(p * 17.0, float(i))) - 0.5) * 0.05;
				vec2 lift = p + tear * 0.35;
				vec4 st = sticker(WHICH[i], lift, pq / s.w);
				vec4 sh = sticker(WHICH[i], lift - vec2(0.03, 0.045), max(pq / s.w, 0.035));   // (the shadow under its edge)
				col *= 1.0 - 0.35 * sh.a * (1.0 - st.a);
				float worn = smoothstep(0.76, 0.8, n3(vec3(p * 2.3, float(i) + 11.0)) * 0.7 + n3(vec3(p * 13.0, float(i) + 3.0)) * 0.3 + 0.07 * smoothstep(0.55, 1.1, length(p)));
				vec3 paper = st.rgb * vec3(0.98, 0.95, 0.88) * (0.9 + 0.14 * n3(vec3(p * 9.0, 1.0)));
				paper = mix(paper, vec3(0.86, 0.8, 0.68), max(sc, sc2) * 0.5 + 0.1);
				float on = st.a * (1.0 - worn);
				col = mix(col, paper, on);
				g3 *= 1.0 - 0.75 * on;
				rough = mix(rough, 0.6, on);
			}
		}
		col = mix(col, room(rv, 0.4), 0.02 + 0.2 * rim);
	} else if (kind == 5) {                                // ---- leather
		float h = 0.0008;
		float a = n3(lp * 420.0);
		g3 = (vec3(n3((lp + vec3(h, 0.0, 0.0)) * 420.0), n3((lp + vec3(0.0, h, 0.0)) * 420.0), n3((lp + vec3(0.0, 0.0, h)) * 420.0)) - a) * 0.5 * seen(420.0, w);
		vec3 base = col;
		col *= 0.86 + 0.16 * n3(lp * 45.0) + 0.1 * a;
		col = mix(col, mix(base, vec3(0.9, 0.74, 0.52), 0.55), smoothstep(0.1, 0.75, UV2.y * 0.7 + 0.3 * n3(lp * 90.0) + 0.25 * n3(lp * 210.0) - 0.25) * 0.42);
		if (UV2.x > 0.0) {
			float ed = UV2.x - abs(q.y);
			col *= 1.0 - 0.35 * line(ed, 0.0048, 0.0014, pq);
			float st = line(ed, 0.0048, 0.0009, pq) * every(q.x, 0.0082, 0.64, pq);
			col = mix(col, vec3(0.95, 0.87, 0.7), st * (1.0 - smoothstep(0.0015, 0.005, pq)));
		}
		rough = 0.55; spec = 0.4;
	} else if (kind == 6) {                                // ---- a woven strap
		float f = seen(330.0, pq);
		float tw = q.x / 0.003 + abs(fract(q.y / 0.006) - 0.5) * 2.0;
		float rib = 0.5 + 0.5 * cos(q.y / 0.006 * 6.28318);
		col *= mix(0.9, 0.62 + 0.26 * rib + 0.26 * abs(fract(tw) - 0.5) * 2.0, f);
		g.y = sin(q.y / 0.006 * 6.28318) * 0.35 * f;
		if (UV2.x > 0.0) { col *= 1.0 - 0.22 * ins(UV2.x - 0.0026 - abs(q.y), pq); }
		col *= 0.93 + 0.12 * n3(lp * 40.0);
		rough = 0.82; spec = 0.2;
	} else if (kind == 7) {                                // ---- canvas
		float f = seen(620.0, w);
		vec3 a = abs(ln);
		vec2 c = a.x > a.y + 0.002 && a.x > a.z + 0.002 ? lp.zy : a.y > a.z + 0.002 ? lp.xz : lp.xy;
		vec3 base = col;
		col *= mix(1.0, 0.84 + 0.28 * (0.5 + 0.25 * (sin(c.x * 3500.0) + sin(c.y * 3500.0))), f);
		float h = 0.004;
		float o = n3(lp * 23.0) + 0.5 * n3(lp * 51.0);           // (it is crumpled all over)
		g3 = (vec3(n3((lp + vec3(h, 0.0, 0.0)) * 23.0) + 0.5 * n3((lp + vec3(h, 0.0, 0.0)) * 51.0), n3((lp + vec3(0.0, h, 0.0)) * 23.0) + 0.5 * n3((lp + vec3(0.0, h, 0.0)) * 51.0), n3((lp + vec3(0.0, 0.0, h)) * 23.0) + 0.5 * n3((lp + vec3(0.0, 0.0, h)) * 51.0)) - o) / h * 0.0052;
		col *= 0.92 + 0.08 * o;
		col = mix(col, mix(base, WHITE, 0.42), smoothstep(0.2, 0.8, UV2.y * 0.75 + 0.35 * n3(lp * 60.0) + 0.15 * n3(lp * 190.0) - 0.2) * 0.3);
		col = mix(col, col * vec3(0.72, 0.62, 0.5), smoothstep(0.55, 0.9, n3(lp * 13.0 + 5.0)) * 0.22);
		col += col * rim * 0.25;
		rough = 0.88; spec = 0.18;
	} else if (kind == 8) {                                // ---- a zip: its tape, its teeth
		float a = abs(q.y);
		float tooth = ins(a - 0.0052, pq);
		float t = q.x / 0.0062 + (q.y > 0.0 ? 0.5 : 0.0);
		float gap = abs(fract(t) - 0.5) * 2.0;
		float vis = seen(200.0, pq);
		vec3 m = vec3(0.86, 0.72, 0.42) * mix(0.6, 0.32 + 0.75 * smoothstep(0.75, 0.3, gap), vis);
		m *= 0.75 + 0.45 * dot(room(rv, 0.2), vec3(0.33));
		col *= mix(0.95, 0.8 + 0.3 * abs(fract(q.y / 0.0016) - 0.5) * 2.0, seen(620.0, pq)) * (1.0 - 0.45 * smoothstep(0.0085, 0.0052, a));
		col = mix(col, vec3(0.92, 0.87, 0.76), line(a, 0.0105, 0.0006, pq) * every(q.x, 0.006, 0.6, pq) * 0.7);
		col = mix(col, m, tooth);
		rough = mix(0.85, 0.35, tooth); metal = 0.2 * tooth; spec = 0.4;
	} else if (kind == 9) {                                // ---- knitted
		int k = int(UV2.x + 0.5);
		float many = max(UV2.y, 1.0);
		vec2 s = vec2(q.x / many, q.y);
		float ps = max(length(vec2(qx.x / many, qx.y)), length(vec2(qy.x / many, qy.y))) + 1e-6;
		float near = 1.0 - smoothstep(0.16, 0.5, ps);
		float fu = fract(s.x) - 0.5;
		float low = s.y + abs(fu) * 0.95;                     // (each stitch a V, one hanging in the next)
		vec2 cell = vec2((floor(s.x) + 0.5) * many, floor(low) + 0.5);
		vec3 far_c = pattern(col, k, vec2(q.x, q.y + 0.25), max(ps * many, 0.6));
		vec3 c = mix(far_c, pattern(col, k, cell, 0.35), near);
		float fv = fract(low);
		float yarn = pow(max(sin(fv * 3.14159), 0.0), 0.6) * smoothstep(0.0, 0.14, 0.5 - abs(fu)) * smoothstep(-0.03, 0.1, abs(fu));
		float fuzz = n3(vec3(s * vec2(9.0, 7.0), 3.0)) * 0.6 + n3(lp * 900.0) * 0.4;
		if (k == 4) {                                       // ribbing: two up, two down
			float r = 0.5 + 0.5 * sin(s.x * 1.5708);
			c *= mix(0.9, 0.62 + 0.42 * smoothstep(0.05, 0.65, r), 1.0 - smoothstep(0.4, 1.2, ps));
			g.x = -cos(s.x * 1.5708) * 0.5 * near;
		}
		c *= mix(0.88, 0.46 + 0.58 * yarn + 0.14 * (fuzz - 0.5), near);
		g.y += -cos(fv * 3.14159) * 0.55 * near * seen(1.0, ps);
		g.x += -sign(fu) * (smoothstep(0.3, 0.5, abs(fu)) - smoothstep(0.14, 0.0, abs(fu))) * 0.55 * near;
		g *= vec2(1.0 / many, 1.0);
		col = c * (0.92 + 0.14 * n3(lp * 24.0));
		col += col * pow(1.0 - ndv, 2.5) * 0.35;              // (its fuzz against the light)
		rough = 0.95; spec = 0.1;
	} else if (kind == 10) {                               // ---- a marble
		vec3 p = normalize(ln);
		vec3 rd = normalize(lp - eye);
		vec4 c = glass(p, rd, col, UV2.x, int(UV2.y + 0.5));
		col = c.rgb;
		glow = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2)) * 0.16;
		float fr = 0.05 + 0.75 * pow(1.0 - clamp(dot(-rd, p), 0.0, 1.0), 4.0);
		N = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(p, 0.0)).xyz);
		vec3 rm = room(inv * reflect(-VIEW, N), 0.0);
		col = mix(col, rm, fr) + 0.5 * smoothstep(0.93, 0.98, rm.b);   // (windows, small and bright)
		rough = 0.07; spec = 0.65;
	} else if (kind == 11) {                               // ---- polished cane
		float sd = UV2.y * 57.0;
		vec2 c = vec2(cos(q.x * TAU), sin(q.x * TAU));        // (round it with no seam: long soft streaks)
		float a = n3(vec3(c * 1.7, q.y * 2.2 + sd)) * 0.55 + n3(vec3(c * 6.0, q.y * 5.0 + sd)) * 0.3 + n3(vec3(c * 17.0, q.y * 13.0 + sd)) * 0.15;
		col *= 0.72 + 0.5 * a;
		col = mix(col, col * vec3(0.62, 0.5, 0.42), smoothstep(0.55, 0.85, n3(lp * 19.0 + sd)) * 0.4);
		col = mix(col, room(rv, 0.25), 0.05 + 0.4 * rim);
		rough = 0.33; spec = 0.45;
	} else if (kind == 12) {                               // ---- felt
		if (UV2.x > 0.5) {                                // (a woolly ball: its cut ends)
			float t = n3(lp * 400.0) * 0.6 + n3(lp * 900.0) * 0.4;
			col *= 0.5 + 0.75 * t + 0.35 * rim;
		} else { col *= 0.8 + 0.3 * n3(lp * 420.0) + 0.1 * n3(lp * 40.0); }
		rough = 0.95; spec = 0.1;
	} else if (kind == 13) {                               // ---- a patch, sewn on by hand
		float a = every(q.x + 0.006, 0.024, 0.5, pq);
		float b = every(q.y + 0.006, 0.024, 0.5, pq);
		vec3 c = mix(WHITE, col, 0.5 * a + 0.5 * b);
		float d = box(q, UV2, 0.012);
		c *= 0.9 + 0.12 * (0.5 + 0.25 * (sin(q.x * 3000.0) + sin(q.y * 3000.0))) * seen(480.0, pq);
		float side = abs(q.x) - UV2.x > abs(q.y) - UV2.y ? q.y : q.x;
		float st = ins(abs(d + 0.0045) - 0.0052, pq) * every(side + (d + 0.0045) * 0.45, 0.0135, 0.2, pq);
		c *= 1.0 - 0.3 * ins(-0.0012 - d, pq * 1.5);
		col = mix(c * (0.92 + 0.12 * n3(lp * 50.0)), vec3(0.86, 0.3, 0.2), st);
		rough = 0.9; spec = 0.15;
	} else if (kind == 14) {                               // ---- yarn
		float t = 0.5 + 0.5 * sin((q.x * 3.0 + q.y * 420.0) * 6.28318);
		col *= mix(0.92, 0.7 + 0.38 * t, seen(420.0, w));
		col *= 0.9 + 0.18 * n3(lp * 240.0);
		col += col * rim * 0.25;
		rough = 0.95; spec = 0.1;
	} else {                                               // ---- cord, three strands
		float r = max(UV2.x, 0.002);
		float tw = q.x * 3.0 + q.y / r / 8.5;
		float t = fract(tw);
		col *= mix(0.86, 0.42 + 0.66 * sqrt(max(sin(t * 3.14159), 0.0)), seen(0.35 / r, w));
		rough = 0.85; spec = 0.2;
	}

	// the slopes, turned into the way it faces
	float det2 = qx.x * qy.y - qx.y * qy.x;
	if (abs(det2) > 1e-14) {
		vec3 t = (e1 * qy.y - e2 * qx.y) / det2;
		vec3 b = (e2 * qx.x - e1 * qy.x) / det2;
		if (kind == 9) { t = normalize(t); b = normalize(b); }   // (there a slope is drawn over stitches, not meters)
		else if (kind == 1) { t = normalize(t); b = normalize(b); }
		vec3 r1 = cross(b, N); vec3 r2 = cross(N, t);
		float det = dot(t, r1);
		if (abs(det) > 1e-9) { N = normalize(N - (g.x * r1 + g.y * r2) / det); }
	}
	N = normalize(N - (VIEW_MATRIX * MODEL_MATRIX * vec4(g3, 0.0)).xyz);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = glow;
	BACKLIGHT = thru;
	NORMAL = N;
}
"""

static var _mat: ShaderMaterial


# ---------------------------------------------------------------- as the kinds of a map ask for it

static func owns(b: String) -> bool:
	return b.begins_with("lp_")


static func material(_b := "lp_thing") -> Material:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(CODE.replace("NOISE", W.NOISE))
	return _mat


static func materials() -> Array:
	return [material()]


static func dress(mi: MeshInstance3D, _b := "lp_thing") -> void:
	mi.set_meta("clean", true)   # (no dirt over cloth and glass; snow still settles)
