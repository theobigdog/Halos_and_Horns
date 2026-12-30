# Finish, second round, batch 19 (Dec 24), the built things: looks that fell behind the first one. The old files keep the kinds, the
# shapes, sizes and collision:
#   wood(bucket), WoodKit     gallows_stocks.gd's other woods: "char" (look 1), "white" (look 2) and "vtimber" (look 3)
#   modern(k, P)              pearly_checkpoint.gd's look 1, the glass and chrome customs hall
#   paint(node, look, color)  a building painted another color in Creative: its painted parts take it, the rest stays as it is
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FineShaders = preload("res://scripts/fine_shaders.gd")

static var _cache := {}


# ---------------------------------------------------------------- the gallows' woods

# The playground kit, telling the shader more about every board: UV2.x 1 on a face, 0 on its rounded edges; UV2.y where the middle of the
# board lies across the grain (and so a number of its own); a sawn end's UVs lie flat on it, 100 added.
class WoodKit extends "res://scripts/playground.gd".Kit:
	var pane := false      # a sheet of glass: its narrow sides count as edges too

	func tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, ua = null, ub = null, uc = null) -> void:
		if not grain_on:
			s.set_uv2(Vector2(1.0, 0.0))
			super.tri(s, a, b, c, col, out, ua, ub, uc)
			return
		var long := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		var thin := (b - a).cross(c - a).length() / maxf(long, 0.0001) < 0.0175 and (pane or out.length() > 1.2)      # (cbox gives a slanting edge both its faces' directions)
		s.set_uv2(Vector2(0.0 if thin else 1.0, g_off.y))
		if ua == null and absf(out.normalized().dot(g_l)) > 0.8:
			var x := g_l.cross(Vector3.UP if absf(g_l.y) < 0.9 else Vector3.RIGHT).normalized()
			var y := g_l.cross(x)
			ua = Vector2(100.0 + (a - g_c).dot(x), (a - g_c).dot(y))
			ub = Vector2(100.0 + (b - g_c).dot(x), (b - g_c).dot(y))
			uc = Vector2(100.0 + (c - g_c).dot(x), (c - g_c).dot(y))
		super.tri(s, a, b, c, col, out, ua, ub, uc)


