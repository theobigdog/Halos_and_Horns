# The giant tankard of ale (medieval_props.gd "med_tankard"), built anew on Dec 28: coopered oak staves with their sawn ends, two bands of
# hammered pewter riveted round them, a bent oak handle held by pewter plates and collars, ale in it, and a head of foam that is alive:
# bubbles of many sizes packed together, more of them at the rim, some of them swelling and popping by the clock. On E it is raised
# ("Cheers!"), and the head swells up over the rim, slides down the outside in thick soft sheets, breaks up into lace and is gone.
# Buckets of its own beside fine_kit.gd's: "ale_tin" the pewter, "ale_head" foam, bubbles and ale, "ale_spill" what runs over.
# The spill is one skirt of foam round the whole rim, laid out by its shader: UV.x once round, UV.y from inside the head (0) to its
# toe (1); how far down it has come at each bearing is LOBES' business. The numbers that move (pour()) sit in a material of the copy's
# own from its first E on, so two tankards side by side can be at different moments. Nothing here knows where the tankard stands.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const FW = preload("res://scripts/fine_ware.gd")

const H := 0.5               # the rim
const WALL := 0.02           # how thick the staves are
const ALE := 0.452           # how high the ale stands
const STAVES := 14
const OAK := Color(0.56, 0.385, 0.215)
const TIN := Color(0.66, 0.665, 0.67)
const CREAM := Color(0.975, 0.945, 0.86)
const TOP := 0.0545          # the head's top over the rim
const GAP := 1.95            # the bearing where the head has drawn back from the wall and the ale shows
# The sheets that slide down: [bearing, half as wide (radians), how far (m), when]. None over the handle (bearing 0).
const LOBES := [[0.84, 0.35, 0.120, 0.12], [1.52, 0.37, 0.215, 0.0], [2.30, 0.40, 0.130, 0.22], [3.02, 0.39, 0.235, 0.06], [3.76, 0.37, 0.115, 0.30], [4.44, 0.37, 0.200, 0.10], [5.20, 0.38, 0.140, 0.26]]
const LIP := 0.078           # how long the skirt is before any of that: from inside the head to just over the rim
const TIME := 5.4
const BUBBLE := 0.06         # (a bubble's corners carry the way from its middle in their colour, this many metres to the whole range)

static var _mats := {}


# ---------------------------------------------------------------- the shapes

static func _h(i: float, s := 0.0) -> float:   # (a number 0..1 of its own for each i)
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


# How far out the staves are at height y.
static func rad(y: float) -> float:
	return lerpf(0.212, 0.172, pow(clampf(y / H, 0.0, 1.0), 0.8))


