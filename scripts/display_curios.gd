# The small treasures on show under glass (Ted, Dec 23: the goods in the displays did not match the rest of the builds): the
# demon store's cursed trinkets and its candles, the computer shop's duck. Like display_goods.gd: one bucket, "curios", whose
# corners say what they are made of: UV2.y the substance + a seed, COLOR the color as seen, its alpha and the UV as each
# substance needs them (listed below). Gems are flat facets; everything else is smooth.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const DG = preload("res://scripts/display_goods.gd")

const GOLD := 0       # alpha tenths: 0 plain, 1 a ring of flames, 2 rope, 3 rays, 4 scales, 5 one flame (etch in the shader)
const SILVER := 1     # the same
const IRON := 2       # forged, rubbed bright on its edges
const GEM := 3        # flat facets; the color deep inside
const BONE := 4       # alpha: grime (0 clean .. 1 a hollow); a skull's UV: see skull()
const ETCHED := 5     # carved bone: UV.x metres along it, UV.y -1..1 across
const DIE := 6        # a bone die's face: UV -1..1 across it, alpha its pips in tenths
const WAX := 7        # UV.y metres under the flame
const FLESH := 8      # a dried heart; alpha: pale (vessels, fat)
const VELVET := 9
const LEATHER := 10   # a thong wound round: UV.y in turns
const RUBBER := 11    # molded, a little shine
const SAND := 12      # damp, tamped down
const TIMBER := 13    # a board: alpha 0 its grain along x, 1 along z
const LAVA := 14      # a globe of lava: seas of melt, black land cracked through; alpha 1: an ember, nearly all melt