# One timber, three lives. mode 0: old oak, dark, dressed with an adze, its rings wide and narrow, cracked with drying (look 3, "Medieval").
# mode 1: the same burnt: the char split into scales, long along the grain, and where a bough still holds its heat the splits between
# them glow, one running into the next. mode 2: limewashed, brushed on thin: the grain stands through it, and hands, boots and corners
# have worn it down to the wood. UV metres along and across the grain (UV.x over 50: a sawn end), UV2 as WoodKit writes it.
const WOOD := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
varying flat float own;   // (the middle of the board, one number for all of it: a smooth one is rounded per pixel, and its dice would speckle)
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; own = UV2.y; }
float seen(float f, float w) { return 1.0 - smoothstep(0.22, 0.8, f * w); }
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-14) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float det = dot(t, r1);
	if (abs(det) < 1e-9) { return nn; }
	return normalize(nn - (g.x * r1 + g.y * r2) / det);
}
// where a board was cut out of its log: how far from the heart, in rings. (A plank's rings run wide in the middle and close at its sides,
// and close to a point where the log bent.)
float rings(vec2 q, float mid, float sd) {
	float v = q.y - mid;
	float off = (h3(vec3(sd, 1.0, 2.0)) - 0.5) * 0.13;
	float deep = 0.012 + 0.062 * n3(vec3(q.x * 0.62, sd, 1.0)) + 0.012 * n3(vec3(q.x * 2.3, sd, 2.0));
	float kx = floor(q.x / 0.62 + h3(vec3(sd, 4.0, 1.0)));
	vec2 kp = vec2((kx + 0.25 + 0.5 * h3(vec3(kx, sd, 3.0)) - h3(vec3(sd, 4.0, 1.0))) * 0.62, mid + (h3(vec3(kx, sd, 5.0)) - 0.5) * 0.12);
	float kd = length((q - kp) * vec2(0.55, 1.0));
	float knot = step(0.56, h3(vec3(kx, sd, 9.0))) * exp(-kd * kd / 0.0007);
	float r = length(vec2(v - off, deep)) + 0.0045 * n3(vec3(q.x * 1.6, q.y * 17.0, sd)) + 0.014 * knot;
	return r * 150.0 + 1.7 * n3(vec3(r * 46.0, sd, 3.0));
}
float knots(vec2 q, float mid, float sd) {
	float kx = floor(q.x / 0.62 + h3(vec3(sd, 4.0, 1.0)));
	vec2 kp = vec2((kx + 0.25 + 0.5 * h3(vec3(kx, sd, 3.0)) - h3(vec3(sd, 4.0, 1.0))) * 0.62, mid + (h3(vec3(kx, sd, 5.0)) - 0.5) * 0.12);
	return step(0.56, h3(vec3(kx, sd, 9.0))) * (1.0 - smoothstep(0.55, 1.05, length((q - kp) * vec2(0.55, 1.0)) / (0.008 + 0.007 * h3(vec3(kx, sd, 7.0)))));
}
// the cracks a big timber dries with: a few, long, running with the grain, closing to nothing at both ends
float checks(vec2 q, float sd, float w) {
	float ck = 0.0;
	for (int k = 0; k < 2; k++) {
		float wide = k == 0 ? 0.067 : 0.041;
		float len = k == 0 ? 0.86 : 0.47;
		float row = floor(q.y / wide);
		float x = q.x / len + h3(vec3(row, sd, 3.0 + float(k))) * 7.0;
		vec3 id = vec3(row + 11.0, floor(x), sd + float(k) * 17.0);
		float t = (fract(x) - 0.5) / mix(0.18, 0.47, h3(id + 1.7));
		float at = mix(0.25, 0.75, h3(id + 4.1)) * wide + 0.007 * (n3(vec3(q.x * 7.0, row, sd)) - 0.5);
		float open = mix(0.0007, k == 0 ? 0.0032 : 0.0017, h3(id + 8.3)) * max(1.0 - t * t, 0.0);
		float here = step(k == 0 ? 0.3 : 0.58, h3(id)) * step(abs(t), 1.0) * smoothstep(0.0, 0.0004, open);
		ck = max(ck, here * (1.0 - smoothstep(open * 0.5, open + w, abs(q.y - row * wide - at))) * min(1.0, open / (w * 0.35 + 0.00001)));
	}
	return ck;
}
float adze(vec2 q, float sd) {      // shallow scoops, one overlapping the next, down the length of it
	float x = q.x * 7.5 + 0.8 * n3(vec3(q.x * 2.0, q.y * 9.0, sd));
	float cell = floor(x);
	float f = fract(x);
	float across = q.y * 11.0 + h3(vec3(cell, sd, 2.0)) * 3.0;
	return (1.0 - f) * f * 2.6 * (0.55 + 0.45 * sin(across * 1.7 + cell));
}
// burnt wood's scales: x how deep in a split between two (1: right in it), y that scale's own number
vec2 scales(vec2 q, float sd) {
	vec2 p = vec2(q.x * 10.0 + 1.3 * n3(vec3(q * vec2(4.0, 9.0), sd)), q.y * 23.0 + 1.1 * n3(vec3(q * vec2(4.0, 11.0), sd + 4.0)));
	vec2 c = floor(p);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = c + vec2(float(x), float(y));
			vec2 o = g + 0.5 + 0.9 * (vec2(h3(vec3(g, sd)), h3(vec3(g, sd + 7.0))) - 0.5) - p;
			float d = max(abs(o.x) * 0.94, abs(o.y)) * 0.6 + length(o) * 0.45;      // (half square: charred wood breaks in blocks)
			if (d < d1) { d2 = d1; d1 = d; id = h3(vec3(g, sd + 11.0)); } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d2 - d1, id);
}
float limed(vec2 q, float mid, float sd, float arris, float worn, float w) {     // how much of the lime is left (0 bare wood, 1 a thick coat)
	float yr = pow(0.5 + 0.5 * sin(rings(q, mid, sd) * 6.28318), 2.0) * seen(120.0, w);
	float brush = n3(vec3(q.x * 3.2, q.y * 190.0, sd)) * 0.6 + n3(vec3(q.x * 7.0, q.y * 430.0, sd + 2.0)) * 0.4;
	brush = mix(0.5, brush, seen(190.0, w));
	float big = fb(vec3(q.x * 2.1, q.y * 8.0, sd + 5.0));
	float chip = n3(vec3(q.x * 13.0, q.y * 46.0, sd + 8.0)) * 0.6 + n3(vec3(q.x * 34.0, q.y * 120.0, sd + 9.0)) * 0.4;
	return 1.12 + 0.55 * (brush - 0.5) + 1.5 * (big - 0.5) - 0.42 * yr - 0.75 * (chip - 0.3) - 0.75 * arris - 0.7 * worn;
}
float high(vec2 q, float mid, float sd, float arris, float worn, float w) {
	float ck = checks(q, sd, w);
	float yr = pow(0.5 + 0.5 * sin(rings(q, mid, sd) * 6.28318), 2.0) * seen(120.0, w);
	float fib = n3(vec3(q.x * 9.0, q.y * 420.0, sd)) * seen(420.0, w);
	float h = -yr * 0.00045 + fib * 0.00025 + adze(q, sd) * 0.0011 - ck * 0.0024;
	if (mode == 1) {
		vec2 s = scales(q, sd);
		h = smoothstep(0.0, 0.42, s.x) * 0.0042 + s.y * 0.0008 + n3(vec3(q.x * 26.0, q.y * 190.0, sd)) * 0.0006 * seen(190.0, w);
	} else if (mode == 2) {
		float l = limed(q, mid, sd, arris, worn, w);
		h = mix(h, h * 0.45 + 0.00075 + 0.0004 * n3(vec3(q.x * 4.0, q.y * 190.0, sd)) * seen(190.0, w), smoothstep(0.38, 0.5, l));
	}
	return h;
}
void fragment() {
	vec2 q = UV;
	float mid = own;
	float sd = floor(own * 40.0) * 1.37 + 3.0;
	float arris = 1.0 - UV2.x;
	float w = max(length(dFdx(UV)), length(dFdy(UV))) + 1e-6;
	vec3 base = COLOR.rgb;
	vec3 col;
	float rough = 0.86;
	float spec = 0.22;
	vec3 emit = vec3(0.0);
	bool end = q.x > 50.0;
	vec2 e = q - vec2(100.0, 0.0);
	float tread = smoothstep(0.75, 0.95, ln.y) * smoothstep(0.3, 0.62, fb(vec3(lp.xz * 1.7, 3.0)) + 0.1);     // (where boots have been)
	float worn = max(tread, 0.8 * smoothstep(0.3, 0.02, lp.y) * n3(vec3(lp.xz * 9.0, 2.0)));
	// the bare wood
	float yr;
	float ck;
	float tone = fb(vec3(q.x * 0.8, q.y * 6.0, sd + 11.0));
	if (end) {
		float r = length(e + vec2(h3(vec3(sd, 1.0, 1.0)) - 0.5, 0.35 + 0.4 * h3(vec3(sd, 2.0, 2.0))) * 0.11) + 0.004 * n3(vec3(e * 40.0, sd));
		yr = pow(0.5 + 0.5 * sin(r * 900.0 + 2.0 * n3(vec3(r * 90.0, sd, 1.0))), 1.6) * seen(140.0, w);
		float a = atan(e.y, e.x) * 1.114 + sd;
		ck = (1.0 - smoothstep(0.0, 0.0022 + w, abs(fract(a + 0.05 * n3(vec3(e * 60.0, sd))) - 0.5) * length(e) * 0.9)) * step(0.45, h3(vec3(floor(a), sd, 4.0))) * smoothstep(0.09, 0.03, length(e));
		col = base * (0.62 + 0.3 * (1.0 - yr) + 0.2 * n3(vec3(e * 70.0, sd)));
	} else {
		float f = rings(q, mid, sd);
		yr = pow(0.5 + 0.5 * sin(f * 6.28318), 2.2) * seen(120.0, w);
		float fib = mix(0.5, n3(vec3(q.x * 7.0, q.y * 380.0, sd)), seen(380.0, w));
		float pore = smoothstep(0.6, 0.82, n3(vec3(q.x * 24.0, q.y * 330.0, sd + 5.0))) * seen(330.0, w) * (0.35 + 0.65 * yr);
		ck = checks(q, sd, w);
		col = base * (0.98 + 0.55 * (tone - 0.5) - 0.3 * yr + 0.24 * (fib - 0.5));
		col = mix(col, col * vec3(0.8, 0.7, 0.62), yr * 0.45);
		col *= 1.0 - 0.45 * pore;
		col = mix(col, base * vec3(0.42, 0.34, 0.29), knots(q, mid, sd) * 0.85);
	}
	col = mix(col, vec3(dot(col, vec3(0.33, 0.42, 0.25))) * vec3(1.12, 1.1, 1.05), 0.35 * smoothstep(0.42, 0.7, tone) + 0.25 * smoothstep(0.5, 1.0, ln.y));   // (gone gray where the weather gets at it)
	float rub = arris * smoothstep(0.28, 0.6, n3(vec3(lp * 34.0)) + 0.12);
	if (mode == 0) {
		col = mix(col, col * 1.28 + vec3(0.045, 0.036, 0.026), rub * 0.8);
		col *= 1.0 - 0.3 * worn * smoothstep(0.95, 0.4, abs(ln.y));
		col = mix(col, base * 0.2, ck * 0.92);
		rough = 0.8 - 0.1 * rub;
	} else if (mode == 1) {
		vec2 s = scales(end ? e * vec2(1.7, 1.0) + sd : q, sd);
		float split = 1.0 - smoothstep(0.03, 0.17, s.x);
		float wide = 1.0 - smoothstep(0.0, 0.42, s.x);
		float fine = n3(vec3(q.x * 26.0, q.y * 190.0, sd));
		float vis = seen(13.0, w);
		vec3 coal = base * (0.62 + 0.55 * s.y + 0.35 * (fine - 0.5));
		coal = mix(coal, vec3(0.44, 0.42, 0.4), 0.42 * smoothstep(0.5, 0.85, n3(lp * 26.0) * 0.6 + 0.3 * fine + 0.35 * arris + 0.12 * max(ln.y, 0.0)));      // (ash)
		col = mix(coal, vec3(0.02, 0.016, 0.014), split * 0.9 * vis);
		rough = 0.62 + 0.3 * split - 0.14 * s.y;
		spec = 0.38;
		// where it still holds its heat: whole stretches of it, so the light runs on from split to split
		float heat = smoothstep(0.5, 0.82, fb(vec3(lp.x * 1.5 + 4.0, lp.y * 1.3, lp.z * 1.5)) + 0.3 * (fb(lp * 5.0) - 0.5)) * clamp((1.0 - COLOR.a) * 2.4, 0.0, 1.0);
		float breathe = 0.86 + 0.14 * sin(TIME * 1.26 + lp.x * 1.7 + lp.y * 2.3);
		float deep = heat * (0.35 + 0.65 * n3(lp * 23.0));      // (a split glows by how deep it goes: here wide, there a thread, never finer than a pixel)
		float core = 1.0 - smoothstep(0.02 + 0.1 * deep, 0.05 + 0.2 * deep + w * 16.0, s.x);
		vec3 hot = mix(vec3(0.55, 0.028, 0.003), vec3(1.0, 0.27, 0.03), smoothstep(0.5, 1.0, core * heat));
		emit = hot * heat * breathe * mix(0.13, core * 0.62 + wide * wide * 0.12, vis);
	} else {
		float l = limed(end ? e : q, end ? 0.0 : mid, sd, arris, worn, w) - (end ? 0.25 : 0.0);
		float coat = smoothstep(0.36, 0.5, l);
		float thick = smoothstep(0.45, 1.25, l);
		vec3 lime = mix(vec3(0.72, 0.7, 0.645), vec3(0.87, 0.86, 0.815), thick) * mix(vec3(1.0), base / vec3(0.94, 0.93, 0.89), 0.8);
		lime *= 0.94 + 0.12 * n3(vec3(q.x * 5.0, q.y * 60.0, sd + 3.0));
		lime = mix(lime, lime * vec3(0.9, 0.86, 0.76), 0.55 * smoothstep(0.5, 0.78, fb(lp * 1.9 + 7.0)));     // (yellowed)
		vec3 wood = col / max(base, vec3(0.05)) * vec3(0.47, 0.405, 0.335);
		col = mix(wood, mix(mix(wood, lime, 0.62), lime, thick), coat);
		col *= 1.0 - 0.18 * (1.0 - coat) * smoothstep(0.2, 0.36, l);      // (a shade under the edge of a flake)
		col = mix(col, vec3(0.17, 0.14, 0.115), ck * 0.85);
		rough = mix(0.84, 0.93, coat);
		spec = 0.15;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	vec2 hq = end ? e : q;
	float hm = end ? 0.0 : mid;
	float d = max(0.0009, w * 0.75);
	float h0 = high(hq, hm, sd, arris, worn, w);
	vec2 g = vec2(high(hq + vec2(d, 0.0), hm, sd, arris, worn, w) - h0, high(hq + vec2(0.0, d), hm, sd, arris, worn, w) - h0) / d;
	NORMAL = tip(NORMAL, VERTEX, UV, clamp(g, vec2(-1.6), vec2(1.6)));
}
"""

const WOODS := {"vtimber": 0, "char": 1, "white": 2}


static func wood(bucket: String) -> ShaderMaterial:
	var key := "wood_" + bucket
	if not _cache.has(key):
		if not _cache.has("wood_sh"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(WOOD.replace("NOISE", FineShaders.NOISE))
			_cache["wood_sh"] = sh
		var m := ShaderMaterial.new()
		m.shader = _cache["wood_sh"]
		m.set_shader_parameter("mode", WOODS[bucket])
		_cache[key] = m
	return _cache[key]


# ---------------------------------------------------------------- the Pearly Gates' modern look

# Stone, metal and glass of the customs hall. mode 0: slabs of veined white marble (UV metres up and across a slab; UV.y 0 at the joint two
# slabs share: they are one block sawn open, so the veins mirror there; alpha: which block); 1: honed blue-black granite; 2: the causeway,
# marble flags in a granite border with a brass line let in; 3: steel, brushed (alpha 0, along UV.x) or polished (alpha 1); 4: dark
# enamel under glass; 5: a woven belt (UV along and across it); 6: a screen, a halo on blue
const HALL := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
varying flat float own;   // (as in WOOD)
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; own = UV2.y; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// (little to reflect out here: a pale sky, a dark horizon, two bright spots in it)
float room(vec3 r, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, r.y);
	float hor = exp(-pow(abs((r.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(r.x, r.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, r.y);
	win += 0.6 * exp(-pow(abs((az - 1.9) / (0.22 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, r.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
vec3 marble(vec2 q, float sd, float w) {
	vec2 p = q + 0.22 * (vec2(n3(vec3(q * 2.3, sd)), n3(vec3(q * 2.3 + 9.0, sd + 3.0))) - 0.5) + 0.045 * (vec2(n3(vec3(q * 11.0, sd)), n3(vec3(q * 11.0, sd + 5.0))) - 0.5);
	float turn = 0.5 + 0.5 * h3(vec3(sd, 3.0, 1.0));
	vec2 dir = vec2(sin(turn), cos(turn));
	vec2 r = vec2(dot(p, dir), dot(p, vec2(-dir.y, dir.x)));
	float f = n3(vec3(r.x * 4.2, r.y * 0.9, sd + 5.0));
	float big = smoothstep(0.35, 0.62, n3(vec3(q * 1.6, sd + 8.0)));
	float line = abs(f - 0.5 + 0.05 * (n3(vec3(q * 26.0, sd + 2.0)) - 0.5));
	float v1 = (1.0 - smoothstep(0.004, 0.016 + 0.04 * big * n3(vec3(q * 5.0, sd + 4.0)) + w * 1.6, line)) * smoothstep(0.2, 0.45, n3(vec3(q * 2.1, sd + 17.0)));
	float halo = 1.0 - smoothstep(0.0, 0.13, line);
	float f2 = n3(vec3(r.x * 11.0 + 0.9 * r.y, r.y * 3.4, sd + 6.0));
	float v2 = (1.0 - smoothstep(0.0, 0.018 + w * 4.0, abs(f2 - 0.52 + 0.04 * (n3(vec3(q * 40.0, sd)) - 0.5)))) * smoothstep(0.42, 0.7, n3(vec3(q * 3.4, sd + 9.0)));
	float cloud = fb(vec3(q * 1.9, sd + 12.0));
	vec3 col = mix(vec3(0.8, 0.808, 0.822), vec3(0.905, 0.9, 0.885), smoothstep(0.25, 0.75, cloud));
	col = mix(col, vec3(0.7, 0.71, 0.74), halo * 0.4 * (0.3 + 0.7 * big));
	col = mix(col, vec3(0.75, 0.655, 0.5), smoothstep(0.35, 0.9, halo) * (1.0 - v1) * 0.4 * smoothstep(0.45, 0.7, n3(vec3(q * 2.7, sd + 15.0))));
	col = mix(col, vec3(0.47, 0.485, 0.525), v1 * (0.6 + 0.4 * big));
	col = mix(col, vec3(0.6, 0.615, 0.65), v2 * 0.6);
	return col;
}
vec3 granite(vec3 p, float w) {
	float a = n3(p * 170.0); float b = n3(p * 90.0 + 5.0); float c = n3(p * 260.0 + 11.0);
	float s = seen(150.0, w);
	vec3 col = vec3(0.17, 0.195, 0.25) * (0.86 + 0.28 * fb(p * 3.0));
	col = mix(col, vec3(0.44, 0.48, 0.56), smoothstep(0.7, 0.86, a) * 0.75 * s);
	col = mix(col, vec3(0.07, 0.08, 0.11), smoothstep(0.62, 0.8, b) * 0.6 * s);
	return mix(col, vec3(0.62, 0.6, 0.52), smoothstep(0.86, 0.95, c) * 0.6 * s);
}
void fragment() {
	vec2 q = UV.x > 50.0 ? UV - vec2(100.0, 0.0) : UV;
	float id = floor(COLOR.a * 255.0 + 0.5);
	float w = max(length(dFdx(lp)), length(dFdy(lp))) + 1e-6;
	vec3 nn = NORMAL;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	vec3 col = COLOR.rgb;
	float rough = 0.3;
	float metal = 0.0;
	float spec = 0.55;
	vec3 emit = vec3(0.0);
	if (mode == 0) {
		col = marble(vec2(q.x, abs(q.y)), id * 1.7, w) * mix(vec3(1.0), col, 0.9);
		rough = 0.24;
	} else if (mode == 1) {
		col = granite(lp, w) * 1.0;
		rough = 0.36;
	} else if (mode == 2) {
		if (ln.y > 0.5) {
			float ax = abs(lp.x);
			vec2 t = vec2(lp.x / 0.8 + 0.5, (lp.z + 2.4) / 1.0);
			vec2 cell = floor(t);
			vec2 f = (fract(t) - 0.5) * vec2(0.8, 1.0);
			float joint = min(0.4 - abs(f.x), 0.5 - abs(f.y));
			float sd = cell.x * 7.0 + cell.y * 13.0 + 40.0;
			vec2 u = mod(cell.x + cell.y, 2.0) < 0.5 ? f.yx : vec2(f.x, -f.y);
			col = marble(u + 2.0, sd, w) * (0.93 + 0.08 * h3(vec3(cell, 4.0))) * vec3(0.95, 0.95, 0.96);
			col = mix(col, vec3(0.42, 0.43, 0.46), (1.0 - smoothstep(0.0018, 0.0036 + w, joint)) * 0.85);
			float scuff = fb(vec3(lp.xz * vec2(2.4, 0.9), 2.0));
			col *= 1.0 - 0.07 * smoothstep(0.45, 0.75, scuff) * smoothstep(0.9, 0.2, ax);
			rough = 0.24 + 0.2 * smoothstep(0.4, 0.8, scuff);
			float rim = smoothstep(1.2 - w * 0.5, 1.2 + w * 0.5, ax);
			vec3 edge = granite(lp, w);
			edge = mix(edge, vec3(0.05), (1.0 - smoothstep(0.0015, 0.003 + w, 0.5 - abs(fract((lp.z + 2.4) * 0.5) - 0.5) * 1.0)) * 0.0);
			col = mix(col, edge, rim);
			float line = 1.0 - smoothstep(0.008, 0.008 + w, abs(ax - 1.205));
			col = mix(col, vec3(0.8, 0.63, 0.33) * mix(0.8, 1.1, room(rv, 0.2)), line);
			metal = 0.3 * line;
		} else {
			col = granite(lp, w);
		}
	} else if (mode == 3) {
		float al = COLOR.a;
		float br = n3(vec3(q.x * 16.0, q.y * 1100.0, 2.0)) * seen(1100.0, fwidth(q.y)) + n3(vec3(q.x * 5.0, q.y * 330.0, 4.0)) * seen(330.0, fwidth(q.y));
		br = 0.5 * br - 0.4;
		float mot = n3(lp * 7.0);
		vec3 swim = (vec3(n3(lp * 1.7 + 3.0), n3(lp * 1.9 + 11.0), n3(lp * 1.5 + 23.0)) - 0.5) * (0.5 - 0.3 * al) + (h3(vec3(floor(own * 50.0), 1.0, 2.0)) - 0.5) * 0.16;
		float rm = room(normalize(rv + swim + vec3(0.0, br * 0.9 * (1.0 - al), 0.0)), mix(0.3, 0.03, al) + 0.08 * mot);
		rm = mix(rm, max(rm, 0.7), 0.6 * (1.0 - al)) * (1.0 + 0.1 * (1.0 - al));
		col = pow(max(col, vec3(0.0)), vec3(2.2)) * rm * (0.98 + 0.4 * br * (1.0 - al));
		col = mix(col, vec3(0.86, 0.93, 1.0), fres * 0.3);
		col = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(0.4545));
		metal = 0.1 + 0.15 * al;
		rough = mix(0.36, 0.13, al) + 0.08 * mot;
		spec = 0.65;
	} else if (mode == 4) {
		float rm = room(rv, 0.05);
		col = col * (0.85 + 0.3 * smoothstep(-0.3, 0.5, q.y)) + vec3(0.10, 0.13, 0.18) * max(rm - 0.35, 0.0) * (0.35 + 1.6 * fres);
		rough = 0.08;
		spec = 0.7;
	} else if (mode == 5) {
		float s = seen(260.0, w);
		float tw = sin((q.x + q.y) * 1500.0) * sin((q.x - q.y) * 1500.0);
		col *= 1.0 + 0.14 * tw * s;
		col = mix(col, vec3(0.93, 0.95, 0.97), step(0.0165, abs(q.y)) * step(abs(q.y), 0.0205) * 0.85);
		rough = 0.85;
		spec = 0.2;
	} else {
		vec2 p = q;
		float r = length(vec2(p.x, p.y * 1.0));
		vec3 blue = mix(vec3(0.05, 0.13, 0.3), vec3(0.12, 0.3, 0.55), smoothstep(0.24, 0.0, r));
		float ring = 1.0 - smoothstep(0.006, 0.006 + w, abs(r - 0.062));
		float an = atan(p.y, p.x) / 6.28318 * 12.0;
		float ray = (1.0 - smoothstep(0.0022, 0.0022 + w, abs(fract(an) - 0.5) / 12.0 * 6.28318 * r)) * step(0.08, r) * step(r, 0.1 + 0.014 * mod(floor(an), 2.0));
		col = vec3(0.03, 0.05, 0.08);
		emit = pow(blue, vec3(2.2)) * 0.9 + vec3(0.6, 0.45, 0.2) * max(ring, ray) * 0.8;
		rough = 0.1;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;
}
"""

# The hall's glass: clear and faintly blue, greener at its sawn edges, etched where the pattern says (alpha: 0.1 a gate leaf, a great halo left
# clear in the frosting; 0.2 the balustrade, fine lines closing up downward; 0.3 the booth, two lines of dots at eye height)
const PANES := """
shader_type spatial;
render_mode diffuse_burley, cull_back, depth_draw_never;
NOISE
void fragment() {
	vec2 q = UV.x > 50.0 ? UV - vec2(100.0, 0.0) : UV;
	int kind = int(COLOR.a * 10.0 + 0.5);
	float w = max(length(dFdx(UV)), length(dFdy(UV))) + 1e-6;
	float edge = 1.0 - UV2.x;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float etch = 0.0;
	if (kind == 1) {
		vec2 p = q - vec2(0.19, 0.0);      // (the halo's middle: 1.75 m up)
		float r = length(p);
		float an = atan(p.y, p.x) / 6.28318 * 24.0;
		float ray = 1.0 - smoothstep(0.009, 0.009 + w, abs(fract(an) - 0.5) / 24.0 * 6.28318 * r);
		float long = 0.44 + 0.1 * mod(floor(an), 2.0);
		float clear = max((1.0 - smoothstep(0.27, 0.27 + w, r)), ray * smoothstep(0.375 - w, 0.375, r) * (1.0 - smoothstep(long, long + w, r)));
		etch = (1.0 - clear) * mix(0.95, 0.35, smoothstep(-1.2, 1.35, q.x));
	} else if (kind == 2) {
		float f = fract(q.x / 0.06);
		float fill = mix(0.92, 0.12, smoothstep(-0.4, 0.3, q.x));
		float s = 1.0 - smoothstep(0.25, 0.9, w / 0.06);
		etch = mix(fill, 1.0 - smoothstep(fill * 0.5, fill * 0.5 + w / 0.06, abs(f - 0.5)), s) * step(q.x, 0.33);
	} else {
		vec2 g = vec2(abs(q.x + 0.06) - 0.035, q.y) / 0.05;
		vec2 c = fract(g + 0.5) - 0.5;
		float row = step(abs(floor(g.x + 0.5)), 0.5);
		float s = 1.0 - smoothstep(0.25, 0.9, w / 0.05);
		etch = row * mix(0.3, 1.0 - smoothstep(0.28, 0.28 + w / 0.05, length(c)), s);
	}
	float sky = smoothstep(-0.2, 0.7, rv.y);
	vec3 refl = mix(vec3(0.3, 0.36, 0.42), vec3(0.8, 0.89, 0.97), sky);
	vec3 col = mix(vec3(0.62, 0.78, 0.86), refl, 0.35 + 0.65 * fres);
	col = mix(col, vec3(0.83, 0.89, 0.93), etch);
	col = mix(col, vec3(0.42, 0.7, 0.68), edge);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.06, 0.55, etch);
	SPECULAR = mix(0.65, 0.3, etch);
	ALPHA = clamp(mix(0.15 + 0.5 * fres, 0.74, etch) + 0.6 * edge, 0.0, 0.92);
}
"""

const HALL_MODES := {"h_marble": 0, "h_granite": 1, "h_floor": 2, "h_steel": 3, "h_enamel": 4, "h_belt": 5, "h_screen": 6}
const STEEL := Color(0.78, 0.8, 0.83, 0.0)
const CHROME := Color(0.9, 0.92, 0.94, 1.0)
const NAVY := Color(0.1, 0.14, 0.24)
const COOL := Color(0.75, 0.88, 1.0)
const SKY := Color("#86baec")
const SAGE := Color(0.34, 0.46, 0.28)


static func hall_mat(bucket: String) -> ShaderMaterial:
	if not _cache.has(bucket):
		var glass := bucket == "h_glass"
		var key := "glass_sh" if glass else "hall_sh"
		if not _cache.has(key):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of((PANES if glass else HALL).replace("NOISE", FineShaders.NOISE))
			_cache[key] = sh
		var m := ShaderMaterial.new()
		m.shader = _cache[key]
		if not glass:
			m.set_shader_parameter("mode", HALL_MODES[bucket])
		_cache[bucket] = m
	return _cache[bucket]


# Every material of the hall and of the gallows' woods (fx_warmup.gd compiles them before a round).
static func materials() -> Array:
	var out := []
	for b: String in WOODS:
		out.append(wood(b))
	for b: String in HALL_MODES:
		out.append(hall_mat(b))
	return out + [hall_mat("h_glass")]


# A box whose brushing, weave or etching runs along `along`, counted from `off` (metres).
static func _plate(k, part: String, c: Vector3, sz: Vector3, col: Color, along: Vector3, ch := 0.004, bas := Basis(), off := Vector2.ZERO) -> void:
	k.grain_on = true
	k.pane = part == "h_glass"
	k.g_c = c
	k.g_l = along
	k.g_off = off
	if ch > 0.0045:
		k.cbox(k.st(part), c, sz, ch, col, bas)
	else:      # (small enough that a rounded edge would never show)
		_bit(k, k.st(part), c, sz, col, bas)
	k.grain_on = false


# A plain box: six sides.
static func _bit(k, st: SurfaceTool, c: Vector3, sz: Vector3, col: Color, bas := Basis()) -> void:
	var ax := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3] * sz[(i + 1) % 3] * 0.5
		var v: Vector3 = ax[(i + 2) % 3] * sz[(i + 2) % 3] * 0.5
		for f: float in [-1.0, 1.0]:
			var m: Vector3 = c + ax[i] * sz[i] * 0.5 * f
			k.grp(st)
			k.quad(st, m - u - v, m + u - v, m + u + v, m - u + v, col, ax[i] * f)


