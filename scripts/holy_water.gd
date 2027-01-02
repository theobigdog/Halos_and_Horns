# Holy water on the ground (the ground kind "holy_pool"): what lava is to an angel, this is to a demon (slow_ground.gd). A shallow sheet over pale
# stone with gold in its bed, the light wandering over it in nets, and glints that come and go. ground_block.gd makes the block, as it does every
# other, and asks here for the shader (one line in its _mat), as it asks ash_ground.gd for the lava's. First guesses, all of it.
extends RefCounted

const Ash = preload("res://scripts/ash_ground.gd")

static var _shaders := {}


static func shader(m: ShaderMaterial, low: bool) -> Shader:
	m.set_shader_parameter("grain", Ash.Rock.texture("grain"))
	var key := "low" if low else "high"
	if not _shaders.has(key):
		_shaders[key] = load("res://scripts/shader_ahead.gd").of(code().replace("#define FINE", "" if low else "#define FINE"))
	return _shaders[key]


# (the top of it, what a ground block needs to know of its outline and the land under it, is the lava's)
static func code() -> String:
	return Ash.SHADER.get_slice("void fragment()", 0) + FRAGMENT


const FRAGMENT := """
// Light through moving water: thin bright lines round dark cells. f: how fine.
float net(vec2 p, float f, float t) {
	vec2 q = p * f + (vec2(ln2(p * f * 0.8 + t, 41), ln2(p * f * 0.8 - t * 0.8, 42)) - 0.5) * 1.3;
	ivec2 i = ivec2(floor(q));
	vec2 r = q - vec2(i);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		ivec2 g = ivec2(x, y);
		float a = lh(i + g, 43) * 6.2832 + t * (0.7 + lh(i + g, 44));
		vec2 o = vec2(g) + 0.5 + vec2(cos(a), sin(a)) * 0.34 - r;
		float d = dot(o, o);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return 1.0 - smoothstep(0.0, 0.26, sqrt(d2) - sqrt(d1));
}

void fragment() {
	float px = max(max(length(dFdx(wp.xz)), length(dFdy(wp.xz))), 0.0005);
	float shore = 0.0;
	if (edge_w > 0.0) {
		float keep = (texture(edge_map, (op.xz - edge_lo) / edge_size).r - 0.5) * 0.5 - 0.05 * jag;
		keep += (ln2(op.xz * 2.2, 31) - 0.5) * 0.10 * jag;
		if (keep < 0.0) { discard; }
		shore = 1.0 - smoothstep(0.0, 0.22, keep);
	}
	float up = on.y;
	float top = smoothstep(0.35, 0.7, up);
	vec2 p = up > 0.5 ? wp.xz : vec2(wp.x + wp.z, wp.y);
	float t = TIME * 0.35;
	// the bed: big pale slabs with gold run into the joints, seen through the water
	vec2 w = (vec2(ln2(p * 1.6 + t * 0.4, 45), ln2(p * 1.6 - t * 0.5, 46)) - 0.5) * 0.10;
	vec2 b = (p + w) / 0.9;
	vec2 cell = abs(fract(b) - 0.5);
	float id = lh(ivec2(floor(b)), 47);
	float gold = smoothstep(0.462, 0.482, max(cell.x, cell.y)) * clamp(0.06 / px, 0.0, 1.0);
	vec4 g = texture(grain, (p + w) * 0.5 + id * 3.0);
	vec3 stone = mix(lin(vec3(0.80, 0.86, 0.90)), lin(vec3(0.92, 0.93, 0.92)), id) * (0.82 + 0.5 * (g.b - 0.5));
	vec3 c = mix(stone, lin(vec3(0.95, 0.74, 0.34)), gold * 0.8);
	c *= mix(lin(vec3(0.52, 0.83, 0.92)), vec3(1.0), 0.25 + 0.5 * shore);      // (what the water leaves of it)
	// the light on it
	float fade = clamp(0.10 / px, 0.0, 1.0);
	float l = pow(net(p, 1.5, t), 2.0) * 0.75 + pow(net(p + 7.3, 2.7, t * 1.3), 3.0) * 0.45;
	l = mix(0.28, l, fade);
	// glints: one here, one there, each on its own clock
	ivec2 gi = ivec2(floor(p * 2.2));
	vec2 gf = fract(p * 2.2) - 0.5 - (vec2(lh(gi, 48), lh(gi, 49)) - 0.5) * 0.6;
	float beat = fract(TIME * 0.22 * (0.6 + lh(gi, 50)) + lh(gi, 51));
	float star = max(0.0, 1.0 - abs(gf.x) * 26.0) * max(0.0, 1.0 - abs(gf.y) * 5.0) + max(0.0, 1.0 - abs(gf.y) * 26.0) * max(0.0, 1.0 - abs(gf.x) * 5.0);
	star *= smoothstep(0.0, 0.06, beat) * smoothstep(0.16, 0.06, beat) * step(0.55, lh(gi, 52)) * clamp(0.02 / px, 0.0, 1.0);
	// the rim, where it laps
	float lap = shore > 0.0 ? smoothstep(0.55, 0.95, shore + 0.12 * sin(TIME * 0.9 + p.x * 1.7 + p.y * 1.3)) : 0.0;
	vec3 glow = lin(vec3(1.0, 0.93, 0.72)) * (l * 0.55 + star * 2.2) + lin(vec3(0.62, 0.86, 0.95)) * 0.06 + lin(vec3(1.0, 0.96, 0.84)) * lap * 0.35;
	float h = (ln2(p * 2.0 + t, 53) + ln2(p * 3.7 - t * 1.4, 54) * 0.5) * 0.03 * fade;
	if (up <= 0.5) {      // its side: the stone it stands in
		float s = texture(grain, vec2(p.x, dep) * 1.1).b;
		c = mix(lin(vec3(0.84, 0.82, 0.77)) * (0.6 + 0.7 * s), c, top);
		glow *= top;
	}
	float sn = smoothstep(0.35, 0.75, (draped ? wn.y : up) + (ln2(wp.xz * 2.5, 33) - 0.5) * 0.35 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * 0.35;   // (it melts there)
	ALBEDO = mix(c, vec3(0.85, 0.88, 0.95), sn) * tint * 0.85;
	EMISSION = glow * tint * (1.0 - sn);
	ROUGHNESS = mix(0.7, 0.07, top);
	SPECULAR = mix(0.3, 0.6, top);
#ifdef FINE
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dhx * r1 + dhy * r2) * top);
#endif
}
"""
