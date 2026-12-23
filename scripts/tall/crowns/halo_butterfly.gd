# Butterflies: a thin ring of pale light with eleven glowing butterflies flying slowly round it and round each other: blue ones,
# white ones and warm white swallowtails, with dark veins and borders, pale cells and eyespots, slim furry bodies and feelers.
# Their wings beat gently, each at its own time, with short glides in between.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_butterfly"
const CROWN_LABEL := "Butterflies"

const R := 0.158
const L := 0.052               # a forewing's length, on one of size 1
const OPEN := 0.6              # how far up the wings are built (radians); the shader beats them from there
# each butterfly: [where round the ring (turns, 0.25 the front), how far outside it, how high, size, heading (0 along the ring,
# PI back along it), nose up, how far its back leans outward, kind (0 blue, 1 white, 2 warm swallowtail)]
const FLOCK := [
	[0.02, 0.022, 0.034, 1.05, 0.35, 0.3, 0.8, 0], [0.11, 0.04, -0.002, 0.86, -0.5, 0.2, 0.95, 1], [0.192, 0.014, 0.056, 1.12, 0.6, 0.45, 0.85, 2],
	[0.286, 0.036, 0.014, 1.12, 2.6, 0.3, 1.0, 0], [0.377, 0.014, 0.06, 0.84, 0.2, 0.4, 0.6, 1], [0.462, 0.038, 0.02, 0.98, -0.3, 0.25, 0.9, 0],
	[0.55, 0.016, 0.05, 1.1, 3.6, 0.35, 0.75, 2], [0.635, 0.04, 0.0, 0.92, 0.5, 0.3, 1.0, 0], [0.722, 0.016, 0.057, 0.96, -0.6, 0.5, 0.85, 1],
	[0.81, 0.038, 0.012, 1.1, 0.3, 0.3, 0.95, 2], [0.915, 0.012, 0.062, 0.94, 2.7, 0.4, 0.7, 0]]
