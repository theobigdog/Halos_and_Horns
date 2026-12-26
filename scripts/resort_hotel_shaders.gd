# What the resort hotel and its pool are painted with (resort_hotel.gd): one shader for everything solid, so a whole hotel is one draw
# call (each part says what it is made of in UV2.x), and one for the pool's surface. Colors come in as seen and are turned linear once.
# Patterns fade out before they get fine enough to shimmer; what moves (fan, weather vane, ripples, light on the tiles) moves by TIME only.
extends RefCounted

const CH = preload("res://scripts/cloud_houses.gd")

# UV2.x: what a part is made of
const STUCCO := 0
const WOOD := 1        # grain along UV.x
const TERRA := 2       # fired clay
const GILT := 3
const STONE := 4       # pale limestone
const PAINT := 5
const PANE := 6        # UV 0..1 across the pane; COLOR its tint
const LOBBY := 7       # cement tiles, 0.5 m, laid by place
const TERRACE := 8     # clay octagons with little glazed squares, laid by place
const MOSAIC := 9      # glazed tiles 0.15 m, UV in meters; UV2.y picks the pattern
const LOUVER := 10     # UV.x 0..1 across the shutter, UV.y meters up
const CLOTH := 11
const LEAF := 12
const CHROME := 13
const GLOBE := 14      # a lamp's globe
const TURNED := 15     # wood turned on a lathe or bent round (grain along UV.y)
const TESSERA := 16    # the pool's little glass tiles, UV in meters
const POOL_FLOOR := 17 # the same laid by place, with a halo and a pitchfork
const COPING := 18     # the pool's rim stones, joints by UV.x
const BARREL := 19     # roof tiles: courses by UV.y
const HORN := 20       # ridges by UV.y

# UV2.y of a part that turns: 1 round the fan's shaft, 2 round the weather vane's (never on a MOSAIC)
const FAN := 50.0
const VANE := 60.0

static var _mats := {}
static var _shaders := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = s
	return _shaders[key]


# The one material of everything solid, for a set of colors: tiles = five colors (ground, teal, coral, yellow, dark).
static func solid(key: String, tiles: Array, soot := 0.0, fan := Vector3.ZERO, vane := Vector3.ZERO, hot := 0.0, room := 0.0) -> ShaderMaterial:
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("solid", SOLID)
		for i in 5:
			var c: Color = tiles[i]
			m.set_shader_parameter("t%d" % i, Vector3(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2)))
		m.set_shader_parameter("soot", soot)
		m.set_shader_parameter("fan", fan)
		m.set_shader_parameter("vane", vane)
		m.set_shader_parameter("hot", hot)
		m.set_shader_parameter("room", room)
		_mats[key] = m
	return _mats[key]


static func water() -> ShaderMaterial:
	if not _mats.has("water"):
		var m := ShaderMaterial.new()
		m.shader = _shader("water", WATER)
		_mats["water"] = m
	return _mats["water"]


static func lava() -> ShaderMaterial:
	if not _mats.has("lava"):
		var m := ShaderMaterial.new()
		m.shader = _shader("lava", LAVA)
		_mats["lava"] = m
	return _mats["lava"]