const CODE := """
shader_type spatial;
render_mode diffuse_burley;
COMMON
// a carved ornament in a cell 0..1: a little flame, or a dot between two (never strokes: those would read as letters or runes)
float flick(vec2 p, float id) {
	if (mod(id, 2.0) > 0.5) { return length(p - vec2(0.5, 0.42)) - 0.07; }
	float y = clamp((p.y - 0.12) / 0.76, 0.0, 1.0);
	float d = abs(p.x - 0.5 - 0.1 * sin(y * 5.0) * y) - 0.27 * sin(3.14159 * pow(y, 0.55));
	return max(d, abs(p.y - 0.5) - 0.38) + 0.07;
}
// how deep the carving is at q (0..1), for a substance and its pattern
float etch(vec2 q, int s, int k, float seed, float px) {
	if (s <= 1) {
		if (k == 1) {   // flames and dots round a medal (q: how far out, once round), a line either side
			float cells = 14.0;
			float u = q.y * cells;
			float d = flick(vec2(fract(u) * 1.25 - 0.125, (q.x - 0.63) / 0.2), floor(u));
			float r = smoothstep(0.1 + px * 3.0, 0.045, d) * step(0.6, q.x) * step(q.x, 0.86);
			return max(r, smoothstep(0.012 + px, 0.004, min(abs(q.x - 0.59), abs(q.x - 0.87))));
		}
		if (k == 2) { float t = abs(fract(q.y * 150.0 + q.x * 2.0) - 0.5) * 2.0; return smoothstep(0.55, 1.0, t); }
		if (k == 3) { float t = abs(fract(q.y * 24.0) - 0.5) * 2.0; return smoothstep(0.6, 0.95, t) * step(0.6, q.x) * step(q.x, 0.86) + smoothstep(0.012 + px, 0.004, min(abs(q.x - 0.59), abs(q.x - 0.87))); }
		if (k == 4) {   // scales, each row half a scale along
			vec2 m = vec2(q.x * 7.0, q.y); m.y += 0.5 * mod(floor(m.x), 2.0);
			vec2 f = vec2(fract(m.x), fract(m.y) - 0.5);
			return smoothstep(0.34, 0.5, length(vec2(f.x - 0.42, f.y) * vec2(0.8, 1.0)));
		}
		if (k == 5) {   // a seal: one solid flame, a short tongue at each side of it (nothing hollow: that reads as a letter)
			float y = clamp((q.y + 0.68) / 1.42, 0.0, 1.0);
			float d = max(abs(q.x - 0.15 * sin(y * 5.4) * y) - 0.36 * sin(3.14159 * pow(y, 0.5)), abs(q.y - 0.03) - 0.71);
			float l = clamp((q.y + 0.62) / 0.86, 0.0, 1.0);
			d = min(d, max(abs(q.x + 0.16 + 0.34 * l * l) - 0.24 * sin(3.14159 * pow(l, 0.5)), abs(q.y + 0.19) - 0.43));
			float o = clamp((q.y + 0.62) / 1.02, 0.0, 1.0);
			d = min(d, max(abs(q.x - 0.16 - 0.36 * o * o) - 0.24 * sin(3.14159 * pow(o, 0.5)), abs(q.y + 0.11) - 0.51));
			return smoothstep(0.03 + px, -0.04, d);
		}
		return 0.0;
	}
	if (s == 5) {   // flames and dots down the middle, a line along each side
		float u = q.x / 0.019;
		float d = flick(vec2((q.y + 0.3) / 0.6, fract(u)), floor(u));
		float r = smoothstep(0.1 + px * 3.0, 0.04, d) * step(abs(q.y), 0.3);
		return max(r, 0.8 * smoothstep(0.045 + px, 0.015, abs(abs(q.y) - 0.45)));
	}
	if (s == 6) {
		vec2 p = abs(q);
		float d = 9.0;
		if (k == 1 || k == 3 || k == 5) { d = length(q); }
		if (k >= 4) { d = min(d, length(p - 0.47)); }
		else if (k >= 2) { d = min(d, min(length(q - vec2(0.47, 0.47)), length(q + vec2(0.47, 0.47)))); }
		if (k == 6) { d = min(d, length(vec2(p.x - 0.47, q.y))); }
		return smoothstep(0.17 + px, 0.13 - px * 0.5, d);
	}
	if (s == 10) { float t = abs(fract(q.y + q.x) - 0.5) * 2.0; return smoothstep(0.6, 1.0, t); }
	return 0.0;
}
// a dim room as polished metal mirrors it: brighter overhead, two lamps
float mirror(vec3 r) {
	float up = smoothstep(-0.35, 0.95, r.y);
	float l1 = smoothstep(0.8, 0.985, dot(r, normalize(vec3(0.45, 0.75, 0.5))));
	float l2 = smoothstep(0.86, 0.99, dot(r, normalize(vec3(-0.7, 0.5, 0.25))));
	return 0.3 + 0.62 * up + 1.1 * l1 + 0.7 * l2 - 0.25 * smoothstep(0.12, 0.0, abs(r.y + 0.05));
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	sub = int(floor(UV2.y + 0.004));
	sd = fract(UV2.y + 0.004) * 37.0;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	vec2 q = UV;
	int k = int(a * 10.0 + 0.5);
	float w = length(fwidth(lp)) * 0.7;
	float px = length(fwidth(q)) * 0.7;
	vec4 n1 = nd(lp * 27.0 + sd);
	vec4 n2 = nd(lp * 95.0 + sd * 2.0);
	vec4 n3 = nd(lp * 420.0);
	n2.x = mix(0.5, n2.x, seen(95.0, w));
	n3.x = mix(0.5, n3.x, seen(420.0, w));
	float rough = 0.5; float spec = 0.4; float metal = 0.0; float sss = 0.0; float ao = 1.0;
	vec3 g = vec3(0.0);
	vec3 glow = vec3(0.0);
	// the carving and its slope, over UV: worked out for every substance, so that no derivative sits in a branch
	float e = 0.0008;
	if (sub == 0 || sub == 1 || sub == 6) { e = 0.01; }
	if (sub == 10) { e = 0.02; }
	float cut = etch(q, sub, k, sd, px);
	vec2 slope = vec2(etch(q + vec2(e, 0.0), sub, k, sd, px) - cut, etch(q + vec2(0.0, e), sub, k, sd, px) - cut) / e;
	float deep = sub == 6 ? 0.0022 : (sub == 10 ? 0.0022 : (sub == 5 ? 0.0011 : 0.0011));
	float near = smoothstep(1.4, 0.4, px * (sub == 5 ? 60.0 : (sub == 0 || sub == 1 ? 14.0 : 5.0)));
	vec3 nn = tip(NORMAL, VERTEX, q, -slope * deep * near);
	if (sub == 2) { g = n1.yzw * 27.0 * 0.0012 + n2.yzw * 95.0 * 0.0003 * seen(95.0, w); }
	else if (sub == 4 || sub == 5) { g = n1.yzw * 27.0 * 0.0009 + n2.yzw * 95.0 * 0.00022 * seen(95.0, w); }
	else if (sub == 7) { g = n1.yzw * 27.0 * 0.0011; }
	else if (sub == 8) { g = n1.yzw * 27.0 * 0.0026 + n2.yzw * 95.0 * 0.0005 * seen(95.0, w); }
	else if (sub == 12) { g = n2.yzw * 95.0 * 0.0006 * seen(95.0, w) + n3.yzw * 420.0 * 0.0004 * seen(420.0, w); }
	else if (sub == 0 || sub == 1) { g = n1.yzw * 27.0 * 0.0003; }
	else if (sub == 14) { g = (n1.yzw * 27.0 * 0.0022 + n2.yzw * 95.0 * 0.0006 * seen(95.0, w)) * smoothstep(0.46, 0.54, n1.x * 0.75 + n2.x * 0.25); }
	vec3 gv = (VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * g, 0.0)).xyz;
	gv -= nn * dot(gv, nn);
	nn = normalize(nn - gv / max(1.0, length(gv) * 0.8));
	float nv = clamp(dot(nn, VIEW), 0.0, 1.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rf = reflect(-wv, wn);
	if (sub <= 2) {
		float m = mirror(rf);
		float old = smoothstep(0.35, 0.8, n1.x * 0.6 + n2.x * 0.4);
		if (sub == 2) {
			c *= 0.72 + 0.5 * m * (0.6 + 0.4 * old);
			c = mix(c, vec3(0.3, 0.16, 0.09), 0.35 * smoothstep(0.55, 0.8, n1.x) * smoothstep(0.3, 0.7, n2.x));
			rough = 0.55; metal = 0.35;
		} else {
			c *= clamp(0.25 + 0.85 * m, 0.0, 1.5) * (0.88 + 0.16 * old);
			c = mix(c, c * (sub == 0 ? vec3(0.3, 0.16, 0.09) : vec3(0.2, 0.2, 0.24)), cut * 0.85);   // (the dark of age in the carving)
			rough = 0.24 + 0.14 * old; metal = 0.45; spec = 0.6;
		}
	} else if (sub == 3) {
		// light falls through the table, meets the back facets and comes out here and there
		vec3 t = refract(-wv, wn, 0.58) * mat3(MODEL_MATRIX);
		vec3 p = t * 2.6 + sd * 0.7 + lp * 14.0;
		vec3 tr = abs(fract(p + p.yzx * 0.37) - 0.5) * 2.0;
		float fire = smoothstep(0.62, 0.95, tr.x) * tr.y + smoothstep(0.7, 0.98, tr.z) * 0.7 * tr.x;
		float m = mirror(rf);
		float edge = pow(1.0 - nv, 3.0);
		glow = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.1 + 0.55 * tr.y * tr.z + 1.1 * fire) * 0.75 + vec3(0.05) * fire * m;
		c = c * (0.3 + 0.5 * tr.z) + vec3(0.16, 0.15, 0.15) * m * (0.25 + edge);
		rough = 0.05; spec = 0.75;
	} else if (sub == 4 || sub == 5) {
		float gr = sub == 4 ? a : 0.0;
		float st = smoothstep(0.45, 0.8, n1.x * 0.65 + n2.x * 0.35);
		c *= 0.9 + 0.14 * n1.x;
		c = mix(c, c * vec3(0.82, 0.7, 0.5), 0.45 * st);
		// pits, on a grid turned out of line with everything (in line they made rows of little dashes)
		vec3 pl = vec3(dot(lp, vec3(0.6, 0.64, 0.48)), dot(lp, vec3(-0.8, 0.48, 0.36)), dot(lp, vec3(0.0, -0.6, 0.8)));
		float pore = smoothstep(0.7, 0.95, nd(pl * 640.0).x) * smoothstep(0.35, 0.75, n2.x) * seen(640.0, w);
		c *= 1.0 - 0.24 * pore;
		// a skull's one seam, temple to temple over the dome. It wanders less than it advances, so it can't break or curl:
		// loose strokes on bone read as letters
		float seam = abs(q.x + 0.0035 * (nd(lp * 60.0 + sd).x - 0.5) + 0.0011 * (nd(lp * 280.0).x - 0.5));
		c *= 1.0 - 0.42 * smoothstep(0.0008 + w, 0.0002, seam) * smoothstep(8.0, 8.014, q.y) * seen(120.0, w);
		c = mix(c, vec3(0.2, 0.15, 0.1) * (0.6 + 0.4 * n2.x), clamp(gr * 0.9, 0.0, 1.0));
		c = mix(c, vec3(0.17, 0.06, 0.035), cut * 0.9);
		rough = 0.46 + 0.2 * st + 0.3 * gr; spec = 0.4; sss = 0.12;
	} else if (sub == 6) {
		c *= 0.94 + 0.1 * n1.x;
		c = mix(c, c * vec3(0.8, 0.66, 0.45), smoothstep(0.72, 1.0, max(abs(q.x), abs(q.y))) * 0.55);
		c = mix(c, vec3(0.05, 0.03, 0.03), cut);
		rough = mix(0.32, 0.6, cut); spec = 0.45; sss = 0.1;
	} else if (sub == 7) {
		float y = max(q.y, 0.0);
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		float lit = exp(-y * 24.0) * (0.45 + 0.55 * smoothstep(0.02, 0.5, lum));
		c *= 0.93 + 0.12 * n1.x;
		glow = pow(max(mix(c, vec3(1.0, 0.62, 0.3), 0.35), vec3(0.0)), vec3(2.2)) * lit * 1.25;
		rough = 0.36 + 0.12 * n2.x; spec = 0.42; sss = 0.35;
	} else if (sub == 8) {
		// dried muscle, its fibers winding round, veins over it
		float v1 = abs(nd(lp * vec3(24.0, 13.0, 24.0) + sd).x - 0.5);
		float v2 = abs(nd(lp * vec3(46.0, 30.0, 46.0) + 7.0).x - 0.5);
		float vein = max(smoothstep(0.05, 0.012, v1), 0.6 * smoothstep(0.04, 0.01, v2)) * seen(60.0, w);
		float fib = 0.5 + 0.5 * sin((lp.y * 0.8 + atan(lp.x + 1.9, lp.z + 0.4) * 0.05 + n1.x * 0.012) * 900.0);
		c *= 0.72 + 0.34 * n1.x + 0.16 * (fib - 0.5) * seen(160.0, w);
		c = mix(c, vec3(0.32, 0.03, 0.09), vein * 0.75 * (1.0 - a));
		c = mix(c, vec3(0.82, 0.55, 0.4), a * (0.35 + 0.4 * n2.x));
		rough = 0.34 + 0.2 * n2.x; spec = 0.5; sss = 0.3;
	} else if (sub == 9) {
		c *= 0.62 + 0.75 * pow(1.0 - nv, 2.0) + 0.05 * (n2.x - 0.5);
		rough = 0.95; spec = 0.12;
	} else if (sub == 10) {
		c *= (0.8 + 0.35 * n2.x) * (1.0 - 0.55 * cut);
		rough = 0.62; spec = 0.35;
	} else if (sub == 11) {
		c *= 0.96 + 0.06 * n1.x;
		rough = 0.3; spec = 0.5; sss = 0.25;
	} else if (sub == 12) {
		c *= 0.82 + 0.2 * n1.x + 0.3 * (n3.x - 0.4) + 0.1 * (n2.x - 0.5);
		rough = 0.95; spec = 0.15;
	} else if (sub == 14) {
		float h = n1.x * 0.75 + n2.x * 0.25 - 0.13 * a;
		float land = smoothstep(0.47, 0.5, h);
		float shore = smoothstep(0.07, 0.0, abs(h - 0.47));
		float crack = smoothstep(0.03 + w * 20.0, 0.006, abs(nd(lp * 52.0 + sd * 3.0).x - 0.5)) * smoothstep(0.6, 0.5, h) * seen(70.0, w) * (1.0 - a);
		float swirl = nd(lp * 40.0 + n1.yzw * 0.6).x;
		vec3 melt = mix(vec3(0.72, 0.1, 0.02), vec3(1.0, 0.5, 0.08), smoothstep(0.35, 0.7, swirl));
		melt = mix(melt, vec3(1.0, 0.82, 0.32), shore * 0.7);
		c = mix(melt, vec3(0.15, 0.1, 0.09) * (0.7 + 0.7 * n2.x), land);
		float hot = max(1.0 - land, crack * 0.85);
		glow = pow(mix(vec3(1.0, 0.42, 0.06), melt, 1.0 - land), vec3(2.2)) * hot * 0.85;
		rough = mix(0.35, 0.85, land); spec = 0.35;
	} else {
		vec3 b = a > 0.5 ? lp.zyx : lp;
		float gr = nd(vec3(b.x * 9.0, b.yz * 190.0) + sd).x;
		float ring = 0.5 + 0.5 * sin((b.y * 1.3 + b.z + 0.004 * nd(vec3(b.x * 14.0, b.yz * 20.0) + sd).x * 4.0) * 520.0);
		c *= 0.8 + 0.24 * mix(0.5, gr, seen(190.0, w)) + 0.16 * mix(0.5, ring, seen(90.0, w));
		rough = 0.62; spec = 0.3;
	}
	NORMAL = nn;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * ao;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	BACKLIGHT = ALBEDO * sss;
	EMISSION = glow;
}
"""

