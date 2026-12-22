# The Harpist's wings (harpist.gd): a tall angel's wing, long white flight feathers with fine gold quills under rows of
# golden coverts, like gilded scale over snow. Built as glass_saint.gd's (read lightkeeper.gd's notes): three span
# sections for the articulated wing system, "Arm", its child "Forearm", its child "Hand", each with its own "Feathers"
# mesh; every feather a cupped vane whose outline is geometry; where the inner feathers hang past her waist they lie
# back WING_CLEAR behind her skirt and drape (_gown_push, from harpist.gd's outer_pt).
# COLOR = (pos along the wing, paleness near the leading edge, depth into the wing, the vane's half width there).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")

const PALETTE := {
	"white": "#fdfaf2", "shade": "#c3b49a", "gold": "#f4b840", "gold_dark": "#a56a1c", "gold_hi": "#fff0c2",
}

static var _cache := {}

const WING_ROOT := Vector3(0.085, 1.70, -0.14)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.17, 0.33)
const G_WRIST := Vector2(0.38, 0.62)
const G_HAND := Vector2(0.56, 0.6)
const T_WRIST := 2.0 / 3.0
const WL_UNIT := 0.08


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for key in PALETTE:
		pal[key + "_col"] = Color(PALETTE[key]).linear_to_srgb()
	var mat := K.material("harpist_wing", WING_SHADER, pal)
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


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the gown the hips and thighs: where the long inner feathers hang down past her waist
	# they lie back over the gown, WING_CLEAR behind it, never in it, or they slid in and out of its back as she ran
	# (Ted, Dec 8). Measured with the wing folded back as wing_motion.gd holds it (WING_FOLD: between standing, 0.55, and
	# running, 0.82) and moved straight back from there, so the fold never swings the moved feathers in across her spine
	# into the other wing. The whole thickness of the wing moves together, so the feathers keep their layers.)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _gown_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the gown:
# a soft ramp (no crease where the push begins), from a grid of the gown's back made once.
const WING_CLEAR := 0.035
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025


