# The two surfaces of glory_dome.gd: gold, and an inlay that is also its marble (the veins and polish of the Pearly Gates' marble,
# cloud_houses.gd, but lit so that it stays creamy in the shade).
#   gold    polished gold. Its reflections are worked out from the way it faces (bright paving below, a dark line of land, a
#           bright morning sky), so it stays warm metal under any sky and on Low. COLOR the metal; its alpha times ten the pattern
#           cut into it: 10 plain, 9 a feather's barbs (UV -1..1 across, 0..1 along), 8 plumage (UV a Surf's), 7 a running vine
#           (UV.x one repeat, UV.y 0..1 across), 6 a twisted cord (UV.x across), 5 satin,
#           4 a molding of upright leaves (UV.x one leaf, UV.y up it).
#   inlay   the marble floor with its halo, the painted vault, the colored glass. COLOR.r the look (0, 0.5, 1); alpha times ten:
#           10 floor (UV meters on a floor 4.6 m in radius), 8 vault (UV 16 units round, y up in the same scale), 7 the wall under it
#           (UV.x a window each, y meters from their middle), 5 a sun, 4 a window in its gold ring (UV its middle 0, its rim 1),
#           3 a wall inside, a winged halo inlaid over each pier (UV from the halo's middle, 1 = a meter on the rotunda), 2 plain
#           marble (COLOR.g its shade, COLOR.b how much light it catches from the ground). A morning sky lights every shadow blue:
#           marble takes less of that and gets some of the light a sunlit pavement throws back instead.
# Patterns live in UV, so a piece scaled on a map keeps them. All of them fade before they get finer than a pixel. Nothing pulses.
extends RefCounted

const CH = preload("res://scripts/cloud_houses.gd")

static var _mats := {}


static func material(bucket: String) -> Material:
	if not _mats.has(bucket):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(GOLD if bucket == "gold" else INLAY)
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[bucket] = m
	return _mats[bucket]


static func night_materials() -> Array:
	return [material("gold"), material("inlay")]


static func materials() -> Array:
	return [material("gold"), material("inlay")]


# What polished metal sees along r: how bright, 0.15 to 1.5.
const _ENV := """
float env_of(vec3 r) {
	float a = atan(r.x, r.z);
	float side = 0.5 + 0.3 * sin(a * 2.0 + 0.8) + 0.2 * sin(a * 5.0 + 2.0);
	float low = mix(0.86, 0.16, smoothstep(-0.8, -0.06, r.y)) * mix(0.82, 1.1, side);
	float high = mix(1.5, 0.52, smoothstep(0.08, 0.75, r.y)) * mix(0.66, 1.16, side);
	return mix(low, high, smoothstep(-0.05, 0.07, r.y));
}
// deep amber where it is dark, its own color in the middle, nearly white where the sky's edge shines in it
vec3 metal_of(vec3 tint, float e) {
	vec3 deep = tint * mix(vec3(0.8, 0.5, 0.3), tint, 0.3);
	return mix(deep, tint, smoothstep(0.12, 0.8, e)) * (e + 0.1) + vec3(1.0, 0.9, 0.7) * max(e - 1.0, 0.0) * 1.1;
}
"""

