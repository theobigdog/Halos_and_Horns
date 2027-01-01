# The furniture of choir_pieces.gd: folding seats, the big curtain, painted scenery, side drapes, carpet, signs, the front doors.
# Every origin is the bottom middle, front toward +z.
#
# The curtain is in two parts: build() makes what hangs there for good (the pelmet and its rail), half(k, sg) one half of the curtain
# drawn shut, sg 1 the one that runs to +x and sg -1 its mirror image, made that way so that no face turns inside out. A half is opened
# by scaling it along x about its outer edge (x = 9.5 * sg) down to 0.14: its thickness lies along z and stays.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const R = preload("res://scripts/museum_room.gd")

const SCENES := ["Cloud", "Rolling sea, one row", "Moon", "Sun with rays, half risen", "Arch of a temple, painted", "Two trees, one flat"]
const SIGN_NAMES := ["Choir Practice (big)", "Playbill: tonight, the Song", "Playbill: auditions", "Ten minute break (a card on a string)", "Props", "Costumes",
		"Scenery", "Instruments", "Practice room A", "Practice room B", "Practice room C", "Music library", "Tea room", "Cloakroom", "Box office", "Balcony (arrow up)",
		"Stage door", "Quiet please", "Reminder: one verse"]
const LOOKS := {"choir_scene": SCENES, "choir_sign": SIGN_NAMES}
# How big each sign is (its back at z 0, its foot at y 0).
const SIGNS := [Vector3(3.0, 1.0, 0.08), Vector3(0.7, 1.0, 0.045), Vector3(0.7, 1.0, 0.045), Vector3(0.84, 0.66, 0.03), Vector3(1.3, 0.38, 0.05), Vector3(1.2, 0.3, 0.05),
		Vector3(1.2, 0.3, 0.05), Vector3(1.3, 0.3, 0.05), Vector3(1.4, 0.3, 0.05), Vector3(1.4, 0.3, 0.05), Vector3(1.4, 0.3, 0.05), Vector3(1.4, 0.3, 0.05), Vector3(1.2, 0.3, 0.05),
		Vector3(1.2, 0.3, 0.05), Vector3(1.2, 0.3, 0.05), Vector3(1.2, 0.3, 0.05), Vector3(1.2, 0.3, 0.05), Vector3(1.4, 0.44, 0.05), Vector3(1.5, 0.52, 0.02)]

const PEACOCK := Color(0.03, 0.30, 0.33, 1.0)
const PEACOCK_LIGHT := Color(0.05, 0.42, 0.44, 1.0)
const DOOR := Color(0.035, 0.235, 0.26, 1.0)
const NIGHT := Color(0.028, 0.15, 0.135, 1.0)      # the side drapes: black-green
const WALNUT := Color(0.36, 0.20, 0.12, 1.0)
const DARK_WALNUT := Color(0.25, 0.135, 0.085, 1.0)
const GOLD := Color(0.80, 0.58, 0.24, 1.0)         # gold in cloth
const PINE := Color(0.70, 0.52, 0.33, 1.0)
const IVORY := Color(0.93, 0.88, 0.76, 1.0)
const INK := Color(0.055, 0.115, 0.12, 1.0)
const CURTAIN := 9.5                               # a half's width
const TOP := 6.5
const DOORS := Vector3(3.6, 3.4, 0.2)
const LV := 0.0016                                 # one coat of paint on a canvas lies this much over the last


static func has(kind: String) -> bool:
	return kind in ["choir_seats", "choir_curtain", "choir_scene", "choir_drape", "choir_runner", "choir_sign", "choir_doors"]


static func build(k: Dictionary, kind: String, look: int, d: Vector3) -> void:
	match kind:
		"choir_seats": seats(k, d.x)
		"choir_curtain": pelmet(k)
		"choir_scene": scene(k, look)
		"choir_drape": drape(k, d)
		"choir_runner": runner(k, d)
		"choir_sign": board(k, look)
		"choir_doors": doors(k)


static func solids(kind: String, look: int, d: Vector3) -> Array:
	var h := d.x * 0.5
	match kind:
		"choir_seats":   # up to the armrests, the folded pads, the backs
			return [R._solid(-h, h, 0.0, 0.66, -0.19, 0.18), R._solid(-h, h, 0.66, 0.8, -0.175, 0.095), R._solid(-h, h, 0.8, 0.955, -0.19, -0.105)]
		"choir_curtain":
			return [R._solid(-CURTAIN, CURTAIN, 6.1, 6.9, 0.18, 0.4), R._solid(-CURTAIN, CURTAIN, 6.52, 6.9, -0.14, 0.18)]
		"choir_scene":
			return scene_solids(look)
		"choir_drape":
			return [R._solid(-h, h, d.y - 0.075, d.y, -0.04, 0.04)]   # (only what it hangs from: you go through the cloth, as through the big curtain. Jan 1)
		"choir_sign":
			var s: Vector3 = SIGNS[clampi(look, 0, SIGNS.size() - 1)]
			return [R._solid(-s.x * 0.5, s.x * 0.5, 0.0, 0.4 if look == 3 else s.y, 0.0, s.z)]
		"choir_doors":
			return [R._solid(-DOORS.x * 0.5, DOORS.x * 0.5, 0.0, DOORS.y, 0.0, DOORS.z)]
	return []


static func _dim(c: Color, by: float) -> Color:
	return Color(c.r * by, c.g * by, c.b * by, c.a)


# ---------------------------------------------------------------- the seats

# A row of folding seats, folded up, bolted down: iron standards that neighbors share, one walnut rail along the top of all of them.
static func seats(k: Dictionary, w: float) -> void:
	var n := maxi(roundi(w / 0.555), 1)
	var p := (w - 0.054) / n
	var h := w * 0.5
	var wd := FK.s(k, "mr_wood")
	var ir := FK.s(k, "mr_iron")
	var br := FK.s(k, "mr_brass")
	var g := FK.s(k, "mr_gilt")
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.42, -0.075))
	F.run(wd, [[0.02, 0.43, 0.5], [0.03, 0.442, 0.5], [0.03, 0.494, 1.0, true], [0.018, 0.514, 0.5, true], [0.0, 0.521, 0.4], [-0.018, 0.514, 0.5], [-0.03, 0.494, 0.5], [-0.03, 0.442, 1.0, true], [-0.02, 0.43, 0.5, true], [0.02, 0.43, 0.8, true]], -h, h, WALNUT, lean)
	_bar(wd, lean, Vector3(0, 0.02, 0), Vector3(w, 0.06, 0.042), WALNUT, 0)
	FK.sweep(ir, [Vector3(-h + 0.01, 0.425, 0.035), Vector3(h - 0.01, 0.425, 0.035)], [0.013, 0.013], R.IRON, 6, 0.0, Vector3.UP, false)
	for i in n + 1:
		var x := -h + 0.027 + p * i
		_post(wd, lean, Vector3(x, 0.05, 0), Vector3(0.054, 0.38, 0.044), WALNUT)
		_standard(ir, x)
		F.board(wd, Vector3(x, 0.651, 0.045), Vector3(0.052, 0.026, 0.262), WALNUT, 2, 0.008, 0.0)
	var pw := p - 0.054
	for i in n:
		var x := -h + 0.027 + p * (i + 0.5)
		_back(k, lean, x, pw)
		_pad(FK.s(k, "ch_plume"), Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(x, 0.605, 0.045)), Vector3(pw - 0.022, 0.36, 0.088), PEACOCK)
		# its number, on the rail's back; a crest on the rail
		var plate := lean * Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.468, -0.03))
		R._bar(br, plate * Vector3(0, 0, 0.001), plate.basis.z, plate.basis.x, Vector3(0.08, 0.04, 0.005), W.al(R.BRASS, 0.2))
		_say(FK.s(k, "mr_plaster"), str(i + 1), plate, Vector3(0, 0, 0.0043), 0.026, INK)
		var top := lean * Transform3D(Basis(), Vector3(x, 0.545, 0))
		_ring(g, top, 0.022, 0.007, R.GILT, 8)
		for sg: float in [-1.0, 1.0]:
			for e: Array in [[0.018, 0.012, 0.52, 0.104], [0.022, 0.001, 0.24, 0.086], [0.02, -0.01, -0.02, 0.062]]:
				_blade(g, top, Vector2(e[0] * sg, e[1]), Vector2(cos(e[2]) * sg, sin(e[2])), e[3], 0.025, 0.007, R.GILT)


# A bar in xf's own axes, `ax` its grain; every side but none missing. 12 triangles.
static func _bar(st: SurfaceTool, xf: Transform3D, c: Vector3, s: Vector3, col: Color, ax: int) -> void:
	for n in 3:
		var i := (n + 1) % 3
		var j := (n + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var q := []
			for e: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				var p := Vector3.ZERO
				p[n] = sg * 0.5
				p[i] = e.x
				p[j] = e.y
				p *= s
				q.append([xf * (c + p), col, Vector2(100.0 + p[i], p[j]) if n == ax else Vector2(p[ax], p[3 - ax - n])])
			var out := Vector3.ZERO
			out[n] = sg
			FK.grp(st, fposmod(c.x * 0.71 + c.y * 1.3, 0.99))
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * out)


# An upright with its foot at c, its ends in something else: four sides. 8 triangles.
static func _post(st: SurfaceTool, xf: Transform3D, c: Vector3, s: Vector3, col: Color) -> void:
	for f in 4:
		var out: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][f]
		var side := out.cross(Vector3.UP) * (s.x if f % 2 == 0 else s.z) * 0.5
		var at := c + out * (s.z if f % 2 == 0 else s.x) * 0.5
		var q := []
		for e: Array in [[-1.0, 0.0], [1.0, 0.0], [1.0, s.y], [-1.0, s.y]]:
			q.append([xf * (at + side * e[0] + Vector3(0, e[1], 0)), col, Vector2(e[1], e[0] * side.length())])
		FK.grp(st, fposmod(c.x * 0.37, 0.99))
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * out)


# A cast-iron standard, its foot bolted to the floor with four bolts.
static func _standard(st: SurfaceTool, x: float) -> void:
	var line := PackedVector2Array([Vector2(-0.12, 0.012), Vector2(0.12, 0.012), Vector2(0.055, 0.06), Vector2(0.03, 0.15), Vector2(0.034, 0.32), Vector2(0.06, 0.46), Vector2(0.115, 0.58), Vector2(0.15, 0.638),
			Vector2(-0.075, 0.638), Vector2(-0.07, 0.42), Vector2(-0.03, 0.3), Vector2(-0.03, 0.15), Vector2(-0.055, 0.06)])
	var tris := Geometry2D.triangulate_polygon(line)
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, 0.3)
		for t in range(0, tris.size(), 3):
			var q := []
			for e in 3:
				var p := line[tris[t + e]]
				q.append([Vector3(x + 0.014 * sg, p.y, p.x), R.IRON, p])
			FK.tri(st, q[0], q[1], q[2], Vector3(sg, 0, 0))
	FK.grp(st, 0.3)
	for i in range(1, line.size()):   # (its first side lies in the foot)
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		if a.y > 0.63 and b.y > 0.63:
			continue
		FK.quad(st, [Vector3(x - 0.014, a.y, a.x), R.IRON, a], [Vector3(x + 0.014, a.y, a.x), R.IRON, a], [Vector3(x + 0.014, b.y, b.x), R.IRON, b], [Vector3(x - 0.014, b.y, b.x), R.IRON, b], Vector3(0, a.x - b.x, b.y - a.y))
	R._bar(st, Vector3(x, 0.006, 0), Vector3.UP, Vector3.RIGHT, Vector3(0.05, 0.36, 0.012), R.IRON)
	for z: float in [-0.158, -0.132, 0.132, 0.158]:
		var at := Vector3(x + (0.011 if absf(z) > 0.14 else -0.011), 0.012, z)
		for i in 6:
			var a := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.0085
			var b := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0)) * 0.0085
			var up := Vector3(0, 0.009, 0)
			FK.grp(st, 0.6)
			FK.quad(st, [at + a, R.BRASS, Vector2.ZERO], [at + b, R.BRASS, Vector2.ZERO], [at + b + up, R.BRASS, Vector2.ZERO], [at + a + up, R.BRASS, Vector2.ZERO], a + b)
			if i > 0 and i < 5:
				FK.tri(st, [at + Vector3(0.0085, 0.009, 0), R.BRASS, Vector2.ZERO], [at + a + up, R.BRASS, Vector2.ZERO], [at + b + up, R.BRASS, Vector2.ZERO], Vector3.UP)


# One seat's back: quilted velvet in front, a feather in a gilt line behind.
static func _back(k: Dictionary, lean: Transform3D, x: float, pw: float) -> void:
	var y0 := 0.05
	var y1 := 0.43
	for e: Array in [["ch_quilt", 1.0, 4, 0.02], ["ch_plume", -1.0, 3, 0.012]]:
		var m: int = e[2]
		var sg: float = e[1]
		FK.sheet(FK.s(k, e[0]), m, m, func(i: int, j: int) -> Array:
			var a := float(j) / m
			var b := float(i) / m
			var full := pow(sin(PI * a) * sin(PI * b), 0.6) if i > 0 and i < m and j > 0 and j < m else 0.0
			var q := Vector3(x + (a - 0.5) * pw, lerpf(y0, y1, b), (0.01 + float(e[3]) * full) * sg)
			var uv := Vector2((a - 0.5) * pw, 0.05 + b * (y1 - y0)) * 1.6 if sg > 0.0 else Vector2(0.18 - (a - 0.5) * pw * 0.95, 0.03 + b * 0.38)
			return [lean * q, W.al(PEACOCK, 0.8), uv], sg < 0.0, 0.3)
	var br := FK.s(k, "mr_brass")   # (a button wherever the quilting meets)
	for e: Vector2 in [Vector2(-0.09375, 0.1012), Vector2(0.09375, 0.1012), Vector2(-0.1875, 0.2524), Vector2(0.0, 0.2524), Vector2(0.1875, 0.2524)]:
		var full := pow(sin(PI * (e.x / pw + 0.5)) * sin(PI * e.y / (y1 - y0)), 0.6)
		var c := Vector3(x + e.x, y0 + e.y, 0.0075 + 0.02 * full)
		FK.grp(br, 0.3)
		for i in 7:
			var p := Vector3(cos(TAU * i / 7.0), sin(TAU * i / 7.0), 0) * 0.0105
			var q := Vector3(cos(TAU * (i + 1) / 7.0), sin(TAU * (i + 1) / 7.0), 0) * 0.0105
			FK.tri(br, [lean * (c + Vector3(0, 0, 0.008)), R.BRASS, Vector2.ZERO], [lean * (c + p), R.BRASS, Vector2.ZERO], [lean * (c + q), R.BRASS, Vector2.ZERO], lean.basis.z)
	F.mitred(FK.s(k, "mr_gilt"), pw, y1 - y0, [[0.0, 0.017, 0.15], [0.008, 0.019, 0.1], [0.014, 0.01, 0.2]], R.GILT, lean * Transform3D(Basis(Vector3.UP, PI), Vector3(x, (y0 + y1) * 0.5, 0)))


# A cushion standing on its edge, a feather in its face: s its size, its middle at xf. 64 triangles.
static func _pad(st: SurfaceTool, xf: Transform3D, s: Vector3, col: Color) -> void:
	var cut := [-1.0, -0.82, 0.0, 0.82, 1.0]
	for sg: float in [1.0, -1.0]:
		FK.sheet(st, 4, 4, func(i: int, j: int) -> Array:
			var a: float = cut[j]
			var b: float = cut[i]
			var rim := maxf(absf(a), absf(b)) > 0.99
			var z := 0.0 if rim else (1.0 if i == 2 and j == 2 else (0.92 if i == 2 or j == 2 else 0.78))
			if rim and i % 4 == 0 and j % 4 == 0:   # (round corners)
				a *= 0.955
				b *= 0.94
			return [xf * Vector3(a * s.x * 0.5, b * s.y * 0.5, z * s.z * 0.5 * sg), W.al(_dim(col, 0.72 if rim else 1.0), 0.85), Vector2(0.18 + a * s.x * 0.5, 0.225 + b * s.y * 0.55)], sg < 0.0, 0.3)


# A leaf with a ridge on both sides, standing free. 8 triangles.
static func _blade(st: SurfaceTool, xf: Transform3D, at: Vector2, dir: Vector2, long: float, wide: float, high: float, col: Color) -> void:
	var s := Vector2(-dir.y, dir.x) * wide * 0.5
	var rim := [at, at + dir * long * 0.5 + s, at + dir * long, at + dir * long * 0.5 - s]
	for sg: float in [-1.0, 1.0]:
		var mid := at + dir * long * 0.5
		for i in 4:
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[(i + 1) % 4]
			FK.grp(st, 0.3)
			FK.tri(st, [xf * Vector3(mid.x, mid.y, high * sg), col, mid], [xf * Vector3(a.x, a.y, 0), col, a], [xf * Vector3(b.x, b.y, 0), col, b], xf.basis.z * sg)


# A ring round xf's z, cut to a ridge on both sides: 8 triangles a side of it.
static func _ring(st: SurfaceTool, xf: Transform3D, r: float, t: float, col: Color, n: int) -> void:
	for sg: float in [-1.0, 1.0]:
		for e: Array in [[r - t, 0.0, r, t], [r, t, r + t, 0.0]]:
			FK.grp(st, 0.3)
			for i in n:
				var q := []
				for c: Array in [[i, 0], [i + 1, 0], [i + 1, 2], [i, 2]]:
					var a := TAU * (int(c[0]) % n) / n
					var rr: float = e[c[1]]
					q.append([xf * Vector3(cos(a) * rr, sin(a) * rr, float(e[int(c[1]) + 1]) * sg), col, Vector2(a * r, rr)])
				var m := TAU * (i + 0.5) / n
				FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * (Vector3(cos(m), sin(m), 0) * (-1.0 if e[1] == 0.0 else 1.0) + Vector3(0, 0, sg)))


# ---------------------------------------------------------------- cloth in pleats

# Where cloth hung in n pleats between x0 and x1 is, f (0..1) across it and v (0..1) up it: fat folds with steep sides, no two alike.
static func _fold(f: float, v: float, x0: float, x1: float, n: int, deep: float, seed: float) -> Vector3:
	var a := f * n * TAU + 0.45 * sin(f * n * 1.7 + seed + v * 1.6) * sin(PI * f)
	var own := 0.88 + 0.12 * sin(f * n * 2.39 + seed * 7.0)
	var z := deep * 0.5 * (0.9 * sin(a) * own + 0.1 * sin(a * 2.0 + 2.0 * sin(f * n * 0.9))) * lerpf(1.0, 0.66, v)
	return Vector3(lerpf(x0, x1, f - 0.3 / (TAU * n) * sin(a * 2.0)), 0.0, z)


