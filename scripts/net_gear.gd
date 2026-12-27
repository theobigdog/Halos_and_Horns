# What goes with the net courts (net_courts.gd; Dec 25). build(id, k) fills k as sports_shapes.gd's does (sports_props.gd has the
# list, and what E does), for:
#   disguises: a jumbo tennis ball, pickleball and shuttlecock (a real one is far too small to find: prop_library.gd SMALL), a wire
#     basket of balls, a ball machine, a racket bag, a player's bench
#   scenery (SMALL: real sizes, lying about): a tennis racket, a badminton racket, a pickleball paddle, a table tennis bat, each
#     with its ball; a can of tennis balls
# and the umpire's chair, a structure to climb: KINDS, make(). Metres; a thing's front is +z, the ground y = 0. All our own shapes.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
static var MS: GDScript:
	get:
		if MS == null:
			MS = load("res://scripts/medieval_shapes.gd")
		return MS
const CP = preload("res://scripts/classic_props.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var F: GDScript:
	get:
		if F == null:
			F = load("res://scripts/finish_kitchen_fittings.gd")
		return F

const FELT := Color(0.80, 0.90, 0.22, 0.05)
const PALE := Color(0.94, 0.94, 0.91, 0.3)
const DARK := Color(0.09, 0.09, 0.1, 0.3)
const STEEL := Color(0.72, 0.73, 0.75, 0.25)
const PICKLE := Color(0.93, 0.86, 0.13, 0.4)
const TENNIS_R := 0.19       # (a real one is 0.033)
const PICKLE_R := 0.185      # (0.037)
const BALL := 0.0335

const SMALL := ["sport_racket_tennis", "sport_racket_badminton", "sport_paddle_pickle", "sport_paddle_pong", "sport_ball_can"]


static func build(id: String, k: Dictionary) -> void:
	match id:
		"sport_tennis_ball": _big_ball(k)
		"sport_pickleball": _big_pickle(k)
		"sport_shuttlecock":
			k["@Ball"] = Vector3(0, 0.22, 0)
			_shuttle(k, Transform3D(Basis(), Vector3(0, -0.22, 0)), 5.3, "Ball", 20)
		"sport_ball_basket": _basket(k)
		"sport_ball_machine": _machine(k)
		"sport_racket_bag": _bag(k)
		"sport_court_bench": _bench(k)
		"sport_racket_tennis":
			_racket(k, _flat(0.013, 0.3), 0.685, Vector2(0.13, 0.168), 0.0115, 0.0155, Color(0.1, 0.12, 0.35, 0.6), Color(0.92, 0.92, 0.9, 0.5), Color(0.93, 0.93, 0.88), 16, 19, true)
			_ball(_s(k, "x_towel"), Vector3(0.12, BALL, 0.26), BALL, 10, 14, 0.3)
		"sport_racket_badminton":
			_racket(k, _flat(0.0095, 0.25), 0.675, Vector2(0.094, 0.122), 0.0055, 0.0125, Color(0.75, 0.1, 0.09, 0.6), Color(0.95, 0.95, 0.93, 0.5), Color(0.95, 0.95, 0.92), 21, 22, false)
			_shuttle(k, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 1.95), Vector3(0.22, 0.0327, 0.2)), 1.0, "", 16)
		"sport_paddle_pickle": _paddle(k)
		"sport_paddle_pong": _bat(k)
		"sport_ball_can": _can(k)


static func _s(k: Dictionary, b: String, part := "") -> SurfaceTool:
	return MS._s(k, b, part)


static func _tube(k: Dictionary, b: String, pts: Array, r, col: Color, part := "", n := 10, caps := true, seed := 0.3) -> void:
	var radii := []
	for i in pts.size():
		radii.append(r[i] if r is Array else r)
	var d: Vector3 = (pts[-1] as Vector3) - (pts[0] as Vector3)
	FK.sweep(_s(k, b, part), pts, radii, col, n, seed, Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT, caps)


# A closed ring through pts (none twice), `side` the way the first radius of its section goes.
static func _hoop(k: Dictionary, b: String, pts: Array, r, col, side_of: Callable, part := "", n := 8, seed := 0.35) -> void:
	var m := pts.size()
	var rr: Vector2 = r if r is Vector2 else Vector2(r, r)
	MS._sheet(_s(k, b, part), m, n, func(i: int, j: int) -> Array:
		var p: Vector3 = pts[i % m]
		var t := ((pts[(i + 1) % m] as Vector3) - (pts[(i + m - 1) % m] as Vector3)).normalized()
		var sd: Vector3 = side_of.call(p)
		sd = (sd - t * sd.dot(t)).normalized()
		var a := TAU * (j % n) / n
		return [p + sd * cos(a) * rr.x + t.cross(sd) * sin(a) * rr.y, col.call(i % m) if col is Callable else col, Vector2(float(i) / m, float(j) / n)],
		func(q: Vector3) -> Vector3:
			var best := 1e9
			var at := Vector3.ZERO
			for p: Vector3 in pts:
				var d := p.distance_squared_to(q)
				if d < best:
					best = d
					at = p
			return q - at, seed)


# ---------------------------------------------------------------- balls

# The curve that runs round a tennis ball (unit sphere).
static func _seam(t: float) -> Vector3:
	return Vector3(0.75 * cos(t) + 0.25 * cos(3.0 * t), 0.75 * sin(t) - 0.25 * sin(3.0 * t), 0.866 * sin(2.0 * t)).normalized()


# A ball of real size: its seam painted on (its corners are lighter near the curve).
static func _ball(st: SurfaceTool, at: Vector3, r: float, lat: int, lon: int, turn: float) -> void:
	var b := Basis(Vector3(0.3, 0.8, turn).normalized(), turn * 9.0)
	FK.into(st, Transform3D(b, at), func(t: SurfaceTool) -> void: FK.egg(t, Vector3.ONE * r, FELT, lat, lon, turn))


static func _seam_ring(k: Dictionary, at: Vector3, r: float, turn: float, wide: float, m := 40, part := "", n := 4) -> void:
	var b := Basis(Vector3(0.3, 0.8, turn).normalized(), turn * 9.0)
	var pts := []
	for i in m:
		pts.append(at + b * _seam(TAU * i / m) * r)
	_hoop(k, "x_plastic", pts, Vector2(wide * 0.35, wide), PALE, func(p: Vector3) -> Vector3: return p - at, part, n)


static func _big_ball(k: Dictionary) -> void:
	var R := TENNIS_R
	FK.sheet(_s(k, "x_macaron", "Ball"), 24, 40, func(i: int, j: int) -> Array:
		var th := PI * i / 24.0
		var a := TAU * (j % 40) / 40.0
		return [Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th)) * R, Color(FELT, 0.27), Vector2(TAU * R * j / 40.0, PI * R * i / 24.0)], true, 0.37)
	var pts := []
	for i in 96:
		pts.append(_seam(TAU * i / 96.0) * R * 1.0005)
	_hoop(k, "x_plastic", pts, Vector2(0.0022, 0.0075), Color(0.95, 0.95, 0.92, 0.1), func(p: Vector3) -> Vector3: return p, "Ball", 8)
	k["@Ball"] = Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), 0.6) * Basis(Vector3.RIGHT, 0.5), Vector3(0, R, 0))