const GOLD := """
shader_type spatial;
render_mode diffuse_burley;
uniform float night = 0.0;
""" + _ENV + """
// how far a place is from a scroll winding in to its middle; k the room between its turns, r1 its rim
float coil(vec2 d, float r1, float k) {
	float r = length(d);
	return max(abs(fract(r / k - atan(d.y, d.x) / TAU + 0.5) - 0.5) * k, r - r1);
}
float leaf(vec2 p, vec2 c, float a, vec2 s) {
	vec2 d = p - c;
	d = vec2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a)) / s;
	return (length(vec2(d.x, d.y * (1.25 + 0.6 * d.x))) - 1.0) * s.y;
}
// how high the cut pattern stands, 0..1
float relief(int id, vec2 u) {
	if (id == 9) {        // barbs either side of a quill
		float a = abs(u.x);
		float barb = 0.5 + 0.5 * cos(TAU * (u.y * 11.0 - a * 2.2));
		return max(barb * smoothstep(0.05, 0.2, a) * 0.6, 1.0 - smoothstep(0.03, 0.12, a));
	}
	if (id == 8) {        // plumage: rows of small round feathers, each hanging over the next
		vec2 q = vec2(u.x * 5.0, -u.y * 5.5);
		float row = floor(q.y);
		float fy = fract(q.y);
		float x1 = q.x + 0.5 * mod(row, 2.0);
		float x0 = q.x + 0.5 * mod(row + 1.0, 2.0);
		float f0 = fract(x0) * 2.0 - 1.0;
		float f1 = fract(x1) * 2.0 - 1.0;
		float s = 0.72 * sqrt(max(1.0 - f0 * f0, 0.0));
		bool over = fy < s;
		float along = over ? 1.0 + fy : fy;
		float across = over ? f0 : f1;
		float quill = 1.0 - smoothstep(0.03, 0.14, abs(across));
		float barb = 0.5 + 0.5 * cos(TAU * (along * 5.0 - abs(across) * 1.6));
		return along * 0.5 + 0.12 * quill + 0.09 * barb - 0.12 * across * across;
	}
	if (id == 7) {        // a vine running along, a coil and leaves in each bend
		float x = fract(u.x) * 2.0;
		vec2 q = x < 1.0 ? vec2(x, u.y) : vec2(x - 1.0, 1.0 - u.y);
		float rise = 0.3 * PI * cos(PI * q.x);
		float d = abs(q.y - 0.5 - 0.3 * sin(PI * q.x)) / sqrt(1.0 + rise * rise) - 0.055;
		vec2 c = q - vec2(0.5, 0.4);
		d = min(d, coil(c, 0.27, 0.155) - 0.034);
		d = min(d, length(c) - 0.065);
		d = min(d, leaf(q, vec2(0.93, 0.2), 0.95, vec2(0.19, 0.075)));
		d = min(d, leaf(q, vec2(0.1, 0.16), 2.3, vec2(0.15, 0.06)));
		d = min(d, leaf(q, vec2(0.13, 0.84), 0.5, vec2(0.13, 0.055)));
		return smoothstep(0.014, -0.05, d);
	}
	if (id == 6) {        // twisted cord
		return 0.5 + 0.5 * cos(TAU * (u.y * 2.0 + u.x * 1.5));
	}
	if (id == 4) {        // a row of upright leaves, a dart between every two
		float x = abs(fract(u.x) * 2.0 - 1.0);
		float edge = u.y - (1.0 - 0.95 * x * x * x);
		float body = smoothstep(0.02, -0.16, edge) * (1.0 - 0.55 * x);
		float vein = 1.0 - smoothstep(0.04, 0.16, x);
		return max(body + 0.2 * vein * step(edge, 0.0), 0.5 * smoothstep(0.86, 1.0, x) * smoothstep(0.1, 0.4, u.y));
	}
	return 0.0;
}
void fragment() {
	int id = int(COLOR.a * 10.0 + 0.5);
	vec3 tint = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	// (how UV lies on the surface; taken here, outside every branch)
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	float fine = max(length(ux), length(uy));
	vec3 n = normalize(NORMAL);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float det = dot(px, a);
	det = abs(det) < 1e-12 ? 1e-12 : det;
	vec3 gu = (a * ux.x + b * uy.x) / det;
	vec3 gv = (a * ux.y + b * uy.y) / det;
	float amp = id == 9 ? 0.09 / max(length(gu), 0.001) : id == 8 ? 0.055 / max(length(gu), 0.001) : id == 7 ? 0.05 / max(length(gv), 0.001) : id == 6 ? 0.012 / max(length(gu), 0.001) : id == 4 ? 0.09 / max(length(gu), 0.001) : 0.0;
	float busy = id == 9 ? 11.0 : id == 8 ? 6.0 : id == 7 ? 5.0 : id == 4 ? 3.0 : 2.0;
	float show = 1.0 - smoothstep(0.16, 0.6, fine * busy);
	float h = 0.6;
	if (id < 10 && id != 5 && show > 0.0) {
		float e = 0.01;
		h = relief(id, UV);
		float hx = clamp((relief(id, UV + vec2(e, 0.0)) - h) / e, -14.0, 14.0);
		float hy = clamp((relief(id, UV + vec2(0.0, e)) - h) / e, -14.0, 14.0);
		n = normalize(n - (gu * hx + gv * hy) * amp * show);
	}
	h = mix(0.6, h, show);
	float e = env_of((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz);
	float dull = id == 7 ? 1.0 - h : id == 8 ? 0.35 : id == 5 ? 0.7 : 0.0;
	e = mix(e, 0.62, dull * 0.6);                                   // (satin ground, polished ornament)
	float cut = id == 7 ? mix(0.5, 1.05, h) : id == 8 ? mix(0.62, 1.08, clamp(h, 0.0, 1.0)) : id == 9 ? mix(0.82, 1.06, h) : id == 6 ? mix(0.78, 1.04, h) : id == 4 ? mix(0.66, 1.06, clamp(h, 0.0, 1.0)) : 1.0;
	tint *= vec3(cut, pow(max(cut, 0.0), 1.4), pow(max(cut, 0.0), 1.9));   // (hollows go amber, never gray)
	NORMAL = n;
	ALBEDO = tint * vec3(0.44, 0.39, 0.33);   // (a little redder than the reflection: sunlight alone would turn it lemon)
	METALLIC = 0.45;
	ROUGHNESS = mix(0.18, 0.4, dull);
	SPECULAR = 0.75;
	EMISSION = metal_of(tint, e) * 0.5 * (1.0 - 0.75 * night);
}
"""