# Cloth of two sides: bands [[y0, y1, rows, bucket, color, what its UV is], ...] make its front, one band over the other from its foot
# up; its back is plain velvet. "feather": a row of big feathers, the pattern's first or second; "strip": a woven border; "fringe"; "": meters.
static func _cloth(k: Dictionary, x0: float, x1: float, n: int, per: int, deep: float, bands: Array, back: Color, seed: float) -> void:
	var cols := n * per
	var foot: float = 1e9
	var top := -1e9
	for b: Array in bands:
		if b[5] != "fringe":
			foot = minf(foot, b[0])
			top = maxf(top, b[1])
	var side := x1 < x0
	var long := [0.0]                 # how much cloth there is up to each column
	for j in cols:
		var a := _fold(float(j) / cols, 0.2, x0, x1, n, deep, seed)
		long.append(float(long[j]) + a.distance_to(_fold(float(j + 1) / cols, 0.2, x0, x1, n, deep, seed)))
	var at := func(j: int, y: float, out: float) -> Vector3:
		var p := _fold(float(j) / cols, y / top, x0, x1, n, deep, seed)
		return Vector3(p.x, y, p.z + out)
	var dark := func(p: Vector3, out: float) -> float: return lerpf(0.5, 1.12, clampf(p.z * signf(out) / deep + 0.5, 0.0, 1.0))   # (it lies in its own shadow)
	var t := 0.009
	for b: Array in bands:
		var rows: int = b[2]
		var each: float = (float(b[1]) - float(b[0])) / rows
		FK.sheet(FK.s(k, b[3]), rows, cols, func(i: int, j: int) -> Array:
			var y: float = float(b[0]) + each * i
			var p: Vector3 = at.call(j, y, t)
			var u: float = long[j]
			var uv := Vector2(u, y)
			match b[5]:
				"feather": uv = Vector2(u, y - float(b[0])) * (0.44 / (float(b[1]) - float(b[0]))) + Vector2(0, float(b[6]))
				"strip": uv = Vector2(u, lerpf(-1.0, 1.0, float(i) / rows))
				"fringe": uv = Vector2(u, 1.0 - float(i) / rows)
			return [p, _dim(b[4], dark.call(p, 1.0)), uv], side, seed)
	var ve := FK.s(k, "w_velvet")
	var ys := [foot, lerpf(foot, top, 0.3), lerpf(foot, top, 0.62), top]
	FK.sheet(ve, 3, cols, func(i: int, j: int) -> Array:
		var p: Vector3 = at.call(j, ys[i], -t)
		return [p, _dim(back, dark.call(p, -1.0)), Vector2(long[j], ys[i])], not side, seed)
	for e: Array in [[foot, Vector3.DOWN], [top, Vector3.UP]]:
		FK.grp(ve, seed)
		for j in cols:
			var q := []
			for c: Array in [[j, t], [j + 1, t], [j + 1, -t], [j, -t]]:
				q.append([at.call(c[0], e[0], c[1]), back, Vector2(long[c[0]], c[1])])
			FK.quad(ve, q[0], q[1], q[2], q[3], e[1])
	for j: int in [0, cols]:
		FK.grp(ve, seed)
		var out := Vector3(-1.0 if (j == 0) != side else 1.0, 0, 0)
		for i in 3:
			FK.quad(ve, [at.call(j, ys[i], -t), back, Vector2(0, ys[i])], [at.call(j, ys[i], t), back, Vector2(t, ys[i])], [at.call(j, ys[i + 1], t), back, Vector2(t, ys[i + 1])], [at.call(j, ys[i + 1], -t), back, Vector2(0, ys[i + 1])], out)


# One half of the big curtain, drawn shut (see the top of this file): from the middle (3 cm past it: there the two halves cross) to 9.5 * sg.
static func half(k: Dictionary, sg := 1.0) -> void:
	_cloth(k, -0.03 * sg, CURTAIN * sg, 19, 12, 0.28, [
		[0.02, 0.2, 1, "mr_fringe", R.GILT, "fringe"], [0.2, 0.25, 1, "x_galloon", GOLD, "strip"], [0.25, 0.56, 1, "x_damask", _dim(GOLD, 0.92), ""], [0.56, 0.62, 1, "x_galloon", GOLD, "strip"],
		[0.62, 1.6, 2, "ch_plume", W.al(PEACOCK, 1.0), "feather", 0.0], [1.6, 1.64, 1, "x_galloon", GOLD, "strip"],
		[1.64, 2.62, 2, "ch_plume", W.al(PEACOCK, 1.0), "feather", 0.44], [2.62, 2.69, 1, "x_galloon", GOLD, "strip"], [2.69, TOP, 3, "w_velvet", PEACOCK, ""]], _dim(PEACOCK, 0.62), 0.4)


# A side drape: black-green velvet from a batten, gold at its foot.
static func drape(k: Dictionary, d: Vector3) -> void:
	var h := d.x * 0.5
	var top := d.y - 0.075
	var n := maxi(roundi(d.x / 0.29), 2)
	_cloth(k, -h, h, n, 10, 0.2, [
		[0.02, 0.135, 1, "mr_fringe", _dim(R.GILT, 0.9), "fringe"], [0.135, 0.175, 1, "x_galloon", GOLD, "strip"], [0.175, 0.33, 1, "x_damask", _dim(GOLD, 0.8), ""], [0.33, 0.37, 1, "x_galloon", GOLD, "strip"],
		[0.37, top - 0.1, 3, "w_velvet", NIGHT, ""], [top - 0.1, top, 1, "x_cloth", Color(0.5, 0.42, 0.3, 0.6), ""]], _dim(NIGHT, 0.85), 0.2 + fposmod(d.x * 0.37, 0.7))
	_bar(FK.s(k, "mr_wood"), Transform3D(), Vector3(0, d.y - 0.036, 0), Vector3(d.x, 0.07, 0.05), PINE, 0)
	var ro := FK.s(k, "x_rope")
	for i in n:   # the ties it hangs by
		var x := _fold((i + 0.25) / n, 1.0, -h, h, n, 0.2, 0.2 + fposmod(d.x * 0.37, 0.7))
		var c := Vector3(x.x, d.y - 0.036, 0)
		var pts := []
		for j in 7:
			var a := PI * (-0.42 + 1.84 * j / 6.0)
			pts.append(c + Vector3(0.012 * sin(a * 2.0), sin(a) * 0.05 if sin(a) > 0.0 else sin(a) * 0.075, cos(a) * 0.04))
		FK.sweep(ro, pts, [0.006, 0.006, 0.006, 0.006, 0.006, 0.006, 0.006], Color(0.72, 0.62, 0.44, 0.06), 5)


# A carpet d.x long and d.z wide: feathers that lie along it between gold lines.
static func runner(k: Dictionary, d: Vector3) -> void:
	var st := FK.s(k, "ch_carpet")
	var h := Vector2(d.x, d.z) * 0.5
	var y := maxf(d.y, 0.004)
	var cut := [[0.0, 0.0], [0.012, 1.0], [0.07, 1.0], [0.085, 1.0], [0.125, 1.0], [0.14, 1.0]]   # [how far in, height]
	var tone := [_dim(PEACOCK, 0.7), _dim(PEACOCK, 0.8), _dim(GOLD, 0.75), GOLD, _dim(GOLD, 0.75)]
	for i in 5:
		var a: Array = cut[i]
		var b: Array = cut[i + 1]
		for s in 4:
			var q := []
			var c := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			for e: Array in [[s, a], [(s + 1) % 4, a], [(s + 1) % 4, b], [s, b]]:
				var p: Vector2 = c[e[0]] * (h - Vector2.ONE * float(e[1][0]))
				q.append([Vector3(p.x, y * float(e[1][1]), p.y), W.al(tone[i], 0.0), Vector2(p.y, p.x)])
			FK.grp(st, 0.3)
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP)
	var inside := h - Vector2.ONE * 0.14
	var across := maxf(roundf(inside.y * 2.0 / 0.6), 1.0) * 0.6
	var along := maxf(roundf(inside.x * 2.0 / 0.72), 1.0) * 0.72
	var q := []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		q.append([Vector3(e.x * inside.x, y, e.y * inside.y), W.al(PEACOCK, 0.9), Vector2((e.y + 1.0) * 0.5 * across, (e.x + 1.0) * 0.5 * along)])
	FK.grp(st, 0.3)
	FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP)


# ---------------------------------------------------------------- the pelmet

# What hangs over the curtain for good: a gilt cornice and its board, swags with fringe and tassels, a halo between two wings, the track.
static func pelmet(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var ve := FK.s(k, "w_velvet")
	var ir := FK.s(k, "mr_iron")
	var h := CURTAIN
	F.board(FK.s(k, "mr_wood"), Vector3(0, 6.865, 0.055), Vector3(h * 2.0 - 0.02, 0.05, 0.39), DARK_WALNUT, 0, 0.004, 0.0)
	F.run(g, [[0.25, 6.72, 0.2], [0.292, 6.72, 0.1], [0.3, 6.728, 0.1], [0.3, 6.744, 0.1], [0.29, 6.752, 0.2], [0.29, 6.754, 0.2, true], [0.25, 6.754, 0.2]], -h, h, R.GILT)
	F.run(FK.s(k, "mr_paint"), [[0.25, 6.748, 1.0], [0.284, 6.748, 1.0], [0.284, 6.85, 1.0], [0.25, 6.85, 1.0, true], [0.25, 6.748, 1.0, true]], -h + 0.004, h - 0.004, PEACOCK)
	F.run(g, [[0.24, 6.832, 0.2], [0.29, 6.832, 0.2], [0.3, 6.846, 0.1], [0.322, 6.868, 0.1], [0.332, 6.88, 0.1, true], [0.332, 6.9, 0.1], [0.24, 6.9, 0.2, true], [0.24, 6.832, 0.2, true]], -h, h, R.GILT)
	for i in 38:
		R._star(g, Transform3D(Basis(), Vector3(-h + 0.25 + 0.5 * i, 6.8, 0.284)), 0.034, 0.008, R.GILT, true)
	# the track the halves run in, hung from the board
	_bar(ir, Transform3D(), Vector3(0, 6.535, 0), Vector3(h * 2.0 - 0.1, 0.036, 0.05), R.IRON, 0)
	for i in 19:
		_post(ir, Transform3D(), Vector3(-h + 0.5 + 1.0 * i, 6.552, 0), Vector3(0.03, 0.29, 0.012), R.IRON)
	# a plain skirt behind the swags
	FK.sheet(ve, 1, 380, func(i: int, j: int) -> Array:
		var z: float = 0.205 + 0.02 * [0.0, 1.0, 0.0, -1.0][j % 4]
		return [Vector3(lerpf(-h + 0.02, h - 0.02, j / 380.0), 6.33 + 0.51 * i, z), _dim(PEACOCK, [0.6, 0.85, 0.6, 0.4][j % 4]), Vector2(j * 0.06, 0.5 * i)], false, 0.6)
	# ...and one behind the track: no light comes over the curtain
	FK.sheet(ve, 1, 190, func(i: int, j: int) -> Array:
		var z: float = -0.123 + 0.012 * [0.0, 1.0, 0.0, -1.0][j % 4]
		return [Vector3(lerpf(-h + 0.02, h - 0.02, j / 190.0), 6.43 + 0.415 * i, z), _dim(PEACOCK, [0.5, 0.42, 0.5, 0.62][j % 4]), Vector2(j * 0.105, 0.415 * i)], true, 0.6)
	for sg: float in [-1.0, 1.0]:
		FK.sheet(ve, 1, 4, func(i: int, j: int) -> Array: return [Vector3(sg * (h - 0.02), 6.43 + 0.415 * i, lerpf(-0.123, 0.205, j / 4.0)), _dim(PEACOCK, 0.55), Vector2(j * 0.09, 0.415 * i)], sg > 0.0, 0.6)
	var each := h * 2.0 / 9.0
	for i in 9:
		_swag(k, -h + each * i, -h + each * (i + 1), 6.735, 0.255, 0.54)
	for i in 10:
		var x := -h + each * i
		if i == 0 or i == 9:
			_tail(k, x - signf(x) * 0.01, -signf(x), 6.74, 0.3, 0.62)
			continue
		for sg: float in [-1.0, 1.0]:
			_tail(k, x, sg, 6.74, 0.3, 0.6)
		_boss(g, Vector3(x, 6.71, 0.31))
		_tassel(k, Vector3(x, 6.69, 0.385), 0.42)
	# the crest
	var c := Transform3D(Basis(), Vector3(0, 6.44, 0.4))
	FK.into(FK.s(k, "mr_paint"), c * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(0.82, 1, 1)), Vector3(0, -0.01, -0.06)), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.105, 0.0, PEACOCK], [0.105, 0.055], [0.08, 0.075], [0.04, 0.086], [0.0, 0.09]], 20))
	FK.into(g, c * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(0.82, 1, 1)), Vector3(0, -0.01, -0.07)), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.0, 0.0, R.GILT], [0.128, 0.0], [0.132, 0.05, R.GILT, true], [0.128, 0.078], [0.114, 0.086], [0.1, 0.07]], 20))
	R._star(g, c * Transform3D(Basis(), Vector3(0, -0.01, 0.024)), 0.075, 0.016, R.GILT)
	_halo(g, c * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.23, 0.0)), 0.155, 0.017, R.GILT, 32, 8)
	for sg: float in [-1.0, 1.0]:
		_wing(g, c * Transform3D(Basis(), Vector3(sg * 0.07, -0.08, -0.03)), sg, Vector2(1.05, 0.74), 0.0, 0.018, R.GILT, true)


# A swag: folds that run with it, fringe along its foot.
static func _swag(k: Dictionary, x0: float, x1: float, y: float, z: float, drop: float) -> void:
	var rows := 12
	var cols := 16
	var at := func(i: int, j: int) -> Vector3:
		var v := float(i) / rows
		var f := float(j) / cols
		var sag := 1.0 - pow(absf(f * 2.0 - 1.0), 2.1)
		var fold := sin(v * TAU * 3.0 + 0.6)
		return Vector3(lerpf(x0, x1, f), y - lerpf(0.12 * sag, 0.08 + (drop - 0.08) * sag, pow(v, 0.85)), z + 0.02 + 0.055 * sag * sqrt(v) + 0.02 * fold * (0.3 + 0.7 * sag) * minf(v * 6.0, 1.0))
	FK.sheet(FK.s(k, "w_velvet"), rows, cols, func(i: int, j: int) -> Array:
		var p: Vector3 = at.call(i, j)
		return [p, _dim(PEACOCK, 0.88 + 0.36 * sin(float(i) / rows * TAU * 3.0 + 0.6)), Vector2(p.x, float(i) / rows * drop * 1.4)], true, 0.4)
	FK.sheet(FK.s(k, "mr_fringe"), 1, cols, func(i: int, j: int) -> Array:
		return [(at.call(rows, j) as Vector3) + Vector3(0, 0.012 - 0.1 * i, 0.004), R.GILT, Vector2(float(j) / cols * (x1 - x0) * 1.12, i)], true, 0.4)


# A tail beside a swag, longest at x, short toward sg.
static func _tail(k: Dictionary, x: float, sg: float, y: float, z: float, long: float) -> void:
	var at := func(v: float, j: int) -> Vector3:
		var f := j / 8.0
		return Vector3(x + sg * 0.25 * f * (0.5 + 0.5 * v), y - long * (1.0 - 0.55 * f) * v, z + (0.034 if j % 2 == 1 else 0.0) * (0.3 + 0.7 * v) + 0.02 * (1.0 - f))
	FK.sheet(FK.s(k, "w_velvet"), 2, 8, func(i: int, j: int) -> Array:
		var p: Vector3 = at.call(i / 2.0, j)
		return [p, _dim(PEACOCK_LIGHT, 1.12 if j % 2 == 1 else 0.62), Vector2(p.x, p.y)], sg > 0.0, 0.7)
	FK.sheet(FK.s(k, "mr_fringe"), 1, 8, func(i: int, j: int) -> Array:
		return [(at.call(1.0, j) as Vector3) + Vector3(0, 0.01 - 0.085 * i, 0.003), R.GILT, Vector2(j * 0.05, i)], sg > 0.0, 0.7)


# A gilt boss like a flower, standing out from `at` along z.
static func _boss(st: SurfaceTool, at: Vector3) -> void:
	FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(s: SurfaceTool) -> void: FK.turn(s, [[0.05, 0.0, R.GILT], [0.05, 0.05]], 14))
	R._rosette(st, Transform3D(Basis(), at + Vector3(0, 0, 0.05)), 0.085, R.GILT, 0.7)
	FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0, 0.044)), func(s: SurfaceTool) -> void: FK.turn(s, [[0.0, 0.0, R.GILT], [0.062, 0.0], [0.062, 0.0065]], 14))


# A tassel `long` from its cord's top at `at`.
static func _tassel(k: Dictionary, at: Vector3, long: float) -> void:
	var c := Color(0.84, 0.61, 0.25, 0.12)
	FK.into(FK.s(k, "x_bullion"), Transform3D(Basis(), at - Vector3(0, long, 0)), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.0, 0.0, _dim(c, 0.6)], [0.036, 0.0, _dim(c, 0.85)], [0.03, 0.1, c], [0.024, 0.135], [0.033, 0.142, c, true], [0.036, 0.158], [0.03, 0.18], [0.016, 0.192], [0.009, 0.205, c, true], [0.009, long]], 12))


# A halo: a ring as thick as t round xf's z.
static func _halo(st: SurfaceTool, xf: Transform3D, r: float, t: float, col: Color, n: int, m: int, from := 0.0, to := TAU) -> void:
	var whole := to - from > TAU - 0.01
	FK.sheet(st, n, m, func(i: int, j: int) -> Array:
		var a := from + (to - from) * (float(i % n) if whole else float(i)) / n
		var b := TAU * (j % m) / m
		var out := Vector3(cos(a), sin(a), 0)
		return [xf * (out * (r + cos(b) * t) + Vector3(0, 0, sin(b) * t)), col, Vector2(float(i) / n * TAU * r, b * t)], true, 0.2)
	if whole:
		return
	for e: Array in [[from, -1.0], [to, 1.0]]:
		var out := Vector3(cos(e[0]), sin(e[0]), 0)
		var pts := []
		for j in m:
			pts.append(xf * (out * (r + cos(TAU * j / m) * t) + Vector3(0, 0, sin(TAU * j / m) * t)))
		R._flat(st, pts, col, xf.basis * (Vector3(-out.y, out.x, 0) * float(e[1])))


# A wing lying on a face that looks along xf's z: its shoulder at xf's origin, spread to x (sg -1: to -x), s its size (1 x 0.8), turned up
# by `up`, each layer of feathers `high`. back: it is seen from behind too.
static func _wing(st: SurfaceTool, xf: Transform3D, sg: float, s: Vector2, up: float, high: float, col: Color, back := false, fine := true) -> void:
	var at := func(q: Vector2, z: float) -> Vector3: return xf * Vector3(q.x * sg, q.y, z)
	var arm := [Vector2(0.0, 0.0), Vector2(0.06, 0.13), Vector2(0.17, 0.25), Vector2(0.3, 0.31), Vector2(0.42, 0.3)]
	var on := func(t: float) -> Vector2:
		var i := mini(int(t * 4.0), 3)
		return (arm[i] as Vector2).lerp(arm[i + 1], t * 4.0 - i).rotated(up) * s
	# [how many, the direction of the outermost and the innermost, their lengths, width, layer]
	for row: Array in ([[13, 24.0, -92.0, 0.62, 0.24, 0.092, 0.0], [10, 4.0, -88.0, 0.34, 0.17, 0.082, 1.0], [8, -14.0, -84.0, 0.19, 0.1, 0.07, 2.0]] if fine else [[8, 24.0, -92.0, 0.62, 0.24, 0.13, 0.0], [6, -4.0, -88.0, 0.3, 0.14, 0.12, 1.0]]):
		var n: int = row[0]
		for i in n:
			var t := float(i) / (n - 1)
			var ang := deg_to_rad(lerpf(row[1], row[2], pow(t, 0.85)))
			var d := Vector2(cos(ang), sin(ang)).rotated(up) * s   # (stretched with the wing; the feather itself keeps its shape)
			var long := lerpf(row[3], row[4], pow(t, 0.8)) * d.length()
			d = d.normalized()
			var side := Vector2(-d.y, d.x)
			var wide: float = float(row[5]) * lerpf(1.0, 0.75, t) * sqrt(s.x * s.y)
			var foot: Vector2 = on.call(1.0 - 0.94 * t)
			var z: float = high * (float(row[6]) * 0.8 + 0.14 * (i % 5))
			var top := z + high
			for e: float in [-1.0, 1.0]:   # (its two vanes, a keel between them)
				var p := [foot, foot + d * long * 0.34 + side * wide * 0.46 * e, foot + d * long * 0.8 + side * wide * 0.5 * e, foot + d * long]
				var keel := [foot + d * long * 0.34, foot + d * long * 0.8]
				var v := func(q: Vector2, zz: float) -> Array: return [at.call(q, zz), col, q]
				FK.grp(st, 0.3)
				var out: Vector3 = xf.basis.z
				FK.tri(st, v.call(p[0], z + high * 0.5), v.call(p[1], z), v.call(keel[0], top), out)
				FK.quad(st, v.call(p[1], z), v.call(p[2], z), v.call(keel[1], top), v.call(keel[0], top), out)
				FK.tri(st, v.call(p[2], z), v.call(p[3], z), v.call(keel[1], top), out)
				if back:
					FK.grp(st, 0.3)
					FK.tri(st, v.call(p[0], z + high * 0.5), v.call(p[1], z), v.call(p[3], z), -out)
					FK.tri(st, v.call(p[1], z), v.call(p[2], z), v.call(p[3], z), -out)
	var pts := []
	var rad := []
	for i in 9:
		pts.append(at.call(on.call(i / 8.0), high * 2.4))
		rad.append(lerpf(0.02, 0.034, sin(PI * minf(i / 8.0 + 0.15, 1.0))) * minf(s.x, s.y) * (0.6 if i == 8 else 1.0))
	FK.sweep(st, pts, rad, col, 6)