# Forty round holes, each a dark well with a moulded lip; the weld round its middle.
static func _big_pickle(k: Dictionary) -> void:
	var R := PICKLE_R
	FK.egg(_s(k, "x_plastic", "Ball"), Vector3.ONE * R, PICKLE, 22, 36, 0.4)
	var ring := []
	for i in 72:
		var a := TAU * i / 72.0
		ring.append(Vector3(cos(a), 0, sin(a)) * R * 1.0002)
	_hoop(k, "x_plastic", ring, Vector2(0.0008, 0.0014), PICKLE.darkened(0.12), func(p: Vector3) -> Vector3: return p, "Ball", 6)
	for i in 40:
		var y := 1.0 - (i + 0.5) / 20.0
		var a := i * 2.39996
		if absf(y) < 0.1:
			y = 0.1 * signf(y)
		var q := sqrt(1.0 - y * y)
		var d := Vector3(cos(a) * q, y, sin(a) * q)
		MS._turn(_s(k, "x_plastic", "Ball"), Transform3D(MS._to(d), d * (R - 0.0012)), [[0.0162, 0.0, PICKLE.darkened(0.08)], [0.0156, 0.0026], [0.0138, 0.003], [0.013, 0.0016], [0.0, 0.0016]], 16, 0.4)
		MS._turn(_s(k, "x_cloth", "Ball"), Transform3D(MS._to(d), d * (R - 0.0012)), [[0.0128, 0.002, Color(0.11, 0.095, 0.03, 0.05)], [0.0, 0.002]], 16, 0.5)
	k["@Ball"] = Transform3D(Basis(Vector3(0.4, 1, 0.1).normalized(), 0.8) * Basis(Vector3.BACK, 0.4), Vector3(0, R, 0))


# A shuttlecock `f` times life size, its skirt's rim on y = 0, the cork up: overlapping feathers on their quills, two threads.
static func _shuttle(k: Dictionary, xf: Transform3D, f: float, part: String, lon: int) -> void:
	var foot := 0.0325 * f       # the skirt's rim, and at the cork
	var neck := 0.0128 * f
	var up := 0.062 * f
	var white := Color(0.95, 0.95, 0.92, 0.2)
	FK.place(k, xf, func(kk: Dictionary) -> void:
		for i in 16:
			var am := TAU * i / 16.0
			var half := TAU / 16.0 * 0.78
			FK.grp(_s(kk, "x_cloth"), 0.1 + 0.05 * i)
			MS._sheet(_s(kk, "x_cloth"), 8, 4, func(a: int, b: int) -> Array:
				var u := a / 8.0          # 0 at the tip on the ground, 1 where the vane ends
				var v := b / 4.0 * 2.0 - 1.0
				var wide := half * (sqrt(clampf(1.0 - pow(1.0 - minf(u / 0.32, 1.0), 2.0), 0.0, 1.0)) * (1.0 - 0.25 * smoothstep(0.7, 1.0, u)))
				var y := up * 0.68 * u + 0.004 * f * v * v * (1.0 - u) * 0.6
				var r := lerpf(foot, lerpf(foot, neck, 0.68), u) + 0.0011 * f * v * minf(u / 0.2, 1.0)   # (each over the next one's edge)
				var g := am + wide * v
				return [Vector3(cos(g) * r, y, sin(g) * r), white.darkened(0.05 + 0.10 * absf(v) * 0.5), Vector2(v, u)],
				func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 0.1 + 0.05 * i)
			var d := Vector3(cos(am), 0, sin(am))
			_tube(kk, "x_plastic", [d * (foot + 0.0002 * f) + Vector3(0, up * 0.05, 0), d * (neck + 0.0004 * f) + Vector3(0, up, 0)], [0.00035 * f, 0.0009 * f], Color(0.93, 0.92, 0.86, 0.3), "", 5)
		for e: Array in [[0.74, 0.0], [0.86, 0.3]]:
			var ring := []
			var r := lerpf(foot, neck, e[0]) + 0.0009 * f
			for i in 32:
				ring.append(Vector3(cos(TAU * i / 32.0) * r, up * float(e[0]), sin(TAU * i / 32.0) * r))
			_hoop(kk, "x_cloth", ring, 0.0007 * f, Color(0.88, 0.88, 0.84, 0.3), func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z), "", 5)
		# the cork in white kid, a green band where it meets the quills
		var c := 0.0135 * f
		MS._turn(_s(kk, "x_leather"), MS._at(Vector3(0, up - 0.002 * f, 0)), [[0.0, 0.0, Color(0.92, 0.91, 0.87)], [c * 0.98, 0.0], [c, 0.001 * f], [c, 0.012 * f], [c * 0.94, 0.0165 * f], [c * 0.8, 0.0205 * f], [c * 0.55, 0.0235 * f], [c * 0.28, 0.025 * f], [0.0, 0.0255 * f]], lon + 8, 0.3)
		MS._turn(_s(kk, "x_cloth"), MS._at(Vector3(0, up - 0.0006 * f, 0)), [[c, 0.0, Color(0.1, 0.42, 0.24, 0.3)], [c * 1.035, 0.0006 * f], [c * 1.035, 0.0046 * f], [c, 0.0052 * f]], lon + 8, 0.35)
	, part)


# ---------------------------------------------------------------- rackets

# Lying flat, a face up, its handle along -x (turned by `yaw`), its middle `y` up.
static func _flat(y: float, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, -PI * 0.5), Vector3(0, y, 0))


# A racket standing up in x and y: its butt at y = -long / 2, the head at the top. `head`: half its hoop, rod: half the frame's depth,
# a handle `grip` thick, nx and ny strings. A tennis racket's throat is open.
static func _racket(k: Dictionary, xf: Transform3D, long: float, head: Vector2, rod: float, grip: float, col: Color, col2: Color, string: Color, nx: int, ny: int, open: bool) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var cy := long * 0.5 - head.y
		var c := Vector3(0, cy, 0)
		var pts := []
		for i in 56:
			var a := TAU * i / 56.0
			var e := 1.0 + 0.03 * sin(a * 2.0) * sin(a * 2.0)
			pts.append(c + Vector3(cos(a) * head.x * e, sin(a) * head.y * e, 0))
		_hoop(kk, "x_paint", pts, Vector2(rod * 0.62 if open else rod * 0.8, rod), func(i: int) -> Color: return col2 if (i > 9 and i < 19) or absi(i - 42) < 3 else col, func(p: Vector3) -> Vector3: return p - c, "", 10)
		# strings: over and under is too fine to see, so one way lies a hair over the other
		for i in nx:
			var x := (float(i) + 0.5) / nx * 2.0 - 1.0
			var h := head.y * sqrt(1.0 - x * x * 0.985)
			_tube(kk, "x_plastic", [c + Vector3(x * head.x, -h, 0.0007), c + Vector3(x * head.x, h, 0.0007)], 0.0007 if open else 0.00045, string, "", 3, false)
		for i in ny:
			var y := (float(i) + 0.5) / ny * 2.0 - 1.0
			var w := head.x * sqrt(1.0 - y * y * 0.985)
			_tube(kk, "x_plastic", [c + Vector3(-w, y * head.y, -0.0007), c + Vector3(w, y * head.y, -0.0007)], 0.0007 if open else 0.00045, string, "", 3, false)
		var butt := -long * 0.5
		var gl := long * (0.30 if open else 0.26)
		var neck := butt + gl
		if open:   # the two arms of the throat running into the handle, a bridge closing the hoop between them
			for sx: float in [-1.0, 1.0]:
				_tube(kk, "x_paint", [c + Vector3(sx * head.x * 0.72, -head.y * 0.72, 0), c + Vector3(sx * head.x * 0.42, -head.y * 1.12, 0), Vector3(sx * 0.018, neck + 0.05, 0), Vector3(sx * 0.0085, neck - 0.01, 0)], [rod * 0.8, rod * 0.85, rod * 0.9, rod * 0.9], col, "", 10)
		else:
			_tube(kk, "x_paint", [Vector3(0, neck - 0.01, 0), Vector3(0, cy - head.y * 1.0, 0)], 0.0035, col2, "", 10)
			_tube(kk, "x_paint", [Vector3(0, cy - head.y - 0.028, 0), Vector3(0, cy - head.y + 0.002, 0)], [0.0045, 0.008], col, "", 10)
		# the grip: tape wound round it, each turn lapping the last; a cap on the butt, a collar at the top
		var prof := [[0.0, 0.0, DARK]]
		prof.append_array([[grip * 1.08, 0.0], [grip * 1.16, 0.004], [grip * 1.14, 0.012], [grip * 1.0, 0.018]])
		var turns := int(gl / 0.026)
		for i in turns:
			var y0 := lerpf(0.018, gl, float(i) / turns)
			var y1 := lerpf(0.018, gl, float(i + 1) / turns)
			prof.append([grip * 1.02, y0 + 0.002])
			prof.append([grip * 0.99, y1 - 0.003])
			prof.append([grip * 0.94, y1])
		prof.append_array([[grip * 1.02, gl + 0.001, col2], [grip * 1.0, gl + 0.01], [grip * 0.5, gl + 0.013], [0.0, gl + 0.013]])
		MS._turn(_s(kk, "x_leather"), Transform3D(Basis().scaled(Vector3(1, 1, 0.86)), Vector3(0, butt, 0)), prof, 16, 0.4))


