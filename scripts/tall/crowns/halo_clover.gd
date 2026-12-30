# Lucky clover: two thin gold rings with green vines wound round them, and fifteen big four-leaf clovers growing out all
# the way round, dew on their leaves, small three-leaf ones and white clover blossoms between. A ladybird sits on one leaf, and six
# plain gold coins hang underneath on links, turning so that they catch the light. The clovers nod.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_clover"
const CROWN_LABEL := "Lucky Clover"

const R := 0.154
const RING := 0.0036           # the lower ring's thickness (radius); the upper one is thinner
const TILT := -0.2
const BIG := 15                # four-leaf clovers
const SMALL := 13              # three-leaf ones
const COINS := 6
const HANG := 0.0125           # from the lower ring's middle down to the coin's eye
const COIN := 0.0128           # a coin's radius
# across a leaflet, from its middle to its side: how far round (0..1)
const COLS := [-1.0, -0.88, -0.64, -0.36, -0.13, 0.0, 0.13, 0.36, 0.64, 0.88, 1.0]
const FEW := [-1.0, -0.66, -0.2, 0.0, 0.2, 0.66, 1.0]
const WIDE := 0.70            # (radians) half the angle a leaflet spreads over

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("CloverHalo", hull, 0.082, TILT)
	h[0].set_meta("card_lift", 0.75)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	var nod := _roots() + _blooms() + NOD
	C.put(h[1], "Clover", _mesh("clover"), C.mat("clover", nod + LEAF, {"deep": "#07430f", "green": "#138020", "light": "#58b833", "pale": "#b9e89c", "stem": "#4f8f2c",
			"white": "#f0eee4", "pink": "#dfb0ba", "red": "#d3200f"}, "diffuse_burley, cull_disabled, alpha_to_coverage")).extra_cull_margin = 0.01
	C.put(h[1], "Gold", _mesh("gold"), C.mat("clover_gold", COINS_TURN + GOLD, {"dark": "#38200a", "up": _down() * -1.0})).extra_cull_margin = 0.02
	C.put(h[1], "Dew", _mesh("dew"), C.mat("clover_dew", nod + DEW, {"deep": "#0d5a1c", "light": "#c9f58c"}, "diffuse_burley, cull_disabled, alpha_to_coverage")).extra_cull_margin = 0.01
	return h[0]


