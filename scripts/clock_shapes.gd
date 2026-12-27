# The shapes of clock_props.gd. build(id, k) fills k: buckets as fine_kit.gd's ("k_dial" and "k_ember" are the dials' own), ":Part" for
# what moves (Act_Part, or "Hands/Hour": on the works' own node, clock_hands.gd), "@Part": [where it goes, how it swings or null].
# Metres, front to +z, a wall clock's back at z = 0. No glass over a dial: it would only gray it.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")

const BRASS := Color(0.86, 0.64, 0.3, 0.0)
const GOLD := Color(1.0, 0.78, 0.36, 0.0)
const BLACK := Color(0.05, 0.05, 0.055)
const WALNUT := Color(0.36, 0.2, 0.11)
const IRON := Color(0.17, 0.165, 0.17)
const MARBLE := Color(0.93, 0.91, 0.88)
const EBONY := Color(0.13, 0.095, 0.09)
const BONE := Color(0.88, 0.82, 0.68)
const CELL := {"school": 0, "enamel": 1, "cuckoo": 2, "heaven": 3, "ember": 4, "castle": 5, "moon": 6}


static func build(id: String, k: Dictionary) -> void:
	match id:
		"clock_school_mounted": _school(k)
		"clock_cuckoo_mounted": _cuckoo(k)
		"clock_halo_mounted": _halo(k)
		"clock_horns_mounted": _horns(k)
		"clock_grandfather": _grandfather(k)
		"clock_mantel": _mantel(k)
		"clock_castle": _castle(k)
		"clock_angel": _angel(k)
		"clock_coffin": _coffin(k)


# ---------------------------------------------------------------- shared

const FRONT := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))   # (what was turned round y now faces +z)


static func _uv(what: String, x: float, y: float) -> Vector2:   # (x, y -1..1 across its cell, y up)
	var c: int = CELL[what]
	return Vector2((c % 4 + 0.5 + x * 0.496) / 4.0, (c / 4 + 0.5 - y * 0.496) / 2.0)


static func _dial(k: Dictionary, what: String, at: Vector3, r: float) -> void:
	var st := FK.s(k, "k_ember" if what == "ember" else "k_dial")
	FK.grp(st)
	for j in 48:
		var q := []
		for i: int in [j, j + 1]:
			var a := TAU * i / 48.0
			q.append([at + Vector3(cos(a), sin(a), 0) * r, Color.WHITE, _uv(what, cos(a), sin(a))])
		FK.tri(st, [at, Color.WHITE, _uv(what, 0, 0)], q[0], q[1], Vector3.BACK)


# Turned about the line straight out of the wall: prof [[radius, how far out], ...], back to front up the outside, then in.
static func _ring(k: Dictionary, bucket: String, at: Vector3, prof: Array, col: Color, n := 48) -> void:
	FK.into(FK.s(k, bucket), Transform3D(FRONT, at), func(t: SurfaceTool) -> void:
		var p := prof.duplicate(true)
		p[0].append(col)
		FK.turn(t, p, n))


# A closed ring of round rod, its hole's axis along bas.y.
static func _hoop(st: SurfaceTool, at: Vector3, r: float, rod: float, col: Color, bas := Basis(), n := 36, m := 8) -> void:
	FK.into(st, Transform3D(bas, at), func(t: SurfaceTool) -> void:
		var p := []
		for i in m + 1:
			var a := TAU * (i % m) / m
			p.append([r + cos(a) * rod, sin(a) * rod, col])
		FK.turn(t, p, n))


# A flat shape cut from a board: the outline pts (seen from the front, all of it in sight of mid), z0 to z1. round: its edge is one curve.
static func _cut(st: SurfaceTool, pts: Array, mid: Vector2, z0: float, z1: float, col: Color, back := true, round := false) -> void:
	var m := pts.size()
	var v := func(p: Vector2, z: float) -> Array:
		return [Vector3(p.x, p.y, z), col, p]
	for side in (2 if back else 1):
		var z := z1 if side == 0 else z0
		FK.grp(st)
		for i in m:
			FK.tri(st, v.call(mid, z), v.call(pts[i], z), v.call(pts[(i + 1) % m], z), Vector3.BACK if side == 0 else Vector3.FORWARD)
	FK.grp(st)
	for i in m:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % m]
		if a.is_equal_approx(b):
			continue
		var out := Vector2(b.y - a.y, a.x - b.x)
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		if not round or absf((a - (pts[(i + m - 1) % m] as Vector2)).angle_to(b - a)) > 0.5:   # (a corner in it stays a corner)
			FK.grp(st)
		var e := a.distance_to(b)
		FK.quad(st, [Vector3(a.x, a.y, z0), col, Vector2(0, z0)], [Vector3(b.x, b.y, z0), col, Vector2(e, z0)], [Vector3(b.x, b.y, z1), col, Vector2(e, z1)], [Vector3(a.x, a.y, z1), col, Vector2(0, z1)], Vector3(out.x, out.y, 0))


# The same with a window in it: outer and inner have as many corners. The window's sides go back to zi.
static func _frame(st: SurfaceTool, outer: Array, inner: Array, z0: float, z1: float, zi: float, col: Color) -> void:
	var m := outer.size()
	var mid := Vector2.ZERO
	for p: Vector2 in inner:
		mid += p / m
	FK.grp(st)
	for i in m:
		var c := []
		for p: Vector2 in [outer[i], outer[(i + 1) % m], inner[(i + 1) % m], inner[i]]:
			c.append([Vector3(p.x, p.y, z1), col, p])
		FK.quad(st, c[0], c[1], c[2], c[3], Vector3.BACK)
	for e: Array in [[outer, z0, 1.0], [inner, zi, -1.0]]:
		for i in m:
			var a: Vector2 = e[0][i]
			var b: Vector2 = e[0][(i + 1) % m]
			var out := Vector2(b.y - a.y, a.x - b.x)
			if out.dot((a + b) * 0.5 - mid) * float(e[2]) < 0.0:
				out = -out
			FK.grp(st)
			FK.quad(st, [Vector3(a.x, a.y, e[1]), col, a], [Vector3(b.x, b.y, e[1]), col, b], [Vector3(b.x, b.y, z1), col, b], [Vector3(a.x, a.y, z1), col, a], Vector3(out.x, out.y, 0))


static func _mirrored(half: Array) -> Array:   # (the right side, foot to top, and then its mirror image back down)
	var out := half.duplicate()
	for i in range(half.size() - 1, -1, -1):
		if absf((half[i] as Vector2).x) > 0.0001:
			out.append(Vector2(-(half[i] as Vector2).x, (half[i] as Vector2).y))
	return out


# ---- hands

const LOOKS := {   # [how far up its length, half as wide as this part of its length]
	"bar": [[-0.2, 0.035], [1.0, 0.028]],
	"pin": [[-0.32, 0.03], [-0.12, 0.03], [-0.119, 0.007], [1.0, 0.005]],
	"spade": [[-0.1, 0.014], [0.0, 0.03], [0.1, 0.016], [0.56, 0.016], [0.6, 0.045], [0.68, 0.085], [0.75, 0.07], [0.82, 0.024], [1.0, 0.004]],
	"lance": [[-0.18, 0.045], [-0.12, 0.012], [0.0, 0.03], [0.1, 0.014], [0.72, 0.016], [0.78, 0.042], [1.0, 0.003]],
	"ray": [[-0.22, 0.004], [-0.06, 0.05], [0.12, 0.028], [0.3, 0.055], [0.45, 0.024], [0.6, 0.044], [0.76, 0.018], [1.0, 0.003]],
	"claw": [[-0.2, 0.004], [-0.04, 0.045], [0.12, 0.022], [0.5, 0.034], [0.62, 0.085], [0.7, 0.03], [1.0, 0.003]],
}


