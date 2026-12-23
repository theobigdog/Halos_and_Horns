# The basics' skirts (Dec 22, RL #5), on whichever body the head brings:
#   pleated(sk, prefix, skin_hex, o)   knee-long knife pleats, every one a fold with its own underside; short trousers under it,
#                                      knee socks, loafers
#   flared(sk, prefix, skin_hex, o)    a short full skirt with a ragged hem over a ruffle; striped leggings, buckled ankle boots
# PLEATED and FLARED list every option with its default. slacks.gd gives the shared parts, cloth.gd the shader and the boots.
# How a skirt hangs (Drape): from the waist down the outline never draws in again (the widest thing above holds it out), and
# it flares from the hips. How it moves (swing): with the hips' own share at the top, so it stays outside them; lower down
# with the nearer thigh, nearly all the way in front (or a lifted thigh comes through), a little less behind, the two halves
# melting into each other over the gap between the legs, as cloth stretched from one knee to the other does. No springs: it
# can't swing wildly, and it costs nothing per frame. The pieces bring CROUCH: a shallower bend, so the front isn't levered up.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const S = preload("res://scripts/tall/basics/slacks.gd")

const PLEATED := {
	"cloth": "#4a78ae",
	"stitch": "#e2c38c",
	"hem": 0.625,
	"pleats": 22,
	"flare": 0.062,              # how much wider the hem hangs
	"bands": [],                 # sewn round above the hem: [[how far above it, how wide, colour], ...]
	"cord": "",                  # a cord round it, "cord_at" above the hem
	"cord_at": 0.022,
	"waist": "#f4ecd8",          # the waistband, buttoned at his left with "metal"
	"metal": "#e0a83c",
	"shorts": "#3d6494",         # under it
	"sock": "#f7f1e2", "sock_top": 0.535,
	"sock_stripes": [],          # [[how far below its turned top, how wide, colour], ...]
	"shoe": "#b67a45", "sole": "#6b4526",
	"tail": null,
}
const FLARED := {
	"weave": "twill",
	"cloth": "#a02428",          # a woven check in this, black and "check2"
	"stitch": "#c23a24",
	"hem": 0.86,
	"flare": 0.09,
	"hem_edge": "",              # a cord along the ragged hem
	"ruffle": "",                # a ruffle showing under it, in this colour
	"waist": "#1c1a1e",
	"metal": "#c4c0bc",
	"legs": ["#1d1b21", "#5a2d86"],      # the leggings' stripes
	"stripe_h": 0.05,            # how tall each is
	"shoe": "#1d1b1e", "sole": "#2a282c", "welt": "#7d48b4", "lace": "#2b282e",
	"boot_top": 0.212,
	"strap": "#29262b",          # the boots' buckled straps
	"spike": "#c4c0bc",
	"tail": null,
}

# (a skirt's front rides on the thighs: knees forward 32 degrees, as lightkeeper.gd's)
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -33.0], "upperleg.r": [Vector3.RIGHT, -33.0],
		"lowerleg.l": [Vector3.RIGHT, 65.0], "lowerleg.r": [Vector3.RIGHT, 65.0],
		"foot.l": [Vector3.RIGHT, -32.0], "foot.r": [Vector3.RIGHT, -32.0],
		"spine": [Vector3.RIGHT, 15.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -15.0],
	},
	"drop": 0.16,
}


# ================================================================ how a skirt hangs and moves

