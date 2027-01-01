# What the Cursed Djinn is made of (djinn_demon*.gd): his blue skin with the curse's cracks in it, and everything he wears
# (black leather, iron gone blue from the torch, weld beads, steel, indigo cloth, glass vials of glittering powder). Two
# shaders, and the few shapes all his pieces share. CUSTOM0 = the rest position and the part it belongs to.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")

const SKIN := "#6a98d2"

# ---- what his skin shader paints (CUSTOM0.w)
const P_SKIN := 0.0          # COLOR.r its shade, g purple (ears, knuckles), a 1 the face, 0.5 plain skin
const P_NAIL := 1.0          # UV across and along it
const P_FINGER := 2.0        # UV.x round it (0.25 its back), UV.y from the palm to its tip

# ---- what his gear shader paints
const COAT := 0.0            # UV: meters in from the front edge, height; COLOR.r shade, b 0 at the worn hem; the back faces the lining
const LEATHER := 1.0         # straps, plates: UV, UV2 meters (stitched inside the edge where COLOR.g is 1)
const IRON := 2.0            # dark iron; COLOR.g how near a weld (1 at it): the colors the torch leaves
const WELD := 3.0            # a bead: UV2.x in coins along it, UV.x round it
const STEEL := 4.0
const CLOTH := 5.0           # the trousers; COLOR.r shade
const BOOT := 6.0            # COLOR.g 1 the sole
const GLASS := 7.0           # a vial: UV2.x up it 0..1, COLOR.g which powder, b its seed
const CHAR := 8.0            # a torch-cut edge, burnt black
const LENS := 9.0            # the sunglasses' lens: COLOR.a 1 the front, lower the inside
const FRAME := 10.0


# ================================================================ shapes

# A weld bead along a path: a low round cord, its coins painted (UV2.x counts them).
static func weld(b, path: Array, r: float, caps := true, sides := 6, coin := 1.15) -> void:
	var len := 0.0
	for i in path.size() - 1:
		len += (path[i] as Vector3).distance_to(path[i + 1])
	var up := Vector3.UP
	var d: Vector3 = ((path[1] as Vector3) - (path[0] as Vector3)).normalized()
	if absf(d.y) > 0.8:
		up = Vector3(0, 0, 1)
	var fr: Array = K.frames(path, up)
	var rings := []
	var uv2s := []
	var at := 0.0
	for i in path.size():
		if i > 0:
			at += (path[i] as Vector3).distance_to(path[i - 1])
		var k := 1.0 + 0.16 * (K.noise2(at / r * 0.9, r * 900.0) - 0.5)
		if caps:
			k *= sqrt(clampf(minf(at, len - at) / (r * 1.2), 0.12, 1.0))
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r * k)
		rings.append(ring)
		uv2s.append(Vector2(at / (r * coin), 0.0))
	b.group()
	b.paint(Color(1, 1, 0), WELD)
	b.tube(rings, caps, uv2s, true)


# A rivet's or a stud's round head.
static func rivet(b, p: Vector3, n: Vector3, r: float, part := STEEL, segs := 7) -> void:
	var c: Color = b.cur_col
	var was: float = b.cur_part
	b.paint(Color(1, 0, 0), part)
	G.lathe(b, p, n, [[-r * 0.3, r], [r * 0.25, r * 0.94], [r * 0.58, r * 0.6], [r * 0.7, r * 0.05]], segs, false)
	b.paint(c, was)


