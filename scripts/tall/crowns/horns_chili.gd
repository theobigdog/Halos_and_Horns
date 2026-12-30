# Chili peppers: two fat red chilies growing out of his head by their own bent green stems, wrinkled at the shoulders, folded
# down their sides and shiny as lacquer, their thin ends curling in and flicking up. A green star of a cap holds each one by its
# points. The very tips are hot: a small flame-colored glow, the only thing that moves. No two chilies are alike, nor are these.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_chili"
const CROWN_LABEL := "Chili peppers"

# the middle of each chili from under its cap to its tip (his left; x is mirrored for his right, which is a little fatter)
const PATHS := {1.0: [Vector3(0.0165, 0.0325, 0.002), Vector3(0.046, 0.062, 0.005), Vector3(0.0735, 0.108, 0.006), Vector3(0.0815, 0.160, 0.002), Vector3(0.0680, 0.2085, -0.004), Vector3(0.0465, 0.2415, -0.004), Vector3(0.0390, 0.2715, 0.004)],
		-1.0: [Vector3(0.0165, 0.0325, 0.002), Vector3(0.048, 0.060, 0.006), Vector3(0.0775, 0.103, 0.009), Vector3(0.0865, 0.153, 0.004), Vector3(0.0745, 0.2000, -0.003), Vector3(0.0490, 0.2290, -0.006), Vector3(0.0285, 0.2490, 0.000)]}
const FAT := [[0.0, 0.0100], [0.018, 0.0205], [0.05, 0.0300], [0.10, 0.0357], [0.17, 0.0378], [0.28, 0.0364], [0.42, 0.0318], [0.56, 0.0253], [0.70, 0.0181], [0.82, 0.0118], [0.92, 0.0066], [0.975, 0.0036], [1.0, 0.0006]]
# the long folds: which way round each lies, how it winds on toward the tip, where it is deepest, how far it runs, how deep it is
const FOLDS := {1.0: [[0.95, 0.55, 0.17, 0.46, 0.17], [2.55, -0.3, 0.12, 0.36, 0.17], [4.40, 0.6, 0.20, 0.45, 0.16], [5.60, 0.3, 0.13, 0.30, 0.12], [1.75, -0.4, 0.52, 0.24, 0.10]],
		-1.0: [[1.25, 0.4, 0.14, 0.44, 0.17], [2.60, 0.5, 0.22, 0.36, 0.15], [4.85, 0.4, 0.12, 0.40, 0.17], [3.70, -0.3, 0.12, 0.28, 0.13], [0.75, 0.4, 0.55, 0.24, 0.10]]}
# the cap's points: which way round, how far down the chili, how wide, how much the end lifts off
const POINTS := {1.0: [[0.35, 0.185, 0.50, 0.0010], [1.38, 0.225, 0.52, 0.0052], [2.45, 0.165, 0.50, 0.0005], [3.40, 0.205, 0.50, 0.0030], [4.42, 0.175, 0.52, 0.0008], [5.42, 0.215, 0.50, 0.0040]],
		-1.0: [[0.15, 0.215, 0.52, 0.0042], [1.22, 0.170, 0.50, 0.0006], [2.18, 0.215, 0.50, 0.0050], [3.25, 0.180, 0.52, 0.0010], [4.25, 0.220, 0.50, 0.0035], [5.22, 0.165, 0.50, 0.0006]]}
const SIDES := 22

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("ChiliHorns", hull, Vector3(0.50, 0.85, 0.06), 0.013, _horn, C.mat("chili", SHADER, {"red": "#c60d09", "deep": "#5e0205",
			"hot": "#ff5a16", "streak": "#f4602a", "green": "#4e9a2b", "shade": "#1f4f14", "pale": "#b4d765", "cork": "#a58a4c"}))
	for side: float in [1.0, -1.0]:
		var horn := n.get_node("HornL" if side > 0.0 else "HornR")
		C.put(horn, "Glow", _glow(side), C.glow_mat("chili_glow", "#ff6a1c", "#ffd07a", 0.3)).extra_cull_margin = 0.04
	return n


