# The materials of the winter pieces and props (winter_shapes.gd builds them): material(name) gives each one, made once.
#   lights     strings of bulbs, wire and sockets: all one mesh, one draw call. UV: x the part (0 wire, 1 socket, 2 bulb), y foot to tip;
#              UV2: x the bulb's own beat, y 1 for coals (they breathe deeper and show dark spots). Vertex color: the glass, as seen.
#   trim       everything solid: wrapping papers, ribbon, card, cord, glass balls, metal, the halo, iron, snow. KIND below: the
#              substance sits in the vertex alpha (ink()), the color as seen (papers bring their own: there it is only light and shade).
#              UV metres (ribbon: x -1..1 across, y metres along; a ball: x round, y foot to top); UV2: a tape's own place (papers:
#              -1..1 on the tape, 9 none), a ribbon's half width, a ball's seed and finish.
#   needles    the fir's boughs, cut from the pines' drawing (assets/textures/land/cards.png), with snow lying on them for good;
#   embers     the same boughs burnt black, their tips still glowing.
#   glow       the soft light round the topper.
extends RefCounted

const KIND := {"red": 0, "green": 1, "blue": 2, "stripes": 3, "lid": 4, "card": 5, "satin": 6, "grosgrain": 7, "cord": 8, "glass": 9,
	"metal": 10, "halo": 11, "iron": 12, "snow": 13, "shade": 14, "plain": 15}


# A color carrying its substance.
static func ink(kind: String, c := Color.WHITE) -> Color:
	return Color(c.r, c.g, c.b, (KIND[kind] + 0.5) / 16.0)


const NOISE := """
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0)), f.x), f.y), f.z);
}
"""

const LIGHTS := """
shader_type spatial;
render_mode cull_back, diffuse_burley, shadows_disabled;
varying float dist;
varying vec3 lp;
NOISE
void vertex() {
	lp = VERTEX;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// (a bulb is one dot wide 20 m away: from there on it swells a little, so a far string twinkles instead of flickering out)
	float bulb = step(1.5, UV.x);
	VERTEX += NORMAL * mix(clamp(dist * 0.00042 - 0.0035, 0.0, 0.012), clamp(dist * 0.00115 - 0.0165, 0.0, 0.034), bulb);
}
void fragment() {
	// (never under nought: at a corner's edge the smoothing reads the colors a hair past it, pow() then gives no number at all, and the glow makes a white puff of it)
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	if (UV.x < 1.5) {
		ALBEDO = c;
		ROUGHNESS = 0.55;
		SPECULAR = 0.4;
	} else {
		float beat = sin(TIME * (0.5 + 0.5 * fract(UV2.x * 7.3)) + UV2.x * 43.0);
		float glow = 0.94 + 0.08 * beat;
		// one in seven dims now and then, slowly
		glow *= 1.0 - 0.45 * step(0.86, fract(UV2.x * 5.17)) * smoothstep(0.55, 1.0, sin(TIME * 0.42 + UV2.x * 91.0));
		float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float hot = pow(f, 3.0) * smoothstep(1.15, 0.45, UV.y);         // the wire inside, seen through the glass
		vec3 e = c * (0.8 + 1.5 * f * f) + mix(c, vec3(1.0, 0.86, 0.62), 0.4) * hot * 0.85;
		if (UV2.y > 0.5) {
			float ash = n3(lp * 210.0 + UV2.x * 50.0) * 0.6 + n3(lp * 90.0) * 0.4;
			glow *= 0.85 + 0.25 * sin(TIME * 0.9 + UV2.x * 60.0);
			e *= mix(0.16, 1.25, mix(smoothstep(0.3, 0.6, ash), 0.7, smoothstep(6.0, 16.0, dist)));
		}
		ALBEDO = c * 0.2;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
		EMISSION = e * glow * 1.45;
	}
}
"""