# A pickleball paddle, face up on its edge guard; its ball by it.
static func _paddle(k: Dictionary) -> void:
	var xf := _flat(0.0083, 0.35)
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var out := []      # the blade's outline: a tall box with round corners, drawn in to the handle
		for e: Array in [[0.0, 0.21], [0.05, 0.209], [0.078, 0.2], [0.093, 0.182], [0.0995, 0.15], [0.1, 0.05], [0.099, 0.0], [0.092, -0.035], [0.07, -0.058], [0.035, -0.07], [0.019, -0.08]]:
			out.append(Vector2(e[0], e[1]))
		var pts := []
		for p: Vector2 in out:
			pts.append(Vector3(p.x, p.y, 0))
		for i in range(out.size() - 1, 0, -1):
			pts.append(Vector3(-out[i].x, out[i].y, 0))
		var mid := Vector3(0, 0.07, 0)
		for z: float in [1.0, -1.0]:
			var st := _s(kk, "x_plastic")
			FK.grp(st, 0.3 + z * 0.1)
			for i in pts.size():
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[(i + 1) % pts.size()]
				var zz := Vector3(0, 0, z * 0.0068)
				for ring: Array in [[0.0, 0.5], [0.5, 1.0]]:
					var ca := Color(0.13, 0.3, 0.62, 0.35)
					var cb := Color(0.07, 0.16, 0.36, 0.35)
					var c0 := ca.lerp(cb, ring[0])
					var c1 := ca.lerp(cb, ring[1])
					FK.quad(st, [mid.lerp(a, ring[0]) + zz, c0, Vector2(a.x, a.y)], [mid.lerp(b, ring[0]) + zz, c0, Vector2(b.x, b.y)], [mid.lerp(b, ring[1]) + zz, c1, Vector2(b.x, b.y)], [mid.lerp(a, ring[1]) + zz, c1, Vector2(a.x, a.y)], Vector3(0, 0, z))
			# (a stripe across the face, let in a hair proud of it)
			FK.chunk(_s(kk, "x_plastic"), Vector3(0, 0.105, z * 0.0069), Vector3(0.185, 0.026, 0.0008), 0.0003, Color(0.93, 0.62, 0.1, 0.5), Basis(Vector3.BACK, 0.0), 0.5, 2)
			FK.chunk(_s(kk, "x_plastic"), Vector3(0, 0.08, z * 0.0069), Vector3(0.18, 0.008, 0.0008), 0.0003, PALE, Basis(), 0.55, 2)
		_hoop(kk, "x_plastic", pts, Vector2(0.0022, 0.0082), DARK, func(p: Vector3) -> Vector3: return p - mid, "", 8)
		var prof := [[0.0, 0.0, DARK], [0.0175, 0.0], [0.0188, 0.004], [0.0182, 0.012], [0.0165, 0.017]]
		for i in 5:
			prof.append_array([[0.0168, 0.018 + i * 0.021], [0.0163, 0.036 + i * 0.021], [0.0155, 0.0385 + i * 0.021]])
		prof.append_array([[0.0165, 0.127, Color(0.93, 0.62, 0.1, 0.5)], [0.016, 0.134], [0.0, 0.134]])
		MS._turn(_s(kk, "x_leather"), Transform3D(Basis().scaled(Vector3(1, 1, 0.5)), Vector3(0, -0.205, 0)), prof, 18, 0.4))
	var r := 0.037
	var at := Vector3(0.0, r, 0.17)
	FK.into(_s(k, "x_plastic"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.egg(t, Vector3.ONE * r, PICKLE, 12, 18, 0.5))
	for i in 30:
		var y := 1.0 - (i + 0.5) / 15.0
		var a := i * 2.39996
		var q := sqrt(1.0 - y * y)
		var d := Vector3(cos(a) * q, y, sin(a) * q)
		MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(d), at + d * (r - 0.0002)), [[0.0036, 0.0, Color(0.13, 0.11, 0.03, 0.05)], [0.0036, 0.0003], [0.0, 0.0004]], 8, 0.5)


# A table tennis bat: red rubber up, black under, a pale ply between them, a flared handle; its ball.
static func _bat(k: Dictionary) -> void:
	FK.place(k, _flat(0.0125, 0.5), func(kk: Dictionary) -> void:
		var pts := []
		for i in 44:
			var a := TAU * i / 44.0 + PI * 0.5
			var r := 0.0765 * (1.0 + 0.025 * sin(a))
			var p := Vector3(cos(a) * r, sin(a) * r + 0.05, 0)
			p.y = maxf(p.y, 0.05 - 0.062 - 0.012 * (1.0 - minf(absf(p.x) / 0.04, 1.0)))   # (cut across where the handle meets it)
			pts.append(p)
		var mid := Vector3(0, 0.05, 0)
		for lay: Array in [["x_wood", -0.0032, 0.0032, 1.0, Color(0.82, 0.66, 0.44)], ["x_plastic", 0.0034, 0.0068, 0.985, Color(0.72, 0.07, 0.07, 0.35)], ["x_plastic", -0.0068, -0.0034, 0.985, Color(0.07, 0.07, 0.075, 0.35)]]:
			var st := _s(kk, lay[0])
			for z: float in [lay[1], lay[2]]:
				FK.grp(st, 0.3)
				for i in pts.size():
					var a := mid.lerp(pts[i], lay[3])
					var b := mid.lerp(pts[(i + 1) % pts.size()], lay[3])
					var zz := Vector3(0, 0, z)
					FK.tri(st, [mid + zz, lay[4], Vector2(0, 0.05)], [a + zz, lay[4], Vector2(a.x, a.y)], [b + zz, lay[4], Vector2(b.x, b.y)], Vector3(0, 0, 1.0 if z == lay[2] else -1.0))
			FK.grp(st, 0.4)
			for i in pts.size():
				var a := mid.lerp(pts[i], lay[3])
				var b := mid.lerp(pts[(i + 1) % pts.size()], lay[3])
				FK.quad(st, [a + Vector3(0, 0, lay[1]), lay[4], Vector2(a.x, a.y)], [b + Vector3(0, 0, lay[1]), lay[4], Vector2(b.x, b.y)], [b + Vector3(0, 0, lay[2]), lay[4], Vector2(b.x, b.y)], [a + Vector3(0, 0, lay[2]), lay[4], Vector2(a.x, a.y)], (a + b) * 0.5 - mid)
		MS._turn(_s(kk, "x_wood"), Transform3D(Basis().scaled(Vector3(1, 1, 0.78)), Vector3(0, -0.118, 0)), [[0.0, 0.0, Color(0.74, 0.55, 0.33)], [0.0162, 0.0], [0.0168, 0.002], [0.0145, 0.03], [0.0128, 0.07], [0.0135, 0.1], [0.012, 0.112], [0.0, 0.114]], 20, 0.3)
		for sx: float in [-1.0, 1.0]:   # (dark strips down the handle)
			_tube(kk, "x_paint", [Vector3(sx * 0.005, -0.117, 0.0122), Vector3(sx * 0.0045, -0.08, 0.0109), Vector3(sx * 0.004, -0.045, 0.0099)], 0.0011, Color(0.1, 0.18, 0.42, 0.4), "", 5))
	FK.into(_s(k, "x_plastic"), Transform3D(Basis(), Vector3(0.09, 0.02, 0.09)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3.ONE * 0.02, Color(0.95, 0.95, 0.92, 0.2), 10, 16, 0.5))