static func _round(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


# A sheet of corners as fine_kit.gd's, turned to face `out` (a direction, or out.call(place)).
static func _sheet(st: SurfaceTool, rows: int, cols: int, at: Callable, out, seed := 0.1) -> void:
	var i := rows / 2 if rows > 1 else 0
	var j := cols / 2 if cols > 1 else 0
	var a: Vector3 = at.call(i, j)[0]
	var b: Vector3 = at.call(i + 1, j)[0]
	var c: Vector3 = at.call(i + 1, j + 1)[0]
	var o: Vector3 = out.call((a + c) * 0.5) if out is Callable else out
	FK.sheet(st, rows, cols, at, (b - a).cross(c - a).dot(o) > 0.0, seed)


static func build(k: Dictionary) -> void:
	_cooper(k)
	_bands(k)
	_handle(k)
	_ale(k)
	_head(k)
	_skirt(k)


static func _cooper(k: Dictionary) -> void:
	var st := FK.s(k, "x_oak")
	var axis := func(p: Vector3) -> Vector3: return p * Vector3(1, 0, 1)
	var fr := [0.0, 0.05, 0.27, 0.5, 0.73, 0.95, 1.0]
	var ease_in := [0.0046, 0.0004, -0.0007, -0.0011, -0.0007, 0.0004, 0.0046]
	var worn := [0.12, 0.82, 1.0, 1.0, 1.0, 0.82, 0.12]
	for i in STAVES:
		var a0 := TAU * (i - 0.5) / STAVES
		var da := TAU / STAVES
		var sd := fposmod(0.13 + i * 0.618, 0.97)
		var c := OAK.lightened(0.13 * (_h(i, 0.4) - 0.5) * 2.0) if _h(i, 0.4) > 0.5 else OAK.darkened(0.26 * (0.5 - _h(i, 0.4)) * 2.0)
		var top := H + 0.0045 * (_h(i, 0.9) - 0.6)
		var out_ := 0.0016 * (_h(i, 0.7) - 0.5)   # (no two stand quite flush)
		var wide := da * 0.19
		var ys := [0.0, 0.0065, 0.09, 0.19, 0.30, 0.40, top - 0.011, top - 0.003]
		var in_ := [0.0075, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0052]
		_sheet(st, 7, 6, func(r: int, j: int) -> Array:
			var y: float = ys[r]
			var damp := 1.0 - 0.24 * smoothstep(0.42, 0.50, y) - 0.30 * smoothstep(0.05, 0.0, y)   # (beer has soaked into its rim, the tables into its foot)
			return [_round(a0 + da * float(fr[j]), rad(y) + out_ - float(in_[r]) - float(ease_in[j]), y), Color(c.r * damp, c.g * damp, c.b * damp, minf(worn[j], 0.25 if r == 0 or r == 7 else 1.0)),
					Vector2(y + i * 0.71, (float(fr[j]) - 0.5) * wide)], axis, sd)
		# its sawn end, rubbed round by a great many lips
		_sheet(st, 2, 6, func(r: int, j: int) -> Array:
			var deep: float = [0.0052, 0.010, WALL - 0.0045][r]
			return [_round(a0 + da * float(fr[j]), rad(H) + out_ - deep - float(ease_in[j]) * (1.0 if r == 0 else 0.4), top + [-0.003, 0.0, -0.0026][r]), Color(c.r * 1.06, c.g * 1.04, c.b, 1.0),
					Vector2(100.0 + (float(fr[j]) - 0.5) * wide, deep)], Vector3.UP, sd)
		# down its inside to under the ale (corner to corner with the sawn end: with fewer of them a slit was left between the two)
		_sheet(st, 1, 6, func(r: int, j: int) -> Array:
			var y: float = [top - 0.0026, ALE - 0.02][r]
			return [_round(a0 + da * float(fr[j]), rad(H) + out_ - (WALL - 0.0045 + float(ease_in[j]) * 0.4 if r == 0 else WALL), y), Color(c.r * 0.62, c.g * 0.58, c.b * 0.54, 1.0), Vector2(y + i * 0.71, (float(fr[j]) - 0.5) * wide)],
					func(p: Vector3) -> Vector3: return -p * Vector3(1, 0, 1), sd)
	# its bottom, let in between them
	_sheet(st, 1, 28, func(r: int, j: int) -> Array:
		return [_round(TAU * (j % 28) / 28.0, 0.2095 * r, 0.0045), Color(OAK.r * 0.5, OAK.g * 0.48, OAK.b * 0.46, 1.0), Vector2(cos(TAU * j / 28.0) * 0.2 * r, sin(TAU * j / 28.0) * 0.2 * r)], Vector3.DOWN, 0.4)


static func _band_at(y0: float, y1: float) -> Array:   # [how far off the wood, height]
	return [[-0.006, y0], [0.0045, y0 + 0.0002], [0.0088, y0 + 0.0030], [0.0088, y0 + 0.0072], [0.0062, y0 + 0.0102], [0.0062, y1 - 0.0102], [0.0088, y1 - 0.0072], [0.0088, y1 - 0.0030], [0.0045, y1 - 0.0002], [-0.006, y1]]


static func _bands(k: Dictionary) -> void:
	var st := FK.s(k, "ale_tin")
	for b in 2:
		var y0: float = [0.030, 0.383][b]
		var y1: float = [0.088, 0.436][b]
		var prof := _band_at(y0, y1)
		var along := [0.0]
		for i in range(1, prof.size()):
			along.append(float(along[i - 1]) + Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1])))
		_sheet(st, prof.size() - 1, 46, func(i: int, j: int) -> Array:
			var a := TAU * (j % 46) / 46.0
			var beat := 0.0007 * sin(a * 9.0 + b) * sin(a * 23.0) + 0.0005 * sin(a * 31.0 + i)
			return [_round(a, rad(prof[i][1]) + float(prof[i][0]) + (beat if i > 0 and i < prof.size() - 1 else 0.0), prof[i][1]), Color(TIN, 1.0 if i == 0 or i == prof.size() - 1 else 0.0), Vector2(TAU * j / 46.0 * 0.2, along[i])],
					func(p: Vector3) -> Vector3: return p * Vector3(1, 0, 1), 0.2 + 0.4 * b)
		# where its two ends lap: a plate over the join, two rivets in it; and rivets all the way round
		var ym := (y0 + y1) * 0.5
		var lap := 2.55 if b == 0 else 4.05
		var d := Vector3(cos(lap), 0, sin(lap))
		FK.chunk(st, d * (rad(ym) + 0.0068) + Vector3(0, ym, 0), Vector3(0.034, y1 - y0 - 0.021, 0.0052), 0.0016, Color(TIN.darkened(0.06), 0.0), Basis(Vector3.UP.cross(d), Vector3.UP, d), 0.6, 2)
		for s: float in [-1.0, 1.0]:
			_rivet(k, d * (rad(ym) + 0.0092) + Vector3(0, ym + s * 0.0095, 0), d, 0.0052, 7)
		for i in 11:
			var a := TAU * (i + 0.5) / 11.0 + 0.13 * b
			if absf(wrapf(a - lap, -PI, PI)) < 0.16 or (b == 1 and absf(wrapf(a, -PI, PI)) < 0.3):
				continue
			var o := Vector3(cos(a), 0, sin(a))
			_rivet(k, o * (rad(ym) + 0.0058) + Vector3(0, ym, 0), o, 0.0088)


# A rivet's head: domed, sat in the dish its hammering left.
static func _rivet(k: Dictionary, at: Vector3, d: Vector3, r: float, n := 8) -> void:
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	FK.into(FK.s(k, "ale_tin"), Transform3D(Basis(x, d, x.cross(d)), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 1.22, 0.0, Color(TIN.darkened(0.30), 1.0)], [r * 1.02, r * 0.10], [r * 0.90, r * 0.46, Color(TIN.lightened(0.10), 0.5)], [r * 0.52, r * 0.72], [0.0, r * 0.80]], n, 1.3))


# The way the handle runs, from the upper joint out, down and back in.
static func _bow() -> Array:
	return FW.smooth([Vector3(0.166, 0.4335, 0), Vector3(0.226, 0.4475, 0), Vector3(0.292, 0.4345, 0), Vector3(0.336, 0.3800, 0), Vector3(0.3465, 0.2980, 0), Vector3(0.328, 0.2100, 0), Vector3(0.281, 0.1360, 0), Vector3(0.196, 0.0880, 0)], 4)