class Drape:
	const DY := 0.03
	const LOW := 0.96            # (below it only the legs, narrower: the cloth falls on from there)
	var c
	var top := 1.4
	var rows := []               # the outline every DY down from the top: Cut.NTH radii each
	var flare := 0.06
	var loose := 0.0             # how much further it stands off where it leaves the waistband, over the hips
	var hem := 0.6
	var around := PackedFloat32Array()     # metres round the hips up to each direction

	func _init(cut, hem_y: float, wide: float, off := 0.0) -> void:
		c = cut
		loose = off
		top = c.jeans_top
		hem = hem_y
		flare = wide
		var prev := PackedFloat32Array()
		var y := top
		while y > LOW:
			# (what a cloth pulled round it follows; low down the cloth stands off as the hips' shell under it does)
			var r: PackedFloat32Array = (c.slice(y)[1 if y < 1.3 else 0] as PackedFloat32Array).duplicate()
			for i in r.size():
				r[i] += c.jeans_d + 0.0066 * smoothstep(1.13, 1.03, y)
				if not prev.is_empty() and y < 1.24:
					r[i] = maxf(r[i], prev[i])
			prev = r
			# (soft from side to side)
			var s := r.duplicate()
			for k in 2 if y < 1.24 else 0:
				var q := s.duplicate()
				for i in q.size():
					s[i] = maxf(r[i], (q[i] * 2.0 + q[posmod(i - 1, q.size())] + q[(i + 1) % q.size()]) * 0.25)
			rows.append(s)
			y -= DY
		var len := 0.0
		around.append(0.0)
		for i in Cut.NTH:
			len += at(1.08, TAU * i / Cut.NTH, 0.0).distance_to(at(1.08, TAU * (i + 1) / Cut.NTH, 0.0))
			around.append(len)

	# How far out the cloth hangs at height y, th round from the front toward the left.
	func reach(y: float, th: float) -> float:
		var fy := clampf((top - y) / DY, 0.0, rows.size() - 1.001)
		var i := int(fy)
		var ft := fposmod(th, TAU) / TAU * Cut.NTH
		var j := int(ft) % Cut.NTH
		var j2 := (j + 1) % Cut.NTH
		var u := ft - floorf(ft)
		var r := lerpf(lerpf(rows[i][j], rows[i][j2], u), lerpf(rows[i + 1][j], rows[i + 1][j2], u), fy - i)
		var t := clampf((1.1 - y) / (1.1 - hem), 0.0, 1.2)
		return r + flare * t * (0.75 + 0.25 * t) + loose * smoothstep(top - 0.034, top - 0.07, y)

	func at(y: float, th: float, d: float) -> Vector3:
		var r := reach(y, th) + d
		return Vector3(sin(th) * r, y, cos(th) * r + Cut.AXIS_Z)

	# The direction `x` metres round the hips from the front.
	func dir(x: float) -> float:
		var l := fposmod(x, around[-1])
		var i: int = clampi(around.bsearch(l) - 1, 0, Cut.NTH - 1)
		return TAU * (i + (l - around[i]) / maxf(around[i + 1] - around[i], 1e-6)) / Cut.NTH + TAU * floorf(x / around[-1])

	func girth() -> float:
		return around[-1]

	# For the trims: x metres round the hips from the front, y the height.
	func on() -> Callable:
		return func(q: Vector2, d: float) -> Vector3: return at(q.y, dir(q.x), d)


# The skirt's weights: see the header.
static func swing(p: Vector3) -> Dictionary:
	var dz := p.z - Cut.AXIS_Z
	var r := maxf(Vector2(p.x, dz).length(), 0.001)
	var cs := dz / r
	var hips := smoothstep(1.33, 1.2, p.y)
	var leg := smoothstep(1.19, 0.99, p.y)
	leg *= 1.0 - 0.45 * smoothstep(-0.25, -0.75, cs) * smoothstep(0.96, 1.08, p.y)
	leg *= lerpf(0.84, 0.97, smoothstep(-0.55, 0.15, cs))
	var left := smoothstep(-0.5, 0.5, p.x / r)
	var out := {}
	if hips > 0.0:
		out["hips"] = hips * (1.0 - leg)
	if hips < 1.0:
		out["spine"] = (1.0 - hips) * (1.0 - leg)
	if leg > 0.0:
		if left > 0.0:
			out["upperleg.l"] = leg * left
		if left < 1.0:
			out["upperleg.r"] = leg * (1.0 - left)
	return out