# ---------------- the chili's own space ----------------

# The middle line of a chili with its frames: t 0..1 along it by length.
static func _line(side: float) -> Dictionary:
	var path: Array = K.spline(PATHS[side].map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)), 120)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	return {"path": path, "fr": K.frames(path, Vector3(0, 0, 1)), "acc": acc, "side": side}


# [middle, outward (away from the head), forward, along] at t.
static func _on(l: Dictionary, t: float) -> Array:
	var acc: Array = l["acc"]
	var want := clampf(t, 0.0, 1.0) * float(acc[-1])
	var i := 0
	while i < acc.size() - 2 and float(acc[i + 1]) < want:
		i += 1
	var f := clampf((want - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)
	var fr: Array = l["fr"]
	return [(l["path"][i] as Vector3).lerp(l["path"][i + 1], f), (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized() * float(l["side"]),
			(fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized(), (fr[i][2] as Vector3).lerp(fr[i + 1][2], f).normalized()]


# How thick it is at t, a turn of `a` round from the outside toward the front: fat, dented by its folds, a little lumpy.
static func _thick(side: float, t: float, a: float) -> float:
	var s := 1.0 + 0.028 * sin(a * 2.0 + t * 7.0 + side) + 0.022 * sin(a - t * 13.0 + side * 2.0)
	for f: Array in FOLDS[side]:
		s += 0.25 * _fold(f, t, a, 0.62) - _fold(f, t, a, 0.0)       # (the flesh swells beside a fold)
	return K.curve(FAT, t) * s * (1.0 if side > 0.0 else 1.05)


# How deep fold f is at (t, a), or that far beside it.
static func _fold(f: Array, t: float, a: float, beside: float) -> float:
	var d := absf(angle_difference(a, float(f[0]) + float(f[1]) * (t - float(f[2])) * 2.0)) - beside
	var way := (t - float(f[2])) / (float(f[3]) if t > float(f[2]) else 0.13)
	return float(f[4]) * 1.45 * exp(-d * d / 0.10) * exp(-way * way * 2.2)


static func _spot(l: Dictionary, t: float, a: float, lift := 0.0) -> Vector3:
	var m := _on(l, t)
	return (m[0] as Vector3) + ((m[1] as Vector3) * cos(a) + (m[2] as Vector3) * sin(a)) * (_thick(l["side"], t, a) + lift)


# Rows of points that go round (every row the same number, the last point the first again) joined into a skin. A row's points
# are [where, UV2]; the color carries which way the length runs, for the shader's relief.
static func _skin(b, rows: Array, alongs: Array, part: float, side: float) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	b.group()
	for i in rows.size():
		var w: Vector3 = (alongs[i] as Vector3) * 0.5 + Vector3.ONE * 0.5
		b.paint(Color(w.x, w.y, w.z, 1.0 if side > 0.0 else 0.0), part)
		for j in n:
			b.add(rows[i][j][0], Vector2(float(j) / (n - 1), float(i) / (rows.size() - 1)), rows[i][j][1])
	for i in rows.size() - 1:
		for j in n - 1:
			var p := base + i * n + j
			b.idx.append_array([p, p + 1, p + n, p + 1, p + n + 1, p + n] if side > 0.0 else [p, p + n, p + 1, p + 1, p + n, p + n + 1])


# ---------------- the meshes ----------------

static func _horn(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var l := _line(side)
	# the chili
	var rows := []
	var alongs := []
	for i in 45:
		var t := i / 44.0
		t = lerpf(t, t * t * (3.0 - 2.0 * t), 0.45)            # (closer together at the shoulder and the tip)
		t = 0.012 + 0.988 * t
		var row := []
		for j in SIDES + 1:
			var deep := 0.0
			for f: Array in FOLDS[side]:
				deep += _fold(f, t, TAU * (j % SIDES) / SIDES, 0.0)
			row.append([_spot(l, t, TAU * (j % SIDES) / SIDES), Vector2(t, minf(deep / 0.2, 1.0))])
		rows.append(row)
		alongs.append(_on(l, t)[3])
	_skin(b, rows, alongs, 0.0, side)
	_cap(b, l)
	_stem(b, l)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# The green star: from the stem out over the shoulders and down onto the red in points, a thin fleshy lip all round its edge.
static func _cap(b, l: Dictionary) -> void:
	var side: float = l["side"]
	# where the columns stand: on every point's rib, close beside it, and in the bays between
	var cols := []
	var pts: Array = POINTS[side]
	for k in pts.size():
		var here: Array = pts[k]
		var next: Array = pts[(k + 1) % pts.size()]
		var gap := fposmod(float(next[0]) - float(here[0]), TAU)
		for f: float in [0.0, 0.07, 0.19, 0.34, 0.5, 0.66, 0.81, 0.93]:
			var near: Array = here if f < 0.5 else next
			var d := (f if f < 0.5 else 1.0 - f) * gap
			# (how far down the edge comes here: a narrow point with hollow sides)
			var star := pow(maxf(1.0 - d / float(near[2]), 0.0), 1.55)
			cols.append([float(here[0]) + f * gap, lerpf(0.072 + 0.010 * sin(k * 2.3 + side), float(near[1]), star), star, float(near[3]), K.hash1(k * 3.1 + side)])
	var first := _on(l, 0.0)
	var rows := []
	var alongs := []
	# [how far to the edge, how thick it stands there]
	for r: Array in [[0.0, 0.0030], [0.13, 0.0031], [0.30, 0.0030], [0.50, 0.0027], [0.70, 0.0024], [0.87, 0.0021], [0.965, 0.0017], [1.0, 0.0006], [0.955, -0.0016]]:
		var row := []
		for j in cols.size() + 1:
			var c: Array = cols[j % cols.size()]
			var t := 0.004 + (float(c[1]) - 0.004) * float(r[0])
			var up := smoothstep(0.55, 1.0, float(r[0])) * float(c[2])
			var rib := 0.0011 * pow(float(c[2]), 3.0) * (1.0 - float(r[0]))
			row.append([_spot(l, t, c[0], float(r[1]) + rib + float(c[3]) * up * up), Vector2(r[0], c[2])])
		rows.append(row)
		alongs.append(first[3])
	# (its middle: up the stem in a smooth hollow)
	var neck := []
	for q: Array in [[-0.0105, 0.0098], [-0.0060, 0.0104], [-0.0028, 0.0122]]:
		var row := []
		for j in cols.size() + 1:
			var c: Array = cols[j % cols.size()]
			var a: float = c[0]
			row.append([(first[0] as Vector3) + (first[3] as Vector3) * float(q[0]) + ((first[1] as Vector3) * cos(a) + (first[2] as Vector3) * sin(a)) * (float(q[1]) + 0.0009 * float(c[2])), Vector2(-0.1, c[2])])
		neck.append(row)
	_skin(b, neck + rows, [first[3], first[3], first[3]] + alongs, 1.0, side)


# The stem: out of the head with a woody foot, bent, five-sided, and into the cap.
static func _stem(b, l: Dictionary) -> void:
	var side: float = l["side"]
	var m := _on(l, 0.0)
	var top: Vector3 = m[0]
	var into: Vector3 = m[3]
	var pts := [Vector3(-0.004 * side, -0.014, -0.002), Vector3(-0.003 * side, 0.002, -0.0015), Vector3(-0.0005 * side, 0.0145, 0.0), top - into * 0.0115, top - into * 0.001]
	var path: Array = K.spline(pts, 13)
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var rows := []
	var alongs := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var r := 0.0094 + 0.0052 * smoothstep(0.55, 0.12, t) - 0.0006 * sin(t * 9.0)
		var row := []
		for j in 16:
			var a := TAU * (j % 15) / 15.0
			var rib := 1.0 + 0.10 * cos(a * 5.0 + t * 1.6) + 0.05 * sin(a * 2.0 + t * 5.0)
			row.append([(path[i] as Vector3) + ((fr[i][0] as Vector3) * side * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r * rib, Vector2(t, 0)])
		rows.append(row)
		alongs.append(fr[i][2])
	_skin(b, rows, alongs, 2.0, side)


static func _glow(side: float) -> ArrayMesh:
	var key := "glow%d" % int(side)
	if not _cache.has(key):
		var b = C.bag()
		var m := _on(_line(side), 0.985)
		C.glow(b, m[0], 0.017, 0.2 if side > 0.0 else 0.65, 0.6)
		_cache[key] = b.commit_rigid()
	return _cache[key]


# ---------------- the shader ----------------

const SHADER := """
uniform vec3 red; uniform vec3 deep; uniform vec3 hot; uniform vec3 streak; uniform vec3 green; uniform vec3 shade; uniform vec3 pale; uniform vec3 cork;
varying mat3 to_view;
varying float hand;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	hand = COLOR.a * 2.0 - 1.0;
	to_view = mat3(MODELVIEW_MATRIX);
}
// the skin's own relief (m): puckers round the shoulder, soft creases across the inside of the bend, long faint folds
float skin(float t, float a, float calm) {
	vec2 cs = vec2(cos(a), sin(a)) + hand * 7.0;
	float neck = smoothstep(0.36, 0.09, t);
	float h = n3(vec3(cs * 2.8, t * 3.5)) * 0.0010;
	float pk = n3(vec3(cs * 1.7, t * 30.0 + 2.0 * n3(vec3(cs * 1.5, t * 7.0))));
	h -= neck * calm * pow(abs(1.0 - abs(pk * 2.0 - 1.0)), 2.0) * 0.00062;
	float inner = smoothstep(0.15, -0.75, cos(a)) * smoothstep(0.22, 0.36, t) * smoothstep(0.9, 0.7, t);
	float cr = n3(vec3(cs * 1.6, t * 21.0 + 3.0 * n3(vec3(cs * 1.3, t * 6.0))));
	h -= inner * calm * pow(abs(1.0 - abs(cr * 2.0 - 1.0)), 2.0) * 0.00045;
	return h;
}
void fragment() {
	vec3 c;
	float px = length(fwidth(rp));
	float calm = clamp(1.7 - px * 700.0, 0.0, 1.0);
	float a = UV.x * TAU;
	vec3 along = normalize(to_view * (vc * 2.0 - 1.0));
	vec3 smooth_n = NORMAL;
	vec3 round_ = normalize(cross(along, NORMAL)) * -hand;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 more = vec3(0.0);
	if (pt < 0.5) {
		float t = UV2.x;
		float h0 = skin(t, a, calm);
		float dt = 0.0022;
		float da = 0.035;
		float rad = 0.036 * (1.0 - 0.8 * t) + 0.003;
		float gt = (skin(t + dt, a, calm) - h0) / (dt * 0.29);
		float ga = (skin(t, a + da, calm) - h0) / (da * rad);
		NORMAL = normalize(NORMAL - along * gt - round_ * ga);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		vec2 cs = vec2(cos(a), sin(a)) + hand * 7.0;
		float blush = n3(vec3(cs * 1.1, t * 3.0));
		float grain = n3(vec3(cs * 9.0, t * 9.0)) * 0.6 + n3(rp * 260.0) * 0.4;
		// ripe red, darker in the folds and where the light has to come through more of it
		c = mix(deep, red, 0.42 + 0.58 * smoothstep(0.05, 0.75, face));
		c = mix(c, deep, 0.4 * smoothstep(0.55, 0.85, blush));
		c = mix(c, deep, 0.75 * smoothstep(0.2, 1.0, UV2.y));
		c *= 0.93 + 0.13 * grain;
		// a lighter streak down it, where it ripened last, and some orange left under the cap
		float at = abs(mod(a - 0.02 - t * 0.5 - 0.22 * sin(t * 9.0) + PI, TAU) - PI);
		float wide = 0.08 + 0.24 * n3(vec3(t * 7.0, hand, 1.0));
		float st = smoothstep(wide + 0.26, wide * 0.2, at + 0.16 * (grain - 0.5)) * smoothstep(0.1, 0.26, t) * smoothstep(0.86, 0.6, t);
		c = mix(c, streak, st * 0.52);
		c = mix(c, vec3(0.93, 0.42, 0.10), smoothstep(0.19, 0.08, t + 0.05 * (n3(vec3(cs * 4.0, 3.0)) - 0.5)) * 0.5);
		// tiny pale pores
		float pore = smoothstep(0.80, 0.90, n3(rp * 520.0)) * calm;
		c = mix(c, streak, pore * 0.30);
		// the tip runs hot
		float heat = smoothstep(0.885, 1.0, t);
		c = mix(c, hot, heat * 0.85);
		// painted on it: a tall bright window, softly barred, the sky over it, and a red bounce below
		float sky = smoothstep(0.30, 0.95, rr.y);
		vec3 world = normalize(rr);
		float win = smoothstep(0.46, 0.54, world.y) * smoothstep(0.90, 0.83, world.y);
		win *= smoothstep(-0.75, -0.55, world.x + world.z * 0.25) * smoothstep(0.62, 0.42, world.x + world.z * 0.25);
		c = mix(c, vec3(1.0, 0.70, 0.60), sky * 0.17);
		c = mix(c, vec3(1.0, 0.93, 0.88), win * 0.50);
		c = mix(c, hot, 0.16 * smoothstep(-0.35, -0.9, world.y));
		float rim = pow(1.0 - face, 3.0);
		c = mix(c, vec3(1.0, 0.45, 0.33), rim * 0.22);
		ROUGHNESS = 0.24;
		SPECULAR = 0.6;
		more = lin(red) * 0.07 + lin(hot) * heat * heat * 0.8 + lin(vec3(1.0, 0.82, 0.38)) * pow(heat, 5.0) * 0.9;
	} else {
		float g = n3(rp * 150.0) * 0.6 + n3(rp * 420.0) * 0.4;
		if (pt < 1.5) {
			// the cap: a rib down each point, veins springing from it, a pale edge, dry at the very ends
			float u = clamp(UV2.x, 0.0, 1.0);
			float rib = smoothstep(0.72, 1.0, UV2.y);
			float vein = 0.5 + 0.5 * sin(u * 26.0 + UV2.y * 9.0);
			float edge = smoothstep(0.86, 0.98, u);
			c = mix(shade, green, 0.35 + 0.65 * smoothstep(0.15, 0.8, face) - 0.25 * (1.0 - g));
			c = mix(c, pale, 0.42 * rib * (1.0 - 0.5 * u) + 0.10 * vein * calm);
			c = mix(c, shade, 0.45 * smoothstep(0.55, 0.0, UV2.y) * smoothstep(0.35, 0.7, u) * (1.0 - edge));
			c = mix(c, pale, edge * 0.55);
			c = mix(c, cork, smoothstep(0.90, 1.0, u) * smoothstep(0.55, 0.95, UV2.y) * 0.65);
			NORMAL = relief(VERTEX, NORMAL, (g * 0.0009 + vein * 0.00022) * calm);
		} else {
			// the stem: ribbed, a woody foot where it leaves the head
			float t = UV2.x;
			float rib = 0.5 + 0.5 * cos(a * 5.0 + t * 1.6);
			float fib = n3(vec3(cos(a) * 7.0, sin(a) * 7.0, t * 5.0));
			c = mix(shade, green, 0.3 + 0.45 * rib + 0.35 * fib);
			c = mix(c, pale, 0.38 * pow(rib, 3.0) + 0.12 * smoothstep(0.6, 0.85, g));
			c = mix(c, cork, smoothstep(0.62, 0.36, t + 0.16 * (fib - 0.5)) * 0.85);
			c *= 1.0 - 0.45 * smoothstep(0.34, 0.2, t);
			NORMAL = relief(VERTEX, NORMAL, (fib * 0.0009 + g * 0.0004) * calm);
		}
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = mix(c, vec3(0.93, 1.0, 0.80), 0.24 * smoothstep(0.55, 0.95, rr.y));
		ROUGHNESS = 0.42;
		SPECULAR = 0.45;
		more = lin(c) * 0.06;
	}
	ALBEDO = lin(c);
	EMISSION = more;
}
"""