const GILT := Color(0.94, 0.71, 0.27)
const PALE_SILVER := Color(0.8, 0.82, 0.87)
const DARK_IRON := Color(0.2, 0.19, 0.2)
const OLD_BONE := Color(0.88, 0.81, 0.65)

static var _mat: ShaderMaterial


static func owns(bucket: String) -> bool:
	return bucket == "curios"


static func material() -> Material:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(CODE.replace("COMMON", DG.COMMON))
	return _mat


static func tool(k: Dictionary) -> SurfaceTool:
	return FK.s(k, "curios")


# ---------------------------------------------------------------- shapes

static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A tube along pts through xf: radii[i] a number or Vector2(half width along `side`, half depth). UV x once round, y metres
# along * vk. Its ends are open unless `caps` (each a shallow point).
static func tube(st: SurfaceTool, xf: Transform3D, sub: float, pts: Array, radii: Array, col, n: int, side := Vector3.UP, caps := false, vk := 1.0) -> void:
	var m := pts.size()
	var fr := []
	var sd := side
	var along := 0.0
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.01:
			sd = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var r: Vector2 = radii[i] if radii[i] is Vector2 else Vector2(radii[i], radii[i])
		fr.append([pts[i], sd * r.x, t.cross(sd) * r.y, along * vk, col[i] if col is Array else col, t])
	var lo := 1 if caps else 0
	var rows := m - 1 + lo * 2
	DG._sheet(st, xf, sub, rows, n, func(i: int, j: int) -> Array:
		var f: Array = fr[clampi(i - lo, 0, m - 1)]
		var an := TAU * (j % n) / n
		var p: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * cos(an) + (f[2] as Vector3) * sin(an)
		if caps and (i == 0 or i == rows):
			p = (f[0] as Vector3) + (f[5] as Vector3) * (f[2] as Vector3).length() * (-0.5 if i == 0 else 0.5)
		return [p, f[4], Vector2(float(j) / n, f[3])], false)