# A clear can standing open with two balls in it, its lid and the third ball beside it.
static func _can(k: Dictionary) -> void:
	var r := 0.0375
	var blue := Color(0.08, 0.2, 0.5, 0.5)
	MS._turn(_s(k, "x_paint"), MS._at(Vector3.ZERO), [[0.0, 0.0, STEEL], [r, 0.0], [r + 0.0012, 0.002], [r + 0.0012, 0.005, STEEL], [r, 0.006, blue], [r, 0.118, blue], [r, 0.119, Color(0.93, 0.8, 0.12, 0.5)], [r, 0.128]], 32, 0.3)
	MS._turn(_s(k, "x_paint"), MS._at(Vector3.ZERO), [[r, 0.128, Color(0.93, 0.8, 0.12, 0.5)], [r - 0.0012, 0.128, STEEL], [r - 0.0012, 0.006], [0.0, 0.006]], 32, 0.35)
	MS._ring(k, Vector3(0, 0.1285, 0), r - 0.0004, 0.0016, Basis(), "", 32)
	for i in 4:   # (a row of bars round the label)
		var a := 0.5 + i * TAU / 4.0
		var d := Vector3(sin(a), 0, cos(a))
		FK.chunk(_s(k, "x_paint"), d * (r + 0.0002) + Vector3(0, 0.062, 0), Vector3(0.024, 0.05, 0.0016), 0.0006, Color(0.95, 0.95, 0.93, 0.5), Basis(Vector3.UP, a), 0.4, 2)
	_ball(_s(k, "x_towel"), Vector3(0, 0.0395, 0), BALL, 8, 12, 0.2)
	_ball(_s(k, "x_towel"), Vector3(0, 0.106, 0), BALL, 14, 20, 0.5)
	_seam_ring(k, Vector3(0, 0.106, 0), BALL, 0.5, 0.0016)
	_ball(_s(k, "x_towel"), Vector3(0.085, BALL, 0.055), BALL, 14, 20, 0.8)
	_seam_ring(k, Vector3(0.085, BALL, 0.055), BALL, 0.8, 0.0016)
	MS._turn(_s(k, "x_plastic"), MS._at(Vector3(-0.07, 0, 0.065)), [[0.0, 0.004, Color(0.93, 0.93, 0.9, 0.6)], [r - 0.002, 0.004], [r - 0.001, 0.0], [r + 0.0014, 0.0], [r + 0.0014, 0.007], [r - 0.001, 0.009], [r - 0.005, 0.0075], [0.0, 0.0075]], 32, 0.4)


# ---------------------------------------------------------------- the bigger things

# Balls lying heaped in a square of half `hw` up from y: rows set into each other, the last ones in a mound.
static func _heap(k: Dictionary, c: Vector3, hw: Vector2, n: Vector2i, rows: int, seed: float, mound := true) -> void:
	for l in rows:
		var less := (l % 2) if not (mound and l == rows - 1) else 2
		for i in n.x - less:
			for j in n.y - less:
				var deep := 1 if rows > 2 else 2
				if l < rows - (2 if rows > 2 else 1) and i >= deep and j >= deep and i < n.x - less - deep and j < n.y - less - deep:
					continue   # (out of sight)
				var h: float = MS._h(i * 7.0 + j * 13.0 + l * 29.0, seed)
				var x := (i - (n.x - less - 1) * 0.5) * hw.x * 2.0 / n.x
				var z := (j - (n.y - less - 1) * 0.5) * hw.y * 2.0 / n.y
				var at := c + Vector3(x + (h - 0.5) * 0.006, BALL + l * 0.049 + h * 0.004, z + (h - 0.5) * 0.007)
				_ball(_s(k, "x_towel"), at, BALL, 6, 10, h + 0.05)
				if l == rows - 1 or (rows > 3 and l == rows - 2):
					_seam_ring(k, at, BALL, h + 0.05, 0.0016, 20, "", 3)


# A wire basket of tennis balls standing on its own two bows, which fold down as legs.
static func _basket(k: Dictionary) -> void:
	var y0 := 0.46
	var h := 0.27
	var a0 := 0.128      # half as wide at the floor, at the rim
	var a1 := 0.158
	var wire := Color(0.17, 0.35, 0.62, 0.45)
	var square := func(half: float, y: float, r: float) -> Array:
		var out := []
		for q in 4:
			for i in 5:
				var a := PI * 0.5 * q + PI * 0.5 * i / 4.0
				var corner := Vector2(1.0 if q in [0, 3] else -1.0, 1.0 if q < 2 else -1.0) * (half - r)
				out.append(Vector3(corner.x + cos(a) * r, y, corner.y + sin(a) * r))
		return out
	var flat := func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z)
	for i in 5:
		var u := i / 4.0
		_hoop(k, "x_paint", square.call(lerpf(a0, a1, u), y0 + h * u, 0.03), 0.0052 if i == 4 else 0.0026, wire, flat, "", 8 if i == 4 else 5)
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		for i in 7:
			var x := (i / 6.0 * 2.0 - 1.0) * 0.76
			_tube(k, "x_paint", [turn * Vector3(x * a0, y0, a0), turn * Vector3(x * a1, y0 + h, a1)], 0.0021, wire, "", 5, false)
	for i in 6:   # the floor's bars, as far apart as a ball just squeezes through
		var x := (i / 5.0 * 2.0 - 1.0) * 0.8 * a0
		_tube(k, "x_paint", [Vector3(x, y0, -a0), Vector3(x, y0, a0)], 0.0026, wire, "", 5, false)
	_heap(k, Vector3(0, y0 + 0.002, 0), Vector2(a0 + 0.012, a0 + 0.012), Vector2i(4, 4), 6, 0.3)
	# the two bows: from hinges at the rim down to the ground, a rubber foot on each bend
	for sx: float in [-1.0, 1.0]:
		var top := Vector3(sx * (a1 + 0.009), y0 + h - 0.02, 0)
		var pts := []
		for sz: float in [-1.0, 1.0]:
			var leg := [top + Vector3(0, 0, sz * 0.11), Vector3(sx * 0.19, 0.30, sz * 0.135), Vector3(sx * 0.205, 0.05, sz * 0.15), Vector3(sx * 0.206, 0.014, sz * 0.125)]
			if sz > 0.0:
				leg.reverse()
			pts.append_array(leg)
		_tube(k, "x_paint", pts, 0.0062, wire, "", 10)
		for sz: float in [-1.0, 1.0]:
			_tube(k, "x_plastic", [Vector3(sx * 0.2045, 0.075, sz * 0.1487), Vector3(sx * 0.2055, 0.045, sz * 0.1495), Vector3(sx * 0.206, 0.0115, sz * 0.122), Vector3(sx * 0.206, 0.0115, sz * 0.08)], 0.0112, DARK, "", 10)
			MS._turn(_s(k, "x_steel"), Transform3D(MS._to(Vector3(sx, 0, 0)), top + Vector3(-sx * 0.012, 0, sz * 0.11)), [[0.0, 0.0, STEEL], [0.011, 0.0], [0.011, 0.02], [0.007, 0.024], [0.0, 0.024]], 14)
	# a lid of wire swung open against the back, its handle
	for x: float in [-0.12, -0.06, 0.0, 0.06, 0.12]:
		_tube(k, "x_paint", [Vector3(x, y0 + h, -a1 - 0.004), Vector3(x, y0 + h + 0.13, -a1 - 0.05)], 0.0021, wire, "", 5, false)
	_tube(k, "x_paint", [Vector3(-0.14, y0 + h, -a1 - 0.004), Vector3(-0.14, y0 + h + 0.13, -a1 - 0.05), Vector3(0.14, y0 + h + 0.13, -a1 - 0.05), Vector3(0.14, y0 + h, -a1 - 0.004)], 0.0036, wire, "", 8)
	_tube(k, "x_plastic", [Vector3(-0.055, y0 + h + 0.131, -a1 - 0.0505), Vector3(0.055, y0 + h + 0.131, -a1 - 0.0505)], 0.0095, DARK, "", 12)