static func _hand(k: Dictionary, part: String, bucket: String, long: float, look: String, z: float, col: Color, fat := 1.0) -> void:
	k["@Hands/" + part] = [Transform3D(Basis(), Vector3(0, 0, z)), null]
	var st := FK.s(k, "%s:Hands/%s" % [bucket, part])
	var half := []
	for e: Array in LOOKS[look]:
		half.append(Vector2(float(e[1]) * long * fat, float(e[0]) * long))
	var th := 0.0022
	FK.grp(st)   # (its front, strip by strip; its back faces the dial, where nobody sees it)
	for i in half.size() - 1:
		var a: Vector2 = half[i]
		var b: Vector2 = half[i + 1]
		FK.quad(st, [Vector3(-a.x, a.y, th), col, a], [Vector3(a.x, a.y, th), col, a], [Vector3(b.x, b.y, th), col, b], [Vector3(-b.x, b.y, th), col, b], Vector3.BACK)
	for sg: float in [1.0, -1.0]:
		FK.grp(st)
		for i in half.size() - 1:
			var a: Vector2 = half[i]
			var b: Vector2 = half[i + 1]
			FK.quad(st, [Vector3(sg * a.x, a.y, 0), col, a], [Vector3(sg * b.x, b.y, 0), col, b], [Vector3(sg * b.x, b.y, th), col, b], [Vector3(sg * a.x, a.y, th), col, a], Vector3(sg, 0, 0))


# Both hands and the pin they turn on, their works at `at` on the dial.
static func _hands(k: Dictionary, bucket: String, at: Vector3, r: float, look: String, col: Color, fat := 1.0) -> void:
	k["@Hands"] = [Transform3D(Basis(), at), null]
	_hand(k, "Hour", bucket, r * 0.56, look, 0.003, col, fat * 1.35)
	_hand(k, "Minute", bucket, r * 0.86, look, 0.0065, col, fat)
	_ring(k, bucket + ":Hands", Vector3.ZERO, [[r * 0.045, 0.0], [r * 0.045, 0.011], [r * 0.03, 0.0135], [0.0, 0.0145]], col, 14)


static func _pendulum(k: Dictionary, at: Vector3, far: float, secs: float) -> void:   # (at: from the works)
	k["@Hands/Pendulum"] = [Transform3D(Basis(), at), [Vector3.BACK, far, secs]]


# ---- wings, halos, horns

# A wing out to the side sg from `at`, three rows of feathers, `size` from root to tip, its face to +z.
static func _wing(st: SurfaceTool, at: Vector3, sg: float, size: float, col: Color, lift := 0.0) -> void:
	var rows := [[9, 1.0, 0.062, 0.0], [7, 0.66, 0.056, 0.011], [5, 0.38, 0.05, 0.02]]   # feathers, how long, how wide, how far out
	for r in rows.size():
		var e: Array = rows[r]
		for i in int(e[0]):
			var u := float(i) / (int(e[0]) - 1)
			var a := lerpf(-0.75, 0.62, u) + lift   # (from hanging to reaching up)
			var long := size * float(e[1]) * lerpf(0.5, 1.0, pow(u, 0.7))
			var root := at + Vector3(sg * size * 0.2 * u, size * (0.2 * u - 0.04), 0.004 + 0.0012 * i + size * float(e[3]) * 1.6)
			var pts := []
			var rad := []
			var w := size * float(e[2])
			for j in 6:
				var t := j / 5.0
				var b := a + 0.38 * t * t * (0.3 + 0.7 * u)   # (it curls up toward its tip)
				pts.append(root + Vector3(sg * cos(b), sin(b), 0.0) * long * 0.82 * t + Vector3(0, 0, size * 0.03 * sin(t * PI)))
				rad.append(Vector2(w * [0.35, 0.8, 1.0, 1.0, 0.8, 0.3][j], size * 0.011 * [1.0, 1.0, 0.9, 0.7, 0.5, 0.3][j]))
			FK.sweep(st, pts, rad, col.darkened(0.05 * (r % 2)), 6, 0.1 * i, Vector3(-sg * sin(a), cos(a), 0))
	# the arm they grow from
	var arm := []
	var ar := []
	for j in 7:
		var t := j / 6.0
		arm.append(at + Vector3(sg * size * 0.42 * t, size * (0.34 * sin(t * 1.9) - 0.02), size * 0.045))
		ar.append(size * lerpf(0.05, 0.022, t))
	FK.sweep(st, arm, ar, col, 8, 0.5, Vector3.BACK)


# A horn along pts (its middle line), ringed, `r` thick at its root.
static func _horn(st: SurfaceTool, pts: Array, r: float, col: Color, n := 10) -> void:
	var c := Curve3D.new()
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		c.add_point(pts[i], (a - b) / 6.0, (b - a) / 6.0)
	var line := []
	var rad := []
	var cols := []
	for i in 23:
		var t := i / 22.0
		line.append(c.sample_baked(c.get_baked_length() * t, true))
		rad.append(r * (pow(1.0 - t, 0.75) * 0.97 + 0.03) * (1.0 + (0.07 if i % 2 else -0.05) * (1.0 - t)))
		cols.append(col.lerp(BLACK, smoothstep(0.45, 1.0, t) * 0.8))
	FK.sweep(st, line, rad, cols, n, 0.3, Vector3.BACK)


static func _studs(k: Dictionary, bucket: String, at: Vector3, ring: float, n: int, r: float, col: Color, turn := 0.0) -> void:
	for i in n:
		var a := TAU * i / n + turn
		_ring(k, bucket, at + Vector3(cos(a), sin(a), 0) * ring, [[r, 0.0], [r * 0.8, r * 0.5], [0.0, r * 0.75]], col, 8)


# ---------------------------------------------------------------- on the wall

# A classroom's: black rim, white dial, a red second hand.
static func _school(k: Dictionary) -> void:
	_ring(k, "x_plastic", Vector3.ZERO, [[0.0, 0.0], [0.238, 0.0], [0.238, 0.0, null, true], [0.246, 0.01], [0.25, 0.03], [0.249, 0.05], [0.243, 0.063], [0.234, 0.07], [0.226, 0.068], [0.221, 0.06], [0.219, 0.042]], BLACK, 56)
	var at := Vector3(0, 0, 0.044)
	_dial(k, "school", at, 0.2205)
	_hands(k, "x_plastic", at, 0.21, "bar", BLACK)
	_hand(k, "Second", "x_plastic", 0.19, "pin", 0.0105, Color(0.78, 0.09, 0.08))
	_ring(k, "x_plastic:Hands", Vector3(0, 0, 0.0125), [[0.009, 0.0], [0.009, 0.003], [0.0, 0.004]], Color(0.78, 0.09, 0.08), 14)


