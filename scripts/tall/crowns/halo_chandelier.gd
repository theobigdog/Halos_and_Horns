# Chandelier: two gold rings, a laurel-worked one and a smaller one above it, joined by ten scrolling arms that run on out
# under the big ring and curl up to hold a drip pan and a lit ivory candle each. Swags of cut crystal hang from arm to arm,
# with a long pendant under each arm and a shorter one between. The flames sway, the crystal glints, and the whole of it swings
# a little from a ceiling nobody sees, the pendants after it. Every 15 s (ROOM, from TIME) a draft runs round and blows the candles
# out one by one, a wisp of smoke over each; only the last holds on. Then that flame picks itself up, hops from wick to wick,
# lights them all again and goes home.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_chandelier"
const CROWN_LABEL := "Chandelier"

const R := 0.158               # the big ring
const R2 := 0.103              # the small one, and how far it stands above the big one
const UP2 := 0.03
const N := 10
const TILT := -0.11            # (it hangs, so it leans less than other halos)
const CUP := Vector2(0.1835, 0.0095)      # where an arm ends: out from the middle, up
const FLAME := 0.027

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("ChandelierHalo", hull, 0.115, TILT)
	h[0].set_meta("card_time", 3.4)      # (every candle lit)
	C.put(h[1], "Gold", _mesh("gold"), C.mat("chandelier_gold", ROOM + HANGS + GOLD, {}))
	C.put(h[1], "Candles", _mesh("candles"), C.mat("chandelier_wax", ROOM + HANGS + WAX, {"ivory": "#efe3c4", "shade": "#c9a878", "warm": "#ffb45a"}))
	C.put(h[1], "Crystal", _mesh("crystal"), C.mat("chandelier_crystal", ROOM + CRYSTAL, {"deep": "#3d5378", "mid": "#9db6d6", "clear": "#f2f8ff", "warm": "#ffc873"},
			"diffuse_burley, depth_draw_always")).extra_cull_margin = 0.02
	var wicks := PackedVector3Array()
	for i in N:
		wicks.append(_wick_top(i))
	C.put(h[1], "Flames", _mesh("flames"), C.mat("chandelier_flame", ROOM + LEAP + _with(C.FLAME, [
			["VERTEX.y += t * h * 0.07 * sin(TIME * 2.2 + a * 3.0);", "VERTEX.y += t * h * 0.07 * sin(TIME * 2.2 + a * 3.0);\n" + FLAME_ACT],
			["ALPHA = ", "ALBEDO = mix(vec3(0.3, 0.29, 0.3), ALBEDO, lit_);\n\tALPHA = mix(0.42 * smoothstep(0.1, 0.9, face) * (1.0 - t) * smoke_, 1.0, lit_) * "]]),
			{"h": FLAME, "rim": "#ff6a12", "body": "#ffb436", "core": "#fff2bd", "root": "#3f55e0", "wicks": wicks}, "unshaded, shadows_disabled, depth_draw_never")).extra_cull_margin = 0.08
	C.put(h[1], "Glow", _mesh("glow"), C.mat("chandelier_glow", ROOM + LEAP + _with(C.GLOW, [
			["	VERTEX += (right", "	int i = int(vc.b * 10.0 + 0.5);\n	VERTEX += leap(i);\n	hang(VERTEX, none);\n	VERTEX += (right"],
			["	mat3 inv =", "	vec3 none = vec3(0.0);\n	mat3 inv ="],
			["bright = vc.g *", "bright = burn(int(vc.b * 10.0 + 0.5)) * vc.g *"]]),
			{"tint": "#ffac3a", "core": "#ffe6a8", "breathe": 0.14, "wicks": wicks}, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.1
	return h[0]


static func _with(code: String, swaps: Array) -> String:
	code = code.replace("\r", "")
	for s: Array in swaps:
		code = code.replace(s[0], s[1])
	return code


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"gold":
				_gold(b)
			"candles":
				for i in N:
					_candle(b, i)
			"crystal":
				_crystal(b)
			"flames":
				for i in N:
					var from: int = b.v.size()
					C.flame(b, _wick_top(i), FLAME * lerpf(0.88, 1.08, K.hash1(i * 2.3 + 5.0)), K.hash1(i * 4.1))
					for v in range(from, b.v.size()):
						b.col[v].b = i / 10.0      # (which candle's it is)
			"glow":
				for i in N:
					var from: int = b.v.size()
					C.glow(b, _wick_top(i) + Vector3(0, FLAME * 0.42, 0), 0.034, K.hash1(i * 4.1), 0.8)
					for v in range(from, b.v.size()):
						b.col[v].b = i / 10.0
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func _angle(i: float) -> float:
	return TAU * (i + 0.5) / N + PI / 2


# A point in the upright plane at angle a: q.x out from the middle, q.y up.
static func _at(a: float, q: Vector2) -> Vector3:
	return C.radial(a) * q.x + Vector3(0, q.y, 0)


# ---------------- gold ----------------

# A molding run round in a ring: `prof` its closed section (out, up) round the ring's own radius. UV.x round the ring.
static func _molding(b, rr: float, y: float, prof: Array, segs: int, part: float) -> void:
	var rows := []
	var uvs := []
	for i in prof.size() + 1:
		var q: Vector2 = prof[i % prof.size()]
		var row := []
		var uvr := []
		for j in segs + 1:
			row.append(_at(TAU * j / segs, Vector2(rr + q.x, y + q.y)))
			uvr.append(Vector2(float(j) / segs, float(i) / prof.size()))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color.WHITE, part)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * rr - Vector3(0, y, 0), false, uvs)


