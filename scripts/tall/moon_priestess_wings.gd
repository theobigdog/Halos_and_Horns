# The Moon Priestess's wings (moon_priestess.gd wings()): tall midnight-navy wings, their long flight feathers curved like
# crescents with their points lifting, a silver leading edge and a row of silver-tipped small feathers along it, and
# star flecks over the coverts that thin out down the long feathers. In span sections (Arm > Forearm > Hand), which
# wing_motion.gd folds and beats; the feather layout and the "never in the gown's back" push are glass_saint.gd's, with
# her own bones, feather shapes and paint.
# The flecks are fixed to each feather (an integer hash of its own seed and a cell on it), and a fleck smaller than a
# pixel is drawn a pixel wide and dimmer by as much, so nothing twinkles or crawls as she moves.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")

const WING_ROOT := Vector3(0.085, 1.70, -0.14)
const WING_SCALE := 1.24
# elbow, wrist and the hand's end: a taller, steeper wing than the other angels'
const G_ELBOW := Vector2(0.155, 0.35)
const G_WRIST := Vector2(0.35, 0.665)
const G_HAND := Vector2(0.53, 0.69)
const T_WRIST := 2.0 / 3.0
const WL_UNIT := 0.08
const WING_CLEAR := 0.05       # how far behind her robe's back the long inner feathers lie
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025

const PALETTE := {
	"navy": "#424e7c", "deep": "#313b63", "tip": "#6476a6",
	"silver": "#d6ddeb", "silver_dark": "#8792b4", "silver_hi": "#ffffff", "star": "#eef3ff",
}

static var _cache := {}


# robe_pt: Callable(y, th) -> a point of her robe's outside (th round from her front toward her left).
static func wings(robe_pt: Callable) -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("hangs", 0.05)   # (under something low they hang behind her, whole: wing_low.gd)
	var pal := {}
	for key in PALETTE:
		pal[key + "_col"] = Color(PALETTE[key])
	var mat := K.material("moon_priestess_wing", WING_SHADER, pal)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side, robe_pt)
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
	# (where the long inner feathers hang past her waist they lie back over the robe, WING_CLEAR behind it, measured with
	# the wing folded as wing_motion.gd holds it: glass_saint.gd _wing_warp)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _robe_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


