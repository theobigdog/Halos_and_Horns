# The goods on show in the shops (Ted, Dec 23: the food in the displays did not match the rest of the builds): the bakery's
# pastries, cakes and dough, the glass they stand behind, and what the shaders of the market's bins share with them.
# Everything goes into one bucket, "goods" ("goods_warm" in a hot oven), whose corners say what they are made of:
#   UV2.y  the substance (one of the numbers below) + a seed (0 to 0.98) that varies it
#   COLOR  the color as seen; its alpha means something of its own in each substance (how browned, how deep the piping...)
#   UV     where on the thing it is (the shaders draw pleats, piping, seeds and layers from it, so the meshes stay light)
# A surface tool for the bucket must come from tool() (UV and UV2 from its first corner on).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const CRUST := 0      # baked: alpha how brown
const FLAKY := 1      # croissant: UV.x 0 under the layer above .. 1 at its own edge; alpha how brown
const GLAZE := 2      # poured glaze, ganache: alpha 0 at its thin edge
const CREAM := 3      # buttercream: alpha how deep the piping; UV.x in ridges, UV.y in coils
const SPONGE := 4
const BERRY := 5      # alpha over 0.7 a strawberry (seeds), 0.3 to 0.7 a raspberry, under 0.3 smooth with a bloom
const PAPER := 6      # a cupcake's case: UV.x in pleats; alpha over 0.5 striped white
const DOUGH := 7      # raw
const SHELL := 8      # a macaron's
const FOOT := 9       # its frilled foot
const SUGARED := 10   # baked, icing sugar settled on what faces up
const JELLY := 11     # custard, curd, glazed fruit
const FONDANT := 12
const SWIRL := 13     # a cinnamon roll's top: UV from its middle, 1 at its rim
const SLICED := 14    # a slice of citrus (alpha 1) or kiwi (alpha 0): UV from its middle, 1 at its rim
const LOAF := 15      # a scored crust: UV.x along -1..1, UV.y across -1..1; alpha how brown
const DOILY := 16     # paper lace: UV in metres from its middle, alpha its half width in metres (deep as it is wide)

const COMMON := """
varying vec3 lp;
varying vec3 ln;
varying flat int sub;
varying flat float sd;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
// value noise, and its slope in yzw
vec4 nd(vec3 x) {
	vec3 i = floor(x); vec3 w = x - i;
	vec3 u = w * w * (3.0 - 2.0 * w); vec3 du = 6.0 * w * (1.0 - w);
	float a = h3(i); float b = h3(i + vec3(1.0, 0.0, 0.0)); float c = h3(i + vec3(0.0, 1.0, 0.0)); float d = h3(i + vec3(1.0, 1.0, 0.0));
	float e = h3(i + vec3(0.0, 0.0, 1.0)); float f = h3(i + vec3(1.0, 0.0, 1.0)); float g = h3(i + vec3(0.0, 1.0, 1.0)); float h = h3(i + vec3(1.0));
	float k1 = b - a; float k2 = c - a; float k3 = e - a; float k4 = a - b - c + d; float k5 = a - c - e + g; float k6 = a - b - e + f;
	float k7 = -a + b + c - d + e - f - g + h;
	return vec4(a + k1 * u.x + k2 * u.y + k3 * u.z + k4 * u.x * u.y + k5 * u.y * u.z + k6 * u.z * u.x + k7 * u.x * u.y * u.z,
		du * vec3(k1 + k4 * u.y + k6 * u.z + k7 * u.y * u.z, k2 + k5 * u.z + k4 * u.x + k7 * u.z * u.x, k3 + k6 * u.x + k5 * u.y + k7 * u.x * u.y));
}
// how much of a pattern f to the metre can be seen where a pixel is w metres wide
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.8, f * w); }
// the normal nn tilted by g, the slope (metres a unit) of a height drawn over q, whatever q measures (even if it only runs one way)
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	float hx = dot(g, dFdx(q)); float hy = dot(g, dFdy(q));
	vec3 r1 = cross(py, nn);
	float det = dot(px, r1);
	if (abs(det) < 1e-14) { return nn; }
	vec3 s = (hx * r1 + hy * cross(nn, px)) / det;
	return normalize(nn - s / max(1.0, length(s) * 0.7));   // (never past its own edge)
}
"""

