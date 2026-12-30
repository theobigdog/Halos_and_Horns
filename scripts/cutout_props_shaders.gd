# What the wooden cutouts are made of (cutout_props.gd; which part is what: cutout_props_shapes.gd's header). One shader, `oak` or plywood.
# Both are solid: the grain and the sheets go through the wood, so a face, its edge and its end agree. The paint lies on it as the drawing's
# sheets say (tools/make_cutout_sheet.py): egg paint over gesso that has flaked off old oak, gold leaf over red clay; or house paint, one coat over
# another. It knows nothing of the time, of where a cutout stands or who looks: a disguise and the real one are the same to the last dot.
extends RefCounted

const PAINT := "res://assets/textures/cutouts/paint.png"
const MASK := "res://assets/textures/cutouts/mask.png"

const WOOD := """
shader_type spatial;
render_mode diffuse_burley;
uniform float oak = 1.0;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
const float PLANK = 0.210;      // m wide, the old boards; a joint runs down half a plank from the middle
const float PITCH = 0.0026;     // m thick, a sheet of the plywood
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
// how much of a pattern of f lines a meter can be seen where a dot of the screen is w meters
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// the cracks a board dries with: long, along the grain, closing to nothing at both ends (q: across, along)
float check(vec2 q, float sd, float pw) {
	float ck = 0.0;
	for (int k = 0; k < 2; k++) {
		float wide = k == 0 ? 0.083 : 0.047;
		float len = k == 0 ? 0.62 : 0.33;
		float row = floor(q.x / wide);
		float y = q.y / len + h3(vec3(row, sd, 3.0 + float(k))) * 7.0;
		vec3 id = vec3(row + 11.0, floor(y), sd + float(k) * 17.0);
		float t = (fract(y) - 0.5) / mix(0.16, 0.46, h3(id + 1.7));
		float at = mix(0.25, 0.75, h3(id + 4.1)) * wide + 0.005 * (n3(vec3(q.y * 9.0, row, sd)) - 0.5);
		float open = mix(0.0006, k == 0 ? 0.0024 : 0.0014, h3(id + 8.3)) * max(1.0 - t * t, 0.0);
		float here = step(k == 0 ? 0.30 : 0.55, h3(id)) * step(abs(t), 1.0) * smoothstep(0.0, 0.0004, open);
		ck = max(ck, here * (1.0 - smoothstep(open * 0.5, open + pw, abs(q.x - row * wide - at))) * min(1.0, open / (pw * 0.35 + 0.00001)));
	}
	return ck;
}
// the net of fine cracks old paint has: how near the nearest one is (0..1), in cells
float net(vec2 p) {
	vec2 c = floor(p); vec2 f = fract(p);
	float a = 9.0; float b = 9.0;
	for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) {
		vec2 o = vec2(float(i), float(j));
		vec2 r = o + vec2(h3(vec3(c + o, 1.0)), h3(vec3(c + o, 7.0))) * 0.9 - f;
		float d = dot(r, r);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	} }
	return sqrt(b) - sqrt(a);
}
void fragment() {
	vec3 v = VERTEX;
	float pw = max(length(fwidth(lp)), 0.00001);
	float sd = floor(UV2.y * 61.0) + 1.0;
	float board = step(0.5, COLOR.r);
	float face = board * smoothstep(0.30, 0.45, ln.z);
	vec3 col; float rough; float h = 0.0; float spec = 0.35;
	vec4 m = texture(mask, UV);
	vec3 paints = texture(paint, UV).rgb;
	if (oak > 0.5) {
		vec3 q = COLOR.b < 0.25 ? lp.xzy : (COLOR.b < 0.75 ? lp.yzx : lp.xyz);      // across the grain twice, and along it
		// four planks side by side, each out of another log
		float wide = (lp.x + PLANK * 0.5) / PLANK;
		float which = floor(wide);
		float joint = (0.5 - abs(fract(wide) - 0.5)) * PLANK + 0.0012 * (n3(vec3(lp.y * 11.0, which, 4.0)) - 0.5);
		sd += board * which * 5.3;
		float gap = board * (1.0 - smoothstep(0.0009, 0.0014 + pw, joint)) * min(1.0, 0.0016 / (pw * 0.5));
		// the rings of the log about a heart that lies behind the board and wanders
		vec2 heart = vec2((h3(vec3(sd, 1.0, 2.0)) - 0.5) * 0.13, -0.045 - 0.09 * h3(vec3(sd, 3.0, 4.0)));
		heart += (vec2(n3(vec3(q.z * 1.9, sd, 1.0)), n3(vec3(q.z * 2.3, sd, 7.0))) - 0.5) * 0.085;
		float ring = length(q.xy - heart) / 0.0058 + (n3(vec3(q.xy * 21.0, q.z * 2.6) + sd) - 0.5) * 1.6;
		float f = fract(ring);
		float late = mix(0.45, smoothstep(0.10, 0.80, f) * (1.0 - smoothstep(0.90, 1.0, f)), seen(1.0, fwidth(ring)));
		float pore = smoothstep(0.60, 0.82, n3(vec3(q.xy * 620.0, q.z * 21.0))) * (1.0 - 0.75 * late) * seen(620.0, pw);
		float ray = smoothstep(0.74, 0.86, n3(vec3(q.xy * vec2(150.0, 90.0), q.z * 34.0) + sd)) * seen(150.0, pw);
		float big = fb(vec3(q.xy * 5.0, q.z * 2.2) + sd * 1.7);
		vec3 ends = abs(COLOR.b < 0.25 ? vec3(ln.y) : (COLOR.b < 0.75 ? vec3(ln.x) : vec3(ln.z)));
		float cut = smoothstep(0.6, 0.85, ends.x);
		col = mix(vec3(0.300, 0.158, 0.066), vec3(0.176, 0.082, 0.030), late);
		col *= (0.62 + 0.62 * big) * (0.86 + 0.28 * h3(vec3(sd, 9.0, 1.0))) * (0.62 + 0.76 * COLOR.g);
		col = mix(col, col * 0.42, pore * 0.8);
		col = mix(col, col * 1.32, ray * 0.45 * (1.0 - cut));
		col *= 1.0 - 0.42 * cut;                                        // (end grain drinks in the dirt)
		float ck = check(vec2(q.x + q.y * 0.35, q.z), sd, pw) * (1.0 - cut * 0.7);
		float low = 1.0 - smoothstep(0.0, 0.055, lp.y);                 // (and so does a foot on the ground)
		col *= 1.0 - 0.38 * low * (0.55 + 0.45 * big);
		rough = 0.74 - 0.10 * late + 0.10 * cut;
		h = (late * 0.00022 - pore * 0.00030) * seen(172.0, pw) + n3(vec3(q.xy * 34.0, q.z * 5.0) + sd) * 0.0011 - ck * 0.0022 - gap * 0.0030;
		// the paint: how much is left, its edge torn along the grain
		float chip = m.r + (fb(vec3(lp.xy * vec2(120.0, 46.0), 3.0)) - 0.5) * 0.34 + (n3(vec3(lp.x * 420.0, lp.y * 24.0, 5.0)) - 0.5) * 0.20 * seen(420.0, pw);
		chip -= gap * 0.9 + ck * 0.5 + (1.0 - smoothstep(0.75, 0.97, ln.z)) * 0.34;     // (gone first along a joint, a crack, the board's own edge)
		float e = clamp(fwidth(chip), 0.02, 0.25);
		float on = smoothstep(0.5 - e, 0.5 + e, chip) * face;
		float chalk = smoothstep(0.37 - e, 0.37 + e, chip) * face * (1.0 - on) * (1.0 - 0.85 * m.b) * smoothstep(0.38, 0.55, n3(vec3(lp.xy * 38.0, 8.0)));
		float gold = smoothstep(0.35, 0.65, m.g);
		float fine = seen(118.0, pw);
		float craze = (1.0 - smoothstep(0.02, 0.07 + pw * 118.0, net(lp.xy * vec2(104.0, 71.0) + 0.9 * vec2(n3(vec3(lp.xy * 31.0, 3.0)), n3(vec3(lp.xy * 31.0, 9.0)))))) * fine * (1.0 - 0.6 * gold);
		vec3 egg = paints * mix(vec3(0.80, 0.76, 0.68), vec3(1.04, 1.0, 0.93), fb(vec3(lp.xy * 7.0, 2.0)));      // (its old varnish)
		egg *= 0.93 + 0.14 * n3(vec3(lp.x * 260.0, lp.y * 260.0, 6.0) * vec3(1.0, 0.16, 1.0));
		float rub = smoothstep(0.56, 0.72, fb(vec3(lp.xy * 33.0, 12.0))) * gold;
		egg = mix(egg, vec3(0.34, 0.060, 0.028), rub * 0.72);
		egg = mix(egg, egg * 0.45, craze * mix(0.12, 0.42, n3(vec3(lp.xy * 9.0, 21.0))));   // (more of it here, less there)
		col = mix(col, vec3(0.66, 0.58, 0.43) * (0.80 + 0.30 * big), chalk);
		col = mix(col, egg, on);
		float leaf = on * gold * (1.0 - rub);
		rough = mix(rough, mix(0.62, 0.40, leaf), on);
		spec = mix(spec, 0.62, leaf);
		METALLIC = leaf * 0.35;
		h = mix(h, h * 0.45 + 0.00050 + m.b * 0.00026 - craze * 0.00016, on) + chalk * 0.00030;
		col *= 1.0 - 0.86 * gap;
		col = mix(col, vec3(0.018, 0.010, 0.006), ck * (1.0 - 0.5 * on));
	} else {
		// which way the sheets lie on each other (t: how far through them), and what is left are the sheet's own two ways
		float t = COLOR.b < 0.25 ? lp.z + 0.0143 : (COLOR.b < 0.75 ? lp.y : lp.x + 0.0091);
		vec2 q = COLOR.b < 0.25 ? lp.xy : (COLOR.b < 0.75 ? lp.zx : lp.zy);
		float up = abs(COLOR.b < 0.25 ? ln.z : (COLOR.b < 0.75 ? ln.y : ln.x));
		float flat_ = smoothstep(0.45, 0.65, up);
		sd += floor(t / 0.0143 + 0.25) * 3.0 * flat_;   // (a quarter on: a face that lies on the line between two would be speckled with both)
		// a face: veneer peeled off a turning log, long flames of grain
		float fl = (n3(vec3(q.x * 6.5, q.y * 1.15, sd)) + 0.32 * n3(vec3(q.x * 19.0, q.y * 2.6, sd + 5.0))) * 11.0;
		float f = fract(fl);
		float band = mix(0.4, smoothstep(0.0, 0.78, f) * (1.0 - smoothstep(0.86, 1.0, f)), seen(1.0, fwidth(fl)));
		float hair = (n3(vec3(q.x * 900.0, q.y * 16.0, sd)) - 0.5) * seen(900.0, pw);
		vec3 face_c = mix(vec3(0.780, 0.560, 0.315), vec3(0.610, 0.370, 0.170), band * 0.75) * (1.0 + 0.07 * hair);
		// a knot cut out and a boat of clean wood let in
		vec2 cell = vec2(0.34, 0.41);
		vec2 g = q / cell + 0.37 + sd * 0.21;
		vec2 id = floor(g);
		vec2 b = (fract(g) - 0.5 - (vec2(h3(vec3(id, sd)), h3(vec3(id, sd + 4.0))) - 0.5) * 0.5) * cell;
		float hull = 0.0165 * (1.0 - pow(abs(b.y) / 0.052, 2.4)) - abs(b.x);
		float boat = step(0.52, h3(vec3(id, sd + 9.0))) * step(abs(b.y), 0.056);
		float in_ = boat * smoothstep(-pw, pw, hull);
		float rim = boat * (1.0 - smoothstep(0.0004, 0.0009 + pw, abs(hull))) * min(1.0, 0.0010 / (pw * 0.6));
		face_c = mix(face_c, vec3(0.800, 0.590, 0.345) * (1.0 + 0.10 * (n3(vec3(b.x * 240.0, b.y * 9.0, 3.0)) - 0.5) + 0.16 * hair), in_);
		face_c = mix(face_c, vec3(0.200, 0.105, 0.045), rim * 0.8);
		// an edge: the sheets, along their grain and across it by turns, a dark line of glue between
		float n = t / PITCH + 0.05 * (n3(vec3(q * 60.0, 1.0)) - 0.5);
		float ply = floor(n + 0.0001);
		float even = mod(ply, 2.0);
		float gl = (1.0 - smoothstep(0.05, 0.11 + pw / PITCH, 0.5 - abs(fract(n) - 0.5))) * seen(1.0 / PITCH, pw);
		vec3 edge = mix(vec3(0.720, 0.500, 0.265), vec3(0.330, 0.175, 0.078), even * mix(0.45, 1.0, seen(0.5 / PITCH, pw)));
		edge *= 0.84 + 0.32 * n3(vec3(q * mix(vec2(70.0), vec2(420.0), even), ply + 3.0));
		edge = mix(edge, vec3(0.120, 0.060, 0.028), gl * 0.75);
		col = mix(edge, face_c, flat_) * (0.74 + 0.52 * COLOR.g);
		rough = 0.68;
		h = mix(-0.00016 * even * seen(1.0 / PITCH, pw) - 0.0003 * gl, hair * 0.00005 - rim * 0.0002, flat_);
		// house paint: brushed on, a low ridge where one coat ends on another, drawn a little way over the edge
		float wrap = board * smoothstep(-pw, pw, lp.z - 0.0143 + 0.0030 + 0.0034 * n3(vec3(lp.xy * 44.0, 5.0)));
		float on = max(face, wrap);
		float brush = n3(vec3(lp.x * 520.0, lp.y * 13.0, 1.0)) * 0.6 + n3(vec3(lp.x * 210.0, lp.y * 7.0, 9.0)) * 0.4;
		vec3 coat = paints * (0.955 + 0.09 * mix(0.5, brush, seen(520.0, pw))) * (0.94 + 0.10 * fb(vec3(lp.xy * 5.0, 7.0)));
		col = mix(col, coat, on);
		rough = mix(rough, 0.44 + 0.10 * brush, on);
		spec = mix(spec, 0.45, on);
		h = mix(h, brush * 0.00011 * seen(520.0, pw) + m.b * 0.00034, on);
	}
	NORMAL = bump(normalize(NORMAL), v, h * seen(260.0, pw));
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""


static func code() -> String:
	return WOOD.replace("NOISE", load("res://scripts/fine_shaders.gd").NOISE)


# The two woods' own numbers are in coffee_props_kit.gd FX.
static func pictures(m: ShaderMaterial) -> void:
	m.set_shader_parameter("paint", load(PAINT))
	m.set_shader_parameter("mask", load(MASK))