const INLAY := """
shader_type spatial;
render_mode diffuse_burley;
uniform float night = 0.0;
varying vec3 lp;
""" + CH._NOISE + _ENV + """
void vertex() {
	lp = VERTEX;
}
vec3 look3(int k, vec3 a, vec3 b, vec3 c) {
	return k == 0 ? a : k == 1 ? b : c;
}
// a line of half width w, never thinner than a pixel, only fainter
float line(float d, float w, float aa) {
	float ww = max(w, aa * 0.6);
	return (1.0 - smoothstep(ww - aa * 0.5, ww + aa * 0.5, abs(d))) * min(w / ww, 1.0);
}
float inside(float d, float aa) {
	return 1.0 - smoothstep(-aa * 0.5, aa * 0.5, d);
}
// a star with four long points and four short ones: under 0 inside
float star(vec2 p, float r) {
	vec2 q = sqrt(abs(p));
	vec2 t = sqrt(abs(vec2(p.x + p.y, p.x - p.y)) * 0.7071);
	return min(pow(q.x + q.y, 2.0) - r, pow(t.x + t.y, 2.0) - r * 0.62);
}
// a leaf from r0 to r1 out along angle a, w half its width: d the nearest leaf's edge (under 0 inside), lean the way its half tips
void leaf(vec2 p, float a, float r0, float r1, float w, inout float d, inout vec2 lean) {
	vec2 along = vec2(cos(a), sin(a));
	vec2 across = vec2(-along.y, along.x);
	vec2 q = vec2(dot(p, along) - (r0 + r1) * 0.5, dot(p, across));
	vec2 e = vec2((r1 - r0) * 0.5, w * (0.92 + 0.22 * clamp(q.x / (r1 - r0) * 2.0, -1.0, 1.0)));
	float k0 = length(q / e);
	float dd = k0 * (k0 - 1.0) / max(length(q / (e * e)), 0.001);
	if (dd < d) {
		d = dd;
		float s = clamp(q.y / (w * 0.35), -1.0, 1.0);
		lean = across * s * 0.55 + along * 0.22 * sin(TAU * (q.x - abs(q.y) * 0.8) * 22.0);
	}
}
void fragment() {
	int id = int(COLOR.a * 10.0 + 0.5);
	int k = int(COLOR.r * 2.0 + 0.5);
	vec2 u = UV;
	float aa = max(length(fwidth(u)), 1e-5);
	vec3 nn = normalize(NORMAL);
	// (which way u and v run over the surface, for the rounded rings; outside every branch)
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	vec3 ca = cross(py, nn);
	vec3 cb = cross(nn, px);
	float hand = dot(px, ca) < 0.0 ? -1.0 : 1.0;
	vec3 gu = (ca * ux.x + cb * uy.x) * hand;
	vec3 gv = (ca * ux.y + cb * uy.y) * hand;
	gu /= max(length(gu), 1e-9);
	gv /= max(length(gv), 1e-9);
	vec2 tilt = vec2(0.0);    // how far the surface leans outward there
	float bounce = 0.0;       // light from the pavement, 0..1
	float far = length(fwidth(lp));
	float ndv = clamp(dot(nn, VIEW), 0.0, 1.0);
	float cloud = n3(lp * 1.1 + 3.0) * 0.6 + n3(lp * 2.7) * 0.4;
	vec3 gold = look3(k, vec3(0.97, 0.77, 0.34), vec3(0.94, 0.68, 0.52), vec3(0.85, 0.6, 0.26));
	vec3 col = vec3(0.5);
	float g = 0.0;            // how much of it is gold
	float rough = 0.28;
	float glow = 0.0;         // lit from behind
	if (id == 10) {
		vec3 pale = look3(k, vec3(0.965, 0.935, 0.875), vec3(0.965, 0.89, 0.865), vec3(0.2, 0.175, 0.18));
		vec3 warm = look3(k, vec3(0.88, 0.735, 0.49), vec3(0.85, 0.6, 0.585), vec3(0.43, 0.075, 0.06));
		vec3 cool = look3(k, vec3(0.6, 0.71, 0.83), vec3(0.7, 0.56, 0.71), vec3(0.09, 0.07, 0.075));
		float r = length(u);
		float an = atan(u.x, u.y);
		float s16 = TAU / 16.0;
		float f16 = abs(fract(an / s16) - 0.5) * s16;            // from the middle of a sixteenth
		float g16 = s16 * 0.5 - f16;                             // from its edge
		float s32 = TAU / 32.0;
		float f32 = abs(fract(an / s32) - 0.5) * s32;
		col = pale;
		// the sun: sixteen long rays, sixteen short ones between
		float ray1 = r * sin(g16) - 0.185 * (1.0 - (r - 0.42) / 1.5);
		float ray2 = r * sin(f16) - 0.11 * (1.0 - (r - 0.42) / 0.95);
		float sun = step(0.42, r) * step(r, 1.95);
		col = mix(col, warm, inside(ray1, aa) * sun);
		col = mix(col, cool, inside(ray2, aa) * (1.0 - inside(ray1, aa)) * sun);
		g = max(g, line(ray1, 0.011, aa) * sun);
		g = max(g, line(ray2, 0.008, aa) * sun * (1.0 - inside(ray1, aa)));
		col = mix(col, warm, inside(r - 0.42, aa));
		g = max(g, inside(star(u, 0.36), aa));
		g = max(g, line(r - 0.42, 0.03, aa));
		// the halo round it, small feathers in a colored band
		float band = inside(abs(r - 2.24) - 0.2, aa);
		col = mix(col, cool, band);
		vec2 fe = vec2(r * f32, r - 2.24);
		float feather = max(fe.x - 0.075 * sqrt(max(1.0 - pow(abs(fe.y / 0.15), 2.0), 0.0)) * (0.75 - 1.6 * fe.y), abs(fe.y) - 0.15);
		g = max(g, inside(feather, aa) * (1.0 - 0.8 * line(fe.x, 0.006, aa)));
		g = max(g, line(r - 2.04, 0.022, aa));
		g = max(g, line(r - 2.44, 0.022, aa));
		// the paving: sixteen fields, a diamond in each, every other one warmer
		float field = step(2.44, r) * step(r, 3.42);
		float odd = mod(floor(an / s16), 2.0);
		col = mix(col, mix(pale, warm, 0.22), field * odd);
		g = max(g, line(r * sin(g16), 0.009, aa) * field);
		float gem = r * sin(f16) * 1.5 + abs(r - 2.94) - 0.27;
		col = mix(col, mix(cool, pale, 0.25), inside(gem, aa) * field);
		g = max(g, line(gem, 0.012, aa) * field);
		g = max(g, line(r - 3.42, 0.026, aa));
		col = mix(col, mix(pale, warm, 0.5), inside(abs(r - 3.5) - 0.055, aa));
		g = max(g, line(r - 3.575, 0.01, aa));
		g = max(g, line(r - 4.4, 0.016, aa));
		// marble: soft clouds, a few veins, all of them gone before they are fine
		float wv = n3(lp * 0.9 + vec3(7.0, 2.0, 5.0));
		float v = abs(fract(dot(lp, vec3(0.55, 0.4, 0.3)) * 0.8 + wv * 2.2) - 0.5);
		float vein = (1.0 - smoothstep(0.0, 0.035, v)) * (1.0 - smoothstep(0.01, 0.05, far));
		col *= 1.0 - 0.13 * vein * cloud;
		col *= 0.95 + 0.07 * cloud;
		rough = 0.2;
		bounce = 0.6;
	} else if (id == 8) {
		float t = clamp(u.y / 5.2, 0.0, 1.0);
		vec3 foot = look3(k, vec3(0.66, 0.83, 0.97), vec3(0.93, 0.76, 0.82), vec3(0.62, 0.2, 0.08));
		vec3 mid = look3(k, vec3(0.32, 0.55, 0.88), vec3(0.72, 0.5, 0.72), vec3(0.27, 0.05, 0.06));
		vec3 crown = look3(k, vec3(1.0, 0.94, 0.76), vec3(1.0, 0.9, 0.82), vec3(0.93, 0.42, 0.12));
		col = mix(foot, mid, smoothstep(0.0, 0.42, t));
		col = mix(col, crown, smoothstep(0.5, 0.95, t));
		// painted clouds heaped along its foot
		float puff = n3(lp * vec3(1.5, 2.4, 1.5) + 11.0) * 0.6 + n3(lp * vec3(3.3, 5.0, 3.3)) * 0.4;
		float bank = smoothstep(0.0, 0.16, puff - 0.25 - u.y * 0.42);
		col = mix(col, look3(k, vec3(1.0, 0.98, 0.95), vec3(1.0, 0.94, 0.93), vec3(0.16, 0.12, 0.13)), bank * 0.9);
		// stars in rings, smaller toward the top as the vault draws in
		vec2 c = u * 1.5;
		float row = floor(c.y);
		vec2 q = vec2(fract(c.x + 0.5 * mod(row, 2.0)) - 0.5, fract(c.y) - 0.5);
		float sky = step(1.0, row) * step(row, 5.0);
		g = max(g, inside(star(q, mod(row, 2.0) < 0.5 ? 0.36 : 0.25), aa * 1.5) * sky);
		// golden rays coming down from the sun in the top
		float rx = abs(fract(u.x) - 0.5);
		float rays = rx - 0.34 * smoothstep(3.55, 5.4, u.y);
		g = max(g, inside(rays, aa) * step(3.55, u.y));
		rough = 0.62;
		glow = 0.2 + 0.25 * t;
	} else if (id == 7) {
		col = look3(k, vec3(0.97, 0.945, 0.89), vec3(0.96, 0.85, 0.83), vec3(0.2, 0.17, 0.175));
		vec2 p = vec2((fract(u.x) - 0.5) * 1.335, u.y);
		float r = length(p);
		vec3 lamp = look3(k, vec3(1.0, 0.9, 0.64), vec3(1.0, 0.84, 0.74), vec3(1.0, 0.42, 0.12));
		float pane = inside(r - 0.27, aa);
		col = mix(col, lamp, pane);
		glow = pane * (0.95 - 1.7 * r);
		bounce = 1.0 - pane;
		g = max(g, line(r - 0.3, 0.035, aa));
		tilt = p / max(r, 0.01) * clamp((r - 0.3) / 0.035, -1.0, 1.0) * step(abs(r - 0.3), 0.035) * 0.9;
		g = max(g, line(r - 0.385, 0.01, aa));
		g = max(g, inside(star(p, 0.21), aa * 1.5));
		// a gold panel with a long feather between every two windows
		vec2 w = vec2(0.6675 - abs(p.x), p.y);
		float frame = max(w.x - 0.17, abs(w.y) - 0.56);
		g = max(g, line(frame, 0.012, aa));
		float fea = max(w.x - 0.085 * sqrt(max(1.0 - pow(abs(w.y / 0.44), 2.0), 0.0)) * (0.8 + 0.5 * w.y), abs(w.y) - 0.44);
		g = max(g, inside(fea, aa));
		tilt -= vec2(sign(p.x) * clamp(w.x / 0.03, 0.0, 1.0) * 0.55 * inside(fea, aa), 0.0);
		rough = 0.45;
	} else if (id == 5) {
		float r = length(u);
		col = look3(k, vec3(1.0, 0.92, 0.7), vec3(1.0, 0.86, 0.76), vec3(1.0, 0.5, 0.14));
		glow = 0.75 - 0.3 * r;
		g = inside(star(u, 0.55), aa * 1.5) * 0.7;
	} else if (id == 3 || id == 2) {
		col = look3(k, vec3(0.985, 0.955, 0.895), vec3(0.97, 0.868, 0.84), vec3(0.235, 0.205, 0.21)) * mix(vec3(0.95, 0.93, 0.9), vec3(1.0), id == 3 ? 1.0 : COLOR.g);
		float wv = n3(lp * 0.9 + vec3(7.0, 2.0, 5.0));
		float v = abs(fract(dot(lp, vec3(0.55, 0.4, 0.3)) * 0.8 + wv * 2.2) - 0.5);
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.035, v)) * (1.0 - smoothstep(0.01, 0.05, far)) * cloud;
		bounce = COLOR.b;
		rough = 0.32;
		if (id == 3) {
			vec2 p = vec2(abs(u.x), u.y);
			float r = length(p);
			float d = 9.0;
			vec2 lean = vec2(0.0);
			leaf(p, 0.66, 0.255, 0.56, 0.05, d, lean);
			leaf(p, 0.34, 0.255, 0.8, 0.062, d, lean);
			leaf(p, 0.03, 0.255, 0.74, 0.055, d, lean);
			leaf(p, -1.5708, 0.255, 0.92, 0.07, d, lean);
			leaf(p, -1.17, 0.255, 0.7, 0.055, d, lean);
			tilt = lean * inside(d, aa) * (1.0 - smoothstep(0.004, 0.02, aa));
			float ringed = abs(r - 0.2) - 0.03;
			tilt += p / max(r, 0.01) * clamp((r - 0.2) / 0.03, -1.0, 1.0) * step(ringed, 0.0) * 0.9;
			d = min(d, ringed);
			g = max(inside(d, aa), inside(star(p, 0.13), aa * 1.5));
			tilt.x *= u.x < 0.0 ? -1.0 : 1.0;
			col *= mix(vec3(1.0), vec3(0.6, 0.42, 0.26), 0.8 * line(d - 0.005, 0.005, aa));   // (a cut line round it)
		}
	} else {
		float rim_at = 0.72;
		float full = length(u);
		float bead = (full - 0.86) / 0.14;
		tilt = u / max(full, 0.01) * clamp(bead, -1.0, 1.0) * step(rim_at, full);
		u /= rim_at;
		float r = length(u);
		float s8 = TAU / 8.0;
		float an = atan(u.x, u.y);
		float spoke = r * sin(abs(fract(an / s8) - 0.5) * s8);
		vec3 rim = look3(k, vec3(1.0, 0.66, 0.24), vec3(1.0, 0.55, 0.48), vec3(0.95, 0.24, 0.06));
		vec3 heart = look3(k, vec3(1.0, 0.86, 0.55), vec3(1.0, 0.82, 0.72), vec3(1.0, 0.56, 0.18));
		col = r < 0.55 ? heart : rim;
		glow = 0.66 - 0.25 * min(r * r, 1.0);
		g = max(line(r - 0.55, 0.035, aa), line(spoke, 0.03, aa) * step(0.55, r));
		g = max(g, inside(star(u, 0.44), aa * 1.5));
		g = max(g, 1.0 - inside(r - 1.0, aa));
		rough = 0.12;
	}
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	gold = pow(max(gold, vec3(0.0)), vec3(2.2));
	nn = normalize(nn + gu * tilt.x + gv * tilt.y);
	float e = env_of((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz);
	vec3 metal = metal_of(gold, mix(e, 0.8, 0.25));
	bool lit = id == 4 || id == 5 || id == 7;
	vec3 emit = col * glow * (lit ? mix(0.8, 1.0, night) : 1.0 - 0.5 * night);
	if (id == 4) {
		emit += vec3(0.75, 0.85, 1.0) * e * (0.05 + 0.4 * pow(1.0 - ndv, 4.0)) * (1.0 - 0.8 * night);
	}
	emit += col * vec3(1.0, 0.85, 0.63) * bounce * (0.29 - 0.07 * (INV_VIEW_MATRIX * vec4(nn, 0.0)).y) * (1.0 - 0.85 * night);
	AO = mix(1.0 - 0.62 * bounce * (1.0 - night), 1.0, g);
	NORMAL = nn;
	ALBEDO = mix(lit ? col * (1.0 - 0.6 * min(glow * 2.0, 1.0)) : col, gold * vec3(0.44, 0.39, 0.33), g);
	METALLIC = 0.45 * g;
	ROUGHNESS = mix(rough, 0.22, g);
	SPECULAR = mix(0.55, 0.75, g);
	EMISSION = mix(emit, metal * 0.5 * (1.0 - 0.7 * night), g);
}
"""