# A glass vial of powder standing on `p` along `up`: a steel foot, the glass, a steel cap with a ring on it.
static func vial(b, p: Vector3, up: Vector3, h: float, r: float, kind: float, seed: float, sides := 8) -> void:
	b.paint(Color(1, 0, 0), STEEL)
	G.lathe(b, p, up, [[-0.0015, r * 0.7], [0.0, r * 1.12], [0.006, r * 1.12], [0.0068, r * 0.98]], sides, true)
	b.group()
	b.paint(Color(1, kind, seed), GLASS)
	var rings := []
	var uv2s := []
	var ax := up.normalized()
	var s := ax.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var u := s.cross(ax)
	for q: Array in [[0.0055, 0.98], [h * 0.2, 1.0], [h * 0.45, 1.0], [h * 0.72, 1.0], [h * 0.84, 0.93], [h * 0.9, 0.66]]:
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(p + ax * float(q[0]) + (s * cos(a) + u * sin(a)) * r * float(q[1]))
		rings.append(ring)
		uv2s.append(Vector2(float(q[0]) / h, 0.0))
	b.tube(rings, false, uv2s, true)
	b.paint(Color(1, 0, 0), STEEL)
	G.lathe(b, p, up, [[h * 0.87, r * 0.66], [h * 0.88, r * 0.86], [h * 0.99, r * 0.86], [h * 1.02, r * 0.7], [h * 1.03, r * 0.1]], sides, false)


# ================================================================ the curse's cracks: crooked forks in his skin, as straight pieces
# [from, to, half width at each end] in model space at rest. `at(u, v)` puts a point on the skin.
static func forks(list: Array, at: Callable, w: float) -> Array:
	var out := []
	for f: Array in list:
		var w0: float = w * float(f[0])
		var n := f.size() - 1
		for i in range(1, n):
			var a: Vector2 = f[i]
			var c: Vector2 = f[i + 1]
			out.append([at.call(a.x, a.y), at.call(c.x, c.y), w0 * lerpf(1.0, 0.25, float(i - 1) / (n - 1)), w0 * lerpf(1.0, 0.25, float(i) / (n - 1))])
	return out


static func _segs(name: String, segs: Array) -> String:
	var s := "const int N_%s = %d;\nconst vec4 %s_A[%d] = { " % [name, segs.size(), name, segs.size()]
	var a := []
	var c := []
	for q: Array in segs:
		a.append("vec4(%.4f, %.4f, %.4f, %.5f)" % [q[0].x, q[0].y, q[0].z, q[2]])
		c.append("vec4(%.4f, %.4f, %.4f, %.5f)" % [q[1].x, q[1].y, q[1].z, q[3]])
	return s + ", ".join(a) + " };\nconst vec4 %s_B[%d] = { " % [name, segs.size()] + ", ".join(c) + " };\n"


# ================================================================ his skin

# `segs`: the cracks this piece can show; `face`: the code that paints a face on it (djinn_demon_head.gd), or "".
static func skin(key: String, skin_hex: String, segs: Array, face_consts := "", face := "") -> ShaderMaterial:
	var code := SKIN_SHADER.replace("\r", "").replace("$SEGS", _segs("CR", segs)).replace("$CONSTS", face_consts).replace("$FACE", face)
	return K.material("djinn_demon_skin_" + key, "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + M.bone_code() + code,
			{"skin_col": Color(skin_hex)})


