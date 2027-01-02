# What the Cursed Djinn is made of (djinn_demon*.gd): his purple skin, bright blue over the crown of his head, and everything he
# wears (old bone with a cold blue fire in its eyes, dark bronzed iron, black and blood red rags, cracked leather, the thorny
# black bone of his horns and wings). Two shaders. CUSTOM0 = the rest position and the part it belongs to.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")

const SKIN := "#8a55c0"

# ---- what his skin shader paints (CUSTOM0.w)
const P_SKIN := 0.0          # COLOR.r its shade, g flushed (ears, knuckles), a 1 the face, 0.5 plain skin
const P_NAIL := 1.0          # UV across and along it
const P_FINGER := 2.0        # UV.x round it (0.25 its back), UV.y from the palm to its tip

# ---- what his gear shader paints
const IRON := 0.0            # COLOR.r its shade (over 1: rubbed bright)
const BONE := 1.0            # djinn_demon_shape.gd skull()
const BLACK := 2.0           # dark cloth: djinn_demon_shape.gd cloth()
const RED := 3.0             # red cloth, the same
const LEATHER := 4.0         # COLOR.r shade, g 1 a sole
const THORN := 5.0           # horns, wing bones: COLOR.r shade, g worn pale
const TOOTH := 6.0           # UV.y 0 at the gum .. 1 the tip
const GUM := 7.0
const LENS := 8.0            # the sunglasses' lens: COLOR.a 1 the front, lower the inside
const FRAME := 9.0