static func _away(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z - Cut.AXIS_Z)


# ================================================================ the pleated skirt

const BAND_H := 0.036

static func pleated(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = PLEATED.merged(opts, true)
	S.wear(sk, prefix, skin_hex, o, func(c) -> ArrayMesh: return _pleated_mesh(c, o), func(c) -> ArrayMesh: return _buttons_mesh(c, o),
			[0.88, float(o["sock_top"]) - 0.045])


static func _pleated_mesh(c, o: Dictionary) -> ArrayMesh:
	var b := K.Bag.new()
	var under := Cloth.col(o["shorts"])
	S.seat(b, c, under, under, Cloth.P_JERSEY, 1.2, 28, false, 0.005)
	var legs := []
	var from := 0
	var from_legs: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		var pt := S.leg_pt(c, side, {"hem": 0.8, "ease_top": 0.0085, "ease_knee": 0.0075})
		var rows := []
		for y: float in [1.145, 1.1, 1.055, 1.01, 0.98, 0.95, 0.915, 0.88, 0.845, 0.815, 0.8]:
			rows.append([y, 0.0, T.shade(under, 1.0)])
		rows.append([0.799, -0.004, T.shade(under, 0.6)])
		rows.append([0.815, -0.007, T.shade(under, 0.5)])
		S.leg_sheet(b, c, side, pt, rows, 16, Cloth.P_JERSEY, false)
		legs.append([from, b.v.size()])
		from = b.v.size()
		_knee_sock(b, c, side, o)
		_loafer(b, c, side, o)
		from = b.v.size()
	# (the shorts, over the groin, are drawn in to a core at the back of each thigh: a stride pulls the skirt flat from one knee to the
	# other there, through where the thighs are, and they came out through it. Each point still moves as it did where it was)
	var rule: Callable = c.rule()
	for e: Array in legs:
		for i in range(e[0], e[1]):
			var p: Vector3 = b.v[i]
			var k := 0.85 * smoothstep(0.885, 0.955, p.y) * smoothstep(1.21, 1.12, p.y) * smoothstep(-0.11, -0.02, p.z)
			if k <= 0.0:
				continue
			if i >= from_legs:
				b.rules.append(func(_p: Vector3) -> Dictionary: return rule.call(p))
				b.wfn[i] = b.rules.size() - 1
			b.v[i] = Vector3(lerpf(p.x, 0.1 * signf(p.x), k), p.y, lerpf(p.z, -0.05, k))
	var dr := Drape.new(c, float(o["hem"]), float(o["flare"]), 0.0045)
	_pleats(b, dr, o)
	S.waistband(b, c, Cloth.col(o["waist"]), Cloth.P_TWILL, BAND_H, 42, false)
	return b.commit()


# Knife pleats, all lying the same way: pressed flat at the waist, opening toward the hem. Each is a face that rises to its
# fold, the fold's underside going back in, and the cloth behind it, in shadow, that the next one grows out of.
# Where the three lie over each other they have the same columns, rows and diagonals: a stride pulls the front nearly edge-on,
# with a millimetre left between them, and any other cut let the shaded cloth out through the face in patches.
static func _pleats(b, dr: Drape, o: Dictionary) -> void:
	var tint := Cloth.col(o["cloth"])
	var hem := float(o["hem"])
	var top: float = dr.top - BAND_H + 0.003
	# rows: [height, colour]; a doubled row where two colours meet
	var rows := []
	for y: float in [top, 1.3, 1.24, 1.175, 1.11, 1.045, 0.98, 0.915, 0.85, 0.79, 0.735, hem + 0.004, hem]:
		if y <= top:
			rows.append([y, tint])
	for e: Array in o["bands"]:
		var lo := hem + float(e[0])
		var hi := lo + float(e[1])
		var cc := Cloth.col(e[2])
		rows = rows.filter(func(r: Array) -> bool: return r[0] < lo - 0.006 or r[0] > hi + 0.006)
		var at := 0
		while at < rows.size() and float(rows[at][0]) > hi:
			at += 1
		rows = rows.slice(0, at) + [[hi, tint], [hi, cc], [lo, cc], [lo, tint]] + rows.slice(at)
	var n := int(o["pleats"])
	var w := dr.girth() / n
	b.use(swing)
	var full := func(y: float) -> float: return smoothstep(1.17, hem, y)
	var cord := str(o["cord"])
	for i in n:
		var x0 := w * (i - 0.5)
		# across one pleat: [how far along it, how high its cloth lies there (1: the fold), light]
		var face := func(y: float) -> Array:
			var k: float = full.call(y)
			var e := lerpf(1.0, 0.87, k)
			return [[0.0, 0.0, lerpf(0.62, 0.47, k)], [0.36 * e, 0.5, lerpf(0.95, 0.85, k)], [e - lerpf(0.05, 0.2, k), 0.98, 1.0], [e, 0.98, 0.97]]
		var under := func(y: float) -> Array:
			var k: float = full.call(y)
			var e := lerpf(1.0, 0.87, k)
			return [[e - lerpf(0.05, 0.2, k), 0.02, lerpf(0.9, 0.6, k)], [e, 0.98, lerpf(0.95, 0.85, k)]]
		var back := func(y: float) -> Array:
			var k: float = full.call(y)
			var e := lerpf(1.0, 0.87, k)
			return [[e - lerpf(0.05, 0.2, k), 0.02, lerpf(0.9, 0.38, k)], [e, 0.0, lerpf(0.85, 0.4, k)], [1.0, 0.0, lerpf(0.85, 0.4, k)]]
		for q: Callable in [face, under, back]:
			var pts := []
			var info := []
			for r: Array in rows + [[hem - 0.0012, tint], [hem + 0.014, tint]]:
				var y: float = r[0]
				var inside := pts.size() >= rows.size()
				var hgt := lerpf(0.0052, 0.0185, full.call(y))
				var row := []
				var ri := []
				for e: Array in q.call(y):
					row.append(dr.at(y, dr.dir(x0 + w * float(e[0])), 0.0006 + hgt * float(e[1]) - ((0.0016 if pts.size() == rows.size() else 0.0045) if inside else 0.0)))
					ri.append([x0 + w * float(e[0]), y, T.shade(r[1], float(e[2]) * (0.6 if inside else 1.0))])
				pts.append(row)
				info.append(ri)
			b.group()
			Cloth.sheet(b, pts, false, _away if q != under else func(p: Vector3) -> Vector3: return -_away(p),
					func(p: int, j: int) -> Vector2: return Vector2(info[p][j][0], info[p][j][1]),
					func(p: int, j: int) -> Vector2: return Vector2(maxf(float(info[p][j][1]) - hem, 0.0), 3.0),
					func(p: int, j: int) -> Color: return info[p][j][2],
					func(_p: int) -> float: return Cloth.P_TWILL)
		if cord != "":
			var y := hem + float(o["cord_at"])
			var line := [[], []]
			var hgt := lerpf(0.0052, 0.0185, full.call(y))
			for e: Array in face.call(y):
				var th := dr.dir(x0 + w * float(e[0]))
				line[0].append(dr.at(y, th, 0.001 + hgt * float(e[1])))
				line[1].append(Vector3(sin(th), 0.0, cos(th)))
			T.piping(b, line, 0.0036, Cloth.col(cord))


# Two buttons on the waistband, at the left of the front.
static func _buttons_mesh(c, o: Dictionary) -> ArrayMesh:
	var b := K.Bag.new()
	b.use(c.rule())
	var on := S.on_waist(c, BAND_H)
	var y: float = c.jeans_top - BAND_H * 0.5 - (0.0 if c.demon() else 0.005)
	for x: float in [0.062, 0.094]:
		T.button(b, on, Vector2(x, y), 0.0105, Cloth.col(o["metal"]), Cloth.P_METAL, 0.0006)
	return b.commit()


# A knee sock, its ribbed top turned down.
static func _knee_sock(b, c, side: float, o: Dictionary) -> void:
	var tint := Cloth.col(o["sock"])
	var y1 := float(o["sock_top"])
	var rows := []
	for y: float in [0.0, 0.02]:
		rows.append([y1 - 0.004 + y * 0.0, 0.0006 + y * 0.12, T.shade(tint, 0.6)])
	rows.append_array([[y1, 0.0062, T.shade(tint, 0.95)], [y1 - 0.004, 0.0078, T.shade(tint, 1.0)], [y1 - 0.036, 0.0082, T.shade(tint, 1.0)], [y1 - 0.04, 0.0066, T.shade(tint, 0.85)], [y1 - 0.039, 0.0034, T.shade(tint, 0.6)]])
	var ys := []
	for y: float in [0.45, 0.41, 0.36, 0.3, 0.245, 0.19, 0.145, 0.105, 0.07]:
		if y < y1 - 0.05:
			ys.append([y, 0.0034, T.shade(tint, 1.0)])
	for e: Array in o["sock_stripes"]:
		var hi := y1 - 0.04 - float(e[0])
		var lo := hi - float(e[1])
		ys = ys.filter(func(r: Array) -> bool: return r[0] < lo - 0.006 or r[0] > hi + 0.006)
		var at := 0
		while at < ys.size() and float(ys[at][0]) > hi:
			at += 1
		var sc := Cloth.col(e[2])
		ys = ys.slice(0, at) + [[hi, 0.0034, tint], [hi, 0.004, sc], [lo, 0.004, sc], [lo, 0.0034, tint]] + ys.slice(at)
	rows.append_array(ys)
	S.leg_sheet(b, c, side, func(y: float, a: float, e: float) -> Vector3: return c.leg_point(side, y, a, e), rows, 16, Cloth.P_SOCK, false)


# ---------------------------------------------------------------- loafers

# Half a shoe's width and its height at t (0 the heel, 1 the toe): cloth.gd's lasts.
static func _last(c, t: float) -> Vector2:
	var z: Array = Cloth.SHOE[c.kind]
	var re := sqrt(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0))
	var hgt := K.curve(Cloth.SHOE_T, t) * lerpf(1.0, 0.95, 1.0 - float(z[2]))
	return Vector2(maxf(K.curve(Cloth.SHOE_W, t) * re * float(z[2]), 0.0004), lerpf(Cloth.SOLE_H, hgt, lerpf(0.55, 1.0, re)))


