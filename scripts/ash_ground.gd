# How two ground kinds are drawn since Ted's note of Dec 23 ("varying degrees of resolution and quality to the textures", "the
# quality of the orange stuff on the ground is not very good"): lava_flags, the pale flagstones with lava in their cracks, and
# lava_pool, the lava beside them. ground_block.gd still makes the blocks (their size, edges, outlines, bending over the land)
# and asks here for the shader: one line in its _mat. The pattern of the stones is the one it always had, so nothing on a map
# moves. The grain in them is a picture (assets/ash/grain.res, tools/ash_sculpt.py), as in the paving beside them.
#   lava    a skin of black crust in plates, cracked through, open rivers of it between, white-gold in the middle and red
#           where it meets the crust; it creeps, and the light in it swells and sinks
# molten() is also what the scenery's rivers use (ash_day.gd, ash_isle.gd). Every number is a first guess.
extends RefCounted

const Rock = preload("res://scripts/ash_rock.gd")

const KINDS := {"lava_flags": 0, "lava_pool": 1}

static var _shaders := {}


# The shader for one of these kinds, and what it needs set on the material.
static func shader(m: ShaderMaterial, kind: String, low: bool) -> Shader:
	m.set_shader_parameter("pool", KINDS[kind] == 1)
	m.set_shader_parameter("grain", Rock.texture("grain"))
	var key := "low" if low else "high"
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("#define FINE", "" if low else "#define FINE"))
		_shaders[key] = s
	return _shaders[key]


# Lava, for any shader: needs `grain` (its alpha: crust) and TIME.
const MOLTEN := """
float lh(ivec2 p, int s) {
	uvec2 q = uvec2(p + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ uint(s) * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float ln2(vec2 p, int s) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(lh(i, s), lh(i + ivec2(1, 0), s), f.x), mix(lh(i + ivec2(0, 1), s), lh(i + ivec2(1, 1), s), f.x), f.y);
}
// how hot: dull red .. orange .. gold (as seen on this map's film curve)
vec3 heat_color(float t) {
	vec3 c = vec3(0.30, 0.018, 0.004) * smoothstep(0.02, 0.35, t);
	c = mix(c, vec3(1.05, 0.13, 0.012), smoothstep(0.28, 0.58, t));
	c = mix(c, vec3(1.55, 0.36, 0.035), smoothstep(0.55, 0.80, t));
	return mix(c, vec3(2.1, 0.95, 0.20), smoothstep(0.80, 1.05, t));
}
// p: metres. heat 0..1 (0 cold crust), crust: how much of a plate this is, lift: how high it stands (m), light: the crust's own
void molten(vec2 p, float px, out float heat, out float crust, out float lift, out float light) {
	float t = TIME * 0.012;
	vec2 w = vec2(ln2(p * 0.7 + vec2(t, 0.0), 15), ln2(p * 0.7 - vec2(0.0, t * 1.2), 16)) - 0.5;
	vec2 w2 = vec2(ln2(p * 2.6, 17), ln2(p * 2.6, 18)) - 0.5;
	// plates
	vec2 q = p * 1.2 + w * 1.6 + w2 * 0.34;
	ivec2 i = ivec2(floor(q));
	vec2 f = q - vec2(i);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 to = vec2(0.0);
	ivec2 id = i;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		ivec2 g = ivec2(x, y);
		vec2 o = vec2(g) + vec2(lh(i + g, 1), lh(i + g, 2)) * 0.8 + 0.1 - f;
		float d = dot(o, o);
		if (d < d1) { d2 = d1; d1 = d; id = i + g; to = o; } else if (d < d2) { d2 = d; }
	}
	float e = (sqrt(d2) - sqrt(d1)) * 0.5;
	float own = lh(id, 5);
	// where it has crusted over and where it runs open
	float cool = smoothstep(0.14, 0.50, ln2(p * 0.33 + w * 0.6, 6) * 0.68 + ln2(p * 0.9, 7) * 0.32);
	vec4 g = texture(grain, p * 0.55 + w * 0.12);
	float rough = (g.a - 0.5);
	float wide = mix(0.34, 0.035, cool) * (0.55 + 0.9 * own);
	float edge = e - wide + rough * 0.10 + w2.x * 0.10;
	crust = smoothstep(-px * 0.5, max(px * 0.7, 0.018), edge);
	// the open lava: hottest down the middle, skinned over in streaks that run with it
	float run = ln2(p * vec2(1.4, 3.6) + w * 4.5 + vec2(t * 3.0, 0.0), 19);
	float skin = ln2(p * vec2(5.0, 9.0) + w * 9.0 + vec2(t * 5.0, 0.0), 20);
	float open = 0.55 + 0.33 * smoothstep(0.3, 0.85, run) - 0.30 * smoothstep(0.52, 0.82, skin) * (1.0 - smoothstep(0.55, 0.9, run));
	open -= 0.38 * smoothstep(-0.11, 0.0, edge);
	open += rough * 0.22;
	// cracks in the plates themselves, still alive where the crust is young
	float thin = smoothstep(0.42, 0.10, g.a) * smoothstep(0.75, 0.1, cool * 0.6 + smoothstep(0.02, 0.30, edge) * 0.75) * clamp(0.02 / max(px, 0.001), 0.0, 1.0);
	float swell = 0.90 + 0.10 * sin(TIME * 0.8 + p.x * 0.9 + p.y * 0.6);
	heat = mix(open * swell, max(thin * 0.72 * swell, 0.30 * smoothstep(0.05, 0.0, edge)), crust);
	lift = crust * (0.012 + 0.016 * smoothstep(0.0, 0.10, edge) + 0.016 * g.a);
	light = clamp(0.5 + (g.b - 0.5) * 1.2 + rough * 0.9 + (own - 0.5) * 0.3, 0.0, 1.4);
}
"""