static func _gown_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	# (x -0.45..0.45 every 2 cm, y 0.9..1.44 every 2 cm: the wing never reaches lower)
	if not _cache.has("gown_back"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 28:
				g.append(_gown_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["gown_back"] = g
	var gb: PackedFloat32Array = _cache["gown_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	var s := z - (b - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The gown's back surface (z) behind the point (x, y); 1 (nothing to clear) where x is beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var T: Script = load("res://scripts/tall/harpist.gd")
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI      # (x 0)
	var hi := PI - sd * PI * 0.5   # (her side)
	if absf(T.outer_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(T.outer_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return T.outer_pt(y, (lo + hi) * 0.5).z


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
		return lerpf(-1.58, -1.36, t / T_WRIST)
	return lerpf(-1.38, -0.62, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# [paleness near the leading edge, depth into the wing] at q.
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
	return Vector2(1.0 - smoothstep(0.015, 0.16, d), smoothstep(0.08, 0.42, d))


# One feather (as lightkeeper.gd's _vane): its half width at each point goes in COLOR.a, so the shader's lead outline
# keeps one width in metres all the way round.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.78, 0.0) / 0.22, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			# (COLOR is stored in 8 bits: the width in units of WL_UNIT)
			b.paint(Color(pos, f.x, f.y, w * (outer if v > 0.0 else 1.0) * WING_SCALE / WL_UNIT), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len * WING_SCALE)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.2, 0.42, 0.62, 0.78, 0.89, 0.96, 1.0]
const US_SECONDARY := [0.0, 0.3, 0.58, 0.8, 0.93, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const US_LONG := [0.0, 0.5, 0.78, 0.94, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned and a little apart at their tips
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.42, -0.62, pow(s, 0.95))
		var len := lerpf(0.56, 0.74, s) - 0.06 * pow(s, 5.0)
		# (every other one a hair deeper: neighbours overlap at their edges, and each is its own colour, so where two
		# shared a depth they fought)
		var z := (0.001 + 0.007 * s) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.55, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.04 * len * _thick(t), 0.03)
	# ---- secondaries and tertials: along the forearm and arm, hanging long (an angel's wing)
	for i in 19:
		var f := float(i) / 18.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.6, 0.5, smoothstep(0.0, 0.6, f)) + 0.04 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from,
	# t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.115, 0.27, 0.036, 17, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.05, 0.27, 0.028, 9, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.075, 0.17, 0.032, 16, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.09, 0.03, 15, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.065, 0.024, 22, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t) - 0.0026 * float(i % 2) * face
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0 if r[0] in ["greater", "primary"] else 4.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_LONG if len > 0.2 else US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.08 - 0.012 * i, 0.016,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 4.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(TH.drop_flat(bg.commit_rigid()))
	_cache[key] = out
	return out


# The leading edge: a rounded gold edge over the bones, one per section, slimmer toward the tip.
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
			var aw := 0.02 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.045 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 1.0, 0.0, 1.0), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph)), side) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0), side) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float len = sl.y;
	float pale = vc.g;
	float deep = vc.b;
	float wl = vc.a * 0.08;
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.5, 0.8, reflect(-wv, wn).y);
	float tone = 0.9 + 0.16 * fract(sl.x * 7.31);
	vec3 gold = mix(gold_col, gold_hi_col, 0.32 * env) * (0.74 + 0.32 * env);
	// the barbs: fine slanting lines off the quill, gone where they would shimmer
	float bp = (u * len + abs(v) * wl * 1.1) * 520.0;
	float barb = mix(0.5 + 0.5 * sin(bp), 0.5, smoothstep(0.25, 0.9, fwidth(bp)));
	float edge = smoothstep(0.62, 1.0, abs(v));
	float qd = abs(v) * wl;
	float qw = mix(0.0028, 0.0011, u);
	float fw = max(fwidth(qd), 1e-5);
	float quill = (1.0 - smoothstep(qw - fw, qw + fw, qd)) * (1.0 - smoothstep(0.9, 0.97, u));
	vec3 c;
	float metal = 0.0;
	float rough = 0.7;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	if (kind > 2.5 && kind < 3.5) {
		c = gold * 1.02;
		metal = 0.2;
		rough = 0.62;
		emit = c * 0.42;
	} else if (kind < 1.5) {
		// the flights: white, a warm shade where one lies under the next, gilded lightly at the root
		c = mix(shade_col, white_col, 0.55 + 0.45 * smoothstep(0.02, 0.4, u));
		c *= 0.94 + 0.06 * barb;
		c *= mix(1.0, 0.86, smoothstep(0.35, 1.0, -v));
		c = mix(c, shade_col * 1.12, edge * 0.28);
		c *= 0.96 + 0.05 * tone;
		c = mix(c, gold, quill * 0.85);
		c = mix(c, gold, smoothstep(0.34, 0.1, u) * 0.5);
		back = white_col * 0.3;
	} else {
		// the coverts: gold leaf, each feather its own tone, a dark line where it lies over the next, a bright rim; the
		// long row's ends pale into the white below
		c = gold * tone;
		c *= 0.9 + 0.1 * barb;
		c = mix(c, gold_dark_col, (1.0 - smoothstep(0.0, 0.55, u)) * 0.42);
		c = mix(c, gold_dark_col, quill * 0.45);
		float rimk = smoothstep(0.72, 0.95, max(abs(v), u));
		c = mix(c, gold_hi_col, rimk * 0.3);
		float tip = kind < 2.5 ? smoothstep(0.52, 1.0, u + 0.12 * (1.0 - abs(v))) : 0.0;
		c = mix(c, white_col, tip * 0.72);
		metal = 0.2 * (1.0 - tip);
		rough = 0.62;
		emit = c * mix(0.42, 0.2, tip);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