# [middle, along, outward, half as wide, half as thick] at t 0..1 of the handle
static func _bow_at(pts: Array, t: float) -> Array:
	var m := pts.size() - 1
	var f := clampf(t, 0.0, 1.0) * m
	var i := mini(int(f), m - 1)
	var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], f - i)
	var q0: Vector3 = pts[maxi(i - 1, 0)]
	var q1: Vector3 = pts[mini(i + 2, m)]
	var d := (q1 - q0).normalized()
	var out := Vector3(d.y, -d.x, 0.0) * -1.0
	var ends := pow(absf(t * 2.0 - 1.0), 4.0)
	return [p, d, out, 0.0275 + 0.0095 * ends - 0.0025 * sin(PI * t), 0.0178 + 0.0045 * ends]


static func _bow_ring(e: Array, a: float, grow := 1.0, more := 0.0) -> Vector3:   # (a square with its corners well rubbed)
	var c := cos(a)
	var s := sin(a)
	var q := pow(pow(absf(c), 3.6) + pow(absf(s), 3.6), -1.0 / 3.6)
	return (e[0] as Vector3) + Vector3(0, 0, 1) * (c * q * (float(e[3]) * grow + more)) + (e[2] as Vector3) * (s * q * (float(e[4]) * grow + more))


static func _handle(k: Dictionary) -> void:
	var st := FK.s(k, "x_oak")
	var pts := _bow()
	var rows := 30
	var n := 16
	var c := OAK.darkened(0.10)
	var core := func(p: Vector3) -> Vector3: return p - Vector3(0.24, 0.27, 0.0)
	_sheet(st, rows, n, func(i: int, j: int) -> Array:
		var t := float(i) / rows
		var a := TAU * ((j % n) + 0.5) / n
		var e := _bow_at(pts, t)
		var held := smoothstep(0.24, 0.40, t) * (1.0 - smoothstep(0.62, 0.80, t))   # (dark and smooth where hands go)
		var corner := absf(sin(a * 2.0))
		return [_bow_ring(e, a), c.darkened(0.20 * held), Vector2(t * 0.62, TAU * j / n * 0.026)] if corner < 0.8 else [_bow_ring(e, a), Color(c.darkened(0.12 * held), 0.42), Vector2(t * 0.62, TAU * j / n * 0.026)],
				core, 0.55)
	# at each end: a plate on the staves, a collar round the wood with a pin through both, rivets at the plate's corners
	for end in 2:
		var y: float = [0.4365, 0.0905][end]
		var off: float = [0.0128, 0.0100][end]
		var half := Vector2(0.0465, 0.0385)
		var slope := atan2(rad(y - 0.02) - rad(y + 0.02), 0.04)
		var pb := Basis(Vector3.BACK, slope)
		var tin := FK.s(k, "ale_tin")
		FK.chunk(tin, Vector3(rad(y) + off - 0.004, y, 0), Vector3(0.0125, half.y * 2.0, half.x * 2.0), 0.0042, Color(TIN.darkened(0.03), 0.0), pb, 0.7 + 0.1 * end, 2)
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_rivet(k, Vector3(rad(y) + off - 0.004, y, 0) + pb * Vector3(0.0060, sy * (half.y - 0.0095), sz * (half.x - 0.0095)), pb.x, 0.0062, 7)
		var t0: float = [0.150, 0.865][end]
		var t1: float = [0.205, 0.810][end]
		var col := [[0.0, -0.002], [0.0, 0.0042], [0.14, 0.0058], [0.30, 0.0042], [0.70, 0.0042], [0.86, 0.0058], [1.0, 0.0042], [1.0, -0.002]]
		_sheet(tin, col.size() - 1, 20, func(i: int, j: int) -> Array:
			var e := _bow_at(pts, lerpf(t0, t1, col[i][0]))
			return [_bow_ring(e, TAU * (j % 20) / 20.0, 1.0, col[i][1]), Color(TIN, 0.6 if i == 0 or i == col.size() - 1 else 0.0), Vector2(TAU * j / 20.0 * 0.026, i * 0.006)], func(p: Vector3) -> Vector3: return p - (_bow_at(pts, (t0 + t1) * 0.5)[0] as Vector3), 0.35 + 0.2 * end)
		var mid := _bow_at(pts, (t0 + t1) * 0.5)
		for sz: float in [-1.0, 1.0]:
			_rivet(k, (mid[0] as Vector3) + Vector3(0, 0, sz * (float(mid[3]) + 0.0040)), Vector3(0, 0, sz), 0.0076)
	# a curl of pewter on its shoulder for the thumb
	var tongue := FW.smooth([Vector3(0.236, 0.4640, 0), Vector3(0.246, 0.4780, 0), Vector3(0.262, 0.4905, 0), Vector3(0.281, 0.4925, 0), Vector3(0.2885, 0.4835, 0), Vector3(0.2820, 0.4765, 0)], 3)
	FK.sweep(FK.s(k, "ale_tin"), tongue, range(tongue.size()).map(func(i: int) -> Vector2: return Vector2(0.0165 - 0.0045 * i / (tongue.size() - 1.0), 0.0036)), Color(TIN.lightened(0.05), 0.3), 10, 0.5, Vector3.BACK)


# How far the head has drawn back from the wall at this bearing.
static func _drawn(a: float) -> float:
	return smoothstep(0.62, 0.22, absf(wrapf(a - GAP, -PI, PI)))