# ---------------------------------------------------------------- letters

# Capitals as an engraver cut them for a theater's bills, thick stems, hairlines and flat feet: each drawn here from bars, bows and
# strokes, a capital 1 high. (The game's fonts are for its menus.)
const THICK := 0.17
const THIN := 0.055
const CLOSE := {"AT": 0.09, "TA": 0.09, "AV": 0.12, "VA": 0.12, "AY": 0.12, "YA": 0.12, "AW": 0.1, "WA": 0.1, "LT": 0.1, "LY": 0.12, "TO": 0.05, "OT": 0.05, "PA": 0.1, "FA": 0.1, "RY": 0.05, "TY": 0.0, "OV": 0.05, "VO": 0.05, "RT": 0.04, "KO": 0.04, "RO": 0.02}

static var _glyphs := {}
static var _glyph_guard := Mutex.new()


static func _p(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


static func _rect(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return _p([x0, y0, x1, y0, x1, y1, x0, y1])


# A foot (or, with up -1, a head) of a stem w wide, its flat side at y.
static func _foot(x: float, y: float, w: float, up := 1.0, more := 0.085) -> PackedVector2Array:
	var h := w * 0.5
	return _p([x - h - more, y, x + h + more, y, x + h + more, y + 0.036 * up, x + h, y + 0.1 * up, x - h, y + 0.1 * up, x - h - more, y + 0.036 * up])


# A stem: feet 1 at its bottom, 2 at its top, 3 both.
static func _stem(x: float, feet := 3, w := THICK, y0 := 0.0, y1 := 1.0) -> Array:
	var out := [_rect(x - w * 0.5, x + w * 0.5, y0, y1)]
	if feet & 1:
		out.append(_foot(x, y0, w, 1.0, 0.085 if w > 0.1 else 0.105))
	if feet & 2:
		out.append(_foot(x, y1, w, -1.0, 0.085 if w > 0.1 else 0.105))
	return out


# A bow: the band between two ovals (middle, radii) from one angle to another, in degrees.
static func _bow(c: Vector2, r: Vector2, ci: Vector2, ri: Vector2, from: float, to: float, n := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	for i in range(n, -1, -1):
		var a := deg_to_rad(lerpf(from, to, float(i) / n))
		out.append(ci + Vector2(cos(a), sin(a)) * ri)
	return out


# Both halves of a closed bow, thick at its sides.
static func _oval(c: Vector2, r: Vector2, thick: float) -> Array:
	var ri := r - Vector2(thick, THIN)
	return [_bow(c, r, c, ri, -90, 90), _bow(c, r, c, ri, 90, 270)]


# A stroke along a curve, each point [x, y, how wide].
static func _pen(pts: Array, n := 4) -> PackedVector2Array:
	var line := []
	var m := pts.size()
	for i in m - 1:
		var e := [pts[maxi(i - 1, 0)], pts[i], pts[i + 1], pts[mini(i + 2, m - 1)]].map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
		for j in n:
			line.append((e[1] as Vector3).cubic_interpolate(e[2], e[0], e[3], float(j) / n))
	line.append(Vector3(pts[m - 1][0], pts[m - 1][1], pts[m - 1][2]))
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in line.size():
		var d: Vector3 = line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := Vector2(-d.y, d.x).normalized() * maxf(line[i].z, 0.002) * 0.5
		a.append(Vector2(line[i].x, line[i].y) + side)
		b.append(Vector2(line[i].x, line[i].y) - side)
	b.reverse()
	a.append_array(b)
	return a


static func _dot(x: float, y: float, r: float, n := 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2(x + cos(TAU * i / n) * r, y + sin(TAU * i / n) * r))
	return out


# What a letter is made of: [its width, its parts, where to cut it upright so that no piece has a hole].
static func _parts(c: String) -> Array:
	var u := THICK
	var t := THIN
	match c:
		"A": return [0.80, [_p([0.09, 0, 0.15, 0, 0.43, 1, 0.375, 1]), _p([0.355, 1, 0.455, 1, 0.755, 0, 0.56, 0]), _rect(0.16, 0.65, 0.29, 0.34), _foot(0.12, 0, 0.055, 1, 0.1), _foot(0.655, 0, 0.18, 1, 0.07)], [0.4]]
		"B": return [0.75, _stem(0.16) + [_bow(Vector2(0.36, 0.755), Vector2(0.3, 0.245), Vector2(0.36, 0.755), Vector2(0.14, 0.19), -90, 90), _bow(Vector2(0.37, 0.268), Vector2(0.355, 0.268), Vector2(0.37, 0.268), Vector2(0.185, 0.213), -90, 90),
				_rect(0.16, 0.37, 1.0 - t, 1.0), _rect(0.16, 0.37, 0.485, 0.535), _rect(0.16, 0.37, 0.0, t)], [0.36]]
		"C": return [0.78, [_bow(Vector2(0.42, 0.5), Vector2(0.4, 0.515), Vector2(0.445, 0.5), Vector2(0.255, 0.46), 48, 318, 24), _p([0.70, 1.0, 0.735, 1.0, 0.735, 0.655, 0.7, 0.655, 0.655, 0.8, 0.59, 0.86, 0.65, 0.92])], []]
		"D": return [0.84, _stem(0.16) + [_bow(Vector2(0.36, 0.5), Vector2(0.445, 0.5), Vector2(0.36, 0.5), Vector2(0.27, 0.445), -90, 90, 18), _rect(0.16, 0.36, 1.0 - t, 1.0), _rect(0.16, 0.36, 0.0, t)], [0.35]]
		"E": return [0.72, _stem(0.16) + [_p([0.16, 1, 0.63, 1, 0.63, 0.7, 0.597, 0.7, 0.53, 0.87, 0.42, 1.0 - t, 0.16, 1.0 - t]), _p([0.16, 0, 0.665, 0, 0.665, 0.33, 0.63, 0.33, 0.56, 0.14, 0.44, t, 0.16, t]),
				_rect(0.16, 0.44, 0.485, 0.535), _p([0.44, 0.38, 0.475, 0.38, 0.475, 0.64, 0.44, 0.64, 0.405, 0.535, 0.405, 0.485])], []]
		"F": return [0.68, _stem(0.16) + [_p([0.16, 1, 0.63, 1, 0.63, 0.7, 0.597, 0.7, 0.53, 0.87, 0.42, 1.0 - t, 0.16, 1.0 - t]), _rect(0.16, 0.44, 0.485, 0.535), _p([0.44, 0.38, 0.475, 0.38, 0.475, 0.64, 0.44, 0.64, 0.405, 0.535, 0.405, 0.485])], []]
		"G": return [0.86, [_bow(Vector2(0.42, 0.5), Vector2(0.4, 0.515), Vector2(0.445, 0.5), Vector2(0.255, 0.46), 48, 312, 24), _p([0.70, 1.0, 0.735, 1.0, 0.735, 0.655, 0.7, 0.655, 0.655, 0.8, 0.59, 0.86, 0.65, 0.92]),
				_rect(0.60, 0.60 + u, 0.03, 0.42), _foot(0.685, 0.44, u, -1.0, 0.07)], []]
		"H": return [0.88, _stem(0.16) + _stem(0.72) + [_rect(0.16, 0.72, 0.485, 0.535)], []]
		"I": return [0.33, _stem(0.165), []]
		"J": return [0.52, _stem(0.34, 2, u, 0.25, 1.0) + [_pen([[0.34, 0.27, 0.17], [0.33, 0.13, 0.15], [0.24, 0.02, 0.06], [0.13, 0.02, 0.055], [0.08, 0.12, 0.06]]), _dot(0.1, 0.15, 0.075)], []]
		"K": return [0.86, _stem(0.16) + [_p([0.2, 0.33, 0.2, 0.41, 0.62, 1.0, 0.69, 1.0]), _p([0.32, 0.5, 0.43, 0.655, 0.79, 0, 0.58, 0]), _foot(0.655, 1, 0.05, -1.0, 0.1), _foot(0.685, 0, 0.18, 1, 0.075)], []]
		"L": return [0.69, _stem(0.16) + [_p([0.16, 0, 0.655, 0, 0.655, 0.36, 0.62, 0.36, 0.55, 0.15, 0.43, t, 0.16, t])], []]
		"M": return [1.04, _stem(0.13, 1, 0.055) + _stem(0.86) + [_p([0.03, 1, 0.285, 1, 0.55, 0.16, 0.5, 0.0, 0.46, 0.0, 0.13, 0.93, 0.03, 0.964]), _p([0.46, 0, 0.51, 0, 0.86, 1, 0.79, 1])], []]
		"N": return [0.89, _stem(0.13, 1, 0.055) + _stem(0.74, 2, 0.055) + [_p([0.03, 1, 0.285, 1, 0.767, 0.12, 0.767, -0.01, 0.69, -0.01, 0.13, 0.93, 0.03, 0.964])], []]
		"O": return [0.84, _oval(Vector2(0.42, 0.5), Vector2(0.4, 0.515), u), [0.42]]
		"P": return [0.73, _stem(0.16) + [_bow(Vector2(0.36, 0.73), Vector2(0.335, 0.27), Vector2(0.36, 0.73), Vector2(0.165, 0.215), -90, 90), _rect(0.16, 0.37, 1.0 - t, 1.0), _rect(0.16, 0.37, 0.46, 0.515)], [0.36]]
		"Q": return [0.86, _oval(Vector2(0.42, 0.5), Vector2(0.4, 0.515), u) + [_pen([[0.4, 0.13, 0.05], [0.5, 0.13, 0.09], [0.6, -0.03, 0.14], [0.72, -0.15, 0.1], [0.86, -0.12, 0.03]])], [0.42]]
		"R": return [0.85, _stem(0.16) + [_bow(Vector2(0.36, 0.745), Vector2(0.325, 0.255), Vector2(0.36, 0.745), Vector2(0.155, 0.2), -90, 90), _rect(0.16, 0.37, 1.0 - t, 1.0), _rect(0.16, 0.37, 0.49, 0.545),
				_pen([[0.4, 0.52, 0.06], [0.53, 0.43, 0.14], [0.58, 0.26, 0.17], [0.62, 0.08, 0.15], [0.72, 0.02, 0.075], [0.82, 0.09, 0.035]])], [0.36]]
		"S": return [0.66, [_pen([[0.585, 0.78, 0.055], [0.5, 0.93, 0.055], [0.33, 0.985, 0.06], [0.16, 0.9, 0.12], [0.125, 0.74, 0.165], [0.23, 0.6, 0.18], [0.39, 0.485, 0.19], [0.525, 0.355, 0.185], [0.535, 0.2, 0.15], [0.45, 0.06, 0.085], [0.3, 0.013, 0.055], [0.14, 0.07, 0.055], [0.065, 0.24, 0.055]]),
				_p([0.565, 0.67, 0.6, 0.67, 0.6, 1.0, 0.567, 1.0, 0.52, 0.93]), _p([0.05, 0.345, 0.085, 0.345, 0.13, 0.07, 0.087, 0.0, 0.05, 0.0])], []]
		"T": return [0.74, _stem(0.37, 1) + [_p([0.02, 1, 0.72, 1, 0.72, 0.69, 0.687, 0.69, 0.62, 0.88, 0.53, 1.0 - t, 0.21, 1.0 - t, 0.12, 0.88, 0.053, 0.69, 0.02, 0.69])], []]
		"U": return [0.84, _stem(0.17, 2, u, 0.32, 1.0) + _stem(0.7, 2, 0.055, 0.32, 1.0) + [_bow(Vector2(0.4063, 0.32), Vector2(0.3213, 0.335), Vector2(0.4638, 0.32), Vector2(0.2088, 0.275), 180, 360, 18)], []]
		"V": return [0.80, [_p([0.07, 1, 0.255, 1, 0.47, 0.18, 0.43, -0.01, 0.37, -0.01]), _p([0.375, -0.01, 0.43, -0.01, 0.715, 1, 0.66, 1]), _foot(0.16, 1, 0.18, -1.0, 0.065), _foot(0.685, 1, 0.05, -1.0, 0.1)], []]
		"W": return [1.18, [_p([0.07, 1, 0.255, 1, 0.42, 0.18, 0.39, -0.01, 0.33, -0.01]), _p([0.335, -0.01, 0.39, -0.01, 0.6, 1, 0.545, 1]), _p([0.47, 1, 0.65, 1, 0.82, 0.18, 0.79, -0.01, 0.73, -0.01]), _p([0.735, -0.01, 0.79, -0.01, 1.09, 1, 1.035, 1]),
				_foot(0.16, 1, 0.18, -1.0, 0.065), _foot(1.06, 1, 0.05, -1.0, 0.1), _foot(0.56, 1, 0.18, -1.0, 0.04)], []]
		"X": return [0.84, [_p([0.07, 1, 0.28, 1, 0.77, 0, 0.555, 0]), _p([0.08, 0, 0.145, 0, 0.74, 1, 0.675, 1]), _foot(0.175, 1, 0.19, -1.0, 0.065), _foot(0.7, 1, 0.05, -1.0, 0.1), _foot(0.665, 0, 0.19, 1.0, 0.065), _foot(0.115, 0, 0.05, 1.0, 0.1)], []]
		"Y": return [0.80, _stem(0.4, 1, u, 0.0, 0.46) + [_p([0.06, 1, 0.25, 1, 0.485, 0.43, 0.315, 0.43]), _p([0.41, 0.43, 0.485, 0.43, 0.725, 1, 0.665, 1]), _foot(0.155, 1, 0.18, -1.0, 0.065), _foot(0.695, 1, 0.05, -1.0, 0.1)], []]
		"Z": return [0.72, [_p([0.06, 1, 0.65, 1, 0.65, 0.96, 0.27, t, 0.14, t * 0.5, 0.04, 0, 0.04, 0.04, 0.43, 1.0 - t, 0.26, 1.0 - t, 0.15, 0.9, 0.093, 0.7, 0.06, 0.7]), _p([0.04, 0, 0.67, 0, 0.67, 0.32, 0.637, 0.32, 0.57, 0.12, 0.46, t, 0.04, t])], []]
		"0": return [0.70, _oval(Vector2(0.35, 0.5), Vector2(0.32, 0.515), 0.155), [0.35]]
		"1": return [0.50, _stem(0.27, 1) + [_p([0.355, 1.0, 0.285, 1.0, 0.05, 0.85, 0.05, 0.8, 0.185, 0.84, 0.355, 0.84])], []]
		"2": return [0.68, [_pen([[0.1, 0.72, 0.09], [0.13, 0.87, 0.06], [0.29, 0.985, 0.055], [0.46, 0.9, 0.12], [0.51, 0.73, 0.165], [0.43, 0.53, 0.13], [0.27, 0.32, 0.075], [0.09, 0.06, 0.05]]), _dot(0.14, 0.73, 0.085),
				_p([0.04, 0, 0.59, 0, 0.635, 0.3, 0.6, 0.3, 0.54, 0.17, 0.14, 0.17, 0.04, 0.05])], []]
		"3": return [0.66, [_pen([[0.1, 0.78, 0.06], [0.16, 0.92, 0.055], [0.3, 0.985, 0.055], [0.44, 0.9, 0.12], [0.47, 0.76, 0.15], [0.4, 0.61, 0.1], [0.24, 0.53, 0.05]]), _pen([[0.24, 0.53, 0.05], [0.44, 0.46, 0.1], [0.52, 0.28, 0.17], [0.43, 0.08, 0.11], [0.27, 0.015, 0.055], [0.12, 0.08, 0.055], [0.08, 0.23, 0.06]]),
				_dot(0.14, 0.77, 0.08), _dot(0.13, 0.23, 0.085)], []]
		"4": return [0.72, _stem(0.48, 1) + [_p([0.565, 1, 0.45, 1, 0.03, 0.31, 0.03, 0.27, 0.095, 0.27, 0.45, 0.86]), _rect(0.03, 0.68, 0.255, 0.31)], [0.3]]
		"5": return [0.68, [_p([0.11, 1, 0.55, 1, 0.52, 0.85, 0.165, 0.85, 0.165, 0.5, 0.11, 0.47]), _pen([[0.13, 0.49, 0.05], [0.3, 0.61, 0.055], [0.47, 0.53, 0.12], [0.54, 0.33, 0.17], [0.45, 0.1, 0.12], [0.28, 0.015, 0.055], [0.12, 0.08, 0.055], [0.08, 0.23, 0.06]]), _dot(0.13, 0.22, 0.085)], []]
		"6", "9":
			var six := _oval(Vector2(0.35, 0.31), Vector2(0.31, 0.325), 0.15) + [_pen([[0.115, 0.3, 0.15], [0.14, 0.55, 0.16], [0.26, 0.85, 0.11], [0.42, 0.985, 0.055], [0.56, 0.9, 0.055]]), _dot(0.55, 0.85, 0.07)]
			if c == "6":
				return [0.70, six, [0.35]]
			return [0.70, six.map(func(q: PackedVector2Array) -> PackedVector2Array: return Transform2D(PI, Vector2(0.70, 1.0)) * q), [0.35]]
		"7": return [0.64, [_p([0.05, 1, 0.62, 1, 0.62, 0.95, 0.35, 0, 0.17, 0, 0.5, 0.85, 0.14, 0.85, 0.09, 0.7, 0.05, 0.7])], []]
		"8": return [0.68, _oval(Vector2(0.34, 0.76), Vector2(0.255, 0.255), 0.13) + _oval(Vector2(0.34, 0.265), Vector2(0.305, 0.28), 0.155), [0.34]]
		".": return [0.18, [_dot(0.09, 0.075, 0.085)], []]
		",": return [0.2, [_dot(0.1, 0.075, 0.085), _pen([[0.13, 0.08, 0.1], [0.15, -0.04, 0.06], [0.07, -0.16, 0.02]])], []]
		":": return [0.18, [_dot(0.09, 0.075, 0.085), _dot(0.09, 0.52, 0.085)], []]
		"-": return [0.4, [_rect(0.04, 0.36, 0.38, 0.46)], []]
		"'": return [0.16, [_p([0.02, 1, 0.14, 1, 0.1, 0.68, 0.06, 0.68])], []]
		"^": return [0.84, [_p([0.42, 1.08, 0.80, 0.62, 0.70, 0.60, 0.505, 0.72, 0.505, 0.0, 0.335, 0.0, 0.335, 0.72, 0.14, 0.60, 0.04, 0.62]), _foot(0.42, 0, THICK)], []]
	return [0.4, [], []]


# Many shapes made one: none of them overlap any more (their holes are given up: cut them first).
static func _one(polys: Array) -> Array:
	var out := []
	for p: PackedVector2Array in polys:
		var q := p
		var rest := []
		for w: PackedVector2Array in out:
			var both := Geometry2D.merge_polygons(w, q).filter(func(e: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(e))
			if both.size() == 1:
				q = both[0]
			else:
				rest.append(w)
		rest.append(q)
		out = rest
	return out


# A letter: [its width, its pieces, its cuts].
static func _glyph(c: String) -> Array:
	_glyph_guard.lock()
	if not _glyphs.has(c):
		var g := _parts(c)
		var out := []
		var at: Array = [-1.0] + g[2] + [3.0]
		for s in at.size() - 1:
			var strip := _rect(at[s], at[s + 1], -1.0, 2.0)
			var parts := []
			for p: PackedVector2Array in g[1]:
				parts.append_array(Geometry2D.intersect_polygons(p, strip))
			out.append_array(_one(parts))
		_glyphs[c] = [g[0], out, g[2]]
	var had: Array = _glyphs[c]
	_glyph_guard.unlock()
	return had


# A line of capitals on a face that looks along xf's z, its middle at mid, h high. wide: no wider than that, or with fit just as wide as that
# (as a printer set a bill). deep: letters cast that deep, else printed flat.
static func _say(st: SurfaceTool, txt: String, xf: Transform3D, mid: Vector3, h: float, col: Color, wide := 0.0, deep := 0.0, fit := false, gap := 0.1) -> void:
	txt = txt.to_upper()
	var at := 0.0
	var row := []
	for i in txt.length():
		if txt[i] == " ":
			at += 0.3
			continue
		if i > 0:
			at -= float(CLOSE.get(txt.substr(i - 1, 2), 0.0))
		var g := _glyph(txt[i])
		row.append([at, g])
		at += float(g[0]) + gap
	at -= gap
	var sx := h
	if wide > 0.0:
		sx = clampf(wide / at, h * 0.6, h * 1.6) if fit else minf(h, wide / at)
		if sx * at > wide + 0.001:
			sx = wide / at
		h = minf(h, sx / 0.6)
	var from := mid - Vector3(at * sx * 0.5, h * 0.5, 0)
	FK.grp(st, 0.3)
	var flat := FK._group
	for e: Array in row:
		var o: float = e[0]
		for p: PackedVector2Array in e[1][1]:
			var tris := Geometry2D.triangulate_polygon(p)
			var pt := func(q: Vector2, z: float) -> Array: return [xf * (from + Vector3((o + q.x) * sx, q.y * h, z)), col, Vector2(o + q.x, q.y) * h]
			st.set_smooth_group(flat)
			st.set_uv2(Vector2(flat, 0.3))
			for i in range(0, tris.size(), 3):
				FK.tri(st, pt.call(p[tris[i]], deep), pt.call(p[tris[i + 1]], deep), pt.call(p[tris[i + 2]], deep), xf.basis.z)
			if deep <= 0.0:
				continue
			var n := p.size()
			for i in n:
				var a := p[i]
				var b := p[(i + 1) % n]
				if (e[1][2] as Array).any(func(x: float) -> bool: return absf(a.x - x) < 0.0005 and absf(b.x - x) < 0.0005):
					continue   # (where the letter was cut)
				if i == 0 or (a - p[(i + n - 1) % n]).normalized().dot((b - a).normalized()) < 0.85:
					FK.grp(st, 0.3)
				var out := Vector2(b.y - a.y, a.x - b.x)
				FK.quad(st, pt.call(a, 0.0), pt.call(b, 0.0), pt.call(b, deep), pt.call(a, deep), xf.basis * Vector3(out.x * h, out.y * sx, 0))


# ---------------------------------------------------------------- the signs

static func board(k: Dictionary, look: int) -> void:
	look = clampi(look, 0, SIGNS.size() - 1)
	var s: Vector3 = SIGNS[look]
	match look:
		0: _big_sign(k, s)
		1: _playbill(k, s, [["TONIGHT", 0.79, 0.048, 0.38, 0], ["-", 0.753], ["THE SONG", 0.67, 0.12, 0.5, 2], ["as rehearsed", 0.576, 0.034, 0.33, 0], ["since the beginning", 0.53, 0.032, 0.43, 0], ["*", 0.482],
				["performance no.", 0.435, 0.034, 0.38, 0], ["2,191,500", 0.345, 0.1, 0.5, 1], ["=", 0.265], ["still not quite", 0.178, 0.085, 0.5, 2]])
		2: _playbill(k, s, [["AUDITIONS", 0.775, 0.085, 0.5, 1], ["=", 0.712], ["altos", 0.605, 0.15, 0.48, 2], ["wanted", 0.487, 0.055, 0.36, 0], ["*", 0.432], ["must bring", 0.385, 0.036, 0.29, 0], ["own harp", 0.337, 0.036, 0.25, 0], ["-", 0.297],
				["eternity", 0.227, 0.075, 0.5, 1], ["minimum", 0.143, 0.045, 0.31, 0]])
		3: _break_card(k)
		4: _door_sign(k, s, ["PROPS", "everything in here is a prop"], true)
		11, 12, 13, 14, 15: _door_sign(k, s, [["MUSIC LIBRARY", "TEA ROOM", "CLOAKROOM", "BOX OFFICE", "BALCONY"][look - 11]], false, look == 15)
		17: _door_sign(k, s, ["QUIET PLEASE", "THEY ARE COUNTING"], false)
		18: _reminder(k, s)
		_: _door_sign(k, s, [{5: "COSTUMES", 6: "SCENERY", 7: "INSTRUMENTS", 8: "PRACTICE ROOM A", 9: "PRACTICE ROOM B", 10: "PRACTICE ROOM C", 16: "STAGE DOOR"}[look]], true)


# A board w x h in a gilt frame, back plain, its middle at xf; the frame stands `deep` out. Returns how high its field lies.
static func _panel(k: Dictionary, xf: Transform3D, w: float, h: float, deep: float, enamel: bool, broad := 0.034) -> float:
	var z := deep * 0.5
	var left := F.mitred(FK.s(k, "mr_gilt"), w, h, [[0.0, 0.0, 0.2], [0.0, deep * 0.72, 0.2], [broad * 0.16, deep * 0.94, 0.1, true], [broad * 0.36, deep, 0.05], [broad * 0.56, deep * 0.94, 0.1], [broad * 0.66, deep * 0.72, 0.3, true], [broad * 0.86, deep * 0.66, 0.1], [broad, z - 0.001, 0.3]], R.GILT, xf)
	var a := Vector2(left.x * 0.5 + 0.002, left.y * 0.5 + 0.002)
	R._flat(FK.s(k, "x_enamel" if enamel else "mr_wood"), R._box4(-a.x, a.x, -a.y, a.y, z).map(func(p: Vector3) -> Vector3: return xf * p), PEACOCK if enamel else _dim(DARK_WALNUT, 0.72), xf.basis.z)
	R._flat(FK.s(k, "mr_wood"), R._box4(-w * 0.5, w * 0.5, -h * 0.5, h * 0.5, 0.0).map(func(p: Vector3) -> Vector3: return xf * p), DARK_WALNUT, -xf.basis.z)
	return z


static func _door_sign(k: Dictionary, s: Vector3, lines: Array, enamel: bool, arrow := false) -> void:
	var xf := Transform3D(Basis(), Vector3(0, s.y * 0.5, 0))
	var z := _panel(k, xf, s.x, s.y, s.z * 0.8, enamel)
	var g := FK.s(k, "mr_gilt")
	F.mitred(g, s.x - 0.1, s.y - 0.1, [[0.0, z, 0.2], [0.001, z + 0.002, 0.1], [0.004, z + 0.002, 0.1], [0.005, z, 0.2]], R.GILT, xf)
	var room := s.x - 0.35
	var gilt := R.GILT.lightened(0.0 if enamel else 0.22)
	if lines.size() == 1:
		_say(g, lines[0], xf, Vector3(0, 0, z), 0.115, gilt, room, 0.007)
	elif s.x > 1.35:
		_say(g, lines[0], xf, Vector3(0, 0.075, z), 0.115, gilt, room, 0.007)
		_say(g, lines[1], xf, Vector3(0, -0.095, z), 0.062, gilt, room, 0.006)
	else:
		_say(g, lines[0], xf, Vector3(0, 0.055, z), 0.12, R.GILT, room, 0.007)
		_say(g, lines[1], xf, Vector3(0, -0.092, z), 0.046, gilt, room, 0.004)
	for sg: float in [-1.0, 1.0]:
		var at := Vector3(sg * (s.x * 0.5 - (0.12 if arrow else 0.1)), 0.0, z)
		if arrow:
			_say(g, "^", xf, at, 0.13, gilt, 0.0, 0.007)
		else:
			R._star(g, xf * Transform3D(Basis(), at), 0.036, 0.009, R.GILT)


# Over the foyer's middle door: peacock enamel, letters a hand high, the halo and its wings on top.
static func _big_sign(k: Dictionary, s: Vector3) -> void:
	var h := 0.68
	var xf := Transform3D(Basis(), Vector3(0, h * 0.5, 0))
	var z := _panel(k, xf, s.x, h, 0.07, true, 0.07)
	var g := FK.s(k, "mr_gilt")
	F.mitred(g, s.x - 0.21, h - 0.21, [[0.0, z, 0.2], [0.002, z + 0.004, 0.1], [0.01, z + 0.004, 0.1], [0.012, z, 0.2]], R.GILT, xf)
	_say(g, "CHOIR PRACTICE", xf, Vector3(0, -0.015, z), 0.25, R.GILT, 2.44, 0.016)
	for sg: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			R._star(g, xf * Transform3D(Basis(), Vector3(sg * (s.x * 0.5 - 0.15), y * 0.19, z)), 0.045, 0.01, R.GILT)
	# the crest: a board cut to its outline behind it
	var c := Transform3D(Basis(), Vector3(0, h + 0.02, 0.0))
	var pts := PackedVector2Array([Vector2(-0.5, -0.02), Vector2(0.5, -0.02), Vector2(0.44, 0.05), Vector2(0.24, 0.075), Vector2(0.15, 0.13)])
	for i in 9:
		var a := deg_to_rad(lerpf(-10.0, 190.0, i / 8.0))
		pts.append(Vector2(cos(a) * 0.125, 0.165 + sin(a) * 0.125))
	pts.append_array([Vector2(-0.15, 0.13), Vector2(-0.24, 0.075), Vector2(-0.44, 0.05)])
	_plate(FK.s(k, "x_enamel"), c, pts, 0.0, 0.03, PEACOCK)
	for sg: float in [-1.0, 1.0]:
		_wing(g, c * Transform3D(Basis(), Vector3(sg * 0.13, 0.05, 0.03)), sg, Vector2(0.72, 0.36), 0.0, 0.011, R.GILT, true, false)
	_halo(g, c * Transform3D(Basis(), Vector3(0, 0.165, 0.037)), 0.095, 0.013, R.GILT, 28, 8)
	R._star(g, c * Transform3D(Basis(), Vector3(0, 0.165, 0.03)), 0.06, 0.014, R.GILT)


# A board cut to an outline (counterclockwise), from z0 to z1 along xf's z.
static func _plate(st: SurfaceTool, xf: Transform3D, pts: PackedVector2Array, z0: float, z1: float, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(pts)
	for e: Array in [[z1, 1.0], [z0, -1.0]]:
		FK.grp(st, 0.3)
		for t in range(0, tris.size(), 3):
			var q := []
			for i in 3:
				var p := pts[tris[t + i]]
				q.append([xf * Vector3(p.x, p.y, e[0]), col, p])
			FK.tri(st, q[0], q[1], q[2], xf.basis.z * float(e[1]))
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		if i == 0 or (a - pts[(i + n - 1) % n]).normalized().dot((b - a).normalized()) < 0.8:
			FK.grp(st, 0.3)
		FK.quad(st, [xf * Vector3(a.x, a.y, z0), col, a], [xf * Vector3(b.x, b.y, z0), col, b], [xf * Vector3(b.x, b.y, z1), col, b], [xf * Vector3(a.x, a.y, z1), col, a], xf.basis * Vector3(b.y - a.y, a.x - b.x, 0))


# A bill printed in two inks, in a walnut frame without a glass. lines: [text, height of its middle, how high, how wide, ink]; "-" a rule,
# "=" two of them, "*" a rule with a star in it.
static func _playbill(k: Dictionary, s: Vector3, lines: Array) -> void:
	var xf := Transform3D(Basis(), Vector3(0, s.y * 0.5, 0))
	var left := F.mitred(FK.s(k, "mr_wood"), s.x, s.y, [[0.0, 0.0, 0.8], [0.0, 0.034, 0.5], [0.006, 0.042, 0.4], [0.026, 0.044, 1.0, true], [0.034, 0.036, 0.4], [0.038, 0.026, 0.5]], WALNUT, xf)
	left = F.mitred(FK.s(k, "mr_gilt"), left.x + 0.002, left.y + 0.002, [[0.0, 0.028, 0.2], [0.006, 0.03, 0.05], [0.01, 0.012, 0.2]], R.GILT, xf)
	R._flat(FK.s(k, "mr_wood"), R._box4(-s.x * 0.5, s.x * 0.5, 0, s.y, 0.0), DARK_WALNUT, Vector3.FORWARD)
	var pa := FK.s(k, "mr_plaster")
	R._flat(pa, R._box4(-left.x * 0.5 - 0.002, left.x * 0.5 + 0.002, s.y * 0.5 - left.y * 0.5 - 0.002, s.y * 0.5 + left.y * 0.5 + 0.002, 0.013), IVORY, Vector3.BACK)
	var z := 0.0145
	var inks := [INK, Color(0.03, 0.27, 0.29, 1.0), Color(0.42, 0.25, 0.09, 1.0)]
	var rule := func(y: float, x0: float, x1: float, t: float) -> void: R._flat(pa, R._box4(x0, x1, y - t * 0.5, y + t * 0.5, z), INK, Vector3.BACK)
	# a border, the halo with its wings at the head
	for e: Array in [[left.x - 0.03, left.y - 0.03, 0.005], [left.x - 0.05, left.y - 0.05, 0.002]]:
		F.mitred(pa, e[0], e[1], [[0.0, z, 1.0], [e[2], z, 1.0]], INK, xf)
	var top := Transform3D(Basis(), Vector3(0, 0.867, z))
	_halo_flat(pa, top, 0.024, 0.0055, inks[2])
	for sg: float in [-1.0, 1.0]:
		for i in 6:
			var a := deg_to_rad(27.0 - 15.0 * i)
			R._leaf_flat(pa, top * Vector3(sg * (0.032 - 0.002 * i), 0.006 - 0.005 * i, 0), Vector2(cos(a) * sg, sin(a)), 0.1 - 0.013 * i, 0.014, 0.0012, inks[1])
	for e: Array in lines:
		var y: float = e[1]
		match e[0]:
			"-": rule.call(y, -0.17, 0.17, 0.003)
			"=":
				rule.call(y + 0.005, -0.25, 0.25, 0.005)
				rule.call(y - 0.004, -0.25, 0.25, 0.0018)
			"*":
				rule.call(y, -0.25, -0.035, 0.0025)
				rule.call(y, 0.035, 0.25, 0.0025)
				R._star(pa, Transform3D(Basis(), Vector3(0, y, z)), 0.022, 0.001, inks[2])
			_: _say(pa, e[0], Transform3D(), Vector3(0, y, z), e[2], inks[e[4]], e[3], 0.0, true)


static func _halo_flat(st: SurfaceTool, xf: Transform3D, r: float, t: float, col: Color) -> void:
	FK.sheet(st, 1, 20, func(i: int, j: int) -> Array:
		var a := TAU * (j % 20) / 20.0
		var p := Vector2(cos(a), sin(a)) * (r + (t if i == 1 else -t))
		return [xf * Vector3(p.x, p.y, 0), col, p], true, 0.3)


# A card on a string over a brass nail, a little askew.
static func _break_card(k: Dictionary) -> void:
	var xf := Transform3D(Basis(Vector3.BACK, -0.035), Vector3(0, 0.215, 0.004))
	var pa := FK.s(k, "mr_plaster")
	var w := 0.4
	var h := 0.2
	var pts := PackedVector2Array()
	for c: Array in [[1, -1, -90], [1, 1, 0], [-1, 1, 90], [-1, -1, 180]]:   # (round corners)
		for i in 5:
			var a := deg_to_rad(float(c[2]) + 22.5 * i)
			pts.append(Vector2(c[0] * (w - 0.03), c[1] * (h - 0.03)) + Vector2(cos(a), sin(a)) * 0.03)
	_plate(pa, xf, pts, 0.0, 0.006, IVORY)
	F.mitred(pa, w * 2.0 - 0.05, h * 2.0 - 0.05, [[0.0, 0.0075, 1.0], [0.006, 0.0075, 1.0]], Color(0.03, 0.27, 0.29, 1.0), xf)
	_say(pa, "TEN MINUTE", xf, Vector3(0, 0.075, 0.0076), 0.085, Color(0.03, 0.27, 0.29, 1.0), 0.6, 0.0, true)
	_say(pa, "BREAK", xf, Vector3(0, -0.07, 0.0076), 0.13, Color(0.42, 0.25, 0.09, 1.0), 0.6, 0.0, true)
	var nail := Vector3(0.012, 0.632, 0.0)
	var br := FK.s(k, "mr_brass")
	FK.into(br, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), nail), func(s: SurfaceTool) -> void: FK.turn(s, [[0.004, 0.0, R.BRASS], [0.004, 0.016], [0.013, 0.016, R.BRASS, true], [0.012, 0.022], [0.0, 0.026]], 12))
	var ro := FK.s(k, "x_rope")
	var cord := Color(0.62, 0.5, 0.3, 0.04)
	for sg: float in [-1.0, 1.0]:
		var hole := xf * Vector3(sg * 0.34, 0.155, 0.0065)
		FK.sweep(ro, [hole + Vector3(0, -0.004, -0.002), hole + Vector3(0, 0.004, 0.003), hole.lerp(nail + Vector3(0, 0.005, 0.01), 0.5) + Vector3(0, -0.004, 0.0), nail + Vector3(sg * 0.004, 0.004, 0.01), nail + Vector3(-sg * 0.002, 0.0065, 0.01)], [0.0028, 0.0028, 0.0028, 0.0028, 0.0028], cord, 6)
		_halo(br, Transform3D(Basis(), hole), 0.009, 0.0025, R.BRASS, 12, 6)


# A strip of paper with four tacks in it: written out for somebody, for good reason.
static func _reminder(k: Dictionary, s: Vector3) -> void:
	var pa := FK.s(k, "mr_plaster")
	var h := s.x * 0.5
	var at := func(x: float, y: float) -> Vector3:   # (its foot has curled away from the wall)
		var c := maxf(0.0, 0.12 - y) / 0.12 * maxf(0.0, absf(x) / h - 0.55) / 0.45
		return Vector3(x, y + 0.006 * c, 0.003 + 0.016 * c * c)
	var xs := [-1.0, -0.86, -0.72, -0.55, 0.55, 0.72, 0.86, 1.0]
	var ys := [0.0, 0.04, 0.08, 0.12, s.y]
	for sg: float in [1.0, -1.0]:
		FK.sheet(pa, 4, 7, func(i: int, j: int) -> Array:
			var x: float = xs[j] * h
			return [at.call(x, ys[i]) + Vector3(0, 0, 0.0 if sg > 0.0 else -0.0012), IVORY if sg > 0.0 else _dim(IVORY, 0.8), Vector2(x, ys[i])], sg < 0.0, 0.5)
	var edge := []
	for j in 8:
		edge.append(Vector2(xs[j] * h, 0.0))
	for i in range(1, 5):
		edge.append(Vector2(h, ys[i]))
	for j in range(6, -1, -1):
		edge.append(Vector2(xs[j] * h, s.y))
	for i in range(3, -1, -1):
		edge.append(Vector2(-h, ys[i]))
	for i in edge.size() - 1:
		var a: Vector3 = at.call(edge[i].x, edge[i].y)
		var b: Vector3 = at.call(edge[i + 1].x, edge[i + 1].y)
		var o := Vector3(0, 0, -0.0012)
		FK.grp(pa, 0.5)
		FK.quad(pa, [a, IVORY, edge[i]], [b, IVORY, edge[i + 1]], [b + o, IVORY, edge[i + 1]], [a + o, IVORY, edge[i]], Vector3(b.y - a.y, a.x - b.x, 0))
	var teal := Color(0.03, 0.27, 0.29, 1.0)
	_say(pa, "REMINDER:", Transform3D(), Vector3(0, 0.43, 0.0045), 0.062, Color(0.42, 0.25, 0.09, 1.0), 0.9)
	_say(pa, "the song has ONE verse.", Transform3D(), Vector3(0, 0.292, 0.0045), 0.105, INK, 1.32, 0.0, true)
	_say(pa, "It is the same verse.", Transform3D(), Vector3(0, 0.148, 0.0045), 0.072, INK, 1.1, 0.0, true)
	# ONE, underlined twice, by hand
	for e: Array in [[0.225, 0.0], [0.213, 0.012]]:
		var line := _pen([[0.082 + e[1], e[0], 0.002], [0.15, float(e[0]) + 0.003, 0.0055], [0.235, float(e[0]) + 0.001, 0.005], [0.3 - e[1], float(e[0]) + 0.004, 0.001]], 3)
		_paint(pa, line, 0.0046, teal)
	for e: Vector2 in [Vector2(0.05 - h, s.y - 0.035), Vector2(h - 0.05, s.y - 0.035), Vector2(-0.33, 0.05), Vector2(0.33, 0.05)]:
		FK.into(FK.s(k, "mr_brass"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e.x, e.y, 0.003)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.014, 0.0, R.BRASS], [0.012, 0.005], [0.0, 0.008]], 12))