static func _gold(b) -> void:
	# the big ring: a rounded belly between two beaded rims
	_molding(b, R, 0.0, [Vector2(0.0084, 0), Vector2(0.0066, 0.0052), Vector2(0.0088, 0.0074), Vector2(0.0056, 0.0104), Vector2(-0.0036, 0.0092),
			Vector2(-0.0062, 0.0), Vector2(-0.0036, -0.0092), Vector2(0.0056, -0.0104), Vector2(0.0088, -0.0074), Vector2(0.0066, -0.0052)], 52, 1.0)
	_molding(b, R2, UP2, [Vector2(0.0052, 0), Vector2(0.0036, 0.0046), Vector2(-0.002, 0.0056), Vector2(-0.0048, 0.0), Vector2(-0.002, -0.0056), Vector2(0.0036, -0.0046)], 40, 2.0)
	for i in N:
		var a := _angle(i)
		var side := C.around(a)
		var path := func(pts: Array) -> Array:
			var out := []
			for q: Vector2 in pts:
				out.append(_at(a, q))
			return out
		# the arm: a volute over the small ring, down under the big one and up to the cup
		C.stem(b, _even(path.call([Vector2(0.1125, 0.0455), Vector2(0.1085, 0.0515), Vector2(0.1015, 0.0505), Vector2(0.0975, 0.043), Vector2(0.1005, 0.0335), Vector2(0.1115, 0.0225),
				Vector2(0.1265, 0.0095), Vector2(0.142, -0.0045), Vector2(0.158, -0.0132), Vector2(0.1735, -0.0115), Vector2(0.182, -0.0015), CUP]), 15), 15, 5,
				func(t: float) -> float: return lerpf(0.0024, 0.0039, smoothstep(0.1, 0.55, t)) + 0.0014 * smoothstep(0.07, 0.0, t), Color.WHITE, 0.0, Callable(), side)
		# the scroll that springs off it outside, below the cup
		C.stem(b, _even(path.call([Vector2(0.169, -0.0128), Vector2(0.1815, -0.0165), Vector2(0.1945, -0.0115), Vector2(0.1985, -0.0005), Vector2(0.1935, 0.0045), Vector2(0.1895, 0.0005)]), 9), 9, 5,
				func(t: float) -> float: return lerpf(0.0033, 0.0018, t) + 0.0014 * smoothstep(0.85, 1.0, t), Color.WHITE, 0.0, Callable(), side)
		# the drip pan with its raised edge, a stem and the cup
		_lathe(b, _at(a, CUP - Vector2(0, 0.002)), [[0.003, 0.0], [0.0136, 0.0044], [0.0146, 0.0068], [0.0062, 0.0046], [0.0056, 0.0078], [0.0084, 0.0148]], 7, 3.0)


