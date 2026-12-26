# Finish, second round, batch 19 (Dec 24): color schemes and looks that fell behind the first one. The old files keep kinds,
# sizes and collision and send the drawing here:
#   bare(root, kind, look)     trees.gd's leafy kinds in late autumn (3) and winter (7): boughs, branchlets and twigs grown out to
#                              the outline the summer crown has, every leaf that is left hung on a twig of its own
# (gallows_stocks.gd's other woods and the gates' "modern" are in finish2_b19_built.gd)
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")

static var _cache := {}


# ---------------------------------------------------------------- bare trees

# How each kind grows. trunk: its old top, girth at foot and top (trees.gd _grow's: the trunk is the same one). mid, wide, up, down: the
# crown's outline (an egg: half widths, height over and under its middle), measured off the summer crown. from: where on the
# stem the first bough leaves (m). boughs: how many leave the stem. rise: how steeply they leave (1 level, 0 straight up). lead: how
# far the trunk leans off as it goes on into the crown. fork: small twigs off a twig. Then
# for the three orders after that (bough, branch, twig): gap between two (m), length as a share of its parent's, how much it wanders,
# how much it turns up (minus: hangs). pair: two at a time, opposite each other (a maple's).
const BARE := {
	"oak": {"seed": 4247, "top": Vector3(0, 2.4, 0), "girth": [0.34, 0.22], "mid": Vector3(0.15, 4.2, 0.15), "wide": Vector3(3.0, 0, 2.85), "up": 2.5, "down": 1.9,
		"from": 1.9, "boughs": 7, "rise": [0.86, 0.5], "thick": 0.6, "lead": 0.35, "gap": [0.29, 0.2], "long": [0.6, 0.55], "wander": [0.24, 0.3, 0.3], "lift": [0.05, 0.1, 0.12], "pair": false,
		"fork": 2, "bark": 0, "col": Color(0.36, 0.29, 0.23), "twig": Color(0.33, 0.26, 0.2), "twig_r": 0.0062, "roots": 5, "leaf": 0.5},
	"maple": {"seed": 881, "top": Vector3(0.05, 2.5, 0.0), "girth": [0.27, 0.19], "mid": Vector3(0.15, 4.2, -0.05), "wide": Vector3(2.15, 0, 2.6), "up": 2.35, "down": 1.75,
		"from": 1.9, "boughs": 7, "rise": [0.8, 0.4], "thick": 0.56, "lead": 0.2, "gap": [0.5, 0.36], "long": [0.52, 0.52], "wander": [0.14, 0.14, 0.12], "lift": [0.12, 0.16, 0.2], "pair": true,
		"fork": 1, "bark": 1, "col": Color(0.36, 0.31, 0.28), "twig": Color(0.36, 0.23, 0.19), "twig_r": 0.006, "roots": 5, "leaf": 0.36},
	"park_round": {"seed": 337, "top": Vector3(0.0, 2.5, 0.05), "girth": [0.14, 0.1], "mid": Vector3(0.12, 3.85, 0.0), "wide": Vector3(1.65, 0, 1.6), "up": 1.5, "down": 1.35,
		"from": 1.95, "boughs": 8, "rise": [0.78, 0.4], "thick": 0.52, "lead": 0.12, "gap": [0.25, 0.23], "long": [0.56, 0.6], "wander": [0.12, 0.16, 0.18], "lift": [0.1, 0.12, 0.12], "pair": false,
		"fork": 2, "bark": 2, "col": Color(0.42, 0.36, 0.31), "twig": Color(0.36, 0.27, 0.22), "twig_r": 0.0052, "roots": 3, "leaf": 0.36},
	"park_oval": {"seed": 7703, "top": Vector3(0.05, 5.6, 0.0), "girth": [0.12, 0.04], "mid": Vector3(0.03, 4.3, 0.03), "wide": Vector3(1.15, 0, 1.12), "up": 2.65, "down": 2.1,
		"from": 1.95, "boughs": 20, "rise": [0.62, 0.42], "thick": 0.36, "lead": 0.05, "gap": [0.26, 0.22], "long": [0.46, 0.56], "wander": [0.1, 0.14, 0.16], "lift": [0.16, 0.14, 0.1], "pair": false,
		"fork": 2, "bark": 3, "col": Color(0.37, 0.31, 0.25), "twig": Color(0.33, 0.27, 0.18), "twig_r": 0.005, "roots": 3, "leaf": 0.36},
	"birch": {"seed": 5153, "top": Vector3(0.1, 6.2, -0.05), "girth": [0.17, 0.07], "mid": Vector3(0.15, 5.0, -0.05), "wide": Vector3(1.55, 0, 1.5), "up": 2.95, "down": 2.4,
		"from": 2.7, "boughs": 18, "rise": [0.68, 0.36], "thick": 0.32, "lead": 0.08, "gap": [0.27, 0.2], "long": [0.48, 0.66], "wander": [0.1, 0.14, 0.14], "lift": [0.05, -0.14, -0.34], "pair": false,
		"fork": 2, "bark": 4, "col": Color(0.86, 0.85, 0.8), "twig": Color(0.27, 0.19, 0.17), "twig_r": 0.005, "roots": 3, "leaf": 0.36},
}