const CODE := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;   // (petals and leaves are single sheets)
uniform float warm = 0.0;   // (in a hot oven: a glow)
COMMON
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
	float w = length(fwidth(lp)) * 0.7;
	float rough = 0.6;
	float spec = 0.35;
	float sss = 0.0;
	float ao = 1.0;
	vec3 g = vec3(0.0);     // the height's slope in space
	vec2 gq = vec2(0.0);    // and over UV
	float s90 = seen(95.0, w);
	float s300 = seen(320.0, w);
	vec4 n1 = nd(lp * 27.0 + sd);
	vec4 n2 = nd(lp * 95.0 + sd * 2.0);
	vec4 n3 = nd(lp * 320.0);
	n2.x = mix(0.5, n2.x, s90);
	n3.x = mix(0.5, n3.x, s300);
	if (sub <= 1 || sub == 10 || sub == 13 || sub == 15) {
		// ---- baked
		vec3 pale = mix(c, vec3(0.97, 0.85, 0.6), 0.5);
		vec3 dark = c * vec3(0.66, 0.47, 0.33);
		float br = clamp(a + (n1.x - 0.5) * 0.45 + (n2.x - 0.5) * 0.16, 0.0, 1.0);
		float lam = 0.0;
		if (sub == 1) {
			// the layers of butter dough, showing where one roll comes out from under the next
			float x = q.x + (n1.x - 0.5) * 0.12;
			float sheets = 0.5 + 0.5 * cos(x * 34.0 + n2.x * 2.0);
			lam = (1.0 - smoothstep(0.1, 0.62, x)) * (0.35 + 0.65 * sheets) * smoothstep(0.75, 0.2, w * 130.0);
			br = br * 0.85 + 0.25 * smoothstep(0.55, 1.0, q.x) - 0.3 * (1.0 - smoothstep(0.0, 0.4, x));
			float grain = nd(vec3(q.x * 9.0 + sd, q.y * 2.5, sd) * 3.0).x;
			br += (grain - 0.5) * 0.18;
			ao = mix(0.55, 1.0, smoothstep(0.0, 0.16, q.x));
			gq.x = 0.0012 * sin(x * 34.0) * (1.0 - smoothstep(0.1, 0.62, x)) * 0.5 * seen(300.0, w);
		}
		float ic = 0.0;
		if (sub == 13) {
			// the coil of cinnamon, and icing run over it
			float r = length(q);
			float turns = r * 3.4 - atan(q.y, q.x) / 6.28318;
			float s = abs(fract(turns + (n1.x - 0.5) * 0.12) - 0.5) * 2.0;
			float gap = smoothstep(0.62, 0.93, s) * smoothstep(1.02, 0.9, r);
			br = mix(br, br + 0.22, 1.0 - s);
			c = mix(c, c, 0.0);
			ao *= 1.0 - 0.62 * gap;
			ic = smoothstep(0.5, 0.56, nd(vec3(q * 2.3, sd)).x * 0.7 + nd(vec3(q * 5.5, sd + 4.0)).x * 0.3 + 0.1 * (1.0 - r) - 0.02);
			vec3 cin = vec3(0.4, 0.18, 0.07);
			pale = mix(pale, cin, gap); dark = mix(dark, cin * 0.7, gap); c = mix(c, cin, gap);
		}
		float cut = 0.0;
		if (sub == 15) {
			// three slashes, opened in the heat: pale and torn inside, a dark ear along one side
			float x = q.x * 1.75 + q.y * 0.42 + (n1.x - 0.5) * 0.08;
			float k = clamp(floor(x + 1.5), 0.0, 2.0) - 1.0;
			float dx = x - k;
			float open = 0.2 * sqrt(max(0.0, 1.0 - q.y * q.y * 2.4));
			cut = smoothstep(open, open - 0.05, abs(dx)) * step(0.02, open);
			float ear = smoothstep(open + 0.13, open, dx) * step(open - 0.03, dx) * step(0.02, open);
			br = clamp(br + 0.45 * ear, 0.0, 1.0) * (1.0 - cut) + cut * (0.05 + 0.25 * n2.x);
			ao = mix(ao, 0.8, cut * smoothstep(open - 0.1, open, abs(dx)));
			gq.x = (cut * dx * 0.03 - ear * 0.006);
		}
		c = br < 0.5 ? mix(pale, c, br * 2.0) : mix(c, dark, br * 2.0 - 1.0);
		c = mix(c, pale * 1.02, lam * 0.75);
		float blis = smoothstep(0.62, 0.82, n2.x) * (1.0 - cut);
		c *= 1.0 + 0.14 * blis + 0.05 * (n3.x - 0.5);
		g = n1.yzw * 27.0 * 0.0011 + n2.yzw * 95.0 * 0.00035 * s90 + n3.yzw * 320.0 * mix(0.00005, 0.0002, cut) * s300;
		rough = mix(0.72, 0.4, clamp(br * 1.2, 0.0, 1.0)) + 0.3 * max(lam, cut);
		spec = 0.36;
		sss = 0.12;
		if (sub == 10) {   // icing sugar, sifted over it
			float su = smoothstep(0.2, 0.75, ln.y + (n1.x - 0.5) * 0.9) * smoothstep(0.28, 0.6, n2.x * 0.55 + n3.x * 0.45 + 0.14);
			c = mix(c, vec3(0.97, 0.96, 0.94), su * 0.9);
			rough = mix(rough, 0.95, su);
			spec = mix(spec, 0.2, su);
		}
		if (ic > 0.0) {
			c = mix(c, vec3(0.98, 0.965, 0.93), ic * 0.96);
			ao = mix(ao, 1.0, ic);
			g *= 1.0 - 0.8 * ic;
			rough = mix(rough, 0.2, ic);
			sss = 0.4 * ic;
		}
	} else if (sub == 2) {
		c = mix(c * 1.1 + 0.02, c, smoothstep(0.0, 0.5, a)) * (0.95 + 0.1 * n1.x);
		g = n1.yzw * 27.0 * 0.0007;
		rough = 0.14 + 0.08 * n2.x;
		spec = 0.5;
		sss = 0.2;
	} else if (sub == 3) {
		// piped: rounded ridges with sharp valleys, wound in coils
		float r = abs(sin(PI * q.x));
		float k = abs(sin(PI * q.y));
		float near = smoothstep(1.2, 0.3, length(fwidth(q)));
		ao = 1.0 - a * near * (0.24 * (1.0 - smoothstep(0.0, 0.55, r)) + 0.32 * (1.0 - smoothstep(0.0, 0.55, k)));
		vec2 up = clamp(sin(PI * q) * 5.0, vec2(-1.0), vec2(1.0));   // (eases through the valleys: a coil's edge lies right on one)
		gq = vec2(0.0021 * cos(PI * q.x) * up.x, 0.0085 * cos(PI * q.y) * up.y) * a * near;
		c *= 0.965 + 0.05 * n2.x + 0.03 * n1.x;
		g = n2.yzw * 95.0 * 0.00022 * s90 + n3.yzw * 320.0 * 0.00004 * s300 + n1.yzw * 27.0 * 0.0006;
		rough = 0.5 + 0.1 * n3.x;
		spec = 0.3;
		sss = 0.45;
	} else if (sub == 4) {
		vec4 n0 = nd(lp * 190.0);
		float cr = mix(0.5, n0.x, seen(190.0, w));   // (a fine crumb, a pore here and there)
		float pore = smoothstep(0.7, 0.9, cr) * 0.8 + smoothstep(0.6, 0.95, n3.x) * 0.45;
		c *= (1.02 - 0.2 * clamp(pore, 0.0, 1.0)) * (0.94 + 0.12 * n1.x) * (0.93 + 0.14 * cr);
		g = -(n0.yzw * 190.0 * 0.00022 * seen(190.0, w) + n3.yzw * 320.0 * 0.00008 * s300);
		rough = 0.95;
		spec = 0.15;
		sss = 0.15;
	} else if (sub == 5) {
		rough = 0.2;
		spec = 0.55;
		sss = 0.35;
		c *= 0.92 + 0.16 * n1.x;
		if (a > 0.7) {   // a strawberry: rows of seeds, each in a dimple
			vec2 m = vec2(q.x * 11.0, q.y * 6.5);
			m.x += 0.5 * mod(floor(m.y), 2.0);
			vec2 f = fract(m) - 0.5;
			float d = length(f * vec2(1.7, 1.0));
			float near = seen(1.0, length(fwidth(m)) * 0.8) * smoothstep(0.04, 0.16, q.y) * smoothstep(0.99, 0.9, q.y);
			c *= 1.0 - 0.3 * smoothstep(0.42, 0.2, d) * near;
			c = mix(c, vec3(0.95, 0.74, 0.32), smoothstep(0.2, 0.14, d) * near);
			gq = f * vec2(1.7, 1.0) * 0.004 * smoothstep(0.45, 0.25, d) * near;
		} else if (a > 0.3) {   // a raspberry: drupelets
			vec2 m = vec2(q.x * 9.0, q.y * 6.0);
			m.x += 0.5 * mod(floor(m.y), 2.0);
			vec2 f = fract(m) - 0.5;
			float d = length(f);
			float near = seen(1.0, length(fwidth(m)) * 0.8);
			ao = 1.0 - 0.5 * smoothstep(0.32, 0.56, d) * near;
			gq = -f * 0.009 * near;
		} else if (c.b > c.r) {   // (a blueberry's bloom)
			float bl = smoothstep(0.35, 0.7, n1.x);
			c = mix(c, vec3(0.5, 0.56, 0.72), bl * 0.45);
			rough = mix(0.25, 0.6, bl);
		}
	} else if (sub == 6) {
		float t = abs(fract(q.x) - 0.5) * 2.0;
		float near = seen(1.0, fwidth(q.x) * 1.5);
		if (a > 0.5) { c = mix(c, vec3(0.99, 0.97, 0.94), step(0.5, fract(q.x / 6.0))); }
		ao = mix(0.88, 0.7 + 0.36 * t, near);
		gq.x = 0.0022 * sign(fract(q.x) - 0.5) * near;
		c = mix(c, c * vec3(0.9, 0.8, 0.66), 0.55 * (1.0 - smoothstep(0.0, 0.8, q.y)));   // (butter soaked into it)
		c = mix(c, c * 1.08 + 0.03, smoothstep(0.86, 0.97, q.y));
		rough = 0.75;
		spec = 0.25;
		sss = 0.25;
	} else if (sub == 7) {
		float fl = smoothstep(0.45, 0.75, n1.x * 0.6 + n2.x * 0.4) * smoothstep(0.1, 0.8, ln.y);
		c *= 0.94 + 0.1 * n1.x;
		c = mix(c, vec3(0.985, 0.975, 0.95), fl * 0.55);
		float bub = smoothstep(0.74, 0.86, n2.x);
		c *= 1.0 + 0.05 * bub;
		g = n1.yzw * 27.0 * 0.0014 + n2.yzw * 95.0 * 0.0003 * s90;
		rough = mix(0.62, 0.95, fl);
		spec = 0.28;
		sss = 0.5;
	} else if (sub == 8) {
		c *= 0.965 + 0.06 * n1.x;
		c *= 1.0 - 0.14 * smoothstep(0.76, 0.86, n3.x);
		g = n3.yzw * 320.0 * 0.00004 * s300 + n1.yzw * 27.0 * 0.0004;
		rough = 0.42;
		spec = 0.36;
		sss = 0.3;
	} else if (sub == 9) {
		vec4 n4 = nd(lp * vec3(240.0, 420.0, 240.0));
		float f = mix(0.5, n4.x, seen(300.0, w));
		c *= 0.78 + 0.42 * f;
		c = mix(c, vec3(1.0), 0.12);
		g = n4.yzw * 300.0 * 0.0004 * seen(300.0, w);
		rough = 0.85;
		spec = 0.2;
		sss = 0.3;
	} else if (sub == 11) {
		c *= 0.95 + 0.1 * n1.x;
		g = n1.yzw * 27.0 * 0.0008;
		rough = 0.12 + 0.08 * n2.x;
		spec = 0.5;
		sss = 0.55;
	} else if (sub == 12) {
		c *= 0.975 + 0.04 * n1.x;
		g = n1.yzw * 27.0 * 0.0005 + n3.yzw * 320.0 * 0.000015 * s300;
		rough = 0.4;
		spec = 0.34;
		sss = 0.4;
	} else if (sub == 14) {
		float r = length(q);
		float an = atan(q.y, q.x) / 6.28318;
		if (a > 0.5) {
			float s = abs(fract(an * 9.0) - 0.5) * 2.0;
			vec3 pith = vec3(0.99, 0.97, 0.88);
			vec3 flesh = c * (0.86 + 0.2 * nd(vec3(an * 60.0, r * 7.0, sd)).x);
			float wall = max(smoothstep(0.86, 0.97, s * mix(0.7, 1.0, r)), smoothstep(0.16, 0.08, r));
			c = mix(flesh, pith, max(wall, smoothstep(0.78, 0.84, r)));
			c = mix(c, COLOR.rgb * vec3(1.0, 0.86, 0.6), smoothstep(0.9, 0.95, r));
		} else {
			vec3 fl = c * (0.82 + 0.3 * nd(vec3(an * 40.0, r * 3.0, sd)).x);
			c = mix(vec3(0.93, 0.95, 0.75), fl, smoothstep(0.2, 0.36, r));
			float s = length(vec2((fract(an * 17.0) - 0.5) * r * 1.1, (r - 0.44 - 0.05 * sin(an * 40.0)) * 2.0));
			c = mix(c, vec3(0.07, 0.06, 0.05), smoothstep(0.12, 0.08, s));
			c = mix(c, vec3(0.45, 0.36, 0.2), smoothstep(0.94, 0.98, r));
		}
		g = n2.yzw * 95.0 * 0.0002 * s90;
		rough = 0.16;
		spec = 0.5;
		sss = 0.45;
	} else {
		// paper lace: a scalloped rim, a ring of holes in each scallop, petals round the middle
		vec2 e = abs(q);
		float hw = a;
		vec2 edge = vec2(c.r, hw);      // (red: the half length)
		vec2 m = edge - e;
		float along = m.x < m.y ? q.y : q.x;
		float into = min(m.x, m.y);
		float sc = abs(fract(along / 0.03) - 0.5) * 0.03;
		float rim = into - 0.007 + sqrt(max(0.0, 0.015 * 0.015 - sc * sc)) * 0.45;
		float hole = length(vec2(sc, into - 0.017)) - 0.0045;
		hole = min(hole, length(vec2(abs(sc - 0.015), into - 0.031)) - 0.0035);
		hole = min(hole, length(vec2(abs(sc - 0.0075) - 0.002, (into - 0.043) * 0.6)) - 0.003);
		float px = max(w, 0.0004);
		float paper = smoothstep(-px, px, rim) * smoothstep(-px, px, hole);
		vec3 tray = vec3(0.86, 0.72, 0.75);
		c = mix(tray, vec3(0.985, 0.98, 0.965) * (0.97 + 0.04 * n3.x), paper);
		ao = 1.0 - 0.12 * smoothstep(0.004, 0.0, abs(rim)) * (1.0 - paper);
		float emb = seen(90.0, w) * paper;
		g = n2.yzw * 95.0 * 0.00004 * emb;
		rough = mix(0.25, 0.85, paper);
		spec = 0.3;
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
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = ALBEDO * sss;
	EMISSION = ALBEDO * warm * vec3(1.0, 0.5, 0.2) * 0.7;
}
"""

# Glass you look through: clear face on, a little sky in it at a slant, two faint streaks. A pane is ONE sheet, not a box
# (a box is two layers of it, and its sides show as gray bars). COLOR.r 0: a cut edge, green and thicker (a shelf's).
const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
varying vec3 lp;
varying float edge;
void vertex() { lp = VERTEX; edge = 1.0 - COLOR.r; }
void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW));
	float fres = pow(1.0 - clamp(face, 0.0, 1.0), 4.0);
	float s = fract((lp.x + lp.z * 0.7 + lp.y * 0.55) * 0.8);
	float streak = smoothstep(0.1, 0.16, s) * smoothstep(0.32, 0.26, s) + 0.6 * smoothstep(0.36, 0.38, s) * smoothstep(0.43, 0.41, s);
	// (next to no color of its own: a pale sheet takes a strong lamp's light and hazes over; only its streaks and cut edges show)
	ALBEDO = mix(mix(vec3(0.05), vec3(0.32, 0.35, 0.37), streak), vec3(0.32, 0.6, 0.52), edge);
	ALPHA = mix(clamp(0.01 + 0.022 * streak + 0.1 * fres, 0.0, 0.12), 0.5, edge);
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
}
"""