# A ball machine on wheels: a case with a funnel full of balls, a barrel at the front, a panel of dials on its back. E: it shoots
# one ("Shot": there only then), straight out of the front.
static func _machine(k: Dictionary) -> void:
	var body := Color(0.13, 0.32, 0.24, 0.5)
	var lite := Color(0.9, 0.9, 0.87, 0.5)
	var c := Vector3(0, 0.36, 0)
	var s := Vector3(0.46, 0.5, 0.42)
	FK.chunk(_s(k, "x_paint"), c, s, 0.045, body, Basis(), 0.3, 3)
	FK.chunk(_s(k, "x_paint"), c + Vector3(0, -0.13, 0), Vector3(s.x + 0.006, 0.045, s.z + 0.006), 0.012, lite, Basis(), 0.33, 3)
	# the funnel: a square tray flaring up, rolled at the rim, balls to the brim
	var y0 := 0.605
	var st := _s(k, "x_plastic")
	for lay: Array in [[0.17, 0.268, 0.0, 1.0], [0.155, 0.254, 0.004, -1.0]]:
		for side in 4:
			var turn := Basis(Vector3.UP, PI * 0.5 * side)
			FK.grp(st, 0.2 + 0.1 * side)
			var a: float = lay[0]
			var b: float = lay[1]
			var col := Color(0.12, 0.12, 0.13, 0.35)
			FK.quad(st, [turn * Vector3(-a, y0 + lay[2], a), col, Vector2(0, 0)], [turn * Vector3(a, y0 + lay[2], a), col, Vector2(1, 0)], [turn * Vector3(b, y0 + 0.2, b), col, Vector2(1, 1)], [turn * Vector3(-b, y0 + 0.2, b), col, Vector2(0, 1)], turn * Vector3(0, -0.4 * float(lay[3]), lay[3]))
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		FK.chunk(_s(k, "x_plastic"), turn * Vector3(0, y0 + 0.2, 0.262), Vector3(0.548, 0.02, 0.026), 0.009, Color(0.12, 0.12, 0.13, 0.35), turn, 0.5, 3)
	_heap(k, Vector3(0, y0 + 0.1, 0), Vector2(0.215, 0.215), Vector2i(6, 6), 2, 0.7)
	FK.chunk(_s(k, "x_plastic"), Vector3(0, y0 + 0.115, 0), Vector3(0.42, 0.02, 0.42), 0.006, Color(0.08, 0.08, 0.09, 0.2), Basis(), 0.5, 2)   # (the dark under them)
	# the barrel, tipped up a little, its mouth open and dark
	var way := Vector3(0, 0.26, 1).normalized()
	var root := c + Vector3(0, 0.04, s.z * 0.5 - 0.03)
	MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(way), root), [[0.0, 0.0, DARK], [0.085, 0.0], [0.085, 0.045], [0.074, 0.052], [0.062, 0.056], [0.062, 0.155], [0.068, 0.158], [0.068, 0.176], [0.052, 0.178], [0.05, 0.172], [0.05, 0.06, Color(0.03, 0.03, 0.03, 0.1)], [0.0, 0.06]], 26, 0.4)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		MS._turn(_s(k, "x_steel"), Transform3D(MS._to(Vector3.BACK), c + Vector3(cos(a) * 0.115, 0.04 + sin(a) * 0.115, s.z * 0.5 - 0.002)), [[0.0, 0.0, STEEL], [0.009, 0.0], [0.009, 0.004], [0.005, 0.007], [0.0, 0.007]], 12)
	# louvres down both sides
	for sx: float in [-1.0, 1.0]:
		for i in 5:
			FK.chunk(_s(k, "x_paint"), c + Vector3(sx * (s.x * 0.5 + 0.001), 0.14 - i * 0.034, 0), Vector3(0.012, 0.014, 0.2), 0.004, body.darkened(0.35), Basis(Vector3.BACK, sx * 0.5), 0.5, 2)
	# the panel behind: a plate, three dials, a lamp and a switch
	var bz := -s.z * 0.5
	FK.chunk(_s(k, "x_paint"), c + Vector3(0, 0.1, bz - 0.002), Vector3(0.3, 0.16, 0.012), 0.005, lite, Basis(), 0.4, 3)
	for i in 3:
		var at := c + Vector3((i - 1) * 0.088, 0.115, bz - 0.008)
		MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(Vector3.FORWARD), at), [[0.026, 0.0, DARK], [0.026, 0.003], [0.02, 0.005], [0.018, 0.02], [0.015, 0.023], [0.0, 0.023]], 16)
		var g := 0.8 - i * 0.9
		FK.chunk(_s(k, "x_paint"), at + Vector3(sin(g) * 0.009, cos(g) * 0.009, -0.0235), Vector3(0.003, 0.014, 0.0015), 0.0006, PALE, Basis(Vector3.BACK, -g), 0.6, 2)
	FK.chunk(_s(k, "x_plastic"), c + Vector3(-0.09, 0.05, bz - 0.01), Vector3(0.034, 0.02, 0.012), 0.004, Color(0.75, 0.08, 0.06, 0.5), Basis(Vector3.RIGHT, 0.2), 0.6, 2)
	MS._turn(_s(k, "x_plastic"), Transform3D(MS._to(Vector3.FORWARD), c + Vector3(0.09, 0.05, bz - 0.007)), [[0.008, 0.0, Color(0.2, 0.75, 0.3, 0.8)], [0.007, 0.005], [0.0, 0.008]], 14)
	# two wheels at the back, a foot in front, the handle it is pulled by
	for sx: float in [-1.0, 1.0]:
		var hub := Vector3(sx * (s.x * 0.5 + 0.028), 0.1, bz + 0.07)
		var xf := Transform3D(MS._to(Vector3(sx, 0, 0)), hub - Vector3(sx * 0.022, 0, 0))
		MS._turn(_s(k, "x_plastic"), xf, [[0.055, 0.0, DARK], [0.092, 0.0], [0.1, 0.008], [0.1, 0.036], [0.092, 0.044], [0.062, 0.044], [0.058, 0.038]], 28, 0.4)
		MS._turn(_s(k, "x_paint"), xf, [[0.0, 0.003, lite], [0.06, 0.003], [0.06, 0.036], [0.028, 0.038], [0.024, 0.046], [0.0, 0.048]], 20, 0.4)
		_tube(k, "x_steel", [c + Vector3(sx * 0.17, 0.14, bz - 0.004), c + Vector3(sx * 0.17, 0.33, bz - 0.09)], 0.009, STEEL, "", 12)
		FK.chunk(_s(k, "x_plastic"), c + Vector3(sx * 0.17, 0.13, bz - 0.006), Vector3(0.036, 0.05, 0.026), 0.006, DARK, Basis(), 0.6, 2)
		FK.chunk(_s(k, "x_plastic"), Vector3(sx * 0.16, 0.055, s.z * 0.5 - 0.07), Vector3(0.05, 0.11, 0.06), 0.014, DARK, Basis(), 0.6, 3)
	_tube(k, "x_plastic", [c + Vector3(-0.19, 0.33, bz - 0.09), c + Vector3(0.19, 0.33, bz - 0.09)], 0.0145, DARK, "", 14)
	k["@Shot"] = root + way * 0.12
	k["!Shot"] = true
	FK.egg(_s(k, "x_towel", "Shot"), Vector3.ONE * BALL * 1.35, FELT, 10, 16, 0.4)


