# What the crowns that belong to no skin share (Characters.MORE_CROWNS; Ted, Dec 9: "They're the name of the game after all,
# so they should have lots of options"): how a halo is set over any head and how horns are planted in any head, tubes for
# building them, and the bits of shader every one of them wants. Each crown is a script of its own in this folder with
# CROWN, CROWN_LABEL, ROLE and `static crown(hull) -> Node3D`, in the head bone's space (+Y up, +Z the face, +X the left).
# A halo is built round the origin (the ring in the xz plane, RING its usual radius); a horn with its root at the origin,
# for his left side (x mirrored for the right). Nothing random: every computer draws the same crown.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const RING := 0.158            # a halo's usual radius, on a head of HEAD_W
const HEAD_W := 0.13           # the half-width near the top of the head the crowns are drawn for
const HORNS := 1.5             # horns stand this much bigger than they are drawn (a demon's head is smaller than HEAD_W)


# ---------------- on the head ----------------

# A head from its hull: its top, half-width and depth near the top, its middle, and how much bigger it is than HEAD_W.
static func head(hull: PackedVector3Array) -> Dictionary:
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull.is_empty() or rx == 0.0:
		return {"top": 0.38, "z": 0.0, "k": 1.0, "centre": Vector3(0, 0.22, 0)}
	var box := AABB(hull[0], Vector3.ZERO)
	for p in hull:
		box = box.expand(p)
	return {"top": top, "z": (z0 + z1) * 0.5, "k": clampf(rx / HEAD_W, 0.6, 2.2), "centre": box.get_center()}


# [the crown's node, the holder its meshes go in]: a halo floating `clear` over the head, leaning back by `tilt`.
static func halo(name: String, hull: PackedVector3Array, clear := 0.072, tilt := -0.2) -> Array:
	var h := head(hull)
	var n := Node3D.new()
	n.name = name
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, h["top"] + clear * h["k"], h["z"] - 0.02 * h["k"])
	holder.rotation.x = tilt
	holder.scale = Vector3.ONE * h["k"]
	n.add_child(holder)
	return [n, holder]


# Where a horn's root goes: the head's surface in direction `dir` from its middle (his left; `side` -1 the right), sunk in by
# `sink`. Each side finds its own spot: a head with hair or a helmet isn't quite the same on both sides.
static func root(hull: PackedVector3Array, dir: Vector3, side: float, sink: float) -> Vector3:
	var h := head(hull)
	var d := Vector3(dir.x * side, dir.y, dir.z).normalized()
	var reach := -1.0
	# (the narrowest cone with a few points in it: a wide one took a hair bun beside the spot for the head's own surface)
	for cone: float in [0.992, 0.98, 0.95]:
		var found := 0
		for p in hull:
			var q := p - (h["centre"] as Vector3)
			var along := q.dot(d)
			if along > 0.0 and along > q.length() * cone:
				found += 1
				reach = maxf(reach, along)
		if found >= 3:
			break
		reach = -1.0 if cone > 0.95 else reach
	if reach < 0.0:
		reach = 0.16 * h["k"]
	return (h["centre"] as Vector3) + d * (reach - sink * h["k"])