# The bark: long plates with fissures between them (style 0 an oak's, deep; 1 a maple's, long and shallow; 3 fine ridges), or smooth and
# gray with small breathing marks (2). UV: plates round it, the same width up it; UV2: how many go round, its radius here (m).
# A limb thinner than a pixel is drawn a pixel wide.
const BARK := """
shader_type spatial;
render_mode diffuse_burley;
uniform int style = 0;
varying vec3 wn;
varying vec3 wp;
varying flat float girth;   // (plates round it, one number for the whole limb: a smooth one is rounded per pixel and the bark would speckle)
uint hsh(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float hi(vec2 p) { ivec2 q = ivec2(floor(p)); return float(hsh(uint(q.x + 4096) * 7919u + hsh(uint(q.y + 4096)))) / 4294967295.0; }
float vn(vec2 p, float per) {     // (repeats every `per` in x: no seam round a limb)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, per);
	float x1 = mod(i.x + 1.0, per);
	return mix(mix(hi(vec2(x0, i.y)), hi(vec2(x1, i.y)), f.x), mix(hi(vec2(x0, i.y + 1.0)), hi(vec2(x1, i.y + 1.0)), f.x), f.y);
}
""" + MossGL.LIB + """
float seen(float f, float w) { return 1.0 - smoothstep(0.22, 0.7, f * w); }
// how high the bark stands: 1 on a plate's back, 0 deep between two (w: a pixel, in plates)
float bh(vec2 uv, float per, float w) {
	if (style == 2) {
		float fold = vn(vec2(uv.x * 2.0, uv.y * 0.35), per * 2.0);
		float pock = smoothstep(0.66, 0.8, vn(vec2(uv.x * 3.0, uv.y * 11.0) + 5.0, per * 3.0)) * seen(9.0, w);
		return 0.72 + 0.18 * fold + 0.05 * vn(uv * vec2(9.0, 5.0), per * 9.0) * seen(9.0, w) - 0.3 * pock;
	}
	float slow = style == 0 ? 0.42 : (style == 1 ? 0.2 : 0.55);          // (how soon a fissure wanders off)
	float bend = style == 0 ? 1.15 : (style == 1 ? 0.6 : 0.9);
	float r = uv.x + (vn(vec2(uv.x, uv.y * slow), per) * bend + vn(vec2(uv.x * 2.0, uv.y * slow * 2.6) + 7.0, per * 2.0) * bend * 0.35);
	float d = abs(fract(r) - 0.5) * 2.0;
	float cell = floor(r);
	float id = mod(cell, per);
	float plate = smoothstep(0.02, style == 1 ? 0.42 : 0.5, d);
	float len = style == 0 ? 0.42 : (style == 1 ? 0.17 : 0.8);          // (a plate breaks across now and then)
	float b = fract(uv.y * len + hi(vec2(id, 3.0)) * 7.0 + vn(vec2(r * 3.0, uv.y * 1.6), per * 3.0) * 0.22);
	float brk = smoothstep(0.0, 0.05, b) * smoothstep(1.0, 0.95, b);
	float h = plate * mix(style == 1 ? 0.75 : 0.5, 1.0, brk) * (0.8 + 0.2 * hi(vec2(id, floor(uv.y * len + hi(vec2(id, 3.0)) * 7.0))));
	h *= 0.86 + 0.14 * vn(uv * vec2(7.0, 3.0), per * 7.0) * seen(7.0, w);
	return mix(0.72, h, seen(1.0, w));
}
void vertex() {
	float px = PROJECTION_MATRIX[3][3] > 0.5 ? 0.0 : 0.84 * max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.05) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	VERTEX += NORMAL * max(px / max(length(MODEL_MATRIX[1].xyz), 0.01) - UV2.y, 0.0);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	girth = UV2.x;
}
void fragment() {
	float per = max(girth, 1.0);
	float w = max(length(dFdx(UV)), length(dFdy(UV)));
	float h = bh(UV, per, w);
	float e = 0.025;
	float hx = bh(UV + vec2(e, 0.0), per, w);
	float hy = bh(UV + vec2(0.0, e), per, w);
	vec3 bark = COLOR.rgb;
	float deep = style == 2 ? smoothstep(0.35, 0.75, h) : smoothstep(0.0, 0.62, h);
	float limb = smoothstep(0.13, 0.03, UV2.y);       // (a young limb's bark is tighter: its cracks shallow and not so dark)
	deep = mix(deep, 1.0, limb * 0.5);
	vec3 col = mix(bark * (style == 1 ? vec3(0.5, 0.47, 0.46) : vec3(0.4, 0.37, 0.36)), bark * (0.88 + 0.3 * vn(UV * vec2(0.6, 0.23) + 40.0, per)), deep);
	col = mix(col, bark * vec3(1.32, 1.3, 1.27), smoothstep(0.78, 0.98, h) * 0.45);      // (a plate's back, weathered pale)
	col *= 0.92 + 0.16 * vn(UV * vec2(5.0, 2.0) + 11.0, per * 5.0);
	float foot = MODEL_MATRIX[3].y;
	float li = smoothstep(0.66, 0.82, vn(UV * vec2(0.9, 0.42) + 23.0, per)) * smoothstep(0.35, 0.8, h) * smoothstep(0.02, 0.07, UV2.y);
	col = mix(col, vec3(0.55, 0.58, 0.46) * (0.85 + 0.3 * vn(UV * 6.0, per * 6.0)), li * (style == 2 ? 0.35 : 0.5));
	col *= 0.72 + 0.28 * smoothstep(-0.05, 0.45, wp.y - foot);     // (damp and dirty at the foot)
	float mo = smoothstep(0.55, 0.0, wp.y - foot) * smoothstep(0.42, 0.72, vn(UV * vec2(0.8, 0.3) + 77.0, per) + 0.15 * h) * smoothstep(-0.1, 0.5, wn.y + 0.35);
	mo *= style == 0 ? 0.95 : 0.7;
	vec2 mq = moss_q(wp, wn);
	float mzh;
	vec4 mzf = moss_fuzz(mq, mo, max(fwidth(mq.x), fwidth(mq.y)), vec3(0.2, 0.26, 0.08), vec3(0.34, 0.43, 0.14), mzh);
	col = mix(col, mzf.rgb, mzf.a);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
	float steep = (style == 0 ? 4.6 : (style == 2 ? 2.4 : 3.2)) * 0.8;
	NORMAL_MAP = normalize(vec3((h - hx) * steep, (h - hy) * steep, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0 - mo * 0.6;
	AO = 0.5 + 0.5 * deep;
	AO_LIGHT_AFFECT = 0.35;
}
"""