# A long racket bag lying on its side: two handles out of the end, piping, zips, a shoulder strap.
static func _bag(k: Dictionary) -> void:
	var red := Color(0.62, 0.09, 0.1, 0.3)
	var dark := Color(0.1, 0.1, 0.115, 0.3)
	var pale := Color(0.9, 0.9, 0.87, 0.3)
	# its outline from the narrow end (the handles) to the wide one: [z, half as wide, half as high]
	var form := [[-0.36, 0.085, 0.085], [-0.352, 0.112, 0.108], [-0.32, 0.13, 0.122], [-0.2, 0.148, 0.135], [0.0, 0.172, 0.15], [0.2, 0.183, 0.156], [0.32, 0.176, 0.15], [0.37, 0.152, 0.132], [0.385, 0.115, 0.1]]
	var n := 32
	var at := func(i: int, j: int, grow := 0.0) -> Vector3:
		var f: Array = form[i]
		var a := TAU * (j % n) / n
		var c := cos(a)
		var s := sin(a)
		var x: float = signf(c) * pow(absf(c), 0.62) * (float(f[1]) + grow)
		var y: float = signf(s) * pow(absf(s), 0.62) * (float(f[2]) + grow)
		y = maxf(y, -float(f[2]) + 0.004)
		var sag := 0.006 * sin(float(f[0]) * 21.0 + x * 9.0) * maxf(s, 0.0)
		return Vector3(x, 0.157 + (float(f[2]) - 0.156) * 0.2 + y - (0.156 - float(f[2])) * 0.8 - sag, f[0])
	MS._sheet(_s(k, "x_cloth"), form.size() - 1, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var col := red if absf(sin(a)) < 0.62 else dark
		return [at.call(i, j), col, Vector2(float(j) / n * 1.0, float(form[i][0]))], func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 0.157, p.z * 0.02), 0.3)
	for e: Array in [[0, -1.0], [form.size() - 1, 1.0]]:   # the two ends
		var st := _s(k, "x_cloth")
		FK.grp(st, 0.4)
		var mid := Vector3(0, 0.157 - (0.156 - float(form[e[0]][2])) * 1.0 , float(form[e[0]][0]) + float(e[1]) * 0.006)
		for j in n:
			FK.tri(st, [mid, dark, Vector2.ZERO], [at.call(e[0], j), dark, Vector2(1, 0)], [at.call(e[0], j + 1), dark, Vector2(0, 1)], Vector3(0, 0, e[1]))
	for q: Array in [[0.105, 0.0, pale], [0.395, 0.0, pale], [0.605, 0.0, pale], [0.895, 0.0, pale]]:   # piping along the four long edges
		var pts := []
		for i in form.size():
			pts.append(at.call(i, int(round(float(q[0]) * n)), 0.001))
		_tube(k, "x_plastic", pts, 0.0042, q[2], "", 6)
	# a pocket on the upper face, its zip and pull
	FK.chunk(_s(k, "x_cloth"), Vector3(0, 0.312, 0.13), Vector3(0.2, 0.034, 0.32), 0.016, dark.lightened(0.05), Basis(), 0.5, 3)
	_tube(k, "x_steel", [Vector3(-0.084, 0.327, -0.01), Vector3(-0.084, 0.327, 0.27)], 0.0032, STEEL, "", 6)
	FK.chunk(_s(k, "x_steel"), Vector3(-0.084, 0.331, 0.02), Vector3(0.012, 0.004, 0.024), 0.0015, STEEL, Basis(), 0.5, 2)
	_tube(k, "x_cloth", [Vector3(-0.084, 0.332, 0.03), Vector3(-0.093, 0.329, 0.055)], 0.003, pale, "", 5)
	FK.chunk(_s(k, "x_paint"), Vector3(0.02, 0.3295, 0.14), Vector3(0.09, 0.002, 0.16), 0.0008, red.lightened(0.05), Basis(Vector3.UP, 0.0), 0.6, 2)
	# the strap: from a ring at each end, lying in a loop over the top and down the side
	var strap := [Vector3(0.05, 0.262, -0.325), Vector3(0.085, 0.292, -0.24), Vector3(0.15, 0.285, -0.14), Vector3(0.196, 0.2, -0.05), Vector3(0.212, 0.09, 0.03), Vector3(0.222, 0.03, 0.1), Vector3(0.216, 0.085, 0.17), Vector3(0.198, 0.2, 0.235), Vector3(0.14, 0.292, 0.3), Vector3(0.06, 0.296, 0.345)]
	var fine := []
	for i in strap.size() - 1:
		for j in 4:
			fine.append((strap[i] as Vector3).cubic_interpolate(strap[i + 1], strap[maxi(i - 1, 0)], strap[mini(i + 2, strap.size() - 1)], j / 4.0))
	fine.append(strap[-1])
	FK.sweep(_s(k, "x_cloth"), fine, fine.map(func(_p) -> Vector2: return Vector2(0.017, 0.0025)), dark.lightened(0.08), 6, 0.6, Vector3(0, 0, 1))
	for p: Vector3 in [strap[0], strap[-1]]:
		FK.chunk(_s(k, "x_steel"), p + Vector3(-0.008, -0.006, 0), Vector3(0.022, 0.008, 0.044), 0.003, STEEL, Basis(), 0.5, 2)
	# the rackets' handles, out of the narrow end
	for e: Array in [[-0.034, 0.156, 0.06, Color(0.93, 0.93, 0.9, 0.3)], [0.036, 0.13, -0.05, Color(0.12, 0.13, 0.15, 0.3)]]:
		var from := Vector3(e[0], e[1], -0.35)
		var way := Vector3(e[2], 0.02, -1).normalized()
		var prof := [[0.0, 0.0, e[3]], [0.0158, 0.0]]
		for i in 7:
			prof.append_array([[0.0161, 0.002 + i * 0.022], [0.0155, 0.02 + i * 0.022], [0.0147, 0.0225 + i * 0.022]])
		prof.append_array([[0.0165, 0.16, DARK], [0.018, 0.172], [0.0175, 0.182], [0.012, 0.186], [0.0, 0.186]])
		MS._turn(_s(k, "x_leather"), Transform3D(MS._to(way), from), prof, 18, 0.4)