static func _down() -> Vector3:
	return Basis(Vector3.RIGHT, -TILT) * Vector3.DOWN


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"clover":
				_vines(b)
				for k in BIG + SMALL:
					_clover(b, k)
				for i in 5:
					_blossom(b, i)
				_ladybird(b)
			"gold":
				C.torus(b, R, RING, 56, 5, Color.BLACK, 0.0)
				C.torus(b, R, 0.0027, 56, 4, Color.BLACK, 0.0, 1.0, _upper)
				for i in COINS:
					_coin(b, i)
			"dew":
				_dew(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# How the upper ring wanders over the lower one.
static func _upper(a: float) -> Vector2:
	return Vector2(0.0025 * sin(a * 3.0 + 0.6), 0.0145 + 0.0030 * cos(a * 3.0))


# ---------------- where the clovers grow ----------------

# Clover k (the big ones first): root the point on the rings it grows from, at its middle, n the way it faces, x and y across and up it, size its leaflets' length.
static func _place(k: int) -> Dictionary:
	var big := k < BIG
	var j := k if big else k - BIG
	var a: float
	var out: float
	var high: float
	var rise: float
	var size: float
	if big:
		a = PI * 0.5 + TAU * (j + 0.22 * (K.hash1(j * 3.7 + 0.2) - 0.5)) / BIG
		var up := j % 2 == 1
		out = (0.016 if up else 0.021) + 0.004 * K.hash1(j * 2.3)
		high = (0.0400 if up else 0.0085) + 0.007 * (K.hash1(j * 5.1 + 1.0) - 0.5)
		rise = (0.42 if up else 0.10) + 0.3 * (K.hash1(j * 7.3 + 2.0) - 0.5)
		size = lerpf(0.0285, 0.0340, K.hash1(j * 4.9 + 0.7))
	else:
		a = PI * 0.5 + TAU * (j + 0.5 + 0.3 * (K.hash1(j * 3.1 + 5.0) - 0.5)) / SMALL
		# (small ones inside the rings and below them, so it is green from there too)
		var inside := j % 3 != 0
		out = -0.0135 if inside else 0.012
		high = lerpf(0.004, 0.026, K.hash1(j * 2.7 + 3.0)) if inside else -0.0125
		rise = lerpf(0.3, 0.9, K.hash1(j * 6.1)) if inside else -0.35
		size = lerpf(0.0135, 0.0170, K.hash1(j * 8.3))
	var yaw := (K.hash1(k * 9.1 + 3.0) - 0.5) * 0.7
	var r := C.radial(a)
	var o := (r * cos(yaw) + C.around(a) * sin(yaw)) * (1.0 if out > 0.0 else -1.0)
	var n := (o * cos(rise) + Vector3.UP * sin(rise)).normalized()
	var x := Vector3.UP.cross(n).normalized()
	return {"a": a, "root": r * R + Vector3(0, 0.0145 if high > 0.02 else 0.004, 0), "at": r * (R + out) + Vector3(0, high, 0), "n": n, "x": x, "y": n.cross(x), "size": size,
			"turn": (PI * 0.25 if big else PI * 0.5) + (K.hash1(k * 1.9 + 7.0) - 0.5) * 0.6, "leaves": 4 if big else 3}


static func _roots() -> String:
	var s := []
	for k in BIG + SMALL:
		var p: Vector3 = _place(k)["root"]
		s.append("vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z])
	return "const vec3 ROOT[%d] = { %s };\n" % [s.size(), ", ".join(s)]


# How far a heart-shaped leaflet reaches at angle g off its middle line (its length is about 1): two round lobes with a notch between.
static func _reach(g: float) -> float:
	var c := Vector2(0.22, 0.70)
	var e := Vector2(sin(absf(g)), cos(g))
	return c.dot(e) + sqrt(maxf(0.0812 - pow(c.cross(e), 2.0), 0.0))


# A place on leaflet m of clover p: q across and along it (its own measure), a little `over` its face.
static func _on_leaf(p: Dictionary, m: int, q: Vector2, over := 0.0) -> Vector3:
	var g: float = float(p["turn"]) + TAU * m / int(p["leaves"])
	var ey: Vector3 = (p["x"] as Vector3) * cos(g) + (p["y"] as Vector3) * sin(g)
	var ex: Vector3 = ey.cross(p["n"])
	var lift := 0.30 * absf(q.x) + 0.26 * q.y - 0.30 * q.y * q.y + 0.05 * sin(m * 2.1 + float(p["a"]) * 5.0) * q.y
	return (p["at"] as Vector3) + (ex * q.x + ey * q.y + (p["n"] as Vector3) * (lift + over)) * float(p["size"])


static func _clover(b, k: int) -> void:
	var p := _place(k)
	var own := K.hash1(k * 6.7 + 0.3)
	# the stalk
	var root: Vector3 = p["root"]
	var at: Vector3 = p["at"]
	var bow := C.radial(p["a"]) * (at - root).length() * 0.3 - (p["n"] as Vector3) * 0.004
	var thick := 0.0014 if k < BIG else 0.0010
	b.group()
	b.paint(Color(k / 32.0, own, 0), 1.0)
	b.round_tube([root, root.lerp(at, 0.5) + bow * 0.7, at], Vector3(0.1, 0.2, 1), 4, func(_t: float) -> float: return thick, false)
	# its leaflets
	for m in int(p["leaves"]):
		b.group()
		b.paint(Color(k / 32.0, own, K.hash1(k * 3.3 + m * 1.7)), 0.0)
		var mid: int = b.add(_on_leaf(p, m, Vector2.ZERO), Vector2.ZERO, Vector2(0, m))
		var rows := []
		var cols: Array = COLS if k < BIG else FEW
		for u: float in ([0.56, 1.05] if k < BIG else [0.55, 1.07]):     # (a little past its edge, which the shader cuts smooth)
			var row := []
			for v: float in cols:
				var g := v * WIDE
				var q := Vector2(sin(g), cos(g)) * _reach(g) * u
				row.append(b.add(_on_leaf(p, m, q), q, Vector2(u, m)))
			rows.append(row)
		for j in cols.size() - 1:
			b.tri(mid, rows[0][j], rows[0][j + 1], p["n"])
			for i in rows.size() - 1:
				b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], p["n"])
				b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j], p["n"])


# ---------------- vines, blossoms, the ladybird ----------------