# A slab of marble on a wall: middle, width, height, thickness, the way it faces, its block, and where on it (across, from its middle)
# lies the joint with its twin (none: 9).
static func _slab(k, c: Vector3, w: float, h: float, t: float, out: Vector3, block: int, joint := 9.0) -> void:
	var side := Vector3.UP.cross(out)
	var st: SurfaceTool = k.st("h_marble")
	var col := Color(1, 1, 1, float(block % 250 + 3) / 255.0)
	k.grain_on = true
	k.pane = false
	k.g_c = c
	k.g_l = Vector3.UP
	k.g_off = Vector2(0.0, joint)
	# its face, a fine bevel round it, its four sides; its back lies against the core
	var rim := func(e: float, z: float) -> Array:
		var a := side * (w * 0.5 - e)
		var b := Vector3.UP * (h * 0.5 - e)
		var o := c + out * z
		return [o - a - b, o + a - b, o + a + b, o - a + b]
	var f0: Array = rim.call(0.003, t * 0.5)
	var f1: Array = rim.call(0.0, t * 0.5 - 0.003)
	var f2: Array = rim.call(0.0, -t * 0.5)
	k.grp(st)
	k.quad(st, f0[0], f0[1], f0[2], f0[3], col, out)
	for i in 4:
		var j := (i + 1) % 4
		var away: Vector3 = [-Vector3.UP, side, Vector3.UP, -side][i]
		k.grp(st)
		k.quad(st, f0[i], f0[j], f1[j], f1[i], col, (away + out) * 0.9)
		k.grp(st)
		k.quad(st, f1[i], f1[j], f2[j], f2[i], col, away)
	k.grain_on = false