const SKIN_SHADER := """
uniform vec3 skin_col;
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }

float pw(float x, float y) { return pow(abs(x), y); }
float gs(float x, float s) { return exp(-(x / s) * (x / s)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
$SEGS
$CONSTS
// how near the curse's cracks: x how far outside the nearest one's edge (m), y how far along the whole of them
vec2 curse(vec3 p) {
	p += 0.0035 * (vec3(vn(p * 95.0), vn(p * 95.0 + 31.0), vn(p * 95.0 + 67.0)) - 0.5);
	float d = 1.0; float at = 0.0;
	for (int i = 0; i < N_CR; i++) {
		vec3 a = CR_A[i].xyz; vec3 ba = CR_B[i].xyz - a; vec3 pa = p - a;
		float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
		float e = length(pa - ba * h) - mix(CR_A[i].w, CR_B[i].w, h);
		if (e < d) { d = e; at = float(i) + h; }
	}
	return vec2(d, at);
}
void fragment() {
	float n = fbm(rp * 21.0);
	float pore = vn(rp * 330.0);
	float px = length(fwidth(VERTEX));
	float fine = 1.0 - smoothstep(0.0008, 0.003, px);
	vec3 deep = skin_col * vec3(0.52, 0.50, 0.66);
	vec3 c = skin_col * (0.9 + 0.18 * n);
	// (not one flat blue: violet where the blood is near, greener and paler on the thick of him)
	float big = fbm(rp * 6.0 + 11.0);
	c *= mix(vec3(1.12, 0.90, 0.97), vec3(0.90, 1.08, 1.02), smoothstep(0.3, 0.7, big));
	c *= 1.0 - 0.09 * (1.0 - pore) * fine;
	c = mix(c, skin_col * vec3(1.05, 0.66, 0.9), 0.55 * vc.g);
	float rough = 0.5; float spec = 0.42; float h = 0.00007 * pore * fine;
	float shade = vc.r;
	if (vc.a < 0.75) {
		// the hollows of a big man's chest and belly, and the shade over his collarbones
		float ax = abs(rp.x);
		float front = smoothstep(0.0, 0.05, rp.z) * step(ax, 0.24) * step(1.3, rp.y);
		float lo = 1.598 + 0.045 * smoothstep(0.07, 0.19, ax);
		float pec = gs(rp.y - lo + 0.004, 0.012) * smoothstep(0.0, 0.03, ax) * smoothstep(0.2, 0.14, ax);
		float mid = gs(ax, 0.0055) * smoothstep(1.40, 1.46, rp.y) * smoothstep(1.83, 1.77, rp.y);
		float ab = smoothstep(0.088, 0.066, ax) * (gs(rp.y - 1.543 + 2.4 * ax * ax, 0.008) + gs(rp.y - 1.478 + 1.9 * ax * ax, 0.008)) * smoothstep(0.004, 0.02, ax);
		float side = gs(ax - 0.084 - 0.9 * (rp.y - 1.5) * (rp.y - 1.5) * 3.0 + 0.012 * smoothstep(1.48, 1.40, rp.y), 0.011) * smoothstep(1.40, 1.46, rp.y) * smoothstep(1.585, 1.55, rp.y);
		float dark = clamp(pec * 0.75 + mid * 0.5 + ab * 0.45 + side * 0.35, 0.0, 1.0) * front;
		c = mix(c, deep * (0.9 + 0.18 * n), dark);
		c *= mix(1.0, bone_ao_m(rp), front);
		// lit on the full of each plate
		c = mix(c, c * vec3(1.16, 1.13, 1.06), front * gs(ax - 0.085, 0.04) * gs(rp.y - 1.69, 0.045) * 0.7);
	}
	float glow_off = 1.0;
	$FACE
	if (part > 1.5) {
		// a finger: three creases over each joint, one deep fold under it, dark down between the roots, paler on the joints
		float back = smoothstep(-0.1, 0.6, sin(UV.x * 6.28318));
		float j1 = UV.y - 0.43; float j2 = UV.y - 0.71;
		float bow = 0.010 * cos(UV.x * 12.56637);
		float cr = 0.0;
		for (int i = -1; i <= 1; i++) {
			float o = float(i) * 0.021 + bow * float(i);
			cr = max(cr, max(gs(j1 - o, 0.0055), 0.85 * gs(j2 - o * 0.8, 0.0048)));
		}
		float under = max(gs(j1, 0.011), gs(j2, 0.010)) * (1.0 - back);
		float line = (cr * back * 0.38 + under * 0.55) * (1.0 - smoothstep(0.0012, 0.0040, px));
		c *= 1.0 + 0.16 * back * max(gs(j1, 0.055), gs(j2, 0.045));
		c = mix(c, deep * 0.8, line);
		c *= mix(0.55, 1.0, smoothstep(0.03, 0.24, UV.y + 0.05 * back));
		h -= 0.0005 * line;
	} else if (part > 0.5) {
		// a nail: dark and hard, a paler moon at its root, the free edge worn pale, a shadow where it goes into the skin
		float ax = abs(UV.x - 0.5) * 2.0;
		c = skin_col * vec3(0.50, 0.44, 0.66);
		c = mix(c, skin_col * vec3(0.95, 0.85, 1.0), 0.6 * smoothstep(0.34, 0.26, UV.y + 0.16 * ax * ax));
		c = mix(c, vec3(0.62, 0.64, 0.76), smoothstep(0.80, 0.88, UV.y - 0.06 * ax * ax) * 0.5);
		c *= mix(1.0, 0.45, max(smoothstep(0.80, 1.0, ax), smoothstep(0.10, 0.0, UV.y)));
		rough = 0.22; spec = 0.6;
	}
	// the cracks: a charred rim, a violet heat, a thread of pale blue fire creeping along them
	vec2 cu = curse(rp);
	float w = max(px * 0.8, 0.0003);
	float burnt = smoothstep(0.0085, 0.0008, cu.x + 0.004 * (vn(rp * 210.0) - 0.5));
	float open_ = 1.0 - smoothstep(-w, w, cu.x);
	float creep = 0.62 + 0.38 * sin(cu.y * 1.7 - TIME * 1.1) * (0.6 + 0.4 * sin(TIME * 0.37 + cu.y * 0.31));
	c = mix(c, vec3(0.045, 0.035, 0.085), burnt * 0.82);
	float core = smoothstep(0.0, -0.0011, cu.x);
	vec3 fire = mix(vec3(0.52, 0.16, 0.95), vec3(0.34, 0.80, 1.0), clamp(creep * 1.25 - 0.3, 0.0, 1.0));
	fire = mix(fire, vec3(0.88, 0.97, 1.0), core * creep * 0.75);
	c = mix(c, fire, open_);
	vec3 emit = L(fire) * open_ * (0.55 + 0.65 * creep);
	emit += L(vec3(0.42, 0.16, 0.95)) * smoothstep(0.02, 0.0, max(cu.x, 0.0)) * (1.0 - open_) * 0.16 * creep;
	h += -0.0012 * burnt + 0.0006 * burnt * vn(rp * 260.0);
	rough = mix(rough, 0.8, burnt * (1.0 - open_));
	c *= mix(0.3, 1.0, clamp(shade, 0.0, 1.1));
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.7 * smoothstep(0.001, 0.005, px));
	ALBEDO = L(clamp(c, 0.0, 1.0));
	AO = clamp(shade, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = 0.3;
	RIM_TINT = 0.55;
	EMISSION = emit;
}
"""


