# A comet flying round and round the head, its tail the ring: a lump of dark ice in a bright blue-white coma, a wide streaked
# tail of blue gas that thins to a thread just short of the comet's own nose, a fainter tail of pale gold dust drifting off
# outside it, loose wisps, and gold sparks strewn along both.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_comet"
const CROWN_LABEL := "Comet"

const R := 0.158
const HEAD := 2.0              # where round the ring the comet is at rest
const LONG := 0.925            # its tail, along the ring, from the middle of its head
const LAP := 0.5236            # how fast it flies (radians a second: 12 seconds a lap)
# the gas round the rock and streaming off it: [how far behind the rock, how thick]
const GAS := [[-0.0335, 0.0004], [-0.0325, 0.0077], [-0.029, 0.0152], [-0.0225, 0.0213], [-0.012, 0.0254], [0.004, 0.0268], [0.028, 0.026],
		[0.062, 0.0238], [0.12, 0.0208], [0.2, 0.0177], [0.31, 0.0145], [0.45, 0.0110], [0.6, 0.0079], [0.76, 0.0052], [0.925, 0.0027]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CometHalo", hull, 0.088, -0.22)
	h[0].set_meta("card_lift", 0.9)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	var p := {"deep": "#0b2bd0", "blue": "#1b6dfa", "pale": "#a4e2ff", "white": "#fafdff", "fly": LAP}
	C.put(h[1], "Rock", _mesh("rock"), C.mat("comet_rock", ROCK, {"stone": "#151b33", "ice": "#6fc4ff", "white": "#f4fbff", "fly": LAP, "at": at(0.0)}))
	# (blended over the sky behind them, not added to it: added light disappears by day. Drawn in order, the outermost first.)
	var soft := "unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled"
	_see(C.put(h[1], "Dust", _mesh("dust"), C.mat("comet_dust", DUST, {"gold": "#ffa526", "cream": "#ffe7ae", "fly": LAP}, soft)), 1)
	_see(C.put(h[1], "Veil", _mesh("veil"), C.mat("comet_veil", VEIL, p, soft)), 2)
	_see(C.put(h[1], "Gas", _mesh("gas"), C.mat("comet_gas", GASES, p, soft)), 3)
	_see(C.put(h[1], "Wisps", _mesh("wisps"), C.mat("comet_wisps", WISPS, p, soft)), 4)
	_see(C.put(h[1], "Sparks", _mesh("sparks"), C.mat("comet_sparks", SPARKS, {"gold": "#ff9d12", "white": "#fff4d0", "fly": LAP},
			"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")), 5)
	# the light round its head: the kit's soft light, carried along with the comet
	_see(C.put(h[1], "Glow", _mesh("glow"), C.mat("comet_glow", C.GLOW.replace("uniform vec3 tint;", "uniform float fly; uniform vec3 tint;")
			.replace("mat3 inv =", "vec3 none = vec3(0.0); spin(VERTEX, none, TIME * fly);\n\tmat3 inv ="),
			{"tint": "#2f86ff", "core": "#eaf7ff", "breathe": 0.1, "fly": LAP}, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")), 6)
	return h[0]


static func _see(mi: MeshInstance3D, order: int) -> void:
	mi.material_override.render_priority = order
	mi.extra_cull_margin = 0.12


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"rock":
				_rock(b)
			"gas":
				_tail(b, 84, 15, func(d: float) -> float: return K.curve(GAS, d))
			"veil":
				# a thin wider light round the gas, so its edge is never a hard line
				_tail(b, 64, 10, func(d: float) -> float: return K.curve(GAS, d) * 1.42 + (0.0022 if d > -0.032 else 0.0))
			"dust":
				_dust(b)
			"wisps":
				for i in 11:
					_wisp(b, i)
			"sparks":
				for i in 74:
					_spark(b, i)
			"glow":
				C.glow(b, at(-0.002), 0.082, 0.0, 0.85)
				C.glow(b, at(0.05), 0.06, 0.2, 0.3)
				C.glow(b, at(0.11), 0.05, 0.4, 0.2)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# The middle of the tail, d behind the rock: it sinks a little all the way round, so its end passes under the comet's nose.
static func at(d: float) -> Vector3:
	var a := HEAD - d / R
	return C.radial(a) * R + Vector3(0, 0.01 - 0.021 * clampf(d / LONG, 0.0, 1.0), 0)


# A tube of gas along the tail, r(d) thick. UV.x round it; UV2.x how far behind the rock in meters, UV2.y how thick there.
static func _tail(b, n: int, sides: int, r: Callable) -> void:
	var rings := []
	var u2 := []
	for i in n + 1:
		# (rows closest together at its nose, close round the head, wide apart behind)
		var f := float(i) / n
		var d := lerpf(-0.0335, 0.03, pow(f / 0.17, 1.8)) if f < 0.17 else lerpf(0.03, LONG, pow((f - 0.17) / 0.83, 1.1))
		var a := HEAD - d / R
		var ring := []
		var rad: float = r.call(d)
		for j in sides:
			var q := TAU * j / sides
			ring.append(at(d) + C.radial(a) * cos(q) * rad + Vector3(0, sin(q) * rad, 0))
		rings.append(ring)
		u2.append(Vector2(d, rad))
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.tube(rings, false, u2, true)


# The second tail: a flat broad breath of dust that leaves the head with the gas, then hangs back outside and above it.
static func _dust(b) -> void:
	var rings := []
	var u2 := []
	for i in 53:
		var t := i / 52.0
		var d := 0.012 + 0.56 * t
		var a := HEAD - d / R
		var out := 0.036 * pow(t, 1.25)
		var w := lerpf(0.012, 0.021, smoothstep(0.0, 0.45, t)) * (1.0 - 0.6 * smoothstep(0.55, 1.0, t))
		var ring := []
		for j in 10:
			var q := TAU * j / 10.0
			# (leaning: its outer edge higher than its inner)
			var x := cos(q) * w
			ring.append(at(d) + C.radial(a) * (out + x) + Vector3(0, 0.014 * t + x * 0.45 + sin(q) * w * 0.36, 0))
		rings.append(ring)
		u2.append(Vector2(t, 0))
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.tube(rings, false, u2, true)


# A loose wisp: a hair of light that leaves the gas somewhere behind the head and streams out beside it.
static func _wisp(b, i: int) -> void:
	var d0 := 0.03 + 0.4 * pow(K.hash1(i * 3.1 + 0.4), 1.2)
	var l := lerpf(0.2, 0.36, K.hash1(i * 5.7 + 1.0))
	var q0 := TAU * (i * 0.382 + 0.1 * K.hash1(i * 9.3))
	var rings := []
	var u2 := []
	for k in 25:
		var t := k / 24.0
		var d := d0 + l * t
		var a := HEAD - d / R
		var q := q0 + t * (1.5 if i % 2 == 0 else -1.2)
		var far := K.curve(GAS, d) * lerpf(0.9, 1.0, t) + 0.0135 * pow(t, 1.4) * lerpf(0.5, 1.0, K.hash1(i * 7.7))
		var c := at(d) + C.radial(a) * cos(q) * far + Vector3(0, sin(q) * far, 0)
		var rad := 0.0017 * pow(sin(PI * clampf(0.04 + t * 0.94, 0.0, 1.0)), 0.7)
		var ring := []
		for j in 4:
			var g := TAU * j / 4.0
			ring.append(c + C.radial(a) * cos(g) * rad + Vector3(0, sin(g) * rad, 0))
		rings.append(ring)
		u2.append(Vector2(t, K.hash1(i * 2.9)))
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.tube(rings, false, u2, true)


# The comet's heart: a lump of ice and rock, longer than it is wide, with bites out of it.
static func _rock(b) -> void:
	var c := at(0.0)
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.blob(c, 13, 18, func(d: Vector3) -> Vector3:
		var r := 1.0
		for i in 13:
			var z := 2.0 * K.hash1(i * 4.3) - 1.0
			var g := TAU * K.hash1(i * 8.9 + 2.0)
			var q := Vector3(sqrt(1.0 - z * z) * cos(g), z, sqrt(1.0 - z * z) * sin(g))
			r += (0.2 if i % 2 == 0 else -0.22) * smoothstep(0.72, 1.0, d.dot(q))
		return d * r * 0.0146 * Vector3(1.2, 0.94, 1.0))


# One gold spark, a square that faces whoever is looking. COLOR: where along the tail it starts, how big, when it twinkles;
# UV2: how far out of the tail and which way. Every third one belongs to the dust.
static func _spark(b, i: int) -> void:
	var s := fposmod(i * 0.618 + 0.05 * K.hash1(i * 1.7), 1.0)
	var big := 1.0 if i % 9 == 0 else lerpf(0.28, 0.62, K.hash1(i * 6.1))
	b.group()
	b.paint(Color(s, big, K.hash1(i * 3.3 + 0.7)), 1.0 if i % 3 == 0 else 0.0)
	var v := []
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		v.append(b.add(at(lerpf(0.03, LONG, s)), c, Vector2(K.hash1(i * 7.3), K.hash1(i * 11.9))))
	b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])


# ---------------- shaders ----------------

# Streaks: noise drawn out long along the tail (d) and wound round it (u), flowing back.
const STREAK := """
float streak(float d, float u, float many, float long_, float flow, float seed) {
	float a = u * TAU + d * 3.0;
	return n3(vec3(cos(a) * many, sin(a) * many, d * long_ - TIME * flow + seed));
}
"""

const GASES := STREAK + """
uniform vec3 deep; uniform vec3 blue; uniform vec3 pale; uniform vec3 white; uniform float fly;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * fly); }
void fragment() {
	float d = UV2.x;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float t = clamp(d / 0.925, 0.0, 1.0);
	// gas: thick to look through in the middle, nothing at its edge
	float calm = clamp(1.7 - fwidth(UV.x) * 26.0, 0.0, 1.0);
	float s1 = streak(d, UV.x, 2.6, 7.0, 0.5, 0.0);
	float s2 = mix(0.5, streak(d, UV.x, 6.5, 12.0, 1.0, 9.0), calm);
	float s = s1 * 0.55 + s2 * 0.45;
	float comb = mix(1.0, smoothstep(0.3, 0.72, s) * 1.45 + 0.12, smoothstep(0.03, 0.2, d) * 0.35 + 0.62 * smoothstep(0.02, 0.05, d));
	float body = pow(face, mix(1.5, 0.9, smoothstep(0.0, 0.5, t)));
	float dens = body * comb * mix(2.2, 1.75, smoothstep(0.02, 0.6, t));
	// round the rock it is a bubble: a bright bow in front of it and clear enough over it to see the rock
	float coma = smoothstep(0.07, 0.006, d);
	float swirl = n3(rp * 95.0 + vec3(0.0, TIME * 0.3, 0.0));
	float bow = smoothstep(0.012, -0.03, d);
	float shell = pow(1.0 - face, 1.5) * smoothstep(0.0, 0.3, face) * 1.9 + 0.05 * face + bow * (0.35 + 0.65 * face) * smoothstep(0.0, 0.3, face) + 0.8 * face * smoothstep(0.014, 0.06, d);
	dens = mix(dens, shell * (0.7 + 0.6 * swirl), coma);
	float hot = clamp(dens * 0.5 - 0.12 + 0.17 * smoothstep(0.3, 0.03, t), 0.0, 1.0);
	vec3 c = mix(deep, blue, smoothstep(0.04, 0.34, hot));
	c = mix(c, pale, smoothstep(0.3, 0.6, hot));
	c = mix(c, white, smoothstep(0.52, 0.8, hot) * mix(1.0, 0.75, smoothstep(0.1, 0.8, t)));
	ALBEDO = lin(c) * mix(1.12, 1.0, t);
	ALPHA = clamp(1.0 - exp(-dens * 1.7), 0.0, 0.96) * smoothstep(1.0, 0.93, t);
}
"""

const VEIL := STREAK + """
uniform vec3 deep; uniform vec3 blue; uniform vec3 pale; uniform vec3 white; uniform float fly;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * fly); }
void fragment() {
	float d = UV2.x;
	float t = clamp(d / 0.925, 0.0, 1.0);
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float s = streak(d, UV.x, 3.2, 6.0, 0.4, 4.0);
	ALBEDO = lin(mix(deep, blue, 0.1 + 0.6 * s));
	// (thin over the rock, so it shows)
	float over = mix(1.0, (1.0 - face) * 0.8, smoothstep(0.06, 0.02, d));
	ALPHA = over * pow(face, 1.7) * mix(1.0, 0.35 + 0.95 * s, smoothstep(0.0, 0.1, d)) * mix(0.72, 0.6, t) * smoothstep(1.0, 0.85, t);
}
"""

const DUST := """
uniform vec3 gold; uniform vec3 cream; uniform float fly;
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; spin(VERTEX, NORMAL, TIME * fly); }
void fragment() {
	float t = UV2.x;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float a = UV.x * TAU;
	// long soft streaks and a grain of dust in them, drifting back slower than the gas
	vec2 ring = vec2(cos(a), sin(a));
	float s = n3(vec3(ring * 3.4, t * 4.0 - TIME * 0.22));
	float grain = n3(vec3(ring * 13.0, t * 34.0 - TIME * 1.2));
	grain = mix(0.5, grain, clamp(1.6 - fwidth(UV.x) * 34.0, 0.0, 1.0));
	float dens = pow(face, 0.9) * (0.5 + 1.8 * s * s + 0.5 * (grain - 0.4));
	ALBEDO = lin(mix(gold, cream, clamp(0.15 + dens, 0.0, 1.0)));
	ALPHA = clamp(dens, 0.0, 1.0) * smoothstep(0.02, 0.2, t) * pow(max(1.0 - t, 0.0), 0.6) * 0.95;
}
"""

const WISPS := """
uniform vec3 deep; uniform vec3 blue; uniform vec3 pale; uniform vec3 white; uniform float fly;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float t = UV2.x;
	VERTEX.y += t * t * 0.0035 * sin(TIME * 0.7 - t * 4.0 + UV2.y * TAU);
	VERTEX.xz *= 1.0 + t * t * 0.018 * sin(TIME * 0.55 - t * 3.0 + UV2.y * 17.0);
	spin(VERTEX, NORMAL, TIME * fly);
}
void fragment() {
	float t = UV2.x;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float s = n3(vec3(t * 7.0 - TIME * 0.6, UV2.y * 40.0, 0.5));
	ALBEDO = lin(mix(blue, white, 0.15 + 0.85 * s));
	ALPHA = smoothstep(0.1, 0.6, face) * smoothstep(0.0, 0.15, t) * smoothstep(1.0, 0.35, t) * (0.45 + 0.6 * s);
}
"""

const ROCK := """
uniform vec3 stone; uniform vec3 ice; uniform vec3 white; uniform vec3 at; uniform float fly;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	// tumbling slowly where it sits, then flying with the rest
	vec3 v = VERTEX - at;
	spin(v, NORMAL, TIME * 0.35);
	VERTEX = v + at;
	spin(VERTEX, NORMAL, TIME * fly);
}
void fragment() {
	vec3 q = rp - at;
	float big = n3(q * 210.0);
	float calm = clamp(1.6 - length(fwidth(q)) * 1100.0, 0.0, 1.0);   // (fine lumps fade out before they turn to squares)
	float small = mix(0.5, n3(q * 640.0), calm);
	// ice shining out of the cracks between dark crusts
	float crack = (1.0 - smoothstep(0.0, 0.06, abs(n3(q * 105.0 + 5.0) + 0.16 * small - 0.58))) * smoothstep(0.4, 0.6, n3(q * 70.0 + 20.0));
	NORMAL = relief(VERTEX, NORMAL, (big * 0.0013 + small * 0.0004 * calm) - crack * 0.0005 * calm);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float frost = smoothstep(0.42, 0.8, big * 0.6 + small * 0.25 + 0.36 * rr.y);
	vec3 c = mix(stone * (0.7 + 0.7 * small), ice, frost * 0.75);
	c = mix(c, white, crack * 0.8);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = lin(c);
	ROUGHNESS = 0.4;
	SPECULAR = 0.6;
	EMISSION = lin(ice) * (0.02 + 0.5 * rim + 0.9 * crack) + lin(c) * 0.2;
}
"""

const SPARKS := """
uniform vec3 gold; uniform vec3 white; uniform float fly;
varying float show;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	// each is left behind by the comet: it slides back along the tail, fading in near the head and out at the end
	float s = fract(vc.r + TIME * 0.016);
	float a = 2.0 - mix(0.03, 0.9, s) / 0.158;                     // (HEAD, LONG, R)
	float out_ = (UV2.x - 0.5) * mix(0.05, 0.044, s);
	float up = (UV2.y - 0.5) * mix(0.046, 0.034, s) + 0.01 - 0.021 * s;
	if (pt > 0.5) { out_ = 0.004 + 0.03 * s + UV2.x * 0.022; up += 0.012 * s; }
	up += 0.0025 * sin(TIME * 0.8 + vc.b * 40.0);
	VERTEX = vec3(cos(a), 0.0, sin(a)) * (0.158 + out_) + vec3(0.0, up, 0.0);
	vec3 none = vec3(0.0);
	spin(VERTEX, none, TIME * fly);
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 top = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	// (a slow twinkle: about once in four or five seconds, each at its own time)
	float tw = 0.5 + 0.5 * sin(TIME * mix(1.1, 1.6, vc.b) + vc.b * 50.0);
	show = smoothstep(0.0, 0.06, s) * smoothstep(1.0, 0.86, s) * (0.5 + 0.5 * tw);
	float size = 0.0135 * vc.g * (0.72 + 0.28 * tw);
	VERTEX += (right * (UV.x - 0.5) + top * (UV.y - 0.5)) * 2.0 * size;
}
void fragment() {
	// a small four-pointed star with a soft light round it
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	vec2 q = abs(p);
	float star = pow(clamp(1.0 - pow(q.x, 0.55) - pow(q.y, 0.55), 0.0, 1.0), 0.8) * 2.4;
	float soft = pow(max(1.0 - d, 0.0), 2.4) * 0.5;
	float heart = smoothstep(0.26, 0.1, d);
	float k = clamp(star + soft + heart, 0.0, 1.0);
	ALBEDO = lin(mix(gold, white, clamp(heart * 0.9 + star * 0.35, 0.0, 1.0))) * 1.25;
	ALPHA = k * show;
}
"""