# The player's bench: slats on two bent steel frames, a towel over the back, a bottle on the seat.
static func _bench(k: Dictionary) -> void:
	var steel := Color(0.1, 0.27, 0.19, 0.4)
	var wood := Color(0.72, 0.52, 0.31)
	var L := 1.5
	for sx: float in [-1.0, 1.0]:
		var x := sx * (L * 0.5 - 0.17)
		for e: Array in [[Vector3(x, 0.02, 0.21), Vector3(x, 0.42, 0.19)], [Vector3(x, 0.02, -0.24), Vector3(x, 0.42, -0.17)], [Vector3(x, 0.40, -0.17), Vector3(x, 0.86, -0.27)], [Vector3(x, 0.415, 0.21), Vector3(x, 0.405, -0.19)]]:
			var along: Vector3 = ((e[1] as Vector3) - (e[0] as Vector3)).normalized()
			FK.chunk(_s(k, "x_paint"), ((e[0] as Vector3) + (e[1] as Vector3)) * 0.5, Vector3(0.042 if absf(along.y) > 0.5 else 0.0405, (e[0] as Vector3).distance_to(e[1]), 0.022), 0.005, steel, Basis(Vector3.RIGHT, along, Vector3.RIGHT.cross(along)), 0.4, 3)
		for z: float in [0.21, -0.24]:
			FK.chunk(_s(k, "x_paint"), Vector3(x, 0.006, z), Vector3(0.075, 0.012, 0.075), 0.004, steel, Basis(), 0.5, 2)
			for q: float in [-1.0, 1.0]:
				MS._turn(_s(k, "x_steel"), MS._at(Vector3(x + q * 0.027, 0.011, z + 0.024)), [[0.008, 0.0, STEEL], [0.008, 0.005], [0.0, 0.008]], 6)
	_wood_bar(k, Vector3(0, 0.12, -0.225), Vector3(L - 0.36, 0.03, 0.03), Basis(), steel, "x_paint")
	for i in 5:
		_wood_bar(k, Vector3(0, 0.436 - 0.0022 * i, 0.185 - i * 0.082), Vector3(L, 0.028, 0.07), Basis(Vector3.RIGHT, -0.03), wood.lightened(0.05 * MS._h(i * 3.0)).darkened(0.08 * MS._h(i * 5.0)))
	var back := Basis(Vector3.RIGHT, -0.214)
	for i in 4:
		var u := 0.52 + i * 0.098
		_wood_bar(k, Vector3(0, u, -0.1955 - (u - 0.52) * 0.2174 + 0.022), Vector3(L, 0.076, 0.026), back, wood.lightened(0.05 * MS._h(i * 7.0)).darkened(0.08 * MS._h(i * 11.0)))
	for sx: float in [-1.0, 1.0]:   # (a bolt through each slat)
		var x := sx * (L * 0.5 - 0.17)
		for i in 5:
			MS._turn(_s(k, "x_steel"), MS._at(Vector3(x, 0.4495 - 0.0022 * i, 0.185 - i * 0.082)), [[0.009, 0.0, STEEL], [0.007, 0.0025], [0.0, 0.0035]], 12)
		for i in 4:
			var u := 0.52 + i * 0.098
			MS._turn(_s(k, "x_steel"), Transform3D(MS._to(back * Vector3.BACK), Vector3(x, u, -0.1955 - (u - 0.52) * 0.2174 + 0.022) + back * Vector3(0, 0, 0.0128)), [[0.009, 0.0, STEEL], [0.007, 0.0025], [0.0, 0.0035]], 12)
	# the towel: folded over the top slat, longer in front
	var line := []
	for e: Array in [[-0.318, 0.6], [-0.312, 0.7], [-0.309, 0.8], [-0.3, 0.858], [-0.272, 0.8665], [-0.22, 0.856], [-0.208, 0.8], [-0.191, 0.72], [-0.174, 0.64], [-0.154, 0.55]]:
		line.append(Vector2(e[0], e[1]))
	# (one closed cloth, 5 mm thick: its section goes down the outside and back up the inside)
	var spot := func(i: int, v: float, inner: bool) -> Vector3:
		var hang := absf(i - 4.5) / 4.5
		var fold := absf(0.007 * sin(v * 13.0 + 0.8) * hang) * (1.0 if i > 4 else -1.0)
		var in_z := 0.0 if not inner else (-0.005 if i > 5 else (0.005 if i < 4 else 0.0))
		return Vector3(0.24 + v * 0.36 + 0.012 * sin(i * 0.9) * (v - 0.5), (line[i] as Vector2).y - (0.005 if inner and i in [3, 4, 5] else 0.0), (line[i] as Vector2).x + fold + in_z)
	var st := _s(k, "x_towel")
	var m := line.size()
	FK.grp(st, 0.4)
	for i in m - 1:
		var d: Vector2 = (line[i + 1] as Vector2) - (line[i] as Vector2)   # (z, y)
		var out := Vector3(0, d.x, -d.y)
		for c in [0, 1]:
			for q in 10:
				var corner := func(a: int, b: int) -> Array: return [spot.call(i + a, (q + b) / 10.0, c == 1), (Color(0.93, 0.93, 0.9) if not (i + a in [1, 8]) else Color(0.16, 0.36, 0.66)) if c == 0 else Color(0.88, 0.88, 0.85), Vector2((q + b) / 10.0, (i + a) / 9.0)]
				FK.quad(st, corner.call(0, 0), corner.call(1, 0), corner.call(1, 1), corner.call(0, 1), out if c == 0 else -out)
		for e: float in [0.0, 1.0]:
			var w := Color(0.9, 0.9, 0.87)
			FK.quad(st, [spot.call(i, e, false), w, Vector2.ZERO], [spot.call(i + 1, e, false), w, Vector2.DOWN], [spot.call(i + 1, e, true), w, Vector2.ONE], [spot.call(i, e, true), w, Vector2.RIGHT], Vector3(e * 2.0 - 1.0, 0, 0))
	for i: int in [0, m - 1]:
		for q in 10:
			var w := Color(0.9, 0.9, 0.87)
			FK.quad(st, [spot.call(i, q / 10.0, false), w, Vector2.ZERO], [spot.call(i, (q + 1) / 10.0, false), w, Vector2.DOWN], [spot.call(i, (q + 1) / 10.0, true), w, Vector2.ONE], [spot.call(i, q / 10.0, true), w, Vector2.RIGHT], Vector3.DOWN)
	# the bottle
	MS._turn(_s(k, "x_plastic"), MS._at(Vector3(-0.47, 0.449, 0.03)), [[0.0, 0.0, Color(0.13, 0.42, 0.72, 0.7)], [0.032, 0.0], [0.036, 0.005], [0.036, 0.07], [0.032, 0.085], [0.032, 0.105], [0.036, 0.12], [0.036, 0.165], [0.03, 0.182], [0.028, 0.184, DARK], [0.03, 0.186], [0.03, 0.202], [0.026, 0.206], [0.011, 0.208], [0.011, 0.222, PALE], [0.013, 0.224], [0.012, 0.236], [0.0, 0.239]], 26, 0.5)


static func _wood_bar(k: Dictionary, c: Vector3, s: Vector3, bas: Basis, col: Color, b := "x_stave") -> void:
	_wood(k, b, c, s, 0.005, col, bas, 0.3 + MS._h(c.y * 91.0 + c.z * 57.0) * 0.6)


# A board or a bar, soft at its edges: in wood its grain runs the long way.
static func _wood(k: Dictionary, b: String, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), seed := 0.3) -> void:
	if b == "x_stave":
		F.board(_s(k, b), c, s, Color(col, 1.0), s.max_axis_index(), r * 0.7, 0.012, bas, seed)
	else:
		FK.chunk(_s(k, b), c, s, r, col, bas, seed, 3)


# ---------------------------------------------------------------- the umpire's chair

const KINDS := {"umpire_chair": "Umpire's chair (climb up)"}
const LOOKS := {"umpire_chair": ["Green steel, oak seat", "White steel, blue seat", "All timber"]}

static var _chairs := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func size(kind: String) -> Vector3:
	return _chair(kind, 0)[2]


static func make(kind: String, look := 0) -> Node3D:
	var c := _chair(kind, clampi(look, 0, looks(kind).size() - 1))
	var root := Node3D.new()
	root.name = "UmpireChair"
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = FK.material(e[0])
		FK.dress(mi, e[0])
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	# its front is a ladder like any other (ladders.gd): walk into it and up, over the top and onto the seat
	var rungs := Marker3D.new()
	rungs.name = "Ladder"
	rungs.set_meta("ladder", {"base": Vector3(0, 0, 0.86), "top": Vector3(0, SEAT - 0.03, 0.27), "half_w": 0.26, "stand": 0.1, "two": false, "exits": [0.17, 0.25]})
	rungs.add_to_group("ladder", true)
	root.add_child(rungs)
	return root


const SEAT := 1.55       # how high one sits
const TREADS := 5