static var _mats := {}


static func owns(bucket: String) -> bool:
	return bucket == "goods" or bucket == "goods_warm" or bucket == "show_glass"


static func material(bucket: String) -> Material:
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(GLASS if bucket == "show_glass" else CODE.replace("COMMON", COMMON))
		if bucket == "goods_warm":
			m.set_shader_parameter("warm", 1.0)
		_mats[bucket] = m
	return _mats[bucket]


# For fx_warmup.gd: one of each shader.
static func materials() -> Array:
	return [material("goods"), material("show_glass")]


static func tool(k: Dictionary, bucket := "goods") -> SurfaceTool:
	return FK.s(k, bucket)


# A pane of show glass: its middle, half its width and half its height as vectors.
static func pane(k: Dictionary, c: Vector3, right: Vector3, up: Vector3) -> void:
	var st := FK.s(k, "show_glass")
	FK.grp(st)
	FK.quad(st, [c - right - up, Color.WHITE, Vector2(0, 0)], [c + right - up, Color.WHITE, Vector2(1, 0)], [c + right + up, Color.WHITE, Vector2(1, 1)], [c - right + up, Color.WHITE, Vector2(0, 1)], right.cross(up))


# The pane of a glass box given by its middle and full size (its thinnest way is through it); a shelf shows its cut edges.
static func slab(k: Dictionary, c: Vector3, size: Vector3, shelf := false) -> void:
	var ax := size.min_axis_index()
	var u := Vector3.ZERO
	var v := Vector3.ZERO
	u[(ax + 1) % 3] = size[(ax + 1) % 3] * 0.5
	v[(ax + 2) % 3] = size[(ax + 2) % 3] * 0.5
	pane(k, c, u, v)
	if not shelf:
		return
	var st := FK.s(k, "show_glass")
	var t := Vector3.ZERO
	t[ax] = size[ax] * 0.5
	for e: Array in [[u, v], [-u, v], [v, u], [-v, u]]:
		var m: Vector3 = c + e[0]
		FK.grp(st)
		FK.quad(st, [m - e[1] - t, Color.BLACK, Vector2.ZERO], [m + e[1] - t, Color.BLACK, Vector2.ZERO], [m + e[1] + t, Color.BLACK, Vector2.ZERO], [m - e[1] + t, Color.BLACK, Vector2.ZERO], e[0])


# ---------------------------------------------------------------- shapes

# A sheet through xf: at.call(i, j) -> [place, color, uv] (fine_kit.gd sheet; facing out for a foot-to-top profile turned
# round y).
static func _sheet(st: SurfaceTool, xf: Transform3D, sub: float, rows: int, cols: int, at: Callable, flip := true) -> void:
	FK.sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var q: Array = at.call(i, j)
		return [xf * (q[0] as Vector3), q[1], q[2]], flip, sub)


# Turned round y: prof [[radius, height, color?], ...] up the outside. rad(v, a) scales the radius; uv(v, f) -> Vector2 (f once
# round); col(v, a) -> Color.
static func _turn(st: SurfaceTool, xf: Transform3D, sub: float, prof: Array, n: int, rad := Callable(), uv := Callable(), col := Callable()) -> void:
	var m := prof.size() - 1
	var cols := []
	var cc := Color.WHITE
	for p: Array in prof:
		if p.size() > 2:
			cc = p[2]
		cols.append(cc)
	_sheet(st, xf, sub, m, n, func(i: int, j: int) -> Array:
		var v := float(i) / m
		var a := TAU * (j % n) / n
		var r: float = float(prof[i][0]) * (float(rad.call(v, a)) if rad.is_valid() else 1.0)
		var f := float(j) / n
		return [Vector3(cos(a) * r, float(prof[i][1]), sin(a) * r), col.call(v, a) if col.is_valid() else cols[i], uv.call(v, f) if uv.is_valid() else Vector2(f, v)])


# A round dome or berry sitting on y = 0: rows from `foot` (radians under its middle) to its top.
static func _dome(st: SurfaceTool, xf: Transform3D, sub: float, r: Vector3, col: Color, rows: int, n: int, foot := 0.6, lump := 0.0, top := Color(-1, 0, 0)) -> void:
	var base := sin(foot) * r.y
	_sheet(st, xf, sub, rows, n, func(i: int, j: int) -> Array:
		var th := lerpf(-foot, PI * 0.5, float(i) / rows)
		var a := TAU * (j % n) / n
		var k := cos(th) * (1.0 + lump * (sin(a * 3.0 + sub * 40.0) * 0.6 + sin(a * 5.0 - sub * 70.0 + th * 3.0) * 0.4))
		if i == rows:
			k = 0.0
		return [Vector3(cos(a) * k * r.x, base + sin(th) * r.y, sin(a) * k * r.z), col if top.r < 0.0 else col.lerp(top, float(i) / rows), Vector2(float(j) / n, float(i) / rows)])


# A thin rod of sugar or stalk.
static func _rod(st: SurfaceTool, xf: Transform3D, sub: float, a: Vector3, b: Vector3, r: float, col: Color, n := 3) -> void:
	var t := (b - a).normalized()
	var u := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := t.cross(u)
	_sheet(st, xf, sub, 1, n, func(i: int, j: int) -> Array:
		var an := TAU * (j % n) / n
		return [(a if i == 0 else b) + (u * cos(an) + v * sin(an)) * r, col, Vector2(float(j) / n, i)], false)