# A flat shape (counterclockwise), looking along +z: col a color, or a function of the place.
static func _paint(st: SurfaceTool, pts: PackedVector2Array, z: float, col, ground := false) -> void:
	var tris := Geometry2D.triangulate_polygon(pts)
	if tris.is_empty():
		push_warning("choir_things: a shape that crosses itself, %d corners at %s" % [pts.size(), pts[0]])
	FK.grp(st, 0.4)
	z += 0.0 if ground else _hair(pts[0])
	for t in range(0, tris.size(), 3):
		var q := []
		for i in 3:
			var p := pts[tris[t + i]]
			q.append([Vector3(p.x, p.y, z), col.call(p) if col is Callable else col, p])
		FK.tri(st, q[0], q[1], q[2], Vector3.BACK)


# ---------------------------------------------------------------- painted scenery

# Canvas on battens: a flat cut to its outline and painted in front, bare linen behind, held up by a brace with an iron weight on its foot.
const FRONT := 0.12       # where a flat's face stands
const CANVAS := 0.022     # and how thick it is, with its edge

const LOBES := [[-0.1, 1.12, 0.56], [0.52, 0.98, 0.46], [-0.66, 0.86, 0.46], [1.02, 0.62, 0.4], [-1.12, 0.52, 0.38], [0.2, 0.66, 0.5], [-0.42, 0.52, 0.44], [0.78, 0.36, 0.38], [-0.88, 0.27, 0.34],
		[1.27, 0.17, 0.25], [-1.33, 0.13, 0.21], [0.3, 0.2, 0.33], [-0.24, 0.12, 0.28]]     # a cloud's puffs, those at the back first: [x, y, radius]