# The head's skin: th a quarter turn at its middle's top, 0 at its widest, below that curling under.
static func skin(a: float, th: float) -> Vector3:
	var g := _drawn(a)
	var ro := lerpf(0.1615 + 0.0030 * sin(a * 3.0 + 1.0) + 0.0022 * sin(a * 7.0 + 2.0), 0.108 + 0.005 * sin(a * 9.0), g)
	var yb := lerpf(H + 0.0048 + 0.0022 * sin(a * 5.0 + 0.5), ALE + 0.0145, g)
	var r := ro * pow(maxf(cos(th), 0.0), 0.52) if th >= 0.0 else ro - 0.030 * (1.0 - cos(th))
	var y := yb + (H + TOP - yb) * pow(sin(th), 0.86) if th >= 0.0 else yb + lerpf(0.014, 0.0165, g) * sin(th)
	var up := maxf(sin(th), 0.0)
	var x := cos(a) * r
	var z := sin(a) * r
	# (a dome nobody measured: heaped up a little to one side, low swells, a dimple where a big one went)
	y += up * (0.0050 * sin(x * 21.0 + 0.6) * cos(z * 25.0 - 0.4) + 0.0032 * sin(x * 47.0 + z * 31.0) + 0.0040 * x / 0.15 - 0.0070 * exp(-Vector2(x + 0.052, z + 0.030).length_squared() / 0.00055))
	return Vector3(x, y, z)


static func skin_out(a: float, th: float) -> Vector3:
	var p := skin(a, th)
	var n := (skin(a + 0.02, th) - p).cross(skin(a, th + 0.02) - p)
	if n.length() < 1e-9:
		return Vector3.UP
	n = n.normalized()
	return n if n.dot(p - Vector3(0, H - 0.05, 0)) > 0.0 else -n


static func _head(k: Dictionary) -> void:
	k["@Foam"] = Vector3.ZERO
	var st := FK.s(k, "ale_head:Foam")
	var rows := 13
	var cols := 52
	_sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var a := TAU * (j % cols) / cols
		var f := float(i) / rows
		var th := lerpf(PI * 0.5, -1.15, pow(f, 0.86))
		return [skin(a, th), Color(CREAM, _drawn(a)), Vector2(float(j) / cols, f)], func(p: Vector3) -> Vector3: return p - Vector3(0, H - 0.05, 0), 0.3)
	# bubbles too big for the froth: a few on its back, more and more towards the rim, and a row of them on the ale where it is bare
	for i in 54:
		var a := i * 2.39996 + 0.35
		var th := lerpf(-0.10, 1.25, pow(_h(i, 0.31), 1.9))
		var r := 0.0034 + 0.0082 * pow(_h(i, 0.53), 2.8)
		var o := skin_out(a, th)
		_bubble(st, skin(a, th) - o * r * 0.30, o, r, 0.02 + 0.96 * _h(i, 0.77), i % 3 == 0)
	for i in 13:
		var a := GAP + lerpf(-0.50, 0.50, (i + 0.6 * _h(i, 0.2)) / 13.0)
		var r := 0.0032 + 0.0056 * pow(_h(i, 0.61), 2.0)
		var by_wall := i % 4 == 0
		var at := _round(a, 0.1515 - r if by_wall else 0.1130 + 0.010 * _h(i, 0.37) + 0.02 * absf(a - GAP), ALE)
		_bubble(st, at, Vector3.UP, r, 0.02 + 0.96 * _h(i, 0.87), i % 5 == 2, 12)


# Half a bubble standing on the foam at `at`, out along `o`. `live`: it swells and pops, over and over (1 + its number in the alpha).
static func _bubble(st: SurfaceTool, at: Vector3, o: Vector3, r: float, seed: float, live: bool, round_ := 8) -> void:
	var x := o.cross(Vector3.RIGHT if absf(o.x) < 0.8 else Vector3.UP).normalized()
	var z := x.cross(o)
	var n := maxi(10 if r > 0.0085 else 8, round_)
	var rows := 4 if r > 0.0085 else (3 if r > 0.0055 else 2)
	_sheet(st, rows, n, func(i: int, j: int) -> Array:
		var th := PI * 0.5 * i / rows
		var a := TAU * (j % n) / n
		var d := (x * cos(a) + z * sin(a)) * sin(th) * r + o * cos(th) * r * 0.92
		return [at + d, Color(d.x / BUBBLE + 0.5, d.y / BUBBLE + 0.5, d.z / BUBBLE + 0.5, 1.0 if live else 0.0), Vector2(a / TAU, float(i) / rows)], func(p: Vector3) -> Vector3: return p - at + o * r * 0.01, 1.0 + seed)


static func _ale(k: Dictionary) -> void:   # (only where the head has drawn back: the rest of it is never seen)
	_sheet(FK.s(k, "ale_head:Foam"), 4, 16, func(i: int, j: int) -> Array:
		var a := GAP + lerpf(-0.85, 0.85, j / 16.0)
		var r := lerpf(0.082, rad(H) - WALL + 0.001, i / 4.0)
		return [_round(a, r, ALE), Color(0.80, 0.43, 0.09), Vector2(r, a)], Vector3.UP, 3.2)


# ---- the skirt: the same sums as SPILL's in the shader, at its fullest, so its box is the right one and a still picture can be made of it

static func _path(d: float) -> Array:   # [out, up, how far outward the surface faces]
	var over := 0.0415
	var bend := 0.0160
	if d < over:
		return [lerpf(0.118, 0.1595, d / over), H - 0.003 + 0.005 * d / over, 0.0]
	var arc := (d - over) / bend
	if arc < PI * 0.5:
		return [0.1595 + sin(arc) * bend, H - 0.0140 + cos(arc) * bend, sin(arc)]
	var y := H - 0.0140 - (d - over - bend * PI * 0.5)
	return [rad(y) + 0.0020, y, 1.0]


static func _reach(a: float, t: float) -> float:
	var l := 0.0
	for e: Array in LOBES:
		var x := absf(wrapf(a - float(e[0]), -PI, PI)) / float(e[1])
		l = maxf(l, float(e[2]) * exp(-pow(x, 4.2)) * (1.0 - exp(-1.25 * maxf(t - float(e[3]), 0.0))))
	return LIP + l


