# The look of water with a depth, and of its bed (water_deep.gd). Colors are written as seen and turned linear once at the end;
# whole-number hashes. The same on every graphics setting: who stands in it has to be as easy to see on Low as on High.
extends RefCounted

const RINGS := 32   # water_ripples.gd MOST

const _NOISE := """
float hv(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float vn(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hv(i), hv(i + ivec2(1, 0)), f.x), mix(hv(i + ivec2(0, 1)), hv(i + ivec2(1, 1)), f.x), f.y);
}
"""

# How much water there is along the line of sight, from the spot drawn (lp) to where it comes out again (the piece's own box), or
# to what stands in it (the depth buffer, as the land's lakes read it). From under water: all the way from the eye to the spot.
const _PATH := """
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float top_y = 1.0;   // its surface and its floor, over the piece's own spot
uniform float bed_y = 0.0;
varying vec3 lp;
varying flat vec3 cam;
varying flat vec4 reach;
float ahead(float d, float lo, float hi, float at) {   // how far till it leaves by this pair of sides
	return abs(d) < 1e-5 ? 1e6 : ((d > 0.0 ? hi : lo) - at) / d;
}
float water_ahead(vec3 ld, vec2 suv, mat4 inv_proj, float far) {
	float path = min(ahead(ld.y, bed_y, top_y, lp.y), min(ahead(ld.x, -reach.x, reach.z, lp.x), ahead(ld.z, -reach.y, reach.w, lp.z)));
	vec4 there = inv_proj * vec4(suv * 2.0 - 1.0, textureLod(depth_tex, suv, 0.0).r, 1.0);
	return clamp(min(path, length(there.xyz / there.w) - far), 0.0, 60.0);
}
bool within() {   // (is the eye in it?)
	return cam.x > -reach.x && cam.x < reach.z && cam.z > -reach.y && cam.z < reach.w && cam.y < top_y && cam.y > bed_y;
}
"""

# Drawn first (its priority is one lower): what the water swallows of the light from below, red before green before blue. It
# multiplies what is there, so white sand turns turquoise and then blue the deeper it lies. A thin sheet has none.
const SWALLOW := """
shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_disabled, unshaded, fog_disabled, shadows_disabled;
uniform float haze = 0.0;    // the weather's fog (its density: water_deep.gd): what is lost in it is not swallowed twice
""" + _PATH + """
void vertex() {
	lp = VERTEX;
	cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	reach = vec4(UV, UV2);
	if (NORMAL.y < -0.5 && !within()) {
		VERTEX = vec3(0.0);   // (its underside: only for an eye in the water, and no work for any other)
	}
}
void fragment() {
	if (!FRONT_FACING && !within()) {
		discard;
	}
	float far = length(VERTEX);
	float path = FRONT_FACING ? water_ahead(normalize(lp - cam), SCREEN_UV, INV_PROJECTION_MATRIX, far) : far;
	ALBEDO = mix(max(exp(-path * vec3(0.90, 0.27, 0.20)), vec3(0.07, 0.19, 0.25)), vec3(1.0), 1.0 - exp(-far * haze));
}
"""

# UV: how far the water reaches toward -x and -z, UV2: toward +x and +z (m, from the piece's own middle). COLOR.r: which body of
# water it is, n / 255. The surface's own waves are water_sheet.gd's, so a deep river looks like the thin one.
const SURFACE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform float flow = 0.0;    // 0 gently rippling .. 1 a roaring river
uniform float calm = 0.0;    // 1: a mirror
uniform float thin = 0.0;    // 1: the old thin sheet's colors: not seen into
uniform int rings = 0;       // the ripples now: x, z, age (s), strength; how wide what made it is, which water, 0, 0
uniform vec4 ring[32];
uniform vec4 ring2[32];
uniform vec4 ringed = vec4(0.0);   // nothing of them is outside this: from x and z, to x and z