static func _chair(kind: String, look: int) -> Array:
	var key := "%s%d" % [kind, look]
	if _chairs.has(key):
		return _chairs[key]
	var k := {}
	var shapes := []
	var timber := look == 2
	var fb := "x_stave" if timber else "x_paint"
	var fc: Color = [Color(0.08, 0.27, 0.17, 0.4), Color(0.88, 0.88, 0.86, 0.4), Color(0.6, 0.42, 0.25)][look]
	var sb := "x_stave" if look != 1 else "x_plastic"
	var sc: Color = [Color(0.7, 0.5, 0.3), Color(0.12, 0.3, 0.62, 0.4), Color(0.72, 0.53, 0.33)][look]
	var t := 0.055 if timber else 0.042
	var solid := func(c: Vector3, s: Vector3, b := Basis()) -> void:
		var bx := BoxShape3D.new()
		bx.size = s
		shapes.append([bx, Transform3D(b, c)])
	var bar := func(p: Vector3, q: Vector3, w: float, d: float, b: String, col: Color, bump := true) -> void:
		var along := (q - p).normalized()
		var side := Vector3.RIGHT if absf(along.x) < 0.8 else Vector3.BACK
		side = (side - along * side.dot(along)).normalized()
		var bas := Basis(side, along, side.cross(along))
		_wood(k, b, (p + q) * 0.5, Vector3(w, p.distance_to(q), d), 0.006, col, bas, 0.3 + MS._h(p.x * 31.0 + q.y * 17.0 + q.z * 7.0) * 0.6)
		if bump:
			solid.call((p + q) * 0.5, Vector3(w, p.distance_to(q), d), bas)
	# four legs that spread to the ground, the front pair the ladder's stringers
	for sx: float in [-1.0, 1.0]:
		var top_f := Vector3(sx * 0.27, SEAT - 0.03, 0.27)
		var foot_f := Vector3(sx * 0.33, 0.0, 0.86)
		var top_b := Vector3(sx * 0.27, SEAT - 0.03, -0.25)
		var foot_b := Vector3(sx * 0.4, 0.0, -0.52)
		bar.call(foot_f + Vector3(0, 0.012, 0), top_f, t, t * 1.25, fb, fc)
		bar.call(foot_b + Vector3(0, 0.012, 0), top_b, t, t * 1.25, fb, fc)
		for f: Vector3 in [foot_f, foot_b]:
			FK.chunk(_s(k, "x_plastic"), f + Vector3(0, 0.018, 0), Vector3(t + 0.03, 0.036, t * 1.25 + 0.045), 0.01, DARK, Basis(), 0.5, 3)
		# the side's rails and its brace
		bar.call(foot_f.lerp(top_f, 0.24), foot_b.lerp(top_b, 0.24), 0.03, 0.03, fb, fc, false)
		bar.call(foot_b.lerp(top_b, 0.25), foot_f.lerp(top_f, 0.86), 0.024, 0.024, fb, fc, false)
		# arms: an upright in front, the back's post behind, a board to lean on
		var ay := SEAT + 0.24
		bar.call(Vector3(sx * 0.285, SEAT - 0.05, 0.2), Vector3(sx * 0.285, ay, 0.2), 0.032, 0.032, fb, fc, false)
		bar.call(Vector3(sx * 0.27, SEAT - 0.08, -0.235), Vector3(sx * 0.27, SEAT + 0.6, -0.33), 0.036, 0.036, fb, fc, false)
		_wood(k, sb, Vector3(sx * 0.292, ay + 0.012, -0.035), Vector3(0.075, 0.026, 0.55), 0.009, sc, Basis(), 0.6)
	# braces across the back
	bar.call(Vector3(-0.375, 0.36, -0.457), Vector3(0.375, 0.36, -0.457), 0.03, 0.03, fb, fc, false)
	bar.call(Vector3(-0.3, 1.15, -0.32), Vector3(0.3, 1.15, -0.32), 0.03, 0.03, fb, fc, false)
	bar.call(Vector3(-0.365, 0.39, -0.45), Vector3(0.295, 1.13, -0.325), 0.022, 0.022, fb, fc, false)
	# the treads: broad enough to step on, each a hand higher and further in
	for i in TREADS:
		var y := (SEAT - 0.02) / (TREADS + 1) * (i + 1)
		var u := y / (SEAT - 0.03)
		var z := lerpf(0.86, 0.27, u)
		var w := lerpf(0.33, 0.27, u) * 2.0 - t - 0.004
		_wood(k, sb, Vector3(0, y - 0.014, z - 0.02), Vector3(w, 0.028, 0.15), 0.006, sc.darkened(0.04 * (i % 2)), Basis(), 0.35 + i * 0.1)
		for g in 3:   # (grip strips)
			FK.chunk(_s(k, "x_plastic"), Vector3(0, y + 0.0015, z + 0.03 - g * 0.045), Vector3(w - 0.07, 0.006, 0.014), 0.0015, DARK, Basis(), 0.5, 2)
		solid.call(Vector3(0, y - 0.014, z - 0.02), Vector3(w, 0.03, 0.15))
	# the seat's slats, the back's, a tray for the score card, a clip and a pencil on it
	bar.call(Vector3(-0.27, SEAT - 0.045, 0.24), Vector3(0.27, SEAT - 0.045, 0.24), 0.036, 0.04, fb, fc, false)
	bar.call(Vector3(-0.27, SEAT - 0.045, -0.22), Vector3(0.27, SEAT - 0.045, -0.22), 0.036, 0.04, fb, fc, false)
	for i in 6:
		_wood(k, sb, Vector3(0, SEAT - 0.012, 0.243 - i * 0.092), Vector3(0.6, 0.024, 0.082), 0.007, sc.lightened(0.05 * MS._h(i * 3.0)), Basis(), 0.3 + i * 0.09)
	solid.call(Vector3(0, SEAT - 0.03, 0.013), Vector3(0.6, 0.06, 0.56))
	var lean := Basis(Vector3.RIGHT, -0.138)
	for i in 4:
		var y := SEAT + 0.2 + i * 0.115
		_wood(k, sb, Vector3(0, y, -0.245 - (y - SEAT) * 0.139 + 0.0115), Vector3(0.6, 0.09, 0.022), 0.007, sc.lightened(0.05 * MS._h(i * 5.0)), lean, 0.4 + i * 0.1)
	solid.call(Vector3(0, SEAT + 0.31, -0.28), Vector3(0.6, 0.62, 0.05), lean)
	_wood(k, sb, Vector3(0.292, SEAT + 0.279, 0.12), Vector3(0.24, 0.016, 0.3), 0.005, sc.lightened(0.08), Basis(), 0.7)
	FK.chunk(_s(k, "x_plastic"), Vector3(0.292, SEAT + 0.289, 0.11), Vector3(0.165, 0.005, 0.22), 0.0008, Color(0.95, 0.95, 0.92, 0.1), Basis(Vector3.UP, 0.05), 0.5, 2)
	FK.chunk(_s(k, "x_steel"), Vector3(0.292, SEAT + 0.2955, 0.02), Vector3(0.07, 0.009, 0.022), 0.003, STEEL, Basis(Vector3.UP, 0.05), 0.5, 2)
	_tube(k, "x_paint", [Vector3(0.25, SEAT + 0.295, 0.19), Vector3(0.33, SEAT + 0.295, 0.15)], 0.0036, Color(0.93, 0.7, 0.1, 0.4), "", 6)
	var meshes := []
	var names := k.keys()
	names.sort()
	var box := AABB()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() == 0:
			continue
		box = mesh.get_aabb() if meshes.is_empty() else box.merge(mesh.get_aabb())
		meshes.append([b, mesh])
	_chairs[key] = [meshes, shapes, Vector3(maxf(-box.position.x, box.end.x) * 2.0, box.end.y, maxf(-box.position.z, box.end.z) * 2.0)]
	return _chairs[key]