static func _vines(b) -> void:
	for s in 2:
		var path := []
		var segs := 88
		for j in segs + 1:
			var a := TAU * j / segs
			var g := a * (5.0 if s == 0 else 7.0) + 0.5 * sin(a * 3.0 + s) + s * 2.0
			var fat := 1.0 + 0.16 * sin(a * 5.0 + s * 2.0)
			path.append(C.radial(a) * (R + cos(g) * 0.0072 * fat) + Vector3(0, 0.0070 + sin(g) * 0.0128 * fat, 0))
		b.group()
		b.paint(Color(0.99, K.hash1(s * 3.0), 0), 1.0)
		b.round_tube(path, Vector3.UP, 4, func(t: float) -> float: return (0.0019 if s == 0 else 0.0015) * (1.0 + 0.12 * sin(t * TAU * 21.0)), false)
	# tendrils curling away from them
	for i in 6:
		var a := PI * 0.5 + TAU * (i + 0.3 + 0.4 * K.hash1(i * 4.3)) / 6.0
		var sd := 1.0 if i % 2 == 0 else -1.0
		var o := (C.radial(a) + C.around(a) * sd * 0.5).normalized()
		var t := C.around(a) * sd
		var up := Vector3.UP * (1.0 if i % 3 != 0 else -0.8)
		var p := C.radial(a) * (R + 0.004) + Vector3(0, 0.009, 0)
		var pts := [p, p + o * 0.010 + up * 0.007, p + o * 0.015 + up * 0.018 + t * 0.003]
		var mid := p + o * 0.014 + up * 0.0245 + t * 0.0085
		for q in 8:
			var g := PI + 0.2 - q * 0.95
			pts.append(mid + (t * cos(g) + up * sin(g)) * lerpf(0.0062, 0.0020, q / 7.0))
		b.group()
		b.paint(Color(0.99, 0.9, 0), 1.0)
		b.round_tube(K.spline(pts, 13), C.radial(a), 3, func(t_: float) -> float: return lerpf(0.0012, 0.0008, t_), false)


static func _bloom_angle(i: int) -> float:
	return PI * 0.5 + TAU * (i * 3 + 1.5) / BIG


# The middle of blossom i, and all of them for the shader (each is lit as one round head).
static func _bloom(i: int) -> Vector3:
	var a := _bloom_angle(i)
	return C.radial(a) * R + Vector3(0, 0.008, 0) + (C.radial(a) * (0.75 if i % 2 == 0 else -0.45) + Vector3.UP * 0.9).normalized() * 0.0275