# A cut stone standing on y = 0: a table, a crown of facets, a girdle; what is under the setting is not drawn.
static func gem(st: SurfaceTool, xf: Transform3D, rx: float, rz: float, h: float, col: Color, n := 8, seed := 0.1) -> void:
	var at := func(k: float, y: float, a: float) -> Vector3: return xf * Vector3(cos(a) * rx * k, y * h, sin(a) * rz * k)
	var mid := xf * Vector3(0, h * 0.2, 0)
	var facet := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		FK.grp(st, GEM + seed)
		FK.tri(st, [a, col, Vector2.ZERO], [b, col, Vector2.ZERO], [c, col, Vector2.ZERO], (a + b + c) / 3.0 - mid)
	FK.grp(st, GEM + seed)
	var t0: Vector3 = at.call(0.56, 1.0, 0.0)
	for i in range(1, n - 1):
		FK.tri(st, [t0, col, Vector2.ZERO], [at.call(0.56, 1.0, TAU * i / n), col, Vector2.ZERO], [at.call(0.56, 1.0, TAU * (i + 1) / n), col, Vector2.ZERO], t0 - mid)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 0.5) / n
		var a2 := TAU * (i + 1) / n
		var u0: Vector3 = at.call(0.56, 1.0, a0)
		var u2: Vector3 = at.call(0.56, 1.0, a2)
		var m1: Vector3 = at.call(0.84, 0.66, a1)
		var m0: Vector3 = at.call(0.84, 0.66, a0 - PI / n)
		var g0: Vector3 = at.call(1.0, 0.24, a0)
		var g2: Vector3 = at.call(1.0, 0.24, a2)
		facet.call(u0, u2, m1)       # a star facet
		facet.call(u0, m1, g0)       # half a kite each side of the corner
		facet.call(u0, g0, m0)
		facet.call(m1, g2, g0)       # and the girdle's own
		facet.call(g0, g2, at.call(0.9, 0.0, a2))
		facet.call(g0, at.call(0.9, 0.0, a2), at.call(0.9, 0.0, a0))


# A ring standing up: its band round the z axis (inner radius r, its foot at y = 0), what it carries on top.
# 0 a gold band of scales and a blood-red stone, 1 silver claws round a black one, 2 a gold signet.
static func ring(st: SurfaceTool, xf: Transform3D, r: float, kind: int) -> void:
	var metal: Color = [_a(GILT, 0.4), _a(PALE_SILVER, 0.0), _a(GILT, 0.0)][kind]
	var sub: float = [GOLD + 0.1, SILVER + 0.2, GOLD + 0.3][kind]
	var n := 24
	var m := 5
	DG._sheet(st, xf, sub, n, m, func(i: int, j: int) -> Array:
		var a := TAU * (i % n) / n
		var up := 0.5 + 0.5 * cos(a)                   # (1 at the top)
		var hw := lerpf(0.0045, [0.0085, 0.0075, 0.0125][kind], pow(up, 2.0))
		var th := lerpf(0.0042, [0.0075, 0.007, 0.0085][kind], pow(up, 3.0))
		var b := TAU * (j % m) / m
		var rr := r + th * 0.5 + cos(b) * th * 0.5
		return [Vector3(sin(a) * rr, r + 0.006 + cos(a) * rr, sin(b) * hw), metal, Vector2(float(j) / m, 28.0 * i / n)], true)
	var top := Transform3D(Basis(), Vector3(0, r * 2.0 + 0.006 + [0.0055, 0.005, 0.0065][kind], 0))
	if kind == 2:   # a flat oval face, a seal cut into it
		DG._sheet(st, xf * top, GOLD + 0.3, 2, 18, func(i: int, j: int) -> Array:
			var a := TAU * (j % 18) / 18
			var e: Array = [[0.0155, 0.0], [0.0185, 0.006], [0.0165, 0.0085]][i]
			return [Vector3(cos(a) * float(e[0]) * 1.12, e[1], sin(a) * e[0]), metal, Vector2.ZERO])
		FK.grp(st, GOLD + 0.3)
		for j in 18:
			var q := []
			for a: float in [TAU * j / 18, TAU * ((j + 1) % 18) / 18]:
				q.append([xf * top * Vector3(cos(a) * 0.0165 * 1.12, 0.0085, sin(a) * 0.0165), _a(GILT, 0.5), Vector2(cos(a), -sin(a))])
			FK.tri(st, [xf * top * Vector3(0, 0.0085, 0), _a(GILT, 0.5), Vector2.ZERO], q[0], q[1], xf.basis.y)
		return
	var g: Vector2 = [Vector2(0.0165, 0.0135), Vector2(0.0145, 0.0145)][kind]
	# the collar the stone sits in, and four claws over its edge
	DG._turn(st, xf * top * Transform3D(Basis.from_scale(Vector3(1, 1, g.y / g.x))), sub, [[g.x * 0.55, -0.003, _a(metal, 0.0)], [g.x * 1.02, 0.004], [g.x * 1.04, 0.0065], [g.x * 0.9, 0.0068]], 14)
	gem(st, xf * top * Transform3D(Basis(), Vector3(0, 0.0045, 0)), g.x, g.y, 0.0115, [Color(0.86, 0.04, 0.07), Color(0.3, 0.1, 0.42)][kind], 8, 0.13 + 0.2 * kind)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a) * g.x, 0, sin(a) * g.y)
		tube(st, xf * top, sub, [d * 0.95 + Vector3(0, 0.002, 0), d * 1.09 + Vector3(0, 0.0085, 0), d * 0.86 + Vector3(0, 0.013, 0)], [0.002, 0.0021, 0.0012], _a(metal, 0.0), 4, Vector3.UP, true)


# A velvet roll with a slot to stand a ring in: half sizes h, lying on y = 0.
static func cushion(st: SurfaceTool, xf: Transform3D, h: Vector3, col: Color) -> void:
	var rows := 5
	var n := 18
	DG._sheet(st, xf, VELVET + 0.2, rows, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var th := lerpf(-0.5, PI * 0.5, float(i) / rows)
		var k := pow(maxf(cos(th), 0.0), 0.55)
		var d := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.62), signf(sin(a)) * pow(absf(sin(a)), 0.62))
		var y := h.y * (0.48 + sin(th))
		if i == rows:
			k = 0.0
			y -= h.y * 0.35   # (the slot: pressed in along its middle)
		return [Vector3(d.x * h.x * k, y, d.y * h.z * k), col, Vector2(float(j) / n, float(i) / rows)])