const SPRINKLES := [Color(0.95, 0.25, 0.42), Color(0.99, 0.8, 0.16), Color(0.25, 0.66, 0.95), Color(0.4, 0.82, 0.36), Color(0.99, 0.98, 0.95), Color(0.72, 0.4, 0.95)]


static func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


# ---------------------------------------------------------------- pastries (metres; lying on y = 0)

# A ring donut: fried dough with its pale waist, glaze over the top running down in drips.
static func donut(st: SurfaceTool, xf: Transform3D, r: float, glaze: Color, sprinkled: bool, seed: int, n := 20, sugar := 9) -> void:
	var small := r * 0.42
	var big := r - small
	var g := small * 0.1
	var rng := _rng(900 + seed)
	var ph := rng.randf() * TAU
	var ts := fposmod(seed * 0.137, 0.9)
	var edge := func(a: float) -> float:
		return 0.2 - 0.62 * pow(maxf(0.0, 0.62 * sin(a * 3.0 + ph) + 0.38 * sin(a * 5.0 + ph * 2.0)), 1.4)
	var at := func(t: float, a: float, lift: float) -> Vector3:
		var k := small + lift
		return Vector3(cos(a) * (big + cos(t) * k), small + sin(t) * k * 0.94, sin(a) * (big + cos(t) * k))
	var fried := Color(0.83, 0.55, 0.26)
	_sheet(st, xf, CRUST + ts, 2, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var t := lerpf(-1.1, float(edge.call(a)) + 0.1, i / 2.0)
		return [at.call(t, a, 0.0), Color(fried, [0.8, 0.25, 0.0][i]), Vector2(float(j) / n, t)])
	_sheet(st, xf, CRUST + ts, 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		return [at.call(PI + 0.25 + i * 0.75, a, 0.0), Color(fried, 0.35), Vector2(float(j) / n, i)])
	var fr := [0.0, 0.05, 0.3, 0.6, 0.87, 1.0]
	var up := [-0.3, 0.85, 1.0, 1.0, 0.8, -0.3]
	_sheet(st, xf, GLAZE + ts, 5, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var t := lerpf(edge.call(a), PI + 0.4, fr[i])
		return [at.call(t, a, g * float(up[i])), Color(glaze, 0.2 if i == 0 or i == 5 else 1.0), Vector2(float(j) / n, t)])
	if sprinkled:
		for i in sugar:
			var a := (i + rng.randf() * 0.7) * TAU / sugar
			var t := rng.randf_range(0.55, 2.3)
			var p: Vector3 = at.call(t, a, g * 1.25)
			var nrm := Vector3(cos(a) * cos(t), sin(t), sin(a) * cos(t))
			var d := nrm.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized() * r * 0.075
			_rod(st, xf, GLAZE + ts, p - d, p + d, r * 0.025, SPRINKLES[i % SPRINKLES.size()])


# A croissant: rolled layers stepping down from its middle to its tips, each one's cut edge showing its sheets of dough.
# `plain` for one seen through the oven's window.
static func croissant(st: SurfaceTool, xf: Transform3D, seed := 0, plain := false) -> void:
	var across := 6 if plain else 7
	var half := [[0.0, 1.0, 0.7], [0.21, 1.0, 1.0], [0.235, 0.84, 0.0], [0.47, 0.95, 1.0], [0.495, 0.77, 0.0], [0.72, 0.8, 1.0], [1.0, 0.24, 1.0]] if plain else [[0.0, 1.01, 0.7], [0.21, 1.0, 1.0], [0.225, 0.84, 0.0], [0.35, 0.93, 0.6], [0.47, 0.95, 1.0], [0.485, 0.78, 0.0], [0.6, 0.86, 0.6], [0.71, 0.86, 1.0], [0.725, 0.68, 0.0], [1.0, 0.24, 1.0]]
	var sta := []
	for i in range(half.size() - 1, 0, -1):
		sta.append([-float(half[i][0]), half[i][1], half[i][2]])
	sta.append_array(half)
	var gold := Color(0.87, 0.56, 0.2)
	var ts := fposmod(0.13 + seed * 0.21, 0.9)
	_sheet(st, xf, FLAKY + ts, sta.size() - 1, across, func(i: int, j: int) -> Array:
		var s: float = sta[i][0]
		var a := s * 1.42
		var c := Vector3(sin(a) * 0.069, 0.0, 0.034 - cos(a) * 0.052)
		var out := Vector3(sin(a), 0.0, -cos(a) * 1.05).normalized()
		var r := 0.0345 * float(sta[i][1]) * (1.0 - 0.32 * s * s)
		var b := lerpf(-0.42, PI + 0.42, float(j) / across)
		var p := c + out * cos(b) * r * 1.05 + Vector3.UP * (sin(b) * r * 0.9 + r * 0.37)
		return [p, Color(gold, 0.42 + 0.34 * maxf(sin(b), 0.0) * (1.0 - 0.3 * absf(s)) + 0.12 * absf(s)), Vector2(sta[i][2], float(j) / across)], false)


# [case, striped?, frosting, how it is piped (0 a tall swirl, 1 a rose, 2 spread), what sits on it]
const CUPS := [
	[Color(0.96, 0.58, 0.72), 1.0, Color(0.99, 0.7, 0.8), 0, "wafer"],
	[Color(0.86, 0.68, 0.34), 0.0, Color(0.42, 0.24, 0.14), 1, "pearls"],
	[Color(0.55, 0.83, 0.74), 1.0, Color(0.98, 0.94, 0.83), 2, "sprinkles"],
	[Color(0.75, 0.62, 0.91), 0.0, Color(0.83, 0.71, 0.96), 0, "flower"],
	[Color(0.58, 0.12, 0.15), 1.0, Color(0.99, 0.97, 0.92), 1, "berry"],
	[Color(0.99, 0.93, 0.68), 0.0, Color(0.99, 0.9, 0.5), 2, "lemon"],
	[Color(0.46, 0.29, 0.19), 0.0, Color(0.68, 0.91, 0.79), 0, "choc"],
	[Color(0.58, 0.75, 0.96), 1.0, Color(0.67, 0.83, 0.99), 1, "macaron"],
]