varying vec3 wp;
varying flat vec3 wn;
varying flat float body;
varying flat vec2 fdir;
varying flat float sole;
""" + _PATH + _NOISE + """
float waves(vec2 p) {
	float t = TIME;
	if (flow > 0.0) {
		vec2 side = vec2(-fdir.y, fdir.x);
		float u = dot(p, fdir) - t * (0.25 + 6.5 * flow * flow);
		float v = dot(p, side);
		p = vec2(u * mix(1.0, 0.38, flow), v);
		t *= 1.0 + 2.0 * flow;
	}
	vec2 a = p + vec2(vn(p * 0.6 + t * 0.07), vn(p * 0.6 - t * 0.06 + 31.0)) * 0.9;
	float h = vn(a * 1.5 + vec2(t * 0.16, t * 0.09)) * 0.44;
	h += vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * a * 3.6 - vec2(t * 0.26, -t * 0.15)) * 0.24;
	h += vn(mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * a * 8.0 + vec2(-t * 0.4, t * 0.46)) * 0.1;
	return h;
}

void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	reach = vec4(UV, UV2);
	body = COLOR.r * 255.0;
	sole = NORMAL.y < -0.5 ? 1.0 : 0.0;
	if (sole > 0.5 && !within()) {
		VERTEX = vec3(0.0);   // (as in SWALLOW)
	}
	vec2 fx = (MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xz;
	fdir = length(fx) > 1e-5 ? normalize(fx) : vec2(1.0, 0.0);
}

