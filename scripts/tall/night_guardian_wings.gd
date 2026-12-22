# The Night-shift Guardian's wings (night_guardian.gd; Dec 22): white, soft and slept on. The Alchemist's build
# (alchemist_wings.gd: span sections Arm > Forearm > Hand for wing_motion.gd, primaries, secondaries, coverts, a rounded
# leading edge) at a stubbier, rounder size, and then ruffled: every feather a little off its line, the coverts' tips
# lifting, a few flight feathers bent right out of place, one missing, tufts of down standing up along the leading edge.
# The ruffling is fixed (hashed from each feather's place), the same on every screen.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

static var _cache := {}


const WING_ROOT := Vector3(0.09, 1.71, -0.15)
const WING_SCALE := 1.3
const G_ELBOW := Vector2(0.19, 0.27)
const G_WRIST := Vector2(0.42, 0.56)
const G_HAND := Vector2(0.64, 0.52)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("night_guardian_wing", WING_SHADER, {})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side), _wj(G_WRIST, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


# A steady -1..1 for feather n of kind k.
static func _j(n: float, k: float) -> float:
	return K.hash1(n * 5.17 + k * 91.3) * 2.0 - 1.0


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.02, 0.8, d))


# One feather (the Pearly-gates Bouncer's vane): UV = (across -1..1, along 0..1), UV2 = (seed, length),
# COLOR = (pos, paleness above, depth in the wing, 1), part = kind (0 primary, 1 secondary, 2 covert).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			# (each lies like a shingle, one edge over the next feather and one under, so none cuts up through another)
			# (its cup and tilt close up with its width, so the tip is a point and not a little upright blade)
			var shut := smoothstep(0.0, 0.6, w / hw)
			var zz := z - cup * len * lerpf(1.0, 1.0 - v * v, shut) + drop * pow(u, 1.5) + (0.005 if shape < 2 else 0.003) * v * shut
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)



const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned, blunt; two knocked out of line
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.4, -0.66, pow(s, 0.95)) + 0.07 * _j(i, 1.0 + side)
		var len := (lerpf(0.47, 0.68, s) - 0.07 * pow(s, 5.0)) * (1.0 + 0.07 * _j(i, 2.0 + side))
		var z := (0.001 + 0.007 * s) * _thick(t)
		var bent := 0.03 + 0.05 * _j(i, 3.0 + side)
		var drop := 0.045 * len * _thick(t)
		if i == (3 if side > 0.0 else 6):
			a += 0.26
			bent = -0.2
			drop += 0.05
		elif i == (7 if side > 0.0 else 2):
			a -= 0.2
			bent = 0.22
			len *= 0.86
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.053, 0.62, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, drop, bent, 0.5 * smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials
	for i in 21:
		if i == (8 if side > 0.0 else 13):
			continue      # (one lost in the night)
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t) + 0.085 * _j(i, 4.0 + side)
		var len := (lerpf(0.44, 0.4, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)) * (1.0 + 0.09 * _j(i, 5.0 + side))
		var kick := 0.0
		if i == (5 if side > 0.0 else 9):
			a += 0.3
			kick = 0.24
		elif i == (14 if side > 0.0 else 4):
			a -= 0.28
			kick = -0.2
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		var dir := Vector2(cos(a), sin(a))
		_vane(bags[_sec(t)], side, root, dir, len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015 + 0.05 * _j(i, 6.0 + side) + kick)
	# ---- coverts, above (face 1) and beneath (face -1)
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0) \
						+ (0.4 if float(r[2]) < 0.1 else 0.24) * _j(i + float(r[1]) * 77.0, 7.0 + side + face)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t)) \
						* (1.05 + 0.16 * _j(i + float(r[1]) * 53.0, 8.0 + side))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face,
						-face * (0.004 + 0.016 * maxf(_j(i + float(r[1]) * 31.0, 9.0 + side), 0.0)), 0.1 * _j(i, 10.0 + face))
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	# ---- down standing up along the leading edge and out of the coverts, every way
	for i in 52:
		var t := (float(i) + 0.5 + 0.4 * _j(i, 11.0)) / 52.0
		var root := _edge(t) + _edge_dn(t) * (0.004 + 0.02 * K.hash1(i * 2.3))
		var a := _dir_a(t) + PI * 0.5 + 0.9 * _j(i, 12.0 + side) + 0.35
		var face := 1.0 if i % 2 == 0 else -1.0
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), 0.062 + 0.034 * K.hash1(i * 7.7 + side), 0.0185, 0.9,
				-0.018 * face * _thick(t), 2, 2.0, K.hash1(i + 60.0), t, US_COVERT, VS_COVERT, 0.006 * face, -0.012 * face, 0.3 * _j(i, 13.0))
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# White, a cool shade deep in the wing and under each feather, a warm breath at the root; barbs, a pale quill, soft
# downy edges. (Kept under the glow threshold: wing_motion.gd glow_guard.)
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying vec3 lp;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	lp = CUSTOM0.xyz;
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float deep = vc.b;
	bool top = FRONT_FACING;
	vec3 nv = normalize(NORMAL);
	float facing = clamp(abs(dot(nv, VIEW)), 0.0, 1.0);
	// deeper in the wing and toward each feather's root: cooler and a little darker
	float sh = kind > 2.5 ? 0.05 : (kind > 1.5 ? deep * 0.45 + 0.4 * (1.0 - smoothstep(0.1, 0.8, u)) : 0.34 * deep + 0.5 * (1.0 - smoothstep(0.25, 0.85, u)));
	sh = clamp(sh + 0.14 * (h1(seed * 17.0) - 0.5), 0.0, 1.0);
	vec3 col = mix(vec3(0.9, 0.9, 0.895), vec3(0.62, 0.685, 0.79), sh * 0.8);
	float av = abs(v);
	if (kind < 2.5) {
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.94 + 0.07 * barbs;
		// the barbs parting at the edges: soft notches of shade
		float nt = sin(u * len * 210.0 + seed * 90.0 + 2.0 * sin(u * len * 90.0));
		col *= 1.0 - 0.1 * smoothstep(0.55, 1.0, av) * smoothstep(0.2, 0.9, nt) * (1.0 - smoothstep(0.3, 0.9, fwidth(u * len * 210.0)));
		// the quill: a fine gold line, fading out toward the tip
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.7, 0.95, u));
		col = mix(col, vec3(0.8, 0.78, 0.74), rl * 0.45);
		// each vane's edge a shade lighter
		col = mix(col, col * 1.05, smoothstep(0.6, 1.0, av) * 0.3);
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 0.97 + 0.05 * h1(seed * 29.0);
	} else {
		// the leading edge: soft short down, no pattern
		float dn = 0.5 + 0.5 * sin(UV.y * 260.0 + 5.0 * sin(UV.x * 19.0)) * sin(UV.x * 44.0 + 3.0 * sin(UV.y * 70.0));
		col *= 0.93 + 0.08 * mix(dn, 0.5, smoothstep(0.2, 0.8, fwidth(UV.y) * 260.0));
	}
	if (!top) { col *= 0.86; }
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.85;
	SPECULAR = 0.22;
	BACKLIGHT = vec3(0.12, 0.13, 0.15);
	RIM = 0.25;
	RIM_TINT = 0.5;
}
"""