# A cupcake 12 cm tall in its pleated case. n sides; `full` more rings in the frosting and more on it (the case's).
static func cupcake(st: SurfaceTool, xf: Transform3D, v: int, n := 12, full := false) -> void:
	var cu: Array = CUPS[posmod(v, CUPS.size())]
	var ts := fposmod(v * 0.117, 0.9)
	var pc := Color(cu[0], cu[1])
	_turn(st, xf, PAPER + ts, [[0.0295, 0.0, pc], [0.041, 0.047]], n, Callable(), func(vv: float, f: float) -> Vector2: return Vector2(f * 24.0, vv))
	var fc := Color(cu[2], 0.95)
	var style: int = cu[3]
	var top := 0.122
	var nf := n if full else maxi(9, n - 2)   # (piping is lobed: it needs fewer sides than the case)
	match style:
		0:
			var rows := 9 if full else 5
			var prof := []
			for i in rows + 1:
				var t := float(i) / rows
				prof.append([0.0465 * pow(1.0 - t, 0.72) if i > 0 else 0.037, 0.043 + 0.08 * pow(t, 0.92), fc])
			_turn(st, xf, CREAM + ts, prof, nf, func(vv: float, a: float) -> float: return 1.0 + (0.16 * (absf(sin(PI * (vv * 2.7 - a / TAU))) - 0.62) if vv > 0.01 else 0.0),
					func(vv: float, f: float) -> Vector2: return Vector2(f * 7.0 + vv * 4.0, vv * 2.7 - f))
		1:
			top = 0.089
			_turn(st, xf, CREAM + ts, [[0.036, 0.043, fc], [0.0465, 0.056], [0.0445, 0.069], [0.031, 0.081], [0.013, 0.0875], [0.0, 0.089]] if full else [[0.036, 0.043, fc], [0.0468, 0.058], [0.041, 0.073], [0.021, 0.085], [0.0, 0.089]], nf, Callable(),
					func(vv: float, f: float) -> Vector2: return Vector2(f * 8.0 + vv * 3.0, vv * 3.0 - f))
		_:
			top = 0.09
			fc.a = 0.4
			_turn(st, xf, CREAM + ts, [[0.036, 0.043, fc], [0.0455, 0.055], [0.0425, 0.071], [0.027, 0.0845], [0.0, 0.09]], nf, Callable(),
					func(vv: float, f: float) -> Vector2: return Vector2(0.5, vv * 2.0 - f))
	var rng := _rng(31 + v * 7)
	var put := func(p: Vector3, b := Basis()) -> Transform3D: return xf * Transform3D(b, p)
	match String(cu[4]):
		"wafer":   # (a rolled wafer, its end dipped in chocolate. No red ball sits on any cake since Dec 28: they read as tomatoes)
			var foot := Vector3(0.004, top - 0.022, 0.002)
			var tip := Vector3(0.0185, top + 0.033, 0.0065)
			var sides := 7 if full else 5
			_rod(st, xf, CRUST + ts, foot, tip, 0.0046, Color(0.90, 0.66, 0.36, 0.3), sides)
			_rod(st, xf, GLAZE + ts, foot.lerp(tip, 0.66), tip, 0.0053, Color(0.30, 0.16, 0.09), sides)
			_dome(st, put.call(tip, Basis(Quaternion(Vector3.UP, (tip - foot).normalized()))), GLAZE + ts, Vector3(0.0053, 0.0022, 0.0053), Color(0.30, 0.16, 0.09), 1, sides, 0.0)
		"sprinkles", "lemon":
			for i in (16 if full else (6 if cu[4] == "sprinkles" else 0)):
				var a := (i + rng.randf()) * 2.4
				var u := rng.randf_range(0.15, 0.95)
				var rr := 0.044 * sqrt(1.0 - u * u * 0.9)
				var p := Vector3(cos(a) * rr, 0.052 + 0.037 * u, sin(a) * rr)
				var d := Vector3(-sin(a), rng.randf_range(-0.5, 0.5), cos(a)).normalized() * 0.0058
				_rod(st, xf, GLAZE + ts, p - d, p + d, 0.002, Color(0.99, 0.98, 0.93) if cu[4] == "lemon" else SPRINKLES[i % SPRINKLES.size()])
			if cu[4] == "lemon":
				citrus(st, put.call(Vector3(0, top + 0.012, 0), Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 1.2)), 0.019, Color(0.99, 0.84, 0.22), 10 if full else 8)
		"pearls":
			for i in (7 if full else 3):   # (sugar pearls)
				var a := TAU * i / (6.0 if full else 3.0)
				var p := Vector3(cos(a) * 0.031, 0.079, sin(a) * 0.031) if i < (6 if full else 3) else Vector3(0, top - 0.002, 0)
				_dome(st, put.call(p), JELLY + ts, Vector3.ONE * 0.0055, Color(0.96, 0.85, 0.55), 2, 6 if full else 5, 0.2)
		"flower":
			_turn(st, put.call(Vector3(0, top - 0.006, 0)), FONDANT + ts, [[0.0, 0.0, Color(0.99, 0.97, 0.96)], [0.0175, 0.0035], [0.0, 0.007]], 10,
					func(vv: float, a: float) -> float: return 0.6 + 0.46 * absf(cos(a * 2.5)))
			_dome(st, put.call(Vector3(0, top - 0.001, 0)), SPONGE + ts, Vector3(0.0055, 0.004, 0.0055), Color(0.99, 0.78, 0.2), 2, 6)
		"berry":
			for i in 3:   # (three blueberries)
				var a := TAU * i / 3.0 + 0.5
				_dome(st, put.call(Vector3(cos(a) * 0.0095, top - 0.005, sin(a) * 0.0095), Basis(Vector3.UP, a)), BERRY + ts, Vector3.ONE * (0.0092 - 0.0008 * i), Color(0.2, 0.22, 0.44, 0.0), 3 if full else 2, 7 if full else 6, 0.7)
		"choc":
			for s: float in [-1.0, 1.0]:
				_rod(st, xf, GLAZE + ts, Vector3(s * 0.004, top - 0.012, s * 0.003), Vector3(s * 0.016, top + 0.024, s * 0.006 + 0.004), 0.0042, Color(0.32, 0.17, 0.09), 5)
		"macaron":
			macaron(st, put.call(Vector3(0, top + 0.01, -0.006), Basis(Vector3.RIGHT, 1.05).scaled(Vector3.ONE * 0.46)), Color(0.98, 0.68, 0.78), Color(0.99, 0.95, 0.9), 8, 1)


static func _leaf(st: SurfaceTool, xf: Transform3D, at: Vector3, dir: Vector3, len: float, wide: float, col: Color) -> void:
	var sd := dir.cross(Vector3.UP).normalized()
	var up := sd.cross(dir)
	_sheet(st, xf, JELLY, 2, 2, func(i: int, j: int) -> Array:
		var v := i / 2.0
		var x := j - 1.0
		return [at + dir * len * v + sd * x * wide * 0.5 * (1.0 - absf(v * 2.0 - 1.0) * 0.98) + up * (0.18 * wide * absf(x) - 0.25 * len * v * v), col.darkened(0.15 * (1.0 - absf(x))), Vector2(x, v)])


# A slice of citrus (or kiwi: alpha 0) lying flat, its middle at the origin.
static func citrus(st: SurfaceTool, xf: Transform3D, r: float, col: Color, n := 12, both := true) -> void:
	var h := r * 0.11
	for s: float in ([1.0, -1.0] if both else [1.0]):
		_sheet(st, xf, SLICED + 0.2, 1, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var d := Vector2(cos(a), sin(a)) * i
			return [Vector3(d.x * r, h * s, d.y * r), col, d], s < 0.0)
	_sheet(st, xf, SLICED + 0.2, 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		return [Vector3(cos(a) * r, h * (i * 2.0 - 1.0), sin(a) * r), col, Vector2(cos(a), sin(a))])


# A macaron lying on its back, 7 cm across: smooth shells, frilled feet, the filling between. lod 1: one in a crowd (no back).
static func macaron(st: SurfaceTool, xf: Transform3D, shell: Color, fill: Color, n := 16, lod := 0, seed := 0.1) -> void:
	var foot := shell.lightened(0.18)
	if lod == 0:
		_turn(st, xf, SHELL + seed, [[0.03, 0.0015, shell], [0.0345, 0.0078]], n)
	_turn(st, xf, FOOT + seed, [[0.0345, 0.0078 if lod == 0 else 0.004, foot], [0.033, 0.0122]], n)
	_turn(st, xf, CREAM + seed, [[0.0322, 0.0118, Color(fill, 0.0)], [0.0325, 0.0186]], n, Callable(), func(_v: float, f: float) -> Vector2: return Vector2(0.5, 0.5))
	_turn(st, xf, FOOT + seed, [[0.033, 0.0182, foot], [0.0355, 0.0205], [0.0345, 0.0226]] if lod == 0 else [[0.033, 0.0182, foot], [0.0352, 0.0226]], n)
	_turn(st, xf, SHELL + seed, [[0.0345, 0.0226, shell], [0.0325, 0.0268], [0.0225, 0.0312], [0.0, 0.0328]] if lod == 0 else [[0.0348, 0.0226, shell], [0.026, 0.0305], [0.0, 0.0328]], n)


# A fruit tart: a fluted shell, vanilla custard, orange, blackberries and blueberries round a slice of kiwi.
static func tart(st: SurfaceTool, xf: Transform3D, seed: int) -> void:
	var pas := Color(0.89, 0.63, 0.3)
	var ts := fposmod(seed * 0.173, 0.9)
	_turn(st, xf, CRUST + ts, [[0.05, 0.0, Color(pas, 0.5)], [0.0635, 0.0225, Color(pas, 0.62)], [0.062, 0.0265, Color(pas, 0.95)], [0.0585, 0.0255, Color(pas, 0.8)], [0.056, 0.02, Color(pas, 0.2)]], 20,
			func(v: float, a: float) -> float: return 1.0 + 0.032 * cos(a * 10.0) * (1.0 if v < 0.6 else 0.35))
	_turn(st, xf, JELLY + ts, [[0.0575, 0.0215, Color(0.99, 0.86, 0.5)], [0.03, 0.0255], [0.0, 0.0265]], 12)
	var rng := _rng(seed + 5)
	citrus(st, xf * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0.004, 0.032, 0.0)), 0.021, Color(0.52, 0.76, 0.2, 0.0), 11, false)
	for i in 3:   # (slices of orange, leaning on the kiwi)
		var a := TAU * i / 3.0 + 0.6
		citrus(st, xf * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.62), Vector3(cos(a) * 0.036, 0.034, sin(a) * 0.036)), 0.0175, Color(0.99, 0.62, 0.16), 10, false)
	for i in 5:
		var a := TAU * (i / 5.0) + 0.1 + rng.randf_range(-0.12, 0.12)
		var black := i % 2 == 0
		_dome(st, xf * Transform3D(Basis(Vector3.UP, a * 3.0), Vector3(cos(a) * 0.045, 0.0225, sin(a) * 0.045)), BERRY + ts, Vector3.ONE * (0.0095 if black else 0.0085), Color(0.23, 0.09, 0.24, 0.5) if black else Color(0.2, 0.22, 0.44, 0.0), 2, 7, 0.7)