# ================================================================ his gear

static func gear(two := false) -> ShaderMaterial:
	return K.material("djinn_demon_gear" + ("2" if two else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two else "") + G.GLSL + METAL + GEAR_SHADER)


# The colors a torch leaves in steel, by how hot it got (0 cold .. 1 at the weld), and what a metal mirrors: painted, for a
# real metallic surface only mirrors a flat sky.
const METAL := """
vec3 temper(float t) {
	vec3 c = mix(vec3(0.225, 0.235, 0.275), vec3(0.15, 0.225, 0.41), smoothstep(0.15, 0.50, t));
	c = mix(c, vec3(0.28, 0.19, 0.40), smoothstep(0.54, 0.70, t));
	c = mix(c, vec3(0.44, 0.29, 0.25), smoothstep(0.72, 0.84, t));
	c = mix(c, vec3(0.55, 0.45, 0.30), smoothstep(0.84, 0.93, t));
	return mix(c, vec3(0.34, 0.34, 0.37), smoothstep(0.95, 1.0, t));
}
// how bright what it mirrors is that way: a dark floor, a hard horizon, a pale band over it, a dim sky
float seen(vec3 d) {
	float y = d.y + 0.07 * d.x;
	float c = mix(0.30, 0.16, smoothstep(-0.9, -0.2, y));
	c = mix(c, 0.06, smoothstep(-0.2, -0.04, y));
	c = mix(c, 1.0, smoothstep(0.0, 0.12, y));
	c = mix(c, 0.42, smoothstep(0.2, 0.5, y));
	return mix(c, 0.75, smoothstep(0.6, 0.95, y));
}
vec3 mirror(mat4 inv_view, vec3 view, vec3 nrm) { return (inv_view * vec4(reflect(-view, nrm), 0.0)).xyz; }
// a weld's coins: how high the bead stands there, 0 in the line between two
float coins(float along, float round_) {
	float a = fract(along + 0.33 * cos(round_ * 6.28318));
	return smoothstep(0.0, 0.28, a) * (1.0 - 0.45 * smoothstep(0.4, 1.0, a));
}
"""