const SHADER := """
shader_type spatial;
render_mode cull_back;
#define FINE
uniform bool pool = false;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
global uniform float snow_cover;
// (these belong to ground_block.gd's own shader: the outline cut from a map, and a block bent over the land)
uniform sampler2D edge_map : filter_linear, repeat_disable;
uniform float edge_w = 0.0;
uniform float jag = 1.0;
uniform vec2 edge_lo = vec2(0.0);
uniform vec2 edge_size = vec2(1.0);
uniform bool draped = false;
varying vec3 wp;
varying vec3 op;
varying vec3 on;
varying vec3 wn;
varying float dep;
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
""" + MOLTEN + """
// Stone or gap, exactly where ground_block.gd has always had them (its flags_at). x: metres in from the stone's edge (below
// 0 in the lava), y: the stone's own number, zw: from its middle, metres. wide: how far the ground has opened there.
const float FLAG = 0.66;
const float FLAG_GAP = 0.011;
vec4 flags_at(vec2 p, out float wide) {
	vec2 q = p / FLAG + (vec2(ln2(p * 2.3, 3), ln2(p * 2.3, 4)) - 0.5) * 0.14;
	ivec2 i = ivec2(floor(q));
	vec2 f = q - vec2(i);
	vec2 o[9];
	int n = 0;
	int best = 0;
	float d1 = 9.0;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		ivec2 g = ivec2(x, y);
		o[n] = vec2(g) + vec2(lh(i + g, 1), lh(i + g, 2)) * 0.76 + 0.12 - f;
		float d = dot(o[n], o[n]);
		if (d < d1) { d1 = d; best = n; }
		n++;
	}
	float e = 9.0;
	for (int k = 0; k < 9; k++) {
		if (k != best) { e = min(e, dot(0.5 * (o[k] + o[best]), normalize(o[k] - o[best]))); }
	}
	ivec2 id = i + ivec2(best % 3 - 1, best / 3 - 1);
	float own = lh(id, 5);
	vec2 mid = (vec2(id) + 0.5) * FLAG;
	float opens = smoothstep(0.47, 0.68, ln2(mid * 0.42, 6) * 0.66 + ln2(mid * 1.15, 7) * 0.34);
	wide = opens;
	float gap = FLAG_GAP + 0.012 * own + opens * (0.02 + 0.09 * lh(id, 8));
	float d = e * FLAG - gap + (ln2(p * 13.0, 9) - 0.5) * 0.016;
	if (opens > 0.72 && lh(id, 10) < opens * 0.62) { d = -0.12 - e * FLAG * 0.3; }
	// (from one and the same middle all over a stone, or one near the outline is half there: the hole of Dec 24)
	return vec4(d, own, p - (q + o[best]) * FLAG);
}

void vertex() {
	on = draped ? normalize(COLOR.rgb * 2.0 - 1.0) : NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	op = VERTEX;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	dep = UV.y;
}

void fragment() {
	float px = max(max(length(dFdx(wp.xz)), length(dFdy(wp.xz))), 0.0005);
	float fray = 0.0;
	if (edge_w > 0.0) {
		// (the block itself ends where the outline does: the ragged line stays inside it, or it would be cut off straight)
		float keep = (texture(edge_map, (op.xz - edge_lo) / edge_size).r - 0.5) * 0.5 - (pool ? 0.11 : 0.035) * jag;
		keep += ((ln2(op.xz * 5.0, 31) - 0.5) * (pool ? 0.18 : 0.05) + (ln2(op.xz * 17.0, 32) - 0.5) * (pool ? 0.05 : 0.03)) * jag;
		if (keep < 0.0) { discard; }
		fray = 1.0 - smoothstep(0.0, pool ? 0.16 : 0.05, keep);
	}
	float up = on.y;
	float top = smoothstep(0.35, 0.7, up);
	vec2 p = up > 0.5 ? wp.xz : vec2(wp.x + wp.z, wp.y);
	float heat = 0.0;
	float crust;
	float lift;
	float light;
	float fine = pool ? 1.0 : 1.8;      // (in the gaps of the paving it lies in smaller plates)
	molten(p * fine, px * fine, heat, crust, lift, light);
	vec3 c = mix(lin(vec3(0.17, 0.105, 0.09)), lin(vec3(0.27, 0.25, 0.25)), smoothstep(0.1, 0.9, light)) * (0.45 + 0.75 * light);
	float h = lift;
	float rough = mix(0.55, 0.92, crust);
	if (pool) {
		// (it has cooled right through where it ran out thin)
		float cold = smoothstep(0.0, 0.7, fray + (light - 0.5) * 0.5);
		heat *= 1.0 - cold;
		h += cold * 0.01;
	} else {
		float wide;
		vec4 s = flags_at(p, wide);
		if (edge_w > 0.0 && jag > 0.5) {
			// the path ends stone by stone, each one whole: one whose middle lies too near the outline isn't there,
			// and what still reaches past it is broken off
			vec2 off = (vec3(s.z, 0.0, s.w) * mat3(MODEL_MATRIX)).xz * (up > 0.5 ? 1.0 : 0.0);
			vec2 mid = (op.xz - off - edge_lo) / edge_size;
			vec2 r = vec2(0.17) / edge_size;
			float in_by = min(min(texture(edge_map, mid + r).r, texture(edge_map, mid - r).r), min(texture(edge_map, mid + vec2(r.x, -r.y)).r, texture(edge_map, mid + vec2(-r.x, r.y)).r));
			r *= 1.7;
			float reach = min(min(texture(edge_map, mid + vec2(r.x, 0.0)).r, texture(edge_map, mid - vec2(r.x, 0.0)).r), min(texture(edge_map, mid + vec2(0.0, r.y)).r, texture(edge_map, mid - vec2(0.0, r.y)).r));
			if (in_by < 0.5 + 2.0 * 0.12 || reach < 0.5 + 2.0 * 0.03) { discard; }
		}
		float on_it = smoothstep(-px * 0.5, max(px * 0.5, 0.004), s.x);
		// each stone cut its own way out of the same pale rock: its own piece of the picture, turned
		float a = s.y * 41.0;
		vec2 dir = vec2(cos(a), sin(a));
		vec2 sp = vec2(dot(s.zw, dir), dot(s.zw, vec2(-dir.y, dir.x))) + s.y * vec2(17.3, 9.1);
		vec4 g1 = texture(grain, sp * 0.62);
		vec4 g2 = texture(grain, sp * 2.3 + 0.4);
		float n = ln2(p * 4.0, 11);
		vec3 st = mix(lin(vec3(0.66, 0.61, 0.555)), lin(vec3(0.555, 0.525, 0.50)), fract(s.y * 7.3)) * (0.74 + 0.34 * fract(s.y * 3.7));
		st *= clamp(0.98 + (g1.b - 0.5) * 1.5 + (g2.b - 0.5) * 0.9, 0.25, 1.6) * (0.86 + 0.26 * n);
		// stained brown in patches, ash in its hollows
		st = mix(st, st * vec3(0.72, 0.52, 0.42), smoothstep(0.45, 0.8, ln2(p * 1.7 + 4.0, 12)) * 0.55);
		// scorched toward the lava: black at the lip, uneven; the arris worn pale just inside
		float rim = s.x + (g1.b - 0.5) * 0.09 + (n - 0.5) * 0.05;
		float burnt = 1.0 - smoothstep(-0.01, 0.05 + 0.10 * wide, rim);
		st = mix(st, lin(vec3(0.115, 0.082, 0.072)) * (0.6 + 0.8 * g2.b), burnt * (0.55 + 0.45 * wide));
		st *= 1.0 + 0.30 * smoothstep(0.012, 0.022, s.x) * smoothstep(0.05, 0.026, s.x) * (1.0 - burnt * 0.6);
		float hs = 0.010 + 0.014 * smoothstep(0.0, 0.035, s.x + (g2.b - 0.5) * 0.02) + (g1.b - 0.5) * 0.010 + (g2.b - 0.5) * 0.005;
		// a crack across some of them
		if (s.y > 0.42) {
			float off = dot(s.zw, dir) + (ln2(p * 6.0, 13) - 0.5) * 0.12 + (ln2(p * 19.0, 14) - 0.5) * 0.03;
			float cr = (1.0 - smoothstep(0.002, 0.005 + px, abs(off))) * clamp(0.005 / px, 0.0, 1.0) * smoothstep(-0.05, 0.12, dot(s.zw, vec2(-dir.y, dir.x)) + 0.1);
			st *= 1.0 - 0.65 * cr;
			hs -= cr * 0.005;
		}
		// down in the crack: embers in a scorched slot; lava where the ground has opened
		float deep = smoothstep(0.0, -0.03, s.x);
		float ember = (0.16 + 0.42 * smoothstep(0.4, 0.75, ln2(p * 2.6, 24))) * (0.6 + 0.4 * deep);
		heat = mix(ember, max(heat, 0.30 * deep * smoothstep(-0.09, -0.02, s.x)), smoothstep(0.12, 0.42, wide)) * (0.55 + 0.45 * deep);
		c = mix(mix(lin(vec3(0.13, 0.085, 0.072)), c, smoothstep(0.12, 0.42, wide)), st, on_it);
		h = mix(lift * wide * 0.5, hs, on_it);
		heat *= 1.0 - on_it;
		rough = mix(rough, 0.9, on_it);
	}
	if (up <= 0.5) {      // its side: the cut edge of a dark slab
		float g = texture(grain, vec2(p.x, dep) * 1.1).b;
		c = mix(lin(vec3(0.17, 0.13, 0.12)) * (0.5 + g), c, top);
		heat *= top;
	}
	float sn = smoothstep(0.35, 0.75, (draped ? wn.y : up) + (ln2(wp.xz * 2.5, 33) - 0.5) * 0.35 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * (1.0 - smoothstep(0.1, 0.35, heat));
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	c *= pool ? 1.0 : mix(1.0, 0.75, fray);
	ALBEDO = c * tint * (1.0 - 0.7 * smoothstep(0.2, 0.6, heat));
	EMISSION = heat_color(heat) * tint;
	ROUGHNESS = mix(rough, 0.95, sn);
	SPECULAR = 0.3;
#ifdef FINE
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - sn));
	AO = clamp(0.5 + h * 22.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
#endif
}
"""