# A pair of horns: mesh(side) built with its root at the origin, planted in direction `dir`.
static func pair(name: String, hull: PackedVector3Array, dir: Vector3, sink: float, mesh: Callable, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = name
	for side: float in [1.0, -1.0]:
		var mi := put(n, "HornL" if side > 0.0 else "HornR", mesh.call(side), mat)
		mi.position = root(hull, dir, side, sink * HORNS)
		mi.scale = Vector3.ONE * head(hull)["k"] * HORNS
	return n


static func put(to: Node3D, name: String, mesh: Mesh, mat: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi


# ---------------- shapes ----------------

static func bag():
	var b = K.Bag.new()
	b.use(["head"])
	return b


static func radial(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


static func around(a: float) -> Vector3:
	return Vector3(-sin(a), 0.0, cos(a))


# A ring round the upright: radius rr, its section r wide and r * squash tall. off(a) -> Vector2 (out, up) moves it about.
# UV.x once round the ring, UV.y round the section.
static func torus(b, rr: float, r: float, segs: int, sides: int, col: Color, part: float, squash := 1.0, off := Callable()) -> void:
	var rows := []
	var uvs := []
	var mids := []
	for j in segs + 1:
		var ph := TAU * j / segs
		var o: Vector2 = off.call(ph) if off.is_valid() else Vector2.ZERO
		mids.append(radial(ph) * (rr + o.x) + Vector3(0, o.y, 0))
	for i in sides + 1:
		var a := TAU * i / sides
		var row := []
		var uvr := []
		for j in segs + 1:
			row.append((mids[j] as Vector3) + radial(TAU * j / segs) * cos(a) * r + Vector3(0, sin(a) * r * squash, 0))
			uvr.append(Vector2(float(j) / segs, float(i) / sides))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(col, part)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var ph := atan2(p.z, p.x)
		var o: Vector2 = off.call(ph) if off.is_valid() else Vector2.ZERO
		return p - radial(ph) * (rr + o.x) - Vector3(0, o.y, 0), false, uvs)


# A horn or stem along a smooth curve through `pts`: r(t) its radius, section(t, a) -> how far out it stands there (1 = round).
# UV.x round it, UV.y and UV2.x along it by length (0 root .. 1 tip).
static func stem(b, pts: Array, n: int, sides: int, r: Callable, col: Color, part: float, section := Callable(), up0 := Vector3(0, 0, 1)) -> Array:
	var path: Array = K.spline(pts, n)
	var fr: Array = K.frames(path, up0)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var rings := []
	var uv2s := []
	for i in path.size():
		var t := float(acc[i]) / maxf(acc[-1], 1e-6)
		var rad: float = r.call(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var s: float = section.call(t, a) if section.is_valid() else 1.0
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rad * s)
		rings.append(ring)
		uv2s.append(Vector2(t, 0.0))
	b.group()
	b.paint(col, part)
	b.tube(rings, true, uv2s, true)
	return path


# A band round a stem (a gold cuff, a cap's rim): from t0 to t1 of the path stem() gave back, standing `fat` proud of the
# stem's own radius r(t) and section(t, a), its edges rounded over. UV.x round it, UV.y across it; UV2.x where on the stem.
static func cuff(b, path: Array, t0: float, t1: float, fat: float, sides: int, r: Callable, col: Color, part: float, section := Callable(), up0 := Vector3(0, 0, 1)) -> void:
	var fr: Array = K.frames(path, up0)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	var rings := []
	var uv2s := []
	for st: Array in [[0.0, -0.4], [0.0, 0.55], [0.12, 1.0], [0.5, 1.0], [0.88, 1.0], [1.0, 0.55], [1.0, -0.4]]:
		var t := lerpf(t0, t1, st[0])
		var i := 0
		while i < path.size() - 2 and float(acc[i + 1]) < t * float(acc[-1]):
			i += 1
		var f := clampf((t * float(acc[-1]) - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)
		var c: Vector3 = (path[i] as Vector3).lerp(path[i + 1], f)
		var sd: Vector3 = (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized()
		var up: Vector3 = (fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized()
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var s: float = section.call(t, a) if section.is_valid() else 1.0
			ring.append(c + (sd * cos(a) + up * sin(a)) * (float(r.call(t)) * s + fat * float(st[1])))
		rings.append(ring)
		uv2s.append(Vector2(t, 0.0))
	b.group()
	b.paint(col, part)
	b.tube(rings, false, uv2s, true)


# A leaf, petal, feather or fin: `f(u, v)` -> a point (u 0 root .. 1 tip, v 0..1 across), seen from both sides.
static func sheet(b, nu: int, nv: int, f: Callable, col: Color, part: float) -> void:
	var rows := []
	var uvs := []
	for i in nu + 1:
		var row := []
		var uvr := []
		for j in nv + 1:
			row.append(f.call(float(i) / nu, float(j) / nv))
			uvr.append(Vector2(float(j) / nv, float(i) / nu))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(col, part)
	cloth(b, rows, uvs)


# A grid of rows with nothing inside it (a leaf, a fin): every triangle wound the same way, the front mostly upward. (Bag.grid
# picks each triangle's side by itself, and one standing upright came out in facets.)
static func cloth(b, rows: Array, uvs: Array, uv2s := []) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var up := 0.0
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], uvs[i][j], uv2s[i][j] if i < uv2s.size() else Vector2.ZERO)
			if i > 0 and j > 0:
				up += ((rows[i][j] as Vector3) - (rows[i - 1][j - 1] as Vector3)).cross((rows[i - 1][j] as Vector3) - (rows[i - 1][j - 1] as Vector3)).y
	for i in rows.size() - 1:
		for j in n - 1:
			var a := base + i * n + j
			var q := [a, a + 1, a + n + 1, a, a + n + 1, a + n] if up >= 0.0 else [a, a + n + 1, a + 1, a, a + n, a + n + 1]
			b.idx.append_array(q)


# A candle's flame standing on `p`, h tall, for a mesh of its own with flame_mat(). phase: 0..1, so no two sway together.
static func flame(b, p: Vector3, h: float, phase := 0.0) -> void:
	var rad := [[0.0, 0.05], [0.1, 0.15], [0.27, 0.2], [0.46, 0.17], [0.68, 0.095], [0.88, 0.032], [1.0, 0.004]]
	stem(b, [p, p + Vector3(0, h * 0.33, 0), p + Vector3(0, h * 0.67, 0), p + Vector3(0, h, 0)], 9, 7,
			func(t: float) -> float: return K.curve(rad, t) * h, Color(phase, 0, 0), 0.0)


# A soft round light at `p` that always faces whoever is looking (one square), for a mesh of its own with glow_mat(). Give the
# node an extra_cull_margin of its size.
static func glow(b, p: Vector3, size: float, phase := 0.0, strength := 1.0) -> void:
	b.group()
	b.paint(Color(phase, strength, 0), 0.0)
	var v := []
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		v.append(b.add(p, c, Vector2(size, 0)))
	b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])


# ---------------- shaders ----------------

# A colour as a shader takes it here: sRGB numbers in a vec3 (K.material hands a Color over linear), turned linear at the end.
static func c3(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)


# A crown's material: `code` with LIB, the usual varyings (rp where the vertex was built, pt its part, vc its color) and VERT's
# plain vertex() in front of it unless it has its own. A String among params is a color.
static func mat(key: String, code: String, params := {}, modes := "diffuse_burley") -> ShaderMaterial:
	var p := {}
	for k in params:
		p[k] = c3(params[k]) if params[k] is String else params[k]
	return K.material("crown_" + key, "shader_type spatial;\nrender_mode " + modes + ";\n" + LIB + VARY + ("" if "void vertex()" in code else VERT) + code, p)


# The flames' material: h is how tall flame() made them.
static func flame_mat(key: String, h: float) -> ShaderMaterial:
	return mat(key, FLAME, {"h": h, "rim": "#ff6a12", "body": "#ffb436", "core": "#fff2bd", "root": "#3f55e0"}, "unshaded, shadows_disabled, depth_draw_never")


# The soft lights' material: `tint` round about, `core` in the middle; breathe is how much they swell and fade (0..1).
static func glow_mat(key: String, tint: String, core: String, breathe := 0.14) -> ShaderMaterial:
	return mat(key, GLOW, {"tint": tint, "core": core, "breathe": breathe}, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")


const FLAME := """
uniform float h; uniform vec3 rim; uniform vec3 body; uniform vec3 core; uniform vec3 root;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float t = UV2.x;
	float a = vc.r * TAU;
	VERTEX.x += t * t * h * (0.1 * sin(TIME * 1.9 + a) + 0.07 * sin(TIME * 3.0 - t * 3.0 + a * 2.0));
	VERTEX.z += t * t * h * (0.09 * sin(TIME * 1.6 + a * 1.7) + 0.05 * sin(TIME * 2.7 - t * 3.0 + a));
	VERTEX.y += t * h * 0.07 * sin(TIME * 2.2 + a * 3.0);
}
void fragment() {
	float t = UV2.x;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	// orange at its edge, yellow, palest in its lower middle; at the foot thin and blue, so the wick shows through
	vec3 c = mix(rim, body, smoothstep(0.12, 0.58, face));
	c = mix(c, core, smoothstep(0.5, 0.95, face) * smoothstep(0.08, 0.3, t) * smoothstep(0.92, 0.42, t));
	float foot = smoothstep(0.3, 0.05, t);
	c = mix(c, root, 0.7 * foot);
	ALBEDO = lin(c) * mix(1.4, 0.6, foot);
	ALPHA = smoothstep(0.02, 0.4, face) * mix(1.0, 0.27, foot) * smoothstep(1.02, 0.86, t);
}
"""

const GLOW := """
uniform vec3 tint; uniform vec3 core; uniform float breathe;
varying float bright;
void vertex() {
	vc = COLOR.rgb;
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	VERTEX += (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.0 * UV2.x;
	bright = vc.g * (1.0 - breathe + breathe * sin(TIME * 1.2 + vc.r * TAU));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float soft = pow(max(1.0 - d, 0.0), 2.6);
	// (partly laid over what is behind it: light only added turns pink against a blue sky)
	float over = min(soft * bright * 0.6, 1.0);
	ALBEDO = (lin(tint) * soft * 0.7 + lin(core) * pow(soft, 5.0) * 0.6) * bright / max(over, 0.0001);
	ALPHA = over;
}
"""


const VARY := "\nvarying vec3 rp;\nvarying float pt;\nvarying vec3 vc;\n"
const VERT := "void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; }\n"

# Pasted at the top of a crown's shader: noise that is the same on every graphics card, relief without tangents, and a
# metal that carries its own painted reflections (a real metallic surface only mirrors a flat sky and reads as plastic).
const LIB := """
uint _hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float rnd(ivec3 c) { return float(_hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rnd(i), rnd(i + ivec3(1, 0, 0)), f.x), mix(rnd(i + ivec3(0, 1, 0)), rnd(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(rnd(i + ivec3(0, 0, 1)), rnd(i + ivec3(1, 0, 1)), f.x), mix(rnd(i + ivec3(0, 1, 1)), rnd(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
// turned about the upright by a (a halo turning slowly: a = TIME * something small)
void spin(inout vec3 v, inout vec3 n, float a) {
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	v.xz = m * v.xz;
	n.xz = m * n.xz;
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 relief(vec3 vtx, vec3 nrm, float h) {
	vec3 dpx = dFdx(vtx);
	vec3 dpy = dFdy(vtx);
	vec3 r1 = cross(dpy, nrm);
	vec3 r2 = cross(nrm, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 n = abs(det) * nrm - g;
	return dot(n, n) > 1e-20 ? normalize(n) : nrm;
}
// dark, body and light tones of a metal by the way its reflection looks (up: sky, down: ground, a hard horizon between)
vec3 metal(vec3 dark, vec3 body, vec3 light, vec3 refl) {
	float y = refl.y + 0.12 * refl.x;
	vec3 c = mix(dark, body, smoothstep(-0.55, 0.0, y));
	c = mix(c, light, smoothstep(0.12, 0.62, y) * 0.8);
	return mix(c, dark, 0.35 * smoothstep(0.1, 0.0, abs(y - 0.04)));
}
// which way a surface's reflection looks, in the world
vec3 mirror(mat4 inv_view, vec3 view, vec3 nrm) { return (inv_view * vec4(reflect(-view, nrm), 0.0)).xyz; }
// the crowns' gold and silver
vec3 gilt(vec3 refl) { return metal(vec3(0.44, 0.26, 0.07), vec3(0.87, 0.62, 0.21), vec3(1.0, 0.93, 0.66), refl); }
vec3 silver(vec3 refl) { return metal(vec3(0.3, 0.33, 0.4), vec3(0.7, 0.74, 0.8), vec3(0.97, 0.98, 1.0), refl); }
// a hexagon grid's cell under p: xy its middle, z how far p is from the cell's edge (0 at it .. 0.5 in the middle)
vec3 hexes(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec4 g = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, hc.xy) : vec4(h.zw, hc.zw + 0.5);
	vec2 q = abs(g.xy);
	return vec3(g.zw * s, 0.5 - max(dot(q, s * 0.5), q.x));
}
"""