# A point on the foot's top: t along it, u across (-1 .. 1, + its outside), `e` off it.
# hu: how far down the side its height is taken, where that is not |u| (the very tips).
static func _foot_pt(c, side: float, t: float, u: float, e := 0.0, hu := -1.0) -> Vector3:
	var z: Array = Cloth.SHOE[c.kind]
	var l := _last(c, clampf(t, 0.0, 1.0))
	var k := pow(maxf(1.0 - pow(minf(absf(u) if hu < 0.0 else hu, 1.0), 3.0), 0.0), 0.42)
	return Vector3(S.foot_x(c, side) + side * (u * (l.x + e) - 0.004 * smoothstep(0.55, 0.9, t)), Cloth.SOLE_H - 0.006 + k * (l.y - Cloth.SOLE_H + 0.006 + e), lerpf(float(z[0]), float(z[1]), t))


# A leather loafer: one piece from the sole up to its opening, a strap over the instep with a gold button, a low heel.
static func _loafer(b, c, side: float, o: Dictionary) -> void:
	var shoe := Cloth.col(o["shoe"])
	var sock := Cloth.col(o["sock"])
	var cx := S.foot_x(c, side)
	b.use(c.rule())
	# the socked foot in the opening
	var rows := []
	for i in 8:
		var row := []
		for j in 7:
			row.append(_foot_pt(c, side, lerpf(0.05, 0.66, i / 7.0), lerpf(-0.93, 0.93, j / 6.0), -0.0025))
		rows.append(row)
	b.group()
	Cloth.sheet(b, rows, false, func(_p: Vector3) -> Vector3: return Vector3.UP, func(i: int, j: int) -> Vector2: return Vector2(j / 16.0, i * 0.02), Cloth.flat2,
			func(_i: int, _j: int) -> Color: return T.shade(sock, 0.95), func(_i: int) -> float: return Cloth.P_SOCK)
	# the upper
	var nr := 28
	var steps := [[0.0, 0.002, 0.6], [0.045, 0.0035, 0.85], [0.13, 0.0035, 1.0], [0.3, 0.0035, 1.0], [0.55, 0.0035, 1.0], [0.8, 0.0035, 1.0], [0.96, 0.0034, 1.0], [1.0, 0.0018, 0.8], [1.02, -0.003, 0.5]]
	rows = []
	for e: Array in steps:
		var row := []
		for i in nr:
			var a := TAU * i / nr
			var tt := 0.5 - 0.5 * cos(a)
			var sd := signf(sin(a)) if absf(sin(a)) > 1e-4 else 0.0
			var t1 := lerpf(0.03, 0.6, tt)
			var u1 := 0.92 * pow(maxf(1.0 - pow(absf(2.0 * tt - 1.0), 2.4), 0.0), 0.5)
			var s := float(e[0])
			var base := Vector2(_last(c, tt).x * sd, tt)
			var open := Vector2(_last(c, t1).x * u1 * sd, t1)
			var q := base.lerp(open, s)
			row.append(_foot_pt(c, side, q.y, q.x / _last(c, q.y).x, float(e[1]), maxf(1.0 - s, 0.0) if sd == 0.0 else -1.0))
		rows.append(row)
	# (its opening an even line, not every bump of the foot's)
	for i: int in [5, 6, 7, 8]:
		for pass_n in 3 if i > 5 else 1:
			var ys: Array = rows[i].map(func(p: Vector3) -> float: return p.y)
			for j in nr:
				rows[i][j].y = (ys[posmod(j - 2, nr)] + 2.0 * ys[posmod(j - 1, nr)] + 3.0 * ys[j] + 2.0 * ys[(j + 1) % nr] + ys[(j + 2) % nr]) / 9.0
	b.group()
	Cloth.sheet(b, rows, true, func(p: Vector3) -> Vector3: return p - Vector3(cx, 0.03, clampf(p.z, -0.07, 0.15)),
			func(i: int, j: int) -> Vector2: return Vector2(0.012 * j, 0.03 * float(steps[i][0])),
			func(i: int, _j: int) -> Vector2: return Vector2(maxf(1.0 - float(steps[i][0]), 0.0) * 0.045, 1.0),
			func(i: int, _j: int) -> Color: return T.shade(shoe, steps[i][2]), func(_i: int) -> float: return T.P_LEATHER)
	# the strap and its button
	var on := func(q: Vector2, d: float) -> Vector3: return _foot_pt(c, side, q.y, q.x, 0.004 + d)
	var pts := [[], []]
	for i in 11:
		var u := lerpf(-0.985, 0.985, i / 10.0)
		var t := 0.4 - 0.02 * u * u
		pts[0].append(on.call(Vector2(u, t), 0.0))
		pts[1].append((Vector3(side * u * 1.4, 1.0 - u * u * 0.7, 0.25)).normalized())
	T.band(b, pts, [[-0.0088, -0.0012, 0.65], [-0.0078, 0.0026, 1.0], [0.0078, 0.0026, 1.0], [0.0088, -0.0012, 0.65]], shoe, T.P_LEATHER, false, true)
	var at: Vector3 = on.call(Vector2(0.72, 0.39), 0.0022)
	T.dome(b, at, Vector3(side * 0.8, 0.75, 0.1).normalized(), 0.0068, 0.0042, Cloth.col(o["metal"]))
	S.slab(b, c, side, [[0.95, 0.0, 0.5], [0.99, 0.08, 0.9], [0.985, 0.62, 1.0], [1.0, 0.7, 0.7], [1.0, 0.98, 1.0], [0.85, 1.0, 0.6]], 0.0245, 0.0045, Cloth.col(o["sole"]), Cloth.P_RUBBER, 1.0)