# the wings' outlines: how far they reach (forewing lengths) from leading edge (0) to trailing edge (1), and between which angles
const FORE := [[0.0, 0.9], [0.1, 1.0], [0.24, 0.97], [0.42, 0.85], [0.62, 0.75], [0.82, 0.7], [1.0, 0.6]]
const HIND := [[0.0, 0.58], [0.15, 0.7], [0.35, 0.78], [0.55, 0.79], [0.75, 0.75], [0.9, 0.64], [1.0, 0.46]]
const FORE_ANGLES := [58.0, -10.0]
const HIND_ANGLES := [12.0, -80.0]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("ButterflyHalo", hull, 0.088, -0.17)
	h[0].set_meta("card_lift", 0.85)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	C.put(h[1], "Ring", _mesh("ring"), C.mat("butterfly_ring", RING, {"rim": "#8fb6ff", "core": "#eef4ff"}, "unshaded, shadows_disabled"))
	C.put(h[1], "Butterflies", _mesh("flock"), C.mat("butterfly", _table() + FLY + BEAT + WINGS, {"blue": "#1c62e8", "sky": "#38b4ff", "ice": "#bdeaff",
			"navy": "#0c1238", "white": "#dfe8fb", "lilac": "#a9bdf0", "slate": "#2a3160", "warm": "#fff0d2", "honey": "#ffc36a", "brown": "#4a2410"},
			"diffuse_burley, cull_disabled, alpha_to_coverage")).extra_cull_margin = 0.06
	# (each butterfly's light flies with it, warm for the warm ones)
	var glow: String = C.GLOW.replace("varying float bright;", "varying float bright;\nvarying vec3 tone;\n" + _table() + FLY) \
			.replace("vc = COLOR.rgb;", "vc = COLOR.rgb;\n\tint i = int(vc.r * 255.0 + 0.5);\n\ttone = tint;\n\tif (i < 11) { VERTEX = spot(i, TIME); tone = FLOCK_B[i].w > 1.5 ? vec3(1.0, 0.86, 0.6) : tint; }") \
			.replace("lin(tint)", "lin(tone)").replace("lin(core)", "lin(mix(tone, core, 0.5))")
	C.put(h[1], "Glow", _mesh("glow"), C.mat("butterfly_glow", glow, {"tint": "#6fa4ff", "core": "#dfeaff", "breathe": 0.12},
			"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.12
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"ring":
				C.torus(b, R, 0.0028, 96, 6, Color.WHITE, 0.0)
			"flock":
				for i in FLOCK.size():
					_butterfly(b, i)
			"glow":
				for i in FLOCK.size():
					C.glow(b, _spot(i), 0.072 * float(FLOCK[i][3]), i / 255.0, 0.34)
				for i in 36:
					C.glow(b, C.radial(TAU * i / 36.0) * R, 0.05, (100 + i * 4) / 255.0, 0.085)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- where each one is ----

static func _roll(i: int) -> float:
	return float(FLOCK[i][6]) * signf(cos(float(FLOCK[i][4])))


static func _spot(i: int) -> Vector3:
	var f: Array = FLOCK[i]
	return C.radial(TAU * float(f[0])) * (R + float(f[1])) + Vector3(0, f[2], 0)


# Its axes: right, up, forward (the shader's `pose` is the same sum).
static func _pose(i: int) -> Array:
	var f: Array = FLOCK[i]
	var o := C.radial(TAU * float(f[0]))
	var t := C.around(TAU * float(f[0]))
	var up := Vector3(0, 1, 0)
	var fw: Vector3 = t * cos(float(f[4])) + o * sin(float(f[4]))
	var s := up.cross(fw)
	fw = fw * cos(float(f[5])) + up * sin(float(f[5]))
	var u := fw.cross(s)
	var r := _roll(i)
	return [s * cos(r) - u * sin(r), u * cos(r) + s * sin(r), fw]


# The flock as the shaders read it.
static func _table() -> String:
	var a := []
	var b := []
	for i in FLOCK.size():
		var f: Array = FLOCK[i]
		a.append("vec4(%.5f, %.5f, %.5f, %.5f)" % [TAU * float(f[0]), R + float(f[1]), f[2], f[3]])
		b.append("vec4(%.5f, %.5f, %.5f, %.1f)" % [f[4], f[5], _roll(i), f[7]])
	return "\nconst vec4 FLOCK_A[11] = {" + ", ".join(a) + "};\nconst vec4 FLOCK_B[11] = {" + ", ".join(b) + "};\n"


# ---- its shape ----

static func _butterfly(b, i: int) -> void:
	var at := _spot(i)
	var ax := _pose(i)
	var k: float = FLOCK[i][3]
	var kind: int = FLOCK[i][7]
	var put := func(p: Vector3) -> Vector3: return at + ((ax[0] as Vector3) * p.x + (ax[1] as Vector3) * p.y + (ax[2] as Vector3) * p.z) * k
	for sd: float in [1.0, -1.0]:
		for hind in 2:
			var ang: Array = HIND_ANGLES if hind else FORE_ANGLES
			var rows := []
			var uvs := []
			var flat := []
			var cols: Array = [0.0, 0.13, 0.26, 0.38, 0.5, 0.6, 0.675, 0.735, 0.81, 0.9, 1.0] if hind else [0.0, 0.05, 0.12, 0.21, 0.31, 0.42, 0.54, 0.66, 0.78, 0.89, 1.0]
			for u: float in [0.04, 0.34, 0.6, 0.82, 1.0]:
				var row := []
				var uvr := []
				var fl := []
				for v: float in cols:
					var reach := K.curve(HIND if hind else FORE, v)
					if hind and kind == 2 and (v == 0.675 or v == 0.735):
						reach += 0.3                    # a swallowtail's tail
					# the leading edge is bowed, the tail curves back
					var g := deg_to_rad(lerpf(ang[0], ang[1], v) + (7.0 * sin(PI * u) * (1.0 - v) if hind == 0 else 0.0))
					var q := Vector2(cos(g), sin(g)) * u * reach
					# a little hollow along and across, like paper that was folded once
					var y := 0.05 * sin(PI * u) * (1.0 - v) - 0.03 * u * u + 0.012 * sin(v * TAU * 2.0) * u
					var x := q.x * L
					var z := q.y * L
					var yy := y * L + (0.0004 if hind == 0 else -0.0008)
					row.append(put.call(Vector3(sd * (0.0012 + x * cos(OPEN) - yy * sin(OPEN)), 0.0014 + x * sin(OPEN) + yy * cos(OPEN), z + (0.0022 if hind == 0 else -0.0012))))
					uvr.append(Vector2(v, u))
					fl.append(q)
				rows.append(row)
				uvs.append(uvr)
				flat.append(fl)
			b.group()
			b.paint(Color(i / 255.0, (kind + 4 * hind) / 255.0, 1.0 if sd > 0.0 else 0.0), 0.0)
			C.cloth(b, rows, uvs, flat)
	# the body: a long abdomen in rings, a furry thorax, a head with eyes and two clubbed feelers
	var col := Color(i / 255.0, kind / 255.0, 0.0)
	b.group()
	b.paint(col, 1.0)
	var path := []
	for j in 7:
		var t := j / 6.0
		path.append(put.call(Vector3(0, 0.0004 - 0.0036 * t * t, -0.001 - 0.0215 * t)))
	b.round_tube(path, ax[1], 6, func(t: float) -> float: return k * (0.0022 + 0.0006 * sin(PI * t)) * sqrt(maxf(1.0 - pow(t, 4.0), 0.02)))
	b.group()
	b.paint(col, 2.0)
	b.blob(put.call(Vector3(0, 0.0004, 0.0018)), 5, 7, func(e: Vector3) -> Vector3:
		return ((ax[0] as Vector3) * e.x * 0.003 + (ax[1] as Vector3) * e.z * 0.0032 + (ax[2] as Vector3) * e.y * 0.005) * k)
	b.group()
	b.paint(col, 3.0)
	b.blob(put.call(Vector3(0, 0.0002, 0.0074)), 4, 6, func(e: Vector3) -> Vector3:
		return ((ax[0] as Vector3) * e.x * 0.0025 + (ax[1] as Vector3) * e.z * 0.0021 + (ax[2] as Vector3) * e.y * 0.0021) * k)
	for sd: float in [1.0, -1.0]:
		b.group()
		b.paint(col, 4.0)
		var feeler := []
		for q: Vector3 in [Vector3(0.0008, 0.0012, 0.0088), Vector3(0.0038, 0.0034, 0.0145), Vector3(0.0072, 0.0048, 0.0205), Vector3(0.0088, 0.005, 0.0232), Vector3(0.0098, 0.0049, 0.0248)]:
			feeler.append(put.call(Vector3(q.x * sd, q.y, q.z)))
		b.round_tube(feeler, ax[1], 3, func(t: float) -> float: return k * [0.00062, 0.0005, 0.0005, 0.0011, 0.0006][roundi(t * 4.0)])


# ---------------- shaders ----------------

const RING := """
uniform vec3 rim; uniform vec3 core;
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float drift = 0.9 + 0.1 * sin(UV.x * TAU * 3.0 - TIME * 0.5);
	ALBEDO = lin(mix(rim, core, smoothstep(0.2, 0.8, face))) * 1.15 * drift;
}
"""

# How they fly, the same for the wings, the bodies and the lights: all drift round the ring together, each going round a small
# loop of its own on the way, so neighbors pass over and under each other.
const FLY := """
float own(int i) { return float(i) * 2.39996; }
float lap(int i, float t) { return FLOCK_A[i].x + t * 0.15 + 0.03 * sin(t * 0.37 + own(i)) + 0.055 * sin(t * 0.55 + own(i) + 0.9); }
vec3 spot(int i, float t) {
	float a = lap(i, t);
	float w = t * 0.55 + own(i);
	float r = FLOCK_A[i].y + 0.013 * cos(w);
	return vec3(cos(a) * r, FLOCK_A[i].z + 0.018 * sin(w) + 0.004 * sin(t * 1.1 + own(i) * 2.0), sin(a) * r);
}
// right, up and forward of one at angle a, heading, nose and roll
mat3 pose(float a, float yaw, float pitch, float roll) {
	vec3 o = vec3(cos(a), 0.0, sin(a));
	vec3 f = vec3(-o.z, 0.0, o.x) * cos(yaw) + o * sin(yaw);
	vec3 s = cross(vec3(0.0, 1.0, 0.0), f);
	f = f * cos(pitch) + vec3(0.0, sin(pitch), 0.0);
	vec3 u = cross(f, s);
	return mat3(s * cos(roll) - u * sin(roll), u * cos(roll) + s * sin(roll), f);
}
"""

const BEAT := """
varying float top;           // 1: the wing's upper face is the front of the mesh here
varying flat int who;
varying flat int kind;
varying flat int hind;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	int i = int(vc.r * 255.0 + 0.5);
	int g = int(vc.g * 255.0 + 0.5);
	who = i;
	hind = g / 4;
	kind = g - 4 * hind;
	vec4 A = FLOCK_A[i];
	vec4 B = FLOCK_B[i];
	// back to its own axes
	mat3 rest = pose(A.x, B.x, B.y, B.z);
	vec3 p = transpose(rest) * (rp - vec3(cos(A.x) * A.y, A.z, sin(A.x) * A.y));
	vec3 n = transpose(rest) * NORMAL;
	top = 1.0;
	float t = TIME;
	float ph = own(i);
	// a beat in about two seconds; now and then it holds its wings out and glides
	float glide = smoothstep(0.3, 0.8, sin(t * 0.4 + ph * 3.0));
	float beat = t * TAU * (0.47 + 0.06 * sin(ph * 5.0)) + ph;
	if (pt < 0.5) {
		float sd = vc.b > 0.5 ? 1.0 : -1.0;
		float lag = beat - 0.55 * UV.y - 0.35 * float(hind);
		float up = mix(0.42 + 0.66 * sin(lag), 0.24 + 0.07 * sin(t * 1.3 + ph), glide) - 0.6;
		vec2 hinge = vec2(sd * 0.0012, 0.0014) * A.w;
		float c = cos(up * sd);
		float s = sin(up * sd);
		mat2 m = mat2(vec2(c, s), vec2(-s, c));
		p.xy = hinge + m * (p.xy - hinge);
		n.xy = m * n.xy;
		// which face is up: the mesh's own turn, seen in the butterfly's axes
		top = dot(n.xy, vec2(-sin((up + 0.6) * sd), cos((up + 0.6) * sd))) > 0.0 ? 1.0 : 0.0;
	}
	p.y -= 0.0035 * A.w * sin(beat - 0.4) * (1.0 - glide);           // (the body sinks as the wings go up)
	mat3 now = pose(lap(i, t), B.x + 0.22 * sin(t * 0.43 + ph), B.y + 0.12 * sin(t * 0.61 + ph * 2.0), B.z + 0.16 * sin(t * 0.52 + ph * 1.7));
	VERTEX = spot(i, t) + now * p;
	NORMAL = normalize(now * n);
}
"""

const WINGS := """
uniform vec3 blue; uniform vec3 sky; uniform vec3 ice; uniform vec3 navy; uniform vec3 white; uniform vec3 lilac; uniform vec3 slate; uniform vec3 warm;
uniform vec3 honey; uniform vec3 brown;
void fragment() {
	vec3 dark = kind == 0 ? navy : (kind == 1 ? slate : brown);
	vec3 pale = kind == 0 ? ice : (kind == 1 ? white : warm);
	vec3 c;
	float light = 0.12;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
	if (pt < 0.5) {
		float u = clamp(UV.y, 0.0, 1.0);
		float v = UV.x;
		vec2 w = UV2;                                       // where on the wing, in forewing lengths
		bool back = hind > 0;
		float cells = back ? 7.0 : 8.0;
		float span = (back ? 1.6 : 1.19) * u * 0.8 / cells;       // how wide a cell between two veins is here
		float q = v * cells;
		float in_cell = abs(fract(q) - 0.5);                 // 0 its middle .. 0.5 on a vein
		float bay = 0.5 + 0.5 * cos(in_cell * TAU);
		float edge = 1.0 - (back ? 0.055 : 0.026) * bay - u;
		float px = max(fwidth(u), 0.0001);
		ALPHA = clamp(edge / px + 0.5, 0.0, 1.0);
		float far = clamp(1.6 - fwidth(q) * 2.6, 0.0, 1.0);
		float dust = n3(vec3(w * 34.0, float(who)));
		float hair = n3(vec3(v * 70.0, u * 7.0, float(who) + 3.0));

		// the ground color, from the body out
		if (kind == 0) {
			c = mix(blue, sky, smoothstep(0.1, 0.62, u) * 0.9);
		} else if (kind == 1) {
			c = mix(lilac, white, smoothstep(0.05, 0.45, u));
		} else {
			c = mix(honey, warm, smoothstep(0.08, 0.6, u));
			if (back) { c = mix(c, honey, 0.5 * smoothstep(0.45, 0.75, u)); }
		}
		c = mix(c, pale, 0.6 * smoothstep(0.42, 0.1, in_cell) * smoothstep(0.36, 0.6, u) * smoothstep(0.92, 0.7, u));
		c *= 0.88 + 0.12 * dust + 0.1 * mix(0.5, hair, far);

		// veins: a closed cell near the body, and from it one to every point of the edge
		float rim = 0.47 + 0.05 * cos((v - 0.47) * 9.0);
		float d = (0.5 - in_cell) * span + 9.0 * step(u, rim - 0.01);
		float inner = min(abs(v - 0.2), abs(v - 0.76)) * (back ? 1.6 : 1.19) * u * 0.8 + 9.0 * step(rim, u);
		float ring = abs(u - rim) * 0.8 + 9.0 * (step(v, 0.2) + step(0.76, v));
		d = min(min(d, inner), ring);
		float wpx = px * 0.8;
		float vein = smoothstep(0.0125 + wpx, 0.0045, d) * mix(0.35, 1.0, clamp(1.5 - wpx * 60.0, 0.0, 1.0));
		float ink = vein * 0.85;
		// the border, broader at the forewing's point, with a pale spot in every bay
		float broad = back ? 0.15 : 0.13 + 0.2 * smoothstep(0.34, 0.06, v);
		float border = smoothstep(broad + 0.035, broad - 0.02, edge + 0.05 * (dust - 0.5) - 0.03 * bay);
		if (!back) { border = max(border, smoothstep(0.045, 0.02, v * 1.19 * u)); }
		border = max(border, smoothstep(0.8, 0.85, length(w)) * (back ? 1.0 : 0.0));
		ink = max(ink, border);
		ink = max(ink, 0.75 * exp(-u * 11.0));
		c = mix(c, dark, ink);
		light = mix(kind == 0 ? 1.2 : (kind == 1 ? 0.85 : 0.8), 0.14, ink) * (1.15 - 0.3 * u);
		float dot_ = length(vec2((fract(q) - 0.5) * span, (edge - 0.078) * 0.8));
		float spot_ = smoothstep(0.03 + wpx, 0.022 - wpx * 0.5, dot_) * step(length(w), 1.0 - 0.18 * float(hind));
		c = mix(c, pale, spot_);
		light = mix(light, 0.75, spot_);
		// eyespots: one on the forewing, two behind
		vec2 e1 = back ? vec2(0.44, -0.155) : vec2(0.46, 0.43);
		float s1 = length(w - e1) / (back ? 0.105 : 0.075);
		float s2 = back ? length(w - vec2(0.33, -0.34)) / 0.078 : 9.0;
		if (kind == 1 && !back) { s1 = 9.0; }
		vec2 mid = s1 < s2 ? e1 : vec2(0.33, -0.34);
		float s = min(s1, s2);
		float sp = wpx * 12.0;
		vec3 iris = kind == 2 ? vec3(0.16, 0.42, 0.95) : (kind == 1 ? honey : vec3(1.0, 0.78, 0.36));
		c = mix(c, pale, smoothstep(1.0 + sp, 1.0 - sp, s));
		c = mix(c, dark * 0.7, smoothstep(0.78 + sp, 0.78 - sp, s));
		c = mix(c, iris, smoothstep(0.5 + sp, 0.5 - sp, s));
		c = mix(c, dark * 0.5, smoothstep(0.26 + sp, 0.26 - sp, s));
		c = mix(c, vec3(1.0), smoothstep(0.12 + sp, 0.12 - sp, length(w - mid - vec2(-0.012, 0.014)) / 0.1));
		light = mix(light, 0.3, smoothstep(1.05, 0.95, s));
		// the blue ones flash as they turn; the underside is duller
		bool upper = FRONT_FACING == (top > 0.5);
		float face = abs(dot(normalize(NORMAL), VIEW));
		if (kind == 0 && upper) { c = mix(c, mix(blue, sky, 0.5) * 1.15, 0.45 * (1.0 - ink) * smoothstep(0.85, 0.3, face)); }
		if (!upper) { c = mix(c, mix(dark, pale, 0.6), 0.16); light *= 0.92; }
		NORMAL = relief(VERTEX, NORMAL, (vein * 0.00025 + hair * 0.0001) * far);
		BACKLIGHT = lin(c) * 0.35 * (1.0 - ink);
	} else {
		ALPHA = 1.0;
		float n = n3(rp * 900.0);
		c = mix(dark, vec3(0.12, 0.1, 0.13), 0.4);
		if (pt < 1.5) {
			// pale rings on the abdomen
			float s = fract(UV.y * 7.0);
			c = mix(c, pale, 0.55 * smoothstep(0.3, 0.1, abs(s - 0.5)) * smoothstep(0.05, 0.2, UV.y));
		} else if (pt < 2.5) {
			c = mix(c, mix(pale, dark, 0.35), 0.75 * n);
			NORMAL = relief(VERTEX, NORMAL, n * 0.0007);
			ROUGHNESS = 0.9;
		} else if (pt < 3.5) {
			c = mix(c, vec3(0.02, 0.02, 0.03), 0.6);
			ROUGHNESS = 0.15;
			SPECULAR = 0.7;
		} else {
			c = mix(c, pale, 0.75 * smoothstep(0.62, 0.8, UV.y));
		}
		light = 0.2;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
	ALBEDO = lin(c) * (pt < 0.5 ? 0.62 : 1.0);           // (the wings shine by themselves, so sunlight on top must not bleach them)
	EMISSION = lin(c) * light;
}
"""