# n + 1 points along a curve through `pts`, close together where it bends (a scroll stays round, a straight run costs little).
static func _even(pts: Array, n: int) -> Array:
	var fine: Array = K.spline(pts, 120)
	var cost := [0.0]
	for i in range(1, fine.size()):
		var a: Vector3 = (fine[i] as Vector3) - (fine[i - 1] as Vector3)
		var c: Vector3 = (fine[mini(i + 1, fine.size() - 1)] as Vector3) - (fine[mini(i, fine.size() - 2)] as Vector3)
		cost.append(float(cost[i - 1]) + a.length() / 0.03 + a.angle_to(c) / 0.6)
	var out := []
	var k := 0
	for j in n + 1:
		while k < fine.size() - 1 and float(cost[k]) < float(cost[-1]) * j / n - 1e-6:
			k += 1
		out.append(fine[k])
	return out


# Turned metal standing on p: rows of [radius, height].
static func _lathe(b, p: Vector3, prof: Array, sides: int, part: float) -> void:
	var rows := []
	for r: Array in prof:
		var row := []
		for j in sides:
			row.append(p + C.radial(TAU * j / sides) * float(r[0]) + Vector3(0, r[1], 0))
		rows.append(row)
	b.group()
	b.paint(Color.WHITE, part)
	# (which way is out: away from the profile's own line, taken from its slope)
	var n := sides
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], Vector2(float(j) / n, float(i) / (rows.size() - 1)))
	for i in rows.size() - 1:
		var dr: float = float(prof[i + 1][0]) - float(prof[i][0])
		var dy: float = float(prof[i + 1][1]) - float(prof[i][1])
		for j in n:
			var j2 := (j + 1) % n
			var out: Vector3 = C.radial(TAU * (j + 0.5) / n) * dy - Vector3(0, dr, 0)
			b.tri(base + i * n + j, base + i * n + j2, base + (i + 1) * n + j2, out)
			b.tri(base + i * n + j, base + (i + 1) * n + j2, base + (i + 1) * n + j, out)


# ---------------- candles ----------------

static func _tall(i: int) -> float:
	return [0.045, 0.052, 0.041, 0.055, 0.047, 0.05, 0.039, 0.053, 0.043, 0.049][i]


static func _wick_top(i: int) -> Vector3:
	return _at(_angle(i), CUP + Vector2(0, 0.0125 + _tall(i) + 0.0035))


# A candle in its cup: wax run down it in two or three places, a soft melted top, a black wick.
static func _candle(b, i: int) -> void:
	var foot := _at(_angle(i), CUP + Vector2(0, 0.0125))
	var h := _tall(i)
	var rings := []
	var uv2s := []
	var sides := 8
	for q: Array in [[0.0, 1.0], [0.3, 1.0], [0.55, 1.0], [0.8, 1.0], [0.965, 1.05], [1.0, 0.85], [0.965, 0.45]]:
		var t: float = q[0]
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var out := 0.0
			for m in 3:
				var c := TAU * (m + 0.55 * K.hash1(i * 3.3 + m * 1.7)) / 3.0
				var low := lerpf(0.08, 0.78, K.hash1(i * 5.9 + m * 2.3))       # how far down this run got
				var d := absf(angle_difference(a, c))
				out = maxf(out, 0.003 * smoothstep(0.62, 0.1, d) * smoothstep(low - 0.14, low + 0.04, t) * (1.0 + 0.5 * smoothstep(0.3, 0.0, absf(t - low - 0.08))))
			ring.append(foot + C.radial(a) * (0.0062 * float(q[1]) + out * float(q[1])) + Vector3(0, h * t + 0.0016 * sin(a * 2.0 + i) * smoothstep(0.8, 1.0, t), 0))
		rings.append(ring)
		uv2s.append(Vector2(t, K.hash1(i * 1.9)))
	# (color: which way round it is and which candle, for the finer runs the shader adds)
	b.group()
	var first: int = b.v.size()
	b.tube(rings, false, uv2s)
	for j in sides * rings.size():
		var a := TAU * (j % sides) / sides
		b.col[first + j] = Color(0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a), i / 10.0)
		b.part[first + j] = 0.0
	b.paint(Color(0.5, 0.5, i / 10.0), 0.0)
	var mid: int = b.add(foot + Vector3(0, h * 0.965, 0), Vector2.ZERO, Vector2(0.965, 0))
	for j in sides:
		b.tri(mid, first + (rings.size() - 1) * sides + j, first + (rings.size() - 1) * sides + (j + 1) % sides, Vector3.UP)
	b.group()
	b.paint(Color.WHITE, 1.0)
	var top := foot + Vector3(0, h * 0.95, 0)
	b.round_tube([top, top + Vector3(0, 0.005, 0), top + Vector3(0.0009, 0.0085, 0)], Vector3(0, 0, 1), 3, func(_t: float) -> float: return 0.0009)