# An amulet lying on y = 0, its chain behind it (toward -z). r: its radius. 0 a sun round a red stone, 1 a horned moon
# round a green one.
static func amulet(st: SurfaceTool, xf: Transform3D, r: float, kind: int) -> void:
	var g := _a(GILT, [0.3, 0.1][kind])
	var R: float = r * [0.84, 0.93][kind]
	var seed := 0.2 + 0.3 * kind
	var prof := [[0.96, 0.0], [1.0, 0.005], [0.985, 0.0115], [0.93, 0.0135], [0.885, 0.0095], [0.57, 0.0095], [0.53, 0.0135], [0.47, 0.015]]
	var n := 28
	DG._sheet(st, xf, GOLD + seed, prof.size() - 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var q: Array = prof[i]
		return [Vector3(cos(a) * R * float(q[0]), q[1], sin(a) * R * float(q[0])), g, Vector2(q[0], float(j) / n)])
	if kind == 0:   # the sun's points, long and short in turn
		for i in 16:
			var a := TAU * (i + 0.5) / 16
			var d := Vector3(cos(a), 0, sin(a))
			var s := Vector3(-sin(a), 0, cos(a)) * R * 0.15
			var far := d * (r * (1.13 if i % 2 == 0 else 1.0)) + Vector3(0, 0.003, 0)
			var ridge := d * R * 0.97 + Vector3(0, 0.0115, 0)
			var foot := d * R * 0.96 + Vector3(0, 0.003, 0)
			for e: float in [-1.0, 1.0]:
				FK.grp(st, GOLD + seed)
				FK.tri(st, [xf * ridge, _a(GILT, 0.0), Vector2.ZERO], [xf * (foot + s * e), _a(GILT, 0.0), Vector2.ZERO], [xf * far, _a(GILT, 0.0), Vector2.ZERO], xf.basis * (Vector3.UP + s.normalized() * e))
	else:   # two horns growing from its rim, up round the chain's eye
		for e: float in [-1.0, 1.0]:
			tube(st, xf, GOLD + seed, [Vector3(e * R * 0.72, 0.006, -R * 0.66), Vector3(e * R * 0.98, 0.008, -R * 0.98), Vector3(e * R * 0.92, 0.009, -R * 1.32), Vector3(e * R * 0.62, 0.009, -R * 1.56)], [0.0095, 0.0085, 0.0058, 0.0008], _a(GILT, 0.0), 7, Vector3.UP, true)
	gem(st, xf * Transform3D(Basis(), Vector3(0, 0.009, 0)), R * 0.47, R * 0.47, 0.02, [Color(0.88, 0.05, 0.06), Color(0.08, 0.72, 0.22)][kind], 10, seed)
	for i in 6:   # beads round the stone's collar
		var a := TAU * i / 6
		DG._dome(st, xf * Transform3D(Basis(), Vector3(cos(a) * R * 0.5, 0.0125, sin(a) * R * 0.5)), GOLD + seed, Vector3.ONE * 0.0048, _a(GILT, 0.0), 2, 6, 0.2)
	# the eye at its top, the chain through it lying in a loose loop
	var eye := []
	for i in 9:
		var a := TAU * i / 8
		eye.append(Vector3(0, 0.0085 + sin(a) * 0.0058, -R * 1.02 - 0.0045 + cos(a) * 0.0085))
	tube(st, xf, GOLD + seed, eye, _same(0.0024, 9), _a(GILT, 0.0), 4, Vector3.RIGHT)
	var loop := []
	for i in 31:
		var a := TAU * i / 30.0
		var wob := 0.005 * sin(a * 3.0 + kind * 2.0) * (1.0 - cos(a)) * 0.5
		loop.append(Vector3((0.083 + wob) * sin(a) * (1.0 - 0.32 * pow(0.5 + 0.5 * cos(a), 2.0)), 0.0036, -R * 1.02 - 0.009 - 0.082 * (1.0 - cos(a)) + wob))
	tube(st, xf, GOLD + seed + 0.05, loop, _same(0.0036, 31), _a(GILT, 0.2), 4, Vector3.UP)


static func _same(r, n: int) -> Array:
	var out := []
	for i in n:
		out.append(r)
	return out


# A carved bone dagger lying on y = 0 along +x: its pommel at 0, its point at `len` (0.55 as drawn here).
static func dagger(st: SurfaceTool, xf0: Transform3D, len := 0.55) -> void:
	var xf := xf0 * Transform3D(Basis.from_scale(Vector3.ONE * len / 0.55), Vector3(0, 0.0125 * len / 0.55, 0))
	# the grip: a thong wound tight, swelling in the hand
	var pts := []
	var rr := []
	for i in 8:
		var t := i / 7.0
		pts.append(Vector3(lerpf(0.026, 0.166, t), 0, 0))
		rr.append(Vector2(0.0105, 0.0135) * (0.88 + 0.2 * sin(t * PI)))
	tube(st, xf, LEATHER + 0.1, pts, rr, Color(0.33, 0.1, 0.07), 12, Vector3.UP, false, 95.0)
	# pommel and collar, turned; a red stone at the end
	var lie := xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO)
	DG._turn(st, lie * Transform3D(Basis.from_scale(Vector3(0.82, 1, 1)), Vector3.ZERO), GOLD + 0.4, [[0.0, -0.006, _a(GILT, 0.0)], [0.011, -0.004], [0.0172, 0.006], [0.0158, 0.018], [0.0118, 0.024], [0.0145, 0.028], [0.0118, 0.033]], 14)
	DG._turn(st, lie * Transform3D(Basis.from_scale(Vector3(0.82, 1, 1)), Vector3.ZERO), GOLD + 0.4, [[0.0125, 0.158, _a(GILT, 0.0)], [0.016, 0.163], [0.0145, 0.17], [0.018, 0.178]], 14)
	# the guard: two horns, curling toward the point
	for e: float in [-1.0, 1.0]:
		var q := []
		var qr := []
		for i in 7:
			var t := i / 6.0
			q.append(Vector3(0.184 + 0.04 * pow(t, 2.2), 0.004 * t, e * (0.002 + 0.066 * sin(t * 1.35))))
			qr.append(lerpf(0.0098, 0.0012, pow(t, 1.4)))
		tube(st, xf, GOLD + 0.45, q, qr, _a(GILT, 0.2), 7, Vector3.UP, true, 0.55)
	# the blade: a raised ridge, hollow either side, sharp edges, one long curve; carved flames run down its middle
	var N := 11
	var half := func(t: float) -> float: return 0.0195 * (1.0 - 0.28 * sin(t * PI * 0.9)) * pow(maxf(1.0 - pow(t, 3.2), 0.0), 0.75)
	var bend := func(t: float) -> float: return 0.009 * sin(t * PI * 1.15) - 0.004 * t
	for up: float in [1.0, -1.0]:
		DG._sheet(st, xf, ETCHED + 0.15, N, 6, func(i: int, j: int) -> Array:
			var t := pow(float(i) / N, 0.85)
			var x := -1.0 + j / 3.0
			var hw: float = half.call(t)
			var ax := absf(x)
			var y := lerpf(0.0072, 0.0012, smoothstep(0.0, 1.0, ax)) * (1.0 - 0.75 * t) * (1.0 if ax < 0.99 else 0.0)
			return [Vector3(lerpf(0.186, 0.55, t), up * y, float(bend.call(t)) + x * hw), OLD_BONE.lightened(0.08), Vector2(lerpf(0.0, 0.36, t), x)], up < 0.0)