# A chalet of carved wood: a bird behind two doors, a leaf for a pendulum, two pine cones on chains.
static func _cuckoo(k: Dictionary) -> void:
	var wood := Color(0.42, 0.24, 0.12)
	var dark := Color(0.27, 0.145, 0.075)
	var w := FK.s(k, "x_wood")
	var c := Vector3(0, 0.55, 0.075)   # the house: 0.3 x 0.3, its front at z 0.14
	FK.casing(w, c, Vector3(0.3, 0.32, 0.13), 0.008, wood, Basis(), Vector2(0.08, 0.075), Vector2(0, 0.095))
	var gable := [Vector2(-0.146, 0.7), Vector2(0.146, 0.7), Vector2(0.0, 0.822)]
	_cut(w, gable, Vector2(0, 0.74), 0.015, 0.135, wood)
	# the dark room behind its doors, and the sill
	var room := FK.s(k, "x_plastic")
	FK.grp(room)
	FK.quad(room, [Vector3(-0.05, 0.595, 0.07), BLACK, Vector2.ZERO], [Vector3(0.05, 0.595, 0.07), BLACK, Vector2.ZERO], [Vector3(0.05, 0.695, 0.07), BLACK, Vector2.ZERO], [Vector3(-0.05, 0.695, 0.07), BLACK, Vector2.ZERO], Vector3.BACK)
	for sg: float in [-1.0, 1.0]:
		FK.quad(room, [Vector3(sg * 0.041, 0.6, 0.07), BLACK, Vector2.ZERO], [Vector3(sg * 0.041, 0.6, 0.139), BLACK, Vector2.ZERO], [Vector3(sg * 0.041, 0.69, 0.139), BLACK, Vector2.ZERO], [Vector3(sg * 0.041, 0.69, 0.07), BLACK, Vector2.ZERO], Vector3(-sg, 0, 0))
		var y := 0.6075 if sg < 0.0 else 0.6825
		FK.quad(room, [Vector3(-0.045, y - 0.0006 * sg, 0.07), BLACK, Vector2.ZERO], [Vector3(0.045, y - 0.0006 * sg, 0.07), BLACK, Vector2.ZERO], [Vector3(0.045, y - 0.0006 * sg, 0.139), BLACK, Vector2.ZERO], [Vector3(-0.045, y - 0.0006 * sg, 0.139), BLACK, Vector2.ZERO], Vector3(0, -sg, 0))
	FK.chunk(w, Vector3(0, 0.6, 0.152), Vector3(0.11, 0.012, 0.03), 0.004, dark)
	# the roof: two slabs, shingled, a ridge and the ends of its boards
	for sg: float in [-1.0, 1.0]:
		var bas := Basis(Vector3.BACK, -sg * 0.7)
		var along := bas * Vector3(sg, 0, 0)
		var up := bas * Vector3.UP
		for r in 5:
			var mid := Vector3(0, 0.853, 0.1) + along * (0.034 + 0.058 * r) + up * 0.008
			FK.chunk(w, mid, Vector3(0.068, 0.012, 0.2), 0.004, dark.lightened(0.05 * (r % 2)), bas * Basis(Vector3.BACK, -sg * 0.1), 0.2 * r, 2)
	FK.chunk(w, Vector3(0, 0.868, 0.1), Vector3(0.034, 0.026, 0.216), 0.008, dark)
	# carved leaves down both sides of the gable, a spray at its foot
	for sg: float in [-1.0, 1.0]:
		for i in 5:
			var u := i / 4.0
			var at := Vector3(sg * lerpf(0.035, 0.178, u), lerpf(0.812, 0.68, u), 0.172 + 0.002 * (i % 2))
			_leaf(w, at, sg * lerpf(-2.0, -2.45, u) + PI * 0.5, 0.075, 0.021, wood.lightened(0.1 if i % 2 else 0.0))
		for i in 4:
			_leaf(w, Vector3(sg * (0.02 + 0.036 * i), 0.408 - 0.004 * i, 0.15 + 0.002 * (i % 2)), -PI * 0.5 + sg * (0.1 + 0.42 * i), 0.088 - 0.006 * i, 0.022, wood.lightened(0.0 if i % 2 else 0.1))
		_leaf(w, Vector3(sg * 0.148, 0.5, 0.146), PI * 0.5 - sg * 0.25, 0.11, 0.024, wood.lightened(0.08))
		_leaf(w, Vector3(sg * 0.15, 0.51, 0.149), -PI * 0.5 + sg * 0.3, 0.09, 0.022, wood)
	# the dial
	var at := Vector3(0, 0.507, 0.1465)
	_ring(k, "x_wood", at - Vector3(0, 0, 0.008), [[0.0, 0.0], [0.102, 0.0], [0.102, 0.009], [0.096, 0.014], [0.088, 0.012], [0.084, 0.007]], dark, 40)
	_dial(k, "cuckoo", at, 0.0855)
	_hands(k, "x_bone", at, 0.08, "spade", Color(0.93, 0.89, 0.8), 1.2)
	# doors and bird
	for sg: float in [-1.0, 1.0]:
		var n := "DoorR" if sg > 0.0 else "DoorL"
		k["@" + n] = [Transform3D(Basis(), Vector3(sg * 0.041, 0.645, 0.1425)), null]
		var d := FK.s(k, "x_wood:" + n)
		FK.chunk(d, Vector3(-sg * 0.0203, 0, 0.003), Vector3(0.0396, 0.077, 0.007), 0.002, wood.lightened(0.14), Basis(), 0.3, 2)
		FK.chunk(d, Vector3(-sg * 0.0203, 0, 0.0068), Vector3(0.026, 0.058, 0.004), 0.0015, dark, Basis(), 0.6, 2)
	k["@Bird"] = [Transform3D(Basis(), Vector3(0, 0.638, 0.105)), null]
	var b := FK.s(k, "x_enamel:Bird")
	var blue := Color(0.24, 0.42, 0.62)
	FK.into(b, Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0, -0.004)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(0.0165, 0.0155, 0.026), func(d: Vector3) -> Color: return Color(0.93, 0.86, 0.72) if d.y < -0.1 and d.z > -0.2 else blue, 8, 12))
	FK.into(b, Transform3D(Basis(), Vector3(0, 0.0195, 0.012)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0125, 0.012, 0.0125), blue.lightened(0.08), 7, 10))
	FK.sweep(b, [Vector3(0, 0.0185, 0.022), Vector3(0, 0.0175, 0.034)], [0.004, 0.0006], Color(0.92, 0.6, 0.14), 6)
	for sg: float in [-1.0, 1.0]:
		FK.into(b, Transform3D(Basis(), Vector3(sg * 0.0108, 0.0225, 0.0165)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3.ONE * 0.0024, BLACK, 4, 6))
		FK.sweep(b, [Vector3(sg * 0.0145, 0.003, 0.012), Vector3(sg * 0.0185, 0.002, -0.006), Vector3(sg * 0.012, 0.004, -0.032)], [Vector2(0.009, 0.0025), Vector2(0.0105, 0.003), Vector2(0.003, 0.0015)], blue.darkened(0.3), 6, 0.2, Vector3.UP)
	# what hangs under it: chains, pine cones, the leaf that swings
	for e: Array in [[-1.0, 0.115], [1.0, 0.03]]:
		var x: float = 0.075 * float(e[0])
		var foot: float = float(e[1]) + 0.115
		_chain(FK.s(k, "x_gilt"), Vector3(x, 0.4, 0.075), foot, 0.0055, BRASS.darkened(0.15))
		FK.into(FK.s(k, "x_bark"), Transform3D(Basis(), Vector3(x, float(e[1]), 0.075)), func(t: SurfaceTool) -> void:
			var prof := []
			for i in 15:
				var u := i / 14.0
				var r := 0.03 * pow(sin(PI * clampf(u * 0.86 + 0.09, 0.0, 1.0)), 0.7)
				prof.append([r * (1.12 if i % 2 else 0.86), 0.112 * u - (0.004 if i % 2 else 0.0), Color(0.47, 0.29, 0.16) if i % 2 else Color(0.25, 0.14, 0.08)])
			prof.push_front([0.0, -0.001, Color(0.3, 0.17, 0.1)])
			prof.append([0.0, 0.116])
			FK.turn(t, prof, 14, 0.0, func(_v: float, a: float) -> float: return 1.0 + 0.07 * sin(a * 7.0)))
	_pendulum(k, Vector3(0, 0.44, 0.045) - at, 0.13, 1.4)
	var p := FK.s(k, "x_wood:Hands/Pendulum")
	FK.sweep(p, [Vector3(0, 0, 0), Vector3(0, -0.25, 0)], [0.0026, 0.0026], dark, 6)
	_leaf(p, Vector3(0, -0.215, 0.004), -PI * 0.5, 0.095, 0.034, wood.lightened(0.12))


# A carved leaf lying in the wall's plane: from its stalk at `at` along `ang`, a rib down its middle.
static func _leaf(st: SurfaceTool, at: Vector3, ang: float, long: float, half: float, col: Color) -> void:
	var d := Vector3(cos(ang), sin(ang), 0)
	var s := Vector3(-d.y, d.x, 0)
	FK.sheet(st, 7, 6, func(i: int, j: int) -> Array:
		var u := i / 7.0
		var v := j / 3.0 - 1.0
		var w := half * pow(sin(PI * clampf(u * 0.93 + 0.05, 0.0, 1.0)), 0.75) * (1.0 + 0.13 * (1.0 if i % 2 else -1.0))
		if i == 7:
			w = 0.0
		return [at + d * long * u + s * w * v + Vector3(0, 0, 0.011 * (1.0 - v * v) * (1.0 - 0.6 * u) - 0.004), col.darkened(0.22 if j == 3 else 0.0), Vector2(v * 0.03, u * long)], true, 0.3)
	FK.sheet(st, 7, 1, func(i: int, j: int) -> Array:   # (its flat back, along the same edge)
		var u := i / 7.0
		var w := half * pow(sin(PI * clampf(u * 0.93 + 0.05, 0.0, 1.0)), 0.75) * (1.0 + 0.13 * (1.0 if i % 2 else -1.0)) if i < 7 else 0.0
		return [at + d * long * u + s * w * (j * 2.0 - 1.0) + Vector3(0, 0, -0.004), col.darkened(0.3), Vector2(j, i)], false, 0.3)
	var stalk := half * pow(sin(PI * 0.05), 0.75) * 0.87
	FK.grp(st)
	for j in 6:   # (and across its stalk's end)
		var p := func(v: float) -> Array: return [at + s * stalk * v + Vector3(0, 0, 0.011 * (1.0 - v * v) - 0.004), col, Vector2.ZERO]
		FK.tri(st, [at + Vector3(0, 0, -0.004), col, Vector2.ZERO], p.call(j / 3.0 - 1.0), p.call((j + 1) / 3.0 - 1.0), -d)