void fragment() {
	if (!FRONT_FACING && !within()) {
		discard;   // (the far side of it, from outside)
	}
	float top = smoothstep(0.6, 0.9, abs(wn.y)) * (1.0 - sole);
	float far = length(VERTEX);
	float px = length(fwidth(wp.xz));
	vec3 ld = normalize(lp - cam);
	float path = FRONT_FACING ? water_ahead(ld, SCREEN_UV, INV_PROJECTION_MATRIX, far) : far;

	// the surface: its own waves (none on a mirror), and the ripples of whoever wades
	float h = 0.5;
	vec2 g = vec2(0.0);
	float ease = 1.0 - smoothstep(18.0, 60.0, far) * 0.8;   // (ripples smaller than a pixel only shimmer)
	if (calm < 0.5) {
		float e = 0.04 + far * 0.002;
		h = waves(wp.xz);
		g = vec2(waves(wp.xz + vec2(e, 0.0)) - h, waves(wp.xz + vec2(0.0, e)) - h) / e * mix(0.2, 0.7, flow) * ease;
	}
	float wet = 0.0;
	float froth = 0.0;
	float fine = 1.0 - smoothstep(0.05, 0.16, px);
	vec2 out_of = max(ringed.xy - wp.xz, wp.xz - ringed.zw);
	int some = max(out_of.x, out_of.y) < 0.0 ? rings : 0;
	for (int i = 0; i < some; i++) {
		if (abs(ring2[i].y - body) > 0.5) {
			continue;
		}
		float age = ring[i].z;
		vec2 d = wp.xz - ring[i].xy - fdir * age * flow * flow * 5.0;   // (a river carries them off)
		float r = length(d);
		float front = ring2[i].x + age * 0.85;      // a train of crests runs out, longer the older it gets
		float w = 0.13 + 0.2 * age;
		float x = (r - front) / w;
		if (abs(x) > 2.6) {
			continue;
		}
		float s = ring[i].w * exp(-age * 1.35) * (1.0 - smoothstep(1.9, 2.4, age)) / sqrt(1.0 + r * 1.3) * exp(-x * x);
		float ph = (r - front) * 27.0;
		wet += s * cos(ph);
		g += d / max(r, 0.02) * s * (-sin(ph) * 0.42 - cos(ph) * x / w * 0.03);
		froth = max(froth, ring[i].w * (1.0 - smoothstep(0.0, 0.6, age)) * (1.0 - smoothstep(0.0, 0.10 + age * 0.35, abs(r - ring2[i].x - age * 0.3))));
	}
	g *= top;
	wet *= top * fine;
	vec3 n = normalize(wn * (FRONT_FACING ? 1.0 : -1.0) + vec3(-g.x, 0.0, -g.y) * mix(0.35, 1.0, fine));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - face, 3.0);

	// clear where it is shallow, a deep blue-green veil the further you look into it (on top of what it swallows: SWALLOW)
	float murk = 1.0 - exp(-path * 0.34);
	vec3 col = mix(vec3(0.24, 0.58, 0.62), vec3(0.05, 0.27, 0.36), 1.0 - exp(-path * 0.7));
	float a = mix(0.12, 0.70, murk);
	vec3 sheet = mix(vec3(0.10, 0.33, 0.43), vec3(0.15, 0.42, 0.51), smoothstep(0.2, 0.65, h));
	col = mix(col + (h - 0.5) * vec3(0.05, 0.09, 0.09) * top, sheet, thin);
	a = mix(a, 0.74, thin);
	vec3 sky = mix(vec3(0.50, 0.70, 0.80), vec3(0.56, 0.72, 0.80), calm);
	col = mix(col, sky, edge * 0.55 * mix(0.35, 1.0, top));
	a = mix(a, 0.95, edge * mix(0.3, 1.0, top));
	col += vec3(0.05, 0.08, 0.08) * smoothstep(0.52, 0.66, h) * ease * top * (1.0 - calm);
	col = mix(col, vec3(0.13, 0.36, 0.40), flow * 0.35 * mix(0.4, 1.0, thin));
	float foam = smoothstep(0.62 - 0.1 * flow, 0.74, h) * flow * flow * 0.75 * top;
	col = mix(col, vec3(0.86, 0.92, 0.94), foam);
	a = max(a, foam * 0.93);
	a *= mix(1.0, mix(0.34, 1.0, top), thin);

	// the ripples' own light and shade, so they read against any sky, and the froth where somebody breaks the surface
	col = mix(col, vec3(0.72, 0.88, 0.92), clamp(wet * 0.62, 0.0, 0.6));
	col *= 1.0 - clamp(-wet * 0.55, 0.0, 0.45);
	a = clamp(a + abs(wet) * 0.35, 0.0, 0.96);
	float lace = froth > 0.0 ? vn(wp.xz * 17.0 + body) * 0.6 + vn(wp.xz * 41.0) * 0.4 : 0.0;
	froth = smoothstep(0.30, 0.72, clamp(froth, 0.0, 1.0) * (0.15 + 1.35 * lace)) * top * (0.35 + 0.65 * fine);
	col = mix(col, vec3(0.88, 0.94, 0.95), froth * 0.7);
	a = max(a, froth * 0.7);

	if (!FRONT_FACING) {
		// from under water: clear straight up, a silvery lid further off; its sides are only haze
		float lid = smoothstep(0.75, 0.42, abs(ld.y)) * top;
		col = mix(vec3(0.42, 0.68, 0.72), vec3(0.12, 0.36, 0.43), max(lid, murk * 0.7));
		col = mix(col, vec3(0.72, 0.88, 0.92), clamp(wet * 0.5, 0.0, 0.5));
		a = clamp(mix(0.10, 0.80, lid) + murk * 0.55, 0.0, 0.94);
		ROUGHNESS = 0.3;
		SPECULAR = 0.1;
	} else {
		ROUGHNESS = mix(mix(0.07, 0.02, calm), 0.5, max(froth, foam));
		SPECULAR = 0.6;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALPHA = a;
}
"""

# A sea with a beach (water_deep.gd "shore"; Dec 29): out at sea it is the thin sheet to the eye (water_sheet.gd, over the turquoise
# bed it had there: both in one, so nothing under it shows), and toward the shore it clears until the sand lies open under it.
# How clear comes with the mesh (COLOR.g), so it costs a weak PC what the sheet did: ONE pass, no look at the depth buffer. The open sea,
# where nobody gets, is a mesh of its own (`sea(true)`): solid to the card, so nothing that lies hidden under it is drawn at all.
# COLOR.r: which body of water it is, as in SURFACE, whose ripples these are too.
static func sea(open: bool) -> String:
	return "shader_type spatial;\n" + ("render_mode cull_back;\n#define OPEN\n" if open else "render_mode blend_mix, depth_draw_never, cull_back;\n") + _SEA

const _SEA := """
#ifndef OPEN
uniform int rings = 0;       // (as in SURFACE)
uniform vec4 ring[32];
uniform vec4 ring2[32];
uniform vec4 ringed = vec4(0.0);
varying float clear;
varying flat float body;
#endif
varying vec3 wp;
uniform vec3 bed_color = vec3(0.320, 0.805, 0.790);   // (as seen: #5cf7ee as it looked under the sheet, matched by pictures)
""" + _NOISE + """
float waves(vec2 p) {        // (water_sheet.gd's, without its flow)
	float t = TIME;
	vec2 a = p + vec2(vn(p * 0.6 + t * 0.07), vn(p * 0.6 - t * 0.06 + 31.0)) * 0.9;
	float h = vn(a * 1.5 + vec2(t * 0.16, t * 0.09)) * 0.44;
	h += vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * a * 3.6 - vec2(t * 0.26, -t * 0.15)) * 0.24;
	h += vn(mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * a * 8.0 + vec2(-t * 0.4, t * 0.46)) * 0.1;
	return h;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifndef OPEN
	clear = COLOR.g;
	body = COLOR.r * 255.0;