# A bone die, half its size h, standing on y = 0: the pips on its six faces (+x, -x, +y, -y, +z, -z).
static func die(st: SurfaceTool, xf: Transform3D, h: float, pips: Array, seed := 0.1) -> void:
	var cuts := [-1.0, -0.78, 0.78, 1.0]
	var soft := func(p: Vector3) -> Vector3:   # (its corners rubbed round)
		var core := p.clamp(-Vector3.ONE * 0.78, Vector3.ONE * 0.78)
		return core + (p - core).normalized() * 0.22 if (p - core).length() > 0.001 else p
	FK.grp(st, DIE + seed)
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		var out := Vector3.ZERO
		out[ax] = sg
		var pt := func(a: float, b: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg
			p[u] = a
			p[w] = b
			return [xf * ((soft.call(p) as Vector3) * h + Vector3(0, h, 0)), _a(OLD_BONE.lightened(0.25), float(pips[f]) / 10.0), Vector2(a, b)]
		for i in 3:
			for j in 3:
				FK.quad(st, pt.call(cuts[i], cuts[j]), pt.call(cuts[i + 1], cuts[j]), pt.call(cuts[i + 1], cuts[j + 1]), pt.call(cuts[i], cuts[j + 1]), xf.basis * out)


# A dried heart in a little birdcage of iron, standing on y = 0: the cage 0.24 across, 0.27 tall.
static func caged_heart(st: SurfaceTool, xf: Transform3D) -> void:
	var red := Color(0.56, 0.08, 0.09)
	# the heart: two chambers, a groove winding down between them, its tip to one side
	var h := xf * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.16), Vector3(0.004, 0.024, 0.0))
	var lat := 11
	var lon := 16
	DG._sheet(st, h, FLESH + 0.1, lat, lon, func(i: int, j: int) -> Array:
		var t := float(i) / lat
		var a := TAU * (j % lon) / lon
		var wide := pow(sin(PI * pow(t, 0.72)), 0.8) if i > 0 and i < lat else 0.0
		var d := Vector2(cos(a), sin(a))
		var y := 0.125 * t
		var groove := exp(-pow(angle_difference(a, PI * 0.5 + 0.9 * (t - 0.5)) / 0.24, 2.0))
		var lobe := 1.0 + 0.13 * maxf(0.0, d.x) * t - 0.1 * groove + 0.1 * maxf(0.0, -d.x) * smoothstep(0.45, 0.85, t)
		var r := 0.054 * wide * lobe
		return [Vector3(d.x * r + 0.016 * (1.0 - t) * (1.0 - t) * 2.0, y + 0.012 * absf(d.x) * smoothstep(0.75, 1.0, t) * wide, d.y * r * 0.82), _a(red, 0.75 * groove + 0.35 * smoothstep(0.7, 0.95, t)), Vector2(float(j) / lon, t)])
	# its great vessels, cut short
	for v: Array in [
			[[Vector3(0.006, 0.105, 0.004), Vector3(0.004, 0.137, 0.004), Vector3(-0.012, 0.155, 0.0), Vector3(-0.034, 0.151, -0.005)], [0.0175, 0.0155, 0.0135, 0.0125], 0.55],
			[[Vector3(0.026, 0.1, 0.014), Vector3(0.028, 0.13, 0.016), Vector3(0.042, 0.146, 0.012)], [0.0135, 0.0115, 0.0105], 0.3],
			[[Vector3(-0.026, 0.1, -0.004), Vector3(-0.032, 0.128, -0.008)], [0.0125, 0.0105], 0.7]]:
		var way: Array = v[0]
		tube(st, h, FLESH + 0.3, way, v[1], _a(red.lightened(0.06), v[2]), 9)
		var e: Vector3 = way[-1]
		var t := (e - (way[-2] as Vector3)).normalized()
		var rr: float = (v[1] as Array)[-1]
		tube(st, h, FLESH + 0.3, [e, e - t * 0.006], [rr * 1.0, rr * 0.55], _a(Color(0.2, 0.03, 0.03), 0.1), 9)   # (dark inside)
	# the cage
	var ir := DARK_IRON.lightened(0.06)
	DG._turn(st, xf, IRON + 0.2, [[0.118, 0.0, ir], [0.122, 0.006], [0.117, 0.0125], [0.1, 0.0145], [0.0, 0.0145]], 22)
	for i in 8:
		var a := TAU * i / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		var way := [o * 0.112 + Vector3(0, 0.01, 0), o * 0.114 + Vector3(0, 0.09, 0), o * 0.111 + Vector3(0, 0.155, 0), o * 0.086 + Vector3(0, 0.205, 0), o * 0.042 + Vector3(0, 0.232, 0), o * 0.006 + Vector3(0, 0.242, 0)]
		tube(st, xf, IRON + 0.1 * i, way, _same(0.0038, 6), ir, 4)
	var hoop := []
	for i in 23:
		hoop.append(Vector3(cos(TAU * i / 22.0) * 0.1135, 0.15, sin(TAU * i / 22.0) * 0.1135))
	tube(st, xf, IRON + 0.5, hoop, _same(Vector2(0.005, 0.0024), 23), ir, 4)
	DG._dome(st, xf * Transform3D(Basis(), Vector3(0, 0.236, 0)), IRON + 0.3, Vector3(0.014, 0.011, 0.014), ir, 3, 10, 0.6)
	var eye := []
	for i in 11:
		eye.append(Vector3(sin(TAU * i / 10.0) * 0.0125, 0.2625 - cos(TAU * i / 10.0) * 0.0125, 0))
	tube(st, xf, IRON + 0.3, eye, _same(0.0032, 11), ir, 5, Vector3.BACK)