static func _chain(st: SurfaceTool, top: Vector3, foot: float, r: float, col: Color) -> void:
	var n := int((top.y - foot) / (r * 2.6))
	for i in n:
		_hoop(st, Vector3(top.x, top.y - r * 2.6 * (i + 0.5), top.z), r, r * 0.27, col, Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.75, 1.0, 1.25)), 8, 4)


# A sunburst with wings, a halo over it.
static func _halo(k: Dictionary) -> void:
	var g := FK.s(k, "x_gilt")
	var at := Vector3(0, 0.3, 0.0)
	for i in 32:
		var a := TAU * i / 32.0
		var long: float = [0.285, 0.2, 0.245, 0.2][i % 4]
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-d.y, d.x, 0)
		var z: float = [0.012, 0.006, 0.0095, 0.0065][i % 4]
		FK.grp(g, 0.1)
		var w := 0.0165
		var tip := [at + d * long + Vector3(0, 0, z), GOLD, Vector2(0, long)]
		var rib := [at + d * 0.14 + Vector3(0, 0, z + 0.013), GOLD, Vector2(0, 0.14)]
		for sg: float in [-1.0, 1.0]:   # (a ridge down each: two faces)
			FK.grp(g, 0.1)
			FK.tri(g, rib, tip, [at + d * 0.14 + s * sg * w + Vector3(0, 0, z), GOLD, Vector2(sg * w, 0.14)], Vector3.BACK)
		FK.grp(g, 0.1)
		FK.tri(g, [at + d * 0.14 - s * w + Vector3(0, 0, z), GOLD, Vector2.ZERO], [at + d * 0.14 + s * w + Vector3(0, 0, z), GOLD, Vector2.ZERO], [at + d * long + Vector3(0, 0, z), GOLD, Vector2.ZERO], Vector3.FORWARD)
		FK.grp(g, 0.1)   # (its root, inside the rim)
		FK.tri(g, rib, [at + d * 0.14 - s * w + Vector3(0, 0, z), GOLD, Vector2.ZERO], [at + d * 0.14 + s * w + Vector3(0, 0, z), GOLD, Vector2.ZERO], -d)
	_ring(k, "x_gilt", at, [[0.0, 0.0], [0.17, 0.0], [0.17, 0.0, null, true], [0.176, 0.03], [0.176, 0.045], [0.17, 0.056], [0.158, 0.06], [0.15, 0.054], [0.146, 0.04]], GOLD, 56)
	_studs(k, "x_enamel", at + Vector3(0, 0, 0.056), 0.163, 24, 0.0062, Color(0.97, 0.95, 0.92))
	var f := at + Vector3(0, 0, 0.0445)
	_dial(k, "heaven", f, 0.1475)
	_hands(k, "x_gilt", f, 0.135, "ray", Color(0.55, 0.36, 0.1, 0.0))
	for sg: float in [-1.0, 1.0]:
		_wing(FK.s(k, "x_enamel"), at + Vector3(sg * 0.15, 0.0, 0.02), sg, 0.375, Color(0.97, 0.96, 0.94), 0.1)
	_hoop(g, at + Vector3(0, 0.315, 0.05), 0.095, 0.0085, GOLD, Basis(Vector3.RIGHT, 0.32) * Basis.from_scale(Vector3(1, 1, 0.42)), 40, 8)


# Black iron with horns, its numbers burning, an axe blade for a pendulum.
static func _horns(k: Dictionary) -> void:
	var at := Vector3(0, 0.36, 0)
	for i in 12:   # spikes round it, the hours'
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-d.y, d.x, 0)
		if i == 2 or i == 4:
			continue   # (the horns grow there)
		var long := 0.285 if i % 3 == 0 else 0.255
		for sg: float in [-1.0, 1.0]:
			var st := FK.s(k, "x_iron")
			FK.grp(st, 0.1)
			FK.tri(st, [at + d * 0.19 + Vector3(0, 0, 0.042), IRON, Vector2.ZERO], [at + d * long + Vector3(0, 0, 0.018), IRON, Vector2(0, 0.1)], [at + d * 0.19 + s * sg * 0.026 + Vector3(0, 0, 0.0158), IRON, Vector2(0.03, 0)], Vector3(s.x * sg, s.y * sg, 1.0))
			FK.grp(st, 0.1)
			FK.tri(st, [at + d * 0.19 + Vector3(0, 0, 0.002), IRON, Vector2.ZERO], [at + d * long + Vector3(0, 0, 0.018), IRON, Vector2(0, 0.1)], [at + d * 0.19 + s * sg * 0.026 + Vector3(0, 0, 0.0158), IRON, Vector2(0.03, 0)], Vector3(s.x * sg, s.y * sg, -1.0))
			FK.grp(st, 0.1)   # (and its foot, inside the rim)
			FK.tri(st, [at + d * 0.19 + Vector3(0, 0, 0.042), IRON, Vector2.ZERO], [at + d * 0.19 + Vector3(0, 0, 0.002), IRON, Vector2.ZERO], [at + d * 0.19 + s * sg * 0.026 + Vector3(0, 0, 0.0158), IRON, Vector2(0.03, 0)], -d)
	_ring(k, "x_iron", at, [[0.0, 0.0], [0.205, 0.0], [0.205, 0.0, null, true], [0.216, 0.014], [0.216, 0.05], [0.208, 0.062], [0.208, 0.062, null, true], [0.183, 0.066], [0.183, 0.066, null, true], [0.176, 0.05], [0.174, 0.038]], IRON, 48)
	_studs(k, "x_iron", at + Vector3(0, 0, 0.0635), 0.196, 12, 0.0095, IRON.lightened(0.12), PI / 12.0)
	var f := at + Vector3(0, 0, 0.0405)
	_dial(k, "ember", f, 0.1755)
	_hands(k, "x_bone", f, 0.16, "claw", BONE, 1.1)
	for sg: float in [-1.0, 1.0]:
		var root := at + Vector3(sg * 0.11, 0.17, 0.045)
		_horn(FK.s(k, "x_bone"), [root, root + Vector3(sg * 0.1, 0.05, 0.008), root + Vector3(sg * 0.19, 0.13, 0.014), root + Vector3(sg * 0.2, 0.225, 0.008), root + Vector3(sg * 0.14, 0.3, 0.0)], 0.046, Color(0.33, 0.12, 0.09), 12)
		FK.into(FK.s(k, "x_iron"), Transform3D(Basis(Vector3.BACK, -sg * 1.05), root + Vector3(sg * 0.008, 0.004, 0)), func(t: SurfaceTool) -> void:   # (the cup it sits in)
			FK.turn(t, [[0.0, -0.02, IRON], [0.05, -0.02], [0.056, 0.0], [0.056, 0.022], [0.05, 0.028], [0.044, 0.022], [0.0, 0.02]], 14))
		# a chain each side of the blade, a hook on its end
		var x := sg * 0.125
		_chain(FK.s(k, "x_iron"), Vector3(x, 0.19, 0.035), 0.075, 0.0085, IRON.lightened(0.05))
		FK.sweep(FK.s(k, "x_iron"), [Vector3(x, 0.077, 0.035), Vector3(x, 0.045, 0.035), Vector3(x + sg * 0.008, 0.024, 0.035), Vector3(x + sg * 0.028, 0.018, 0.035), Vector3(x + sg * 0.042, 0.034, 0.035), Vector3(x + sg * 0.041, 0.056, 0.035)], [0.005, 0.005, 0.0055, 0.0055, 0.004, 0.0008], IRON.lightened(0.05), 7)
	_pendulum(k, Vector3(0, 0.19, 0.03) - f, 0.3, 2.0)
	_blade(k, "Hands/Pendulum", 0.155, 0.06)