# A steel pin with a turned head, holding a slab or a plate.
static func _pin(k, at: Vector3, out: Vector3, r := 0.013) -> void:
	var y := out.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	k.lathe(k.st("h_steel"), [[r, 0.0, CHROME], [r, 0.005, null, true], [0.0, 0.0075]], 7, at - y * 0.001, Callable(), Basis(x, y, x.cross(y)))


# Slender rods up to a ring of light, so it stands on something.
static func _rods(k, at: Vector3, r: float, y0: float, y1: float, angles: Array) -> void:
	for a: float in angles:
		var p := at + Vector3(cos(a) * r, 0, sin(a) * r)
		k.bar(k.st("h_steel"), p + Vector3(0, y0, 0), p + Vector3(0, y1, 0), 0.008, CHROME, 6)


# The hall itself: the same places, sizes and collision as the plain boxes it replaces (pearly_checkpoint.gd, look 1).
static func modern(k, P: Dictionary) -> void:
	var pc = load("res://scripts/pearly_checkpoint.gd")
	_flags(k, P)
	for s: float in [-1.0, 1.0]:
		_pier(k, P, s)
		_leaf(k, P, s, pc)
		_wing(k, P, s)
	_girder(k, P, pc)
	_booth(k, P, Vector3(3.0, 0, 2.7), pc)
	var at := Vector3(0, 0.08, 0.95)
	_scanner(k, P, at)
	for s: float in [-1.0, 1.0]:
		var posts := [Vector3(s * 0.95, 0.08, 3.55), Vector3(s * 0.95, 0.08, 2.35)]
		for p: Vector3 in posts:
			_belt_post(k, p)
		_belt(k, posts[0], posts[1])
		_belt(k, posts[1], Vector3(s * 0.66, 0.08, at.z + 0.26))


static func _flags(k, P: Dictionary) -> void:
	k.cbox(k.st("h_floor"), Vector3(0, 0.04, 1.1), Vector3(2.9, 0.08, 7.0), 0.015, Color.WHITE)
	k.box_shape(Vector3(0, 0.04, 1.1), Vector3(2.9, 0.08, 7.0))
	for s: float in [-1.0, 1.0]:
		k.bar(k.st("gilt"), Vector3(s * 1.43, 0.068, -2.38), Vector3(s * 1.43, 0.068, 4.58), 0.022, P["metal"], 8)


static func _pier(k, P: Dictionary, s: float) -> void:
	var x := s * 2.05
	var o := Vector3(x, 0, 0)
	# a granite foot, a polished reveal over it
	k.cbox(k.st("h_granite"), o + Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 1.0), 0.012, Color.WHITE)
	_plate(k, "h_steel", o + Vector3(0, 0.115, 0), Vector3(0.9, 0.05, 0.9), CHROME, Vector3.RIGHT)
	k.box_shape(o + Vector3(0, 0.07, 0), Vector3(1.0, 0.14, 1.0))
	# the shaft: slabs hung on a dark core, a finger's gap between them, steel down the corners
	_bit(k, k.st("h_granite"), o + Vector3(0, 1.99, 0), Vector3(0.8, 3.7, 0.8), Color.WHITE)
	k.box_shape(o + Vector3(0, 1.99, 0), Vector3(0.86, 3.7, 0.86))
	var ys := [0.145, 1.07, 1.995, 2.92, 3.845]
	for i in 4:
		var y0: float = float(ys[i]) + 0.004
		var y1: float = float(ys[i + 1]) - 0.004
		var y := (y0 + y1) * 0.5
		var h := y1 - y0
		var id := i * 9 + (40 if s > 0.0 else 0)
		for f: float in [-1.0, 1.0]:
			var out := Vector3(0, 0, f)
			for e: float in [-1.0, 1.0]:      # (each side of the light one half of a block, so the veins open away from it)
				var side := Vector3.UP.cross(out)
				_slab(k, o + Vector3(0, y, f * 0.415) + side * e * 0.2375, 0.329, h, 0.03, out, id + int(f + 1.0), -e * 0.2375)
			_slab(k, o + Vector3(f * 0.415, y, 0), 0.804, h, 0.03, Vector3(f, 0, 0), id + 5 + int(f + 1.0))
			for py: float in [y0 + 0.07, y1 - 0.07]:
				for pz: float in [-0.33, 0.33]:
					_pin(k, o + Vector3(f * 0.43, py, pz), Vector3(f, 0, 0))
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_plate(k, "h_steel", o + Vector3(cx * 0.4165, 1.992, cz * 0.4165), Vector3(0.027, 3.7, 0.027), CHROME, Vector3.UP, 0.006)
	# the light up each face: opal tubes in a steel channel, a clip at every joint of the stone
	for f: float in [-1.0, 1.0]:
		_plate(k, "h_steel", o + Vector3(0, 1.95, f * 0.427), Vector3(0.13, 3.08, 0.03), STEEL, Vector3.UP)
		for e: float in [-1.0, 1.0]:
			_plate(k, "h_steel", o + Vector3(e * 0.0575, 1.95, f * 0.446), Vector3(0.015, 3.08, 0.026), CHROME, Vector3.UP)
		k.cbox(k.st(P["globe"]), o + Vector3(0, 1.95, f * 0.445), Vector3(0.07, 3.0, 0.03), 0.012, COOL)
		for y: float in [0.46, 1.07, 1.995, 2.92, 3.44]:
			_plate(k, "h_steel", o + Vector3(0, y, f * 0.45), Vector3(0.1, 0.03, 0.028), CHROME, Vector3.RIGHT)
	# the cap: a dark reveal, a polished plate, a brushed one let into it
	_bit(k, k.st("h_granite"), o + Vector3(0, 3.855, 0), Vector3(0.92, 0.036, 0.92), Color.WHITE)
	_plate(k, "h_steel", o + Vector3(0, 3.906, 0), Vector3(1.04, 0.078, 1.04), CHROME, Vector3.RIGHT, 0.014)
	_plate(k, "h_steel", o + Vector3(0, 3.95, 0), Vector3(0.94, 0.02, 0.94), STEEL, Vector3.RIGHT)
	k.box_shape(o + Vector3(0, 3.9, 0), Vector3(1.04, 0.12, 1.04))
	# its halo lamp, on three rods
	var at := o + Vector3(0, 3.96, 0)
	k.lathe(k.st("h_steel"), [[0.0, 0.0, CHROME], [0.2, 0.0, null, true], [0.2, 0.025, null, true], [0.185, 0.04, null, true], [0.07, 0.055], [0.06, 0.08, null, true], [0.0, 0.08]], 20, at)
	k.torus(k.st(P["globe"]), at + Vector3(0, 0.42, 0), Vector3.UP, 0.3, 0.04, COOL, 32, 8)
	k.torus(k.st("h_steel"), at + Vector3(0, 0.42, 0), Vector3.UP, 0.37, 0.022, CHROME, 32, 6)
	_rods(k, at, 0.37, -0.005, 0.42, [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0])
	k.cyl_shape(at + Vector3(0, 0.25, 0), 0.38, 0.5)