static func _robe_push(x: float, y: float, z: float) -> float:
	if y > 1.46 or not _cache.has("robe_back"):
		return 0.0
	var gb: PackedFloat32Array = _cache["robe_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.8) / 0.02, 0.0, 32.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 35 + j0], gb[i0 * 35 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 35 + j0], gb[(i0 + 1) * 35 + j0 + 1], ty), tx)
	var s := z - (b - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The robe's back surface (z) behind (x, y), x -0.45 .. 0.45 and y 0.8 .. 1.48 every 2 cm; 1 where x is beyond its side.
static func _make_grid(robe_pt: Callable) -> void:
	var g := PackedFloat32Array()
	for i in 46:
		for j in 35:
			var x := absf(-0.45 + 0.02 * i)
			var y := 0.8 + 0.02 * j
			var lo := PI * 0.5
			var hi := PI
			if (robe_pt.call(y, lo) as Vector3).x < x:
				g.append(1.0)
				continue
			for k in 12:
				var m := (lo + hi) * 0.5
				if (robe_pt.call(y, m) as Vector3).x < x:
					hi = m
				else:
					lo = m
			g.append((robe_pt.call(y, (lo + hi) * 0.5) as Vector3).z)
	_cache["robe_back"] = g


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
		return lerpf(-1.56, -1.24, t / T_WRIST)
	return lerpf(-1.26, -0.42, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


# One feather. shape 0 a primary, 1 a secondary (both blades like a crescent: fullest before the middle, one long curve
# to a lifted point), 2 a covert (a rounded point). COLOR: position along the wing, 0, layer row, half width / WL_UNIT.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, row_k: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape < 2:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.25, u))
			w *= pow(maxf(0.0, 1.0 - pow(maxf(u - 0.42, 0.0) / 0.58, 1.7)), 0.8)
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= pow(maxf(0.0, 1.0 - pow(maxf(u - 0.45, 0.0) / 0.55, 2.0)), 0.62)
		var c := root + dir * len * u + perp * len * curve * pow(u, 2.2)
		var row := []
		for v: float in vs:
			var ww := w * (outer if v > 0.0 else 1.0)
			var q: Vector2 = c + perp * ww * v
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			b.paint(Color(pos, 0.0, row_k, ww * WING_SCALE / WL_UNIT), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len * WING_SCALE)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.26, 0.4, 0.53, 0.65, 0.76, 0.85, 0.92, 0.97, 1.0]
const US_SECONDARY := [0.0, 0.2, 0.4, 0.57, 0.72, 0.84, 0.93, 1.0]
const US_COVERT := [0.0, 0.5, 0.8, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float, robe_pt: Callable) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	if not _cache.has("robe_back"):
		_make_grid(robe_pt)
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: nine long crescents from the hand, well apart at their points
	for i in 9:
		var s := float(i) / 8.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.34, -0.44, pow(s, 0.95))
		var len := lerpf(0.58, 0.8, s)
		var z := (0.001 + 0.007 * s) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.049, 0.7, z, 0, 0.0, K.hash1(i + 0.5), s, 0.0, US_PRIMARY, VS_FLIGHT,
				0.008, 0.04 * len * _thick(t), lerpf(0.1, 0.2, s))
	# ---- secondaries and tertials: along the forearm and arm, shorter toward her back
	for i in 17:
		var f := float(i) / 16.0
		var t := lerpf(T_WRIST - 0.015, 0.03, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.58, 0.44, smoothstep(0.0, 0.7, f))
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.056, 0.82, z, 1, 1.0, K.hash1(i + 20.5), f, 0.0, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.1 * out)
	# ---- coverts, above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from,
	# t to, layer depth, silver]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.24, 0.042, 17, 0.01, T_WRIST - 0.01, 0.013, 0.1],
			["primary", 0.045, 0.22, 0.032, 9, T_WRIST + 0.005, 0.97, 0.016, 0.1],
			["median", 0.068, 0.15, 0.037, 15, 0.0, T_WRIST - 0.02, 0.021, 0.2],
			["lesser", 0.036, 0.1, 0.031, 15, 0.0, T_WRIST - 0.02, 0.029, 0.4],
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
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, float(r[8]), US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face, 0.05)
	_edge_tube(bags, side)
	# ---- the leading edge: small chased-silver feathers lying along it toward the wing's point, each over the root of the
	# next, on both faces, smaller and closer toward the end; they run on over the joints, so no step shows where the
	# wing folds
	for face: float in [1.0, -1.0]:
		for row in 2:
			var cnt := 22 if row == 0 else 19
			for i in cnt:
				var s := float(i) / (cnt - 1)
				var t := lerpf(0.0, 0.945, s) if row == 0 else lerpf(0.02, 0.92, s)
				var dn := _edge_dn(t)
				var tg := (_edge(minf(t + 0.02, 1.0)) - _edge(maxf(t - 0.02, 0.0))).normalized()
				var small := lerpf(1.0, 0.55, smoothstep(0.35, 1.0, t))
				var dir := (tg * (1.0 if row == 0 else 0.72) + dn * (0.2 if row == 0 else 0.7)).normalized()
				var root := _edge(t) + dn * (0.004 if row == 0 else 0.017) * small
				# (the row nearest the edge lies on top, and each feather's root under the point of the one before it)
				var z := -face * ((0.0305 if row == 0 else 0.026) * _thick(t) + 0.0016 * float(i % 2)) + _stagger(t, face) * _thick(t) * 0.5
				_vane(bags[_sec(t)], side, root, dir, (0.088 if row == 0 else 0.082) * small, (0.0165 if row == 0 else 0.019) * small, 0.95, z, 2, 2.0,
						K.hash1(i * 3.7 + row * 61.0 + face), t, 1.0, US_COVERT, VS_COVERT, 0.05 * face, 0.006 * face, 0.0)
	var out := []
	for bg in bags:
		out.append(TH.drop_flat(bg.commit_rigid()))
	_cache[key] = out
	return out