# ---------------- crystal ----------------

# A cut stone hung from p along `down`: `prof` rows of [how far along, radius], flat facets between them, each with its own
# corners (UV: across and along the facet; UV2.x: 1 where it runs to a point). Color: the facet's number, sway, phase.
static func _cut(b, p: Vector3, down: Vector3, prof: Array, sides: int, turn: float, hang: float, ph: float) -> void:
	var u := down.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var w := down.cross(u).normalized()
	for i in prof.size() - 1:
		for j in sides:
			var q := []
			for e: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var a := turn + TAU * (j + e.y) / sides
				q.append(p + down * float(prof[i + e.x][0]) + (u * cos(a) + w * sin(a)) * float(prof[i + e.x][1]))
			var mid := p + down * (float(prof[i][0]) + float(prof[i + 1][0])) * 0.5
			var out: Vector3 = ((q[0] as Vector3) + q[1] + q[2] + q[3]) * 0.25 - mid
			b.group()
			b.paint(Color(K.hash1(b.v.size() * 0.37 + 1.0), hang, ph), 0.0)
			if float(prof[i][1]) == 0.0:
				b.tri(b.add(q[0], Vector2(0.5, 1), Vector2(1, 0)), b.add(q[2], Vector2(1, 0), Vector2(1, 0)), b.add(q[3], Vector2(0, 0), Vector2(1, 0)), out)
			elif float(prof[i + 1][1]) == 0.0:
				b.tri(b.add(q[0], Vector2(0, 0), Vector2(1, 0)), b.add(q[1], Vector2(1, 0), Vector2(1, 0)), b.add(q[2], Vector2(0.5, 1), Vector2(1, 0)), out)
			else:
				var v := [b.add(q[0], Vector2(0, 0)), b.add(q[1], Vector2(1, 0)), b.add(q[2], Vector2(1, 1)), b.add(q[3], Vector2(0, 1))]
				b.tri(v[0], v[1], v[2], out)
				b.tri(v[0], v[2], v[3], out)


static func _bead(b, p: Vector3, down: Vector3, len: float, r: float, sides: int, turn: float, hang: float, ph: float) -> void:
	_cut(b, p, down, [[0.0, 0.0], [len * 0.5, r], [len, 0.0]], sides, turn, hang, ph)


static func _crystal(b) -> void:
	# straight down in the world, though the halo leans
	var down := Basis(Vector3.RIGHT, -TILT) * Vector3.DOWN
	for i in N:
		var a0 := _angle(i)
		var a1 := _angle(i + 1.0)
		# a swag from this arm to the next: beads end to end on a hanging curve, bigger toward its middle
		var line := []
		for j in 11:
			var t := j / 10.0
			var s := 1.0 - pow(t * 2.0 - 1.0, 2.0)
			line.append(_at(lerpf(a0, a1, t), Vector2(R + 0.0035 + 0.002 * s, -0.0155)) + down * 0.022 * s)
		for j in 10:
			var p: Vector3 = line[j]
			var q: Vector3 = line[j + 1]
			var big := lerpf(0.0042, 0.0058, sin(PI * (j + 0.5) / 10.0))
			_bead(b, p, (q - p).normalized(), p.distance_to(q) * 1.12, big, 5, K.hash1(i * 12.0 + j) * TAU, 0.0, K.hash1(i + 0.3))
		# the long pendant under the arm
		var ph := K.hash1(i * 6.1 + 0.9)
		var at := _at(a0, Vector2(R + 0.004, -0.0165))
		var y := 0.0
		for r: float in [0.0036, 0.0044, 0.0036]:
			_bead(b, at + down * y, down, r * 2.1, r, 6, y * 90.0 + i, y / 0.08, ph)
			y += r * 2.1
		_drop(b, at + down * y, down, 1.12, i * 0.7, y / 0.08, ph)
		# and the shorter one from the middle of the swag
		at = line[5] + down * 0.003
		ph = K.hash1(i * 8.3 + 0.4)
		_bead(b, at, down, 0.0076, 0.0036, 6, i * 0.9, 0.02, ph)
		_drop(b, at + down * 0.0076, down, 0.86, i * 0.5, 0.08, ph)