# The computer shop's sandbox, standing on y = 0: four boards round a raked heap, a rubber duck on it, a spade stuck in.
static func duck_sandbox(st: SurfaceTool, xf: Transform3D) -> void:
	var bw := 0.17
	var bd := 0.12
	var wood := Color(0.78, 0.56, 0.34, 0.0)
	for e: float in [-1.0, 1.0]:
		FK.chunk(st, xf * Vector3(0, 0.025, bd * e), Vector3(bw * 2.0 + 0.02, 0.05, 0.016), 0.0035, wood, xf.basis, TIMBER + 0.2 + 0.1 * e, 2)
		FK.chunk(st, xf * Vector3(bw * e, 0.024, 0), Vector3(0.016, 0.046, bd * 2.0 - 0.0165), 0.0035, Color(0.72, 0.51, 0.3, 1.0), xf.basis, TIMBER + 0.5 + 0.1 * e, 2)
		for z: float in [-1.0, 1.0]:   # (a screw in each corner)
			DG._dome(st, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * z), Vector3(bw * e, 0.025, (bd + 0.0078) * z)), SILVER + 0.1, Vector3(0.0036, 0.0016, 0.0036), _a(PALE_SILVER, 0.0), 2, 8, 0.0)
	var top := func(x: float, z: float) -> float:   # (the sand: a low heap, furrows of a rake at one end, pressed down under the duck)
		var u := x / bw
		var v := z / bd
		var y := 0.034 + 0.026 * (1.0 - u * u) * (1.0 - v * v) + 0.005 * sin(x * 41.0 + 1.0) * cos(z * 37.0)
		y += 0.0032 * sin(z * 330.0) * smoothstep(0.02, 0.07, x) * (1.0 - smoothstep(0.85, 0.98, absf(v)))
		return y - 0.007 * exp(-(pow((x + 0.045) / 0.045, 2.0) + pow((z - 0.01) / 0.035, 2.0)))
	DG._sheet(st, xf, SAND + 0.2, 16, 26, func(i: int, j: int) -> Array:
		var x := lerpf(-bw + 0.007, bw - 0.007, i / 16.0)
		var z := lerpf(-bd + 0.007, bd - 0.007, j / 26.0)
		return [Vector3(x, top.call(x, z), z), Color(0.9, 0.78, 0.56), Vector2(x, z)], false)
	duck(st, xf * Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.045, float(top.call(-0.045, 0.01)) + 0.021, 0.01)))
	# the spade: a D grip, a shaft, a curved blade half in the sand
	var s := xf * Transform3D(Basis(Vector3.BACK, -0.2) * Basis(Vector3.RIGHT, -0.16), Vector3(0.088, 0.044, -0.045))
	var blue := Color(0.16, 0.42, 0.86)
	tube(st, s, RUBBER + 0.3, [Vector3(0, 0.018, 0), Vector3(0, 0.034, 0), Vector3(0, 0.1, 0)], [0.0066, 0.0054, 0.0048], blue, 10, Vector3.BACK)
	tube(st, s, RUBBER + 0.3, _round([Vector3(0, 0.094, 0), Vector3(-0.011, 0.103, 0), Vector3(-0.0155, 0.117, 0), Vector3(-0.0135, 0.1245, 0), Vector3(0, 0.127, 0), Vector3(0.0135, 0.1245, 0), Vector3(0.0155, 0.117, 0), Vector3(0.011, 0.103, 0), Vector3(0, 0.094, 0)], 3), _same(0.0044, 25), blue, 8, Vector3.BACK)
	for side: float in [1.0, -1.0]:
		DG._sheet(st, s, RUBBER + 0.35, 6, 8, func(i: int, j: int) -> Array:
			var v := i / 6.0
			var u := -1.0 + j / 4.0
			var w := lerpf(0.021, 0.0185, v) * (1.0 - 0.75 * pow(v, 5.0))
			return [Vector3(u * w, 0.022 - 0.05 * v, 0.007 * (1.0 - u * u) - 0.001 + side * 0.0011 * (1.0 if absf(u) < 0.99 and i > 0 else 0.0)), blue.lightened(0.05), Vector2(u, v)], side > 0.0)


# pts with n - 1 more between every two, on a smooth curve through them all.
static func _round(pts: Array, n: int) -> Array:
	var out := []
	for i in pts.size() - 1:
		for j in n:
			out.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], float(j) / n))
	out.append(pts[pts.size() - 1])
	return out


# A rubber duck facing +x, the middle of its body at the origin: about 10 cm long.
static func duck(st: SurfaceTool, xf: Transform3D) -> void:
	var yellow := Color(1.0, 0.8, 0.1)
	# the body: rings from the tip of its tail to its chest: [x, middle y, half height, half width]
	var rings := [[-0.0625, 0.0325, 0.0, 0.0], [-0.0595, 0.0305, 0.0032, 0.0052], [-0.053, 0.0235, 0.0085, 0.0125], [-0.042, 0.0125, 0.0165, 0.0225], [-0.027, 0.0035, 0.025, 0.0305], [-0.008, 0.0, 0.0292, 0.0345], [0.012, 0.0008, 0.0295, 0.0345], [0.029, 0.004, 0.0262, 0.0295], [0.0405, 0.0072, 0.0195, 0.0215], [0.0468, 0.0092, 0.0108, 0.0118], [0.0488, 0.0098, 0.0, 0.0]]
	DG._sheet(st, xf, RUBBER + 0.1, rings.size() - 1, 18, func(i: int, j: int) -> Array:
		var a := TAU * (j % 18) / 18
		var r: Array = rings[i]
		var y := sin(a) * float(r[2])
		return [Vector3(r[0], float(r[1]) + (y if y > 0.0 else y * 0.88), cos(a) * float(r[3])), yellow, Vector2(float(j) / 18, float(i) / 10)], false)
	# wings: laid close along its sides, their tips lifted
	for e: float in [-1.0, 1.0]:
		DG._sheet(st, xf, RUBBER + 0.1, 5, 12, func(i: int, j: int) -> Array:
			var a := TAU * (j % 12) / 12
			var k: float = [1.0, 0.95, 0.8, 0.55, 0.28, 0.0][i]
			var lift: float = [0.0, 0.0028, 0.0046, 0.0056, 0.006, 0.0062][i]
			var x := cos(a) * k
			var p := Vector3(-0.008 + x * 0.0235 - 0.006 * maxf(0.0, -x), 0.007 + sin(a) * k * 0.0125 + 0.011 * pow(maxf(0.0, -x), 1.6), 0.0)
			var b := clampf((p.x + 0.0625) / 0.111, 0.0, 1.0)
			var hw := 0.0352 * pow(maxf(1.0 - pow(absf(b * 2.0 - 1.02), 2.6), 0.0), 0.5)
			p.z = e * (hw * sqrt(maxf(1.0 - pow((p.y - 0.002) / 0.031, 2.0), 0.05)) + lift - 0.0012)
			return [p, yellow.darkened(0.015), Vector2(float(j) / 12, i / 5.0)], e < 0.0)
	# the head, the bill (two lips, turned up at its end), the eyes
	DG._sheet(st, xf * Transform3D(Basis(), Vector3(0.0285, 0.0465, 0)), RUBBER + 0.1, 10, 18, func(i: int, j: int) -> Array:
		var th := PI * i / 10.0
		var a := TAU * (j % 18) / 18
		var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
		var r := 0.0245 * (1.0 + 0.05 * maxf(0.0, d.x) - 0.03 * absf(d.z))
		return [d * r + Vector3(0, -0.004 * pow(maxf(0.0, -d.y), 3.0), 0), yellow, Vector2(float(j) / 18, i / 10.0)])
	for lip: Array in [[1.0, 0.044, 0.0], [-0.72, 0.0415, -0.0025]]:
		DG._sheet(st, xf * Transform3D(Basis(), Vector3(0.047, lip[1], 0)), RUBBER + 0.4, 5, 14, func(i: int, j: int) -> Array:
			var a := TAU * (j % 14) / 14
			var k: float = [1.0, 0.97, 0.82, 0.58, 0.3, 0.0][i]
			var y: float = [0.0, 0.0018, 0.0036, 0.0047, 0.0052, 0.0054][i]
			var x := cos(a) * k * (0.0175 + float(lip[2]))
			return [Vector3(x, float(lip[0]) * y + 0.0065 * pow(maxf(x, 0.0) / 0.0175, 2.0), sin(a) * k * 0.0142 * (1.0 - 0.12 * cos(a))), Color(0.98, 0.42, 0.06), Vector2(float(j) / 14, i / 5.0)], float(lip[0]) > 0.0)
	for e: float in [-1.0, 1.0]:
		var d := Vector3(0.74, 0.34, 0.58 * e).normalized()
		var at := Vector3(0.0285, 0.0465, 0) + d * 0.0238
		var b := Basis(Quaternion(Vector3.UP, d))
		DG._dome(st, xf * Transform3D(b, at), RUBBER + 0.6, Vector3(0.0056, 0.0024, 0.0056), Color(0.97, 0.97, 0.95), 2, 12, 0.0)
		DG._dome(st, xf * Transform3D(b, at + d * 0.0012 + Vector3(0.0006, 0, 0)), RUBBER + 0.6, Vector3(0.0036, 0.0021, 0.0036), Color(0.05, 0.045, 0.05), 3, 12, 0.0)