# (in three parts: beach_bar_shaders.gd puts more modes and its own shade between them)
const SOLID_MODES := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 t0 = vec3(0.9, 0.8, 0.6);
uniform vec3 t1 = vec3(0.0, 0.4, 0.4);
uniform vec3 t2 = vec3(0.7, 0.2, 0.08);
uniform vec3 t3 = vec3(0.9, 0.5, 0.06);
uniform vec3 t4 = vec3(0.01, 0.06, 0.12);
uniform float soot = 0.0;
uniform float hot = 0.0;
uniform float room = 0.0;
uniform float night = 0.0;
uniform vec3 fan = vec3(0.0);
uniform vec3 vane = vec3(0.0);
varying vec3 lp;
varying flat int mode;
varying flat float tag;
""" + CH._NOISE + """
vec3 about(vec3 p, vec3 c, float a, float w) {
	vec2 q = p.xz - c.xz * w;
	float s = sin(a);
	float k = cos(a);
	q = vec2(k * q.x - s * q.y, s * q.x + k * q.y);
	return vec3(q.x + c.x * w, p.y, q.y + c.z * w);
}
void vertex() {
	mode = int(UV2.x + 0.5);
	tag = UV2.y;
	lp = VERTEX;
	if (tag > 45.0) {
		bool is_fan = tag < 55.0;
		vec3 c = is_fan ? fan : vane;
		float a = is_fan ? mod(TIME * 1.7, 6.2831853) : 0.5 + 0.35 * sin(TIME * 0.31) + 0.16 * sin(TIME * 0.83 + 1.0);
		VERTEX = about(VERTEX, c, a, 1.0);
		NORMAL = about(NORMAL, c, a, 0.0);
	}
}
// the way a surface looks once it is lifted by h meters
vec3 lift(vec3 n, vec3 p, float h) {
	vec3 sx = dFdx(p);
	vec3 sy = dFdy(p);
	vec3 r1 = cross(sy, n);
	vec3 r2 = cross(n, sx);
	float d = dot(sx, r1);
	vec3 g = sign(d) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(d) * n - g);
}
float ring(float d, float r, float w, float aa) {
	return 1.0 - smoothstep(w, w + aa, abs(d - r));
}
float disc(float d, float r, float aa) {
	return 1.0 - smoothstep(r, r + aa, d);
}
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}
// sunlight drawn together by moving water (0..1)
float caustic(vec2 p) {
	float t = TIME * 0.55;
	vec2 q = p;
	float c = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		q += vec2(cos(t * (0.9 - k * 0.13) - q.x * 1.1) + sin(t * 0.7 + q.y), sin(t * (0.8 + k * 0.1) - q.y * 1.2) + cos(t * 0.6 + q.x)) * 0.36;
		vec2 w = p * 2.6 + q * 1.9 + k * 1.7;
		c += 1.0 / (0.6 + 9.0 * abs(sin(w.x + sin(w.y + t))));
	}
	return clamp(c / 3.0 * 0.95 - 0.12, 0.0, 1.0);
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float rough = 0.9;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	vec3 pv = VERTEX;
	float px = length(fwidth(lp));
	float near = 1.0 - smoothstep(0.004, 0.02, px);
	float n = n3(lp * 1.3) * 0.6 + n3(lp * 3.1 + 7.0) * 0.4;
	if (mode == 0) {                 // stucco: put on by hand, sun-bleached on top of its lumps
		float a = n3(lp * 5.0 + vec3(0.0, n * 2.0, 0.0));
		float b = n3(lp * 22.0);
		NORMAL = lift(NORMAL, pv, (a * 0.012 + b * 0.0022) * near);
		base *= 0.9 + 0.12 * n + 0.05 * (a - 0.5) + 0.05 * (b - 0.5) * near;
		rough = 0.92;
		if (soot > 0.0) {
			float s = n3(vec3(lp.x * 1.5, lp.y * 0.4, lp.z * 1.5) + 3.0) * 0.65 + n3(lp * 2.6 + 9.0) * 0.35;
			float k = smoothstep(0.42, 0.72, s) * soot;
			base = mix(base, vec3(0.018, 0.014, 0.014), k * 0.86);
			float cr = abs(n3(lp * 2.1 + 4.0) - 0.5);
			float line = (1.0 - smoothstep(0.004, 0.016 + px, cr)) * smoothstep(0.3, 0.7, k) * (1.0 - smoothstep(0.02, 0.06, px));
			emit += vec3(0.62, 0.13, 0.015) * line;
		}
	} else if (mode == 1 || mode == 15) {
		vec2 uv = mode == 15 ? UV.yx * vec2(1.0, 0.3) : UV;
		float det = 1.0 - smoothstep(0.012, 0.05, length(fwidth(uv)));
		float g = n3(vec3(uv.x * 0.9, uv.y * 26.0, 0.5));
		float rg = abs(fract(uv.y * 9.0 + n3(vec3(uv.x * 0.6, uv.y * 2.0, 3.0)) * 2.4) - 0.5) * 2.0;
		base *= mix(1.0, 0.76 + 0.26 * g + 0.12 * rg, det);
		base *= 0.92 + 0.12 * n;
		rough = 0.6;
	} else if (mode == 2) {
		float b = n3(lp * 14.0);
		base *= 0.84 + 0.2 * n + 0.08 * (b - 0.5) * near;
		NORMAL = lift(NORMAL, pv, b * 0.0016 * near);
		rough = 0.78;
	} else if (mode == 3) {          // gilt, as cloud_houses.gd has it
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		vec3 env = mix(vec3(0.25, 0.22, 0.16), vec3(1.2, 1.15, 1.05), smoothstep(-0.3, 0.6, r.y));
		emit = base * env * 0.3 * (1.0 - 0.75 * night);
		base *= 0.55;
		metal = 0.35;
		rough = 0.24;
		spec = 0.8;
	} else if (mode == 4) {
		float b = n3(lp * 11.0);
		base *= 0.9 + 0.1 * n + 0.07 * (b - 0.5) * near;
		rough = 0.62;
	} else if (mode == 6) {          // a pane: the sky in it, curtains drawn back behind, lamps after dark
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.35, 0.75, r.y + 0.12 * sin(UV.x * 5.0 + lp.y * 2.0 + r.x * 3.0));
		float side = abs(UV.x - 0.5) * 2.0;
		float drape = smoothstep(0.52, 0.6, side + 0.16 * (1.0 - UV.y)) * (0.72 + 0.28 * sin(UV.x * 90.0));
		vec3 inner = mix(base * 0.22, t0 * 0.5, drape * 0.55);
		emit = inner * 0.5 + base * mix(0.18, 0.62, sky);
		emit = mix(emit, mix(vec3(0.75, 0.42, 0.13), vec3(0.8, 0.2, 0.02), hot) * (0.35 + 0.45 * (1.0 - side)) * mix(1.0, 1.25 - 0.8 * UV.y, hot), max(night * 0.9, hot * 0.85));
		base = vec3(0.02);
		rough = 0.07;
		spec = 0.6;
	} else if (mode == 7) {          // cement tiles: quarter rings that join up into full ones, a flower in every tile
		vec2 q = lp.xz / 0.5;
		vec2 c = floor(q);
		vec2 p = fract(q) * 2.0 - 1.0;
		float aa = clamp(length(fwidth(q)) * 1.6, 0.012, 1.0);
		float det = 1.0 - smoothstep(0.12, 0.45, aa);
		vec2 co = abs(p) - 1.0;
		float dc = length(co);
		float d = length(p);
		float an = atan(p.y, p.x);
		vec3 col = t0;
		col = mix(col, t2, disc(dc, 0.6, aa));
		col = mix(col, t0, disc(dc, 0.5, aa));
		col = mix(col, t1, disc(dc, 0.42, aa));
		col = mix(col, t3, disc(dc, 0.16, aa));
		float petal = 0.3 + 0.17 * abs(cos(an * 2.0));
		col = mix(col, t4, disc(d, petal + 0.05, aa));
		col = mix(col, t3, disc(d, petal - 0.02, aa));
		col = mix(col, t2, disc(d, 0.17, aa));
		col = mix(col, t0, disc(d, 0.075, aa));
		float far_leaf = ring(abs(abs(p.x) - abs(p.y)), 0.0, 0.035, aa) * step(0.52, d) * step(dc, 1.0) * step(0.62, dc);
		col = mix(col, t1, far_leaf);
		vec3 mean_c = t0 * 0.42 + t2 * 0.2 + t1 * 0.22 + t3 * 0.16;
		col = mix(mean_c, col, det);
		float e = max(abs(p.x), abs(p.y));
		col *= mix(1.0, 0.62, smoothstep(0.975 - aa * 0.4, 0.992, e) * det);
		col *= 0.9 + 0.12 * h2(c + 40.0) + 0.06 * (n - 0.5);
		base = col * base;
		rough = 0.34 + 0.2 * n;
		spec = 0.45;
	} else if (mode == 8) {          // clay octagons, a glazed square where four meet
		vec2 q = lp.xz / 0.42;
		float aa = clamp(length(fwidth(q)) * 1.4, 0.012, 1.0);
		float det = 1.0 - smoothstep(0.15, 0.5, aa);
		vec2 c = floor(q);
		vec2 p = abs(fract(q) - 0.5);
		float dia = p.x + p.y;               // 1 at the corners
		float in_sq = smoothstep(0.785, 0.785 + aa * 0.6, dia);
		vec2 cn = floor(q + 0.5);
		vec3 clay = base * (0.8 + 0.3 * h2(c + 11.0)) * (0.92 + 0.12 * n);
		vec3 glaze = mix(t1, t3, step(0.72, h2(cn + 70.0)));
		float e = max(max(p.x, p.y) - 0.5, (dia - 0.785) * 0.7071);
		vec3 col = mix(clay, glaze, in_sq);
		float gr = 1.0 - smoothstep(0.008, 0.012 + aa * 0.5, abs(e));
		col = mix(col, t0 * 0.62, gr * 0.75);
		base = mix(base * 0.97, col, det);
		rough = mix(0.7, 0.3, in_sq * det);
	} else if (mode == 9) {          // painted wall tiles
		vec2 q = UV / 0.15;
		float aa = clamp(length(fwidth(q)) * 1.3, 0.015, 1.0);
		float det = 1.0 - smoothstep(0.2, 0.7, aa);
		vec2 c = floor(q);
		vec2 p = fract(q) * 2.0 - 1.0;
		int kind = int(mod(tag + 0.5, 5.0));
		float d = length(p);
		vec3 a = t1;
		vec3 b = t0;
		if (kind == 1) { a = t2; b = t0; }
		if (kind == 2) { a = t4; b = t0; }
		if (kind == 3) { a = t1; b = t3; }
		if (kind == 4) { a = t2; b = t3; }
		vec3 col = b;
		bool odd = mod(c.x + c.y, 2.0) > 0.5;
		if (kind == 0 || kind == 3) {        // pinwheels of triangles
			float s = odd ? p.x + p.y : p.x - p.y;
			col = mix(b, a, smoothstep(-aa, aa, s));
		} else if (kind == 1) {              // suns
			float r = 0.55 + 0.22 * abs(cos(atan(p.y, p.x) * 4.0));
			col = mix(b, a, disc(d, r, aa));
			col = mix(col, t3, disc(d, 0.36, aa));
		} else if (kind == 2) {              // rings
			col = mix(b, a, disc(abs(length(abs(p) - 1.0) - 0.8), 0.17, aa));
			col = mix(col, t2, disc(d, 0.2, aa));
		} else {                              // diamonds
			col = mix(b, a, disc(abs(p.x) + abs(p.y), 0.82, aa));
			col = mix(col, t1, disc(abs(p.x) + abs(p.y), 0.36, aa));
		}
		col = mix((a + b) * 0.5, col, det);
		float e = max(abs(p.x), abs(p.y));
		col = mix(col, t0 * 0.5, smoothstep(0.93 - aa * 0.3, 0.975, e) * det * 0.7);
		col *= 0.9 + 0.16 * h2(c + 90.0);
		base = col * base;
		rough = 0.2;
		spec = 0.6;
	} else if (mode == 10) {         // slats in a frame
		float aa = fwidth(UV.y / 0.055);
		float fx = min(UV.x, 1.0 - UV.x);
		float in_f = smoothstep(0.13, 0.15, fx) * smoothstep(0.085, 0.095, UV.y) * smoothstep(0.035, 0.042, abs(UV.y - 0.62));
		float f = fract(UV.y / 0.055);
		float slat = mix(0.62 + 0.42 * smoothstep(0.0, 0.75, f), 0.84, smoothstep(0.35, 0.9, aa));
		base *= mix(1.0, slat, in_f);
		base *= mix(1.0, 0.7, (1.0 - smoothstep(0.0, 0.012, abs(fx - 0.14))) * step(0.09, UV.y) * near);
		base *= 0.92 + 0.12 * n;
		rough = 0.5;
	} else if (mode == 11) {         // sailcloth
		float w = 0.5 + 0.5 * sin(lp.x * 420.0) * sin(lp.z * 420.0 + lp.y * 420.0);
		base *= 0.95 + 0.05 * w * (1.0 - smoothstep(0.001, 0.004, px));
		base *= 0.93 + 0.1 * n;
		emit = base * 0.12 * (1.0 - night);
		rough = 0.95;
		spec = 0.2;
	} else if (mode == 12) {
		float b = n3(lp * 24.0);
		base *= 0.55 + 0.9 * b;
		NORMAL = lift(NORMAL, pv, b * 0.02 * near);
		rough = 0.7;
	} else if (mode == 13) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float up = smoothstep(-0.08, 0.1, r.y);
		emit = mix(vec3(0.16, 0.15, 0.13), mix(vec3(0.85, 0.9, 0.95), vec3(0.3, 0.5, 0.72), smoothstep(0.0, 0.9, r.y)), up) * 0.55 * (1.0 - 0.8 * night);
		base *= 0.4;
		metal = 0.5;
		rough = 0.16;
		spec = 0.8;
	} else if (mode == 14) {
		emit = base * (0.35 + 0.25 * night);
		base *= 0.6;
		rough = 0.35;
	} else if (mode == 16 || mode == 17) {   // little glass tiles
		vec2 w = mode == 17 ? lp.xz : UV;
		vec2 q = w / 0.075;
		float aa = clamp(length(fwidth(q)), 0.02, 2.0);
		float det = 1.0 - smoothstep(0.35, 1.1, aa);
		vec2 c = floor(q);
		vec2 mid = (c + 0.5) * 0.075;
		vec2 at = mix(w, mid, det) / (mode == 17 && tag > 0.0 ? tag : 1.0);   // (a picture made of whole tiles; tag: how big it is, 0: 1)
		float r1 = h2(c + 200.0);
		vec3 col = t1 * mix(0.78, 1.2, mix(0.5, r1, det));
		col = mix(col, t0, step(0.9, r1) * det * 0.6);
		if (mode == 17) {
			float soft = 0.03;
			vec2 h = at - vec2(-2.35, 0.1);     // the halo
			float dh = length(h * vec2(1.0, 1.28));
			float rays = step(0.5, fract(atan(h.y * 1.28, h.x) / 6.2831853 * 16.0)) * step(1.12, dh) * step(dh, 1.42);
			col = mix(col, t3, ring(dh, 0.86, 0.15, soft));
			col = mix(col, t0, ring(dh, 0.62, 0.05, soft));
			col = mix(col, t3, rays * 0.9);
			vec2 f = at - vec2(2.35, 0.1);      // the pitchfork
			float df = seg(f, vec2(0.0, 1.45), vec2(0.0, -1.15)) - 0.02;
			df = min(df, abs(length(f - vec2(0.0, -0.45)) - 0.58) + (f.y < -0.45 ? 9.0 : 0.0));
			df = min(df, seg(f, vec2(-0.58, -0.45), vec2(-0.58, -1.0)));
			df = min(df, seg(f, vec2(0.58, -0.45), vec2(0.58, -1.0)));
			vec2 b0 = abs(vec2(mod(f.x + 0.29, 0.58) - 0.29, f.y + (abs(f.x) < 0.29 ? 1.22 : 1.07)));
			df = min(df, abs(f.x) < 0.85 ? b0.x * 0.85 + b0.y * 0.6 - 0.07 : 9.0);
			col = mix(col, t2, 1.0 - smoothstep(0.075, 0.075 + soft, df));
			float wave = abs(at.y - 0.12 * sin(at.x * 4.0) - 0.0);
			col = mix(col, t0, (1.0 - smoothstep(0.04, 0.07, wave)) * step(abs(at.x), 1.0));
		}
		vec2 p = abs(fract(q) - 0.5);
		col = mix(col, t0 * 0.7, smoothstep(0.43, 0.47, max(p.x, p.y)) * det * 0.55);
		base = col * base;
		float l = mode == 16 && tag > 0.5 ? 0.0 : caustic(mode == 17 ? lp.xz : vec2(UV.x, UV.y * 2.0));   // (tag 1: a wall with no water at it)
		emit = mix(base * l * 0.75, vec3(0.75, 0.16, 0.01) * l * 0.8, hot) * (1.0 - 0.8 * night * (1.0 - hot));
		rough = 0.25;
	} else if (mode == 18) {         // rim stones 0.8 m long
		float u = UV.x / 0.8;
		float aa = clamp(fwidth(u), 0.002, 0.5);
		float j = abs(fract(u) - 0.5);
		float b = n3(lp * 13.0);
		base *= 0.86 + 0.16 * h2(vec2(floor(u) + 5.0, 3.0)) * 0.7 + 0.08 * n + 0.07 * (b - 0.5) * near;
		base *= mix(1.0, 0.55, smoothstep(0.49 - aa, 0.496, j) * (1.0 - smoothstep(0.02, 0.09, aa)));
		NORMAL = lift(NORMAL, pv, b * 0.0015 * near);
		rough = 0.66;
	} else if (mode == 19) {         // roof tiles
		float v = UV.y / 0.3;
		float aa = clamp(fwidth(v), 0.01, 0.6);
		float f = fract(v);
		base *= 0.82 + 0.3 * h2(vec2(floor(v) * 7.0 + tag, floor(tag) + 3.0));
		base *= mix(1.0, 0.55, (1.0 - smoothstep(0.0, 0.1 + aa, f)) * (1.0 - smoothstep(0.2, 0.6, aa)));
		base *= 0.9 + 0.14 * n;
		rough = 0.7;
	} else if (mode == 20) {
		float f = sin(UV.y * 60.0 + n * 2.0);
		base *= 0.86 + 0.14 * f * near;
		NORMAL = lift(NORMAL, pv, f * 0.003 * near);
		rough = 0.35;
		spec = 0.55;
"""
const SOLID_PAINT := """	} else {                          // paint, a little worn
		base *= 0.95 + 0.07 * n;
		rough = 0.42;
	}
	if (room > 0.0) {               // the lobby: less blue sky, warm light thrown back by the sunny floor
		float d = length(max(abs(lp.xz) - vec2(1.7, 1.0), vec2(0.0)));
		float in_r = (1.0 - smoothstep(3.14, 3.58, d)) * step(0.29, lp.y) * (1.0 - step(3.225, lp.y)) * room;
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		AO = 1.0 - 0.42 * in_r;
		emit += base * vec3(0.4, 0.235, 0.085) * in_r * (0.9 - 0.18 * wn.y) * (1.0 - 0.8 * night);
	}