# An eclair: a long choux finger under a poured glaze, a thread of icing over it.
static func eclair(st: SurfaceTool, xf: Transform3D, glaze: Color, seed: int) -> void:
	var ts := fposmod(0.1 + seed * 0.27, 0.9)
	var rows := 8
	var wide := func(s: float) -> float: return 0.0265 * pow(maxf(0.0, 1.0 - pow(absf(s), 5.0)), 0.5)
	_sheet(st, xf, CRUST + ts, rows, 8, func(i: int, j: int) -> Array:   # (its underside and what the glaze hides left out)
		var s := -cos(PI * i / rows)
		var b := lerpf(-0.6, PI + 0.6, j / 8.0)
		var r: float = float(wide.call(s)) * (1.0 + 0.03 * sin(s * 11.0 + b * 3.0 + seed))
		return [Vector3(cos(b) * r, 0.0215 * (0.55 + sin(b) * r / 0.0265), s * 0.086), Color(0.86, 0.58, 0.25, 0.3 + 0.35 * sin(maxf(b, 0.0))), Vector2(j / 8.0, i)], false)
	_sheet(st, xf, GLAZE + ts, rows, 6, func(i: int, j: int) -> Array:
		var s := -cos(PI * i / rows) * 0.965
		var sag := 0.16 * sin(i * 1.9 + seed) + 0.1 * sin(i * 3.1)
		var b := lerpf(0.42 - sag, PI - 0.42 - 0.13 * sin(i * 2.3 + seed * 2.0), j / 6.0)
		var rim := i == 0 or i == rows or j == 0 or j == 6
		var r: float = float(wide.call(s)) * (1.0 if rim else 1.09)
		return [Vector3(cos(b) * r, 0.0215 * (0.55 + sin(b) * r / 0.0265) + (0.0 if rim else 0.0008), s * 0.086), Color(glaze, 0.25 if rim else 1.0), Vector2(j / 6.0, i)], false)
	var thread := Color(0.99, 0.96, 0.9) if glaze.get_luminance() < 0.6 else Color(0.62, 0.2, 0.3)
	for i in 9:
		var p := []
		for e: int in [i, i + 1]:
			var z := lerpf(-0.066, 0.066, e / 9.0)
			var x := 0.0155 * (1.0 if e % 2 == 0 else -1.0)
			p.append(Vector3(x, 0.0215 * (0.55 + sqrt(1.0 - pow(x / 0.0285, 2.0)) * 1.1) + 0.0014, z))
		_rod(st, xf, GLAZE + ts, p[0], p[1], 0.0015, thread)


# A slice of layer cake, its point to the front (+z): moist layers and thick cream on the cut sides, iced round the back.
static func slice(st: SurfaceTool, xf: Transform3D, kind: int) -> void:
	var sp := Color(0.4, 0.22, 0.13) if kind == 0 else Color(0.97, 0.84, 0.55)
	var cr := Color(0.98, 0.94, 0.86, 0.0) if kind == 0 else Color(0.98, 0.66, 0.76, 0.0)
	var ice := Color(0.3, 0.16, 0.09, 1.0) if kind == 0 else Color(0.99, 0.965, 0.93, 0.3)
	var icing := GLAZE if kind == 0 else CREAM
	var ys := [0.0, 0.029, 0.041, 0.07, 0.082, 0.111, 0.12]
	var rr := 0.13
	var half := 0.38
	var tip := Vector3(0, 0, rr * 0.55)
	for s: float in [-1.0, 1.0]:
		var back := Vector3(sin(half * s) * rr, 0, -cos(half) * rr + rr * 0.55)
		var out := Vector3(cos(half) * s, 0, sin(half))
		for l in 6:
			var cream: bool = l % 2 == 1
			var y0: float = ys[l]
			var y1: float = ys[l + 1]
			var wob := func(y: float, x: float) -> float: return y + (0.0016 * sin(x * 9.0 + y * 90.0 + s) + 0.001 * sin(x * 23.0 + y * 50.0) if y > 0.001 and y < 0.119 else 0.0)
			var rows := 2 if cream else 1
			_sheet(st, xf, (SPONGE if not cream else (CREAM if l < 5 else icing)) + 0.1 * l, rows, 4, func(i: int, j: int) -> Array:
				var x := j / 4.0
				var y := lerpf(wob.call(y0, x), wob.call(y1, x), float(i) / rows)
				var bulge := 0.0022 if cream and i == 1 else 0.0
				return [tip.lerp(back, x) + Vector3.UP * y + out * bulge, sp if not cream else (cr if l < 5 else ice), Vector2(0.5, 0.5)], s < 0.0)
	var arc := func(j: int, k: float, y: float) -> Vector3:
		var a := lerpf(-half, half, j / 7.0)
		return Vector3(sin(a) * rr * k, y, -cos(a) * rr * k + rr * 0.55)
	_sheet(st, xf, icing + 0.6, 3, 7, func(i: int, j: int) -> Array:   # (the iced back, combed)
		return [arc.call(j, [1.0, 1.045, 1.04, 0.985][i], [0.0, 0.004, 0.113, 0.121][i]), Color(ice, 0.55 if kind == 1 else 1.0), Vector2(0.5, [0.0, 0.5, 4.5, 5.5][i])])
	_sheet(st, xf, icing + 0.6, 1, 7, func(i: int, j: int) -> Array:
		return [arc.call(j, 0.985, 0.121) if i == 0 else tip + Vector3.UP * 0.12, Color(ice, 0.1 if kind == 1 else 1.0), Vector2(0.5, 0.5)])
	var rp := Vector3(0, 0.119, -rr * 0.26)
	_turn(st, xf * Transform3D(Basis(), rp), CREAM + 0.3, [[0.017, 0.0, Color(0.99, 0.95, 0.88, 0.95) if kind == 0 else Color(0.98, 0.66, 0.76, 0.95)], [0.0235, 0.006], [0.019, 0.0145], [0.009, 0.021], [0.0, 0.023]], 14, Callable(),
			func(v: float, f: float) -> Vector2: return Vector2(f * 7.0 + v * 2.6, v * 1.7 - f))
	if kind == 0:
		for s: float in [-1.0, 1.0]:   # (two sticks of chocolate, crossed)
			_rod(st, xf, GLAZE + 0.4, rp + Vector3(-s * 0.010, 0.010, s * 0.004), rp + Vector3(s * 0.017, 0.050, s * 0.003), 0.0036, Color(0.30, 0.16, 0.09) if s > 0.0 else Color(0.95, 0.88, 0.74), 5)
	else:
		macaron(st, xf * Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 1.1).scaled(Vector3.ONE * 0.5), rp + Vector3(0, 0.030, -0.006)), Color(0.80, 0.66, 0.94), Color(0.99, 0.95, 0.9), 9, 1)


# A lemon bar: shortbread, a thick layer of curd set over it, icing sugar on top.
static func lemon_bar(st: SurfaceTool, xf: Transform3D, seed := 0) -> void:
	var ts := fposmod(0.05 + seed * 0.19, 0.9)
	var box := func(sub: float, y0: float, y1: float, h: float, bev: float, col: Color, bulge: float) -> void:
		var ring := [Vector2(-1, -1), Vector2(0, -1.0 - bulge), Vector2(1, -1), Vector2(1.0 + bulge, 0), Vector2(1, 1), Vector2(0, 1.0 + bulge), Vector2(-1, 1), Vector2(-1.0 - bulge, 0)]
		_sheet(st, xf, sub, 1, 8, func(i: int, j: int) -> Array:
			var e: Vector2 = ring[j % 8] * h
			return [Vector3(e.x, y0 if i == 0 else y1 - bev, e.y), col, Vector2(j, i)])
		if bev > 0.0:
			_sheet(st, xf, SUGARED + ts, 2, 8, func(i: int, j: int) -> Array:
				var e: Vector2 = ring[j % 8] * [h, h - bev, 0.0][i]
				return [Vector3(e.x, [y1 - bev, y1, y1 + 0.0008][i], e.y), Color(0.99, 0.84, 0.36, 0.1), Vector2(j, i)])
	box.call(CRUST + ts, 0.0, 0.019, 0.04, 0.0, Color(0.92, 0.7, 0.4, 0.35), 0.0)
	box.call(JELLY + ts, 0.019, 0.045, 0.0395, 0.0035, Color(0.99, 0.8, 0.2), 0.03)