#endif
}
void fragment() {
	float far = length(VERTEX);
	float calm = 1.0 - smoothstep(18.0, 60.0, far) * 0.8;
	float e = 0.04 + far * 0.002;
	float h = waves(wp.xz);
	vec2 g = vec2(waves(wp.xz + vec2(e, 0.0)) - h, waves(wp.xz + vec2(0.0, e)) - h) / e * 0.2 * calm;
#ifndef OPEN
	float wet = 0.0;
	float froth = 0.0;
	vec2 out_of = max(ringed.xy - wp.xz, wp.xz - ringed.zw);
	if (rings > 0 && max(out_of.x, out_of.y) < 0.0) {
		float fine = 1.0 - smoothstep(0.05, 0.16, length(fwidth(wp.xz)));
		for (int i = 0; i < rings; i++) {
			if (abs(ring2[i].y - body) > 0.5) {
				continue;
			}
			float age = ring[i].z;
			vec2 d = wp.xz - ring[i].xy;
			float r = length(d);
			float w = 0.13 + 0.2 * age;
			float run = r - ring2[i].x - age * 0.85;
			float x = run / w;
			if (abs(x) > 2.6) {
				continue;
			}
			float s = ring[i].w * exp(-age * 1.35) * (1.0 - smoothstep(1.9, 2.4, age)) / sqrt(1.0 + r * 1.3) * exp(-x * x);
			wet += s * cos(run * 27.0);
			g += d / max(r, 0.02) * s * (-sin(run * 27.0) * 0.42 - cos(run * 27.0) * x / w * 0.03) * mix(0.35, 1.0, fine);
			froth = max(froth, ring[i].w * (1.0 - smoothstep(0.0, 0.6, age)) * (1.0 - smoothstep(0.0, 0.10 + age * 0.35, abs(r - ring2[i].x - age * 0.3))));
		}
		wet *= fine;
		if (froth > 0.0) {
			float lace = vn(wp.xz * 17.0 + body) * 0.6 + vn(wp.xz * 41.0) * 0.4;
			froth = smoothstep(0.30, 0.72, clamp(froth, 0.0, 1.0) * (0.15 + 1.35 * lace)) * (0.35 + 0.65 * fine);
		}
	}
#endif
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - face, 3.0);
	float crest = smoothstep(0.52, 0.66, h) * calm;
	// out at sea: the sheet's own colors...
	vec3 col = mix(vec3(0.10, 0.33, 0.43), vec3(0.15, 0.42, 0.51), smoothstep(0.2, 0.65, h));
	col = mix(col, vec3(0.50, 0.70, 0.80), edge * 0.55) + vec3(0.05, 0.08, 0.08) * crest;
	float a = mix(0.74, 0.93, edge);
	col = mix(pow(bed_color, vec3(2.2)), pow(max(col, vec3(0.0)), vec3(2.2)), a);   // ...and what showed through it
	SPECULAR = 0.6 * a;
	ROUGHNESS = 0.07;