static func _skirt(k: Dictionary) -> void:
	k["@Spill"] = Vector3.ZERO
	k["!Spill"] = true
	var rows := 14
	var cols := 84
	_sheet(FK.s(k, "ale_spill:Spill"), rows, cols, func(i: int, j: int) -> Array:
		var a := TAU * (j % cols) / cols
		var s := float(i) / rows
		var p := _path(s * _reach(a, 9.0))
		var thick := 0.026 * sqrt(maxf(1.0 - pow(s, 7.0), 0.0)) * lerpf(0.15, 1.0, smoothstep(0.0, 0.054, s * _reach(a, 9.0)))
		return [_round(a, float(p[0]) + thick * float(p[2]), float(p[1]) + thick * (1.0 - float(p[2]))), Color(CREAM, 0.0), Vector2(float(j) / cols, s)], func(p3: Vector3) -> Vector3: return p3 - Vector3(0, H - 0.1, 0), 2.3)


# ---------------------------------------------------------------- E

# Where the foam is t seconds into it (medieval_props.gd pose() lifts the tankard itself): it swells as it comes down again, runs, breaks up.
static func pour(acts: Dictionary, t: float) -> void:
	if not (acts.has("Foam") and acts.has("Spill")):
		return
	var on := t > 0.0 and t < TIME
	var rise := smoothstep(0.35, 1.5, t) * (1.0 - smoothstep(2.9, 4.9, t)) if on else 0.0
	var foam: MeshInstance3D = _mesh_of(acts["Foam"])
	if foam != null and on:
		_put(foam, "rise", rise)
	elif foam != null:
		_wear(foam, false)
	var out := on and t > 0.72
	(acts["Spill"] as Node3D).visible = out
	var spill: MeshInstance3D = _mesh_of(acts["Spill"])
	if spill != null and not out:
		_wear(spill, false)
	elif spill != null:
		_put(spill, "rise", rise)
		_put(spill, "go", t - 0.72)
		_put(spill, "melt", smoothstep(3.2, TIME - 0.12, t))


static func _mesh_of(n: Node) -> MeshInstance3D:
	for c in n.get_children():
		if c is MeshInstance3D and (c.has_meta("ale")):
			return c
	return null


# One of the numbers that move, in this copy's own materials (what it looks like, and the line round it when somebody aims at it).
static func _put(mi: MeshInstance3D, name: String, v: float) -> void:
	_wear(mi, true)
	(mi.material_override as ShaderMaterial).set_shader_parameter(name, v)
	(mi.get_meta("outline") as ShaderMaterial).set_shader_parameter(name, v)


# Its own two materials while it moves, the ones all tankards share while it doesn't.
static func _wear(mi: MeshInstance3D, own: bool) -> void:
	if mi.get_meta("own", false) == own:
		return
	if own and not mi.has_meta("mine"):
		mi.set_meta("mine", [mi.material_override.duplicate(), (mi.get_meta("outline") as Material).duplicate()])
		mi.set_meta("theirs", [mi.material_override, mi.get_meta("outline")])
	var two: Array = mi.get_meta("mine" if own else "theirs")
	if mi.material_overlay != null and mi.material_overlay == mi.get_meta("outline"):   # (somebody is aiming at it right now)
		mi.material_overlay = two[1]
	mi.material_override = two[0]
	mi.set_meta("outline", two[1])
	mi.set_meta("own", own)


# ---------------------------------------------------------------- the materials

static func material(bucket: String) -> Material:
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(_code(bucket))
		if bucket.ends_with("_line"):
			m.set_shader_parameter("grown", 0.02)
			m.set_shader_parameter("line_color", Color(1.0, 0.35, 0.1))
		_mats[bucket] = m
	return _mats[bucket]


static func materials() -> Array:   # (for fx_warmup.gd)
	return [material("ale_tin"), material("ale_head"), material("ale_spill")]


static func dress(mi: MeshInstance3D, bucket: String) -> void:
	if bucket == "ale_tin":
		mi.set_meta("clean", true)
		return
	mi.set_meta("ale", true)
	mi.set_meta("no_grime", true)
	mi.set_meta("outline", material(bucket + "_line"))   # (its shader moves it, so the line round it has to move the same way: player.gd _apply_outline)
	if bucket == "ale_spill":
		mi.set_meta("no_collide", true)


static func _code(bucket: String) -> String:
	if bucket == "ale_tin":
		return PEWTER.replace("NOISE", FS.NOISE)
	var spill := "spill" in bucket
	var list := []
	for e: Array in LOBES:
		list.append("vec4(%f, %f, %f, %f)" % e)
	var move := (SPILL.replace("LOBES", ", ".join(list)).replace("MANY", str(LOBES.size())).replace("LIP", str(LIP)) if spill else SWELL).replace("RIM", str(H)).replace("BUBBLE", str(BUBBLE))
	if bucket.ends_with("_line"):
		return LINE.replace("MOVE", move)
	return FROTH.replace("NOISE", FS.NOISE).replace("MOVE", move).replace("BUBBLE_", str(BUBBLE)).replace("SPILLED", "1" if spill else "0")