const TRIM := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// the normal nn tilted by the slope g of a height drawn over q (metres)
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
// a winter evening for glass and metal to show: a pale sky, a dark tree line, lit windows
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	// (x * x, never pow(x, 2.0): under nought that is no number on some cards)
	float h = (rv.y - 0.02) / (0.16 + blur);
	float hor = exp(-h * h);
	float az = atan(rv.x, rv.z);
	float w1 = (az + 0.75) / (0.15 + blur * 0.8);
	float w2 = (az - 1.9) / (0.2 + blur * 0.8);
	float win = exp(-w1 * w1) * smoothstep(-0.1, 0.25, rv.y) * smoothstep(0.85, 0.5, rv.y);
	win += 0.6 * exp(-w2 * w2) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.38, 0.95, up) - 0.3 * hor + 0.6 * win;
}
// ---- what is printed on the papers: each drawn about the origin, about 1 out; under 0 inside
float d_halo(vec2 p) { return (abs(length(p * vec2(1.0, 2.0)) - 0.8) - 0.17) * 0.62; }
float d_horns(vec2 p) {
	p.x = abs(p.x);
	float d = max(length(p - vec2(0.1, 0.2)) - 0.78, 0.66 - length(p - vec2(-0.05, 0.42)));
	return max(d, 0.2 - p.x);
}
float d_wings(vec2 p) {
	p.x = abs(p.x) - 0.1;
	float d = 9.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float a = 0.95 - 0.44 * fi;
		vec2 e = vec2(cos(a), sin(a));
		float l = 0.92 - 0.14 * fi;
		float h = clamp(dot(p, e) / l, 0.0, 1.0);
		d = min(d, length(p - e * l * h) - mix(0.035, 0.125, h));
	}
	return max(d, -p.x);
}
float cap2(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a; vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
float d_flake(vec2 p) {
	float r = length(p);
	float a = atan(p.y, p.x);
	a = abs(mod(a + 0.5236, 1.0472) - 0.5236);
	vec2 q = r * vec2(cos(a), sin(a));
	float d = cap2(q, vec2(0.0), vec2(0.95, 0.0), 0.05);
	d = min(d, cap2(q, vec2(0.4, 0.0), vec2(0.58, 0.31), 0.045));
	d = min(d, cap2(q, vec2(0.66, 0.0), vec2(0.78, 0.2), 0.04));
	return min(d, abs(q.x - 0.24) - 0.035);
}
vec2 spin(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
float ins(float d, float px) { return 1.0 - smoothstep(-px, px, d); }
// how the paper lies: slack over the box, and a few straight creases where it was handled, each dying out at both ends
float lie(vec2 q, float sd) {
	float h = n3(vec3(q * 7.0, sd)) * 0.0036 + n3(vec3(q * 17.0, sd + 4.0)) * 0.0007;
	for (int k = 0; k < 2; k++) {
		float cell = k == 0 ? 0.17 : 0.11;
		vec2 g = spin(q, 0.5 + float(k) * 1.1) / cell;
		vec2 id = floor(g);
		float r1 = h3(vec3(id, sd + float(k) * 7.0));
		float r2 = h3(vec3(id, sd + 31.0 + float(k) * 7.0));
		vec2 p = spin((fract(g) - 0.5), (r1 - 0.5) * 1.8);
		float along = 1.0 - smoothstep(0.1, 0.34 + 0.1 * r2, abs(p.x));
		h += (r2 > 0.5 ? 0.0011 : -0.0011) * along * step(0.45, r1) * exp(-abs(p.y - (r2 - 0.5) * 0.3) * cell / 0.0042);
	}
	return h;
}
void fragment() {
	int kind = int(COLOR.a * 16.0);
	vec3 col = COLOR.rgb;
	float w = length(fwidth(lp)) + 1e-6;
	vec3 N = NORMAL;
	float ndv = clamp(dot(N, VIEW), 0.0, 1.0);
	float rough = 0.6; float spec = 0.4; float metal = 0.0;
	vec3 glow = vec3(0.0);
	mat3 inv = mat3(INV_VIEW_MATRIX);
	if (kind <= 4 || kind == 15) {                       // ---- printed wrapping paper (15: plain)
		vec2 q = UV;
		float pq = max(length(dFdx(q)), length(dFdy(q))) + 1e-6;
		vec3 light = col;
		vec3 foil = vec3(0.98, 0.76, 0.33);
		float f = 0.0;                                   // how much of the print is here
		if (kind == 0) {                                 // red, little gold halos and horns
			col = vec3(0.72, 0.045, 0.065);
			vec2 g = q / 0.074;
			float row = floor(g.y);
			g.x += 0.5 * mod(row, 2.0);
			vec2 id = floor(g);
			vec2 p = (fract(g) - 0.5) / 0.335;
			p = spin(p, (h3(vec3(id, 2.0)) - 0.5) * 0.7);
			float px = pq / 0.074 / 0.335;
			float d = mod(id.x + row, 2.0) < 0.5 ? d_halo(p) : d_horns(p - vec2(0.0, -0.12));
			vec2 o = (fract(g + vec2(0.5, 0.5)) - 0.5) / 0.335;
			d = min(d, length(vec2(fract(g.x + 0.5) - 0.5, fract(g.y) - 0.5) / 0.335) - 0.11);
			f = mix(ins(d, px * 0.7), 0.2, smoothstep(0.35, 1.1, px));
			col = mix(col, foil, f);
		} else if (kind == 1) {                          // green: broad stripes, fine cream lines, wings down every other one
			float s = q.x / 0.062;
			float px = pq / 0.062;
			float odd = mod(floor(s), 2.0);
			col = mix(vec3(0.035, 0.27, 0.15), vec3(0.07, 0.4, 0.21), mix(odd, 0.5, smoothstep(0.4, 1.2, px)));
			float edge = min(fract(s), 1.0 - fract(s));
			float ln1 = mix(ins(abs(edge - 0.055) - 0.02, px * 0.7), 0.08, smoothstep(0.15, 0.6, px));
			vec2 p = vec2(fract(s) - 0.5, fract(q.y / 0.088 + 0.5 * mod(floor(s * 0.5), 2.0)) * 1.42 - 0.71) / 0.37;
			float wd = d_wings(p + vec2(0.0, 0.12));
			float dt = length(p - vec2(0.0, 1.02)) - 0.09;
			float wg = mix(ins(min(wd, dt), px / 0.37 * 0.7), 0.24, smoothstep(0.35, 1.1, px / 0.37)) * (1.0 - odd);
			col = mix(col, vec3(0.93, 0.88, 0.74), max(ln1, wg));
		} else if (kind == 2) {                          // blue, snowflakes big and small
			col = mix(vec3(0.05, 0.17, 0.47), vec3(0.09, 0.25, 0.58), n3(vec3(q * 5.0, 4.0)));
			for (int k = 0; k < 2; k++) {
				float cell = k == 0 ? 0.118 : 0.05;
				vec2 g = spin(q, k == 0 ? 0.0 : 0.6) / cell + float(k) * 0.37;
				g.x += 0.5 * mod(floor(g.y), 2.0);
				vec2 id = floor(g);
				float sc = (k == 0 ? 0.36 : 0.2) * mix(0.75, 1.1, h3(vec3(id, 5.0)));
				vec2 p = spin((fract(g) - 0.5) / sc, h3(vec3(id, 9.0)) * 1.05);
				float px = pq / cell / sc;
				float d = k == 0 ? d_flake(p) : length(p) - (h3(vec3(id, 12.0)) > 0.45 ? 0.36 : -1.0);
				f = max(f, mix(ins(d, px * 0.7), k == 0 ? 0.17 : 0.03, smoothstep(0.3, 1.0, px)));
			}
			col = mix(col, vec3(0.88, 0.94, 1.0), f);
			f = 0.0;
		} else if (kind == 3) {                          // the hatbox: stripes (22 pairs round it), halos and horns down the pale ones
			float s = q.x / 0.0414;
			float px = pq / 0.0414;
			float odd = mix(step(1.0, mod(s, 2.0)), 0.5, smoothstep(0.5, 1.4, px));
			vec3 plum = vec3(0.36, 0.07, 0.27);
			col = mix(plum, vec3(0.94, 0.86, 0.78), odd);
			float edge = min(fract(s), 1.0 - fract(s));
			f = mix(ins(edge - 0.045, px * 0.7), 0.09, smoothstep(0.2, 0.8, px));
			vec2 p = vec2(fract(s) - 0.5, fract(q.y / 0.052) * 1.256 - 0.628) / 0.3;
			float d = mod(floor(q.y / 0.052) + floor(s * 0.5), 2.0) < 0.5 ? d_halo(p) : d_horns(p + vec2(0.0, 0.1));
			col = mix(col, plum, ins(d, px / 0.3 * 0.7) * step(1.0, mod(s, 2.0)) * (1.0 - smoothstep(0.35, 1.0, px / 0.3)));
			col = mix(col, foil, f);
		} else if (kind == 15) {
			light = vec3(1.0);
		} else {                                         // its lid: plum, scattered halos
			col = vec3(0.4, 0.075, 0.3);
			vec2 g = q / 0.066;
			g.x += 0.5 * mod(floor(g.y), 2.0);
			vec2 id = floor(g);
			vec2 p = spin((fract(g) - 0.5) / 0.3, (h3(vec3(id, 3.0)) - 0.5) * 1.6);
			float px = pq / 0.066 / 0.3;
			float d = h3(vec3(id, 6.0)) > 0.3 ? d_halo(p) : length(p) - 0.16;
			f = mix(ins(d, px * 0.7), 0.12, smoothstep(0.35, 1.1, px));
			col = mix(col, foil, f);
		}
		float e = 0.0016;
		float h0 = lie(q, float(kind));
		vec2 gr = vec2(lie(q + vec2(e, 0.0), float(kind)) - h0, lie(q + vec2(0.0, e), float(kind)) - h0) / e;
		N = tip(N, VERTEX, q, gr * (0.35 + 0.65 * seen(24.0, pq)));
		float fib = n3(vec3(q * 900.0, 1.0)) * seen(900.0, pq) + 0.5 * (1.0 - seen(900.0, pq));
		col *= (0.96 + 0.08 * fib) * light;
		rough = 0.54 + 0.1 * fib;
		spec = 0.16;
		vec3 rv = inv * reflect(-VIEW, N);
		col = mix(col, col * (0.62 + 0.62 * room(rv, 0.25)), 0.35 + 0.65 * f);
		rough = mix(rough, 0.38, f);
		metal = 0.25 * f;
		// clear tape, torn off on a saw edge
		float saw = 0.04 * abs(fract(UV2.y * 7.0) - 0.5);
		float tx = abs(UV2.x) + saw;
		if (tx < 1.0 && abs(UV2.y) < 1.0) {
			float rim = max(smoothstep(0.93, 1.0, tx), smoothstep(0.9, 1.0, abs(UV2.y)));
			col = mix(col, vec3(0.9, 0.9, 0.84), 0.2 + 0.16 * rim + 0.1 * smoothstep(0.55, 0.8, n3(vec3(UV2 * vec2(3.0, 1.4), 4.0))));
			rough = 0.16;
			spec = 0.6;
			metal = 0.0;
		}
	} else if (kind == 5) {                              // a gift tag: cream card, a halo over horns (UV -1..1, UV2 its half size)
		vec2 q = UV * UV2;
		float pq = length(fwidth(q)) + 1e-6;
		vec2 in2 = UV2 - abs(q);
		float line = ins(abs(min(in2.x, in2.y) - 0.0045) - 0.0008, pq * 0.7);
		vec2 p = vec2(q.y, -q.x - 0.003) / 0.0145;
		float d = min(d_halo((p - vec2(0.0, 0.8)) / 0.95), d_horns((p + vec2(0.0, 0.3)) / 1.05));
		float art = ins(d, pq / 0.0145 * 0.7);
		float g = n3(vec3(q * 500.0, 2.0)) * seen(500.0, pq);
		col *= 0.95 + 0.07 * g;
		col = mix(col, vec3(0.62, 0.06, 0.08), max(line, art) * 0.92);
		rough = 0.8; spec = 0.25;
	} else if (kind == 6 || kind == 7) {                 // ---- ribbon
		float hw = max(UV2.x, 0.002);
		vec2 q = vec2(UV.x * hw, UV.y);
		float pq = length(fwidth(q)) + 1e-6;
		float selv = smoothstep(hw - 0.0035, hw - 0.0022, abs(q.x));
		if (kind == 6) {                                 // satin: it goes from deep to bright as it turns
			float th = n3(vec3(q.x * 2600.0, q.y * 30.0, 3.0)) * seen(2600.0, pq) + 0.5 * (1.0 - seen(2600.0, pq));
			vec3 rv = inv * reflect(-VIEW, N);
			float sh = room(rv, 0.32);
			col *= 0.5 + 0.38 * sh + 0.3 * pow(ndv, 1.6) + 0.1 * (th - 0.5);
			col += col * smoothstep(0.75, 1.15, sh) * 0.35;
			rough = 0.34 + 0.12 * th; spec = 0.6;
		} else {                                         // grosgrain: ribs across, a thin line of color down each side
			float rb = 0.5 + 0.5 * sin(q.y * 2100.0);
			rb = mix(0.5, rb, seen(334.0, pq));
			vec3 rv = inv * reflect(-VIEW, N);
			col = mix(col, vec3(0.16, 0.3, 0.62), ins(abs(abs(q.x) - hw * 0.72) - hw * 0.07, pq * 0.7));
			col *= (0.72 + 0.26 * rb) * (0.75 + 0.35 * room(rv, 0.5));
			rough = 0.62; spec = 0.35;
		}
		col *= 1.0 - 0.22 * selv * seen(400.0, pq);
	} else if (kind == 8) {                              // cord (UV x once round, y metres along)
		float t = fract(UV.x * 2.0 + UV.y * 160.0);
		col *= mix(0.8, 0.5 + 0.6 * sqrt(max(sin(t * 3.14159), 0.0)), seen(320.0, w));
		rough = 0.8; spec = 0.2;
	} else if (kind == 9) {                              // ---- a glass ball: UV2 x its own number, y its finish
		vec3 rv = inv * reflect(-VIEW, N);
		float fr = pow(1.0 - ndv, 3.0);
		vec3 deep = col * (0.42 + 0.5 * ndv);
		float band = 0.0;
		if (UV2.y > 0.66) {                              // painted: two lines and a row of dots round its middle
			float v = abs(UV.y - 0.5);
			float pv = fwidth(UV.y) + 1e-5;
			band = ins(abs(v - 0.1) - 0.012, pv);
			vec2 dq = vec2((fract(UV.x * 14.0) - 0.5) * 0.42, UV.y - 0.5);
			band = max(band, ins(length(dq) - 0.042, pv));
		}
		if (UV2.y > 0.33 && UV2.y < 0.66) {              // frosted
			float g = n3(lp * 420.0) * seen(420.0, w);
			col = deep * (0.75 + 0.4 * room(rv, 0.8)) + 0.1 * g * col;
			rough = 0.5; spec = 0.5;
		} else {
			float rm = room(rv, 0.02);
			col = deep * (0.5 + 0.75 * rm) + mix(vec3(1.0), col, 0.45) * (0.1 + 0.55 * fr) * rm + vec3(0.5, 0.48, 0.44) * smoothstep(0.98, 1.3, rm);
			rough = 0.1; spec = 0.7;
		}
		col = mix(col, vec3(0.95, 0.92, 0.84) * (0.6 + 0.4 * ndv), band * 0.9);
	} else if (kind == 10) {                             // gold, silver, brass: polished, not a mirror
		vec3 rv = inv * reflect(-VIEW, N);
		float m = n3(lp * 60.0);
		col *= 0.42 + 0.78 * room(rv, 0.12 + 0.1 * m);
		col += col * pow(1.0 - ndv, 3.0) * 0.4;
		rough = 0.26 + 0.12 * m; spec = 0.65; metal = 0.3;
	} else if (kind == 11) {                             // the halo: lit from inside
		float breathe = 0.95 + 0.05 * sin(TIME * 0.9);
		glow = pow(max(col, vec3(0.0)), vec3(2.2)) * (1.15 + 0.8 * ndv) * breathe * 1.5 + vec3(0.5, 0.42, 0.28) * pow(ndv, 4.0);
		col *= 0.4;
		rough = 0.3;
	} else if (kind == 12) {                             // black iron; alight in its cracks where the vertex color is red
		float ember = step(0.6, UV2.y);
		float d1 = n3(lp * 70.0 + UV2.x * 40.0);
		vec3 rv = inv * reflect(-VIEW, N);
		vec3 q = lp * 21.0 + UV2.x * 91.0;
		vec3 ip = floor(q); vec3 fp = fract(q);
		float a1 = 8.0; float a2 = 8.0;
		if (ember > 0.5) {
			for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = vec3(h3(ip + g), h3(ip + g + 19.1), h3(ip + g + 47.7));
				float dd = length(g + o - fp);
				if (dd < a1) { a2 = a1; a1 = dd; } else if (dd < a2) { a2 = dd; }
			}
		}
		float some = smoothstep(0.42, 0.62, n3(q * 0.36 + 5.0));
		float pw = w * 21.0;
		float ck = ember * some * (1.0 - smoothstep(0.02, 0.06 + pw, a2 - a1)) * mix(1.0, 0.45, smoothstep(0.05, 0.4, pw));
		col *= (0.6 + 0.5 * d1) * (0.55 + 0.6 * room(rv, 0.4));
		float pulse = 0.8 + 0.2 * sin(TIME * 0.8 + UV2.x * 50.0);
		glow = vec3(1.0, 0.2, 0.02) * ck * 2.1 * pulse + vec3(0.5, 0.05, 0.0) * ember * some * (1.0 - smoothstep(0.0, 0.32, a2 - a1)) * 0.35;
		rough = 0.5 + 0.2 * d1; spec = 0.55; metal = 0.25;
	} else if (kind == 13) {                             // snow lying (vertex color: how clean)
		vec3 bq = lp * 21.0;
		float b0 = n3(bq);
		vec3 lump = vec3(n3(bq + vec3(0.35, 0.0, 0.0)), n3(bq + vec3(0.0, 0.35, 0.0)), n3(bq + vec3(0.0, 0.0, 0.35))) - b0;
		N = normalize(N - transpose(inv) * lump * 1.5 * seen(21.0, w));
		float big = n3(lp * 8.0) * 0.6 + n3(lp * 19.0) * 0.4;
		float gr = n3(lp * 240.0) * seen(240.0, w) + 0.5 * (1.0 - seen(240.0, w));
		float up = clamp((inv * N).y, 0.0, 1.0);
		col *= mix(vec3(0.74, 0.82, 0.95), vec3(0.96, 0.98, 1.0), clamp(up * 0.75 + big * 0.35, 0.0, 1.0)) * (0.965 + 0.05 * gr);
		vec3 cell = floor(lp * 250.0);
		vec3 rv = inv * reflect(-VIEW, N);
		float spark = step(0.985, h3(cell)) * pow(clamp(dot(normalize(vec3(h3(cell + 3.0), h3(cell + 7.0), h3(cell + 11.0)) * 2.0 - 1.0), rv), 0.0, 1.0), 12.0) * seen(200.0, w);
		glow = vec3(0.03, 0.045, 0.07) * col + vec3(0.9, 0.95, 1.0) * spark * 0.9;
		rough = 0.88; spec = 0.25;
	} else {                                             // the dark inside the tree
		col *= 0.7 + 0.5 * n3(lp * 9.0);
		rough = 0.95; spec = 0.1;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = glow;
	NORMAL = N;
}
"""

# Snow lying on the boughs: UV runs -1..1 across a lump and along it, and its edge crumbles away in among the needles.
const SNOW := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	float w = max(length(dFdx(lp)), length(dFdy(lp))) + 1e-6;
	float near = 1.0 - smoothstep(0.006, 0.02, w);
	float edge = max(abs(UV.x), abs(UV.y * UV.y * UV.y));
	float fray = mix(0.5, n3(lp * 23.0) * 0.55 + n3(lp * 64.0) * 0.45, near);
	if (edge > 0.4 + 0.86 * fray) discard;
	vec3 q = lp * 17.0;
	vec3 lump = vec3(n3(q + vec3(0.3, 0.0, 0.0)), n3(q + vec3(0.0, 0.3, 0.0)), n3(q + vec3(0.0, 0.0, 0.3))) - n3(q);
	mat3 inv = mat3(INV_VIEW_MATRIX);
	NORMAL = normalize(NORMAL - transpose(inv) * lump * 1.5 * near);
	float up = clamp((inv * NORMAL).y, 0.0, 1.0);
	vec3 col = COLOR.rgb * mix(vec3(0.78, 0.86, 0.97), vec3(0.96, 0.98, 1.0), clamp(up * 0.8 + 0.25 * fray, 0.0, 1.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	BACKLIGHT = ALBEDO * 0.35;          // (light comes through it: its shady side is never dull)
	EMISSION = vec3(0.03, 0.045, 0.07) * col;
	ROUGHNESS = 0.88;
	SPECULAR = 0.2;
}
"""

const NEEDLES := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Vertex color: rgb the needles, alpha how open to the sky (0 deep in the tree). UV2: x how far it swings, y its own beat
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float burnt = 0.0;
uniform float snowed = 1.0;
varying vec3 lp;
NOISE
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.1 + w.x * 0.7 + w.z * 0.5 + UV2.y * 6.3) * 0.6 + sin(TIME * 2.3 + w.x * 1.9 + UV2.y * 17.0) * 0.3;
	VERTEX += vec3(s * 0.012, s * 0.008, s * 0.012) * UV2.x;   // (barely: it is hung with glass)
	lp = VERTEX;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 sz = vec2(textureSize(tex, 0));
	vec2 dx = dFdx(UV) * sz; vec2 dy = dFdy(UV) * sz;
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (t.a * (1.0 + min(lod, 4.0) * 0.2) < 0.4) { discard; }
	float open = COLOR.a;
	vec3 c = COLOR.rgb * (0.4 + 1.2 * t.r);
	float tips = t.b;
	c = mix(c, c * vec3(1.25, 1.3, 1.0) + vec3(0.012, 0.022, 0.006), tips * 0.45 * (1.0 - burnt));
	c = mix(c, vec3(0.36, 0.26, 0.18) * (0.45 + 0.9 * t.r) * mix(1.0, 0.45, burnt), smoothstep(0.35, 0.8, t.g) * 0.9);
	c *= mix(0.42, 1.0, open);
	vec3 N = FRONT_FACING ? NORMAL : -NORMAL;
	vec2 tn = texture(tex_n, UV).xy * 2.0 - 1.0;
	N = normalize(N + (TANGENT * tn.x + BINORMAL * tn.y) * 0.75);
	float up = (INV_VIEW_MATRIX * vec4(N, 0.0)).y;
	float drift = n3(lp * 4.0) * 0.65 + n3(lp * 13.0) * 0.35;
	float sn = smoothstep(0.42, 0.8, up + (t.r - 0.5) * 0.6 + (drift - 0.5) * 1.9 - 0.32 - 0.5 * (1.0 - snowed)) * smoothstep(0.35, 0.8, open);
	c = mix(c, vec3(0.9, 0.935, 0.99), sn * 0.92);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * 0.3 * open;
	// the tips of burnt needles, still alight
	float live = smoothstep(0.45, 0.62, n3(lp * 3.1 + 7.0) * 0.7 + n3(lp * 11.0) * 0.3);
	float pulse = 0.75 + 0.25 * sin(TIME * 0.9 + UV2.y * 40.0 + lp.y * 3.0);
	EMISSION = burnt * smoothstep(0.42, 0.95, tips) * mix(0.35, 1.0, live) * pulse * mix(vec3(0.75, 0.05, 0.005), vec3(1.0, 0.33, 0.04), smoothstep(0.6, 1.0, tips) * live) * 2.6 * (1.0 - sn);
	NORMAL = N;
}
"""

const GLOW := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// UV2: x how high its middle stands, y its radius
void vertex() {
	// (turned to the eye, and a little nearer than the ring, so the ring does not cut it)
	vec3 c = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, UV2.x, 0.0, 1.0)).xyz;
	VERTEX = c + vec3((UV * 2.0 - 1.0) * UV2.y * length(MODEL_MATRIX[1].xyz), 0.0) + normalize(-c) * 0.25;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float g = pow(max(1.0 - r, 0.0), 2.4) * 0.5;
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * g * (0.95 + 0.05 * sin(TIME * 0.9));
}
"""

static var _mats := {}
static var _shaders := {}


static func material(n: String) -> ShaderMaterial:
	if _mats.has(n):
		return _mats[n]
	var which := "needles" if n == "embers" else n
	if not _shaders.has(which):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(({"lights": LIGHTS, "trim": TRIM, "needles": NEEDLES, "snow": SNOW, "glow": GLOW}[which] as String).replace("NOISE", NOISE))
		_shaders[which] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[which]
	if which == "needles":
		m.set_shader_parameter("tex", load("res://assets/textures/land/cards.png"))
		m.set_shader_parameter("tex_n", load("res://assets/textures/land/cards_n.png"))
		m.set_shader_parameter("burnt", 1.0 if n == "embers" else 0.0)
		m.set_shader_parameter("snowed", 0.35 if n == "embers" else 1.0)
	_mats[n] = m
	return m


# One of each shader (fx_warmup.gd draws them once behind the menus).
static func materials() -> Array:
	return [material("lights"), material("trim"), material("needles"), material("embers"), material("snow"), material("glow")]