static func _blooms() -> String:
	var s := []
	for i in 5:
		var p := _bloom(i)
		s.append("vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z])
	return "const vec3 BLOOM[%d] = { %s };\n" % [s.size(), ", ".join(s)]


# A white clover's blossom: a round head of little curved florets, the lowest ones fading pink and hanging.
static func _blossom(b, i: int) -> void:
	var a := _bloom_angle(i)
	var c := _bloom(i)
	var root := C.radial(a) * R + Vector3(0, 0.008, 0)
	var n := (c - root).normalized()
	var e1 := n.cross(C.around(a)).normalized()
	var e2 := n.cross(e1)
	b.group()
	b.paint(Color(0.99, 0.5, 0), 1.0)
	b.round_tube([root, root.lerp(c, 0.5) + C.radial(a) * 0.002, c], C.around(a), 4, func(_t: float) -> float: return 0.0014, false)
	b.group()
	b.blob(c, 4, 6, func(d: Vector3) -> Vector3: return d * 0.0062)
	var count := 38
	for q in count:
		# (evenly spread over the head, from the top down)
		var y := 1.0 - 1.72 * (q + 0.5) / count
		var g := q * 2.39996
		var d := (n * y + (e1 * cos(g) + e2 * sin(g)) * sqrt(1.0 - y * y)).normalized()
		var side := d.cross(n)
		side = side.normalized() if side.length() > 0.05 else e1
		var lift := side.cross(d) * -1.0
		if lift.dot(n) < 0.0:
			lift = -lift
		var hangs := smoothstep(-0.25, -0.7, y)
		var long := lerpf(0.0080, 0.0095, K.hash1(q * 3.3 + i))
		var tint := Color(0.90 + i * 0.02, hangs, K.hash1(q * 1.7 + i * 5.0))
		C.sheet(b, 2, 1, func(u: float, v: float) -> Vector3:
			var x := v * 2.0 - 1.0
			return c + d * (0.0040 + long * u * (1.0 - 0.3 * hangs)) + lift * (0.0042 * u * u * (1.0 - 2.4 * hangs)) + side * x * 0.0029 * [0.6, 1.1, 0.55][int(roundf(u * 2.0))],
				tint, 2.0)


# She sits on a leaflet of the clover beside the front one, and nods with it.
static func _ladybird(b) -> void:
	var k := BIG - 1
	var p := _place(k)
	var m := 0
	var best := -9.0
	for q in 4:
		var y := _on_leaf(p, q, Vector2(0, 0.6)).y
		if y > best:
			best = y
			m = q
	var c := _on_leaf(p, m, Vector2(0.24, 0.62), 0.01)
	var y := (_on_leaf(p, m, Vector2(0.27, 0.75)) - _on_leaf(p, m, Vector2(0.21, 0.5))).normalized()
	var x := (_on_leaf(p, m, Vector2(0.34, 0.62)) - _on_leaf(p, m, Vector2(0.14, 0.62))).normalized()
	var n := x.cross(y).normalized()
	x = y.cross(n)
	for part in 2:
		var rows := []
		var uvs := []
		var at := c + (Vector3.ZERO if part == 0 else y * 0.0060)
		var size := Vector3(0.0050, 0.0060, 0.0044) if part == 0 else Vector3(0.0029, 0.0022, 0.0026)
		for r: Vector2 in ([Vector2(1.0, 0.0), Vector2(0.93, 0.4), Vector2(0.68, 0.75), Vector2(0.35, 0.95), Vector2(0.001, 1.0)] if part == 0 else [Vector2(1.0, 0.0), Vector2(0.75, 0.7), Vector2(0.001, 1.0)]):
			var row := []
			var uvr := []
			for j in 13:
				var g := TAU * j / 12.0
				row.append(at + x * cos(g) * size.x * r.x + y * sin(g) * size.y * r.x + n * size.z * r.y)
				uvr.append(Vector2(cos(g), sin(g)) * r.x)
			rows.append(row)
			uvs.append(uvr)
		b.group()
		b.paint(Color(k / 32.0, 0, 0), 3.0 + part)
		b.grid(rows, func(q: Vector3) -> Vector3: return q - at + n * 0.001, false, uvs)


# ---------------- coins ----------------

static func _coin_angle(i: int) -> float:
	return PI * 0.5 + TAU * (i + 0.5) / COINS


# A coin on its link, hanging from the lower ring; built facing out, the shader turns it. UV where on its face (-1..1).
static func _coin(b, i: int) -> void:
	var a := _coin_angle(i)
	var up := _down() * -1.0
	var side := (C.around(a) - up * C.around(a).dot(up)).normalized()
	var out := side.cross(up)
	if out.dot(C.radial(a)) < 0.0:
		out = -out
	var ring := C.radial(a) * R
	var hoop := func(c: Vector3, ex: Vector3, ey: Vector3, r: Vector2, thick: float, sides: int) -> void:
		var rings := []
		for j in sides + 1:
			var g := TAU * j / sides
			var d := ex * cos(g) * r.x + ey * sin(g) * r.y
			var o := (ex * cos(g) + ey * sin(g)).normalized()
			var z := ex.cross(ey)
			var row := []
			for q in 3:
				var h := TAU * (q + 0.5) / 3.0
				row.append(c + d + (o * cos(h) + z * sin(h)) * thick)
			rings.append(row)
		b.group()
		b.tube(rings, false)
	# the link round the ring, and the coin's own eye through it, turned a quarter
	b.paint(Color(i / 8.0, 0, 0), 1.0)
	hoop.call(ring - up * 0.0040, out, up, Vector2(0.0062, 0.0092), 0.0013, 8)
	b.paint(Color(i / 8.0, 0, 0), 2.0)
	hoop.call(ring - up * (HANG + 0.0010), side, up, Vector2(0.0030, 0.0034), 0.0012, 6)
	var c := ring - up * (HANG + 0.0034 + COIN)
	b.paint(Color(i / 8.0, 0, 0), 3.0)
	for sd: float in [1.0, -1.0]:
		var rows := []
		var uvs := []
		for q: Array in [[0.0005, 0.0009], [0.82, 0.0009], [0.91, 0.0017], [1.0, 0.0]]:
			var row := []
			var uvr := []
			for j in 17:
				var g := TAU * j / 16.0
				row.append(c + (side * cos(g) + up * sin(g)) * COIN * float(q[0]) + out * sd * float(q[1]))
				uvr.append(Vector2(cos(g) * sd, sin(g)) * float(q[0]))
			rows.append(row)
			uvs.append(uvr)
		b.group()
		# (which way is out, measured from a little behind the middle: a coin is flat)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - c + out * sd * 0.02, false, uvs)


# ---------------- dew ----------------

static func _dew(b) -> void:
	for i in 40:
		var k := (i * 7) % BIG if i < 34 else BIG + (i * 5) % SMALL
		var p := _place(k)
		var g := (K.hash1(i * 2.9 + 0.6) - 0.5) * 1.5
		var q := Vector2(sin(g), cos(g)) * _reach(g) * lerpf(0.35, 0.93, sqrt(K.hash1(i * 4.7 + 2.0)))
		var r := lerpf(0.0014, 0.0031, pow(K.hash1(i * 6.1 + 1.0), 2.0)) * (1.0 if k < BIG else 0.7)
		b.group()
		b.paint(Color(k / 32.0, K.hash1(i * 8.9), 0), 0.0)
		var at := _on_leaf(p, i % int(p["leaves"]), q, 0.012)
		var v := []
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(b.add(at, c, Vector2(r, q.y)))
		b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])