# What swells: the head, and every bubble on it with it. kind: the whole part of UV2.y (0 froth, 1 a bubble, 2 the skirt, 3 ale).
const SWELL := """
uniform float rise = 0.0;
varying float life;       // a live bubble: 0 new .. 1 about to pop
varying vec3 stick;       // where the froth's own pattern is taken from
varying float toe_;       // (the skirt: metres back from its toe)
vec3 swell(vec3 p) {
	float r = length(p.xz);
	float up = smoothstep(RIM - 0.045, RIM + 0.02, p.y);
	p.y += (0.0008 * sin(TIME * 0.7 + p.x * 23.0) * cos(TIME * 0.53 + p.z * 19.0) + rise * 0.030 * exp(-pow(r / 0.150, 4.0)) + rise * 0.006) * up;
	p.xz *= 1.0 + rise * 0.055 * up;
	return p;
}
void vertex() {
	float kind = floor(UV2.y + 0.0005);
	life = 0.0;
	toe_ = 1.0;
	stick = VERTEX;
	if (kind > 0.5 && kind < 1.5) {
		vec3 off = (COLOR.rgb - 0.5) * BUBBLE;
		float s = fract(UV2.y);
		float size = 1.0;
		if (COLOR.a > 0.5) {
			// swells for most of its time, thin at the last, pops at once, and its place stays empty a moment
			life = fract(TIME * (0.055 + 0.075 * fract(s * 7.3)) + s * 13.7);
			size = 0.12 + 0.98 * smoothstep(0.0, 0.72, life);
			size *= life < 0.90 ? 1.0 : 0.0;
		}
		VERTEX = swell(VERTEX - off) + off * size;
	} else if (kind < 2.5) {
		VERTEX = swell(VERTEX);
	}
}
"""

# What runs over. `go`: seconds since it began, melt: 0 whole .. 1 all gone. The path, the reach and the thickness as _path(), _reach() and _skirt() up there.
const SPILL := """
uniform float rise = 0.0;
uniform float go = 9.0;
uniform float melt = 0.0;
varying float life;
varying vec3 stick;
varying float toe_;
const vec4 lobes[MANY] = vec4[](LOBES);
float wall(float y) { return mix(0.212, 0.172, pow(clamp(y / RIM, 0.0, 1.0), 0.8)); }
float reach(float a) {
	float l = 0.0;
	for (int i = 0; i < MANY; i++) {
		float x = abs(mod(a - lobes[i].x + 3.14159265, 6.2831853) - 3.14159265) / lobes[i].y;
		l = max(l, lobes[i].z * exp(-pow(max(x, 0.0), 4.2)) * (1.0 - exp(-1.25 * max(go - lobes[i].w, 0.0))));
	}
	return LIP * smoothstep(-0.25, 0.75, go) + l;
}
vec3 lie(float a, float s) {
	float len = reach(a);
	float d = s * len;
	float over = 0.0415;
	float bend = 0.0160;
	float arc = clamp((d - over) / bend, 0.0, 1.5707963);
	float down = max(d - over - bend * 1.5707963, 0.0);
	float y = arc > 0.0 ? RIM - 0.0140 + cos(arc) * bend - down : RIM - 0.003 + 0.005 * d / over;
	float r = arc > 0.0 ? 0.1595 + sin(arc) * bend : mix(0.118, 0.1595, d / over);
	r = mix(r, wall(y) + 0.0020, smoothstep(0.0, 0.006, down));
	float face = sin(arc);
	float toe = (1.0 - s) * len;     // (metres back from its toe)
	// thick and round at the toe, thinner where it has run past, lumpy all over; it sinks away as it breaks up
	float th = 0.0285 * sqrt(max(1.0 - pow(max(s, 0.0), 7.0), 0.0)) * (0.66 + 0.34 * exp(-toe * 13.0)) * smoothstep(0.0, 0.6, go);
	th *= 1.0 + 0.16 * sin(a * 13.0 + toe * 46.0) * sin(toe * 71.0 - a * 5.0) + 0.09 * sin(a * 29.0 - toe * 90.0);
	th *= mix(0.15, 1.0, smoothstep(0.0, 0.054, d));     // (it comes out of the head without a step)
	th *= 1.0 - 0.72 * melt;
	th -= 0.0035 * smoothstep(0.80, 1.0, melt);
	float hump = 0.012 * rise * (1.0 - face);
	return vec3(cos(a) * (r + th * face), y + th * (1.0 - face) + hump, sin(a) * (r + th * face));
}
void vertex() {
	float a = UV.x * 6.2831853;
	life = 0.0;
	vec3 p = lie(a, UV.y);
	vec3 pa = lie(a + 0.02, UV.y);
	vec3 ps = lie(a, UV.y + (UV.y < 0.5 ? 0.012 : -0.012));
	vec3 n = cross(pa - p, ps - p) * (UV.y < 0.5 ? 1.0 : -1.0);
	n = dot(n, n) > 1e-16 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	NORMAL = dot(n, p - vec3(0.0, RIM - 0.16, 0.0)) < 0.0 ? -n : n;
	VERTEX = p;
	toe_ = (1.0 - UV.y) * reach(a);
	stick = p + vec3(0.0, 0.17 * (1.0 - exp(-1.25 * max(go, 0.0))) + 0.006 * go, 0.0);   // (the froth goes down with it, all of it at one pace: a pace of its own for each sheet would drag the bubbles out at their sides)
}
"""

# The line round it when somebody aims at it (player.gd _set_hover).
const LINE := """
shader_type spatial;
render_mode unshaded, cull_front;
uniform float grown = 0.02;
uniform vec3 line_color : source_color = vec3(1.0, 0.35, 0.1);
MOVE
void fragment() {
	ALBEDO = line_color;
	if (life < -9.0) { discard; }
}
"""