# A gate leaf: one great pane, frosted but for a halo left clear, held in a steel frame by four fittings.
static func _leaf(k, P: Dictionary, s: float, pc) -> void:
	var xf: Transform3D = pc._leaf_xf(s)
	var b := xf.basis
	var W := 1.5
	var y0 := 0.12
	var top := 3.0
	var mid := (y0 + top) * 0.5
	for u: float in [0.03, W - 0.03]:
		_plate(k, "h_steel", xf * Vector3(u, mid, 0), Vector3(0.06, top - y0, 0.06), STEEL, b.y, 0.008, b)
	for y: float in [y0 + 0.04, top - 0.04]:
		_plate(k, "h_steel", xf * Vector3(W * 0.5, y, 0), Vector3(W - 0.1, 0.08, 0.05), STEEL, b.x, 0.006, b)
	_plate(k, "h_glass", xf * Vector3(W * 0.5, mid, 0), Vector3(W - 0.09, top - y0 - 0.12, 0.016), Color(1, 1, 1, 0.1), b.y, 0.003, b)
	# polished beads that hold the pane, both sides
	for f: float in [-1.0, 1.0]:
		for u: float in [0.066, W - 0.066]:
			_plate(k, "h_steel", xf * Vector3(u, mid, f * 0.016), Vector3(0.014, top - y0 - 0.15, 0.014), CHROME, b.y, 0.003, b)
		for y: float in [y0 + 0.086, top - 0.086]:
			_plate(k, "h_steel", xf * Vector3(W * 0.5, y, f * 0.016), Vector3(W - 0.15, 0.014, 0.014), CHROME, b.x, 0.003, b)
		k.torus(k.st("gilt"), xf * Vector3(W * 0.5, 1.75, f * 0.014), b.z, 0.32, 0.014, P["metal"], 32, 5)
		for i in 4:
			var a := PI * 0.25 + PI * 0.5 * i
			_pin(k, xf * Vector3(W * 0.5 + cos(a) * 0.32, 1.75 + sin(a) * 0.32, f * 0.026), b.z * f, 0.017)
	# the pivots: a knuckle and a strap top and bottom
	for y: float in [0.45, 2.65]:
		_plate(k, "h_steel", xf * Vector3(0.065, y, 0), Vector3(0.14, 0.12, 0.07), CHROME, b.x, 0.008, b)
		k.bar(k.st("h_steel"), xf * Vector3(-0.005, y - 0.075, 0), xf * Vector3(-0.005, y + 0.075, 0), 0.026, CHROME, 10)
		for f: float in [-1.0, 1.0]:
			for u: float in [0.045, 0.105]:
				_pin(k, xf * Vector3(u, y, f * 0.035), b.z * f, 0.012)
	k.box_shape(xf * Vector3(W * 0.5, mid, 0), Vector3(W, top - y0, 0.07), b)


# A wing: a marble curb, panes standing in clamps between steel posts under a round rail, an end post with its own small halo.
static func _wing(k, P: Dictionary, s: float) -> void:
	var x0 := 2.05 + 0.43
	var x1 := 4.5
	var w := x1 - x0 + 0.06
	var cx := s * (x0 + x1) * 0.5
	k.cbox(k.st("h_granite"), Vector3(cx, 0.13, 0), Vector3(w, 0.26, 0.36), 0.006, Color.WHITE)
	for i in 3:
		var xa := lerpf(x0 - 0.03, x1 + 0.03, i / 3.0)
		var xb := lerpf(x0 - 0.03, x1 + 0.03, (i + 1) / 3.0)
		for f: float in [-1.0, 1.0]:
			_slab(k, Vector3(s * (xa + xb) * 0.5, 0.155, f * 0.19), xb - xa - 0.006, 0.19, 0.02, Vector3(0, 0, f), 90 + i * 3 + int(f) + int(s) * 7)
		_plate(k, "h_marble", Vector3(s * (xa + xb) * 0.5, 0.278, 0), Vector3(xb - xa - 0.006, 0.044, 0.42), Color(1, 1, 1, (110.0 + i * 3 + s) / 255.0), Vector3.RIGHT, 0.006, Basis(), Vector2(0, 5))
	k.box_shape(Vector3(cx, 0.15, 0), Vector3(w, 0.3, 0.42))
	# the end post
	var e := Vector3(s * 4.72, 0, 0)
	_bit(k, k.st("h_granite"), e + Vector3(0, 0.95, 0), Vector3(0.42, 1.9, 0.42), Color.WHITE)
	k.cbox(k.st("h_granite"), e + Vector3(0, 0.05, 0), Vector3(0.48, 0.1, 0.48), 0.008, Color.WHITE)
	for i in 4:
		var out := Vector3(1, 0, 0).rotated(Vector3.UP, PI * 0.5 * i)
		for j in 2:
			_slab(k, e + out * 0.22 + Vector3(0, 0.55 + 0.89 * j, 0), 0.4, 0.882, 0.02, out, 130 + i * 2 + j + int(s) * 9)
		var c := (out + out.rotated(Vector3.UP, PI * 0.5)) * 0.219
		_plate(k, "h_steel", e + c + Vector3(0, 1.0, 0), Vector3(0.022, 1.79, 0.022), CHROME, Vector3.UP, 0.005)
	k.box_shape(e + Vector3(0, 0.95, 0), Vector3(0.46, 1.9, 0.46))
	k.cbox(k.st("h_granite"), e + Vector3(0, 1.905, 0), Vector3(0.47, 0.03, 0.47), 0.003, Color.WHITE)
	_plate(k, "h_steel", e + Vector3(0, 1.945, 0), Vector3(0.52, 0.07, 0.52), CHROME, Vector3.RIGHT, 0.01)
	k.box_shape(e + Vector3(0, 1.94, 0), Vector3(0.52, 0.08, 0.52))
	k.torus(k.st(P["globe"]), e + Vector3(0, 2.16, 0), Vector3.UP, 0.15, 0.022, COOL, 24, 6)
	_rods(k, e, 0.15, 1.975, 2.16, [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0])
	# the balustrade
	for i in 3:
		var x := s * lerpf(x0 + 0.04, x1 - 0.04, i / 2.0)
		_plate(k, "h_steel", Vector3(x, 0.78, 0), Vector3(0.05, 0.96, 0.05), STEEL, Vector3.UP, 0.006)
		_plate(k, "h_steel", Vector3(x, 0.308, 0), Vector3(0.12, 0.016, 0.12), CHROME, Vector3.RIGHT)
		for f: float in [-1.0, 1.0]:
			_pin(k, Vector3(x + 0.043 * f, 0.316, 0.043), Vector3.UP, 0.009)
			_pin(k, Vector3(x + 0.043 * f, 0.316, -0.043), Vector3.UP, 0.009)
	for i in 2:
		var xa := lerpf(x0 + 0.04, x1 - 0.04, i / 2.0) + 0.04
		var xb := lerpf(x0 + 0.04, x1 - 0.04, (i + 1) / 2.0) - 0.04
		_plate(k, "h_glass", Vector3(s * (xa + xb) * 0.5, 0.78, 0), Vector3(xb - xa + 0.03, 0.86, 0.014), Color(1, 1, 1, 0.2), Vector3.UP, 0.003)
		for y: float in [0.5, 1.06]:
			for q: float in [xa - 0.002, xb + 0.002]:
				_plate(k, "h_steel", Vector3(s * q, y, 0), Vector3(0.05, 0.06, 0.034), CHROME, Vector3.UP, 0.008)
	k.bar(k.st("h_steel"), Vector3(s * x0, 1.29, 0), Vector3(s * (x1 - 0.02), 1.29, 0), 0.03, CHROME, 12)
	for x: float in [x0 + 0.012, x1 - 0.012]:       # (the rail's flanges on the stone)
		var ax := Basis(Vector3.UP, Vector3.RIGHT, Vector3.UP.cross(Vector3.RIGHT))
		k.lathe(k.st("h_steel"), [[0.0, -0.01, CHROME], [0.05, -0.01, null, true], [0.05, 0.01, null, true], [0.0, 0.01]], 14, Vector3(s * x, 1.29, 0), Callable(), ax)
	k.box_shape(Vector3(cx, 0.8, 0), Vector3(x1 - x0, 1.0, 0.08))