# ---------------- shaders ----------------

# A clover nods about the place it grows from, each in its own time.
const NOD := """
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void nod(inout vec3 v, inout vec3 n, float who) {
	int k = int(who * 32.0 + 0.5);
	if (k > 27) { return; }
	vec3 o = normalize(vec3(ROOT[k].x, 0.0, ROOT[k].z));
	vec3 s = vec3(-o.z, 0.0, o.x);
	float p = rnd(ivec3(k, 5, 2)) * TAU;
	float a1 = 0.085 * sin(TIME * TAU / (k % 2 == 0 ? 5.0 : 6.0) + p);
	float a2 = 0.060 * sin(TIME * TAU / (k % 3 == 0 ? 7.2 : 8.0) + p * 1.7);
	v = ROOT[k] + turn(turn(v - ROOT[k], s, a1), o, a2);
	n = turn(turn(n, s, a1), o, a2);
}
"""

const LEAF := """
uniform vec3 deep; uniform vec3 green; uniform vec3 light; uniform vec3 pale; uniform vec3 stem; uniform vec3 white; uniform vec3 pink; uniform vec3 red;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	nod(VERTEX, NORMAL, vc.r);
	if (pt > 1.5 && pt < 2.5) {
		NORMAL = normalize(NORMAL * 0.25 * sign(dot(NORMAL, rp - BLOOM[int((vc.r - 0.90) * 50.0 + 0.5)])) + normalize(rp - BLOOM[int((vc.r - 0.90) * 50.0 + 0.5)]));
	}
	if (pt < 0.5) {
		// the leaflets lift and settle a little, one after another
		VERTEX += NORMAL * UV.y * UV.y * 0.0011 * sin(TIME * TAU / 6.0 + vc.b * TAU);
	}
}
void fragment() {
	vec3 c;
	float glow = 0.08;
	float thru = 0.0;
	float cover = 1.0;
	// (a floret is lit as part of the round head whichever side of it you see)
	if (pt > 1.5 && pt < 2.5 && !FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	if (pt < 0.5) {
		// a leaflet: heart-shaped, UV across and along it
		vec2 q = UV;
		float x = abs(q.x);
		float px = length(fwidth(q));
		// its outline: two round lobes with a notch between (the same sum as _reach)
		float len = length(q);
		vec2 e = vec2(x, q.y) / max(len, 0.0001);
		float cr = 0.22 * e.y - 0.70 * e.x;
		float reach = 0.22 * e.x + 0.70 * e.y + sqrt(max(0.0812 - cr * cr, 0.0));
		float rim = len / reach;
		cover = clamp((1.0 - rim) / max(fwidth(rim), 0.0001) + 0.5, 0.0, 1.0);
		float mott = n3(vec3(q * 7.0, vc.b * 40.0)) * 0.6 + n3(vec3(q * 19.0, vc.b * 40.0)) * 0.4;
		// darkest at its heart, lighter toward the rim; no two leaves quite the same green
		c = mix(deep, green, smoothstep(0.0, 0.60, rim + 0.30 * (mott - 0.5)));
		c = mix(c, light, 0.34 * smoothstep(0.55, 1.0, rim) + 0.24 * (vc.b - 0.45));
		// tiny veins fanning out from the middle one, fading out far off
		float far = clamp(1.5 - px * 14.0, 0.0, 1.0);
		float s = (q.y - x * 1.05 - 0.55 * x * x + 0.02 * mott) * 19.0;
		float side = 1.0 - smoothstep(0.06, 0.06 + max(fwidth(s), 0.05) * 1.3, abs(fract(s) - 0.5));
		float mid = 1.0 - smoothstep(0.006, 0.010 + px, x);
		c = mix(c, light, (0.26 * side * smoothstep(0.02, 0.10, x) * far + 0.60 * mid) * smoothstep(0.02, 0.2, q.y));
		c = mix(c, deep, 0.16 * smoothstep(0.06, 0.012, x) * (1.0 - mid));
		// shade down its two straight sides, where the next leaflet lies close: it keeps the four hearts apart
		c = mix(c, deep, 0.62 * smoothstep(0.62, 1.0, acos(clamp(e.y, 0.0, 1.0)) / 0.70) * smoothstep(1.0, 0.60, rim));
		// the pale chevron: a soft arrowhead pointing at the notch, sharper on its inner side
		float bend = q.y - (0.60 - 1.15 * x + 0.60 * x * x) + 0.09 * (mott - 0.5);
		float band = smoothstep(-0.09, 0.03, bend) * smoothstep(0.21, 0.04, bend) * smoothstep(0.48, 0.20, x);
		c = mix(c, pale, 0.62 * band * (1.0 - 0.5 * mid) * (0.75 + 0.25 * mott));
		// a thin bright rim
		c = mix(c, light, 0.5 * smoothstep(0.945, 0.985, rim));
		if (!FRONT_FACING) { c = mix(c, vec3(0.33, 0.62, 0.31), 0.45) * 0.88; }
		c = mix(c, vec3(0.86, 1.0, 0.80), 0.15 * smoothstep(0.45, 0.95, rr.y) * (FRONT_FACING ? 1.0 : 0.4));
		ROUGHNESS = 0.42;
		thru = 0.10 + 0.10 * smoothstep(0.2, 1.0, rim);
	} else if (pt < 1.5) {
		// vines and stalks
		float grain = n3(rp * vec3(300.0, 300.0, 300.0));
		c = mix(stem * 0.62, stem, 0.35 + 0.65 * smoothstep(-0.6, 0.5, wn.y));
		c = mix(c, light, 0.3 * smoothstep(0.45, 0.8, grain));
		c = mix(c, vec3(0.52, 0.36, 0.20), 0.35 * smoothstep(0.55, 0.8, n3(rp * 60.0 + 4.0)) * step(0.95, vc.r));
	} else if (pt < 2.5) {
		// a floret: greenish where it starts, white, a rib of shade down it; the old ones pink
		c = mix(vec3(0.62, 0.76, 0.42), white, smoothstep(0.0, 0.40, UV.y));
		c = mix(c, pink * mix(0.8, 1.0, UV.y), 0.75 * vc.g + 0.22 * smoothstep(0.7, 0.2, UV.y) * vc.b);
		c *= 0.80 + 0.20 * smoothstep(0.1, 0.8, UV.y);
		c *= 0.93 + 0.09 * vc.b;
		glow = 0.20;
	} else if (pt < 3.5) {
		// the ladybird's back: red with seven black spots and a seam down the middle
		vec2 q = vec2(abs(UV.x), UV.y);
		float e = max(length(fwidth(UV)), 0.01);
		c = red * (0.72 + 0.35 * smoothstep(-0.2, 0.8, wn.y));
		float ink = 1.0 - smoothstep(0.02, 0.02 + e, q.x);
		ink = max(ink, 1.0 - smoothstep(0.17, 0.17 + e, length(q - vec2(0.42, 0.36))));
		ink = max(ink, 1.0 - smoothstep(0.17, 0.17 + e, length(q - vec2(0.60, -0.14))));
		ink = max(ink, 1.0 - smoothstep(0.15, 0.15 + e, length(q - vec2(0.33, -0.56))));
		ink = max(ink, 1.0 - smoothstep(0.17, 0.17 + e, length(q - vec2(0.0, 0.62))));
		ink = max(ink, smoothstep(0.93, 0.99, length(UV)));
		c = mix(c, vec3(0.05, 0.04, 0.05), ink);
		c = mix(c, vec3(1.0), 0.55 * smoothstep(0.80, 0.93, rr.y));
		ROUGHNESS = 0.2;
	} else {
		// her head, black with a white patch each side
		c = mix(vec3(0.05, 0.04, 0.05), vec3(0.93, 0.92, 0.86), 1.0 - smoothstep(0.22, 0.30, length(vec2(abs(UV.x) - 0.58, UV.y - 0.1))));
		ROUGHNESS = 0.25;
	}
	ALBEDO = lin(c) * 0.92;
	EMISSION = lin(c) * glow + lin(mix(green, light, 0.6)) * thru * 0.45;
	ALPHA = cover;
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
}
"""