# The pear-shaped drop at a pendant's end.
static func _drop(b, p: Vector3, down: Vector3, k: float, turn: float, hang: float, ph: float) -> void:
	_cut(b, p, down, [[0.0, 0.0], [0.009 * k, 0.0032 * k], [0.0165 * k, 0.0062 * k], [0.0205 * k, 0.0054 * k], [0.0255 * k, 0.0]], 6, turn, hang + 0.1, ph)


# ---------------- shaders ----------------

# What goes on with the candles, for every shader here: 15 s round, four times a minute. Candle 9 is the one that never goes out.
const ROOM := """
const float HOP = 0.42;
float round_() { return mod(TIME, 15.0); }
// how brightly candle i burns, 0 .. 1, a little more as it catches
float burn(int i) {
	float t = round_();
	float out_ = 5.0 + 0.15 * float(i);
	float again = 7.6 + HOP * float(i + 1);
	if (i > 8) {
		return 1.0 - 0.6 * smoothstep(out_, out_ + 0.15, t) * (1.0 - smoothstep(6.9, 7.4, t));
	}
	float b = 1.0 - smoothstep(out_ + 0.08, out_ + 0.24, t) + smoothstep(again, again + 0.1, t);
	return b + 0.55 * smoothstep(again, again + 0.12, t) * (1.0 - smoothstep(again + 0.15, again + 0.7, t));
}
// it hangs from a point over it, and swings
void hang(inout vec3 v, inout vec3 n) {
	float x = 0.055 * sin(TIME * TAU / 3.75) + 0.05 * smoothstep(4.9, 5.4, round_()) * (1.0 - smoothstep(6.0, 9.5, round_())) * sin(TIME * TAU / 1.875);
	float z = 0.045 * sin(TIME * TAU / 5.0 + 1.0);
	vec3 p = vec3(0.0, 0.22, 0.0);
	mat3 m = mat3(vec3(cos(z), sin(z), 0.0), vec3(-sin(z), cos(z), 0.0), vec3(0.0, 0.0, 1.0)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(x), sin(x)), vec3(0.0, -sin(x), cos(x)));
	v = m * (v - p) + p;
	n = m * n;
}
"""

const HANGS := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	hang(VERTEX, NORMAL);
}
"""

# The last flame's way round: wick to wick in little leaps, and home.
const LEAP := """
uniform vec3 wicks[10];
varying float lit_;
varying float smoke_;
vec3 leap(int i) {
	if (i < 9) {
		return vec3(0.0);
	}
	float n = clamp((round_() - 7.6) / HOP, 0.0, 9.9999);
	int k = int(n);
	float f = smoothstep(0.18, 0.95, fract(n));
	vec3 from = wicks[(k + 9) % 10];
	vec3 to = wicks[k];
	return mix(from, to, f) + vec3(0.0, 0.05 * 4.0 * f * (1.0 - f), 0.0) * step(0.0001, n) * step(n, 9.999) - wicks[9];
}
"""

# (in the flames' own vertex(), after their swaying)
const FLAME_ACT := """
	int i = int(vc.b * 10.0 + 0.5);
	float b = burn(i);
	lit_ = clamp(b * 1.6, 0.0, 1.0);
	vec3 foot = wicks[i];
	float out_ = 5.0 + 0.15 * float(i);
	float gone = round_() - out_ - 0.16;
	// the draft: it leans over along the ring, then goes out, and a wisp of smoke climbs from the wick
	vec3 along = normalize(vec3(-foot.z, 0.0, foot.x));
	VERTEX += along * t * t * h * 1.1 * smoothstep(-0.55, -0.1, gone) * (1.0 - smoothstep(0.0, 0.3, gone));
	float smoke = i < 9 ? smoothstep(0.0, 0.1, gone) * (1.0 - smoothstep(0.3, 1.9, gone)) : 0.0;
	smoke_ = smoke;
	float grow = mix(b, 1.0, smoke);
	vec3 q = VERTEX - foot;
	q.y *= grow * mix(1.0, 1.0 + 2.2 * clamp(gone / 1.6, 0.0, 1.0), smoke);
	q.xz *= grow * mix(1.0, 0.55, smoke);
	q.x += smoke * t * h * 0.35 * sin(t * 7.0 - TIME * 4.0);
	// (hopping, it stretches on the way and squats where it lands)
	if (i > 8) {
		float n = clamp((round_() - 7.6) / HOP, 0.0, 9.9999);
		float f = fract(n) * step(0.0001, n) * step(n, 9.999);
		float up_ = sin(PI * smoothstep(0.18, 0.95, f));
		q *= vec3(1.0 - 0.2 * up_, 1.0 + 0.5 * up_ - 0.35 * smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.1, 0.2, f)), 1.0 - 0.2 * up_) * mix(1.0, 1.35, smoothstep(0.0, 0.3, n) * (1.0 - smoothstep(9.6, 9.99, n)));
	}
	VERTEX = foot + q + leap(i);
	hang(VERTEX, NORMAL);
