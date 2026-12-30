# The surfaces of halo_works_things.gd that nothing else in the game is made of: molten gold and the hot lining round it, the same gold
# gone cold on top with the glow in its cracks, a buffing wheel that turns, halos that slide along a rail, gold that glows softly.
# One small shader each. COLOR as seen, its alpha as each says. What moves, moves by TIME, and every period goes evenly into the hour
# after which TIME starts again. No textures, no particles, no instance uniforms.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

const AXLE := Vector2(1.13, -0.02)     # the buffing wheels' axle: its height, its z
const PIVOT := 0.95                    # where on the rail the halos swing from (height)
const EVERY := 2.5                     # s: a halo has moved on by one place

const HEAD := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
// a bright room for metal to show (fine_shaders.gd's)
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow(abs((az - 1.9) / (0.22 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
vec3 lin(vec3 c) { return pow(clamp(c, vec3(0.0), vec3(2.0)), vec3(2.2)); }
"""

# Gold in the pot (alpha 1; UV in meters over its surface), and what stands round it and is hot (alpha under 0.95: how hot; the color:
# what it is made of, cold). CRUST true: a skin has set on it, cracked, and the glow comes and goes in the cracks.
const HEAT := """
void vertex() { lp = VERTEX; }
float melt(vec2 p, vec2 flow, float z) { return fb(vec3((p + flow) * 5.2, z)); }
void fragment() {
	float al = COLOR.a;
	vec3 col = COLOR.rgb;
	vec3 glow = vec3(0.0);
	float rough = 0.9;
	if (al < 0.95) {
		float big = fb(lp * 7.0);
		float grit = n3(lp * 55.0);
		float heat = clamp(al * (0.78 + 0.45 * big), 0.0, 1.0);
		float breath = 0.94 + 0.06 * sin(TIME * TAU / 6.0 + big * 9.0);
		col *= 0.72 + 0.4 * big + 0.2 * grit;
		glow = mix(vec3(0.5, 0.05, 0.01), vec3(1.0, 0.55, 0.14), smoothstep(0.25, 0.95, heat)) * smoothstep(0.08, 0.85, heat) * breath;
	} else if (CRUST) {
		vec2 p = UV * 7.5 + 0.35 * (vec2(n3(vec3(UV * 9.0, 1.0)), n3(vec3(UV * 9.0, 5.0))) - 0.5);
		vec2 ip = floor(p);
		float d1 = 9.0;
		float d2 = 9.0;
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
			vec2 g = ip + vec2(float(x), float(y));
			vec2 o = g + 0.15 + 0.7 * vec2(h3(vec3(g, 1.0)), h3(vec3(g, 8.0)));
			float d = length(p - o);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
		float edge = d2 - d1;
		float far = fwidth(p.x) + fwidth(p.y);
		float where = n3(vec3(UV * 3.2, 4.0));
		float breath = 0.75 + 0.25 * sin(TIME * TAU / 7.2 + where * 14.0);
		float wide = mix(0.035, 0.17, smoothstep(0.35, 0.75, where));
		float crack = 1.0 - smoothstep(wide * 0.4, wide + far, edge);
		float warm = 1.0 - smoothstep(0.0, 0.55, edge);
		float grit = n3(vec3(UV * 70.0, 2.0));
		float big = fb(vec3(UV * 9.0, 6.0));
		col = mix(vec3(0.17, 0.115, 0.08), vec3(0.34, 0.22, 0.11), smoothstep(0.4, 0.75, big)) * (0.75 + 0.5 * grit);
		glow = mix(vec3(0.85, 0.16, 0.02), vec3(1.0, 0.66, 0.2), crack) * (crack * 1.1 + 0.32 * warm * warm) * breath * smoothstep(0.12, 0.5, where + 0.2);
	} else {
		// the skin on it drifts: two patterns take turns, each let go of while it doesn't show
		float a = fract(TIME / 12.0);
		float b = fract(TIME / 12.0 + 0.5);
		vec2 flow = (vec2(n3(vec3(UV * 2.3, 1.0)), n3(vec3(UV * 2.3, 7.0))) - 0.5) * 0.9;
		float s = mix(melt(UV, flow * (b - 0.5), 11.0), melt(UV, flow * (a - 0.5), 3.0), 1.0 - abs(2.0 * a - 1.0));
		float raft = smoothstep(0.46, 0.66, s);
		float seam = 1.0 - smoothstep(0.0, 0.07, abs(s - 0.47));
		vec3 hot = mix(vec3(1.0, 0.56, 0.1), vec3(1.0, 0.74, 0.25), smoothstep(0.28, 0.48, s));
		glow = mix(hot, vec3(0.86, 0.33, 0.05), raft * 0.9) + vec3(0.1, 0.13, 0.1) * seam;
		glow *= 0.92 + 0.16 * fb(vec3(UV * 16.0, 2.0));
		col = vec3(0.6, 0.35, 0.1);
		rough = 0.4;
	}
	ALBEDO = lin(col);
	EMISSION = lin(glow);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
"""

# A buffing wheel on its axle (alpha 1: cotton, its pleats sewn in rings; 0: the steel it is clamped with). UV.y along its section, over
# the rim (halfway) to the other side. TURNS: how often a second.
const BUFF := """
const vec2 AXLE = vec2(AXLE_Y, AXLE_Z);
void vertex() {
	lp = VERTEX - vec3(0.0, AXLE);
	float a = TAU * fract(TIME * TURNS);
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));   // (over the top and down toward whoever stands at it)
	VERTEX.yz = AXLE + m * lp.yz;
	NORMAL.yz = m * NORMAL.yz;
}
void fragment() {
	vec3 col = COLOR.rgb;
	float r = length(lp.yz);
	float an = atan(lp.z, lp.y) / TAU + 0.5;
	float rough = 0.95;
	float metal = 0.0;
	if (COLOR.a > 0.5) {
		float outer = 1.0 - abs(2.0 * UV.y - 1.0);
		float far = fwidth(r) + 1e-5;
		float near = 1.0 - smoothstep(0.002, 0.012, far);
		float f = abs(fract(an * 24.0 + 0.7 * outer) - 0.5);
		float pleat = 1.0 - smoothstep(0.02, 0.16, f);
		float ring = 0.0;
		for (int i = 0; i < 2; i++) { ring = max(ring, 1.0 - smoothstep(0.0012, 0.003 + far, abs(r - 0.1 - 0.06 * float(i)))); }
		ring *= step(0.35, fract(an * 60.0));
		float weave = n3(lp * 260.0) * near + 0.5 * (1.0 - near);
		vec3 q = vec3(cos(an * TAU) * 2.2, sin(an * TAU) * 2.2, lp.x * 9.0);
		float rouge = smoothstep(0.4, 0.8, n3(q) * 0.75 + 0.42 * outer);
		col *= 0.86 + 0.2 * weave;
		col = mix(col, vec3(0.6, 0.34, 0.22), rouge * 0.4);
		col = mix(col, vec3(0.36, 0.3, 0.26), smoothstep(0.72, 0.5, n3(q * 0.8 + 5.0)) * 0.22 * outer);
		col *= 1.0 - 0.36 * pleat;
		col = mix(col, vec3(0.42, 0.3, 0.22), ring * 0.6);
	} else {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(NORMAL)), 0.0)).xyz;
		col *= 0.35 + 0.75 * room(rv, 0.2);
		rough = 0.35;
		metal = 0.2;
	}
	ALBEDO = lin(col);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.4;
}
"""

# Halos on their way (alpha 1: a halo, glowing; 0: the trolley and hook it hangs by). UV2.y: how far apart they are; each slides on by
# that much and starts again, one just like it in its place. They sway as they go, by where they are, so nothing jumps.
const RIDE := """
void vertex() {
	lp = VERTEX;
	VERTEX.x += fract(TIME / EVERY) * UV2.y;
	float sway = 0.045 * sin(VERTEX.x * 1.7) + 0.025 * sin(VERTEX.x * 3.9 + 1.0);
	VERTEX.z += sway * max(PIVOT - VERTEX.y, 0.0);
}
void fragment() {
	vec3 col = COLOR.rgb;
	vec3 nn = normalize(NORMAL);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 2.0);
	float halo = step(0.8, COLOR.a);
	float shine = room(rv, 0.2);
	EMISSION = lin(col * mix(0.0, 0.74 + 0.24 * shine + 0.35 * fres, halo));
	ALBEDO = lin(col * mix(shine, 0.35 + 0.45 * shine, halo));
	ROUGHNESS = mix(0.42, 0.28, halo);
	METALLIC = 0.2;
	SPECULAR = 0.55;
}
"""

# Something lit (alpha: how brightly).
const LIT := """
void vertex() { lp = VERTEX; }
void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.0);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(NORMAL)), 0.0)).xyz;
	ALBEDO = lin(COLOR.rgb * 0.6);
	EMISSION = lin(COLOR.rgb * COLOR.a * (0.62 + 0.36 * room(rv, 0.2) + 0.3 * fres));
	ROUGHNESS = 0.35;
}
"""

const ALL := ["ht_molten", "ht_crust", "ht_spin", "ht_rest", "ht_ride", "ht_lit"]

static var _mats := {}


static func material(b: String) -> Material:
	if not _mats.has(b):
		var body: String = {"ht_ride": RIDE, "ht_lit": LIT}.get(b, BUFF if b in ["ht_spin", "ht_rest"] else HEAT)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of((HEAD.replace("NOISE", FS.NOISE) + body).replace("CRUST", "true" if b == "ht_crust" else "false") \
				.replace("TURNS", "1.25" if b == "ht_spin" else "0.0").replace("AXLE_Y", "%.4f" % AXLE.x).replace("AXLE_Z", "%.4f" % AXLE.y) \
				.replace("PIVOT", "%.4f" % PIVOT).replace("EVERY", "%.4f" % EVERY))
		_mats[b] = m
	return _mats[b]


static func materials() -> Array:
	return ALL.map(material)