const DEW := """
uniform vec3 deep; uniform vec3 light;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	vec3 nn = vec3(0.0, 1.0, 0.0);
	nod(VERTEX, nn, vc.r);
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	vec3 eye = normalize((inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX);
	VERTEX += (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.2 * UV2.x + eye * UV2.x * 0.5;
	NORMAL = eye;
}
void fragment() {
	vec2 e = (UV - 0.5) * 2.2;
	float d = length(e);
	NORMAL = normalize(vec3(e, sqrt(max(1.0 - d * d, 0.02))));
	// a drop turns the light over: dark leaf at its top, bright at its foot, a white window on its shoulder
	vec3 c = mix(deep, light, smoothstep(0.55, -0.85, e.y + 0.2 * e.x));
	c = mix(c, deep * 0.8, 0.5 * smoothstep(0.75, 1.0, d) * smoothstep(-0.4, 0.4, e.y));
	c = mix(c, vec3(1.0), smoothstep(0.30, 0.18, length((e - vec2(-0.30, 0.42)) * vec2(1.0, 1.3))));
	c = mix(c, vec3(1.0), 0.7 * smoothstep(0.16, 0.0, abs(d - 0.72)) * smoothstep(-0.35, -0.8, e.y));
	ALBEDO = lin(c) * 0.8;
	EMISSION = lin(c) * 0.28;
	ROUGHNESS = 0.12;
	ALPHA = clamp((1.0 - d) / max(fwidth(d), 0.0001) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
}
"""

