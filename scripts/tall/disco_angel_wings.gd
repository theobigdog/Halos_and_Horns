# The Disco Angel's wings (disco_angel.gd): gold sequin feathers. Broad parallel-sided straps with blunt, rounded tips
# hung in tiers like a stage costume's fringe (not a bird's pointed quills), flung out in a wide fan at the hand; every
# feather is sewn all over with small overlapping gold discs and bound with a smooth gold edge.
# In span sections ("Arm" > "Forearm" > "Hand") for wing_motion.gd, the structure of the Pearly-gates Bouncer's.
#
# SEQUIN: the discs' shader code, shared by the wings, the lapels, belt, cuffs, flare insets (disco_angel.gd) and the
# halo's ring. Each disc is tipped its own small way, so it catches a few made-up lamps (fixed in the world) at its own
# view angle: wide soft lobes (a glint swells and fades, it never snaps), capped under the glow threshold, no TIME in
# it, and as a disc nears a pixel the pattern fades to the average the lamps give the plain cloth.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const WING_ROOT := Vector3(0.09, 1.715, -0.17)
const WING_SCALE := 1.34
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.43, 0.61)
const G_HAND := Vector2(0.65, 0.62)
const T_WRIST := 2.0 / 3.0

const GOLD := "#dfa136"
const GOLD_HI := "#ffe5a4"
const GOLD_DARK := "#75460f"

static var _cache := {}


static func gold_params() -> Dictionary:
	return {"gold_col": Color(GOLD).linear_to_srgb(), "gold_hi_col": Color(GOLD_HI).linear_to_srgb(),
			"gold_dark_col": Color(GOLD_DARK).linear_to_srgb()}


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("disco_angel_wing", WING_SHADER.replace("$SEQUIN", SEQUIN), gold_params())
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


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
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


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a feather rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down): the
# secondaries hang down and a little in toward him, the primaries fan out from the wrist toward the tip.
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


# The section a feather rooted at edge fraction t belongs to.
static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# How deep the wing's layers are at t (thick over the arm, thinner over the hand).
static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


# A layer's own small step at t (each feather a hair deeper than the one before it toward the tip, so neighbours in
# a row never share a plane). `face` 1 above, -1 beneath.
static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# The colour fields at q: [paleness above (white toward the leading edge), greyness beneath (deeper in the wing)].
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
			smoothstep(0.08, 0.38, d))


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, paleness above, greyness beneath, 1), part = kind.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)      # (toward the wing's tip / leading edge: the narrow outer vane's side)
	var idx := []
	for u: float in us:
		var w: float
		var end := 0.1 if shape == 0 else (0.14 if shape == 1 else 0.42)     # (how much of its length the tip rounds over)
		if shape == 2:
			w = hw * (0.7 + 0.3 * smoothstep(0.0, 0.3, u))
		else:
			w = hw * (0.42 + 0.34 * smoothstep(0.0, 0.2, u) + 0.24 * smoothstep(0.3, 0.95, u))
		w *= pow(maxf(0.0, 1.0 - pow(maxf(u - 1.0 + end, 0.0) / end, 2.6)), 0.42)
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			b.paint(Color(hw * 10.0, f.x, f.y, pos), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.15, 0.35, 0.55, 0.75, 0.9, 0.95, 0.985, 1.0]
const US_SECONDARY := [0.0, 0.3, 0.6, 0.86, 0.93, 0.98, 1.0]
const US_COVERT := [0.0, 0.5, 0.75, 0.92, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: nine broad straps from the hand, flung out in a wide fan, their blunt tips well apart
	for i in 9:
		var s := float(i) / 8.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.02
		var a := lerpf(-1.36, -0.34, pow(s, 1.05))
		var len := lerpf(0.56, 0.74, sin(s * PI * 0.62)) - 0.05 * pow(s, 4.0)
		var z := (0.001 + 0.009 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.044, 0.85, z, 0, 0.0, K.hash1(i + 3.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), -0.05)
	# ---- secondaries: along the forearm and arm, in uneven lengths, their ends stepping like a fringe
	for i in 15:
		var f := float(i) / 14.0
		var t := lerpf(T_WRIST - 0.015, 0.03, f)       # from the wrist in toward him
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.54, 0.4, smoothstep(0.0, 0.8, f)) - 0.035 * float(i % 2)
		var out := smoothstep(0.06, 0.3, root.x)       # (the innermost ones hang straight, clear of his back)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.95, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, -0.02)
	# ---- the tiers over them, above (face 1) and beneath (face -1): long straps, then two rows of round scales.
	# rows of [name, offset behind the edge, length, half width, count, t from, t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["long", 0.085, 0.3, 0.034, 17, 0.01, T_WRIST - 0.01, 0.013],
			["hand", 0.04, 0.27, 0.03, 8, T_WRIST + 0.005, 0.96, 0.016],
			["median", 0.055, 0.16, 0.032, 17, 0.0, T_WRIST - 0.01, 0.022],
			["marginal", 0.012, 0.075, 0.026, 22, 0.0, 0.975, 0.036],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var strap: bool = r[0] in ["long", "hand"]
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var root := _edge(t) + _edge_dn(t) * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else (0.1 if r[0] == "hand" else 0.0))
				var len: float = float(r[2]) * lerpf(1.0, 0.85, smoothstep(T_WRIST, 1.0, t)) * (1.0 - 0.08 * float(i % 2))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.95, z, 1 if strap else 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_SECONDARY if strap else US_COVERT, VS_COVERT,
						0.008 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The wing's leading edge: a soft rounded edge over the bones, one per section, from just in front of the edge line