# A cinnamon roll: a fat coil, dark with cinnamon between its turns, icing run over the top.
static func cinnamon_roll(st: SurfaceTool, xf: Transform3D, seed := 0) -> void:
	var ts := fposmod(0.15 + seed * 0.31, 0.9)
	var dough := Color(0.88, 0.6, 0.3)
	var rad := func(_v: float, a: float) -> float: return 1.0 + 0.05 * (a / TAU - 0.5) + 0.012 * sin(a * 3.0 + seed)
	_turn(st, xf, CRUST + ts, [[0.058, 0.0, Color(dough, 0.7)], [0.067, 0.012, Color(dough, 0.35)], [0.0665, 0.03, Color(dough, 0.45)], [0.06, 0.042, Color(dough, 0.75)]], 18, rad)
	_sheet(st, xf, SWIRL + ts, 3, 18, func(i: int, j: int) -> Array:
		var a := TAU * (j % 18) / 18
		var k: float = [1.0, 0.72, 0.4, 0.0][i]
		var r: float = 0.06 * k * float(rad.call(0.0, a))
		return [Vector3(cos(a) * r, 0.042 + 0.006 * (1.0 - k * k), sin(a) * r), Color(dough, 0.55), Vector2(cos(a), sin(a)) * k])


# A cream puff: a craggy choux bun split round its middle, a thick ring of cream piped in it, sugar sifted on its lid.
static func cream_puff(st: SurfaceTool, xf: Transform3D, seed := 0) -> void:
	var ts := fposmod(0.2 + seed * 0.23, 0.9)
	var choux := Color(0.87, 0.58, 0.25)
	_turn(st, xf, CRUST + ts, [[0.034, 0.0, Color(choux, 0.8)], [0.045, 0.01, Color(choux, 0.5)], [0.044, 0.022, Color(choux, 0.2)]], 14, func(v: float, a: float) -> float: return 1.0 + 0.05 * sin(a * 3.0 + seed * 2.0) + 0.03 * sin(a * 7.0 + v * 4.0))
	_turn(st, xf, CREAM + ts, [[0.036, 0.019, Color(0.995, 0.97, 0.91, 0.95)], [0.0475, 0.0245], [0.0475, 0.0335], [0.036, 0.0395]], 16, func(v: float, a: float) -> float: return 1.0 + (0.05 * absf(sin(a * 4.0)) if v > 0.2 and v < 0.8 else 0.0),
			func(v: float, f: float) -> Vector2: return Vector2(f * 8.0 + v * 0.8, 0.5))
	_sheet(st, xf, SUGARED + ts, 4, 14, func(i: int, j: int) -> Array:
		var th := PI * 0.5 * i / 4.0
		var a := TAU * (j % 14) / 14
		var k := 1.0 + 0.055 * sin(a * 3.0 + seed + th) + 0.045 * sin(a * 5.0 - seed + th * 4.0)
		var r := cos(th) * 0.0425 * k if i < 4 else 0.0
		return [Vector3(cos(a) * r, 0.037 + sin(th) * 0.0285 * (1.0 + 0.06 * sin(a * 4.0 + th * 5.0) * cos(th)), sin(a) * r), Color(choux, 0.45), Vector2(float(j) / 14, i / 4.0)])


# A ball of dough proving, sat down a little on its pan. Only the side toward the door (+z) is drawn: it stands in a
# steel cabinet, seen through the glass; `near` 0 at the back to 3 in front.
static func dough_ball(st: SurfaceTool, xf: Transform3D, r: float, rise: float, seed: int, near := 0) -> void:
	var rows: int = [3, 3, 3, 4][near]
	var cols: int = [6, 6, 9, 12][near]
	var ph := seed * 1.7
	_sheet(st, xf, DOUGH + fposmod(seed * 0.071, 0.9), rows, cols, func(i: int, j: int) -> Array:
		var th := lerpf(-0.75, PI * 0.5, float(i) / rows)
		var a := PI * 0.5 + (float(j) / cols * 2.0 - 1.0) * 1.95
		var k := (cos(th) if i < rows else 0.0) * r * (1.0 + 0.03 * sin(a * 2.0 + ph) + 0.02 * sin(a * 3.0 - ph + th * 2.0))
		return [Vector3(cos(a) * k, (0.68 + sin(th)) * r * rise, sin(a) * k), Color(0.97, 0.9, 0.75), Vector2(float(j) / cols, float(i) / rows)])


# A loaf, its three slashes torn open in the oven: half length L, half width R, height H.
static func loaf(st: SurfaceTool, xf: Transform3D, L: float, R: float, H: float, seed: int, brown := 0.6, rows := 10, cols := 8) -> void:
	_sheet(st, xf, LOAF + fposmod(seed * 0.19, 0.9), rows, cols, func(i: int, j: int) -> Array:
		var s := -cos(PI * i / rows)
		var k := pow(maxf(0.0, 1.0 - s * s), 0.46)
		var b := lerpf(-0.45, PI + 0.45, float(j) / cols)
		return [Vector3(s * L, H * k * (0.3 + 0.7 * sin(b)), cos(b) * R * k), Color(0.86, 0.58, 0.28, brown * (0.75 + 0.35 * sin(b))), Vector2(s, cos(b) * k)])


# ---------------------------------------------------------------- the case's trays, the window's cakes

# A china tray with a paper doily on it (its middle, full size). A tray is a rounded rim round a flat.
static func tray(st: SurfaceTool, china: SurfaceTool, c: Vector3, w: float, d: float) -> void:
	var hx := w * 0.5
	var hz := d * 0.5
	var sq := func(x: float, z: float, y: float) -> Array: return [c + Vector3(-x, y, -z), c + Vector3(x, y, -z), c + Vector3(x, y, z), c + Vector3(-x, y, z)]
	var rings := [sq.call(hx, hz, 0.0), sq.call(hx, hz, 0.008), sq.call(hx - 0.006, hz - 0.006, 0.0145), sq.call(hx - 0.014, hz - 0.014, 0.012)]
	var white := Color(0.985, 0.98, 0.97)
	for r in 3:
		for f in 4:
			var g := (f + 1) % 4
			var out: Vector3 = ((rings[0][f] as Vector3) + rings[0][g]) * 0.5 - c
			P.grp(china)
			CP._quad(china, rings[r][f], rings[r][g], rings[r + 1][g], rings[r + 1][f], white, out.normalized() * [1.0, 0.6, -0.4][r] + Vector3.UP * [0.0, 0.7, 0.9][r])
	P.grp0(china)
	var x := hx - 0.014
	var z := hz - 0.014
	_sheet(st, Transform3D(Basis(), c + Vector3(0, 0.012, 0)), DOILY, 1, 1, func(i: int, j: int) -> Array:
		var e := Vector2(x * (j * 2.0 - 1.0), z * (i * 2.0 - 1.0))
		return [Vector3(e.x, 0, e.y), Color(x, 0.0, 0.0, z), e], true)


# A naked layer cake for a stand in the window, 0.17 tall: kind 0 vanilla under a sugar rose, piped pink, dark berries between, 1 chocolate under a poured
# ganache with chocolate truffles on rosettes.
static func layer_cake(st: SurfaceTool, xf: Transform3D, kind: int, r := 0.15, n := 22) -> void:
	var sp := Color(0.96, 0.82, 0.54) if kind == 0 else Color(0.38, 0.21, 0.13)
	var cr := Color(0.99, 0.96, 0.9, 0.0) if kind == 0 else Color(0.98, 0.9, 0.82, 0.0)
	var y := 0.0
	var plain := func(_v: float, _f: float) -> Vector2: return Vector2(0.5, 0.5)
	for i in 3:
		_turn(st, xf, SPONGE + 0.2 * i, [[r - 0.001, y, sp], [r + 0.001, y + 0.041]], n, func(v: float, a: float) -> float: return 1.0 + 0.006 * sin(a * 4.0 + i * 2.0 + v))
		y += 0.041
		if i < 2:
			_turn(st, xf, CREAM + 0.2 * i, [[r - 0.004, y - 0.001, cr], [r + 0.0055, y + 0.0065], [r - 0.004, y + 0.0135]], n, func(v: float, a: float) -> float: return 1.0 + (0.014 * sin(a * 5.0 + i * 3.0) * sin(a * 2.0) if v > 0.1 and v < 0.9 else 0.0), plain)
			y += 0.0125
	if kind == 1:
		var gan := Color(0.27, 0.14, 0.08, 1.0)
		_sheet(st, xf, GLAZE + 0.3, 4, 24, func(i: int, j: int) -> Array:
			var a := TAU * (j % 24) / 24
			var drip := 0.012 + 0.05 * pow(maxf(0.0, 0.7 * sin(a * 8.0) + 0.3 * sin(a * 3.0 + 1.0)), 2.0)
			var k: float = [r + 0.0005, r + 0.0062, r + 0.005, r - 0.012, 0.0][i]
			return [Vector3(cos(a) * k, [y - drip - 0.004, y - drip, y + 0.001, y + 0.0085, y + 0.009][i], sin(a) * k), Color(gan, 0.2 if i == 0 else 1.0), Vector2(float(j) / 24, i)])
		y += 0.0085
		for i in 5:
			var a := TAU * i / 5.0 + 0.4
			rosette(st, xf * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.098, y - 0.001, sin(a) * 0.098)), 0.026, Color(0.98, 0.9, 0.82), 10)
			_dome(st, xf * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.098, y + 0.018, sin(a) * 0.098)), GLAZE + 0.1 * i, Vector3(0.0145, 0.0128, 0.0145), Color(0.95, 0.88, 0.74) if i % 2 == 1 else Color(0.42, 0.24, 0.14), 3, 7, 0.8)
		rose(st, xf * Transform3D(Basis(), Vector3(0, y, 0)), 0.045, Color(0.98, 0.9, 0.82))
	else:
		_turn(st, xf, CREAM + 0.5, [[r - 0.004, y - 0.001, Color(cr, 0.55)], [r + 0.006, y + 0.006], [r - 0.012, y + 0.013], [0.0, y + 0.014]], n, func(v: float, a: float) -> float: return 1.0 + (0.016 * sin(a * 5.0 + 1.0) * sin(a * 2.0) if v > 0.1 and v < 0.6 else 0.0),
				func(v: float, f: float) -> Vector2: return Vector2(0.5, v * 5.0 - f))
		y += 0.0125
		var rng := _rng(12)
		for i in 6:   # (rosettes of pink cream, blueberries and blackberries in the gaps between)
			var a := TAU * i / 6.0
			rosette(st, xf * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.103, y - 0.002, sin(a) * 0.103)), 0.024, Color(0.98, 0.66, 0.76), 10)
			for e: Array in [[-0.17, 0.094, 0.0125, Color(0.2, 0.22, 0.44, 0.0)], [0.15, 0.099, 0.0115, Color(0.22, 0.25, 0.50, 0.0)], [0.02, 0.078, 0.0140, Color(0.23, 0.09, 0.24, 0.5)]]:
				var at := a + PI / 6.0 + float(e[0]) + rng.randf_range(-0.03, 0.03)
				_dome(st, xf * Transform3D(Basis(Vector3.UP, at * 5.0), Vector3(cos(at) * float(e[1]), y - 0.002, sin(at) * float(e[1]))), BERRY + 0.1 * i, Vector3.ONE * float(e[2]), e[3], 3, 7, 0.7)
		rose(st, xf * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, y - 0.003, 0)), 0.046, Color(0.96, 0.56, 0.69))
		for i in 5:
			var a := TAU * i / 5.0 + 0.3
			_leaf(st, xf, Vector3(cos(a) * 0.03, y + 0.003, sin(a) * 0.03), Vector3(cos(a), 0.35, sin(a)).normalized(), 0.038, 0.022, Color(0.3, 0.6, 0.22))