# ================================================================ the flared skirt

static func flared(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = Cloth.JEANS.merged(FLARED, true).merged(opts, true)
	var strap := o.duplicate()
	strap["cloth"] = o["waist"]          # (the belt's loops are the waistband's)
	S.wear(sk, prefix, skin_hex, o, func(c) -> ArrayMesh: return _flared_mesh(c, o), func(c) -> ArrayMesh: return Cloth._belt_mesh(c, strap))


static func _flared_mesh(c, o: Dictionary) -> ArrayMesh:
	var b := K.Bag.new()
	var dark := Cloth.col(o["legs"][0])
	S.seat(b, c, dark, dark, Cloth.P_JERSEY, 1.2, 28, false, 0.005)
	for side: float in [-1.0, 1.0]:
		_legging(b, c, side, o)
		Cloth._boot(b, c, side, o)
		_boot_straps(b, c, side, o)
	var dr := Drape.new(c, float(o["hem"]), float(o["flare"]), 0.0055)
	_full(b, dr, o)
	S.waistband(b, c, Cloth.col(o["waist"]), Cloth.P_TWILL, BAND_H, 42, false)
	return b.commit()


# Striped leggings, down into the boot.
static func _legging(b, c, side: float, o: Dictionary) -> void:
	var pt := S.leg_pt(c, side, {"hem": 0.15, "ease_top": 0.0085, "ease_knee": 0.0036})
	var h := float(o["stripe_h"])
	var rows := []
	var first := Cloth.col(o["legs"][0])
	for y: float in [1.145, 1.1, 1.055, 1.01]:
		rows.append([y, 0.0, T.shade(first, 1.0)])
	var y := 0.985
	var k := 0
	while y > 0.16:
		var cc := Cloth.col(o["legs"][k % 2])
		var lo := maxf(y - h, 0.15)
		rows.append([y, 0.0, cc])
		# (more rows where the leg bends or swells)
		var m := 2 if absf((y + lo) * 0.5 - c.KNEE.y) < 0.09 else 1
		for i in range(1, m + 1):
			rows.append([lerpf(y, lo, float(i) / m), 0.0, cc])
		y = lo
		k += 1
	S.leg_sheet(b, c, side, pt, rows, 16, Cloth.P_JERSEY, false)


# Two buckled straps round an ankle boot, short spikes round the upper one.
static func _boot_straps(b, c, side: float, o: Dictionary) -> void:
	b.use(c.rule())
	var on := S.on_shaft(c, side, float(o["boot_top"]), 0.0035)
	var strap := Cloth.col(o["strap"])
	var metal := Cloth.col(o["metal"])
	S.shaft_strap(b, on, 0.176, 0.034, strap, metal, 1.0, 16)
	S.shaft_strap(b, on, 0.128, 0.034, strap, metal, 1.0, 16)
	for a: float in [1.75, 2.4, 3.05, -1.0, -1.65, -2.3]:
		var q := Vector2(a * 0.05, 0.176 + 0.005 * cos(a))
		var p: Vector3 = on.call(q, 0.003)
		var n := T.nrm(on, q)
		T.cone(b, [p, p + n * 0.007 + Vector3(0, 0.001, 0), p + n * 0.017 + Vector3(0, 0.0035, 0)], 0.0062, Cloth.col(o["spike"]), Cloth.col(o["spike"]), Cloth.P_METAL, 6)


# The skirt itself: smooth over the hips, falling into soft round folds, its hem cut ragged; the ruffle follows the same folds inside it.
const FOLDS := 12
const TEETH := [0.0, 1.0, 0.52]           # (one torn tooth, across three columns)

static func _full(b, dr: Drape, o: Dictionary) -> void:
	var tint := Cloth.col(o["cloth"])
	var hem := float(o["hem"])
	var top: float = dr.top - BAND_H + 0.003
	var n := 72
	var wave := func(th: float) -> float: return 0.5 + 0.5 * cos(th * FOLDS + 0.9 * sin(th * 2.0 + 0.6))
	var deep := func(y: float) -> float: return 0.034 * pow(clampf((1.13 - y) / (1.13 - hem), 0.0, 1.3), 1.25)
	var low := func(j: int) -> float: return hem + 0.012 - TEETH[j % 3] * (0.026 + 0.02 * K.hash1(floorf(j / 3.0) * 2.7 + 1.0))
	b.use(swing)
	var fr := [0.0, 0.14, 0.27, 0.39, 0.5, 0.61, 0.72, 0.82, 0.92, 1.0]
	var rows := []
	for t: float in fr:
		var row := []
		for j in n:
			var th := TAU * j / n
			var y := lerpf(top, low.call(j), t)
			row.append(dr.at(y, th, 0.0014 + deep.call(y) * float(wave.call(th))))
		rows.append(row)
	# (its turned edge)
	var lip := []
	for j in n:
		var y: float = low.call(j)
		lip.append(dr.at(y + 0.004, TAU * j / n, -0.0022 + deep.call(y) * float(wave.call(TAU * j / n))))
	rows.append(lip)
	b.group()
	Cloth.sheet(b, rows, true, _away,
			func(i: int, j: int) -> Vector2: return Vector2(dr.girth() * j / n, (rows[i][j % n] as Vector3).y),
			Cloth.flat2,
			func(i: int, j: int) -> Color:
				var y: float = (rows[i][j % n] as Vector3).y
				return T.shade(tint, (0.55 if i == fr.size() else 1.0) * lerpf(1.0, 0.5 + 0.5 * sqrt(float(wave.call(TAU * j / n))), smoothstep(1.12, 0.95, y))),
			func(_i: int) -> float: return T.P_CHECK)
	if str(o["hem_edge"]) != "":
		var line := [rows[fr.size() - 1], []]
		for j in n:
			line[1].append(Vector3(sin(TAU * j / n), -0.15, cos(TAU * j / n)))
		T.piping(b, line, 0.0034, Cloth.col(o["hem_edge"]), T.P_SATIN, true)
	if str(o["ruffle"]) == "":
		return
	var red := Cloth.col(o["ruffle"])
	var m := 96
	var rr := []
	var prof := [[0.075, 0.0], [0.03, 0.4], [-0.02, 0.8], [-0.052, 1.0], [-0.049, 0.95]]
	for i in prof.size():
		var row := []
		for j in m:
			var th := TAU * j / m
			var y := hem + float(prof[i][0]) - (0.007 * float(j % 3 == 1) if i > 2 else 0.0)
			var pl: float = [-1.0, 1.0, 0.1][j % 3]
			row.append(dr.at(y, th, -0.013 + deep.call(maxf(y, hem)) * float(wave.call(th)) + 0.0075 * float(prof[i][1]) * pl - (0.002 if i == 4 else 0.0)))
		rr.append(row)
	b.group()
	Cloth.sheet(b, rr, true, _away, func(i: int, j: int) -> Vector2: return Vector2(0.02 * j, prof[i][0]), Cloth.flat2,
			func(i: int, j: int) -> Color: return T.shade(red, [0.45, 1.0, 0.75][j % 3] * [0.4, 0.6, 0.95, 1.0, 0.5][i]),
			func(_i: int) -> float: return T.P_SATIN)