# `face`: the code that paints a face on it (djinn_demon_head.gd), or "".
static func skin(key: String, skin_hex: String, face_consts := "", face := "") -> ShaderMaterial:
	var code := SKIN_SHADER.replace("\r", "").replace("$CONSTS", face_consts).replace("$FACE", face)
	return K.material("djinn_demon_skin_" + key, "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + code, {"skin_col": Color(skin_hex)})


const SKIN_SHADER := """
uniform vec3 skin_col;
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }

float gs(float x, float s) { return exp(-(x / s) * (x / s)); }
$CONSTS
void fragment() {
	float n = fbm(rp * 17.0);
	float pore = vn(rp * 300.0);
	float px = length(fwidth(VERTEX));
	float fine = 1.0 - smoothstep(0.0008, 0.003, px);
	vec3 deep = skin_col * vec3(0.40, 0.30, 0.52);
	vec3 c = skin_col * vec3(1.24, 0.80, 0.76) * (0.84 + 0.26 * n);     // (drawn a little redder and deeper than the card, or the sky turns him blue)
	// (not one flat purple: redder where the blood is near, bluer on the thick of him, fine creases in it)
	float big = fbm(rp * 5.0 + 11.0);
	c *= mix(vec3(1.10, 0.90, 0.94), vec3(0.95, 1.00, 1.02), smoothstep(0.3, 0.7, big));
	float cr = vn(vec3(rp.x * 26.0, rp.y * 110.0, rp.z * 26.0) + 3.0 * n);
	c *= 1.0 - 0.10 * smoothstep(0.58, 0.8, cr) * fine;
	c *= 1.0 - 0.10 * (1.0 - pore) * fine;
	c = mix(c, skin_col * vec3(1.15, 0.60, 0.80), 0.5 * vc.g);
	float rough = 0.52; float spec = 0.34; float h = 0.00008 * pore * fine - 0.00005 * smoothstep(0.58, 0.8, cr);
	float shade = vc.r;
	vec3 emit = vec3(0.0);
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
	c = mix(deep * (0.35 + 0.3 * n), c, smoothstep(0.05, 1.0, shade));
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.7 * smoothstep(0.001, 0.005, px));
	ALBEDO = L(clamp(c, 0.0, 1.0));
	AO = clamp(shade, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = 0.16;
	RIM_TINT = 0.6;
	EMISSION = emit;
}
"""


# ================================================================ his gear

static func gear(two := false) -> ShaderMaterial:
	return K.material("djinn_demon_gear" + ("2" if two else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two else "") + G.GLSL + MIRROR + GEAR_SHADER)


# What a metal mirrors: painted, for a real metallic surface only mirrors a flat sky.
const MIRROR := """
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
"""

const GEAR_SHADER := """
varying vec3 rp;
varying float part;
varying vec4 vc;
void vertex() { rp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }
float gs(float x, float s) { return exp(-(x / s) * (x / s)); }

void fragment() {
	vec3 c = vec3(0.5);
	float rough = 0.6; float spec = 0.4; float rim = 0.12;
	vec3 emit = vec3(0.0);
	float ao = vc.r;
	float h = 0.0;
	float px = length(fwidth(VERTEX));
	float shine = 0.0;            // how much of a mirror it is
	vec3 tint = vec3(1.0);
	if (part < 0.5) {
		// iron gone brown: black in its pits, bronze where it is rubbed
		float m = fbm(rp * 34.0);
		float pit = smoothstep(0.45, 0.85, fbm(rp * 70.0 + 8.0));
		c = mix(vec3(0.15, 0.085, 0.07), vec3(0.50, 0.31, 0.22), clamp(0.15 + 0.6 * m + 0.9 * (vc.r - 0.9), 0.0, 1.0));
		c = mix(c, vec3(0.055, 0.035, 0.04), pit * 0.6);
		h = 0.0006 * m;
		shine = 0.85 * (1.0 - 0.4 * pit);
		tint = vec3(1.0, 0.72, 0.52);
		rough = 0.42; spec = 0.5;
	} else if (part < 1.5) {
		// old bone. (UV its x and y, UV2.x its z: 1 is the skull's height)
		vec3 q = vec3(UV, UV2.x);
		float seed = UV2.y;
		float ax = abs(q.x);
		float front = smoothstep(0.02, 0.12, q.z);
		float m = fbm(q * 7.0 + seed * 9.0);
		float fine = 1.0 - smoothstep(0.02, 0.07, length(fwidth(q)));
		c = mix(vec3(0.44, 0.28, 0.17), vec3(0.88, 0.70, 0.49), clamp(0.1 + 0.95 * m, 0.0, 1.0));
		c = mix(c, vec3(0.30, 0.17, 0.11), 0.6 * smoothstep(0.55, 0.85, fbm(q * 15.0 + seed * 5.0)));
		// cracks over the crown
		vec2 ck = cracks(vec2(q.x * 3.1 + seed * 7.0 + q.z, q.y * 3.1 - q.z * 2.0), int(seed * 50.0));
		c = mix(c, vec3(0.12, 0.06, 0.05), smoothstep(0.028, 0.006, ck.x) * smoothstep(0.08, 0.22, q.y) * smoothstep(0.42, 0.60, vn(q * 4.0 + seed * 23.0)) * 0.7 * fine);
		// the teeth: two rows, a dark line between them, a gap between each and the next
		float tz = front * smoothstep(0.215, 0.175, ax);
		float mid = q.y + 0.302 - 0.5 * ax * ax;
		float row = tz * smoothstep(0.088, 0.072, abs(mid));
		float tw = 0.052;
		float tg = abs(fract(ax / tw) - 0.5) * 2.0;
		vec3 tooth = mix(vec3(0.92, 0.80, 0.60), vec3(0.62, 0.42, 0.27), smoothstep(0.035, 0.085, abs(mid)));
		tooth = mix(tooth, vec3(0.10, 0.05, 0.04), smoothstep(0.70, 0.95, tg + 0.25 * abs(mid) / 0.08));
		tooth = mix(tooth, vec3(0.05, 0.025, 0.03), smoothstep(0.020, 0.008, abs(mid + 0.008 * sin(ax * 120.0))));
		c = mix(c, tooth, row);
		h = 0.0006 * m + 0.0006 * row * (1.0 - tg);
		// the nose's hole, the sockets, and what burns in them
		c = mix(c, vec3(0.05, 0.025, 0.03), front * smoothstep(1.15, 0.75, length((vec2(ax, q.y) - vec2(0.022, -0.145)) / vec2(0.042, 0.075))) * 0.93);
		vec2 e = vec2(ax, q.y) - vec2(0.150, -0.010);
		e = vec2(e.x * 0.94 + e.y * 0.34, -e.x * 0.34 + e.y * 0.94);
		float sock = front * smoothstep(1.16, 0.80, length(e / vec2(0.108, 0.085)));
		c = mix(c, vec3(0.03, 0.015, 0.035), sock);
		float el = length(e / vec2(1.0, 0.72));
		float beat = 0.86 + 0.14 * sin(TIME * 1.3 + seed * 40.0);
		float fire = front * (smoothstep(0.088, 0.030, el) * 0.75 + smoothstep(0.036, 0.018, el) * 0.6) * beat;
		vec3 blue = mix(vec3(0.02, 0.22, 1.0), vec3(0.55, 0.90, 1.0), smoothstep(0.045, 0.016, el));
		emit = blue * fire * 1.7;
		c = mix(c, blue, clamp(fire, 0.0, 1.0) * 0.6);
		ao = mix(ao, 1.0, fire);
		rough = 0.55; spec = 0.35; rim = 0.2;
	} else if (part < 3.5) {
		// torn cloth. (UV.x metres across, UV.y 0 .. 1 down it, UV2 its width, 0 when its sides are not torn, and its length)
		float long_ = UV2.y;
		float q = UV.x * 24.0 + vc.g * 31.0 + 0.9 * vn(vec3(UV.x * 30.0, UV.y * 3.0, vc.g * 20.0));
		float tri = abs(fract(q) * 2.0 - 1.0);
		float nn = hr(ivec3(int(floor(q)), int(vc.g * 97.0), 3));
		float q2 = UV.x * 90.0 + 3.0 * vn(vec3(UV.x * 60.0, UV.y * 9.0, 5.0));
		float tri2 = abs(fract(q2) * 2.0 - 1.0);
		float taper = UV2.x > 0.0 ? abs(UV.x / UV2.x * 2.0 - 1.0) : 0.0;
		float end = 1.0 - min((0.03 + 0.15 * nn) / max(long_, 0.06), 0.55) * pow(tri, 0.8) - 0.022 * tri2 / max(long_, 0.06) - 0.34 * taper * taper;
		float left = (end - UV.y) * long_;
		if (UV2.x > 0.0) {
			float s = min(UV.x, UV2.x - UV.x);
			float nib = abs(fract(UV.y * long_ * 21.0 + vn(vec3(UV.y * long_ * 30.0, vc.g * 9.0, s < 0.02 ? 1.0 : 2.0)) * 1.6) * 2.0 - 1.0);
			left = min(left, s - 0.020 * nib * smoothstep(0.0, 0.25, UV.y) * step(0.0, 1.0));
		}
		// a hole here and there, and a torn upper edge
		left = min(left, (0.85 - vn(vec3(UV.x * 17.0, UV.y * long_ * 9.0, vc.g * 30.0))) * 0.12 + 0.03 * (1.0 - smoothstep(0.2, 0.5, UV.y)));
		left = min(left, UV.y * long_ - (0.006 + 0.040 * nn) * (1.0 - tri) - 0.008 * tri2);
		if (left < 0.0) { discard; }
		float fib = vn(vec3(UV.x * 420.0, UV.y * long_ * 36.0, 1.0)) * 0.6 + vn(vec3(UV.x * 130.0 + UV.y * 9.0, UV.y * long_ * 20.0, 4.0)) * 0.4;
		float fold = vn(vec3(UV.x * 46.0 + 1.5 * vn(vec3(UV.x * 9.0, UV.y * 3.0, 2.0)), UV.y * long_ * 4.0, vc.g * 11.0));
		float k = clamp(0.1 + 0.45 * fib + 0.6 * (fold - 0.3), 0.0, 1.0);
		if (part < 2.5) { c = mix(vec3(0.055, 0.035, 0.05), vec3(0.25, 0.17, 0.195), k); }
		else { c = mix(vec3(0.17, 0.006, 0.02), vec3(0.80, 0.075, 0.115), k); }
		// frayed pale along the tear
		c *= 1.0 + 0.55 * smoothstep(0.007, 0.001, left);
		h = 0.0011 * fib + 0.005 * fold;
		if (!FRONT_FACING) { c *= 0.42; }
		rough = 0.92; spec = 0.15; rim = 0.10;
	} else if (part < 4.5) {
		float m = fbm(rp * 24.0);
		vec2 ck = cracks(vec2(rp.x + rp.z * 0.7, rp.y - rp.z * 0.5) * 34.0, 3);
		c = mix(vec3(0.085, 0.055, 0.065), vec3(0.27, 0.175, 0.17), clamp(0.1 + 0.9 * m, 0.0, 1.0));
		c *= 1.0 - 0.5 * smoothstep(0.10, 0.02, ck.x) * (1.0 - smoothstep(0.002, 0.006, px));
		if (vc.g > 0.5) { c = mix(vec3(0.12, 0.085, 0.08), vec3(0.33, 0.24, 0.21), m) * (0.75 + 0.35 * step(0.45, fract(rp.y * 62.0))); }
		h = 0.0012 * m + 0.0006 * smoothstep(0.0, 0.12, ck.x);
		rough = 0.62; spec = 0.35;
	} else if (part < 5.5) {
		// thorny black bone: grained along it, its ridges worn to a warm brown
		float m = fbm(rp * 30.0);
		float gr = vn(vec3(rp.x * 190.0, rp.y * 60.0, rp.z * 190.0));
		c = mix(vec3(0.055, 0.035, 0.05), vec3(0.235, 0.150, 0.155), clamp(0.05 + 0.6 * m + 0.3 * gr, 0.0, 1.0));
		c = mix(c, vec3(0.58, 0.37, 0.27), clamp(vc.g, 0.0, 1.0) * (0.35 + 0.5 * m));
		h = 0.0010 * m + 0.0004 * gr;
		shine = 0.30; tint = vec3(1.0, 0.75, 0.6);
		rough = 0.45; spec = 0.45; rim = 0.25;
	} else if (part < 6.5) {
		c = mix(vec3(0.60, 0.40, 0.24), vec3(0.97, 0.90, 0.74), smoothstep(0.0, 0.55, UV.y));
		c *= 0.90 + 0.14 * vn(rp * vec3(700.0, 130.0, 700.0));
		rough = 0.25; spec = 0.55;
	} else if (part < 7.5) {
		c = mix(vec3(0.30, 0.05, 0.13), vec3(0.55, 0.13, 0.24), fbm(rp * 90.0));
		rough = mix(0.95, 0.25, smoothstep(0.08, 0.35, vc.r)); spec = mix(0.05, 0.6, smoothstep(0.08, 0.35, vc.r));
	} else if (part < 8.5) {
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
	c *= mix(0.22, 1.0, clamp(ao, 0.0, 1.1));
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.65 * smoothstep(0.0015, 0.006, px));
	vec3 nn = normalize(NORMAL);
	float r_ = seen(mirror(INV_VIEW_MATRIX, normalize(VIEW), nn));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	vec3 met = L(clamp(c * (0.45 + 1.15 * r_), 0.0, 1.0)) + L(tint) * pow(max(r_, 0.0), 3.0) * 0.16;
	ALBEDO = mix(lin, met, shine);
	AO = clamp(ao, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.5;
	EMISSION = emit;
}
"""