# A piped star of buttercream, r across its foot.
static func rosette(st: SurfaceTool, xf: Transform3D, r: float, col: Color, n := 12) -> void:
	_turn(st, xf, CREAM + 0.3, [[r * 0.8, 0.0, Color(col, 0.95)], [r, r * 0.28], [r * 0.62, r * 0.75], [0.0, r * 1.05]], n, Callable(), func(v: float, f: float) -> Vector2: return Vector2(f * 7.0 + v * 2.4, v * 1.6 - f))


# A rope of piping along a straight edge, r thick.
static func rope(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var t := b - a
	var u := t.cross(Vector3.UP if absf(t.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	var v := t.normalized().cross(u)
	_sheet(st, xf, CREAM + 0.3, 1, 7, func(i: int, j: int) -> Array:
		var an := TAU * (j % 7) / 7.0
		return [(a if i == 0 else b) + (u * cos(an) + v * sin(an)) * r, Color(col, 0.95), Vector2(j / 7.0 * 2.0 + i * roundf(t.length() / (r * 1.5)), 0.5)], false)


# A sugar rose: petals curling out round a tight bud.
static func rose(st: SurfaceTool, xf: Transform3D, s: float, col: Color, rows := 2) -> void:
	for ring in 2:
		var np: int = [5, 3][ring]
		for i in np:
			var a := TAU * (i + ring * 0.5) / np + ring * 0.4
			var b := Basis(Vector3.UP, -a)
			var wide: float = [0.86, 0.95][ring]
			var r0: float = [0.42, 0.2][ring] * s
			var lean: float = [0.38, 0.17][ring]
			var hi: float = [0.8, 0.98][ring] * s
			_sheet(st, xf * Transform3D(b, Vector3.ZERO), FONDANT + 0.1 * i, rows, 4, func(p: int, q: int) -> Array:
				var v := float(p) / rows
				var t := (q / 4.0 * 2.0 - 1.0) * wide * (1.0 - 0.42 * pow(v, 4.0))
				var r := r0 + s * lean * (v * 0.7 + v * v * v * 0.6)
				var y := hi * (sin(v * 1.9) if ring == 0 else sin(v * 1.5)) * (1.0 - 0.22 * pow(absf(t / wide), 2.5) * v)
				return [Vector3(cos(t) * r, y, sin(t) * r * (0.55 + 0.45 * v)), col.lerp(col.lightened(0.35), v * v * 0.7).darkened(0.12 * (1.0 - v)), Vector2(t, v)], false)   # (its face to the middle: what you see from above)
	_turn(st, xf, FONDANT + 0.5, [[0.16 * s, 0.1 * s, col.darkened(0.1)], [0.25 * s, 0.45 * s], [0.15 * s, 0.84 * s], [0.0, 0.8 * s, col.darkened(0.35)]], 8, func(v: float, a: float) -> float: return 1.0 + 0.12 * sin(a + v * 4.0))


# The wedding cake on the plinth: three tiers of white fondant, a bead border at each foot, swags of piping, sugar roses.
static func tiered(st: SurfaceTool, at: Vector3) -> void:
	var fond := Color(0.99, 0.975, 0.95)
	var pink := Color(0.98, 0.64, 0.75, 0.95)
	var xf := Transform3D(Basis(), at)
	var tiers := [[0.24, 0.13, 36, 9], [0.17, 0.11, 30, 7], [0.11, 0.09, 24, 5]]
	var y := 0.0
	for ti in 3:
		var t: Array = tiers[ti]
		var r: float = t[0]
		var h: float = t[1]
		var inner: float = 0.0 if ti == 2 else float(tiers[ti + 1][0]) - 0.02
		_turn(st, xf, FONDANT + 0.2 * ti, [[r, y, fond], [r, y + h - 0.011], [r - 0.005, y + h - 0.002], [inner, y + h + 0.0005]], t[2])
		var beads := int(TAU * r / 0.021)
		_turn(st, xf, CREAM + 0.1, [[r + 0.0005, y, pink], [r + 0.0125, y + 0.008], [r - 0.001, y + 0.0175]], t[2], Callable(), func(_v: float, f: float) -> Vector2: return Vector2(f * beads, 0.5))
		var ns: int = t[3]
		for i in ns:
			var a0 := TAU * i / ns
			_sheet(st, xf, CREAM + 0.4, 5, 2, func(p: int, q: int) -> Array:
				var f := p / 5.0
				var a := a0 + TAU / ns * f
				var fat := 0.0036 + 0.0032 * sin(f * PI)
				var b := lerpf(-1.6, 1.6, q / 2.0)
				var o := Vector3(cos(a), 0, sin(a))
				return [o * (r - 0.001 + cos(b) * fat * 1.5 + 0.0012) + Vector3.UP * (y + h - 0.022 - sin(f * PI) * h * 0.34 + sin(b) * fat * 1.25), pink, Vector2(f * 9.0 + q * 0.5, 0.5)], false)
			_dome(st, xf * Transform3D(Basis(Vector3.UP, -a0) * Basis(Vector3.BACK, -PI * 0.5), Vector3(cos(a0) * r, y + h - 0.021, sin(a0) * r)), FONDANT + 0.3, Vector3(0.008, 0.007, 0.008), Color(0.99, 0.8, 0.86), 2, 5, 0.0)
		y += h
	rose(st, Transform3D(Basis(Vector3.UP, 0.5), at + Vector3(0, y - 0.004, 0)), 0.075, Color(0.94, 0.46, 0.6), 3)
	rose(st, Transform3D(Basis(Vector3.RIGHT, 0.75), at + Vector3(0.13, 0.15, 0.17)), 0.052, Color(0.99, 0.78, 0.84))
	rose(st, Transform3D(Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, 1.0), at + Vector3(0.068, 0.125, 0.225)), 0.04, Color(0.94, 0.46, 0.6))
	for e: Array in [[Vector3(0.175, 0.135, 0.15), Vector3(0.8, 0.1, 0.2)], [Vector3(0.09, 0.138, 0.2), Vector3(-0.8, 0.15, 0.4)], [Vector3(0.05, y - 0.003, 0.03), Vector3(0.6, 0.1, 0.6)], [Vector3(-0.05, y - 0.003, 0.02), Vector3(-0.8, 0.1, 0.3)]]:
		_leaf(st, xf, e[0], (e[1] as Vector3).normalized(), 0.05, 0.028, Color(0.62, 0.78, 0.52))