# A twig: a strip that turns to whoever looks and is shaded as if it were round. NORMAL is the way it grows; UV: -1..1 across, metres
# along; UV2: its radius here (m), its own number 0..1; COLOR.a its radius at the foot x 20. Under a pixel wide it is drawn a
# pixel wide, and as many of its fellows leave as that would be too much: a crown is as dense from 80 m as from 8.
const TWIG := """
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley;
varying vec3 side;
varying vec3 out_;
varying flat float seed;   // (one number for the whole twig)
void vertex() {
	bool flat_ = PROJECTION_MATRIX[3][3] > 0.5;      // (the sun's shadow, or a picture without perspective)
	vec3 to = flat_ ? normalize(INV_VIEW_MATRIX[2].xyz) : normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 ax = normalize(NORMAL);
	vec3 sd = cross(ax, to);
	float l = length(sd);
	sd = l > 0.03 ? sd / l : normalize(cross(ax, vec3(0.36, 0.86, 0.35)));
	float big = length(MODEL_MATRIX[1].xyz);
	float h = UV2.x * big;
	if (flat_) {
		h = max(h, 0.009);
	} else {
		float thin = 0.86 * max(-(VIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.05) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float k = COLOR.a * 0.05 * big / thin;
		h = k >= 1.0 ? max(h, thin * 0.8) : thin * clamp((max(k, 0.16) * 1.15 - UV2.y) / 0.15, 0.0, 1.0);
	}
	VERTEX += sd * UV.x * h;
	side = sd;
	out_ = normalize(to - ax * dot(to, ax) + vec3(0.0, 0.0001, 0.0));
	NORMAL = out_;
	seed = UV2.y;
}
void fragment() {
	float x = clamp(UV.x, -1.0, 1.0);
	vec3 n = normalize(out_ * sqrt(max(1.0 - x * x, 0.02)) + side * x);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float see = 1.0 - smoothstep(0.004, 0.02, fwidth(UV.y));
	float node = smoothstep(0.42, 0.5, abs(fract(UV.y * 17.0 + seed * 9.0) - 0.5)) * see;     // (the scars a year's leaves left)
	vec3 col = COLOR.rgb * (0.82 + 0.36 * seed) * (1.0 - 0.3 * x * x) * (1.0 - 0.35 * node);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
"""