# Under the leading edge's small feathers: a slim silver rib over the bones, tapering all the way to the hand's end; each
# section runs on a little into the next, so the wing folds with no gap between them.
static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 6
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := minf((float(k) + float(i) / (n - 1) * (1.06 if k < 2 else 1.0)) / 3.0, 1.0)
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.0125 * lerpf(1.0, 0.35, smoothstep(0.1, 1.0, t)) * endk
			var az := 0.031 * _thick(t) * lerpf(1.0, 0.6, smoothstep(0.4, 1.0, t)) * endk
			var cen := e + dn * 0.007
			var row := []
			for j in sides + 1:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 1.0, 0.0, 1.0), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph)), side) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0), side) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2: int = j + 1
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


# (the star flecks, shared with moon_priestess.gd's cloth: see STARS_GLSL there for what it does)
const STARS_GLSL := """
uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hi3(int a, int b, int c) { return vec3(pcg3(uvec3(ivec3(a, b, c)))) / 4294967295.0; }
// Star flecks on a surface unrolled in metres (p): one cell in `dens` holds a star of radius up to r, round, or
// four-pointed when `points` is 1. Fixed to the surface. A star smaller than a pixel is drawn a pixel and more wide and dimmer
// by the same amount, so its light stays the same from frame to frame; and once a pixel nears a third of a cell the stars melt
// into their own average (a faint even glow), so far off they never blink on and off between neighbouring angles.
float stars(vec2 p, float cell, float r, float dens, int salt, float points) {
	vec2 g = p / cell;
	float fw = max(length(dFdx(p)), length(dFdy(p)));
	float far = smoothstep(0.13, 0.29, fw / cell);
	float mean = dens * 1.05 * (r * r) / (cell * cell);
	if (far > 0.999) { return mean; }
	vec2 ip = floor(g);
	vec3 h = hi3(int(ip.x), int(ip.y), salt);
	if (h.z > dens) { return mean * far; }
	vec3 h2 = hi3(int(ip.x), int(ip.y), salt + 977);
	float rr = r * (0.55 + 0.45 * h2.x);
	vec2 q = (g - ip - mix(vec2(0.32), vec2(0.68), h.xy)) * cell;
	float re = max(rr, fw * 1.6);
	float d;
	if (points > 0.5) {
		// (a four-pointed star: |x|^k + |y|^k with k under 1; round again once it is only a few pixels wide)
		vec2 a = abs(q) / re;
		float s4 = pow(sqrt(a.x) + sqrt(a.y), 2.0);
		d = mix(s4, length(a) * 1.25, smoothstep(0.12, 0.3, fw / rr));
	} else {
		d = length(q) / re;
	}
	float dim = (rr * rr) / (re * re);
	return mix((1.0 - smoothstep(0.3, 1.0, d)) * dim * (0.6 + 0.4 * h2.y), mean, far);
}
"""