# A skull (the den's five, den_skull.gd, on the crypt's smooth surface: crooked_crypt.gd _skull_fine), aged and polished.
# level 1: smooth all over; 2: only its long edges split.
static func skull(st: SurfaceTool, xf: Transform3D, variant := 0, level := 1, tint := OLD_BONE) -> void:
	var CC: GDScript = load("res://scripts/crooked_crypt.gd")
	var pale: float = (load("res://scripts/den_skull.gd").PALE as Color).get_luminance()
	var seen := {}
	var group := -1
	for t: Array in CC._skull_fine(variant, level):
		if t[1] != group:
			group = t[1]
			if not seen.has(group):
				FK.grp(st, BONE + 0.07 * variant)
				seen[group] = FK._group
			st.set_smooth_group(seen[group])
			st.set_uv2(Vector2(seen[group], BONE + 0.07 * variant))
		var tooth := int(t[0]) == 1
		for i in 3:
			var shade := clampf((t[3][i] as Color).get_luminance() / pale, 0.04, 1.08)
			var c := (tint.lightened(0.25) if tooth else tint) * shade
			c.a = clampf(float(t[4][i]) * (0.5 if tooth else 0.85), 0.0, 1.0)
			st.set_color(c)
			var p: Vector3 = t[2][i]
			st.set_uv(Vector2(p.z - 0.024 + 0.13 * p.y, p.y + 8.0))   # how far before its seam, how high (+ 8: "a skull")
			st.add_vertex(xf * p)


# The same without its jaw, standing on y = 0, two ridged horns grown from its brow.
static func horned_skull(st: SurfaceTool, xf: Transform3D) -> void:
	var DS: GDScript = load("res://scripts/den_skull.gd")
	var up := Vector3(0, -(DS.on_surface(Vector3.DOWN, 2) as Vector3).y, 0)
	skull(st, xf * Transform3D(Basis(), up), 2, 2, OLD_BONE.darkened(0.04))
	for e: float in [-1.0, 1.0]:
		var root: Vector3 = DS.on_surface(Vector3(e * 0.62, 0.72, 0.36).normalized(), 2) + up
		var out := Vector3(e * 0.72, 0.62, 0.1).normalized()
		var pts := []
		var rr := []
		var cc := []
		for i in 11:
			var t := i / 10.0
			pts.append(root + out * (0.1 * t - 0.008) + Vector3(e * 0.016 * sin(t * PI), 0.05 * t * t, -0.045 * sin(t * PI * 0.8)))
			rr.append(lerpf(0.0165, 0.0012, pow(t, 0.8)) * (1.0 + (0.09 if i % 2 == 0 else -0.05) * (1.0 - t)))
			cc.append(_a(Color(0.46, 0.38, 0.28).lerp(Color(0.13, 0.1, 0.09), smoothstep(0.25, 0.9, t)), 0.35 if i % 2 == 1 and t < 0.8 else 0.0))
		tube(st, xf, BONE + 0.4, pts, rr, cc, 7, Vector3.FORWARD, true)


# A globe of the world below, its middle at xf's origin: black land adrift on lava.
static func lava_globe(st: SurfaceTool, xf: Transform3D, r: float, rows := 11, n := 20, ember := 0.0) -> void:
	DG._sheet(st, xf, LAVA + 0.3, rows, n, func(i: int, j: int) -> Array:
		var th := lerpf(-PI * 0.5, PI * 0.5, float(i) / rows)
		var a := TAU * (j % n) / n
		var k := cos(th) if i > 0 and i < rows else 0.0
		return [Vector3(cos(a) * k, sin(th), sin(a) * k) * r, Color(0.2, 0.1, 0.08, ember), Vector2(float(j) / n, float(i) / rows)])


# ---------------------------------------------------------------- candles

# A pillar candle standing at `at`: its foot spread a little (not one that stands in a puddle), its lip melted round a pool, a
# bent wick. No runs down it.
static func candle(st: SurfaceTool, at: Vector3, r: float, h: float, wax: Color, n := 12, seed := 0.0, foot := true) -> void:
	var prof := [[1.07, 0.0], [0.99, 0.009], [0.985, h - 0.006], [0.87, h], [0.62, h - minf(0.007, r * 0.2)], [0.0, h - minf(0.008, r * 0.24)]]
	if not foot:
		prof.remove_at(0)
		prof[0][1] = 0.0
	var lip := prof.size() - 4
	var ph := seed * 40.0
	DG._sheet(st, Transform3D(Basis(), at), WAX + clampf(seed, 0.0, 0.9), prof.size() - 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var q: Array = prof[i]
		var y: float = q[1]
		if i == lip or i == lip + 1:
			y += (0.5 * sin(a + ph) + 0.35 * sin(a * 2.0 - ph)) * r * 0.1
		var rr := r * float(q[0]) * (1.0 + 0.018 * sin(a * 2.0 + ph) + (0.05 * sin(a * 3.0 - ph) if i == 0 and foot else 0.0))
		return [Vector3(cos(a) * rr, y, sin(a) * rr), wax if i < lip + 2 else wax.lightened(0.05), Vector2(float(j) / n, h + 0.022 - y)])
	var w := at + Vector3(0, h - 0.01, 0)
	tube(st, Transform3D(Basis(), w), IRON, [Vector3.ZERO, Vector3(0.0004, 0.013, 0), Vector3(0.0022, 0.021, 0.0006)], [0.0021, 0.0019, 0.0009], Color(0.1, 0.08, 0.075), 3)


# The wax a cluster of candles stands in: a thin spread with a round edge.
static func puddle(st: SurfaceTool, at: Vector3, rx: float, rz: float, wax: Color, seed: float) -> void:
	var n := 16
	DG._sheet(st, Transform3D(Basis(), at), WAX + 0.4, 2, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var k: float = [1.0, 0.94, 0.0][i] * (1.0 + 0.12 * sin(a * 2.0 + seed * 5.0) + 0.08 * sin(a * 5.0 - seed * 3.0))
		return [Vector3(cos(a) * rx * k, [0.0, 0.0045, 0.0055][i], sin(a) * rz * k), wax, Vector2(float(j) / n, 0.2)])