const PUFFS := [[-0.5, 0.29, 0.28], [0.04, 0.37, 0.33], [0.54, 0.27, 0.28], [0.25, 0.13, 0.24], [-0.2, 0.1, 0.23], [0.81, 0.09, 0.17], [-0.79, 0.1, 0.19]]


static func scene(k: Dictionary, look: int) -> void:
	match look:
		0: _cloud(k)
		1: _sea(k)
		2: _moon(k)
		3: _sun(k)
		4: _temple(k)
		_: _trees(k)


# A smooth line through points; a third number 1 makes a corner of one.
static func _smooth(pts: Array, n := 4, closed := true) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := pts.size()
	var p := func(i: int) -> Vector2: return Vector2(pts[i][0], pts[i][1])
	var sharp := func(i: int) -> bool: return pts[i].size() > 2 and pts[i][2] == 1
	for i in (m if closed else m - 1):
		var j := (i + 1) % m
		var a: Vector2 = p.call(i)
		var b: Vector2 = p.call(j)
		var before: Vector2 = a if sharp.call(i) or (not closed and i == 0) else p.call((i + m - 1) % m)
		var after: Vector2 = b if sharp.call(j) or (not closed and j == m - 1) else p.call((j + 1) % m)
		for e in n:
			out.append(a.cubic_interpolate(b, before, after, float(e) / n))
	if not closed:
		out.append(p.call(m - 1))
	return out


# Shapes made one outline, counterclockwise.
static func _outline(polys: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var most := -1.0
	for p: PackedVector2Array in _one(polys):
		var a := 0.0
		for i in p.size():
			a += p[i].cross(p[(i + 1) % p.size()])
		if absf(a) > most:
			most = absf(a)
			best = p
			if a < 0.0:
				best.reverse()
	return best


# The flat itself: its painted ground in front at z, linen round its edges and behind.
static func _canvas(k: Dictionary, pts: PackedVector2Array, z: float, col) -> void:
	var st := FK.s(k, "ch_canvas")
	_paint(st, pts, z, col, true)
	var tris := Geometry2D.triangulate_polygon(pts)
	var linen := Color(0.66, 0.58, 0.44, 0.0)
	FK.grp(st, 0.4)
	for t in range(0, tris.size(), 3):
		var q := []
		for i in 3:
			var p := pts[tris[t + i]]
			q.append([Vector3(p.x, p.y, z - CANVAS), linen, p])
		FK.tri(st, q[0], q[1], q[2], Vector3.FORWARD)
	var n := pts.size()
	var along := 0.0
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		if i == 0 or (a - pts[(i + n - 1) % n]).normalized().dot((b - a).normalized()) < 0.8:
			FK.grp(st, 0.4)
		var next := along + a.distance_to(b)
		FK.quad(st, [Vector3(a.x, a.y, z), linen, Vector2(along, 0)], [Vector3(b.x, b.y, z), linen, Vector2(next, 0)], [Vector3(b.x, b.y, z - CANVAS), linen, Vector2(next, CANVAS)], [Vector3(a.x, a.y, z - CANVAS), linen, Vector2(along, CANVAS)], Vector3(b.y - a.y, a.x - b.x, 0))
		along = next


# Strokes of one coat still lie a hair apart, none in the plane of another it crosses.
static func _hair(p: Vector2) -> float:
	return 0.0006 * fposmod(p.x * 17.31 + p.y * 41.7, 1.0)


# One stroke of a brush through pts ([x, y]), `wide` at its fullest, thin where it starts and ends.
static func _brush(st: SurfaceTool, pts: Array, wide: float, z: float, col: Color, n := 4) -> void:
	var line := _smooth(pts, n, false)
	var m := line.size()
	z += _hair(line[0])
	FK.grp(st, 0.4)
	var was := []
	for i in m:
		var d := (line[mini(i + 1, m - 1)] - line[maxi(i - 1, 0)]).normalized()
		var t := float(i) / (m - 1)
		var w := wide * 0.5 * maxf(pow(sin(PI * clampf(0.015 + 0.965 * t, 0.0, 1.0)), 0.55), 0.08)
		var side := Vector2(-d.y, d.x) * w
		var row := []
		for e: Vector2 in [line[i] + side, line[i] - side]:
			row.append([Vector3(e.x, e.y, z), col, e])
		if i > 0:
			FK.quad(st, was[0], was[1], row[1], row[0], Vector3.BACK)
		was = row


# An arc of a circle as points for _brush, in degrees.
static func _round(c: Vector2, r: float, from: float, to: float, n := 6) -> Array:
	var out := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / n))
		out.append([c.x + cos(a) * r, c.y + sin(a) * r])
	return out


# Battens behind a flat: [[from, to, layer?], ...] in the plane of it, and braces [[x, how high], ...], each to a foot 0.42 behind with a weight on it.
static func _rig(k: Dictionary, z: float, battens: Array, braces: Array) -> void:
	var wd := FK.s(k, "x_stave")
	var ir := FK.s(k, "mr_iron")
	var back := z - CANVAS - 0.0015
	for b: Array in battens:
		var p: Vector2 = b[0]
		var q: Vector2 = b[1]
		var lay: float = b[2] if b.size() > 2 else 0.0
		var d := (q - p).normalized()
		F.board(wd, Vector3((p.x + q.x) * 0.5, (p.y + q.y) * 0.5, back - 0.011 - 0.0225 * lay), Vector3(p.distance_to(q), 0.068, 0.022), _dim(PINE, 0.92 + 0.14 * fposmod(p.x * 3.7 + p.y * 2.1, 1.0)), 0, 0.003, 0.0, Basis(Vector3(d.x, d.y, 0), Vector3(-d.y, d.x, 0), Vector3.BACK))
	for b: Array in braces:
		var x: float = b[0]
		var top := Vector3(x, b[1], back - 0.03)
		var foot := Vector3(x, 0.035, back - 0.4)
		var d := (foot - top).normalized()
		F.board(wd, (top + foot) * 0.5, Vector3(top.distance_to(foot), 0.022, 0.05), PINE, 0, 0.003, 0.0, Basis(d, Vector3.RIGHT.cross(d), Vector3.RIGHT))
		F.board(wd, Vector3(x, 0.0125, back - 0.215), Vector3(0.075, 0.025, 0.42), _dim(PINE, 0.9), 2, 0.003, 0.0)
		R._bar(ir, top + Vector3(0, -0.01, 0.018), Vector3.FORWARD, Vector3.RIGHT, Vector3(0.05, 0.1, 0.012), R.IRON, true)
		# the weight: a block of iron with a handle
		var c := Vector3(x + 0.07, 0.025, back - 0.33)
		F.board(ir, c + Vector3(0, 0.05, 0), Vector3(0.2, 0.1, 0.13), R.IRON, 0, 0.012, 0.0)
		FK.sweep(ir, [c + Vector3(-0.055, 0.095, 0), c + Vector3(-0.05, 0.135, 0), c + Vector3(-0.02, 0.15, 0), c + Vector3(0.02, 0.15, 0), c + Vector3(0.05, 0.135, 0), c + Vector3(0.055, 0.095, 0)], [0.008, 0.008, 0.008, 0.008, 0.008, 0.008], R.IRON, 6, 0.0, Vector3.BACK, false)