const FROTH := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
varying vec3 ln;
NOISE
MOVE
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
vec3 h33(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// round bubbles, up to `size` across and no two alike, each drifting a little in its place; `full`: how many of the places hold one. xyz the
// way to the middle of the nearest (1 long at its edge), w how far inside it (1 its middle, 0 its edge, less: between them)
vec4 packed(vec3 p, float size, float full, out float own) {
	vec3 q = p / size;
	vec3 i = floor(q);
	float b = -9.0;
	vec3 to = vec3(0.0);
	own = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 c = floor(i + vec3(float(x), float(y), float(z)) + 0.5);
				vec3 h = h33(c);
				vec3 d = c + 0.5 + 0.30 * sin(h * 6.2831853 + TIME * (0.10 + 0.22 * h.zxy)) - q;
				float r = h.y < full ? mix(0.30, 0.66, fract(h.x * 7.0 + h.z * 3.0)) : 0.05;
				float in_ = 1.0 - length(d) / r;
				if (in_ > b) { b = in_; to = d / r; own = h.x; }
			}
		}
	}
	return vec4(to, b);
}
float room(vec3 rv) {     // (something bright for a wet film to show)
	float up = smoothstep(-0.1, 0.6, rv.y);
	float az = atan(rv.x, rv.z);
	return 0.35 + 0.5 * up + 0.9 * exp(-pow(abs((az + 0.75) / 0.2), 2.0)) * smoothstep(0.0, 0.3, rv.y) + 0.5 * exp(-pow(abs((az - 1.9) / 0.26), 2.0)) * smoothstep(0.0, 0.3, rv.y);
}
void fragment() {
	float kind = floor(UV2.y + 0.0005);
	float sd = fract(UV2.y + 0.0005) * 57.0;
	float w = length(fwidth(stick));
	mat3 to_view = mat3(VIEW_MATRIX * MODEL_MATRIX);
	vec3 n = NORMAL;
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 col = vec3(0.925, 0.88, 0.775);
	float rough = 0.86;
	float spec = 0.22;
	vec3 glow = vec3(0.0);
	float o1;
	float o2;
	float o3;
	float edge = 0.0;
	if (kind < 0.5) { edge = smoothstep(0.55, 0.95, UV.y); }
	// three sizes of bubbles in a cream too fine to see: the coarse ones gather in patches, and at the rim
	float patch_ = clamp(smoothstep(0.42, 0.70, n3(stick * 15.0 + 4.0)) + 0.55 * edge, 0.0, 1.0);
	float some = clamp(smoothstep(0.30, 0.65, n3(stick * 33.0 + 9.0)) + 0.40 * edge, 0.0, 1.0);
	vec4 big = packed(stick, 0.0250, 0.10 + 0.62 * patch_, o1);
	vec4 mid = packed(stick + 3.1, 0.0120, 0.30 + 0.60 * some, o2);
	vec4 fine = packed(stick + 7.7, 0.0056, 0.95, o3);
	float k1 = seen(40.0, w);
	float k2 = seen(84.0, w);
	float k3 = seen(180.0, w);
	float in1 = smoothstep(0.0, 0.10, big.w) * k1;
	float in2 = smoothstep(0.0, 0.14, mid.w) * k2 * (1.0 - in1);
	float in3 = smoothstep(0.0, 0.22, fine.w) * k3 * (1.0 - in1) * (1.0 - in2);
	if (kind < 0.5 || kind > 1.5 && kind < 2.5) {
		// each bubble's skin bulges: lean the surface away from its middle, within the surface
		vec3 lean = -(big.xyz * 0.85 * in1 + mid.xyz * 0.75 * in2 + fine.xyz * 0.42 * in3);
		lean = to_view * lean;
		lean -= n * dot(lean, n);
		n = normalize(n + lean);
		// a soft shade in the dip round each, the film a touch clearer in its middle, its edge catching the light
		float dip = exp(-pow(abs((big.w + 0.05) / 0.11), 2.0)) * k1 * 0.75;
		dip = max(dip, exp(-pow(abs((mid.w + 0.05) / 0.15), 2.0)) * k2 * (1.0 - in1) * 0.62);
		dip = max(dip, (1.0 - smoothstep(-0.05, 0.30, fine.w)) * k3 * (1.0 - in1) * (1.0 - in2) * 0.34);
		col = mix(col, vec3(0.80, 0.655, 0.44), dip * 0.62);
		float clear_ = smoothstep(0.25, 0.9, big.w) * in1 * 0.55 + smoothstep(0.3, 0.9, mid.w) * in2 * 0.34;
		col = mix(col, vec3(0.90, 0.815, 0.63), clear_);
		col *= 0.965 + 0.035 * o2;
		col = mix(col, vec3(0.915, 0.83, 0.65), 0.34 * smoothstep(0.35, 0.75, fb(stick * 9.0 + 2.0)));    // (older and drier here and there)
		if (kind < 0.5) { col = mix(col, vec3(0.82, 0.62, 0.34), smoothstep(0.80, 1.0, UV.y) * mix(0.45, 0.85, COLOR.a)); }   // (ale soaks up into its foot)
		if (kind > 1.5) { col = mix(col, vec3(0.86, 0.70, 0.45), 0.32 * smoothstep(0.022, 0.0, toe_)); }
		// light goes into it and comes out again all over
		glow = col * vec3(0.105, 0.088, 0.060) * (0.65 + 0.35 * (1.0 - facing));
		spec = 0.16 + 0.26 * in1 + 0.14 * in2;
		rough = 0.84 - 0.46 * in1 - 0.22 * in2;
	} else if (kind < 1.5) {
		// one big bubble: a wet film, thin on its crown and thinning, foam seen through it
		vec3 off = (COLOR.rgb - 0.5) * BUBBLE_;
		float thin = COLOR.a > 0.5 ? smoothstep(0.55, 0.90, life) : 0.35;
		vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz);
		float rimmed = pow(1.0 - facing, 2.2);
		col = mix(vec3(0.925, 0.865, 0.735), vec3(0.86, 0.75, 0.55), thin * facing);
		col = mix(col, vec3(0.97, 0.945, 0.88), clamp(rimmed * 1.1, 0.0, 1.0));
		col = mix(col, vec3(0.83, 0.70, 0.49), smoothstep(0.80, 1.0, UV.y) * 0.45);    // (where it stands in the froth)
		col += 0.09 * (room(rv) - 0.75);
		glow = col * 0.10;
		rough = 0.16;
		spec = 0.55;
	} else {
		// ale: clear amber, dark where you look down into it, light at its edge; the smallest bubbles coming up through it
		float r = UV.x;
		float a = UV.y;
		vec2 rip = vec2(sin(r * 95.0 + TIME * 0.9 + a * 4.0), cos(r * 61.0 - TIME * 0.7 + a * 11.0));
		n = normalize(n + to_view * vec3(rip.x * 0.020, 0.0, rip.y * 0.020));
		float bank = smoothstep(0.128, 0.1515, r);
		col = mix(vec3(0.31, 0.105, 0.012), vec3(0.89, 0.52, 0.105), clamp(0.10 + 0.66 * bank + 0.30 * (1.0 - facing), 0.0, 1.0));
		vec2 g = vec2(r * 150.0, a * 0.13 * 150.0);
		vec2 gi = floor(g);
		float hb = h3(vec3(gi, 5.0));
		float up = fract(TIME * (0.12 + 0.2 * hb) + hb * 7.0);
		vec2 gd = fract(g) - 0.5 - 0.22 * (vec2(h3(vec3(gi, 8.0)), h3(vec3(gi, 9.0))) - 0.5);
		float bead = step(0.62, hb) * (1.0 - smoothstep(0.10 + 0.14 * up, 0.16 + 0.16 * up, length(gd))) * up * seen(150.0, w);
		col = mix(col, vec3(0.99, 0.80, 0.42), bead * 0.75);
		col = mix(col, vec3(0.96, 0.86, 0.62), (1.0 - smoothstep(0.0018, 0.0042, abs(0.1512 - r))) * 0.7);    // (a line of the finest froth along the wood)
		vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz);
		float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0);
		col += room(rv) * 0.55 * fres;
		glow = vec3(0.62, 0.27, 0.035) * (0.05 + 0.20 * bank);
		rough = 0.05;
		spec = 0.5;
	}