const COINS_TURN := """
uniform vec3 dark; uniform vec3 up;
varying vec3 ax;                                              // a coin's own right and up, as they are seen now
varying vec3 ay;
varying float own;
vec3 turn(vec3 v, vec3 a, float g) { return v * cos(g) + cross(a, v) * sin(g) + a * dot(a, v) * (1.0 - cos(g)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	ax = vec3(1.0, 0.0, 0.0);
	ay = vec3(0.0, 1.0, 0.0);
	own = 0.0;
	if (pt > 0.5) {
		int i = int(vc.r * 8.0 + 0.5);
		own = rnd(ivec3(i, 2, 6));
		float a = 1.5707963 + TAU * (float(i) + 0.5) / 6.0;
		vec3 ring = vec3(cos(a), 0.0, sin(a)) * 0.154;
		vec3 t = vec3(-sin(a), 0.0, cos(a));
		vec3 side = normalize(t - up * dot(t, up));
		vec3 out_ = cross(side, up);
		float p = own * TAU;
		float g1 = 0.060 * sin(TIME * TAU / 4.8 + p);
		float g2 = 0.050 * sin(TIME * TAU / 6.0 + p * 1.7);
		vec3 x = side;
		vec3 y = up;
		if (pt > 1.5) {
			// the coin turns to and fro on its link, most of the way to edge-on and back
			vec3 hook = ring - up * 0.0125;
			float spin_ = 1.05 * sin(TIME * TAU / (i % 2 == 0 ? 9.0 : 12.0) + p * 2.0) + 0.3 * (own - 0.5);
			VERTEX = hook + turn(VERTEX - hook, up, spin_);
			NORMAL = turn(NORMAL, up, spin_);
			x = turn(x, up, spin_);
		}
		VERTEX = ring + turn(turn(VERTEX - ring, side, g2), out_, g1);
		NORMAL = turn(turn(NORMAL, side, g2), out_, g1);
		ax = MODELVIEW_NORMAL_MATRIX * turn(turn(x, side, g2), out_, g1);
		ay = MODELVIEW_NORMAL_MATRIX * turn(turn(y, side, g2), out_, g1);
	}
}
"""