# The blade that swings: down from its pivot `long`, `half` as wide as its edge.
static func _blade(k: Dictionary, part: String, long: float, half: float) -> void:
	FK.sweep(FK.s(k, "x_iron:" + part), [Vector3.ZERO, Vector3(0, -long + half * 0.7, 0)], [0.0045, 0.0045], IRON, 7)
	var y := -long + half
	var st := FK.s(k, "x_steel:" + part)
	var steel := Color(0.72, 0.7, 0.7)
	for sg: float in [1.0, -1.0]:   # (thick along its middle, down to a bright edge)
		for i in 14:
			var q := []
			for ii: int in [i, i + 1]:
				var a := PI + PI * ii / 14.0
				q.append([cos(a), sin(a)])
			var hub := func(e: Array, r: float, z: float, c: Color) -> Array:
				return [Vector3(e[0] * r, y + e[1] * r + (1.0 - absf(e[1])) * half * 0.22 * (r / half), z * sg), c, Vector2(e[0], e[1]) * r]
			FK.grp(st, 0.2)
			FK.quad(st, hub.call(q[0], half * 0.2, 0.0055, steel.darkened(0.35)), hub.call(q[1], half * 0.2, 0.0055, steel.darkened(0.35)), hub.call(q[1], half * 0.8, 0.004, steel.darkened(0.25)), hub.call(q[0], half * 0.8, 0.004, steel.darkened(0.25)), Vector3(0, 0, sg))
			FK.grp(st, 0.2)
			FK.quad(st, hub.call(q[0], half * 0.8, 0.004, steel), hub.call(q[1], half * 0.8, 0.004, steel), hub.call(q[1], half, 0.0002, steel.lightened(0.2)), hub.call(q[0], half, 0.0002, steel.lightened(0.2)), Vector3(q[0][0] * 0.3, q[0][1] * 0.3, sg))
	_ring(k, "x_iron:" + part, Vector3(0, y, -0.009), [[0.0, 0.0], [half * 0.3, 0.0], [half * 0.3, 0.018], [0.0, 0.02]], IRON, 12)


# ---------------------------------------------------------------- standing

static func _molding(st: SurfaceTool, y: float, size: Vector2, col: Color, steps: Array) -> void:   # (steps of [height, how far out])
	for e: Array in steps:
		FK.chunk(st, Vector3(0, y + float(e[0]) * 0.5, 0), Vector3(size.x + 2.0 * float(e[1]), e[0], size.y + 2.0 * float(e[1])), 0.006, col, Basis(), 0.1, 2)
		y += float(e[0]) - 0.0006


# A tall case of walnut: a brass pendulum and two weights behind its door, the moon over its dial.
static func _grandfather(k: Dictionary) -> void:
	var w := FK.s(k, "x_wood")
	var dark := WALNUT.darkened(0.25)
	_molding(w, 0.0, Vector2(0.46, 0.25), dark, [[0.07, 0.02], [0.02, 0.01]])
	FK.casing(w, Vector3(0, 0.27, 0), Vector3(0.45, 0.38, 0.245), 0.008, WALNUT)
	FK.chunk(w, Vector3(0, 0.27, 0.124), Vector3(0.33, 0.26, 0.016), 0.006, WALNUT.lightened(0.08), Basis(), 0.5, 2)
	_molding(w, 0.458, Vector2(0.38, 0.215), dark, [[0.022, 0.026], [0.02, 0.012]])
	# the trunk, open in front behind its door's frame
	var y0 := 0.498
	var y1 := 1.33
	var hw := 0.18
	var outer := [Vector2(-hw, y0), Vector2(hw, y0), Vector2(hw, y1), Vector2(-hw, y1)]
	var win := [Vector2(-0.125, y0 + 0.06), Vector2(0.125, y0 + 0.06), Vector2(0.125, y1 - 0.06), Vector2(-0.125, y1 - 0.06)]
	_frame(w, outer, win, -0.1, 0.1, -0.085, WALNUT)
	FK.grp(w)
	FK.quad(w, [Vector3(-hw, y0, -0.1), WALNUT, Vector2.ZERO], [Vector3(hw, y0, -0.1), WALNUT, Vector2.ZERO], [Vector3(hw, y1, -0.1), WALNUT, Vector2.ZERO], [Vector3(-hw, y1, -0.1), WALNUT, Vector2.ZERO], Vector3.FORWARD)
	FK.grp(w)
	var in_ := []
	for p: Vector2 in win:
		in_.append([Vector3(p.x, p.y, -0.0848), WALNUT.darkened(0.45), p])
	FK.quad(w, in_[0], in_[1], in_[2], in_[3], Vector3.BACK)
	# the door's own frame, and its brass knob
	_frame(w, [win[0] + Vector2(-0.022, -0.022), win[1] + Vector2(0.022, -0.022), win[2] + Vector2(0.022, 0.022), win[3] + Vector2(-0.022, 0.022)],
			[win[0] + Vector2(0.008, 0.008), win[1] + Vector2(-0.008, 0.008), win[2] + Vector2(-0.008, -0.008), win[3] + Vector2(0.008, -0.008)], 0.0995, 0.112, 0.094, dark)
	_ring(k, "x_gilt", Vector3(0.136, 0.93, 0.1115), [[0.004, 0.0], [0.004, 0.008], [0.009, 0.012], [0.008, 0.019], [0.0, 0.021]], BRASS, 12)
	for sg: float in [-1.0, 1.0]:   # reeded corners
		FK.into(w, Transform3D(Basis(), Vector3(sg * 0.178, y0, 0.1)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0, 0.0, dark], [0.017, 0.004], [0.014, 0.03], [0.0115, 0.05], [0.0115, 0.78], [0.014, 0.8], [0.017, 0.828], [0.0, 0.832]], 1), 12))
	_molding(w, y1 - 0.002, Vector2(0.38, 0.215), dark, [[0.02, 0.012], [0.024, 0.032]])
	# the hood: the dial, the moon in an arch over it
	var h0 := 1.371
	FK.casing(w, Vector3(0, h0 + 0.215, -0.005), Vector3(0.44, 0.43, 0.25), 0.006, WALNUT)
	var dz := 0.1215
	var c := Vector3(0, h0 + 0.185, dz)
	var plate := _mirrored([Vector2(0.0, h0 + 0.02), Vector2(0.166, h0 + 0.02), Vector2(0.166, h0 + 0.33)] + _arc(Vector2(0, h0 + 0.33), 0.125, 0.0, PI * 0.5, 10))
	_cut(FK.s(k, "x_gilt"), plate, Vector2(0, h0 + 0.3), dz - 0.004, dz, BRASS, false)
	var st := FK.s(k, "k_dial")
	FK.grp(st)
	var m := Vector3(0, h0 + 0.332, dz + 0.0015)
	var lean := func(a: float) -> Array: return [m + Vector3(cos(a), sin(a), 0) * 0.112, Color.WHITE, _uv("moon", cos(a), sin(a) * 1.0 - 0.38)]
	for j in 20:
		FK.tri(st, [m, Color.WHITE, _uv("moon", 0, -0.38)], lean.call(PI * j / 20.0), lean.call(PI * (j + 1) / 20.0), Vector3.BACK)
	_ring(k, "x_gilt", c, [[0.158, -0.002], [0.158, 0.006], [0.15, 0.009], [0.143, 0.006]], BRASS, 48)
	_dial(k, "enamel", c + Vector3(0, 0, 0.0045), 0.146)
	_hands(k, "x_iron", c + Vector3(0, 0, 0.0045), 0.138, "spade", BLACK)
	for sg: float in [-1.0, 1.0]:
		for q: float in [0.05]:
			_studs(k, "x_gilt", Vector3(sg * 0.14, h0 + q, dz), 0.0, 1, 0.012, BRASS)
		# columns at its corners
		FK.into(w, Transform3D(Basis(), Vector3(sg * 0.207, h0, 0.125)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0, 0.0, dark], [0.021, 0.003], [0.021, 0.02], [0.0135, 0.035], [0.015, 0.17], [0.0125, 0.385], [0.021, 0.405], [0.021, 0.426], [0.0, 0.429]], 2), 14))
	_molding(w, h0 + 0.428, Vector2(0.44, 0.25), dark, [[0.02, 0.008], [0.022, 0.026]])
	# two swan necks and what stands between them
	var top := h0 + 0.4685
	for sg: float in [-1.0, 1.0]:
		var neck := []
		var nr := []
		for i in 15:
			var u := i / 14.0
			neck.append(Vector3(sg * lerpf(0.232, 0.052, u), top + 0.016 + 0.125 * smoothstep(0.1, 0.95, u), 0.125))
			nr.append(Vector2(0.019, 0.016))
		FK.sweep(w, neck, nr, dark, 8, 0.2, Vector3.UP)
		_ring(k, "x_gilt", Vector3(sg * 0.05, top + 0.142, 0.139), [[0.0, -0.03], [0.026, -0.03], [0.026, 0.002], [0.018, 0.008], [0.009, 0.004], [0.0, 0.01]], BRASS, 18)
		var back := [Vector2(sg * 0.235, top - 0.001)]
		for i in 15:
			back.append(Vector2((neck[i] as Vector3).x, (neck[i] as Vector3).y))
		back.append(Vector2(sg * 0.05, top - 0.001))
		_cut(w, back, Vector2(sg * 0.075, top + 0.01), 0.085, 0.118, WALNUT)
	FK.chunk(w, Vector3(0, top + 0.028, 0.105), Vector3(0.05, 0.058, 0.05), 0.004, dark, Basis(), 0.1, 2)
	FK.into(FK.s(k, "x_gilt"), Transform3D(Basis(), Vector3(0, top + 0.055, 0.105)), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.018, 0.0, BRASS], [0.011, 0.012], [0.03, 0.045], [0.028, 0.065], [0.01, 0.085], [0.008, 0.1], [0.012, 0.11], [0.005, 0.14], [0.0, 0.175]], 3), 18))
	# behind the door
	for sg: float in [-1.0, 1.0]:
		var x := sg * 0.075
		FK.sweep(FK.s(k, "x_gilt"), [Vector3(x, 1.275, -0.035), Vector3(x, 1.0 - 0.09 * sg, -0.035)], [0.0022, 0.0022], BRASS, 5)
		FK.into(FK.s(k, "x_gilt"), Transform3D(Basis(), Vector3(x, 0.8 - 0.09 * sg, -0.035)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, 0.0, BRASS], [0.026, 0.004], [0.026, 0.004, null, true], [0.027, 0.01], [0.027, 0.18], [0.026, 0.186], [0.026, 0.186, null, true], [0.008, 0.19], [0.006, 0.205], [0.0, 0.206]], 16))
	_pendulum(k, Vector3(0, 1.27, 0.005) - (c + Vector3(0, 0, 0.0045)), 0.075, 2.0)
	FK.sweep(FK.s(k, "x_wood:Hands/Pendulum"), [Vector3.ZERO, Vector3(0, -0.6, 0)], [Vector2(0.007, 0.0025), Vector2(0.007, 0.0025)], WALNUT.lightened(0.25), 6)
	_ring(k, "x_gilt:Hands/Pendulum", Vector3(0, -0.6, -0.01), [[0.0, 0.0], [0.05, 0.003], [0.058, 0.01], [0.05, 0.018], [0.03, 0.023], [0.0, 0.025]], BRASS, 32)