# The girder over the gate, the board on it and the great halo.
static func _girder(k, P: Dictionary, pc) -> void:
	var c := Vector3(0, 4.14, 0)
	_bit(k, k.st("h_granite"), c, Vector3(3.44, 0.3, 0.42), Color.WHITE)
	for y: float in [3.98, 4.3]:
		_plate(k, "h_steel", Vector3(0, y, 0), Vector3(3.5, 0.04, 0.5), CHROME, Vector3.RIGHT, 0.008)
	k.box_shape(c, Vector3(3.5, 0.36, 0.5))
	for f: float in [-1.0, 1.0]:
		for i in 7:
			var x := (i - 3) * 0.492
			_plate(k, "h_steel", Vector3(x, 4.14, f * 0.213), Vector3(0.462, 0.272, 0.02), STEEL, Vector3.RIGHT, 0.004, Basis(), Vector2(i * 1.7, i * 0.31))
			if i < 6:
				_plate(k, "h_steel", Vector3(x + 0.246, 4.14, f * 0.222), Vector3(0.02, 0.28, 0.036), CHROME, Vector3.UP, 0.004)
			for e: float in [-1.0, 1.0]:
				_pin(k, Vector3(x + e * 0.2, 4.14 + 0.105, f * 0.223), Vector3(0, 0, f), 0.012)
				_pin(k, Vector3(x + e * 0.2, 4.14 - 0.105, f * 0.223), Vector3(0, 0, f), 0.012)
	# lights in its underside, down onto the causeway
	for i in 5:
		var at := Vector3((i - 2) * 0.56, 3.96, 0)
		k.torus(k.st("h_steel"), at, Vector3.UP, 0.075, 0.012, CHROME, 18, 6)
		k.lathe(k.st(P["globe"]), [[0.0, -0.006, COOL], [0.07, -0.004], [0.07, 0.01]], 14, at)
	# the board: dark enamel in a polished bezel, a gilt line inside it
	k.cbox(k.st("h_enamel"), Vector3(0, 4.6, 0), Vector3(2.5, 0.56, 0.1), 0.012, NAVY)
	k.box_shape(Vector3(0, 4.6, 0), Vector3(2.5, 0.56, 0.1))
	_plate(k, "h_steel", Vector3(0, 4.6, 0), Vector3(2.58, 0.64, 0.07), STEEL, Vector3.RIGHT, 0.008)
	for e: float in [-1.0, 1.0]:
		_plate(k, "h_steel", Vector3(0, 4.6 + e * 0.293, 0), Vector3(2.6, 0.034, 0.124), CHROME, Vector3.RIGHT, 0.008)
		_plate(k, "h_steel", Vector3(e * 1.265, 4.6, 0), Vector3(0.034, 0.56, 0.12), CHROME, Vector3.UP, 0.008)
		_plate(k, "h_steel", Vector3(e * 0.95, 4.3, 0), Vector3(0.09, 0.09, 0.2), CHROME, Vector3.UP, 0.01)      # (its feet on the girder)
		for f: float in [-1.0, 1.0]:
			_bit(k, k.st("gilt"), Vector3(0, 4.6 + e * 0.225, f * 0.05), Vector3(2.36, 0.01, 0.008), P["metal"])
			_bit(k, k.st("gilt"), Vector3(e * 1.175, 4.6, f * 0.05), Vector3(0.01, 0.436, 0.0076), P["metal"])
	pc._letters(k, "gilt", "ARRIVALS", Transform3D(Basis(), Vector3(0, 4.595, 0.049)), 0.27, P["metal"])
	# (its back, seen from inside: a halo and its rays)
	k.torus(k.st("gilt"), Vector3(0, 4.6, -0.055), Vector3.BACK, 0.12, 0.012, P["metal"], 28, 6)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		_bit(k, k.st("gilt"), Vector3(0, 4.6, -0.051) + d * (0.17 if i % 2 else 0.18), Vector3(0.036 if i % 2 else 0.056, 0.008, 0.009), P["metal"], Basis(Vector3.BACK, a))
	var hc := Vector3(0, 5.35, 0)
	k.torus(k.st("h_steel"), hc, Vector3.BACK, 0.41, 0.025, CHROME, 40, 8)
	k.torus(k.st(P["globe"]), hc, Vector3.BACK, 0.34, 0.035, COOL, 36, 8)
	for i in 6:      # (clips between the two rings)
		var a := TAU * (i + 0.5) / 6.0
		_plate(k, "h_steel", hc + Vector3(cos(a), sin(a), 0) * 0.375, Vector3(0.05, 0.03, 0.08), CHROME, Vector3.BACK, 0.006, Basis(Vector3.BACK, a))
	k.lathe(k.st("h_steel"), [[0.0, 0.0, CHROME], [0.07, 0.0, null, true], [0.07, 0.014, null, true], [0.04, 0.026], [0.034, 0.05], [0.0, 0.05]], 14, Vector3(0, 4.905, 0))
	k.box_shape(hc, Vector3(0.8, 0.8, 0.1))


static func _booth(k, P: Dictionary, at: Vector3, pc) -> void:
	var w := 1.5
	var d := 1.6
	# the counter: marble on a granite plinth, a line of light under a steel top
	_bit(k, k.st("h_granite"), at + Vector3(0, 0.06, 0), Vector3(w - 0.08, 0.12, d - 0.08), Color.WHITE)
	_bit(k, k.st("h_granite"), at + Vector3(0, 0.54, 0), Vector3(w - 0.05, 0.9, d - 0.05), Color.WHITE)
	for i in 4:
		var out := Vector3(-1, 0, 0).rotated(Vector3.UP, PI * 0.5 * i)
		var side := Vector3.UP.cross(out)
		var wide := (d if i % 2 == 0 else w) - 0.05
		var reach := (w if i % 2 == 0 else d) * 0.5
		for e: float in [-1.0, 1.0]:
			_slab(k, at + out * (reach - 0.015) + side * e * wide * 0.25 + Vector3(0, 0.545, 0), wide * 0.5 - 0.005, 0.85, 0.03, out, 160 + i * 3, -e * wide * 0.25)
			for y: float in [0.19, 0.9]:
				_pin(k, at + out * reach + side * e * (wide * 0.5 - 0.06) + Vector3(0, y, 0), out)
		_plate(k, "h_steel", at + out * (reach - 0.013) + side * ((d if i % 2 == 0 else w) * 0.5 - 0.013) + Vector3(0, 0.545, 0), Vector3(0.026, 0.86, 0.026), CHROME, Vector3.UP, 0.006)
	k.cbox(k.st(P["globe"]), at + Vector3(0, 0.992, 0), Vector3(w - 0.035, 0.022, d - 0.035), 0.004, COOL)
	_plate(k, "h_steel", at + Vector3(0, 1.026, 0), Vector3(w, 0.048, d), STEEL, Vector3.BACK, 0.008)
	# the frame and its panes
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_plate(k, "h_steel", at + Vector3(cx * (w * 0.5 - 0.03), 1.65, cz * (d * 0.5 - 0.03)), Vector3(0.06, 1.2, 0.06), STEEL, Vector3.UP, 0.008)
	for e: float in [-1.0, 1.0]:
		for y: float in [1.068, 2.232]:
			_plate(k, "h_steel", at + Vector3(e * (w * 0.5 - 0.03), y, 0), Vector3(0.036, 0.036, d - 0.12), CHROME, Vector3.BACK)
			_plate(k, "h_steel", at + Vector3(0, y, e * (d * 0.5 - 0.03)), Vector3(w - 0.12, 0.036, 0.036), CHROME, Vector3.RIGHT)
		_plate(k, "h_glass", at + Vector3(e * (w * 0.5 - 0.03), 1.65, 0), Vector3(0.012, 1.14, d - 0.12), Color(1, 1, 1, 0.3), Vector3.UP, 0.002)
		_plate(k, "h_glass", at + Vector3(0, 1.65, e * (d * 0.5 - 0.03)), Vector3(w - 0.12, 1.14, 0.012), Color(1, 1, 1, 0.3), Vector3.UP, 0.002)
	# the speaking grille in the pane by the lane: a steel rose with its holes
	var g := at + Vector3(-w * 0.5 + 0.024, 1.6, 0)
	var bx := Basis(Vector3.UP, Vector3.LEFT, Vector3.UP.cross(Vector3.LEFT))
	k.lathe(k.st("h_steel"), [[0.085, -0.004, CHROME], [0.085, 0.01, null, true], [0.075, 0.015, STEEL, true], [0.0, 0.015]], 24, g, Callable(), bx)
	for ring: Vector2i in [Vector2i(0, 1), Vector2i(1, 6), Vector2i(2, 12)]:
		for i in ring.y:
			var a := TAU * i / ring.y
			var p := g + Vector3(-0.0152, sin(a) * 0.026 * ring.x, cos(a) * 0.026 * ring.x)
			k.lathe(k.st("h_enamel"), [[0.008, 0.0, Color(0.03, 0.035, 0.05)], [0.0, 0.0006, null, true]], 7, p, Callable(), bx)
	# behind the glass: the officer's screen, a lamp, a pair of ledgers, an orchid
	var t := at + Vector3(0, 1.05, 0)
	var sb := Basis(Vector3.UP, deg_to_rad(16.0))
	k.lathe(k.st("h_steel"), [[0.0, 0.0, CHROME], [0.1, 0.0, null, true], [0.1, 0.01, null, true], [0.02, 0.02], [0.014, 0.2], [0.0, 0.2]], 16, t + Vector3(-0.2, 0, 0.32))
	_plate(k, "h_steel", t + Vector3(-0.2, 0.3, 0.32), Vector3(0.022, 0.32, 0.5), STEEL, Vector3.UP, 0.008, sb)
	_plate(k, "h_screen", t + Vector3(-0.2, 0.3, 0.32) + sb.x * 0.0115, Vector3(0.003, 0.29, 0.47), Color.WHITE, sb.z, 0.0005, sb)
	k.torus(k.st("gilt"), t + Vector3(-0.2, 0.3, 0.32) - sb.x * 0.012, sb.x, 0.05, 0.005, P["metal"], 22, 5)
	k.lathe(k.st("h_steel"), [[0.0, 0.0, CHROME], [0.07, 0.0, null, true], [0.07, 0.012, null, true], [0.012, 0.02], [0.0, 0.02]], 14, t + Vector3(0.3, 0, -0.5))
	k.tube(k.st("h_steel"), [t + Vector3(0.3, 0.01, -0.5), t + Vector3(0.3, 0.3, -0.5), t + Vector3(0.27, 0.38, -0.47), t + Vector3(0.18, 0.41, -0.4)], 0.007, CHROME, 6)
	k.torus(k.st(P["globe"]), t + Vector3(0.14, 0.4, -0.37), Vector3(0.35, 1, 0.2), 0.055, 0.012, COOL, 18, 6)
	for i in 2:
		var bb := Basis(Vector3.UP, 0.3 - 0.45 * i)
		var bc := t + Vector3(0.36, 0.027 + 0.05 * i, 0.42)
		k.cbox(k.st("velvet"), bc, Vector3(0.22 - 0.02 * i, 0.048, 0.3 - 0.03 * i), 0.008, [Color(0.16, 0.24, 0.45), Color(0.62, 0.66, 0.74)][i], bb)
		k.cbox(k.st("paint"), bc + bb.x * 0.006, Vector3(0.216 - 0.02 * i, 0.034, 0.306 - 0.03 * i), 0.002, Color(0.9, 0.86, 0.76), bb)
	_orchid(k, t + Vector3(-0.3, 0, -0.42))
	# the roof: a steel deck, its edge a dark band between two bright lines, a lit ceiling
	_plate(k, "h_steel", at + Vector3(0, 2.32, 0), Vector3(w + 0.16, 0.14, d + 0.2), STEEL, Vector3.BACK, 0.012)
	_plate(k, "h_enamel", at + Vector3(0, 2.32, 0), Vector3(w + 0.2, 0.084, d + 0.24), NAVY, Vector3.BACK, 0.003)
	for e: float in [-1.0, 1.0]:
		_plate(k, "h_steel", at + Vector3(0, 2.32 + e * 0.048, 0), Vector3(w + 0.206, 0.014, d + 0.246), CHROME, Vector3.BACK, 0.004)
	for z: float in [-0.3, 0.3]:
		_plate(k, "h_steel", at + Vector3(0, 2.389, z), Vector3(w + 0.12, 0.01, 0.03), CHROME, Vector3.RIGHT)
	k.cbox(k.st(P["globe"]), at + Vector3(0, 2.247, 0), Vector3(w - 0.4, 0.016, d - 0.4), 0.004, COOL)
	pc._letters(k, "gilt", "CHECK-IN", Transform3D(Basis(Vector3.UP, -PI * 0.5), at + Vector3(-(w + 0.2) * 0.5 + 0.003, 2.32, 0)), 0.068, P["metal"])
	k.torus(k.st(P["globe"]), at + Vector3(0, 2.62, 0), Vector3.UP, 0.32, 0.03, COOL, 32, 6)
	k.lathe(k.st("h_steel"), [[0.0, 0.0, CHROME], [0.12, 0.0, null, true], [0.12, 0.03, null, true], [0.03, 0.06], [0.0, 0.06]], 16, at + Vector3(0, 2.389, 0))
	_rods(k, at, 0.32, 2.385, 2.62, [0.0, TAU / 3.0, TAU * 2.0 / 3.0])
	# the ledge by the lane, on three brackets
	var l := at + Vector3(-w * 0.5 - 0.15, 1.08, 0)
	_plate(k, "h_steel", l, Vector3(0.32, 0.04, 1.1), STEEL, Vector3.BACK, 0.012)
	for z: float in [-0.4, 0.0, 0.4]:
		_plate(k, "h_steel", l + Vector3(0.02, -0.032, z), Vector3(0.24, 0.026, 0.03), CHROME, Vector3.RIGHT)
		_plate(k, "h_steel", l + Vector3(0.143, -0.1, z), Vector3(0.016, 0.15, 0.03), CHROME, Vector3.UP)
	k.box_shape(l, Vector3(0.32, 0.04, 1.1))
	k.box_shape(at + Vector3(0, 1.2, 0), Vector3(w, 2.4, d))