static func _shader(name: String, code: String) -> Shader:
	if not _cache.has(name):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_cache[name] = sh
	return _cache[name]


static func bark_mat(style: int) -> Material:
	if style == 4:
		return load("res://scripts/trees.gd")._birch_bark()   # (a birch keeps the bark its other seasons have)
	var key := "bark_%d" % style
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("bark_sh", BARK)
		m.set_shader_parameter("style", style)
		_cache[key] = m
	return _cache[key]


static func twig_mat() -> ShaderMaterial:
	if not _cache.has("twig"):
		var m := ShaderMaterial.new()
		m.shader = _shader("twig_sh", TWIG)
		_cache["twig"] = m
	return _cache["twig"]


# The leaves of trees.gd with the light let through: theirs are black on the side turned from the sun, which a full crown hides.
static func leaf_mat(card: String) -> ShaderMaterial:
	var key := "leaf_" + card
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("leaf_sh", CP.LEAF_SHADER.replace("if (!FRONT_FACING) { NORMAL = -NORMAL; }", "")
				.replace("t.a < 0.5", "t.a < clamp(0.5 - 0.16 * log2(max(length(fwidth(UV)) * 24.0, 1.0)), 0.12, 0.5)").replace("BACKLIGHT = vec3(0.05, 0.075, 0.013);",
				"BACKLIGHT = ALBEDO * 0.8; NORMAL = normalize(NORMAL + 0.7 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);"))
		m.set_shader_parameter("tex", (CP._leaf_mat(card) as ShaderMaterial).get_shader_parameter("tex"))
		m.set_shader_parameter("sway", 1.0)
		_cache[key] = m
	return _cache[key]


# (fx_warmup.gd: drawn once behind the menu, or the first one placed stops the game)
static func materials() -> Array:
	return [bark_mat(0), twig_mat(), leaf_mat("spray")]


# The tree's wood, and in late autumn (look 3) the leaves it has kept: what you can land on up there is those bunches, not the air between them.
static func bare(root: Node3D, kind: String, look: int, leaves: Array, card: String) -> void:
	if not _cache.has("bare_" + kind):
		var gr := Grower.new()
		gr.grow(BARE[kind])
		_cache["bare_" + kind] = [gr.bark.mesh(), gr.twigs.mesh(), gr.ends]
	var got: Array = _cache["bare_" + kind]
	var bark := MeshInstance3D.new()
	bark.name = "Bark"
	bark.mesh = got[0]
	bark.material_override = bark_mat(BARE[kind]["bark"])
	root.add_child(bark)
	var twigs := MeshInstance3D.new()
	twigs.name = "Twigs"
	twigs.mesh = got[1]
	twigs.material_override = twig_mat()
	root.add_child(twigs)
	if look != 3:
		return
	var key := "kept_" + kind
	if not _cache.has(key):
		_cache[key] = _kept(kind, got[2], leaves, card)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Leaves"
	mmi.multimesh = _cache[key][0]
	mmi.material_override = leaf_mat(card)
	mmi.set_meta("crown", _cache[key][1])
	mmi.set_meta("crown_gap", 0.0)
	root.add_child(mmi)