# back over the marginal coverts' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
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
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))       # (closing to a point at the very tip)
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


# sq_light(p, pitch, n, v): how brightly the sequins at p (metres on the cloth) shine, 0.25 .. 1.3, for the world-space
# normal n and direction to the eye v. sq_gold(l): that light as a gold (as seen).
const SEQUIN := """
uniform vec3 gold_col; uniform vec3 gold_hi_col; uniform vec3 gold_dark_col;
uint sq_u(uint x) { x ^= x >> 16u; x *= 2246822519u; x ^= x >> 13u; x *= 3266489917u; x ^= x >> 16u; return x; }
float sq_h(ivec2 c, uint k) { return float(sq_u(uint(c.x + 32768) ^ sq_u(uint(c.y + 32768) ^ sq_u(k))) & 65535u) / 65535.0; }
float sq_lamps(vec3 r, float e) {
	float g = pow(max(dot(r, vec3(0.32, 0.86, 0.40)), 0.0), e);
	g += pow(max(dot(r, vec3(-0.71, 0.47, 0.52)), 0.0), e) * 0.9;
	g += pow(max(dot(r, vec3(0.80, 0.27, -0.53)), 0.0), e) * 0.9;
	g += pow(max(dot(r, vec3(-0.36, 0.33, -0.87)), 0.0), e);
	g += pow(max(dot(r, vec3(0.62, -0.05, 0.78)), 0.0), e) * 0.7;
	g += pow(max(dot(r, vec3(-0.92, -0.10, -0.38)), 0.0), e) * 0.7;
	return g;
}
float sq_light(vec2 p, float pitch, vec3 n, vec3 v) {
	vec2 dx = dFdx(p), dy = dFdy(p);
	float px = sqrt(max(dot(dx, dx), dot(dy, dy))) / pitch;
	float far = smoothstep(0.22, 0.6, px);
	float plain = 0.5 + 0.5 * min(sq_lamps(reflect(-v, n), 3.0), 1.1);
	if (far >= 1.0) { return plain; }
	// rows of discs, each row lying over the one below it (nearest row first)
	vec2 q = vec2(p.x / pitch, p.y / (pitch * 0.8));
	float row = floor(q.y);
	float lit = 0.3;
	for (int k = 1; k >= -1; k--) {
		float rw = row + float(k);
		float x = q.x + 0.5 * mod(rw, 2.0);
		ivec2 c = ivec2(int(floor(x)), int(rw));
		vec2 f = vec2(fract(x) - 0.5, (q.y - rw - 0.5) * 0.8);
		float d = length(f);
		if (d < 0.56) {
			vec2 t = vec2(sq_h(c, 11u), sq_h(c, 57u)) - 0.5;
			vec3 a = normalize(cross(n, vec3(0.23, 0.91, 0.34)));
			vec3 b = cross(n, a);
			vec3 m = normalize(n + a * (t.x * 0.75 + f.x * 0.3) + b * (t.y * 0.75 + f.y * 0.3));
			lit = 0.38 + 0.86 * min(sq_lamps(reflect(-v, m), 9.0), 1.05);
			lit *= 1.0 - 0.45 * smoothstep(0.56 - max(0.09, px), 0.56, d);      // its rim, turned under
			lit *= 1.0 - 0.35 * (1.0 - smoothstep(0.07, 0.07 + max(0.05, px), d));  // the stitch through its middle
			break;
		}
	}
	return mix(lit, plain, far);
}
vec3 sq_gold(float l) {
	vec3 c = mix(gold_dark_col, gold_col, smoothstep(0.2, 0.66, l));
	return mix(c, gold_hi_col, smoothstep(0.7, 1.24, l) * 0.85);
}
"""


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
$SEQUIN
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y * 1.34;
	float l;
	float smooth_g = 0.0;
	if (kind > 2.5) {
		// the leading edge: a smooth padded gold roll, sequins on it too
		l = sq_light(vec2(UV.y * 1.3, UV.x * 0.16), 0.0125, nw, vw) * 1.02;
	} else {
		float hw = vc.r * 0.134;
		l = sq_light(vec2(v * hw, -u * len) + vec2(seed * 0.7, seed * 0.3), 0.0135, nw, vw);
		// each feather its own shade, darker where it goes under the tier above
		l *= 0.8 + 0.36 * fract(seed * 7.13);
		l *= mix(0.46, 1.0, smoothstep(0.0, kind > 1.5 ? 0.45 : 0.6, u));
		if (!FRONT_FACING) { l *= 0.92 - 0.2 * vc.b; }
		// bound with a smooth gold edge: down both sides and round the tip
		float e = min((1.0 - abs(v)) * hw, (1.0 - u) * len);
		float fe = max(fwidth(e), 1e-5);
		smooth_g = 1.0 - smoothstep(0.0034 - fe, 0.0034 + fe, e);
		smooth_g *= (1.0 - smoothstep(0.003, 0.01, fe)) * (kind > 1.5 ? 0.65 : 1.0);
		float pl = 0.62 + 0.5 * min(sq_lamps(reflect(-vw, nw), 5.0), 1.0);
		l = mix(l, pl * mix(0.7, 1.05, u), smooth_g);
		// a soft shadow just inside the binding, so neighbours part
		l *= 1.0 - 0.18 * (1.0 - smoothstep(0.004, 0.012, e)) * (1.0 - smooth_g);
	}
	vec3 c = pow(clamp(sq_gold(l), 0.0, 1.0), vec3(2.2));
	ALBEDO = c;
	METALLIC = 0.45;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	EMISSION = c * 0.16;
}
"""