# A white orchid in a glazed pot: strap leaves, two bowed stems, moths of petals along them.
static func _orchid(k, at: Vector3) -> void:
	k.lathe(k.st("pearl"), [[0.0, 0.0, Color(0.93, 0.93, 0.95)], [0.055, 0.0], [0.075, 0.05], [0.08, 0.12, null, true], [0.07, 0.12, null, true], [0.066, 0.1]], 16, at)
	k.lathe(k.st("paint"), [[0.068, 0.1, Color(0.32, 0.25, 0.2)], [0.0, 0.108]], 12, at)
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var pts := [at + Vector3(0, 0.1, 0), at + d * 0.09 + Vector3(0, 0.17, 0), at + d * 0.17 + Vector3(0, 0.12, 0)]
		var st: SurfaceTool = k.st("paint")
		k.grp(st)
		for f: float in [-1.0, 1.0]:      # (two faces, a hair apart)
			var u := Vector3(0, 0.0015 * f, 0)
			k.quad(st, pts[0] - side * 0.012 + u, pts[0] + side * 0.012 + u, pts[1] + side * 0.024 + u, pts[1] - side * 0.024 + u, SAGE, Vector3.UP * f - d * 0.4 * f)
			k.tri(st, pts[1] - side * 0.024 + u, pts[1] + side * 0.024 + u, pts[2] + u, SAGE.darkened(0.1), Vector3.UP * f + d * 0.3 * f)
	for j in 2:
		var a := 0.6 + 2.4 * j
		var d := Vector3(cos(a), 0, sin(a))
		var pts := []
		for i in 7:
			var q := i / 6.0
			pts.append(at + Vector3(0, 0.1 + (0.62 - 0.12 * j) * sin(q * 1.9) * 0.9, 0) + d * 0.26 * q * q)
		k.tube(k.st("paint"), pts, 0.004, Color(0.4, 0.44, 0.24), 5)
		for i in 4:
			var p: Vector3 = pts[3 + i] if i < 4 else pts[6]
			var out := (d + Vector3(0, 0.1, 0) + d.cross(Vector3.UP) * (0.8 if i % 2 else -0.8)).normalized()
			_moth(k, p + out * 0.012, out, 0.034 - 0.003 * i)


static func _moth(k, c: Vector3, out: Vector3, r: float) -> void:
	var x := Vector3.UP.cross(out).normalized()
	var y := out.cross(x)
	var st: SurfaceTool = k.st("pearl")
	for i in 5:
		var a := PI * 0.5 + TAU * i / 5.0
		var d := x * cos(a) + y * sin(a)
		var s := out.cross(d)
		var wide := 0.62 if i in [1, 4] else 0.4
		k.grp(st)
		for f: float in [-1.0, 1.0]:
			var u := out * 0.001 * f
			var tip := c + d * r + out * r * 0.12 + u
			var l := c + d * r * 0.55 + s * r * wide + u
			var g := c + d * r * 0.55 - s * r * wide + u
			k.tri(st, c + u, l, tip, Color(0.97, 0.95, 0.97), out * f)
			k.tri(st, c + u, tip, g, Color(0.97, 0.95, 0.97), out * f)
	k.blob(k.st("gilt"), c + out * r * 0.16, Vector3.ONE * r * 0.2, Color(0.96, 0.8, 0.42), 4, 6)