static var WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 navy_col; uniform vec3 deep_col; uniform vec3 tip_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col; uniform vec3 star_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying flat int seedv;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	seedv = int(floor(UV2.x * 4096.0 + 0.5));
}
""" + STARS_GLSL + """
void fragment() {
	// (a thin blade seen edge-on can arrive with no normal at all: normalized, that is NaN, and one NaN pixel blooms white)
	NORMAL = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float ry = reflect(-wv, wn).y;
	vec3 silver = mix(mix(silver_dark_col, silver_col, smoothstep(-0.75, 0.05, ry)), silver_hi_col, smoothstep(0.0, 0.7, ry) * 0.6);
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.62;
	float metal = 0.0;
	if (kind > 2.5) {
		// the rib along the leading edge: chased all over with small overlapping feathers, their points toward the wing's
		// end; far off, where they would be under a few pixels, plain silver
		vec2 g = vec2(UV.x * 5.0, UV.y * 40.0);
		float gk = 1.0 - smoothstep(0.25, 0.6, max(fwidth(g.x), fwidth(g.y)));
		float gx = fract(g.x + 0.5 * mod(floor(g.y), 2.0)) - 0.5;
		float gy = fract(g.y);
		float tipd = 1.0 - 0.42 * pow(abs(gx) * 2.0 + 1e-4, 2.0) - gy;           // > 0 on this small feather, < 0 on the root of the next
		float on = smoothstep(-0.06, 0.02, tipd);
		vec3 fe = mix(mix(silver_dark_col, silver, 0.45), silver, smoothstep(0.0, 0.6, gy));
		fe = mix(fe, silver_dark_col * 0.85, (1.0 - smoothstep(0.02, 0.07, abs(gx))) * 0.55 * smoothstep(0.05, 0.3, tipd));
		fe = mix(fe, silver_hi_col, (1.0 - smoothstep(0.05, 0.16, tipd)) * 0.7);
		fe = mix(mix(silver_dark_col, silver, 0.25), fe, on);
		c = mix(silver * 0.88, fe, gk);
		emit = silver_col * 0.16;
		metal = 0.2;
	} else {
		float v = UV.x;
		float u = UV.y;
		float w = vc.a * 0.08;
		vec3 h = hi3(seedv, 5, 11);
		float edge = (1.0 - abs(v)) * w;                 // metres in from the vane's edge
		// deep by the quill, bluer toward the point; each feather a shade of its own; the barbs a fine slanting grain
		c = mix(deep_col, navy_col, smoothstep(0.0, 0.4, u));
		c = mix(c, tip_col, smoothstep(0.45, 1.0, u) * (kind < 1.5 ? 0.75 : 0.4));
		c *= 0.9 + 0.2 * h.x;
		float bs = (u * sl.y * 1.0 + abs(v) * w * 0.8) * 420.0;
		float bk = 1.0 - smoothstep(0.2, 0.7, fwidth(bs) / 6.2832);
		c *= 1.0 + 0.09 * sin(bs) * bk;
		// the quill, and a paler edge (so feather from feather reads in the dark)
		float fw = max(fwidth(v * w), 1e-5);
		float quill = 1.0 - smoothstep(0.0012 - 0.0008 * u, 0.0012 - 0.0008 * u + fw, abs(v) * w);
		c = mix(c, tip_col * 1.25, quill * 0.55 * smoothstep(1.0, 0.8, u));
		float rim = 1.0 - smoothstep(0.0015, 0.0055, edge);
		c = mix(c, tip_col * 1.2, rim * 0.5);
		c = mix(c, deep_col * 0.7, smoothstep(0.35, 0.0, u) * 0.5);
		// the small feathers next to the leading edge: silver, then silver-edged navy
		float sv = kind > 1.5 ? vc.b : 0.0;
		float sk = sv > 0.7 ? 1.0 : rim * step(0.05, sv) * (0.3 + 0.9 * sv);
		vec3 sc = silver * (0.86 + 0.14 * smoothstep(0.0, 0.5, u));
		if (sv > 0.7) {
			// (chased silver: a fine quill and slanting barbs cut into it, a bright rim, dark where it goes under its neighbour)
			float cb = (u * sl.y + abs(v) * w * 0.9) / 0.0062;
			float ck = 1.0 - smoothstep(0.15, 0.4, fwidth(cb));
			sc = mix(silver_dark_col * 0.92, silver, smoothstep(0.0, 0.4, u) * 0.75 + 0.25);
			sc = mix(sc, silver_dark_col, (0.5 + 0.5 * sin(cb * 6.2832)) * 0.14 * ck);
			sc = mix(sc, silver_dark_col * 0.8, quill * 0.6);
			sc = mix(sc, silver_hi_col, rim * 0.5);
		}
		c = mix(c, sc, sk);
		// star flecks: thick over the coverts, thinning out down the long feathers
		vec2 p = vec2(v * w, u * sl.y);
		float den = kind > 1.5 ? 1.0 : smoothstep(0.75, 0.15, u);
		float st = stars(p + 7.0, 0.0125, 0.0021, 0.55 * den, seedv + 31, 0.0);
		st = max(st, stars(p + 3.0, 0.034, 0.0062, 0.4 * mix(0.35, 1.0, den), seedv + 77, 1.0));
		st *= 1.0 - sk;
		c = mix(c, star_col, clamp(st, 0.0, 1.0));
		// a little of the sky's own light on the vanes, and at grazing angles a soft blue sheen
		c += tip_col * 0.22 * pow(1.0 - ndv, 3.0) * (1.0 - sk);
		emit = c * mix(0.45, 0.16, sk) + star_col * st * 0.55;
		metal = 0.15 * sk;
		if (!FRONT_FACING) { c *= 0.94; }
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
}
"""