"""

const GOLD := """
void fragment() {
	float h = 0.0;
	float dark = 0.0;
	if (pt > 0.5 && pt < 1.5) {
		// the belly: laurel leaves lying one over the next, a rib down each; the rims: a row of beads
		float out_ = length(rp.xz) - 0.158;
		float y = rp.y / 0.0052;
		float side = smoothstep(-0.0005, 0.0005, out_);
		float s = UV.x * 44.0;
		float k = fract(s);
		float up = abs(y);
		float leaf = 1.0 - smoothstep(0.75, 1.0, up / max(0.98 * pow(max(sin(PI * (0.12 + 0.88 * k)), 0.0), 0.65), 0.05));
		float rib = smoothstep(0.16, 0.04, up);
		float vein = 0.5 + 0.5 * cos((k * 2.2 + up * 0.9) * TAU * 1.5);
		float body = leaf * (0.5 + 0.5 * k) + rib * 0.2;
		float on = side * step(up, 1.0);
		float edge = smoothstep(0.24, 0.0, abs(abs(rp.y) - 0.0076) / 0.0076);
		float bk = UV.x * 132.0;
		float fade = clamp(1.5 - fwidth(bk) * 2.2, 0.0, 1.0);
		float bead = sqrt(max(1.0 - pow(abs(fract(bk) - 0.5) * 2.1, 2.0), 0.0));
		bead = mix(0.6, bead, fade);
		float rim = side * edge;
		h = mix(0.0, body * 0.0009, on) + rim * bead * 0.0013;
		dark = on * ((1.0 - leaf) * 0.75 + leaf * 0.22 * (1.0 - vein)) + rim * (1.0 - bead) * 0.6;
		// the inside: reeded, two lines cut round it
		float reed = abs(sin(UV.x * PI * 96.0));
		reed = mix(0.65, reed, clamp(1.5 - fwidth(UV.x) * 96.0 * 2.2, 0.0, 1.0)) * smoothstep(0.62, 0.5, abs(rp.y) / 0.0092);
		float cut = smoothstep(0.1, 0.03, abs(abs(rp.y) / 0.0092 - 0.72));
		h += (1.0 - side) * (reed * 0.0008 - cut * 0.0006);
		dark += (1.0 - side) * (0.4 * cut + 0.25 * (1.0 - reed) * smoothstep(0.62, 0.5, abs(rp.y) / 0.0092));
	} else if (pt > 1.5 && pt < 2.5) {
		// the small ring: twisted like a cord
		float tw = UV.x * 80.0 + UV.y * 2.0;
		float cord = abs(sin(tw * PI));
		cord = mix(0.65, cord, clamp(1.5 - fwidth(tw) * 2.0, 0.0, 1.0));
		h = cord * 0.0012;
		dark = (1.0 - cord) * 0.5;
	} else if (pt > 2.5) {
		// the pan's edge and the cup: flutes
		float fl = abs(sin(UV.x * PI * 14.0));
		h = fl * 0.0005;
		dark = (1.0 - fl) * 0.25;
	}
	NORMAL = relief(VERTEX, NORMAL, h);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = gilt(rr) * (1.0 - 0.6 * dark);
	c = mix(c, c * vec3(0.9, 0.72, 0.5), 0.35 * n3(rp * 240.0) * n3(rp * 60.0));
	ALBEDO = lin(c);
	METALLIC = 0.35;
	ROUGHNESS = 0.28;
	EMISSION = lin(c) * 0.12;
}
"""

const WAX := """
uniform vec3 ivory; uniform vec3 shade; uniform vec3 warm;
void fragment() {
	float t = UV2.x;
	vec3 c;
	if (pt > 0.5) {
		c = mix(vec3(0.05, 0.04, 0.04), vec3(0.9, 0.35, 0.1), smoothstep(0.75, 1.0, UV.y) * 0.6);
		ROUGHNESS = 0.9;
		EMISSION = lin(c) * 0.3;
	} else {
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float mott = n3(rp * 160.0) * 0.6 + n3(rp * 420.0) * 0.4;
		// thin runs of wax down the side, each stopping in a bead
		float a = atan(vc.g - 0.5, vc.r - 0.5);
		float run = 0.0;
		for (int m = 0; m < 5; m++) {
			ivec3 id = ivec3(int(vc.b * 10.0 + 0.5), m, 3);
			float at = (float(m) + 0.7 * rnd(id)) / 5.0 * TAU;
			float d = abs(mod(a - at + PI, TAU) - PI);
			float low = mix(0.1, 0.85, rnd(id + ivec3(0, 0, 1)));
			float bead = smoothstep(0.1, 0.0, abs(t - low - 0.05));
			run = max(run, smoothstep(0.34 + 0.12 * bead, 0.08, d) * smoothstep(low - 0.03, low + 0.03, t) * (0.7 + 0.5 * bead));
		}
		run *= 1.0 - smoothstep(0.95, 0.99, t);
		NORMAL = relief(VERTEX, NORMAL, run * 0.0011 + mott * 0.00025);
		face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c = mix(shade, ivory, 0.35 + 0.65 * smoothstep(0.1, 0.8, face)) * (0.9 + 0.14 * mott + 0.05 * run);
		// the flame shines down through the top of it (while it burns)
		float lit = pow(clamp(t, 0.0, 1.0), 4.0) * min(burn(int(vc.b * 10.0 + 0.5)), 1.2);
		c = mix(c, warm, 0.3 * lit);
		EMISSION = lin(c) * 0.14 + lin(warm) * lit * 0.55;
		ROUGHNESS = 0.36;
		SPECULAR = 0.5;
	}
	ALBEDO = lin(c);
}
"""

const CRYSTAL := """
uniform vec3 deep; uniform vec3 mid; uniform vec3 clear; uniform vec3 warm;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	// the pendants stir on their hooks, and swing on after the rest
	VERTEX.x += vc.g * 0.0065 * sin(TIME * TAU / 5.0 + vc.b * TAU);
	VERTEX.z += vc.g * 0.0065 * sin(TIME * TAU / 3.75 - 0.9 + vc.b * TAU * 0.5);
	hang(VERTEX, NORMAL);
}
void fragment() {
	// every facet throws back a different piece of the room: dark, pale or white, changing as you walk by
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float room = n3(rr * 2.3 + vc.r * 17.0);
	float lit = room * 0.75 + 0.25 * smoothstep(-0.5, 0.9, rr.y) + 0.22 * (UV.y - 0.5) * (vc.r - 0.3);
	vec3 c = mix(deep, mid, smoothstep(0.22, 0.5, lit));
	c = mix(c, clear, smoothstep(0.5, 0.72, lit));
	// a hint of the colors glass splits light into
	c += 0.06 * sin(vec3(0.0, 1.6, 3.4) + lit * 16.0 + vc.r * 6.0);
	// the cut edges catch the light
	float across = UV2.x > 0.5 ? min(UV.x - UV.y * 0.5, 1.0 - UV.y * 0.5 - UV.x) : min(UV.x, 1.0 - UV.x);
	float e = min(across, UV2.x > 0.5 ? UV.y : min(UV.y, 1.0 - UV.y));
	float edge = smoothstep(0.13, 0.03, e) * clamp(1.3 - fwidth(UV.x) * 2.5, 0.0, 1.0);
	c = mix(c, clear * 1.05, edge * 0.55);
	// here and there a facet finds a candle, slowly
	float glint = pow(0.5 + 0.5 * sin(TIME * 0.6 + vc.r * 43.0 + dot(rr, vec3(2.0, 1.0, 1.5)) * 2.0), 9.0) * smoothstep(0.35, 0.6, fract(vc.r * 7.3));
	float white = smoothstep(0.62, 0.8, lit);
	ALBEDO = lin(c) * 0.75;
	EMISSION = lin(c) * 0.16 + lin(clear) * white * 0.28 + lin(warm) * glint * 1.5;
	ALPHA = clamp(0.62 + 0.3 * smoothstep(0.4, 0.7, lit) + 0.3 * edge + glint, 0.0, 1.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
"""