# A puff's outline: a circle drawn by hand, its foot flat on `floor`; billows: small swellings round its edge.
static func _puff(e: Array, i: int, floor_: float, by := 1.0, n := 30, billows := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in n:
		var a := TAU * j / n
		var r: float = float(e[2]) * by * (1.0 + 0.035 * sin(3.0 * a + i * 1.7) + 0.022 * sin(5.0 * a + i * 2.9) + billows * (absf(sin(3.5 * a + i * 0.9)) - 0.7))
		out.append(Vector2(float(e[0]) + cos(a) * r, maxf(float(e[1]) + sin(a) * r, floor_)))
	return out


# A bank of cloud: every puff light on its shoulder, dusk under it, a curl of the brush in it.
static func _bank(k: Dictionary, lobes: Array, z: float, floor_: float) -> PackedVector2Array:
	var st := FK.s(k, "ch_canvas")
	var line := _outline(range(lobes.size()).map(func(i: int) -> PackedVector2Array: return _puff(lobes[i], i, floor_, 1.0, 42, 0.085)))
	_canvas(k, line, z, Color(0.62, 0.66, 0.64, 1.0))
	var light := Color(1.0, 0.94, 0.80, 1.0)
	var shade := Color(0.42, 0.56, 0.58, 1.0)
	for i in lobes.size():
		var e: Array = lobes[i]
		var c := Vector2(e[0], e[1])
		var r: float = e[2]
		var zz := z + LV * (1 + i)
		var warm := Color(1.0, 0.80, 0.60, 1.0) if i % 3 == 1 else (Color(0.97, 0.86, 0.72, 1.0) if i % 3 == 2 else light)
		var tone := func(p: Vector2) -> Color:
			var t := clampf(((p - c) / r).dot(Vector2(-0.42, 0.9)) * 0.5 + 0.5, 0.0, 1.0)
			return shade.lerp(warm, smoothstep(0.12, 0.72, t)).lerp(light, smoothstep(0.72, 1.0, t))
		var rings := [_puff(e, i, floor_, 0.62, 42, 0.03), _puff(e, i, floor_, 1.0, 42, 0.085)]
		FK.grp(st, 0.4)
		var v := func(p: Vector2) -> Array: return [Vector3(p.x, p.y, zz), tone.call(p), p]
		var mid := Vector2(c.x, maxf(c.y, floor_))
		for j in 42:
			var j1 := (j + 1) % 42
			FK.tri(st, v.call(mid), v.call(rings[0][j]), v.call(rings[0][j1]), Vector3.BACK)
			FK.quad(st, v.call(rings[0][j]), v.call(rings[1][j]), v.call(rings[1][j1]), v.call(rings[0][j1]), Vector3.BACK)
		var up := zz + LV * 0.5
		var bright := Color(1.0, 0.98, 0.91, 1.0)
		var warmer := Color(0.98, 0.80, 0.62, 1.0)
		var dusk := Color(0.40, 0.54, 0.57, 1.0)
		var low := maxf(rad_to_deg(asin(clampf((floor_ + 0.03 - c.y) / (r * 0.86), -1.0, 1.0))), -58.0)   # (strokes stop short of the floor)
		_brush(st, _round(c, r * 0.87, 58, 168), r * 0.1, up, bright, 3)
		_brush(st, _round(c + Vector2(0.02, -0.03) * r, r * 0.68, 74, 160, 5), r * 0.07, up, bright.lerp(warmer, 0.55), 3)
		_brush(st, _round(c + Vector2(0.05, -0.05) * r, r * 0.5, 92, 150, 4), r * 0.05, up, warmer, 3)
		_brush(st, _round(c, r * 0.86, low, 34), r * 0.085, up, dusk, 3)
		_brush(st, _round(c + Vector2(-0.03, 0.02) * r, r * 0.68, maxf(low, -44.0), 14, 5), r * 0.06, up, dusk.lerp(shade, 0.5).lightened(0.12), 3)
	return line


static func _cloud(k: Dictionary) -> void:
	_bank(k, LOBES, FRONT, 0.0)
	_rig(k, FRONT, [[Vector2(-1.38, 0.12), Vector2(1.38, 0.12)], [Vector2(-1.1, 0.72), Vector2(1.1, 0.72)], [Vector2(-0.62, 0.16), Vector2(-0.62, 0.68)], [Vector2(0.62, 0.16), Vector2(0.62, 0.68)], [Vector2(-0.45, 0.76), Vector2(-0.45, 1.24)],
			[Vector2(0.45, 0.76), Vector2(0.45, 1.24)], [Vector2(-0.5, 1.28), Vector2(0.5, 1.28)], [Vector2(-0.58, 0.18), Vector2(0.56, 0.66)]], [[-0.7, 0.84], [0.7, 0.84]])


# A wave's edge, one of five, each 1.2 m long: it rises, curls over and falls into the next.
const WAVE := [[0.0, 0.58], [0.25, 0.6], [0.5, 0.72], [0.72, 0.92], [0.9, 1.06], [1.04, 1.11], [1.16, 1.06], [1.225, 0.93, 1], [1.13, 0.965], [1.04, 0.93], [1.0, 0.83], [1.03, 0.71], [1.11, 0.62]]


static func _sea_line() -> PackedVector2Array:
	var pts := [[-3.0, 0.0, 1], [-3.0, 0.58, 1]]
	for i in 5:
		for e: Array in WAVE:
			if i == 0 and e[0] == 0.0:
				continue
			var p := [-3.0 + 1.2 * i + float(e[0]), float(e[1]) - 0.03 * (i % 2)]
			if e.size() > 2:
				p.append(1)
			pts.append(p)
	pts.append_array([[3.0, 0.58, 1], [3.0, 0.0, 1]])
	var out := _smooth(pts, 4)
	out.reverse()
	return out


static func _sea(k: Dictionary) -> void:
	var st := FK.s(k, "ch_canvas")
	var z := FRONT
	var deep := Color(0.02, 0.22, 0.27, 1.0)
	var pale := Color(0.16, 0.56, 0.54, 1.0)
	_canvas(k, _sea_line(), z, func(p: Vector2) -> Color: return deep.lerp(pale, clampf(p.y / 1.05, 0.0, 1.0)))
	var cream := Color(0.98, 0.94, 0.82, 1.0)
	var gold := Color(0.92, 0.70, 0.38, 1.0)
	for i in 5:
		var o := Vector2(-3.0 + 1.2 * i, -0.03 * (i % 2))
		var by := func(pts: Array) -> Array: return pts.map(func(p: Array) -> Array: return [p[0] + o.x, p[1] + o.y])
		var from := func(x: float) -> float: return 0.02 if i == 0 else x
		# the back of the wave: strokes that follow it up into its curl
		_brush(st, by.call([[from.call(-0.16), 0.475], [0.28, 0.49], [0.52, 0.60], [0.73, 0.79], [0.87, 0.91], [0.945, 0.92], [0.955, 0.82]]), 0.085, z + LV, Color(0.30, 0.70, 0.66, 1.0))
		_brush(st, by.call([[from.call(-0.04), 0.53], [0.27, 0.545], [0.51, 0.66], [0.72, 0.85], [0.88, 0.98]]), 0.03, z + LV * 2, cream)
		_brush(st, by.call([[from.call(-0.3), 0.405], [0.30, 0.415], [0.56, 0.52], [0.76, 0.69], [0.87, 0.79], [0.90, 0.70]]), 0.06, z + LV * 2, Color(0.03, 0.31, 0.36, 1.0))
		_brush(st, by.call([[from.call(-0.1), 0.345], [0.32, 0.35], [0.60, 0.44], [0.79, 0.585], [0.875, 0.60], [0.89, 0.52]]), 0.055, z + LV, Color(0.22, 0.62, 0.60, 1.0))
		_brush(st, by.call([[0.08, 0.30], [0.36, 0.30], [0.64, 0.375], [0.83, 0.475], [0.93, 0.44]]), 0.022, z + LV * 2, gold)
		_brush(st, by.call([[1.0, 0.60], [0.94, 0.72], [0.955, 0.86], [1.03, 0.965]]), 0.05, z + LV * 3, Color(0.02, 0.20, 0.25, 1.0))
		# foam on its lip, in scallops, and a few drops of it
		var foam: Array = by.call([[0.78, 0.955], [0.9, 1.045], [1.04, 1.095], [1.155, 1.05], [1.215, 0.94, 1], [1.15, 0.99, 1], [1.11, 0.965], [1.07, 1.0, 1], [1.02, 0.96], [0.98, 1.0, 1], [0.93, 0.955], [0.895, 0.985, 1], [0.84, 0.93]])
		for j in foam.size():
			if j in [4, 5, 7, 9, 11]:
				foam[j].append(1)
		var line := _smooth(foam, 3)
		line.reverse()
		_paint(st, line, z + LV * 4, func(p: Vector2) -> Color: return Color(0.80, 0.90, 0.86, 1.0).lerp(Color(1.0, 0.97, 0.88, 1.0), clampf((p.y - o.y - 0.93) / 0.12, 0.0, 1.0)))
		for e: Array in [[0.68, 0.80, 0.016], [0.61, 0.70, 0.011], [0.80, 0.86, 0.013], [0.52, 0.585, 0.013], [0.90, 0.875, 0.012]]:
			_paint(st, _dot(o.x + e[0], o.y + e[1], e[2], 8), z + LV * 4, cream)
		# the water under it
		for e: Array in [[0.05, 0.225, 0.95, 0.05, 0], [0.42, 0.155, 1.0, 0.045, 1], [0.0, 0.085, 0.9, 0.045, 2], [0.62, 0.045, 1.1, 0.03, 0]]:
			var x0: float = e[0]
			var x1: float = minf(e[2], 1.18)
			_brush(st, by.call([[x0, e[1]], [lerpf(x0, x1, 0.25), float(e[1]) + 0.024], [lerpf(x0, x1, 0.5), e[1]], [lerpf(x0, x1, 0.75), float(e[1]) + 0.024], [x1, e[1]]]), e[3], z + LV, [Color(0.05, 0.36, 0.40, 1.0), Color(0.12, 0.48, 0.48, 1.0), Color(0.04, 0.31, 0.35, 1.0)][e[4]], 3)
	_rig(k, z, [[Vector2(-2.9, 0.09), Vector2(2.9, 0.09)], [Vector2(-2.9, 0.48), Vector2(2.9, 0.48)]] + [-2.86, -1.45, 0.0, 1.45, 2.86].map(func(x: float) -> Array: return [Vector2(x, 0.13), Vector2(x, 0.44)])
			+ [[Vector2(-1.4, 0.15), Vector2(-0.05, 0.42)], [Vector2(1.4, 0.15), Vector2(0.05, 0.42)]], [[-2.2, 0.56], [0.0, 0.56], [2.2, 0.56]])


# The moon asleep: a crescent whose hollow is a face.
static func _moon_line() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 55:
		var a := deg_to_rad(lerpf(59.0, 301.0, i / 54.0))
		out.append(Vector2(-0.12 + cos(a) * 1.05, 1.36 + sin(a) * 1.05))
	out.append_array(_smooth([[0.42, 0.46, 1], [0.25, 0.60], [0.13, 0.73], [0.13, 0.83], [0.21, 0.90], [0.20, 0.985], [0.115, 1.025], [0.18, 1.075], [0.165, 1.12], [0.10, 1.14, 1], [0.185, 1.165], [0.175, 1.225], [0.115, 1.27], [0.24, 1.27], [0.315, 1.335], [0.26, 1.42], [0.14, 1.54], [0.095, 1.66], [0.125, 1.80], [0.2, 1.97], [0.3, 2.12], [0.42, 2.26, 1]], 3, false).slice(1, -1))
	return out


static func _moon(k: Dictionary) -> void:
	var st := FK.s(k, "ch_canvas")
	var z := FRONT - 0.03
	var c := Vector2(-0.12, 1.36)
	_canvas(k, _moon_line(), z, func(p: Vector2) -> Color: return Color(0.86, 0.62, 0.30, 1.0).lerp(Color(1.0, 0.92, 0.70, 1.0), clampf((p.x + 1.05) / 1.1 + (p.y - 1.36) * 0.12, 0.0, 1.0)))
	# long strokes round its back, three tones
	for e: Array in [[1.0, 78, 285, 0.05, Color(0.72, 0.47, 0.20, 1.0)], [0.925, 92, 268, 0.04, Color(0.98, 0.84, 0.54, 1.0)], [0.85, 104, 258, 0.045, Color(0.83, 0.59, 0.29, 1.0)], [0.78, 118, 200, 0.03, Color(1.0, 0.90, 0.64, 1.0)], [0.76, 206, 250, 0.03, Color(1.0, 0.90, 0.64, 1.0)]]:
		_brush(st, _round(c, e[0], e[1], e[2], 9), e[3], z + LV, e[4], 3)
	for e: Array in [[-0.72, 1.72, 0.075], [-0.84, 1.2, 0.055], [-0.6, 0.86, 0.085], [-0.42, 2.02, 0.05]]:   # its craters
		_paint(st, _dot(e[0], e[1], e[2], 14), z + LV * 2, Color(0.80, 0.56, 0.27, 1.0))
		_brush(st, _round(Vector2(e[0], e[1]), float(e[2]) * 0.95, 150, 340, 5), 0.022, z + LV * 3, Color(0.62, 0.40, 0.18, 1.0), 3)
		_brush(st, _round(Vector2(e[0], e[1]), float(e[2]) * 1.02, -10, 130, 5), 0.016, z + LV * 3, Color(1.0, 0.93, 0.72, 1.0), 3)
	var line := Color(0.34, 0.20, 0.12, 1.0)
	# the face: a brow, a lid with its lashes, a cheek, the corner of a smile
	_paint(st, _dot(-0.2, 1.13, 0.125, 18), z + LV * 2, Color(0.97, 0.70, 0.48, 1.0))
	_brush(st, _round(Vector2(-0.2, 1.13), 0.07, 40, 330, 6), 0.02, z + LV * 3, Color(0.90, 0.55, 0.36, 1.0), 3)
	_brush(st, [[-0.27, 1.71], [-0.14, 1.765], [-0.01, 1.71]], 0.04, z + LV * 3, Color(0.70, 0.45, 0.20, 1.0))
	_brush(st, [[-0.29, 1.50], [-0.20, 1.435], [-0.08, 1.425], [0.02, 1.48]], 0.034, z + LV * 3, line)
	for e: Array in [[-0.27, 1.475, -0.325, 1.41], [-0.215, 1.44, -0.25, 1.365], [-0.145, 1.425, -0.155, 1.345], [-0.075, 1.425, -0.06, 1.35], [-0.01, 1.45, 0.025, 1.385]]:
		_brush(st, [[e[0], e[1]], [(e[0] + e[2]) * 0.5 - 0.008, (e[1] + e[3]) * 0.5], [e[2], e[3]]], 0.017, z + LV * 4, line, 2)
	_brush(st, [[-0.28, 1.565], [-0.17, 1.60], [-0.03, 1.565]], 0.018, z + LV * 3, Color(0.78, 0.54, 0.27, 1.0))
	_brush(st, [[0.12, 1.14], [0.03, 1.118], [-0.045, 1.14], [-0.08, 1.19]], 0.024, z + LV * 4, line)
	_brush(st, [[0.15, 1.255], [0.1, 1.29], [0.115, 1.335]], 0.02, z + LV * 3, Color(0.70, 0.45, 0.20, 1.0))
	_brush(st, [[0.235, 1.38], [0.13, 1.51], [0.06, 1.66], [0.095, 1.83], [0.2, 2.03]], 0.032, z + LV * 3, Color(1.0, 0.97, 0.82, 1.0))
	_brush(st, [[0.13, 0.96], [0.07, 0.90], [0.075, 0.82]], 0.022, z + LV * 3, Color(0.78, 0.54, 0.27, 1.0))
	_brush(st, [[0.12, 0.64], [0.0, 0.71], [-0.16, 0.735], [-0.38, 0.69]], 0.035, z + LV * 3, Color(0.98, 0.86, 0.60, 1.0))
	# a star let down from its tip on a thread
	var sx := 0.44
	FK.sweep(FK.s(k, "x_rope"), [Vector3(sx - 0.03, 2.235, z - 0.008), Vector3(sx, 2.19, z - 0.008), Vector3(sx, 1.86, z - 0.008)], [0.004, 0.004, 0.004], Color(0.62, 0.52, 0.34, 0.05), 5)
	var star := PackedVector2Array()
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0 + 0.12
		star.append(Vector2(sx, 1.73) + Vector2(cos(a), sin(a)) * (0.145 if i % 2 == 0 else 0.062))
	_plate(FK.s(k, "ch_canvas"), Transform3D(), star, z - 0.018, z + 0.004, Color(0.95, 0.74, 0.34, 1.0))
	for i in 5:   # (one side of every point in shadow)
		_paint(st, PackedVector2Array([Vector2(sx, 1.73), star[(i * 2 + 9) % 10], star[i * 2]]), z + 0.004 + LV, Color(0.76, 0.50, 0.20, 1.0))
	# the cloud it rests on, and its stand
	_bank(k, PUFFS, z + 0.13, 0.0)
	var wd := FK.s(k, "x_stave")
	for x: float in [-0.45, 0.02]:
		F.board(wd, Vector3(x, 0.36, z + 0.0525), Vector3(0.07, 0.07, 0.105), PINE, 2, 0.003, 0.0)
	for x: float in [-0.45, 0.02]:
		F.board(wd, Vector3(x, 0.115, z + 0.042), Vector3(0.07, 0.23, 0.13), PINE, 1, 0.003, 0.0)
	_rig(k, z, [[Vector2(-0.45, 0.002), Vector2(-0.45, 2.08)], [Vector2(-0.95, 1.36), Vector2(-0.02, 1.36), 1], [Vector2(0.02, 0.002), Vector2(0.02, 0.8)], [Vector2(-0.8, 0.72), Vector2(0.08, 0.72), 1], [Vector2(-0.8, 1.98), Vector2(0.02, 1.98), 1]], [[-0.45, 1.5]])


const DAWN := Vector2(0.0, 0.24)


static func _sun_line() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-0.84, 0.0), Vector2(0.84, 0.0)])
	var ray := func(a: float, r: float) -> Vector2: return DAWN + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * r
	for i in 13:
		var a := 15.0 * i
		if i % 2 == 0:   # a straight one
			out.append_array([ray.call(a - 5.0, 0.86), ray.call(a, 1.44), ray.call(a + 5.0, 0.86)])
			continue
		for e: Array in [[-6.0, 0.86], [-3.2, 0.95], [-5.4, 1.05], [-1.6, 1.15], [1.2, 1.29], [0.6, 1.15], [1.6, 1.05], [5.6, 0.95], [6.0, 0.86]]:   # ...and one like a flame
			out.append(ray.call(a + float(e[0]), e[1]))
	return out


# The sun looks over the hills to see if they have got it right yet.
static func _sun(k: Dictionary) -> void:
	var st := FK.s(k, "ch_canvas")
	var z := FRONT - 0.02
	_canvas(k, _sun_line(), z, func(p: Vector2) -> Color: return Color(0.98, 0.76, 0.36, 1.0).lerp(Color(0.92, 0.55, 0.26, 1.0), clampf((p.distance_to(DAWN) - 0.86) / 0.58, 0.0, 1.0)))
	var ray := func(a: float, r: float) -> Vector2: return DAWN + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * r
	for i in 13:
		var a := 15.0 * i
		if i % 2 == 0:
			_paint(st, PackedVector2Array([ray.call(a, 0.84), ray.call(a, 1.44), ray.call(a + 5.0, 0.86)]), z + LV, Color(0.80, 0.45, 0.20, 1.0))
			_brush(st, [_xy(ray.call(a - 2.3, 0.9)), _xy(ray.call(a - 1.2, 1.12)), _xy(ray.call(a - 0.4, 1.32))], 0.024, z + LV, Color(1.0, 0.93, 0.66, 1.0), 3)
		else:
			_brush(st, [_xy(ray.call(a, 0.88)), _xy(ray.call(a + 1.2, 0.96)), _xy(ray.call(a - 1.8, 1.06)), _xy(ray.call(a, 1.17)), _xy(ray.call(a + 0.9, 1.25))], 0.03, z + LV, Color(1.0, 0.90, 0.58, 1.0), 3)
	# the disc, brighter toward its middle; a rim in two strokes
	FK.grp(st, 0.4)
	var n := 36
	var tone := [Color(1.0, 0.92, 0.66, 1.0), Color(1.0, 0.85, 0.50, 1.0), Color(0.95, 0.70, 0.32, 1.0), Color(0.86, 0.54, 0.22, 1.0)]
	var rad := [0.0, 0.34, 0.66, 0.82]
	for s in 3:
		for j in n:
			var q := []
			for e: Array in [[j, s], [j + 1, s], [j + 1, s + 1], [j, s + 1]]:
				var p: Vector2 = ray.call(-14.0 + 208.0 * float(e[0]) / n, rad[e[1]])
				q.append([Vector3(p.x, p.y, z + LV * 2), tone[e[1]], p])
			if s == 0:
				FK.tri(st, q[0], q[2], q[3], Vector3.BACK)
			else:
				FK.quad(st, q[0], q[1], q[2], q[3], Vector3.BACK)
	_brush(st, _round(DAWN, 0.79, -8, 188, 14), 0.035, z + LV * 3, Color(0.70, 0.38, 0.16, 1.0), 3)
	_brush(st, _round(DAWN, 0.735, 20, 165, 12), 0.022, z + LV * 3, Color(1.0, 0.95, 0.74, 1.0), 3)
	var line := Color(0.36, 0.19, 0.10, 1.0)
	for sg: float in [-1.0, 1.0]:
		var e := Vector2(sg * 0.27, 0.53)
		_paint(st, _smooth([[e.x - 0.135, e.y - 0.01, 1], [e.x - 0.07, e.y - 0.062], [e.x, e.y - 0.075], [e.x + 0.07, e.y - 0.062], [e.x + 0.135, e.y - 0.01, 1], [e.x + 0.07, e.y + 0.05], [e.x, e.y + 0.07], [e.x - 0.07, e.y + 0.05]], 3), z + LV * 3, Color(1.0, 0.97, 0.88, 1.0))
		_paint(st, _dot(e.x - 0.03, e.y + 0.004, 0.056, 14), z + LV * 4, Color(0.05, 0.36, 0.38, 1.0))
		_paint(st, _dot(e.x - 0.03, e.y + 0.004, 0.027, 10), z + LV * 5, Color(0.05, 0.09, 0.10, 1.0))
		_paint(st, _dot(e.x - 0.048, e.y + 0.026, 0.012, 8), z + LV * 6, Color(1.0, 0.98, 0.92, 1.0))
		_paint(st, _smooth([[e.x - 0.15, e.y + 0.0, 1], [e.x - 0.075, e.y + 0.028], [e.x, e.y + 0.034], [e.x + 0.075, e.y + 0.028], [e.x + 0.15, e.y + 0.0, 1], [e.x + 0.08, e.y + 0.085], [e.x, e.y + 0.105], [e.x - 0.08, e.y + 0.085]], 3), z + LV * 7, Color(0.96, 0.74, 0.38, 1.0))   # a heavy lid
		_brush(st, [[e.x - 0.155, e.y - 0.002], [e.x - 0.075, e.y + 0.03], [e.x, e.y + 0.036], [e.x + 0.075, e.y + 0.03], [e.x + 0.155, e.y - 0.002]], 0.022, z + LV * 8, line)
		_brush(st, [[e.x - 0.12, e.y - 0.032], [e.x, e.y - 0.08], [e.x + 0.12, e.y - 0.032]], 0.014, z + LV * 4, line)
		_brush(st, [[e.x - sg * 0.15, e.y + 0.135], [e.x, e.y + (0.2 if sg > 0.0 else 0.17)], [e.x + sg * 0.17, e.y + 0.14]], 0.045, z + LV * 4, Color(0.66, 0.36, 0.15, 1.0))
		_paint(st, _dot(sg * 0.47, 0.40, 0.085, 14), z + LV * 3, Color(0.98, 0.66, 0.42, 1.0))
	_brush(st, [[-0.07, 0.62], [-0.045, 0.5], [-0.075, 0.40], [-0.02, 0.355], [0.05, 0.37]], 0.024, z + LV * 4, Color(0.62, 0.33, 0.14, 1.0))
	_brush(st, [[0.0, 0.60], [0.012, 0.5], [0.01, 0.42]], 0.026, z + LV * 4, Color(1.0, 0.96, 0.78, 1.0))
	# the hills in front, two rows on one flat
	var hz := z + 0.1
	_canvas(k, _hills(), hz, func(p: Vector2) -> Color: return Color(0.03, 0.22, 0.24, 1.0).lerp(Color(0.12, 0.46, 0.42, 1.0), clampf(p.y / 0.42, 0.0, 1.0)))
	var near := _smooth([[-1.5, 0.0, 1], [1.5, 0.0, 1], [1.5, 0.10, 1], [1.1, 0.17], [0.7, 0.12], [0.25, 0.15], [-0.2, 0.22], [-0.7, 0.16], [-1.15, 0.10], [-1.5, 0.15, 1]], 4)
	_paint(st, near, hz + LV, func(p: Vector2) -> Color: return Color(0.03, 0.17, 0.17, 1.0).lerp(Color(0.10, 0.36, 0.30, 1.0), clampf(p.y / 0.2, 0.0, 1.0)))
	for e: Array in [[[-1.42, 0.27], [-1.05, 0.345], [-0.7, 0.27]], [[-0.5, 0.255], [-0.1, 0.30], [0.28, 0.25]], [[0.5, 0.29], [0.88, 0.375], [1.3, 0.285]]]:
		_brush(st, e, 0.03, hz + LV * 2, Color(0.94, 0.74, 0.42, 1.0))
	for e: Array in [[[-1.3, 0.22], [-1.0, 0.27], [-0.75, 0.215]], [[0.62, 0.23], [0.9, 0.295], [1.2, 0.225]], [[-0.6, 0.13], [-0.2, 0.175], [0.15, 0.115]], [[0.8, 0.10], [1.1, 0.13], [1.42, 0.075]], [[-1.42, 0.09], [-1.15, 0.065], [-0.8, 0.10]]]:
		_brush(st, e, 0.022, hz + LV * 2, Color(0.24, 0.58, 0.50, 1.0))
	for i in 11:   # (small cypresses along the ridge)
		var x := -1.32 + 0.26 * i + 0.05 * sin(i * 2.3)
		var y := 0.115 + 0.03 * sin(i * 1.9)
		var t := 0.075 + 0.025 * sin(i * 3.1)
		_brush(st, [[x, y], [x + 0.004, y + t * 0.5], [x, y + t]], 0.028, hz + LV * 3, Color(0.02, 0.12, 0.12, 1.0), 3)
	var wd := FK.s(k, "x_stave")
	for x: float in [-0.7, 0.7]:
		F.board(wd, Vector3(x, 0.1, z + 0.038), Vector3(0.07, 0.1, 0.075), PINE, 2, 0.003, 0.0)
	for sg: float in [-1.0, 1.0]:   # (what the ends of the hills are nailed to)
		F.board(wd, Vector3(sg * 1.2, 0.045, z + 0.0655), Vector3(0.5, 0.068, 0.022), PINE, 0, 0.003, 0.0)
	_rig(k, z, [[Vector2(-0.8, 0.045), Vector2(0.8, 0.045)], [Vector2(-0.62, 0.62), Vector2(0.62, 0.62)], [Vector2(-0.55, 0.085), Vector2(-0.55, 0.58)], [Vector2(0.55, 0.085), Vector2(0.55, 0.58)], [Vector2(0.0, 0.66), Vector2(0.0, 1.33)]], [[-0.5, 0.74], [0.5, 0.74]])