# The halo scanner: two steel gateposts faced with marble, their lights and lenses inside, a beam with its lamps, a halo on four rods.
static func _scanner(k, P: Dictionary, at: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		var o := at + Vector3(sx * 0.62, 0, 0)
		_plate(k, "h_steel", o + Vector3(0, 1.12, 0), Vector3(0.21, 2.2, 0.48), STEEL, Vector3.UP, 0.012)
		k.box_shape(o + Vector3(0, 1.12, 0), Vector3(0.24, 2.2, 0.5))
		k.cbox(k.st("h_granite"), o + Vector3(0, 0.022, 0), Vector3(0.3, 0.044, 0.56), 0.006, Color.WHITE)
		_plate(k, "h_steel", o + Vector3(0, 0.052, 0), Vector3(0.26, 0.02, 0.52), CHROME, Vector3.BACK)
		for j in 2:
			_slab(k, o + Vector3(sx * 0.11, 0.63 + 1.04 * j, 0), 0.43, 1.03, 0.02, Vector3(sx, 0, 0), 190 + j * 2 + int(sx))
			for z: float in [-0.18, 0.18]:
				for y: float in [-0.46, 0.46]:
					_pin(k, o + Vector3(sx * 0.12, 0.63 + 1.04 * j + y, z), Vector3(sx, 0, 0), 0.011)
		for f: float in [-1.0, 1.0]:        # (front and back: dark glass with a row of lenses)
			_plate(k, "h_enamel", o + Vector3(0, 1.2, f * 0.24), Vector3(0.1, 1.7, 0.012), NAVY, Vector3.UP, 0.003)
			for i in 5:
				var c := o + Vector3(0, 0.56 + 0.32 * i, f * 0.2465)
				var bz := Basis(Vector3.RIGHT, Vector3(0, 0, f), Vector3.RIGHT.cross(Vector3(0, 0, f)))
				k.lathe(k.st("h_steel"), [[0.027, -0.002, CHROME], [0.026, 0.004, null, true], [0.017, 0.002]], 10, c, Callable(), bz)
				k.lathe(k.st(P["globe"]), [[0.018, 0.001, SKY], [0.0, 0.005]], 8, c, Callable(), bz)
		# the light down the inside, in a channel, and two rows of small eyes beside it
		_plate(k, "h_enamel", o + Vector3(-sx * 0.105, 1.1, 0), Vector3(0.012, 1.86, 0.34), NAVY, Vector3.UP, 0.003)
		_plate(k, "h_steel", o + Vector3(-sx * 0.112, 1.1, 0), Vector3(0.016, 1.78, 0.13), CHROME, Vector3.UP, 0.004)
		k.cbox(k.st(P["globe"]), at + Vector3(sx * 0.497, 1.1, 0), Vector3(0.03, 1.7, 0.08), 0.01, SKY)
		for i in 7:
			for z: float in [-0.12, 0.12]:
				var bx := Basis(Vector3.UP, Vector3(-sx, 0, 0), Vector3.UP.cross(Vector3(-sx, 0, 0)))
				k.lathe(k.st("h_steel"), [[0.012, 0.0, CHROME], [0.009, 0.004], [0.0, 0.005]], 7, o + Vector3(-sx * 0.111, 0.35 + 0.25 * i, z), Callable(), bx)
	var b := at + Vector3(0, 2.33, 0)
	_plate(k, "h_steel", b, Vector3(1.48, 0.26, 0.5), STEEL, Vector3.RIGHT, 0.02)
	k.box_shape(b, Vector3(1.48, 0.26, 0.52))
	for y: float in [-0.095, 0.095]:
		_plate(k, "h_steel", b + Vector3(0, y, 0), Vector3(1.52, 0.022, 0.54), CHROME, Vector3.RIGHT, 0.006)
	for f: float in [-1.0, 1.0]:
		_plate(k, "h_enamel", b + Vector3(0, 0, f * 0.249), Vector3(1.24, 0.13, 0.014), NAVY, Vector3.RIGHT, 0.003)
		k.torus(k.st("gilt"), b + Vector3(0, 0, f * 0.258), Vector3.BACK, 0.038, 0.006, P["metal"], 22, 5)
		for i in 6:
			var x := (0.2 + 0.13 * (i % 3)) * (1.0 if i < 3 else -1.0)
			k.lathe(k.st(P["globe"]), [[0.018, 0.0, SKY], [0.013, 0.005], [0.0, 0.007]], 8, b + Vector3(x, 0, f * 0.2555), Callable(), Basis(Vector3.RIGHT, Vector3(0, 0, f), Vector3.RIGHT.cross(Vector3(0, 0, f))))
	k.torus(k.st(P["globe"]), at + Vector3(0, 2.62, 0), Vector3.UP, 0.32, 0.035, SKY, 32, 6)
	k.torus(k.st("gilt"), at + Vector3(0, 2.62, 0), Vector3.UP, 0.39, 0.02, P["metal"], 32, 6)
	_rods(k, at, 0.39, 2.45, 2.62, [0.4, PI - 0.4, PI + 0.4, TAU - 0.4])


static func _belt_post(k, at: Vector3) -> void:
	var st: SurfaceTool = k.st("h_steel")
	k.lathe(k.st("h_granite"), [[0.0, 0.0, Color.WHITE], [0.16, 0.0, null, true], [0.16, 0.012]], 20, at)
	k.lathe(st, [[0.16, 0.012, CHROME], [0.152, 0.02, null, true], [0.1, 0.034], [0.05, 0.046, null, true], [0.044, 0.07], [0.034, 0.078, null, true], [0.03, 0.078]], 20, at)
	k.bar(st, at + Vector3(0, 0.07, 0), at + Vector3(0, 0.845, 0), 0.03, STEEL.lerp(CHROME, 0.7), 14)
	k.lathe(st, [[0.03, 0.83, CHROME], [0.045, 0.84, null, true], [0.045, 0.866, null, true], [0.04, 0.87]], 14, at)
	k.lathe(k.st("h_enamel"), [[0.041, 0.868, NAVY], [0.041, 0.95]], 14, at)
	k.lathe(st, [[0.04, 0.945, CHROME], [0.045, 0.95, null, true], [0.045, 0.962], [0.036, 0.97, null, true], [0.0, 0.97]], 14, at)
	for a in 4:      # (the slots a belt clips into)
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, PI * 0.5 * a)
		_plate(k, "h_steel", at + d * 0.041 + Vector3(0, 0.92 - 0.011, 0), Vector3(0.012, 0.062, 0.024), CHROME, Vector3.UP, 0.003, Basis(d, Vector3.UP, d.cross(Vector3.UP)))
	k.cyl_shape(at + Vector3(0, 0.5, 0), 0.05, 1.0)
	k.cyl_shape(at + Vector3(0, 0.03, 0), 0.16, 0.06)


static func _belt(k, a: Vector3, b: Vector3) -> void:
	var pa := a + Vector3(0, 0.92, 0)
	var pb := b + Vector3(0, 0.92, 0)
	var dir := (pb - pa).normalized()
	pa += dir * 0.04
	var bas := Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP, dir)
	_plate(k, "h_belt", (pa + pb) * 0.5, Vector3(0.008, 0.05, pa.distance_to(pb)), SKY.darkened(0.12), dir, 0.002, bas)
	for p: Vector3 in [pa + dir * 0.02, pb - dir * 0.012]:
		_plate(k, "h_steel", p, Vector3(0.014, 0.058, 0.03), CHROME, Vector3.UP, 0.003, bas)
	k.box_shape((pa + pb) * 0.5 + Vector3(0, -0.06, 0), Vector3(0.05, 0.2, pa.distance_to(pb)), bas)


# ---------------------------------------------------------------- a building painted another color

# Creative's Color used to be multiplied over the whole model (Models.tint): stone, tiles, glass and all went one dark tone. A building with
# parts that are painted (or could be) takes it there, in its own shader, bricks, brush marks and peeling included; the rest keeps its own.
# Called at the end of tint() (by way of finish_land.gd `dress`). Every other model keeps the old way.
#   Town_body, Town_fine      a town front's walls; its joinery and awnings a deeper shade; white trim, stone, iron and roof stay
#   Plaster, m_plaster        a village house's plaster; a cottage's plank doors a deeper shade
#   Wood, Steel (water tower) the tank's staves (or its steel sheets): not the hoops, legs, ladder and roof
#   Stone (crypt)             a wash over the walls: not the plinth, the tiles or the door
static var _painted := {}


static func paint(node: Node, _look: int, color: Color) -> void:
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.has_meta("unpainted"):
			mi.mesh = mi.get_meta("unpainted")      # (another color over it, or back to its own)
		if color == Color.WHITE:
			continue
		var home := mi.get_parent()
		while home != null and home != node and not _rule(home):
			home = home.get_parent()
		var rule := _rule(home) if home != null else ""
		if rule == "":
			continue
		_own_tones(mi)
		var part := _part(rule, mi.name)
		if part == "planks" and String(home.name).begins_with("building_home"):
			part = "door"      # (elsewhere they are a mill's floors and a market's tables)
		if part == "":
			continue
		mi.set_meta("unpainted", mi.mesh)
		mi.mesh = _coated(mi.mesh, part, color)


# Which of the rules a model goes by (its root node carries its name).
static func _rule(n: Node) -> String:
	if n.has_node("Town_body"):
		return "town"
	if n.has_node("Plaster") or n.has_node("m_plaster"):
		return "village"
	if n.has_node("Steel") and String(n.name).begins_with("watertower"):
		return "tower"
	if n.has_node("Stone") and n.has_node("Iron") and String(n.name).begins_with("crypt"):
		return "crypt"
	return ""


static func _part(rule: String, name: String) -> String:
	match rule:
		"town":
			return {"Town_body": "front", "Town_fine": "front", "Door_paint": "door"}.get(name, "")
		"village":
			return {"Plaster": "plaster", "m_plaster": "plaster", "Planks": "planks", "m_planks": "planks"}.get(name, "")
		"tower":
			return {"Wood": "staves", "Steel": "sheets"}.get(name, "")
		"crypt":
			return {"Stone": "stone"}.get(name, "")
	return ""


# The grime over a part as it was, without the color.
static func _own_tones(mi: MeshInstance3D) -> void:
	var g := mi.material_overlay as ShaderMaterial
	if g == null or g.get_shader_parameter("tint") == null:
		return
	mi.material_overlay = load("res://scripts/models.gd").grime_for(int(g.get_shader_parameter("look")), Color.WHITE,
			float(g.get_shader_parameter("own_cracks")) > 0.5, g.get_shader_parameter("still") != false)


static func _coated(mesh: Mesh, part: String, color: Color) -> Mesh:
	var key := "%d|%s|%s" % [mesh.get_instance_id(), part, color.to_html(false)]
	if _painted.has(key) and _painted[key][0] == mesh:
		return _painted[key][1]
	if _painted.size() > 60:      # (someone trying one color after another)
		_painted.clear()
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_COLOR] != null:
			a[Mesh.ARRAY_COLOR] = _coat(a[Mesh.ARRAY_COLOR], at, part, color)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (mesh as ArrayMesh).surface_get_format(i) & ~Mesh.ARRAY_FORMAT_INDEX)
		out.surface_set_material(i, mesh.surface_get_material(i))
	_painted[key] = [mesh, out]
	return out


static func _coat(cols: PackedColorArray, at: PackedVector3Array, part: String, paint_: Color) -> PackedColorArray:
	var deep := paint_.darkened(0.42)
	var top := 0.01      # how light the lightest of the parts to be painted is: darker ones stay as much darker
	var kind := PackedByteArray()
	kind.resize(cols.size())
	for i in cols.size():
		kind[i] = _takes(cols[i], at[i], part)
		if kind[i] == 1:
			top = maxf(top, cols[i].get_luminance())
	for i in cols.size():
		if kind[i] == 0:
			continue
		var c := cols[i]
		var light := clampf(c.get_luminance() / top, 0.0, 1.0)
		var n := (deep if kind[i] == 2 else paint_) * (lerpf(0.72, 1.0, light) if kind[i] == 1 else 1.0)
		if part == "stone":
			n = n.lerp(c, 0.4)
		elif part == "plaster":
			n = n.lerp(c, 0.1)      # (a wash of lime and color)
		n.a = 0.9 if part == "front" and c.a > 0.95 else c.a      # (a bare brick wall comes out a painted one)
		cols[i] = n
	return cols


# 0: keeps its own color, 1: painted, 2: painted a deeper shade.
static func _takes(c: Color, p: Vector3, part: String) -> int:
	match part:
		"front":      # (town_buildings.gd: a color's alpha says what it is made of)
			var kind := int(c.a * 10.0 + 0.5)
			var pale := c.get_luminance() > 0.62
			if kind >= 9 or kind == 7 and absf(c.r - c.b) > 0.06:      # (not the gray curb of the hatch on the roof)
				return 1
			return 2 if kind in [3, 6] and not pale else 0
		"door":
			return 2
		"planks":      # (a mill's white weatherboards)
			return 1 if c.get_luminance() > 0.6 else 0
		"plaster":
			return 1
		"staves":      # (up to their tops at 2.3 m: the battens on the roof are boards too)
			return 1 if c.get_luminance() > 0.28 and p.y < 2.33 else 0
		"sheets":      # (the steel tank's old gray paint; the stand, ladder and pipes are darker)
			return 1 if c.get_luminance() > 0.5 else 0
		"stone":
			return 1 if absf(c.r - c.b) < 0.1 and p.y > 0.47 else 0
	return 0