static func _arc(c: Vector2, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# A mantelpiece's: a hump of walnut on a long foot, a brass rim.
static func _mantel(k: Dictionary) -> void:
	var w := FK.s(k, "x_wood")
	var dark := WALNUT.darkened(0.2)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			FK.into(FK.s(k, "x_gilt"), Transform3D(Basis(), Vector3(sx * 0.225, 0, sz * 0.066)), func(t: SurfaceTool) -> void:
				FK.turn(t, FK.curve([[0.0, 0.0, BRASS], [0.012, 0.002], [0.0185, 0.012], [0.012, 0.024], [0.0, 0.026]], 2), 12))
	_molding(w, 0.022, Vector2(0.5, 0.15), dark, [[0.026, 0.02], [0.016, 0.008]])
	var c := Vector2(0, 0.215)
	var half := [Vector2(0.245, 0.0625), Vector2(0.245, 0.092)]
	for i in range(1, 9):   # the slope up from its shoulder, hollow
		var u := i / 8.0
		half.append(Vector2(lerpf(0.245, 0.142, u), 0.092 + 0.103 * pow(u, 2.3)))
	half.append_array(_arc(c, 0.155, 0.17, PI * 0.5, 16))
	_cut(w, _mirrored(half), Vector2(0, 0.064), -0.066, 0.066, WALNUT, true, true)
	_ring(k, "x_gilt", Vector3(c.x, c.y, 0.0655), [[0.137, 0.0], [0.139, 0.01], [0.134, 0.02], [0.125, 0.0225], [0.117, 0.017], [0.114, 0.008]], BRASS, 48)
	var f := Vector3(c.x, c.y, 0.0755)
	_dial(k, "enamel", f, 0.1165)
	_hands(k, "x_iron", f, 0.108, "spade", BLACK)
	for sg: float in [-1.0, 1.0]:   # brass inlay on its shoulders
		_cut(FK.s(k, "x_gilt"), [Vector2(sg * 0.222, 0.08), Vector2(sg * 0.2, 0.093), Vector2(sg * 0.178, 0.08), Vector2(sg * 0.2, 0.067)], Vector2(sg * 0.2, 0.08), 0.066, 0.0685, BRASS, false)


# A castle's, older than minute hands: iron bars, wheels, a bell and its hammer, on an oak stand.
static func _castle(k: Dictionary) -> void:
	var oak := Color(0.4, 0.27, 0.16)
	var w := FK.s(k, "x_wood")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			FK.chunk(w, Vector3(sx * 0.19, 0.36, sz * 0.19), Vector3(0.06, 0.72, 0.06), 0.008, oak.darkened(0.06 * (sx * sz + 1.0)), Basis(), 0.2 + 0.1 * sx + 0.05 * sz)
	for sg: float in [-1.0, 1.0]:
		FK.chunk(FK.s(k, "x_plank"), Vector3(0, 0.17, sg * 0.19), Vector3(0.33, 0.05, 0.036), 0.006, oak.lightened(0.05), Basis(), 0.6)
		FK.chunk(FK.s(k, "x_plank"), Vector3(0, 0.655, sg * 0.19), Vector3(0.33, 0.09, 0.036), 0.006, oak.lightened(0.05), Basis(), 0.8)
		FK.chunk(FK.s(k, "x_beam"), Vector3(sg * 0.19, 0.17, 0), Vector3(0.036, 0.05, 0.33), 0.006, oak.lightened(0.05), Basis(), 0.3)
		FK.chunk(FK.s(k, "x_beam"), Vector3(sg * 0.19, 0.655, 0), Vector3(0.036, 0.09, 0.33), 0.006, oak.lightened(0.05), Basis(), 0.4)
	for i in 3:
		FK.chunk(FK.s(k, "x_plank"), Vector3(0, 0.735, -0.1665 + 0.1665 * i), Vector3(0.5, 0.034, 0.163), 0.006, oak.lightened(0.03 * i), Basis(), 0.15 * i)
	var ir := FK.s(k, "x_iron")
	var y0 := 0.752
	var y1 := 1.27
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			FK.chunk(ir, Vector3(sx * 0.15, (y0 + y1) * 0.5, sz * 0.12), Vector3(0.024, y1 - y0, 0.024), 0.004, IRON, Basis(Vector3.UP, 0.0), 0.2, 2)
			FK.into(ir, Transform3D(Basis(), Vector3(sx * 0.15, y1 - 0.002, sz * 0.12)), func(t: SurfaceTool) -> void:
				FK.turn(t, FK.curve([[0.013, 0.0, IRON], [0.008, 0.012], [0.018, 0.034], [0.0, 0.075]], 3), 8))
	for y: float in [y0 + 0.02, y1 - 0.035]:
		for sg: float in [-1.0, 1.0]:
			FK.chunk(ir, Vector3(0, y, sg * 0.12), Vector3(0.279, 0.028, 0.014), 0.003, IRON, Basis(), 0.4, 2)
			FK.chunk(ir, Vector3(sg * 0.15, y, 0), Vector3(0.014, 0.028, 0.219), 0.003, IRON, Basis(), 0.5, 2)
	# the wheels between them, on their axles, front to back
	for e: Array in [[Vector3(0.02, 0.93, -0.04), 0.105, 30, 0.1], [Vector3(-0.045, 1.09, -0.075), 0.085, 24, 0.4], [Vector3(0.05, 1.12, -0.01), 0.05, 14, 0.2]]:
		_wheel(k, e[0], e[1], e[2], e[3])
	# the drum with its rope and the stone that drives it
	FK.sweep(w, [Vector3(0.02, 0.93, -0.105), Vector3(0.02, 0.93, -0.052)], [0.034, 0.034], oak.lightened(0.1), 14, 0.1)
	FK.sweep(FK.s(k, "x_rope"), [Vector3(0.055, 0.93, -0.08), Vector3(0.055, 0.6, -0.08), Vector3(0.055, 0.47, -0.08)], [0.0065, 0.0065, 0.0065], Color(0.66, 0.54, 0.36), 7)
	FK.into(FK.s(k, "x_stone"), Transform3D(Basis(), Vector3(0.055, 0.29, -0.08)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0, 0.0, Color(0.5, 0.48, 0.45)], [0.048, 0.004], [0.055, 0.02], [0.05, 0.15], [0.036, 0.17], [0.014, 0.182], [0.0, 0.183]], 14))
	# the dial, before it all
	var c := Vector3(0, 1.03, 0.136)
	_ring(k, "x_iron", c, [[0.0, -0.006], [0.198, -0.006], [0.198, -0.006, null, true], [0.203, 0.0], [0.203, 0.014], [0.198, 0.019], [0.186, 0.019], [0.182, 0.006]], IRON, 48)
	_studs(k, "x_gilt", c + Vector3(0, 0, 0.0185), 0.1925, 12, 0.006, BRASS)
	_dial(k, "castle", c + Vector3(0, 0, 0.007), 0.1835)
	var f := c + Vector3(0, 0, 0.007)
	k["@Hands"] = [Transform3D(Basis(), f), null]
	_hand(k, "Hour", "x_gilt", 0.158, "lance", 0.004, GOLD, 1.25)
	_ring(k, "x_gilt:Hands", Vector3.ZERO, [[0.011, 0.0], [0.011, 0.008], [0.006, 0.012], [0.0, 0.013]], GOLD, 14)
	# the bell in its hoops, the hammer beside it, the bar that swings to and fro on top of its works
	for q in 2:
		var pts := []
		for i in 15:
			var a := PI * i / 14.0
			var o := Vector3(cos(a) * 0.15, 0, cos(a) * (0.12 if q == 0 else -0.12))
			pts.append(Vector3(o.x, y1 - 0.02 + 0.3 * pow(sin(a), 0.8), o.z))
		var rr := []
		rr.resize(15)
		rr.fill(0.008 if q == 0 else 0.0078)
		FK.sweep(ir, pts, rr, IRON, 7, 0.3, Vector3.UP)
	FK.into(ir, Transform3D(Basis(), Vector3(0, y1 + 0.272, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.0, -0.03, IRON], [0.012, -0.024], [0.016, 0.004], [0.007, 0.018], [0.0145, 0.034], [0.0, 0.062]], 3), 10))
	FK.into(FK.s(k, "x_gilt"), Transform3D(Basis(), Vector3(0, y1 + 0.092, 0)), func(t: SurfaceTool) -> void:
		var bronze := Color(0.62, 0.43, 0.2, 0.0)
		FK.turn(t, FK.curve([[0.084, 0.0, bronze], [0.074, 0.018], [0.06, 0.05], [0.053, 0.09], [0.047, 0.117], [0.025, 0.134], [0.009, 0.137], [0.009, 0.155], [0.0, 0.156]], 3), 28)
		FK.turn(t, [[0.0, 0.112, bronze.darkened(0.55)], [0.043, 0.106], [0.049, 0.08], [0.056, 0.045], [0.07, 0.015], [0.084, 0.0]], 28))
	k["@Hammer"] = [Transform3D(Basis(), Vector3(0.112, y1 - 0.02, 0.0)), null]
	var hm := FK.s(k, "x_iron:Hammer")
	FK.sweep(hm, [Vector3.ZERO, Vector3(0.012, 0.07, 0), Vector3(0.004, 0.14, 0)], [0.0055, 0.005, 0.005], IRON, 7)
	FK.sweep(hm, [Vector3(-0.0245, 0.14, 0), Vector3(0.028, 0.14, 0)], [0.0125, 0.0145], IRON.lightened(0.06), 10)
	k["@Hands/Foliot"] = [Transform3D(Basis(), Vector3(0, y1 + 0.035, 0) - f), [Vector3.UP, 0.5, 2.0]]
	var fo := FK.s(k, "x_iron:Hands/Foliot")
	FK.sweep(fo, [Vector3(-0.115, 0, 0), Vector3(0.115, 0, 0)], [Vector2(0.004, 0.0065), Vector2(0.004, 0.0065)], IRON, 6, 0.2, Vector3.BACK)
	FK.sweep(fo, [Vector3(0, -0.14, 0), Vector3(0, 0.02, 0)], [0.005, 0.005], IRON, 6)
	for sg: float in [-1.0, 1.0]:
		FK.into(fo, Transform3D(Basis(), Vector3(sg * 0.1, -0.036, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, 0.0, IRON], [0.012, 0.001], [0.0125, 0.02], [0.004, 0.026], [0.003, 0.033], [0.0, 0.0335]], 9))