static func _hills() -> PackedVector2Array:
	return _smooth([[-1.5, 0.0, 1], [1.5, 0.0, 1], [1.5, 0.27, 1], [1.25, 0.37], [0.9, 0.42], [0.55, 0.33], [0.2, 0.3], [-0.15, 0.345], [-0.5, 0.31], [-0.8, 0.33], [-1.1, 0.40], [-1.5, 0.29, 1]], 4)


static func _xy(p: Vector2) -> Array:
	return [p.x, p.y]


# The temple's arch: 1.4 m wide and 2.45 high inside, a round head on straight sides.
static func _arch(r: float, n := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := PI * i / n
		out.append(Vector2(cos(a) * r, 1.75 + sin(a) * r))
	return out


static func _temple_line() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(1.5, 0.0), Vector2(1.5, 0.16), Vector2(1.44, 0.2), Vector2(1.44, 2.5), Vector2(1.5, 2.54), Vector2(1.5, 2.8), Vector2(1.5, 2.86), Vector2(0.09, 3.2), Vector2(-0.09, 3.2), Vector2(-1.5, 2.86), Vector2(-1.5, 2.54),
			Vector2(-1.44, 2.5), Vector2(-1.44, 0.2), Vector2(-1.5, 0.16), Vector2(-1.5, 0.0), Vector2(-0.7, 0.0)])
	var a := _arch(0.7)
	a.reverse()
	out.append_array(a)
	out.append(Vector2(0.7, 0.0))
	return out


static func _temple(k: Dictionary) -> void:
	var st := FK.s(k, "ch_canvas")
	var z := FRONT
	var stone := Color(0.86, 0.79, 0.64, 1.0)
	var light := Color(0.99, 0.94, 0.80, 1.0)
	var shade := Color(0.58, 0.55, 0.48, 1.0)
	var line := Color(0.30, 0.27, 0.24, 1.0)
	var teal := Color(0.05, 0.33, 0.35, 1.0)
	var gold := Color(0.88, 0.63, 0.27, 1.0)
	_canvas(k, _temple_line(), z, func(p: Vector2) -> Color: return _dim(stone, 0.86).lerp(stone, clampf(p.y / 2.4, 0.0, 1.0)))
	var box := func(x0: float, x1: float, y0: float, y1: float, lay: float, col) -> void: _paint(st, _rect(x0, x1, y0, y1), z + LV * lay, col)
	# the arch: thirteen stones on a band of mortar, and a key with a star on it
	var band := _arch(0.905, 26)
	var inner := _arch(0.715, 26)
	inner.reverse()
	band.append_array(inner)
	_paint(st, band, z + LV * 4, stone.lerp(shade, 0.5))
	for i in 13:
		var a0 := PI * (i + 0.04) / 13.0
		var a1 := PI * (i + 0.96) / 13.0
		var am := (a0 + a1) * 0.5
		var on := func(a: float, r: float) -> Vector2: return Vector2(cos(a) * r, 1.75 + sin(a) * r)
		if i == 6:
			continue
		var tone := stone.lerp(light, 0.75) if i % 2 == 0 else stone.lerp(shade, 0.28)
		_paint(st, PackedVector2Array([on.call(a0, 0.72), on.call(a0, 0.9), on.call(am, 0.905), on.call(a1, 0.9), on.call(a1, 0.72), on.call(am, 0.724)]), z + LV * 5, tone)
		_brush(st, [_xy(on.call(a0, 0.725)), _xy(on.call(a0, 0.895))], 0.014, z + LV * 6, line, 2)
	_brush(st, _round(Vector2(0, 1.75), 0.918, 2, 178, 12), 0.03, z + LV * 5, shade, 3)
	_brush(st, _round(Vector2(0, 1.75), 0.945, 2, 178, 12), 0.022, z + LV * 6, light, 3)
	_paint(st, _p([-0.09, 2.462, 0.09, 2.462, 0.125, 2.72, -0.125, 2.72]), z + LV * 7, light)
	_brush(st, [[0.095, 2.47], [0.125, 2.715]], 0.02, z + LV * 8, shade, 2)
	R._star(st, Transform3D(Basis(), Vector3(0.0, 2.6, z + LV * 7)), 0.055, 0.0015, gold)
	# the jambs below it, in courses
	for sg: float in [-1.0, 1.0]:
		for i in 7:
			var y := 0.24 + 0.215 * i
			var w := 0.13 if i % 2 == 0 else 0.09
			box.call(minf(sg * 0.715, sg * (0.715 + w)), maxf(sg * 0.715, sg * (0.715 + w)), y + 0.008, y + 0.2, 1, stone.lerp(light, 0.5) if i % 2 == 0 else stone.lerp(shade, 0.2))
		# a column: its flutes from light to shade, a base, a capital with two scrolls
		var c := sg * 1.12
		var half := 0.19
		var tones := [0.35, 0.05, -0.85, -0.7, -0.3, 0.1, 0.45, 0.8]   # (over 0 toward the shade; the light comes from the left)
		for i in 8:
			var x0 := c - half + half * 2.0 * i / 8.0
			var t: float = tones[i]
			box.call(x0, x0 + half * 0.25, 0.32, 2.2, 1, stone.lerp(shade, t) if t > 0.0 else stone.lerp(light, -t))
			if i > 0:
				_brush(st, [[x0, 0.35], [x0 + 0.002, 1.2], [x0, 2.16]], 0.013, z + LV * 2, _dim(shade, 0.8), 3)
		_brush(st, [[c - half * 0.52, 0.4], [c - half * 0.5, 1.3], [c - half * 0.52, 2.12]], 0.022, z + LV * 3, Color(1.0, 0.98, 0.88, 1.0), 3)
		box.call(c - 0.27, c + 0.27, 0.02, 0.2, 2, stone.lerp(light, 0.35))
		box.call(c - 0.24, c + 0.24, 0.2, 0.27, 2, stone.lerp(shade, 0.25))
		box.call(c - 0.215, c + 0.215, 0.27, 0.33, 2, light)
		_brush(st, [[c - 0.24, 0.2], [c + 0.24, 0.2]], 0.016, z + LV * 3, line, 2)
		_brush(st, [[c - 0.225, 0.27], [c + 0.225, 0.27]], 0.012, z + LV * 3, line, 2)
		_brush(st, [[c - 0.25, 0.17], [c + 0.1, 0.17]], 0.018, z + LV * 3, light, 2)
		box.call(c - 0.2, c + 0.2, 2.18, 2.24, 2, light)
		box.call(c - 0.26, c + 0.26, 2.24, 2.40, 2, stone.lerp(light, 0.4))
		box.call(c - 0.28, c + 0.28, 2.40, 2.475, 2, stone.lerp(light, 0.8))
		_brush(st, [[c - 0.27, 2.4], [c + 0.27, 2.4]], 0.014, z + LV * 3, line, 2)
		for e: float in [-1.0, 1.0]:
			var o := Vector2(c + e * 0.19, 2.29)
			_paint(st, _dot(o.x, o.y, 0.078, 16), z + LV * 3, light if e < 0.0 else stone)
			_brush(st, _round(o, 0.066, 90, 90 + e * 300, 7) + _round(o, 0.034, 90 + e * 340, 90 + e * 560, 4), 0.018, z + LV * 4, _dim(gold, 0.8), 3)
		R._star(st, Transform3D(Basis(), Vector3(c, 2.325, z + LV * 3)), 0.05, 0.0015, gold)
		# ivy that has climbed one of them a little: paint, of course
		if sg < 0.0:
			for e: Array in [[[[-1.36, 0.02], [-1.30, 0.3], [-1.12, 0.55], [-0.98, 0.85], [-1.08, 1.15], [-1.22, 1.38], [-1.16, 1.62]], 0.02, 22], [[[-1.12, 0.55], [-1.24, 0.76], [-1.33, 1.0]], 0.012, 7]]:
				_brush(st, e[0], e[1], z + LV * 4, Color(0.16, 0.24, 0.12, 1.0))
				var stem := _smooth(e[0], 8, false)
				var many: int = e[2]
				for i in many:
					var at := (i + 0.6) / many * (stem.size() - 1)
					var j := int(at)
					var on := stem[j].lerp(stem[mini(j + 1, stem.size() - 1)], at - j)
					var way := (stem[mini(j + 1, stem.size() - 1)] - stem[maxi(j - 1, 0)]).angle()
					var a := way + (1.0 if i % 2 else -1.0) * (0.85 + 0.35 * sin(i * 2.3))
					if on.x + cos(a) * 0.12 < -1.41:   # (none grows past the flat's edge)
						a = PI - a
					_leaf(st, on, a, lerpf(0.13, 0.075, float(i) / many), z + LV * (5 + i % 3), Color(0.10, 0.32, 0.21, 1.0) if i % 3 else Color(0.34, 0.50, 0.27, 1.0), 0.75)
	# the beam: a band of teal with gold in it, teeth under the cornice, the gable
	box.call(-1.44, 1.44, 2.515, 2.545, 1, _dim(shade, 0.85))
	box.call(-1.47, 1.47, 2.70, 2.74, 1, _dim(shade, 0.85))
	for sg: float in [-1.0, 1.0]:
		box.call(minf(sg * 0.14, sg * 1.46), maxf(sg * 0.14, sg * 1.46), 2.555, 2.69, 1, teal)
		for i in 4:
			var x := sg * (0.6 + 0.245 * i)
			R._star(st, Transform3D(Basis(), Vector3(x, 2.622, z + LV)), 0.045, 0.0015, gold)
			if i < 3:
				_brush(st, [[x + sg * 0.065, 2.61], [x + sg * 0.125, 2.64], [x + sg * 0.185, 2.61]], 0.016, z + LV * 2, gold, 3)
	for i in 23:
		var x := -1.4 + 2.8 * i / 22.0
		if absf(x) < 0.13:
			continue
		box.call(x - 0.034, x + 0.034, 2.742, 2.79, 2, light)
	box.call(-1.485, 1.485, 2.79, 2.835, 2, stone.lerp(light, 0.7))
	_brush(st, [[-1.48, 2.79], [0.0, 2.788], [1.48, 2.79]], 0.012, z + LV * 3, line, 3)
	_paint(st, _p([-1.18, 2.865, 1.18, 2.865, 0.0, 3.145]), z + LV, _dim(teal, 1.15))
	_brush(st, [[-1.42, 2.862], [-0.06, 3.183]], 0.03, z + LV * 2, light, 2)
	_brush(st, [[0.06, 3.183], [1.42, 2.862]], 0.03, z + LV * 2, _dim(shade, 1.1), 2)
	_halo_flat(st, Transform3D(Basis(), Vector3(0, 2.985, z + LV * 2)), 0.06, 0.011, gold)
	for sg: float in [-1.0, 1.0]:
		for i in 6:
			var a := deg_to_rad(6.0 - 5.0 * i)
			_leaf(st, Vector2(sg * (0.085 + 0.01 * i), 2.965 - 0.014 * i), a if sg > 0.0 else PI - a, 0.5 - 0.07 * i, z + LV * (2 + i % 3), [gold, light][i % 2], 0.16)
	# age: a crack or two, and what rain does to a painted wall
	_brush(st, [[0.86, 1.62], [0.90, 1.5], [0.87, 1.42], [0.91, 1.28]], 0.009, z + LV * 3, line, 3)
	_brush(st, [[-1.30, 2.05], [-1.33, 1.9], [-1.29, 1.82]], 0.009, z + LV * 4, line, 3)
	_rig(k, z, [[Vector2(-1.38, 0.05), Vector2(-0.74, 0.05)], [Vector2(1.38, 0.05), Vector2(0.74, 0.05)], [Vector2(-1.38, 0.09), Vector2(-1.38, 2.5)], [Vector2(1.38, 0.09), Vector2(1.38, 2.5)], [Vector2(-0.76, 0.09), Vector2(-0.76, 1.7)], [Vector2(0.76, 0.09), Vector2(0.76, 1.7)],
			[Vector2(-1.34, 1.74), Vector2(-0.75, 1.74)], [Vector2(1.34, 1.74), Vector2(0.75, 1.74)], [Vector2(-1.45, 2.58), Vector2(1.45, 2.58)], [Vector2(0.0, 2.62), Vector2(0.0, 3.14)], [Vector2(-1.33, 0.12), Vector2(-0.81, 1.68)], [Vector2(1.33, 0.12), Vector2(0.81, 1.68)]],
			[[-1.07, 1.86], [1.07, 1.86]])


# A leaf in one stroke, its vein the lighter half: 2 triangles.
static func _leaf(st: SurfaceTool, at: Vector2, a: float, long: float, z: float, col: Color, broad := 0.55) -> void:
	var d := Vector2(cos(a), sin(a))
	var s := Vector2(-d.y, d.x) * long * broad * 0.5
	var v := func(p: Vector2, c: Color) -> Array: return [Vector3(p.x, p.y, z), c, p]
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, 0.4)
		var c := _dim(col, 1.18 if sg * s.x * -0.4 + sg * s.y > 0.0 else 0.82)
		FK.tri(st, v.call(at, c), v.call(at + d * long * 0.42 + s * sg, c), v.call(at + d * long, c), Vector3.BACK)


const CROWN := [[-0.78, 1.62, 0.52], [-0.38, 1.72, 0.46], [-1.06, 1.42, 0.38], [-0.62, 1.95, 0.4], [-0.22, 1.38, 0.32], [-0.7, 1.25, 0.36]]


static func _tree_parts() -> Array:
	var out := []
	for i in CROWN.size():
		out.append(_puff(CROWN[i], i + 3, 0.0, 1.0, 26))
	out.append(_smooth([[-0.80, 0.1, 1], [-0.42, 0.1, 1], [-0.52, 0.3], [-0.55, 0.62], [-0.53, 1.2, 1], [-0.73, 1.2, 1], [-0.70, 0.62], [-0.72, 0.3]], 3))
	out.append(_cypress())
	out.append(_smooth([[0.80, 0.1, 1], [0.98, 0.1, 1], [0.94, 0.3], [0.945, 0.5, 1], [0.835, 0.5, 1], [0.84, 0.3]], 3))
	var grass := [[-1.5, 0.0, 1], [1.5, 0.0, 1], [1.5, 0.15, 1]]
	for i in 24:   # tufts along its edge
		var x := 1.5 - 3.0 * (i + 0.5) / 24.0
		var y := 0.2 + 0.055 * sin(x * 2.3 + 0.6)
		grass.append([x + 0.045, y - 0.02])
		grass.append([x - 0.01 + 0.03 * sin(i * 2.7), y + 0.055 + 0.03 * sin(i * 1.9), 1])
	grass.append([-1.5, 0.15, 1])
	out.append(_smooth(grass, 2))
	return out


static func _cypress() -> PackedVector2Array:
	return _smooth([[0.89, 2.38, 1], [0.76, 2.0], [0.72, 1.78], [0.64, 1.5], [0.63, 1.2], [0.59, 0.95], [0.62, 0.62], [0.74, 0.42], [0.92, 0.38], [1.1, 0.45], [1.19, 0.66], [1.2, 0.98], [1.15, 1.22], [1.14, 1.5], [1.05, 1.8], [1.01, 2.02]], 3)


