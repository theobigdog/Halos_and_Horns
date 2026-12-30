# Northern lights: a thin bright thread of light in a ring and a folded curtain of light standing up from it, green at the
# foot, teal, then violet as it fades out at the top, with fine upright rays in it, and a second, fainter curtain inside.
# The folds drift slowly round and the rays shimmer.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_aurora"
const CROWN_LABEL := "Northern lights"

const R := 0.158

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("AuroraHalo", hull, 0.074, -0.17)
	var cols := {"green": "#2bff86", "teal": "#12c4cf", "violet": "#7d38fa", "rose": "#d845f8", "core": "#eafff2"}
	C.put(h[1], "Thread", _mesh("thread"), C.mat("aurora_thread", FOLDS + THREAD, cols, "unshaded, shadows_disabled")).extra_cull_margin = 0.03
	# (blended over what is behind it, not added to it: added light disappears against a bright sky)
	C.put(h[1], "Curtain", _mesh("curtain"), C.mat("aurora", FOLDS + CURTAIN, cols,
			"unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled")).extra_cull_margin = 0.05
	C.put(h[1], "Glow", _mesh("glow"), C.glow_mat("aurora_glow", "#28e88a", "#5affb4", 0.3)).extra_cull_margin = 0.08
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"thread":
				C.torus(b, R, 0.0032, 120, 6, Color.WHITE, 0.0)
			"curtain":
				_curtain(b, 1.0, 144, [-0.1, 0.0, 0.15, 0.35, 0.62, 1.0])
				_curtain(b, 0.0, 240, [-0.09, 0.0, 0.09, 0.2, 0.34, 0.52, 0.74, 1.0])
			"glow":
				for i in 18:
					C.glow(b, C.radial(TAU * i / 18.0) * R + Vector3(0, 0.012, 0), 0.055, fposmod(i * 0.38, 1.0), 0.2)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# A curtain as a plain strip round the ring: the shader folds it. UV.x round it, UV.y up it (0 foot .. 1 top).
static func _curtain(b, part: float, segs: int, ups: Array) -> void:
	var rows := []
	var uvs := []
	for v: float in ups:
		var row := []
		var uvr := []
		for j in segs + 1:
			row.append(C.radial(TAU * j / segs) * R + Vector3(0, v * 0.1, 0))
			uvr.append(Vector2(float(j) / segs, v))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.WHITE, part)
	C.cloth(b, rows, uvs)


# ---------------- shaders ----------------

# Where the curtain hangs: angle a round the ring, v up it, which: 0 the outer one, 1 the inner. Every wave goes round a whole
# number of times, so the ends meet.
const FOLDS := """
uniform vec3 green; uniform vec3 teal; uniform vec3 violet; uniform vec3 rose; uniform vec3 core;
float tall(float a, float which) {
	float h = 0.124 + 0.02 * sin(a * 3.0 - TIME * 0.17 + which * 2.0) + 0.011 * sin(a * 5.0 + TIME * 0.23 + 1.0) + 0.007 * sin(a * 11.0 - TIME * 0.3);
	return h * (1.0 - 0.28 * which);
}
// how far along its wave the fold at angle a is
float wave(float a, float which) {
	return a * (9.0 - 2.0 * which) - TIME * 0.45 * (1.0 - 1.7 * which) + 1.1 * sin(a * 2.0 + TIME * 0.11) + which * 2.0;
}
vec3 hang(float a, float v, float which) {
	float up = clamp(v, 0.0, 1.0);
	float p = wave(a, which);
	float amp = mix(0.0016, 0.02, smoothstep(0.0, 0.6, up)) * (0.8 + 0.35 * sin(a * 2.0 - TIME * 0.13 + 2.0)) * (1.0 - 0.3 * which);
	float r = 0.158 - 0.038 * which + amp * sin(p) + 0.0018 * up * sin(a * 23.0 - TIME * 0.5) + 0.01 * up;
	float turn = a + amp * 2.3 * sin(p * 2.0 + 0.5);             // (the folds lean over, like cloth gathered on a rail)
	return vec3(cos(turn) * r, v * tall(a, which) + 0.008 * which, sin(turn) * r);
}
"""