static func _wheel(k: Dictionary, at: Vector3, r: float, teeth: int, seed: float) -> void:
	var st := FK.s(k, "x_iron")
	var col := IRON.lightened(0.14)
	var out := []
	var inn := []
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4.0) + seed
		var rr := r * (1.0 if i % 4 < 2 else 0.9)
		out.append(Vector2(at.x + cos(a) * rr, at.y + sin(a) * rr))
		inn.append(Vector2(at.x + cos(a) * r * 0.76, at.y + sin(a) * r * 0.76))
	for sg: float in [1.0, -1.0]:   # (its rim, both ways; the teeth's own sides from the front one)
		FK.grp(st, seed)
		for i in out.size():
			var j := (i + 1) % out.size()
			var c := []
			for p: Vector2 in [out[i], out[j], inn[j], inn[i]]:
				c.append([Vector3(p.x, p.y, at.z + sg * 0.006), col, p])
			FK.quad(st, c[0], c[1], c[2], c[3], Vector3(0, 0, sg))
	FK.grp(st, seed)
	for e: Array in [[out, 1.0], [inn, -1.0]]:
		for i in out.size():
			var a: Vector2 = e[0][i]
			var b: Vector2 = e[0][(i + 1) % out.size()]
			var o := Vector2(b.y - a.y, a.x - b.x) * float(e[1])
			FK.quad(st, [Vector3(a.x, a.y, at.z - 0.006), col, a], [Vector3(b.x, b.y, at.z - 0.006), col, b], [Vector3(b.x, b.y, at.z + 0.006), col, b], [Vector3(a.x, a.y, at.z + 0.006), col, a], Vector3(o.x, o.y, 0))
	for i in 2:
		var a := PI * 0.5 * i + seed
		var d := Vector3(cos(a), sin(a), 0) * r * 0.79
		FK.sweep(st, [at - d, at + d], [Vector2(0.007, 0.0045), Vector2(0.007, 0.0045 + 0.0004 * i)], col, 6, seed, Vector3(-sin(a), cos(a), 0), false)
	FK.sweep(st, [Vector3(at.x, at.y, -0.118), Vector3(at.x, at.y, 0.118)], [0.0055, 0.0055], IRON, 7)
	FK.sweep(st, [at - Vector3(0, 0, 0.013), at + Vector3(0, 0, 0.013)], [0.014, 0.014], col, 10)