const GOLD := """
// how high a coin's face stands at p (-1..1): a four-leaf clover in the middle, a ring of beads round it
float coin(vec2 p) {
	float d = length(p);
	// folded onto one leaflet: two round lobes and the way down to the middle
	float g = atan(p.y, p.x) / TAU * 4.0;
	g = (fract(g) - 0.5) * TAU / 4.0;
	vec2 q = vec2(abs(sin(g)), cos(g)) * d / 0.60;
	float lobe = length(q - vec2(0.27, 0.68)) - 0.30;
	float wedge = max(q.x * 0.86 - q.y * 0.50, q.y - 0.68);
	float leaf = min(lobe, wedge);
	float h = smoothstep(0.03, -0.10, leaf) * (0.75 + 0.25 * smoothstep(0.0, 0.10, q.x)) * smoothstep(0.05, 0.16, d);
	// the stalk
	float st = abs(p.x - 0.10 * (p.y + 0.2) * (p.y + 0.2) * 3.0) - 0.030;
	h = max(h, 0.6 * smoothstep(0.02, -0.02, max(st, max(p.y + 0.05, -0.60 - p.y))) * step(p.y, 0.0));
	float bk = atan(p.y, p.x) / TAU * 36.0;
	vec2 e = vec2((fract(bk) - 0.5) * TAU * 0.71 / 36.0, d - 0.71);
	h = max(h, sqrt(max(1.0 - dot(e, e) / 0.0028, 0.0)));
	return h;
}
void fragment() {
	float gr = 0.0;
	float hi = pt > 2.5 ? 0.22 : 0.1;
	if (pt > 2.5) {
		float px = length(fwidth(UV)) * 0.7;
		float far = clamp(1.7 - px / 0.07, 0.0, 1.0);
		float d = length(UV);
		float on = step(d, 0.80);
		float h = coin(UV);
		float e = max(0.018, px * 0.8);
		float gx = (coin(UV + vec2(e, 0.0)) - h) / e;
		float gy = (coin(UV + vec2(0.0, e)) - h) / e;
		// (the back of a coin is drawn mirrored, so its right is the other way)
		vec3 n = normalize(NORMAL);
		vec3 right = normalize(cross(normalize(ay), n));
		vec2 slope = vec2(gx, gy) * 0.075 * far * on;
		slope /= max(1.0, length(slope) / 0.9);
		NORMAL = normalize(n - right * slope.x - normalize(ay) * slope.y);
		gr = on * (1.0 - smoothstep(0.0, 0.35, h)) * mix(0.16, 0.26, far);
		hi = on * h * 0.35;
	} else {
		// the rings: drawn gold, a fine line cut along each side
		float s = abs(fract(UV.y * 2.0 + 0.25) - 0.5);
		gr = pt < 0.5 ? 0.35 * smoothstep(0.03, 0.0, abs(s - 0.25)) : 0.0;
		NORMAL = relief(VERTEX, NORMAL, n3(rp * 300.0) * 0.00012);
	}
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float old = n3(rp * 60.0) * 0.55 + n3(rp * 170.0) * 0.45;
	vec3 c = gilt(rr);
	c = mix(c, vec3(0.62, 0.36, 0.10), 0.35 * smoothstep(0.52, 0.32, old));
	c = mix(c, vec3(1.0, 0.95, 0.72), hi);
	c = mix(c, dark, gr);
	// light running over a coin as it turns
	float slide = pt > 2.5 ? exp(-pow(abs((UV.x + 0.6 * UV.y - 2.2 * sin(TIME * TAU / 9.0 + own * 9.0)) / 0.30), 2.0)) : 0.0;
	c = mix(c, vec3(1.0, 0.97, 0.84), 0.45 * slide * (1.0 - gr));
	ALBEDO = lin(c);
	METALLIC = 0.36 * (1.0 - gr);
	ROUGHNESS = pt > 2.5 ? 0.42 : 0.30;
	EMISSION = lin(c) * ((pt > 2.5 ? 0.38 : 0.15) + 0.22 * slide * (1.0 - gr));
}
"""