const THREAD := """
void vertex() {
	rp = CUSTOM0.xyz;
	float a = UV.x * TAU;
	vec3 mid = vec3(cos(a), 0.0, sin(a)) * 0.158;
	VERTEX = mid + vec3(0.0, hang(a, 0.0, 0.0).y, 0.0) + (rp - mid);
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float pulse = 0.9 + 0.1 * sin(UV.x * TAU * 3.0 - TIME * 0.6);
	vec3 c = mix(green, core, smoothstep(0.25, 0.85, face));
	ALBEDO = lin(c) * 1.35 * pulse;
}
"""

const CURTAIN := """
varying float crest;
varying vec3 outward;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	float a = UV.x * TAU;
	VERTEX = hang(a, UV.y, pt);
	crest = 0.5 + 0.5 * sin(wave(a, pt) - 0.5);
	outward = MODELVIEW_NORMAL_MATRIX * vec3(cos(a), 0.0, sin(a));
	vec3 along = hang(a + 0.004, UV.y, pt) - hang(a - 0.004, UV.y, pt);
	vec3 up = hang(a, UV.y + 0.05, pt) - hang(a, UV.y - 0.05, pt);
	NORMAL = normalize(cross(along, up));
}
void fragment() {
	float a = UV.x * TAU;
	float v = UV.y;
	vec2 round_ = vec2(cos(a), sin(a));
	// the rays: broad ones and fine ones, each reaching its own height
	float broad = n3(vec3(round_ * 9.0, TIME * 0.12 + pt * 7.0));
	float ray = n3(vec3(round_ * 24.0, TIME * 0.22 + pt * 5.0));
	float fine = n3(vec3(round_ * 62.0, TIME * 0.3 + pt * 3.0));
	float far = clamp(1.6 - fwidth(UV.x) * 390.0 * 0.9, 0.0, 1.0);
	fine = mix(0.5, fine, far);
	float reach = 0.42 + 0.27 * broad + 0.31 * ray;
	float up = clamp(v, 0.0, 1.0);
	float body = pow(clamp(1.0 - pow(max(up / reach, 0.0), 1.5), 0.0, 1.0), 1.5);
	float comb = mix(1.0, 0.22 + 1.15 * ray * ray + 0.85 * fine * fine, smoothstep(-0.12, 0.22, up));
	float foot = exp(-up * 15.0) * (1.0 - 0.6 * pt);
	// thin light looks brightest where you look along it: that is what draws the folds; the hollows of them lie dimmer
	float face = abs(dot(normalize(NORMAL), VIEW));
	float deep = 0.46 / (0.26 + face);
	float fold = mix(1.0, 0.42 + 0.95 * crest, smoothstep(0.0, 0.3, up));
	float light = body * comb * deep * fold * (0.95 + 0.6 * broad) + foot * 0.5 * (0.7 + 0.6 * broad);
	light *= v < 0.0 ? pow(clamp(1.0 + v / 0.09, 0.0, 1.0), 2.5) : 1.0;
	light *= mix(1.0, 0.5, pt) * (1.0 + 0.45 * smoothstep(0.3, 0.75, up));
	// the side turned to you stays thin, so you look through it into the ring
	light *= mix(1.12, 0.5, smoothstep(-0.25, 0.45, dot(normalize(outward), VIEW)));
	float hue = up * 1.1 + 0.26 * (broad - 0.5) + 0.1 * (0.5 - crest) + 0.12 * pt;
	vec3 c = mix(green, teal, smoothstep(0.16, 0.44, hue));
	c = mix(c, violet, smoothstep(0.38, 0.72, hue));
	c = mix(c, rose, 0.75 * smoothstep(0.62, 0.95, hue));
	c = mix(c, core, 0.6 * foot * foot * foot * (1.0 - pt) * smoothstep(-0.03, 0.0, v));
	ALBEDO = lin(c) * (1.2 + 0.5 * foot + 0.3 * smoothstep(0.4, 0.8, hue));
	ALPHA = clamp(1.0 - exp(-light * 2.15), 0.0, 0.92);
}
"""