#if SPILLED
	// it breaks up: the bubbles go one by one, the big ones first, and leave lace
	float stay = 0.24 * o2 + 0.52 * n3(stick * 30.0 + 1.0) + 0.20 * n3(stick * 85.0 + 3.0) + 0.16 * UV.y - 0.10 * max(in1, in2);
	if (stay < melt * 0.98 - 0.02) { discard; }
#endif
	NORMAL = n;
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(1.6));
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

# Pewter worked by hand (u, v metres along and across; UV2.y over 1 a rivet's head; alpha: how much dirt has gathered there).
const PEWTER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow(abs((az - 1.9) / (0.22 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.60, 1.0, up) - 0.20 * hor + 0.50 * win;
}
// the marks of the hammer: xyz the lean its blow left here, w the crease between two
vec4 blows(vec3 p, float size, float sd) {
	vec3 q = p / size;
	vec3 i = floor(q);
	float b = 9.0;
	float n = 9.0;
	vec3 to = vec3(0.0);
	vec3 tilt = vec3(0.0);
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 c = floor(i + vec3(float(x), float(y), float(z)) + 0.5);
				vec3 h = vec3(h3(c + sd), h3(c + sd + 11.0), h3(c + sd + 23.0));
				vec3 d = c + 0.15 + 0.7 * h - q;
				float l = dot(d, d);
				if (l < b) { n = b; b = l; to = d; tilt = h - 0.5; } else if (l < n) { n = l; }
			}
		}
	}
	return vec4(to * 0.55 + tilt * 0.35, sqrt(n) - sqrt(b));
}
void fragment() {
	float w = length(fwidth(lp));
	float head = step(1.0, UV2.y);
	float sd = floor(fract(UV2.y) * 57.0);
	mat3 to_view = mat3(VIEW_MATRIX * MODEL_MATRIX);
	float k = seen(109.0, w);
	vec4 bl = blows(lp, mix(0.0092, 0.0070, head), sd);
	vec3 n = NORMAL;
	vec3 lean = to_view * bl.xyz * 0.30 * k * (1.0 - 0.65 * head);
	lean -= n * dot(lean, n);
	n = normalize(n + lean);
	float mot = fb(lp * 19.0 + sd);
	float old = fb(lp * 41.0 + sd + 7.0);
	float scr = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec3 d = normalize(vec3(sin(fi * 2.4 + 1.0), 0.45 * cos(fi * 1.7), cos(fi * 2.4 + 1.0)));
		float across = dot(lp, d) + 0.004 * sin(dot(lp, d.zxy) * 21.0 + fi);
		scr = max(scr, (1.0 - smoothstep(0.012, 0.03 + w * 20.0, abs(fract(across * 37.0 + fi * 0.37) - 0.5))) * smoothstep(0.66, 0.74, n3(lp * 31.0 + fi * 5.0)));
	}
	scr *= seen(130.0, w);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz);
	vec3 col = COLOR.rgb;
	col *= 0.80 + 0.24 * mot;
	col *= mix(1.0, room(rv, 0.20 + 0.25 * mot), 0.80);
	// tarnish: brown-gray in the creases, in blotches, thick where the plate meets the wood
	float dirt = clamp((1.0 - smoothstep(0.0, 0.30, bl.w)) * 0.13 * k + smoothstep(0.52, 0.74, old) * 0.42 + COLOR.a * 0.62, 0.0, 1.0);
	col = mix(col, col * vec3(0.52, 0.47, 0.41), dirt);
	col = mix(col, col + 0.09, scr * (1.0 - dirt));
	NORMAL = n;
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	METALLIC = 0.28 * (1.0 - 0.6 * dirt);
	ROUGHNESS = clamp(0.31 + 0.20 * mot + 0.24 * dirt - 0.05 * scr, 0.05, 1.0);
	SPECULAR = 0.6;
}
"""
