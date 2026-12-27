# The materials of the giant nursery's pieces (day_care_pieces.gd), by name. One shader, a `mode` per substance; everything it draws is
# measured in the piece's own meters, so a piece stretched in Creative keeps a sensible grain.
#   UV      meters: x along the grain (or across a wall), y across it (or up a wall)
#   UV2.y   a number of its own for each part (0..1), so no two boards match
#   COLOR   as seen; its alpha is the mode's (paint: 1 in the middle of a face, 0 on its edge, where little hands wear it off)
# The gold and the cords are fine_kit.gd's (x_gilt, x_rope). No textures, no particles, no instance uniforms.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const MODES := {"paint": 0, "beech": 1, "paper": 2, "quilt": 3, "curtain": 4, "pages": 5, "glow": 6, "linen": 7, "felt": 8, "gloss": 9}

const CODE := """
shader_type spatial;
render_mode diffuse_burley, CULL;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float inside(float d, float w) { return 1.0 - smoothstep(-w, w, d); }
vec2 turn2(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
// little pictures, as distances (below 0: inside), each about 1 across
float cloud(vec2 p) {
	float d = length(p - vec2(-0.27, -0.02)) - 0.17;
	d = min(d, length(p - vec2(-0.06, 0.11)) - 0.23);
	d = min(d, length(p - vec2(0.2, 0.04)) - 0.19);
	d = min(d, length(p - vec2(0.37, -0.06)) - 0.12);
	vec2 q = abs(p - vec2(0.05, -0.09)) - vec2(0.37, 0.09);
	d = min(d, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0));
	return max(d, -0.18 - p.y);
}
float star(vec2 p, float r) {
	p.x = abs(p.x);
	float a = atan(p.x, p.y);
	float k = 6.28318 / 5.0;
	a = abs(mod(a + k * 0.5, k) - k * 0.5);
	vec2 q = length(p) * vec2(sin(a), cos(a));
	vec2 e = vec2(sin(k * 0.5), cos(k * 0.5)) * r * 0.48 - vec2(0.0, r);
	vec2 n = normalize(vec2(-e.y, e.x));
	return dot(q - vec2(0.0, r), n) * (n.x > 0.0 ? 1.0 : -1.0);
}
float moon(vec2 p) { return max(length(p) - 0.33, 0.29 - length(p - vec2(0.17, 0.09))); }
float ring(vec2 p) { return abs(length(p * vec2(1.0, 2.3)) - 0.3) - 0.05; }
float feather(vec2 p) {
	p = turn2(p, 0.6);
	float t = clamp((p.y + 0.42) / 0.84, 0.0, 1.0);
	float w = 0.15 * sin(3.14159 * pow(t, 0.75)) + 0.004;
	float d = abs(p.x - 0.05 * sin(t * 3.0)) - w;
	return max(max(d, abs(p.y) - 0.42), 0.012 - abs(p.x - 0.05 * sin(t * 3.0)) - 0.02 * step(t, 0.16));
}
void fragment() {
	vec3 c = COLOR.rgb;
	float a = clamp(COLOR.a, 0.0, 1.0);
	float sd = UV2.y * 91.7;
	vec2 q = UV;
	float pw = max(length(dFdx(lp)), length(dFdy(lp)));
	vec3 nn = normalize(NORMAL);
	float h = 0.0;
	float rough = 0.6;
	float spec = 0.4;
	vec3 glow = vec3(0.0);
	if (mode == 0 || mode == 9) {   // (9: up where nobody wears it) enamel on wood: brush marks, a soft unevenness, worn to the wood along the edges, scuffed low down
		float brush = n3(vec3(q.x * 2.2, q.y * 95.0, sd)) * seen(95.0, pw) + 0.6 * n3(vec3(q.x * 5.0, q.y * 37.0, sd + 4.0)) * seen(37.0, pw);
		float soft_ = fb(lp * 0.9 + sd);
		h = brush * 0.0011 + soft_ * 0.004;
		float e = 1.0 - a;
		float chew = fb(lp * 17.0 + sd) * 0.7 + n3(lp * 70.0 + sd) * 0.3 * seen(70.0, pw);
		float here = smoothstep(0.5, 0.68, n3(lp * 0.8 + sd * 1.7));      // (only in places, where one takes hold of it)
		float bare = smoothstep(0.0, 0.06, e * 1.3 + chew * 0.42 - 1.44) * here * (mode == 0 ? 1.0 : 0.0);
		float afar = smoothstep(0.005, 0.016, pw);      // (an eased edge under a pixel wide: lit from the side it was a white dotted line)
		float rubbed = smoothstep(0.55, 1.0, e) * 0.45 * (1.0 - afar);
		vec3 wood = vec3(0.86, 0.69, 0.47) * (0.86 + 0.2 * n3(vec3(q.x * 5.0, q.y * 60.0, sd)));
		c *= 0.955 + 0.09 * soft_;
		c = mix(c, min(c * 1.12 + 0.03, vec3(1.0)), rubbed);
		c = mix(c, wood, bare * 0.75);
		if (mode == 9) { c *= 1.0 - 0.3 * afar * smoothstep(0.5, 0.9, e); }
		h -= bare * 0.004;
		float scuff = smoothstep(0.66, 0.78, n3(vec3(q.x * 1.6, q.y * 13.0, sd + 9.0))) * smoothstep(0.55, 0.75, n3(lp * 2.3 + sd));
		c = mix(c, c * 0.9, scuff * 0.4 * seen(13.0, pw));
		rough = mix(0.44, 0.72, max(bare, scuff * 0.5)) + 0.06 * soft_;
		spec = mix(0.42, 0.25, bare);
	} else if (mode == 1) {   // beech or birch, lacquered: long quiet rings, short dark flecks, each board its own tone
		q.y += sd * 3.1;
		float warp = n3(vec3(q.x * 0.16, q.y * 0.7, sd)) * 1.6 + n3(vec3(q.x * 0.7, q.y * 2.4, sd + 3.0)) * 0.22;
		float r = q.y * 6.5 + warp * 3.4;
		float f = abs(fract(r) - 0.5) * 2.0;
		float late = (1.0 - smoothstep(0.1, 0.55, f)) * (0.25 + 0.75 * h3(vec3(floor(r), sd, 5.0)));   // (no two rings as dark as each other)
		late = mix(0.22, late, seen(6.5, pw));
		float broad = n3(vec3(q.x * 0.3, q.y * 1.7, sd + 11.0)) - 0.5;
		float fine = n3(vec3(q.x * 3.0, q.y * 120.0, sd)) - 0.5;
		float fleck = smoothstep(0.78, 0.9, n3(vec3(q.x * 9.0, q.y * 190.0, sd + 7.0))) * seen(150.0, pw);
		c *= mix(1.02, 0.92, late) * (1.0 + 0.10 * broad + 0.10 * fine * seen(120.0, pw)) * (0.93 + 0.14 * h3(vec3(sd, 1.0, 2.0)));
		c = mix(c, c * vec3(0.72, 0.58, 0.46), fleck * 0.3);
		c = mix(c * vec3(0.92, 0.86, 0.78), c, smoothstep(0.0, 0.7, a));   // (hands have darkened the edges)
		h = -fleck * 0.0008;
		rough = 0.46 + 0.1 * late; spec = 0.4;
	} else if (mode == 2) {   // wallpaper: clouds, feathers, moons, stars and halos in rows, each second row half a step on
		float y = q.y;
		vec2 cell = vec2(2.2, 2.05);
		float row = floor(y / cell.y);
		vec2 g = vec2((q.x + 5.5) / cell.x + 0.5 * mod(row, 2.0), y / cell.y);
		vec2 id = floor(g);
		float k5 = mod(id.x, 5.0);
		vec2 p = (fract(g) - 0.5) * cell;
		float kind = mod(k5 + row * 2.0, 5.0);
		float who = h3(vec3(k5, row, 4.0));
		p = turn2(p, (who - 0.5) * 0.5) / 1.35;
		if (who > 0.5) { p.x = -p.x; }
		float d = kind < 0.5 ? cloud(p) : kind < 1.5 ? feather(p) : kind < 2.5 ? moon(p) : kind < 3.5 ? star(p, 0.3) : ring(p);
		float edge = max(pw / 1.35, 0.004);
		float ink = inside(d, edge);
		float rim = inside(abs(d + 0.022) - 0.008, edge) * step(kind, 1.5);
		// (small dots between them, where four pictures meet)
		vec2 dg = fract(g + vec2(0.5 * mod(row, 2.0) * 0.0, 0.0)) - 0.5;
		vec2 dp = (abs(dg) - 0.5) * cell;
		float dot_ = inside(length(dp) - 0.055, pw);
		float up = clamp((y - 4.0) / 9.0, 0.0, 1.0);
		vec3 ground = mix(c, vec3(0.70, 0.74, 0.93), up * 0.75);
		vec3 pale = mix(vec3(0.97, 0.94, 0.98), vec3(1.0, 0.99, 0.96), up);
		vec3 gold = vec3(0.93, 0.74, 0.36);
		bool gilt = kind > 1.5;
		c = mix(ground, gilt ? gold : pale, ink * (gilt ? 0.92 : 0.86));
		c = mix(c, mix(ground, pale, 0.35), rim * 0.8);
		c = mix(c, pale, dot_ * 0.7);
		float tooth = n3(vec3(q * 160.0, 1.0)) * seen(160.0, pw);
		h = tooth * 0.0006 + ink * 0.0012;
		c *= 0.97 + 0.05 * fb(vec3(q * 0.6, 3.0));
		rough = mix(0.86, gilt ? 0.42 : 0.8, ink);
		spec = mix(0.2, gilt ? 0.6 : 0.2, ink);
	} else if (mode == 3) {   // bedding. alpha over 0.75: patchwork, quilted; about 0.5: ticking stripes; under 0.25: plain cotton
		vec2 w = q * 210.0;
		float weave = (sin(w.x) * sin(w.y)) * 0.5 * seen(60.0, pw);
		if (a > 0.75) {
			const float S = 1.05;
			vec2 g = q / S;
			vec2 id = floor(g);
			vec2 f = (fract(g) - 0.5) * S;
			float pick = h3(vec3(id, 5.0 + floor(sd)));
			vec3 lilac = vec3(0.72, 0.62, 0.87); vec3 cream = vec3(0.97, 0.93, 0.83); vec3 rose = vec3(0.94, 0.66, 0.68); vec3 sky = vec3(0.62, 0.79, 0.92); vec3 sun = vec3(0.97, 0.80, 0.47);
			vec3 patch_ = pick < 0.24 ? cream : pick < 0.44 ? c : pick < 0.62 ? sky : pick < 0.8 ? rose : pick < 0.92 ? sun : lilac;
			float m = 1.0;
			float pat = h3(vec3(id, 9.0));
			if (pat < 0.3) { m = 1.0 - 0.13 * inside(length((fract(f * 4.0) - 0.5) / 4.0) - 0.035, pw); }
			else if (pat < 0.5) { m = 1.0 - 0.12 * smoothstep(-0.2, 0.2, sin(f.x * 42.0)) * seen(7.0, pw); }
			else if (pat < 0.72) { patch_ = mix(patch_, mix(cream, vec3(1.0), 0.4), inside(star(f / 0.8, 0.36), pw * 1.4)); }
			c = patch_ * m;
			vec2 b = S * 0.5 - abs(f);
			float seam = min(b.x, b.y);
			float puff = 1.0 - exp(-seam * 9.0);
			h = puff * 0.045;
			float along = b.x < b.y ? f.y : f.x;
			float st = inside(abs(seam - 0.035) - 0.006, pw) * smoothstep(0.1, 0.35, abs(fract(along * 14.0) - 0.5) * 2.0) * seen(14.0, pw);
			c = mix(c, vec3(0.99, 0.97, 0.92), st * 0.8);
			c *= mix(0.72, 1.0, smoothstep(0.0, 0.03, seam));
		} else if (a > 0.25) {
			float s = abs(fract(q.y * 2.6) - 0.5);
			float stripe = inside(abs(s - 0.25) - 0.05, pw * 2.6) + inside(abs(s - 0.13) - 0.012, pw * 2.6);
			c = mix(vec3(0.96, 0.94, 0.89), c, clamp(stripe, 0.0, 1.0));
			vec2 g = fract(q / 1.4) - 0.5;
			h = -0.05 * exp(-dot(g, g) * 26.0);   // (tufted)
			c *= 1.0 - 0.18 * exp(-dot(g, g) * 90.0);
		}
		h += weave * 0.0008 + fb(lp * 2.2) * 0.012;
		c *= 0.94 + 0.1 * fb(lp * 1.7 + 3.0);
		rough = 0.92; spec = 0.12;
		c += c * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0) * 0.18;
	} else if (mode == 4) {   // muslin curtains with the sun behind them: small gold stars
		vec2 g = vec2(q.x / 0.72 + 0.5 * mod(floor(q.y / 0.8), 2.0), q.y / 0.8);
		vec2 p = (fract(g) - 0.5) * 0.76;
		float s = inside(star(p, 0.085), pw);
		c = mix(c, vec3(0.93, 0.75, 0.42), s * 0.85);
		h = sin(q.x * 260.0) * sin(q.y * 260.0) * 0.0004 * seen(45.0, pw);
		rough = 0.95; spec = 0.05;
		BACKLIGHT = c * c * vec3(0.62, 0.5, 0.42);
		if (!FRONT_FACING) { nn = -nn; }
	} else if (mode == 5) {   // the edges of a book's pages
		float s = n3(vec3(q.y * 170.0, q.x * 0.7, sd)) * seen(170.0, pw) + 0.7 * n3(vec3(q.y * 46.0, q.x * 0.4, sd)) * seen(46.0, pw);
		c *= 0.84 + 0.17 * s;
		h = s * 0.0016;
		rough = 0.9; spec = 0.15;
	} else if (mode == 6) {   // lit from within: frosted plastic, or paint that glows in the dark (alpha: how much)
		float rim = pow(clamp(dot(nn, VIEW), 0.0, 1.0), 0.8);
		glow = c * mix(0.55, 1.0, rim) * a;
		rough = 0.35; spec = 0.4;
	} else if (mode == 7) {   // a book's cloth cover, rubbed pale at its corners
		float weave = sin(lp.x * 330.0) * sin(lp.y * 330.0 + lp.z * 330.0) * seen(60.0, pw);
		float e = 1.0 - a;
		float chew = fb(lp * 15.0 + sd);
		float rub = smoothstep(0.95, 1.2, e * 0.5 + chew);
		c *= 0.92 + 0.13 * fb(lp * 1.6 + sd) + 0.04 * weave;
		c = mix(c, mix(c, vec3(0.86, 0.81, 0.72), 0.6), rub);
		h = weave * 0.0006 - rub * 0.002;
		rough = 0.8; spec = 0.22;
	} else {                  // felt: clouds, stars and wings cut out and stuffed
		float fuzz = n3(lp * 90.0) * seen(90.0, pw);
		c *= 0.93 + 0.1 * fuzz + 0.05 * fb(lp * 3.0);
		h = fuzz * 0.003;
		rough = 1.0; spec = 0.05;
		c += c * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 2.5) * 0.25;
	}
	NORMAL = bump(nn, VERTEX, h);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec * smoothstep(0.02, 0.35, dot(nn, VIEW));
	EMISSION = pow(clamp(glow, 0.0, 1.0), vec3(2.2)) * 1.5;
}
"""