# The last leaves: bunches of them here and there in the crown, whole boughs bare between them. Each card's stalk starts on a twig.
static func _kept(kind: String, ends: Array, cols: Array, card: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("kept" + kind)
	var maple := card == "maple"
	var xfs := []
	var tints := []
	for e: Array in ends:
		var foot: Vector3 = e[0]
		var tip: Vector3 = e[1]
		var cell := (tip / 0.85).floor()
		var luck: float = CP._h(cell.x * 7.13 + cell.y * 3.71 + cell.z * 11.9 + 0.37)
		if rng.randf() > (0.62 if luck > 0.55 else 0.06) or tip.y < float(BARE[kind]["from"]) + 0.35:
			continue
		var d := (tip - foot).normalized()
		for j in (2 if maple else 1):
			var at := tip.lerp(foot, 0.04 + 0.4 * j * rng.randf())
			var y := (d * 0.6 + Vector3.DOWN * rng.randf_range(0.25, 0.95) + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (0.75 if maple else 0.4)).normalized()
			var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized().rotated(y, rng.randf() * TAU)
			xfs.append(Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.12)), at))
			tints.append((cols[rng.randi() % cols.size()] as Color).darkened(rng.randf_range(0.0, 0.22)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = CP._card(float(BARE[kind]["leaf"]), 1.0)
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, tints[i])
	return [mm, _bunches(xfs, float(BARE[kind]["leaf"]))]


# Where those leaves hang, as round clumps ([middle, reach]) for ClassicProps.crown_collider.
static func _bunches(xfs: Array, leaf: float) -> Array:
	var cells := {}
	for xf: Transform3D in xfs:
		var at := xf.origin + xf.basis.y * leaf * 0.5
		var cell := (at / 0.7).floor()
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(at)
	var out := []
	for cell in cells:
		var all: Array = cells[cell]
		if all.size() < 3:      # (a leaf or two hold nobody)
			continue
		var mid := Vector3.ZERO
		for at: Vector3 in all:
			mid += at / all.size()
		var far := 0.0
		for at: Vector3 in all:
			far = maxf(far, at.distance_to(mid))
		out.append([mid, clampf(far + leaf * 0.35, 0.3, 0.7)])
	return out


# What the wood is collected in: tubes of bark, or strips that turn (twigs).
class Wood:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var strips := false

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		if not strips:
			arr[Mesh.ARRAY_TANGENT] = t
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	# `lobes`: [angle, how far it stands out (share of the radius)] of the roots a trunk's foot swells into
	func tube(pts: Array, rad: Array, sides: int, col: Color, wide := 0.085, lobes := []) -> void:
		var rings := pts.size()
		var plates := maxf(3.0, roundf(TAU * float(rad[0]) / wide))
		var unit: float = TAU * float(rad[0]) / plates
		var first := v.size()
		var s := Vector3.RIGHT
		var along := 0.0
		var pos := PackedVector3Array()
		var mids := []
		for i in rings:
			var d: Vector3 = ((pts[mini(i + 1, rings - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			s = s - d * s.dot(d)
			if s.length() < 0.05:
				s = d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.UP)
			s = s.normalized()
			var u := d.cross(s)
			var low := exp(-maxf((pts[i] as Vector3).y, 0.0) / 0.3) if not lobes.is_empty() else 0.0
			for j in sides + 1:
				var a := TAU * (j % sides) / sides
				var dd := s * cos(a) + u * sin(a)
				var wob := 1.0 + 0.035 * sin(a * 3.0 + i * 0.9 + along) + 0.02 * sin(a * 5.0 - i * 0.6)
				if low > 0.02:
					var az := atan2(dd.z, dd.x)
					for lb: Array in lobes:
						var off := absf(wrapf(az - float(lb[0]), -PI, PI))
						wob += float(lb[1]) * low * exp(-off * off * 9.0)
				pos.append((pts[i] as Vector3) + dd * float(rad[i]) * wob)
			mids.append(pts[i])
		for i in rings:
			if i > 0:
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			for j in sides + 1:
				var at := i * (sides + 1)
				var round_ := pos[at + (j + 1) % sides] - pos[at + (j + sides - 1) % sides]
				var up := pos[mini(i + 1, rings - 1) * (sides + 1) + j] - pos[maxi(i - 1, 0) * (sides + 1) + j]
				var nn := round_.cross(up).normalized()
				var tg := round_.normalized()
				v.append(pos[at + j])
				n.append(nn)
				t.append_array([tg.x, tg.y, tg.z, 1.0])
				uv.append(Vector2(float(j) / sides * plates, along / unit))
				uv2.append(Vector2(plates, float(rad[i])))
				c.append(col)
		for i in rings - 1:
			for j in sides:
				var a := first + i * (sides + 1) + j
				var b := a + sides + 1
				ix.append_array([a, b, a + 1, a + 1, b, b + 1])
		# a blunt tip on its end (test_faces: where a thin twig carries on, one looked into the hollow round it)
		var ring := first + (rings - 1) * (sides + 1)
		var on: Vector3 = ((pts[rings - 1] as Vector3) - (pts[rings - 2] as Vector3)).normalized()
		for j in sides:
			var tip := v.size()
			v.append((pts[rings - 1] as Vector3) + on * float(rad[rings - 1]) * 0.7)
			n.append(on)
			t.append_array(t.slice((ring + j) * 4, (ring + j) * 4 + 4))
			uv.append(uv[ring + j] + Vector2(0.5, float(rad[rings - 1]) / unit))
			uv2.append(uv2[ring + j])
			c.append(col)
			ix.append_array([ring + j, tip, ring + j + 1])

	# `on`: another twig carries on from its end, so it keeps its width to the last (a point there left a gap one saw the sky through)
	func strip(pts: Array, rad: Array, col: Color, seed: float, on := false) -> void:
		var first := v.size()
		var along := 0.0
		var m := pts.size()
		var cc := Color(col.r, col.g, col.b, clampf(float(rad[0]) * 20.0, 0.0, 1.0))
		for i in m:
			if i > 0:
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			var d: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var point := i == m - 1 and not on
			for k in (1 if point else 2):
				v.append(pts[i])
				n.append(d)
				uv.append(Vector2(0.0 if point else k * 2.0 - 1.0, along))
				uv2.append(Vector2(float(rad[i]), seed))
				c.append(cc)
		for i in (m - 1 if on else m - 2):
			var a := first + i * 2
			ix.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		if on:
			return
		var e := first + (m - 2) * 2
		ix.append_array([e, e + 2, e + 1])


class Grower:
	var bark := Wood.new()
	var twigs := Wood.new()
	var ends := []        # every twig: [foot, tip]
	var rng := RandomNumberGenerator.new()
	var S := {}
	var spin := 0.0

	# Inside the crown's outline? (an egg with soft lobes)
	func inside(p: Vector3) -> bool:
		var q: Vector3 = p - (S["mid"] as Vector3)
		var wd: Vector3 = S["wide"]
		var h: float = S["up"] if q.y > 0.0 else S["down"]
		var a := atan2(q.z, q.x)
		var e := q.x * q.x / (wd.x * wd.x) + q.z * q.z / (wd.z * wd.z) + q.y * q.y / (h * h)
		return e < 1.0 + 0.13 * sin(a * 3.0 + 1.1 + q.y) + 0.1 * sin(a * 5.0 + 2.3 - q.y * 1.7)

	# how far from p along d the outline is, at most `most`
	func room(p: Vector3, d: Vector3, most: float) -> float:
		var l := 0.0
		while l < most and (l < 0.3 or inside(p + d * (l + 0.12))):
			l += 0.12
		return l

	func grow(spec: Dictionary) -> void:
		S = spec
		twigs.strips = true
		rng.seed = S["seed"]
		var top: Vector3 = S["top"]
		var g: Array = S["girth"]
		var col: Color = S["col"]
		# the trunk: the line and the girth it always had
		var pts := []
		var rad := []
		for k in 13:
			var t := k / 12.0
			pts.append(top * t + Vector3(sin(t * 3.0) * 0.06, 0, cos(t * 2.0) * 0.04 - 0.04) + (Vector3.DOWN * 0.05 if k == 0 else Vector3.ZERO))
			rad.append(lerpf(g[0], g[1], t) + float(g[0]) * 0.32 * pow(1.0 - t, 6.0))
		var lobes := []
		var count: int = S["roots"]
		for k in count:
			lobes.append([TAU * k / count + 0.3 + rng.randf_range(-0.2, 0.2), rng.randf_range(0.3, 0.5)])
		for lb: Array in lobes:     # the roots: out of the swellings of its foot and down into the ground
			var o := Vector3(cos(lb[0]), 0, sin(lb[0]))
			var sidew := o.cross(Vector3.UP) * rng.randf_range(-0.45, 0.45)
			var r0: float = g[0]
			var l := r0 * rng.randf_range(1.9, 2.6)
			bark.tube([o * r0 * 0.55 + Vector3.UP * r0 * 0.85, o * r0 * 1.15 + Vector3.UP * r0 * 0.3, (o * 0.62 + sidew * 0.4).normalized() * l * 0.62 + Vector3.UP * r0 * 0.05, (o + sidew).normalized() * l + Vector3.DOWN * r0 * 0.18],
					[r0 * 0.44, r0 * 0.4, r0 * 0.29, r0 * 0.15], 7, col.darkened(0.06))
		# the boughs that leave it, from `from` up to its top; the last one is the trunk itself going on
		var many: int = S["boughs"]
		var rise: Array = S["rise"]
		spin = rng.randf() * TAU
		for k in many:
			var f := (k + rng.randf_range(0.3, 0.7)) / many
			var y := lerpf(S["from"], top.y - 0.05, f)
			var i := 1
			while i < pts.size() - 2 and (pts[i] as Vector3).y < y:
				i += 1
			var a0: Vector3 = pts[i - 1]
			var b0: Vector3 = pts[i]
			var u := clampf((y - a0.y) / maxf(b0.y - a0.y, 0.01), 0.0, 1.0)
			var at := a0.lerp(b0, u)
			var here: float = lerpf(rad[i - 1], rad[i], u)
			spin += 2.39996 + rng.randf_range(-0.25, 0.25)
			var out := Vector3(cos(spin), 0, sin(spin))
			var lean: float = lerpf(rise[0], rise[1], f) + rng.randf_range(-0.06, 0.06)
			var dir := (out * sin(lean * PI * 0.5) + Vector3.UP * cos(lean * PI * 0.5)).normalized()
			var l := room(at, dir, 4.5) * rng.randf_range(0.92, 1.0)
			if l < 0.75:      # (too low for the crown: it would hardly clear the trunk)
				continue
			_shoot(at, dir, l, minf(here * float(S["thick"]), l * 0.055), 0)
		var up := (((pts[12] as Vector3) - (pts[10] as Vector3)).normalized() + Vector3.UP * 0.4 + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * float(S["lead"])).normalized()
		_shoot(pts[12], up, room(pts[12], up, 5.0), g[1], 0, pts, rad, lobes)

	# A piece of wood along pts: a tube while it is thick enough to be one, the thin rest a strip that starts inside the tube's end.
	func _wood(pts: Array, rad: Array, sides: int, col: Color, lobes := []) -> void:
		var cut := 0
		while cut < pts.size() and float(rad[cut]) > 0.0125:
			cut += 1
		if cut >= 2:
			var last := mini(cut + 1, pts.size())
			bark.tube(pts.slice(0, last), rad.slice(0, last), sides, col, 0.085 if S["bark"] != 3 else 0.055, lobes)
		var a := maxi(cut - 1, 0)
		if cut >= 2 and a < pts.size() - 1:
			a = mini(a + 1, pts.size() - 2)
		if pts.size() - a >= 2 and cut < pts.size():
			twigs.strip(pts.slice(a), rad.slice(a), S["twig"], 0.0, true)

	func _shoot(base: Vector3, dir: Vector3, long: float, r0: float, order: int, below := [], below_r := [], lobes := []) -> void:
		if long < 0.12:
			return
		var wander: float = (S["wander"] as Array)[order]
		var lift: float = (S["lift"] as Array)[order]
		var tw: float = S["twig_r"]
		if order == 2:      # a twig: a strip of two or three lengths
			var kink := dir.cross(Vector3(rng.randf_range(-1, 1), 1.4, rng.randf_range(-1, 1))).normalized() * wander * 0.42
			var d1 := (dir + kink + Vector3.UP * lift * 0.6).normalized()
			var d2 := (dir - kink * 1.2 + Vector3.UP * lift * 1.5).normalized()
			var d3 := (dir + kink * 0.9 + Vector3.UP * lift * 2.6).normalized()
			var pa := base + d1 * long * 0.36
			var p1 := pa + d2 * long * 0.34
			var p2 := p1 + d3 * long * 0.3
			var num := rng.randf()      # (its small ones carry higher numbers: from far off they go first, none is left hanging)
			twigs.strip([base, pa, p1, p2], [tw, tw * 0.84, tw * 0.64, tw * 0.4], S["twig"], num)
			ends.append([p1, p2])
			for k in int(S["fork"]):      # and smaller ones off it
				var e := (0.3 + 0.36 * k) + rng.randf_range(-0.08, 0.08)
				var sd := d1.cross(Vector3.UP if absf(d1.y) < 0.9 else Vector3.RIGHT).normalized().rotated(d1, rng.randf_range(-0.7, 0.7)) * (1.0 if k % 2 == 0 else -1.0)
				var q0 := base.lerp(pa, e / 0.36) if e < 0.36 else (pa.lerp(p1, (e - 0.36) / 0.34) if e < 0.7 else p1.lerp(p2, (e - 0.7) / 0.3))
				var q2 := q0 + (d1 * 0.75 + sd * 0.7 + Vector3.UP * lift * 1.6).normalized() * long * rng.randf_range(0.38, 0.62)
				twigs.strip([q0, q0.lerp(q2, 0.5) - sd * long * 0.03, q2], [tw * 0.7, tw * 0.56, tw * 0.36], S["twig"], lerpf(num, 1.0, 0.25 + 0.7 * rng.randf()))
				ends.append([q0, q2])
			return
		var steps := clampi(int(long / (0.32 if order == 0 else 0.22)) + 1, 3, 9)
		var pts := [base]
		var rad := [r0 * (1.28 if below.is_empty() else 1.0)]
		var p := base
		var d := dir
		for k in steps:
			var t := float(k + 1) / steps
			p += d * long / steps
			pts.append(p)
			rad.append(maxf(r0 * pow(1.0 - t, 0.8), tw * (1.0 if order == 0 else 0.7)))
			d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.8, 0.8), rng.randf_range(-1, 1)) * wander + Vector3.UP * lift).normalized()
			if not inside(p + d * long / steps * 1.2):      # (it turns along the outline there)
				var o := (p - (S["mid"] as Vector3)).normalized()
				d = (d - o * maxf(d.dot(o), 0.0) * 0.55).normalized()
		if below.is_empty():
			_wood(pts, rad, clampi(int(r0 * 60.0) + 3, 4, 9), (S["col"] as Color).darkened(0.04 * order))
		else:
			_wood(below + pts.slice(1), below_r + rad.slice(1), 16 if float(below_r[0]) > 0.3 else 11, S["col"], lobes)
		var tip: Vector3 = pts[steps]
		ends.append([pts[steps - 1], tip])
		var held := rng.state      # it ends in a fork of twigs, not in a point
		for s: float in ([1.0, -1.0, 0.0] if order == 0 else [0.0]):
			var sd := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized().rotated(d, rng.randf_range(-0.9, 0.9)) * s
			_shoot(tip.lerp(pts[steps - 1], 0.12 * absf(s) + 0.03), (d + sd * 0.55).normalized(), rng.randf_range(0.26, 0.42), tw, 2)
		rng.state = held
		# what grows off it: turn and turn about to either side (a maple's in pairs), shorter toward its end
		var gap: float = (S["gap"] as Array)[order]
		var share: float = (S["long"] as Array)[order]
		var pair: bool = S["pair"]
		var first := 0.26 if order == 0 else 0.16
		var many := maxi(int(long * (1.0 - first) / gap), 2)
		var roll := rng.randf_range(-0.5, 0.5)
		for k in many:
			var t := lerpf(first, 0.96, (k + rng.randf_range(0.25, 0.75)) / many)
			var x := t * steps
			var i := mini(int(x), steps - 1)
			var at: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], x - i)
			var r: float = lerpf(rad[i], rad[i + 1], x - i)
			var ax := ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
			var flat_ := ax.cross(Vector3.UP)
			flat_ = flat_.normalized() if flat_.length() > 0.15 else Vector3(cos(spin), 0, sin(spin))
			for s: float in ([1.0, -1.0] if pair else [1.0 if k % 2 == 0 else -1.0]):
				var turn := roll + (PI * 0.5 * (k % 2) * 0.8 if pair else 0.0) + rng.randf_range(-0.55, 0.55)
				var sd := (flat_ * s).rotated(ax, turn * s)
				var wide := lerpf(0.98, 0.6, t) + rng.randf_range(-0.12, 0.12)
				var cd := (ax * cos(wide) + sd * sin(wide)).normalized()
				var l := long * share * (1.12 - 0.62 * t) * rng.randf_range(0.75, 1.2)
				if order == 1:
					l = clampf(l, 0.14, 0.62)
				l = minf(l, room(at, cd, l) + 0.1)
				_shoot(at, cd, l, clampf(r * 0.62, tw * 1.3, 0.05 if order == 0 else tw * 1.6), order + 1)