"""
const SOLID_END := """	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;
}
"""
const SOLID := SOLID_MODES + SOLID_PAINT + SOLID_END

# The pool's surface: clear, a little bluer where you look along it, rings running slowly through each other.
const WATER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;
varying vec3 lp;
""" + CH._NOISE + """
void vertex() {
	lp = VERTEX;
}
float swell(vec2 p) {
	float t = TIME;
	float h = n3(vec3(p * 1.7, t * 0.35)) * 0.6 + n3(vec3(p * 3.9 + 5.0, t * 0.55)) * 0.3;
	return h + 0.1 * n3(vec3(p * 8.5 - 3.0, t * 0.8));
}
void fragment() {
	vec2 p = lp.xz;
	float fade = 1.0 - smoothstep(0.03, 0.16, length(fwidth(p)));
	float e = 0.05;
	float h = swell(p);
	vec2 g = vec2(swell(p + vec2(e, 0.0)) - h, swell(p + vec2(0.0, e)) - h) / e * 0.075 * mix(0.35, 1.0, fade);
	vec3 up = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 sky = mix(vec3(0.62, 0.86, 0.93), vec3(0.1, 0.42, 0.74), smoothstep(0.05, 0.8, r.y));
	ALBEDO = vec3(0.01, 0.34, 0.4);
	EMISSION = sky * f * 0.6;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	ALPHA = clamp(0.2 + f * 0.5, 0.0, 0.62);
}
"""

# The hellish one: thin lava, dark skin drifting on it. What stands in it still shows through.
const LAVA := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;
varying vec3 lp;
""" + CH._NOISE + """
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec2 p = lp.xz;
	float t = TIME * 0.09;
	vec2 w = p + vec2(n3(vec3(p * 0.9, t)), n3(vec3(p * 0.9 + 9.0, t))) * 1.3;
	float a = n3(vec3(w * 1.5 + t, t * 1.3));
	float b = n3(vec3(w * 4.2 - t, t * 1.7 + 4.0));
	float k = a * 0.68 + b * 0.32;
	float vein = 1.0 - smoothstep(0.0, 0.11, abs(k - 0.5));
	float skin = smoothstep(0.5, 0.62, k);
	vec3 hot = mix(vec3(0.6, 0.055, 0.0), vec3(1.0, 0.3, 0.012), vein);
	ALBEDO = mix(vec3(0.3, 0.05, 0.01), vec3(0.035, 0.022, 0.02), skin);
	EMISSION = hot * mix(0.85, 0.1, skin * (1.0 - vein * 0.8));
	ROUGHNESS = mix(0.35, 0.8, skin);
	ALPHA = mix(0.86, 0.94, skin);
}
"""