const GEAR_SHADER := """
// burns on the coat: where, and how big
const vec4 SCORCH[6] = { vec4(0.112, 1.60, -0.17, 0.050), vec4(-0.125, 1.55, -0.17, 0.062), vec4(0.10, 1.24, -0.22, 0.040),
		vec4(-0.16, 0.62, -0.26, 0.115), vec4(0.24, 0.44, -0.20, 0.10), vec4(-0.30, 0.47, 0.12, 0.075) };
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }

float edge(float d, float w) { float f = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - f, w + f, d); }

// leather: soft dark hide, pale where it is rubbed
vec3 hide(vec3 p, vec3 dark, vec3 light, float rub, out float h) {
	float m = fbm(p * 12.0);
	// (turned off the axes, or the noise's own grid shows in it)
	vec3 q = vec3(p.x * 0.62 + p.y * 0.55 + p.z * 0.56, -p.x * 0.71 + p.y * 0.70 + p.z * 0.10, -p.x * 0.34 - p.y * 0.46 + p.z * 0.82);
	float grain = vn(q * 400.0 + 5.0 * m) * 0.5 + vn(q.zxy * 230.0 + 9.0 - 6.0 * m) * 0.5;
	h = 0.00014 * grain + 0.0010 * m;
	vec3 c = mix(dark, light, clamp(0.12 + 0.5 * m + 0.25 * grain, 0.0, 1.0));
	return mix(c, light * 1.75 + 0.03, rub * (0.35 + 0.65 * grain));
}

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.6; float spec = 0.4; float metal_ = 0.0; float rim = 0.12;
	vec3 emit = vec3(0.0);
	float ao = vc.r;
	float h = 0.0;
	float px = length(fwidth(VERTEX));
	float shine = 0.0;            // how much of a mirror it is
	vec3 tint = vec3(1.0);
	float polish = 0.0;           // leather's own soft shine
	if (part < 0.5) {
		if (FRONT_FACING) {
			float low = smoothstep(0.55, 0.0, vc.b);
			float crease = smoothstep(0.75, 0.95, vc.r) * 0.25;
			c = hide(rp, vec3(0.045, 0.045, 0.06), vec3(0.135, 0.135, 0.17), low * 0.35 * vn(rp * 34.0) + crease * vn(rp * 50.0), h);
			// two rows of thread inside the front edge, the yoke's seam over his shoulder blades, one down his back
			float st = step(0.3, fract(UV.y * 75.0));
			float th = max(edge(abs(UV.x - 0.017), 0.0011), edge(abs(UV.x - 0.0225), 0.0011)) * st;
			float yoke = rp.z < -0.02 ? rp.y - 1.70 + 0.16 * abs(rp.x) : 1.0;
			float seam = edge(abs(yoke), 0.0016);
			th = max(th, edge(abs(yoke - 0.0065), 0.001) * step(0.3, fract(rp.x * 75.0)));
			float behind = step(rp.z, -0.02);
			float mid = behind * step(rp.y, 1.69);
			seam = max(seam, edge(abs(rp.x), 0.0015) * mid);
			// (the yoke is a second hide laid over the first: a step at its edge, shade under it, a second row of thread)
			th = max(th, edge(abs(yoke - 0.0125), 0.001) * step(0.3, fract(rp.x * 75.0 + 0.4)) * behind);
			h += 0.0022 * smoothstep(-0.0012, 0.0012, yoke) * behind;
			c *= 1.0 - 0.45 * smoothstep(-0.018, 0.0, yoke) * step(yoke, 0.0) * behind;
			c *= 1.0 + 0.28 * step(0.0, yoke) * behind;
			// a panel's seam from the yoke in to the waist and out again down each tail, felled and sewn
			float ps = abs(rp.x) - 0.104 + 0.030 * exp(-pow(abs(rp.y - 1.42) / 0.13, 2.0)) - 0.13 * clamp(1.3 - rp.y, 0.0, 1.0);
			seam = max(seam, edge(abs(ps), 0.0014) * mid);
			th = max(th, edge(abs(ps - 0.0068), 0.001) * step(0.3, fract(rp.y * 75.0)) * mid);
			h += 0.0009 * smoothstep(-0.001, 0.001, ps) * mid;
			c = mix(c, vec3(0.33, 0.34, 0.42), th * 0.75);
			c *= 1.0 - 0.6 * seam;
			h += th * 0.0007 - seam * 0.0015;
			// where the torch and the curse have been at it: burnt black, the edge gone to ash, the hide cockled round it
			float sc = 9.0;
			for (int i = 0; i < 6; i++) { sc = min(sc, distance(rp, SCORCH[i].xyz) / SCORCH[i].w); }
			float ragged = sc + 0.55 * (fbm(rp * 30.0 + 2.0) - 0.5) + 0.22 * (vn(rp * 120.0) - 0.5);
			float burnt = smoothstep(1.0, 0.72, ragged);
			float ash = exp(-pow(abs(ragged - 0.98) / 0.13, 2.0));
			c = mix(c, vec3(0.018, 0.015, 0.020) * (0.6 + 0.9 * vn(rp * 150.0)), burnt * 0.92);
			c = mix(c, vec3(0.27, 0.215, 0.20) * (0.55 + 0.7 * vn(rp * 90.0)), ash * 0.62);
			h += burnt * 0.0014 * vn(rp * 105.0);
			float dull = max(burnt, 0.7 * ash);
			rough = mix(0.44, 0.85, dull); polish = 1.0 - 0.85 * dull;
		} else {
			// the lining: indigo, quilted
			vec2 q = vec2(rp.x + rp.z * 0.8, rp.y) * 15.0;
			vec2 d = abs(fract(vec2(q.x + q.y, q.x - q.y) * 0.5) - 0.5);
			float line = smoothstep(0.43, 0.5, max(d.x, d.y));
			c = mix(vec3(0.10, 0.09, 0.27), vec3(0.18, 0.16, 0.42), fbm(rp * 20.0)) * (1.0 - 0.5 * line);
			h = -0.003 * line;
			ao = 0.35 + 0.5 * smoothstep(1.3, 0.5, rp.y);
			rough = 0.55;
		}
	} else if (part < 1.5) {
		vec2 e2 = min(UV, UV2 - UV);
		float e = min(e2.x, e2.y);
		float st = edge(abs(e - 0.0062), 0.0009) * step(0.32, fract((UV.x + UV.y) * 80.0)) * step(0.5, vc.g);
		float rub = smoothstep(0.004, 0.0, e) * step(0.001, UV2.x) * 0.55;
		c = hide(rp, vec3(0.062, 0.058, 0.07), vec3(0.19, 0.175, 0.19), rub, h);
		c = mix(c, vec3(0.38, 0.38, 0.46), st * 0.75);
		h += st * 0.0006;
		rough = 0.42; polish = 1.0;
	} else if (part < 2.5) {
		// iron: hammered, black in its pits, blue where the torch has been
		float m = fbm(rp * 30.0);
		float pit = smoothstep(0.35, 0.85, fbm(rp * vec3(60.0, 46.0, 60.0) + 8.0));
		float hot = clamp(vc.g + 0.26 * (m - 0.5), 0.0, 1.0);
		c = temper(hot) * (0.72 + 0.45 * m);
		c = mix(c, vec3(0.075, 0.07, 0.085), pit * 0.5);
		c = mix(c, vec3(0.24, 0.12, 0.07), smoothstep(0.6, 0.82, fbm(rp * 17.0 + 4.0)) * 0.4 * (1.0 - vc.g));
		h = 0.0005 * m;
		shine = 0.85 * (1.0 - 0.3 * pit);
		tint = mix(vec3(0.62, 0.72, 1.0), c * 2.2, 0.6);
		rough = 0.42; spec = 0.5;
	} else if (part < 3.5) {
		float k = coins(UV2.x, UV.x);
		float far = smoothstep(0.35, 1.2, fwidth(UV2.x));
		k = mix(k, 0.6, far);
		c = mix(vec3(0.12, 0.10, 0.12), vec3(0.50, 0.49, 0.53), k);
		c = mix(c, vec3(0.46, 0.33, 0.50), 0.35 * vn(rp * 60.0));
		h = 0.0017 * k;
		shine = 0.9 * k;
		tint = vec3(0.95, 0.93, 1.0);
		rough = 0.36; spec = 0.5;
	} else if (part < 4.5) {
		float m = fbm(rp * 50.0);
		c = vec3(0.50, 0.52, 0.57) * (0.7 + 0.35 * m);
		c = mix(c, temper(0.35 + 0.5 * vn(rp * 24.0)) * 1.25, 0.4);
		h = 0.0001 * vn(rp * vec3(190.0, 60.0, 190.0));
		shine = 1.0; tint = vec3(0.92, 0.96, 1.0);
		rough = 0.28; spec = 0.6;
	} else if (part < 5.5) {
		// heavy cotton, indigo, washed out along the tops of its folds
		float m = fbm(rp * 13.0);
		// worn pale at the knees; the seam down the outside of the leg, sewn twice
		float knee = smoothstep(0.085, 0.02, length(vec2((rp.y - 0.64) * 0.75, abs(abs(rp.x) - 0.145)))) * smoothstep(0.02, 0.06, rp.z);
		float tw = sin((rp.y * 1.0 + (rp.x + rp.z) * 0.8) * 1500.0);
		tw *= 1.0 - smoothstep(0.4, 1.4, length(fwidth(rp)) * 1500.0);
		c = mix(vec3(0.065, 0.067, 0.140), vec3(0.205, 0.212, 0.355), clamp(0.1 + 0.35 * m + 0.6 * (vc.r - 0.55), 0.0, 1.0));
		c *= 0.96 + 0.08 * tw;
		c = mix(c, vec3(0.20, 0.21, 0.33), knee * (0.25 + 0.4 * vn(rp * 70.0)));
		float sm = abs(vc.b - 0.25) * 0.55;
		float on = step(0.01, vc.b) * step(vc.b, 0.49);
		c *= 1.0 - 0.45 * edge(sm, 0.0012) * on;
		c = mix(c, vec3(0.36, 0.36, 0.55), edge(abs(sm - 0.0055), 0.0011) * step(0.35, fract(rp.y * 90.0)) * on * 0.7);
		h = 0.0014 * fbm(rp * 42.0) + 0.00012 * vn(rp * 300.0);
		rough = 0.95; spec = 0.12; rim = 0.06;
	} else if (part < 6.5) {
		if (vc.g > 0.5) { c = vec3(0.05, 0.05, 0.058) * (0.8 + 0.5 * vn(rp * 80.0)); rough = 0.8; }
		else {
			c = hide(rp, vec3(0.05, 0.047, 0.058), vec3(0.165, 0.15, 0.165), smoothstep(0.66, 0.85, fbm(rp * 30.0 + 3.0)) * 0.45, h);
			h += 0.0016 * fbm(rp * vec3(26.0, 40.0, 26.0));
			rough = 0.42; polish = 1.0;
		}
	} else if (part < 7.5) {
		// glass, most of it full of powder that glitters as the eye moves and turns over slowly
		float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		float top = 0.66 + 0.05 * sin(UV.x * 6.28318 + vc.b * 9.0) + 0.02 * sin(TIME * 0.6 + vc.b * 20.0);
		float full = smoothstep(top + 0.03, top - 0.03, UV2.x);
		vec3 a = vc.g < 0.34 ? vec3(0.16, 0.62, 0.95) : (vc.g < 0.67 ? vec3(0.56, 0.24, 0.95) : vec3(0.95, 0.36, 0.66));
		float drift = fbm(vec3(rp.x * 60.0, rp.y * 60.0 - TIME * 0.12, rp.z * 60.0 + vc.b * 7.0));
		c = mix(vec3(0.10, 0.11, 0.17), a * (0.4 + 0.85 * drift), full);
		ivec3 gc = ivec3(floor(vec3(rp.x * 520.0, rp.y * 520.0, rp.z * 520.0)));
		float gl = hr(gc);
		float wink = smoothstep(0.55, 1.0, sin(gl * 43.0 + TIME * (0.8 + gl) + dot(VIEW, vec3(31.0, 23.0, 0.0)) * gl));
		float spark = step(0.86, hr(gc + 7)) * wink * full * (1.0 - smoothstep(0.0009, 0.0026, px));
		c = mix(c, vec3(1.0), spark);
		emit = L(a) * full * (0.22 + 0.3 * drift) + vec3(0.75, 0.85, 1.0) * spark * 0.7;
		// its edge dark, a long window of light down one side
		c *= mix(0.45, 1.0, smoothstep(0.05, 0.55, f));
		c = mix(c, vec3(0.9, 0.95, 1.0), smoothstep(0.045, 0.025, abs(fract(UV.x) - 0.62)) * 0.5 * step(0.08, UV2.x));
		rough = 0.1; spec = 0.7; ao = 1.0;
	} else if (part < 8.5) {
		c = vec3(0.045, 0.04, 0.045) + 0.06 * vn(rp * 120.0);
		rough = 0.7;
	} else if (part < 9.5) {
		// the lens: near black, violet at its edge; a pale horizon mirrored in it and, every few seconds, a slow slide of light
		vec3 n = normalize(NORMAL);
		vec3 r = mirror(INV_VIEW_MATRIX, normalize(VIEW), n);
		float f = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
		c = mix(vec3(0.012, 0.012, 0.022), vec3(0.07, 0.05, 0.19), f);
		float sky = smoothstep(0.02, 0.55, r.y + 0.10 * r.x);
		c += vec3(0.10, 0.17, 0.42) * sky * 0.55;
		float cut = r.y + 0.05 * r.x + 0.012;
		c += vec3(0.34, 0.46, 0.80) * smoothstep(0.035, 0.0, abs(cut)) * 0.30;
		float slide = mix(-0.30, 0.30, smoothstep(0.0, 1.0, clamp(fract(TIME / 6.5) * 2.1, 0.0, 1.0)));
		float q = rp.x + (rp.y - 2.10) * 0.55 - slide;
		float bar = smoothstep(0.016, 0.006, abs(q)) + 0.7 * smoothstep(0.006, 0.002, abs(q - 0.027));
		float front = step(0.9, vc.a);
		vec3 li = vec3(0.45, 0.66, 1.0) * bar * front;
		c = mix(c * front, vec3(0.62, 0.78, 1.0), bar * front * 0.42);
		emit = L(li) * 0.35;
		rough = 0.12; spec = 0.6; rim = 0.0; ao = 1.0;
	} else {
		c = vec3(0.03, 0.03, 0.036);
		rough = 0.3; spec = 0.55; ao = 1.0;
	}
	c *= mix(0.25, 1.0, clamp(ao, 0.0, 1.1));
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.65 * smoothstep(0.0015, 0.006, px));
	vec3 nn = normalize(NORMAL);
	float r_ = seen(mirror(INV_VIEW_MATRIX, normalize(VIEW), nn));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	vec3 met = L(clamp(c * (0.35 + 1.15 * r_), 0.0, 1.0)) + L(tint) * pow(max(r_, 0.0), 3.0) * 0.16;
	lin = mix(lin, met, shine);
	if (polish > 0.0) {
		// a soft sheen where the hide faces between the eye and the sky, so the folds read on black
		vec3 v = normalize(VIEW);
		vec3 l1 = normalize((VIEW_MATRIX * vec4(0.35, 0.75, 0.55, 0.0)).xyz);
		vec3 l2 = normalize((VIEW_MATRIX * vec4(-0.8, 0.35, 0.15, 0.0)).xyz);
		float s1 = pow(max(dot(nn, normalize(v + l1)), 0.0), 18.0);
		float s2 = pow(max(dot(nn, normalize(v + l2)), 0.0), 12.0);
		lin += (L(vec3(0.44, 0.48, 0.62)) * s1 * 0.55 + L(vec3(0.34, 0.37, 0.50)) * s2 * 0.25) * clamp(ao, 0.0, 1.0) * polish;
	}
	ALBEDO = lin;
	AO = clamp(ao, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal_;
	RIM = rim;
	RIM_TINT = 0.5;
	EMISSION = emit;
}
"""