#ifndef OPEN
	// by the shore: hardly more than a tint and the sky lying on it
	float c = smoothstep(0.0, 1.0, clear);
	vec3 shoal = mix(vec3(0.10, 0.62, 0.66), vec3(0.50, 0.76, 0.84), edge * 0.6) + vec3(0.08, 0.10, 0.10) * crest;
	col = mix(col, pow(shoal, vec3(2.2)), c * 0.8);
	SPECULAR = 0.6 * mix(a, 1.0, c);
	a = mix(1.0, mix(0.22, 0.62, edge) + 0.10 * crest, c);
	// the ripples' own light and shade, and the froth (as in SURFACE)
	col = mix(col, vec3(0.49, 0.75, 0.83), clamp(wet * 0.62, 0.0, 0.6));
	col *= 1.0 - clamp(-wet * 0.55, 0.0, 0.45);
	col = mix(col, vec3(0.75, 0.87, 0.89), froth * 0.7);
	a = clamp(max(a + abs(wet) * 0.35, froth * 0.7), 0.0, 1.0);
	ROUGHNESS = mix(0.07, 0.5, froth);
	ALPHA = a;
#endif
	ALBEDO = col;
}
"""

# The bed: sand combed by the water, pebbles lying in it, and (not on a mirror) the net of light the waves throw on it.
const BED := """
shader_type spatial;
render_mode cull_back;
uniform float calm = 0.0;
varying vec3 wp;
varying flat vec3 up;
""" + _NOISE + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
// the nearest pebble: how high it stands here (0: none), a number of its own (the same all over it: its color), its slope
vec4 stone(vec2 p, float size, float some) {
	p /= size;
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	vec4 best = vec4(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 m = abs(vec2(float(x), float(y)) + 0.5 - f);
			if (max(m.x, m.y) > 0.78) {
				continue;   // (none from there reaches this far: most of the nine)
			}
			ivec2 c = i + ivec2(x, y);
			float id = hv(c);
			if (id > some) {
				continue;
			}
			float id2 = hv(c + ivec2(57, 13));
			float id3 = hv(c + ivec2(5, 91));
			vec2 d = vec2(float(x), float(y)) + 0.5 + (vec2(id2, id3) - 0.5) * 0.6 - f;
			float t = id3 * 6.283;
			d = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * d;
			vec2 r = vec2(0.24 + 0.2 * id2, 0.17 + 0.14 * id3);
			vec2 q = d / r;
			if (dot(q, q) > 1.18) {
				continue;   // (beside it)
			}
			float h = 1.0 - dot(q, q) * (0.85 + 0.3 * vn(vec2(id, id2) * 40.0 + q * 1.4));
			if (h > best.x) {
				vec2 s = q / r;
				best = vec4(h, hv(c + ivec2(23, 7)), mat2(vec2(cos(t), -sin(t)), vec2(sin(t), cos(t))) * s);
			}
		}
	}
	return best;
}
float net(vec2 p, float t) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	float a = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = i + ivec2(x, y);
			float h1 = hv(c);
			float h2 = hv(c + ivec2(71, 3));
			vec2 d = vec2(float(x), float(y)) + 0.5 + 0.38 * vec2(sin(t * (0.7 + h1) + h1 * 40.0), cos(t * (0.7 + h2) + h2 * 40.0)) - f;
			a = min(a, dot(d, d));
		}
	}
	return sqrt(a);
}
void fragment() {
	vec2 p = wp.xz;
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.012, 0.05, px);
	float broad = vn(p * 0.45) * 0.6 + vn(p * 1.3 + 7.0) * 0.4;
	float grain = near > 0.0 ? vn(p * 70.0) * 0.5 + vn(p * 160.0) * 0.5 : 0.5;   // (what can't be seen from here isn't worked out)
	vec3 col = mix(vec3(0.66, 0.57, 0.41), vec3(0.82, 0.74, 0.57), smoothstep(0.25, 0.75, broad));
	col *= mix(1.0, 0.86 + 0.28 * grain, near);
	// ribs the water has combed into the sand
	float bend = vn(p * 0.8 + 3.0) * 5.0 + vn(p * 2.1) * 1.4;
	float ph = p.x * 11.0 + p.y * 4.0 + bend;
	float rib = sin(ph) * 0.5 + 0.5;
	float ribs = smoothstep(0.35, 0.7, vn(p * 0.33 + 19.0)) * (1.0 - smoothstep(0.05, 0.16, px));
	col *= 1.0 - 0.16 * (1.0 - rib) * ribs;
	vec2 slope = vec2(0.94, 0.34) * cos(ph) * 0.16 * ribs;
	// pebbles: big ones in drifts, small ones scattered
	float drift = smoothstep(0.42, 0.66, vn(p * 0.55 + 41.0));
	vec4 s1 = px < 0.14 ? stone(p, 0.21, 0.12 + 0.55 * drift) : vec4(0.0);
	vec4 s2 = px < 0.055 ? stone(p + 3.7, 0.085, 0.16 + 0.5 * drift) : vec4(0.0);
	float big = smoothstep(0.0, 0.16 + px * 6.0, s1.x) * (1.0 - smoothstep(0.05, 0.14, px));   // (too small to see, they only shimmer)
	float small = smoothstep(0.0, 0.2 + px * 12.0, s2.x) * (1.0 - big) * (1.0 - smoothstep(0.02, 0.055, px));
	col *= 1.0 - 0.14 * drift * smoothstep(0.03, 0.12, px);
	float id = mix(s2.y, s1.y, step(0.01, s1.x));
	vec3 rock = mix(vec3(0.47, 0.45, 0.42), vec3(0.70, 0.66, 0.58), fract(id * 7.3));
	rock = mix(rock, vec3(0.55, 0.38, 0.29), step(0.72, fract(id * 13.7)) * 0.75);
	rock = mix(rock, vec3(0.84, 0.81, 0.75), step(0.86, fract(id * 23.1)));
	rock *= mix(1.0, 0.84 + 0.32 * vn(p * 38.0 + id * 50.0), near);
	col *= 1.0 - 0.34 * smoothstep(-0.35, 0.05, s1.x) * (1.0 - big) * step(0.001, s1.x);
	col = mix(col, rock, max(big, small));
	slope = mix(slope, s1.zw * 0.22, big);
	slope = mix(slope, s2.zw * 0.09, small);
	if (calm < 0.5) {
		float t = TIME;
		float web = 0.0;
		if (px < 0.2) {
			vec2 c = p * 1.7 + vec2(vn(p * 1.4 + t * 0.2), vn(p * 1.4 - t * 0.17 + 9.0)) * 0.9;
			web = smoothstep(0.55, 0.92, net(c, t * 0.9)) * (1.0 - smoothstep(0.05, 0.2, px));
		}
		col *= 0.92 + 0.42 * web;
	}
	float lid = step(0.5, up.y);
	vec3 n = normalize(up + vec3(slope.x, 0.0, slope.y) * -mix(0.3, 1.0, near) * lid);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
"""