# A pillar of white marble; on it a gilded clock with wings and a halo.
static func _angel(k: Dictionary) -> void:
	var st := FK.s(k, "x_enamel")
	var mar := FK.s(k, "x_stone")
	FK.chunk(mar, Vector3(0, 0.035, 0), Vector3(0.42, 0.07, 0.42), 0.008, MARBLE)
	FK.turn(mar, FK.curve([[0.0, 0.068, MARBLE], [0.185, 0.07], [0.196, 0.09], [0.185, 0.112], [0.165, 0.12], [0.163, 0.132], [0.172, 0.146], [0.16, 0.162], [0.142, 0.175]], 3), 32)
	FK.turn(mar, [[0.143, 0.172, MARBLE], [0.139, 0.2], [0.136, 0.5], [0.126, 0.95], [0.124, 1.0]], 96, 0.2, func(_v: float, a: float) -> float: return 1.0 - 0.055 * pow(absf(sin(a * 8.0)), 0.7))
	_hoop(FK.s(k, "x_gilt"), Vector3(0, 0.186, 0), 0.141, 0.009, GOLD, Basis(), 36, 8)
	_hoop(FK.s(k, "x_gilt"), Vector3(0, 1.0, 0), 0.125, 0.009, GOLD, Basis(), 36, 8)
	FK.turn(mar, FK.curve([[0.12, 1.0, MARBLE], [0.128, 1.03], [0.165, 1.075], [0.175, 1.09], [0.0, 1.092]], 3), 32)
	FK.chunk(mar, Vector3(0, 1.112, 0), Vector3(0.38, 0.044, 0.38), 0.008, MARBLE)
	# the clock on it: a drum on a small foot
	var c := Vector3(0, 1.385, 0)
	FK.into(FK.s(k, "x_gilt"), Transform3D(Basis(), Vector3(0, 1.132, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.0, 0.0, GOLD], [0.12, 0.002], [0.12, 0.018], [0.075, 0.032], [0.05, 0.05], [0.06, 0.09], [0.0, 0.095]], 3), 28))
	var z := 0.075
	_ring(k, "x_gilt", c, [[0.0, -z], [0.16, -z], [0.16, -z, null, true], [0.178, -z + 0.008], [0.182, -z + 0.022], [0.172, -z + 0.034], [0.172, z - 0.034], [0.182, z - 0.022], [0.18, z - 0.006], [0.17, z], [0.158, z - 0.002], [0.152, z - 0.012]], GOLD, 56)
	_studs(k, "x_enamel", c + Vector3(0, 0, z - 0.0015), 0.17, 24, 0.0062, Color(0.97, 0.95, 0.92))
	var f := c + Vector3(0, 0, z - 0.0105)
	_dial(k, "heaven", f, 0.1535)
	_hands(k, "x_gilt", f, 0.14, "ray", Color(0.55, 0.36, 0.1, 0.0))
	for sg: float in [-1.0, 1.0]:
		_wing(st, c + Vector3(sg * 0.14, 0.02, -0.03), sg, 0.33, Color(0.97, 0.96, 0.94), 0.42)
		_wing_back(k, st, c + Vector3(sg * 0.14, 0.02, -0.03), sg)
	_hoop(FK.s(k, "x_gilt"), c + Vector3(0, 0.27, 0), 0.115, 0.0105, GOLD, Basis(Vector3.RIGHT, 0.16), 44, 8)
	for i in 3:   # (what holds it up: three fine rods)
		var a := TAU * i / 3.0 + PI * 0.5
		FK.sweep(FK.s(k, "x_gilt"), [c + Vector3(cos(a) * 0.05, 0.166, -sin(a) * 0.04), c + Vector3(cos(a) * 0.112, 0.27 + 0.018 * sin(a), -sin(a) * 0.112)], [0.003, 0.0026], GOLD, 6)


static func _wing_back(_k: Dictionary, st: SurfaceTool, at: Vector3, sg: float) -> void:   # (a gilded boss where it joins)
	FK.into(st, Transform3D(Basis(), at + Vector3(sg * 0.012, 0.01, 0.012)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.036, 0.05, 0.03), Color(0.97, 0.96, 0.94), 8, 12))


# A coffin on its foot: a burning dial where the face would be, a blade swinging where the heart was, horns.
static func _coffin(k: Dictionary) -> void:
	var w := FK.s(k, "x_wood")
	var red := Color(0.3, 0.05, 0.045)
	_molding(w, 0.0, Vector2(0.5, 0.29), EBONY, [[0.06, 0.03], [0.03, 0.012]])
	var y0 := 0.088
	var outer := [Vector2(-0.2, y0), Vector2(0.2, y0), Vector2(0.335, 1.32), Vector2(0.2, 1.78), Vector2(-0.2, 1.78), Vector2(-0.335, 1.32)]
	var mid := Vector2(0, 1.1)
	var inset := func(by: float) -> Array:
		var out := []
		var m := outer.size()
		for i in m:   # (each side moved in by as much)
			var a: Vector2 = outer[(i + m - 1) % m]
			var b: Vector2 = outer[i]
			var c: Vector2 = outer[(i + 1) % m]
			var n0 := (b - a).normalized().orthogonal()
			var n1 := (c - b).normalized().orthogonal()
			if n0.dot(mid - b) < 0.0:
				n0 = -n0
			if n1.dot(mid - b) < 0.0:
				n1 = -n1
			out.append(Geometry2D.line_intersects_line(a + n0 * by, b - a, b + n1 * by, c - b))
		return out
	_frame(w, outer, inset.call(0.05), -0.13, 0.115, -0.1, EBONY)
	_frame(w, inset.call(0.012), inset.call(0.04), 0.1145, 0.13, 0.11, EBONY.lightened(0.07))
	FK.grp(w)
	for i in 6:
		FK.tri(w, [Vector3(mid.x, mid.y, -0.13), EBONY, mid], [Vector3(outer[i].x, outer[i].y, -0.13), EBONY, outer[i]], [Vector3(outer[(i + 1) % 6].x, outer[(i + 1) % 6].y, -0.13), EBONY, outer[(i + 1) % 6]], Vector3.FORWARD)
	# its lining: red cloth, buttoned and quilted
	var lin: Array = inset.call(0.049)
	var cloth := FK.s(k, "x_leather")
	var edge := func(y: float) -> float:   # (half as wide as it is inside, at this height)
		var a: Vector2 = lin[1]
		var b: Vector2 = lin[2]
		var c: Vector2 = lin[3]
		return lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)) if y < b.y else lerpf(b.x, c.x, (y - b.y) / (c.y - b.y))
	FK.sheet(cloth, 48, 16, func(i: int, j: int) -> Array:
		var y := lerpf(lin[0].y, lin[3].y, i / 48.0)
		var x: float = edge.call(y) * (j / 8.0 - 1.0)
		var p := 0.11
		var q := absf(sin(PI * (x + y * 0.62) / p)) * absf(sin(PI * (x - y * 0.62) / p))
		return [Vector3(x, y, -0.098 + 0.026 * pow(q, 0.6)), red.lightened(0.05 * q), Vector2(x, y)], false, 0.3)
	# iron straps and nails
	for y: float in [0.3, 1.32]:
		var hw := lerpf(0.2, 0.335, (y - y0) / (1.32 - y0))
		for sg: float in [-1.0, 1.0]:
			FK.chunk(FK.s(k, "x_iron"), Vector3(sg * (hw - 0.012), y, -0.005), Vector3(0.034, 0.05, 0.262), 0.004, IRON, Basis(Vector3.BACK, 0.0), 0.3, 2)
			_studs(k, "x_iron", Vector3(sg * (hw - 0.0125), y, 0.1255), 0.0, 1, 0.011, IRON.lightened(0.14))
	# the dial, on two iron arms
	var c := Vector3(0, 1.4, 0.075)
	FK.chunk(FK.s(k, "x_iron"), Vector3(0, 1.4, 0.05), Vector3(0.6, 0.034, 0.014), 0.004, IRON, Basis(), 0.2, 2)
	_ring(k, "x_iron", c, [[0.0, -0.02], [0.2, -0.02], [0.2, -0.02, null, true], [0.212, -0.008], [0.212, 0.026], [0.204, 0.037], [0.204, 0.037, null, true], [0.186, 0.04], [0.186, 0.04, null, true], [0.18, 0.024], [0.178, 0.012]], IRON, 48)
	_studs(k, "x_bone", c + Vector3(0, 0, 0.0385), 0.195, 12, 0.0095, BONE, PI / 12.0)
	var f := c + Vector3(0, 0, 0.0145)
	_dial(k, "ember", f, 0.1795)
	_hands(k, "x_bone", f, 0.164, "claw", BONE, 1.1)
	_pendulum(k, Vector3(0, 1.2, 0.035) - f, 0.16, 2.4)
	_blade(k, "Hands/Pendulum", 0.72, 0.115)
	# horns from its shoulders, a crown of spikes between them
	for sg: float in [-1.0, 1.0]:
		var root := Vector3(sg * 0.16, 1.77, 0.0)
		_horn(FK.s(k, "x_bone"), [root, root + Vector3(sg * 0.09, 0.075, 0.01), root + Vector3(sg * 0.185, 0.13, 0.015), root + Vector3(sg * 0.235, 0.215, 0.01), root + Vector3(sg * 0.205, 0.31, 0.0)], 0.05, Color(0.33, 0.12, 0.09), 12)
		FK.into(FK.s(k, "x_iron"), Transform3D(Basis(Vector3.BACK, -sg * 0.8), root), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, -0.03, IRON], [0.056, -0.03], [0.061, 0.0], [0.061, 0.022], [0.054, 0.029], [0.047, 0.022], [0.0, 0.02]], 14))
	for i in 5:
		var h: float = [0.05, 0.08, 0.125, 0.08, 0.05][i]
		FK.into(FK.s(k, "x_iron"), Transform3D(Basis(), Vector3(-0.09 + 0.045 * i, 1.778, 0.0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.017, 0.0, IRON], [0.012, 0.014], [0.0, h]], 6))