static func _trees(k: Dictionary) -> void:
	var st := FK.s(k, "ch_canvas")
	var z := FRONT
	var parts := _tree_parts()
	_canvas(k, _outline(parts), z, func(p: Vector2) -> Color: return Color(0.10, 0.27, 0.20, 1.0) if p.y > 0.32 else Color(0.14, 0.33, 0.22, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	# the trunks
	var bark := Color(0.40, 0.27, 0.17, 1.0)
	_paint(st, parts[CROWN.size()], z + LV, func(p: Vector2) -> Color: return _dim(bark, 1.25).lerp(_dim(bark, 0.6), clampf((p.x + 0.72) / 0.2, 0.0, 1.0)))
	_paint(st, parts[CROWN.size() + 2], z + LV, func(p: Vector2) -> Color: return _dim(bark, 1.1).lerp(_dim(bark, 0.55), clampf((p.x - 0.83) / 0.12, 0.0, 1.0)))
	for e: Array in [[-0.69, 0.2, 1.1, 0.02, 1.5], [-0.655, 0.28, 0.95, 0.014, 0.5], [-0.62, 0.16, 1.05, 0.018, 0.6], [-0.585, 0.3, 1.0, 0.014, 1.2], [-0.56, 0.22, 0.8, 0.012, 0.45], [0.86, 0.16, 0.44, 0.014, 1.4], [0.9, 0.18, 0.44, 0.012, 0.5]]:
		_brush(st, [[e[0], e[1]], [float(e[0]) + 0.01, lerpf(e[1], e[2], 0.5)], [e[0], e[2]]], e[3], z + LV * 2, _dim(bark, e[4]))
	# the round one: masses of leaves, light on the left shoulder of each, dabs over them (each dab a hair, 0.18 mm, off the ones it touches: in one
	# plane they flicker)
	for i in CROWN.size():
		var e: Array = CROWN[i]
		var c := Vector2(e[0], e[1])
		var r: float = e[2]
		var zz := z + LV * (3 + i)
		var tone := func(p: Vector2) -> Color: return Color(0.05, 0.19, 0.17, 1.0).lerp(Color(0.32, 0.50, 0.28, 1.0), clampf(((p - c) / r).dot(Vector2(-0.5, 0.86)) * 0.5 + 0.48, 0.0, 1.0))
		_paint(st, _puff(e, i + 3, 0.0, 1.0, 26), zz, tone, true)
		var m := int(5.6 * r / 0.36)
		for a in range(-m, m + 1):
			for b in range(-m, m + 1):
				var p := c + (Vector2(a + 0.5 * (b & 1), b * 0.9) + Vector2(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.18, 0.18))) * r / (m + 0.9)
				if p.distance_to(c) > r * 0.86 or rng.randf() < 0.2:
					continue
				var hit := false
				for j in range(i + 1, CROWN.size()):   # (a mass in front of it hides it)
					hit = hit or p.distance_to(Vector2(CROWN[j][0], CROWN[j][1])) < float(CROWN[j][2]) * 0.82
				if hit:
					continue
				var lit := clampf(((p - c) / r).dot(Vector2(-0.5, 0.86)) * 0.5 + 0.5 + rng.randf_range(-0.16, 0.16), 0.0, 1.0)
				_leaf(st, p, rng.randf_range(0.2, 2.6), rng.randf_range(0.055, 0.085), zz + LV * (0.15 + 0.11 * posmod(a + 3 * b, 7)), Color(0.06, 0.24, 0.20, 1.0).lerp(Color(0.62, 0.70, 0.36, 1.0), lit * lit), 0.62)
	for e: Array in [[-0.95, 1.72], [-0.45, 1.98], [-0.2, 1.5], [-0.72, 1.32], [-1.15, 1.36], [-0.55, 1.62]]:   # pears of gold: it is that kind of tree
		_paint(st, _dot(e[0], e[1], 0.036, 12), z + LV * 10, Color(0.90, 0.63, 0.25, 1.0))
		_paint(st, _dot(float(e[0]) - 0.012, float(e[1]) + 0.012, 0.012, 7), z + LV * 11, Color(1.0, 0.92, 0.66, 1.0))
	# the cypress: long strokes, all upward
	_paint(st, _cypress(), z + LV * 2, func(p: Vector2) -> Color: return Color(0.13, 0.38, 0.32, 1.0).lerp(Color(0.02, 0.15, 0.16, 1.0), clampf((p.x - 0.62) / 0.55, 0.0, 1.0)))
	for i in 46:
		var t := (i + 0.5) / 46.0
		var y := lerpf(0.45, 2.1, t)
		var half := 0.26 * (1.0 - pow(maxf(t - 0.25, 0.0) / 0.75, 1.6) * 0.86) * minf(1.0, 0.6 + t * 4.0)
		var f := fposmod(i * 0.618, 1.0) * 2.0 - 1.0
		var x := 0.905 + f * half * 0.86
		var long := lerpf(0.26, 0.17, t)
		_brush(st, [[x, y - long * 0.3], [x + f * 0.02, y + long * 0.2], [x - f * 0.02, y + long * 0.7]], 0.024, z + LV * (3 + i % 4), Color(0.34, 0.56, 0.42, 1.0).lerp(Color(0.02, 0.13, 0.14, 1.0), clampf(f * 0.5 + 0.5 + 0.25 * sin(i * 5.1), 0.0, 1.0)), 3)
	# the ground: grass in strokes, daisies
	_paint(st, _smooth([[-1.5, 0.0, 1], [1.5, 0.0, 1], [1.5, 0.12, 1], [0.8, 0.10], [0.2, 0.15], [-0.4, 0.11], [-1.0, 0.16], [-1.5, 0.1, 1]], 4), z + LV * 3, func(p: Vector2) -> Color: return Color(0.05, 0.20, 0.15, 1.0).lerp(Color(0.20, 0.42, 0.26, 1.0), clampf(p.y / 0.16, 0.0, 1.0)))
	for i in 40:
		var x := -1.45 + 2.9 * i / 39.0
		var y := 0.03 + 0.09 * fposmod(i * 0.382, 1.0)
		_brush(st, [[x, y], [x + 0.008, y + 0.045], [x + 0.03 * sin(i * 1.7), y + 0.085]], 0.014, z + LV * 4, Color(0.46, 0.62, 0.34, 1.0) if i % 3 else Color(0.05, 0.20, 0.16, 1.0), 2)
	for e: Array in [[-1.3, 0.11], [-1.02, 0.07], [-0.2, 0.09], [0.12, 0.12], [0.5, 0.07], [1.22, 0.1], [1.38, 0.06]]:
		for i in 5:
			_leaf(st, Vector2(e[0], e[1]), TAU * i / 5.0 + 0.3, 0.032, z + LV * 5, Color(0.98, 0.95, 0.84, 1.0), 0.8)
		_paint(st, _dot(e[0], e[1], 0.0095, 7), z + LV * 6, Color(0.92, 0.68, 0.28, 1.0))
	_rig(k, z, [[Vector2(-1.45, 0.05), Vector2(1.45, 0.05)], [Vector2(-0.63, 0.09), Vector2(-0.63, 2.2)], [Vector2(0.89, 0.09), Vector2(0.89, 2.1)], [Vector2(-1.2, 1.45), Vector2(-0.05, 1.45), 1], [Vector2(-1.02, 1.85), Vector2(-0.12, 1.85), 1], [Vector2(0.68, 0.9), Vector2(1.12, 0.9), 1]], [[-0.63, 1.2], [0.89, 1.2]])


# A flat's solid: upright slices of its outline, as high as it is there.
static func _slices(line: PackedVector2Array, n: int, z0: float, z1: float, out: Array) -> void:
	var lo := 1e9
	var hi := -1e9
	for p in line:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
	for i in n:
		var high := 0.0
		for f: float in [0.2, 0.5, 0.8]:
			var x := lerpf(lo, hi, (i + f) / n)
			var top := 0.0
			for j in line.size():
				var a := line[j]
				var b := line[(j + 1) % line.size()]
				if (a.x <= x) != (b.x <= x):
					top = maxf(top, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
			high += top / 3.0
		if high > 0.05:
			out.append(R._solid(lerpf(lo, hi, float(i) / n), lerpf(lo, hi, float(i + 1) / n), 0.0, high, z0, z1))


static func _hull(pts: Array, z0: float, z1: float) -> Array:
	var all := PackedVector3Array()
	for z: float in [z0, z1]:
		for p: Vector2 in pts:
			all.append(Vector3(p.x, p.y, z))
	var c := ConvexPolygonShape3D.new()
	c.points = all
	return [c, Vector3.ZERO, false]


static func scene_solids(look: int) -> Array:
	var out := []
	var z1 := FRONT + 0.01
	var z0 := FRONT - 0.05
	var feet := []
	match look:
		0:
			_slices(_outline(range(LOBES.size()).map(func(i: int) -> PackedVector2Array: return _puff(LOBES[i], i, 0.0, 1.0, 42, 0.085))), 10, z0, z1, out)
			feet = [-0.7, 0.7]
		1:
			_slices(_sea_line(), 15, z0, z1, out)
			feet = [-2.2, 0.0, 2.2]
		2:
			z0 -= 0.05
			for i in 6:   # the crescent, from its tip round its back to the other
				var a := deg_to_rad(lerpf(59.0, 301.0, i / 6.0))
				var b := deg_to_rad(lerpf(59.0, 301.0, (i + 1) / 6.0))
				var c := Vector2(-0.12, 1.36)
				var inner := [Vector2(0.38, 2.2), Vector2(0.12, 1.86), Vector2(0.09, 1.62), Vector2(0.14, 1.3), Vector2(0.13, 1.0), Vector2(0.12, 0.78), Vector2(0.38, 0.52)]
				out.append(_hull([c + Vector2(cos(a), sin(a)) * 1.05, c + Vector2(cos((a + b) * 0.5), sin((a + b) * 0.5)) * 1.05, c + Vector2(cos(b), sin(b)) * 1.05, inner[i + 1], inner[i]], z0, FRONT - 0.02))
			_slices(_outline(range(PUFFS.size()).map(func(i: int) -> PackedVector2Array: return _puff(PUFFS[i], i, 0.0, 1.0, 42, 0.085))), 6, z0, FRONT + 0.115, out)
			feet = [-0.45]
		3:
			_slices(_hills(), 6, FRONT - 0.06, FRONT + 0.09, out)
			var half := []
			for i in 11:
				var a := PI * i / 10.0
				half.append(DAWN + Vector2(cos(a), sin(a)) * 1.02)
			out.append(_hull(half + [Vector2(-0.84, 0.0), Vector2(0.84, 0.0)], FRONT - 0.07, FRONT))
			feet = [-0.5, 0.5]
		4:
			for sg: float in [-1.0, 1.0]:
				out.append(R._solid(minf(sg * 0.7, sg * 1.5), maxf(sg * 0.7, sg * 1.5), 0.0, 1.75, z0, z1))
				var a := func(t: float) -> Vector2: return Vector2(cos(t) * 0.7 * sg, 1.75 + sin(t) * 0.7)
				out.append(_hull([Vector2(sg * 1.5, 1.75), a.call(0.0), a.call(PI * 0.2), Vector2(sg * 1.5, 2.6)], z0, z1))
				out.append(_hull([a.call(PI * 0.2), a.call(PI * 0.36), Vector2(sg * 0.7, 2.6), Vector2(sg * 1.5, 2.6)], z0, z1))
				out.append(_hull([a.call(PI * 0.36), a.call(PI * 0.5), Vector2(0.0, 2.6), Vector2(sg * 0.7, 2.6)], z0, z1))
			out.append(_hull([Vector2(-1.5, 2.6), Vector2(1.5, 2.6), Vector2(1.5, 2.86), Vector2(0.0, 3.2), Vector2(-1.5, 2.86)], z0, z1))
			feet = [-1.07, 1.07]
		_:
			out.append(R._solid(-1.5, 1.5, 0.0, 0.2, z0, z1))
			out.append(R._solid(-0.74, -0.52, 0.2, 1.0, z0, z1))
			out.append(R._solid(0.82, 0.96, 0.2, 0.45, z0, z1))
			out.append(_hull([Vector2(-1.42, 1.4), Vector2(-1.12, 1.08), Vector2(-0.7, 0.9), Vector2(-0.2, 1.06), Vector2(0.09, 1.45), Vector2(0.06, 1.85), Vector2(-0.38, 2.25), Vector2(-0.72, 2.34), Vector2(-1.2, 1.9)], z0, z1))
			out.append(_hull([Vector2(0.6, 0.62), Vector2(0.74, 0.42), Vector2(1.1, 0.45), Vector2(1.2, 0.98), Vector2(1.05, 1.8), Vector2(0.89, 2.36), Vector2(0.76, 2.0), Vector2(0.62, 1.2)], z0, z1))
			feet = [-0.63, 0.89]
	var back := (FRONT if look in [0, 1, 4, 5] else (FRONT - 0.03 if look == 2 else FRONT - 0.02)) - CANVAS
	for x: float in feet:   # the weight on each foot, and the brace up to where it is higher than one could step
		out.append(R._solid(x - 0.04, x + 0.17, 0.0, 0.15, back - 0.42, z0))
		var high: float = {0: 0.84, 1: 0.56, 2: 1.5, 3: 0.74, 4: 1.86, 5: 1.2}[look]
		var c := ConvexPolygonShape3D.new()
		c.points = PackedVector3Array([Vector3(x - 0.03, 0.03, back - 0.42), Vector3(x + 0.03, 0.03, back - 0.42), Vector3(x - 0.03, 0.03, back - 0.36), Vector3(x + 0.03, 0.03, back - 0.36),
				Vector3(x - 0.03, high, back - 0.05), Vector3(x + 0.03, high, back - 0.05), Vector3(x - 0.03, high, back), Vector3(x + 0.03, high, back)])
		out.append([c, Vector3.ZERO, false])
	return out


# ---------------------------------------------------------------- the front doors

# Shut: a tall pair in peacock paint, a wing on each leaf and half a halo, so that they make one pair of wings; a fan of evening glass
# over them, frosted, in a surround of pale stone.
static func doors(k: Dictionary) -> void:
	var lu := FK.s(k, "mr_lustro")
	var pt := FK.s(k, "mr_paint")
	var br := FK.s(k, "mr_brass")
	var g := FK.s(k, "mr_gilt")
	var half_ := 1.52
	var top := 2.5
	var hy := DOORS.y - 0.27
	R._flat(FK.s(k, "mr_back"), [Vector3(-DOORS.x * 0.5, 0, 0), Vector3(DOORS.x * 0.5, 0, 0), Vector3(DOORS.x * 0.5, DOORS.y, 0), Vector3(-DOORS.x * 0.5, DOORS.y, 0)], R.CREAM, Vector3.FORWARD)
	var gap := Rect2(-half_, 0.0, half_ * 2.0, hy)
	W._frame(lu, gap, [[-0.28, 0.0, 0.0], [-0.28, 0.17, 0.0], [-0.265, 0.185, 0.0], [-0.2, 0.185, 0.0], [-0.19, 0.16, 0.0, true], [-0.07, 0.16, 0.0], [-0.06, 0.175, 0.0, true], [-0.012, 0.175, 0.0], [0.0, 0.163, 0.0], [0.0, 0.03, 0.0, true]], Color(0.90, 0.85, 0.74, 0.0))
	W._frame(g, gap, [[-0.145, 0.158, 0.15], [-0.141, 0.17, 0.1], [-0.119, 0.17, 0.1], [-0.115, 0.158, 0.15]], R.GILT)
	W._frame(g, gap, [[-0.262, 0.184, 0.15], [-0.256, 0.194, 0.1], [-0.246, 0.194, 0.1], [-0.24, 0.184, 0.15]], R.GILT)
	R._flat(pt, R._box4(-half_ - 0.01, half_ + 0.01, 0.0, hy + 0.01, 0.034), Color(0.03, 0.05, 0.055, 1.0), Vector3.BACK)
	F.board(pt, Vector3(0, top + 0.05, 0.095), Vector3(half_ * 2.0, 0.1, 0.13), DOOR, 0, 0.004, 0.0)
	F.board(g, Vector3(0, top + 0.05, 0.162), Vector3(half_ * 2.0 - 0.08, 0.026, 0.01), R.GILT, 0, 0.003, 0.0)
	for sg: float in [-1.0, 1.0]:
		var x0 := 0.004
		var x1 := half_ - 0.004
		var in0 := 0.12
		var in1 := x1 - 0.13
		for e: Array in [[x0, in0, 0.012, top - 0.004, 1], [in1, x1, 0.012, top - 0.004, 1], [in0, in1, 0.012, 0.3, 0], [in0, in1, 0.78, 0.9, 0], [in0, in1, top - 0.13, top - 0.004, 0]]:
			F.board(pt, Vector3(sg * (float(e[0]) + e[1]) * 0.5, (float(e[2]) + e[3]) * 0.5, 0.08), Vector3(float(e[1]) - e[0], float(e[3]) - e[2], 0.06), DOOR, e[4], 0.004, 0.0)
		var pw := in1 - in0
		var cx := sg * (in0 + in1) * 0.5
		# two panels: a low one, and the tall one the wing lies on
		for e: Array in [[0.3, 0.78], [0.9, top - 0.13]]:
			var c := Vector3(cx, (float(e[0]) + e[1]) * 0.5, 0.0)
			var tall: float = float(e[1]) - e[0]
			var left := F.mitred(pt, pw, tall, [[0.0, 0.1, 0.7], [0.018, 0.092, 0.6], [0.028, 0.072, 0.8]], DOOR, Transform3D(Basis(), c))
			left = F.mitred(g, left.x + 0.004, left.y + 0.004, [[0.0, 0.07, 0.2], [0.003, 0.084, 0.1], [0.012, 0.086, 0.05], [0.018, 0.07, 0.2]], R.GILT, Transform3D(Basis(), c))
			left = F.mitred(pt, left.x + 0.002, left.y + 0.002, [[0.0, 0.071, 0.8], [0.05, 0.073, 0.8], [0.07, 0.084, 0.6, true]], DOOR, Transform3D(Basis(), c))
			R._flat(pt, R._box4(cx - left.x * 0.5, cx + left.x * 0.5, c.y - left.y * 0.5, c.y + left.y * 0.5, 0.084), PEACOCK.lightened(0.03), Vector3.BACK)
			if e[0] == 0.3:
				R._star(g, Transform3D(Basis(), Vector3(cx, c.y, 0.084)), 0.13, 0.016, R.GILT)
				for s2: float in [-1.0, 1.0]:
					R._laurel(g, Vector3(cx + s2 * 0.18, c.y, 0.084), s2, 0.28, R.GILT)
		_wing(g, Transform3D(Basis(), Vector3(sg * 0.255, 1.25, 0.085)), sg, Vector2(1.4, 0.95), 0.6, 0.016, R.GILT)
		_halo(g, Transform3D(Basis(), Vector3(sg * 0.003, 2.02, 0.135)), 0.24, 0.021, R.GILT, 18, 10, -PI * 0.5 if sg > 0.0 else PI * 0.5, PI * 0.5 if sg > 0.0 else PI * 1.5)
		for y: float in [1.8, 2.24]:   # (what holds it)
			R._bar(g, Vector3(sg * 0.062, y + (0.012 if y < 2.0 else -0.012), 0.118), Vector3.BACK, Vector3.RIGHT, Vector3(0.03, 0.03, 0.02), R.GILT)
		F.board(br, Vector3(sg * (x0 + x1) * 0.5, 0.155, 0.112), Vector3(x1 - x0 - 0.05, 0.24, 0.006), W.al(R.BRASS, 0.1), 0, 0.002, 0.0)
		var hx := sg * 0.062
		F.board(br, Vector3(hx, 1.27, 0.112), Vector3(0.07, 0.66, 0.006), W.al(R.BRASS, 0.2), 1, 0.002, 0.0)
		FK.sweep(br, [Vector3(hx, 1.0, 0.112), Vector3(hx, 1.01, 0.15), Vector3(hx, 1.04, 0.165), Vector3(hx, 1.5, 0.165), Vector3(hx, 1.53, 0.15), Vector3(hx, 1.54, 0.112)], [0.013, 0.013, 0.014, 0.014, 0.013, 0.013], W.al(R.BRASS, 0.1), 10)
		for y: float in [0.42, 1.25, 2.2]:
			FK.sweep(br, [Vector3(sg * (half_ - 0.004), y - 0.07, 0.116), Vector3(sg * (half_ - 0.004), y + 0.07, 0.116)], [0.012, 0.012], W.al(R.BRASS, 0.1), 8)
	_fan(k, top + 0.1, hy, half_)


# The glass over the doors: half an oval in nine panes, gilt between them, a star at its foot.
static func _fan(k: Dictionary, y: float, hy: float, half_: float) -> void:
	var gl := FK.s(k, "mr_frost")
	var pt := FK.s(k, "mr_paint")
	var g := FK.s(k, "mr_gilt")
	var ra := Vector2(half_ - 0.05, hy - y - 0.05)
	var n := 36
	var evening := Color(0.80, 0.47, 0.25, 0.62)
	var on := func(i: int, s: float) -> Vector2: return Vector2(-cos(PI * i / n) * ra.x * s, y + sin(PI * i / n) * ra.y * s)
	FK.grp(gl)
	for i in n:
		var q := []
		for e: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var p: Vector2 = on.call(e[0], e[1])
			var pane := i / 4
			q.append([Vector3(p.x, p.y, 0.06), evening, Vector2(pane + clampf((float(e[0]) - pane * 4.0) / 4.0, 0.0001, 0.9999), 0.3 + 0.6999 * float(e[1]))])
		FK.tri(gl, q[0], q[2], q[3], Vector3.BACK)
	FK.grp(pt, 0.3)
	for i in n:   # the board it is cut from
		var q := []
		for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var p: Vector2 = on.call(e[0], 1.0)
			if e[1] == 1:
				p = Vector2(p.x, hy)
			q.append([Vector3(p.x, p.y, 0.11), DOOR, p])
		FK.quad(pt, q[0], q[1], q[2], q[3], Vector3.BACK)
	for sg: float in [-1.0, 1.0]:   # (out to the sides; a star in each corner)
		R._flat(pt, R._box4(minf(sg * half_, sg * ra.x), maxf(sg * half_, sg * ra.x), y, hy, 0.11), DOOR, Vector3.BACK)
		R._star(g, Transform3D(Basis(), Vector3(sg * 1.36, hy - 0.13, 0.11)), 0.07, 0.012, R.GILT)
	var prof := [[1.0, 0.055], [0.992, 0.118], [1.012, 0.126], [1.03, 0.108]]
	for j in 3:
		FK.grp(g, 0.3)
		for i in n:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector2 = on.call(e[0], prof[e[1]][0])
				q.append([Vector3(p.x, p.y, prof[e[1]][1]), R.GILT, Vector2(e[0] * 0.05, prof[e[1]][1])])
			var mid: Vector2 = on.call(i, 1.0) - Vector2(0, y)
			FK.quad(g, q[0], q[1], q[2], q[3], [Vector3(-mid.x, -mid.y, 0.0), Vector3(-mid.x, -mid.y, 2.0), Vector3(mid.x, mid.y, 1.5)][j])
	for i in range(1, 9):
		var p: Vector2 = (on.call(i * 4, 1.0) as Vector2) - Vector2(0, y)
		var dir := Vector3(p.x, p.y, 0).normalized()
		R._bar(g, Vector3(p.x * 0.56, y + p.y * 0.56, 0.08), Vector3.BACK, dir.cross(Vector3.BACK), Vector3(0.02, p.length() * 0.9, 0.04), R.GILT)
	var hub := [[0.17, 0.06], [0.17, 0.095], [0.155, 0.105], [0.12, 0.11], [0.0, 0.114]]
	FK.sheet(g, 4, 18, func(i: int, j: int) -> Array:   # (half a disc, on the beam)
		var a := PI * j / 18.0
		var p := Vector2(cos(a), sin(a)) * float(hub[i][0])
		return [Vector3(p.x, y + p.y - 0.001, hub[i][1]), R.GILT, p], false, 0.3)
	R._star(g, Transform3D(Basis(), Vector3(0, y + 0.075, 0.1135)), 0.07, 0.012, R.GILT)