const PANE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	float f = pow(1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.86, 0.94, 1.0);
	ROUGHNESS = 0.08;
	ALPHA = 0.05 + 0.4 * f;
}
"""

static var _mats := {}
static var _sh := {}


static func material(name: String) -> Material:
	if FK.owns(name):
		return FK.material(name)
	if _mats.has(name):
		return _mats[name]
	var m := ShaderMaterial.new()
	var kind := "pane" if name == "pane" else "both" if name == "curtain" else "solid"
	if not _sh.has(kind):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(PANE if kind == "pane" else CODE.replace("NOISE", FS.NOISE).replace("CULL", "cull_disabled" if kind == "both" else "cull_back"))
		_sh[kind] = s
	m.shader = _sh[kind]
	if kind != "pane":
		assert(MODES.has(name), "day_care_shaders: no substance is called '%s'" % name)
		m.set_shader_parameter("mode", MODES[name])
	else:
		m.render_priority = 1
	_mats[name] = m
	return m


# One of each shader, for fx_warmup.gd.
static func materials() -> Array:
	return [material("paint"), material("curtain"), material("pane")]


static func dress(mi: MeshInstance3D, name: String) -> void:
	mi.material_override = material(name)
	if FK.owns(name):
		FK.dress(mi, name)
		return
	mi.set_meta("clean", true)
	if name in ["pane", "glow", "curtain"]:
		mi.set_meta("no_grime", true)
	if name == "pane":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
