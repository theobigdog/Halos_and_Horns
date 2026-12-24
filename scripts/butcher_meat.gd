# The Hellish Butcher Shop's meat, at the finish of the kitchen's food (Ted, Dec 23: the meat in the displays did not match the
# rest). butcher_shop_inside.gd puts it in the case, the two windows and the smokehouse. Each function draws one thing into the
# "x_" buckets of k (fine_kit.gd: read its header) at the transform xf. All of it is behind glass or on a hook, so an underside
# that lies on its tray is left out: the shop has 60,000 triangles for everything (tests/test_models.gd).
# No runs or drips of blood (Ted's rule).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FF = preload("res://scripts/fine_food.gd")

const LEAN := Color(0.76, 0.17, 0.16)
const PORK := Color(0.88, 0.45, 0.42)
const FRESH := Color(0.83, 0.47, 0.4, 0.0)       # sausages: a fresh banger, a smoked one, a pale one, a black one
const SMOKED := Color(0.52, 0.13, 0.07, 1.0)
const PALE := Color(0.88, 0.68, 0.54, 0.0)
const DARK := Color(0.24, 0.1, 0.09, 1.0)
const PIG := Color(0.94, 0.61, 0.58, 0.0)
const TWINE := Color(0.86, 0.78, 0.6, 0.0)
const HORN := Color(0.86, 0.1, 0.06, 0.9)
const HORN_ROOT := Color(0.28, 0.03, 0.03, 0.9)


# ---------------------------------------------------------------- shapes

# One smooth skin over rings: [middle, across, up, half width, half height, colour, v (UV.y)] each; u once round. A ring of no
# size closes an end.
static func _skin(st: SurfaceTool, rings: Array, n: int, seed := 0.0) -> void:
	var r0: Array = rings[0]
	var flip := (r0[1] as Vector3).cross(r0[2]).dot((rings[1][0] as Vector3) - r0[0]) < 0.0
	FK.sheet(st, rings.size() - 1, n, func(i: int, j: int) -> Array:
		var r: Array = rings[i]
		var a := TAU * (j % n) / n
		return [(r[0] as Vector3) + (r[1] as Vector3) * cos(a) * float(r[3]) + (r[2] as Vector3) * sin(a) * float(r[4]), r[5], Vector2(float(j) / n, r[6])], flip, seed)


# The same along a path: rad[i] a number or Vector2 (half width along `side`, half depth), col a Color or one a point, vs its UV.y.
static func _along(st: SurfaceTool, pts: Array, rad: Array, col, n: int, seed := 0.0, side := Vector3(0, 0, 1), vs := []) -> void:
	var m := pts.size()
	var rings := []
	var sd := side
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.02:
			sd = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		var r: Vector2 = rad[i] if rad[i] is Vector2 else Vector2(rad[i], rad[i])
		rings.append([pts[i], sd, t.cross(sd), r.x, r.y, col[i] if col is Array else col, vs[i] if vs.size() > 0 else float(i) / (m - 1)])
	_skin(st, rings, n, seed)


# A flat face over a closed outline (corners [[place, UV], ...]), its rings at the shares fs of the way out from `mid` (the first
# 1, the last 0), alphas[i] each ring's alpha, facing out.
static func _face(st: SurfaceTool, edge: Array, mid: Array, fs: Array, alphas: Array, col: Color, out: Vector3, seed := 0.0, dome := 0.0) -> void:
	FK.grp(st, seed)
	var n := edge.size()
	var at := func(i: int, j: int) -> Array:
		var e: Array = edge[j % n]
		var f: float = fs[i]
		return [(mid[0] as Vector3).lerp(e[0], f) + out * dome * (1.0 - f * f), Color(col.r, col.g, col.b, alphas[i]), (mid[1] as Vector2).lerp(e[1], f)]
	for i in fs.size() - 1:
		for j in n:
			if float(fs[i + 1]) < 0.0001:
				FK.tri(st, at.call(i, j), at.call(i, j + 1), at.call(i + 1, j), out)
			else:
				FK.quad(st, at.call(i, j), at.call(i, j + 1), at.call(i + 1, j + 1), at.call(i + 1, j), out)


# A small curved horn standing on `base`: root dark, tip bright, its rings growing closer to the tip.
static func horn(st: SurfaceTool, base: Vector3, dir: Vector3, curl: Vector3, ln: float, r: float, tip: Color, root: Color, rings := 6, sides := 7) -> void:
	var pts := [base - dir.normalized() * r * 0.4]
	var rad := [r * 0.94]
	var cols := [root]
	var p := base
	var d := dir.normalized()
	for i in rings:
		var f := float(i) / (rings - 1)
		pts.append(p)
		rad.append(r * (1.0 - f) if i < rings - 1 else 0.0)
		cols.append(root.lerp(tip, smoothstep(0.05, 0.6, f)))
		p += d * ln / (rings - 1)
		d = (d + curl.normalized() * 1.5 / rings).normalized()
	_along(st, pts, rad, cols, sides, 0.2)


# ---------------------------------------------------------------- sausages

# Links in a string: `twists` the places where they are twisted off (one more than there are links); r their thickness. Each is
# plump, a little bowed (away from the loop's middle, or by `bow`), and drawn in at its ends.
static func links(k: Dictionary, twists: Array, r: float, col: Color, seed := 0.0, side := Vector3(0, 0, 1), bow := Vector3.ZERO, sides := 7) -> void:
	var n := twists.size() - 1
	var mid := Vector3.ZERO
	for p: Vector3 in twists:
		mid += p / float(n + 1)
	var pts := []
	var rad := []
	var vs := []
	for i in n:
		var a: Vector3 = twists[i]
		var b: Vector3 = twists[i + 1]
		var o := bow if n == 1 or bow != Vector3.ZERO else ((a + b) * 0.5 - mid).normalized() * a.distance_to(b) * 0.05
		for q in 5:
			var t: float = [0.0, 0.1, 0.34, 0.66, 0.9][q]
			pts.append(a.lerp(b, t) + o * 4.0 * t * (1.0 - t))
			rad.append(r * [0.2, 0.8, 1.0, 1.0, 0.8][q] * (1.0 + 0.05 * sin(i * 2.3 + seed * 9.0)))
			vs.append(i + t)
	pts.append(twists[n])
	rad.append(0.0)
	vs.append(float(n))
	rad[0] = 0.0
	_along(FK.s(k, "x_sausage"), pts, rad, col, sides, seed, side, vs)


# Where the twists of a string of n links, each ln long, come when its two ends hang on one hook at `top`: a drop, `wide` to
# each side, turned by yaw.
static func drop(top: Vector3, n: int, ln: float, wide: float, yaw := 0.0) -> Array:
	var path := func(t: float, h: float) -> Vector3:
		return Vector3(wide * sin(TAU * t) * pow(maxf(sin(PI * t), 0.0), 0.7), -h * 0.5 * (1.0 - cos(TAU * t)), 0.0)
	var h := n * ln * 0.45
	var run := []
	var m := 96
	for tries in 6:
		run = [0.0]
		for i in m:
			run.append(float(run[i]) + (path.call(float(i) / m, h) as Vector3).distance_to(path.call(float(i + 1) / m, h)))
		h *= n * ln / float(run[m])
	var out := []
	var q := 0
	for i in n + 1:
		var want := float(run[m]) * i / n
		while q < m - 1 and float(run[q + 1]) < want:
			q += 1
		var t := (q + clampf((want - float(run[q])) / maxf(float(run[q + 1]) - float(run[q]), 0.0001), 0.0, 1.0)) / m
		out.append(top + Basis(Vector3.UP, yaw) * ((path.call(t, h) as Vector3) + Vector3(0, 0, 0.007 * sin(i * 2.1 + yaw * 7.0) * (1.0 if i > 0 and i < n else 0.0))))
	return out


# ---------------------------------------------------------------- hams

# A leg of ham on its string, hanging from the hook at xf's origin: ln long from the hock's end to its foot, r thick. kind "raw"
# (pink, its rind scored), "cooked" (glazed, a clove in every other diamond) or "net" (cured whole, in a string net). `cut`: its
# foot sawn off slantwise, the lean, the fat and the bone facing +z. string 0: none, for one that lies on a tray.
static func leg(k: Dictionary, xf: Transform3D, kind: String, ln: float, r: float, seed := 0.1, cut := true, n := 20, string := 0.07) -> void:
	var col: Color = {"raw": Color(0.94, 0.53, 0.5), "cooked": Color(0.62, 0.3, 0.12), "net": Color(0.5, 0.19, 0.11)}[kind]
	var prof := [[0.82, 0.0], [0.96, 0.07], [1.0, 0.21], [0.96, 0.37], [0.82, 0.53], [0.6, 0.69], [0.42, 0.82], [0.32, 0.92], [0.31, 0.97], [0.13, 1.0]]
	if not cut:
		prof = [[0.0, 0.0], [0.46, 0.012], [0.78, 0.06], [0.95, 0.16], [1.0, 0.29], [0.94, 0.43], [0.78, 0.58], [0.56, 0.73], [0.39, 0.86], [0.31, 0.95], [0.29, 0.985], [0.0, 1.0]]
	var bone := kind != "net"
	var body := ln * (0.86 if bone else 1.0)
	var drop_y := -string - ln
	var slope := 0.8
	var at := func(rr: float, v: float, a: float) -> Vector3:
		var lump := 1.0 + 0.03 * sin(a * 3.0 + v * 4.0 + seed * 9.0) + 0.025 * sin(a * 2.0 - v * 7.0 + seed * 5.0)
		var z := sin(a) * rr * lump * r * 0.84
		var y := drop_y + v * body + (slope * z * (1.0 - smoothstep(0.0, 0.42, v)) if cut else 0.0)
		return Vector3(cos(a) * rr * lump * r + r * 0.2 * sin(PI * v) * (1.0 - 0.3 * v), y, z)
	FK.place(k, xf, func(kk: Dictionary) -> void:
		FK.sheet(FK.s(kk, "x_net" if kind == "net" else "x_gammon"), prof.size() - 1, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var v: float = prof[i][1]
			# (the rind stops short of the cut and runs out round the hock; the net goes all over)
			var rind := 1.0 if kind == "net" else (1.0 - smoothstep(0.7, 0.8, v + 0.03 * sin(a * 4.0))) * smoothstep(-0.95, -0.55, cos(a + 0.5))
			return [at.call(float(prof[i][0]), v, a), Color(col.r, col.g, col.b, rind), Vector2(float(j) / n, v)], true, seed)
		if cut:
			var edge := []
			for j in n:
				var a := TAU * j / n
				edge.append([at.call(0.82, 0.0, a), Vector2(cos(a), sin(a))])
			var out := Vector3(0, -1, slope).normalized()
			var face := Color(0.8, 0.24, 0.23) if kind == "raw" else Color(0.9, 0.5, 0.46)
			_face(FK.s(kk, "x_meat"), edge, [at.call(0.0, 0.0, 0.0), Vector2.ZERO], [1.0, 0.9, 0.62, 0.0], [0.0, 0.42, 1.0, 1.0], face, out, seed, r * 0.05)
			var xb := out.cross(Vector3.RIGHT).normalized()
			FK.into(FK.s(kk, "x_bone"), Transform3D(Basis(Vector3.RIGHT, out, Vector3.RIGHT.cross(out)), (at.call(0.0, 0.0, 0.0) as Vector3) + out * r * 0.045 + xb * r * 0.16 - Vector3(r * 0.14, 0, 0)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[r * 0.16, -0.012, FF.BONE], [r * 0.15, 0.005], [r * 0.09, 0.006, null, true], [0.0, 0.001, Color(0.62, 0.27, 0.22)]], 10, seed))
		if bone:   # its shank, knuckled at the end
			FK.into(FK.s(kk, "x_bone"), Transform3D(Basis(), Vector3(r * 0.01, -string, 0)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[r * 0.17, -ln * 0.16, FF.BONE], [r * 0.14, -ln * 0.09], [r * 0.16, -ln * 0.05], [r * 0.24, -ln * 0.022], [r * 0.21, 0.0], [0.0, 0.002]], 10, seed, func(v: float, a: float) -> float: return 1.0 + 0.24 * cos(a * 2.0) * smoothstep(0.45, 0.75, v)))
		if string <= 0.0:
			return
		var ty := -string - ln * (0.075 if bone else 0.055)
		var tr := r * (0.165 if bone else 0.33)
		var tw := FK.s(kk, "x_moist")
		FK.into(tw, Transform3D(Basis(Vector3.FORWARD, 0.06), Vector3(0, ty, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[tr * 0.9, -0.009, TWINE], [tr * 1.05 + 0.004, -0.004], [tr * 1.05 + 0.004, 0.004], [tr * 0.9, 0.009]], 10, seed))
		for s: float in [-1.0, 1.0]:
			_along(tw, [Vector3(s * tr * 0.95, ty, 0), Vector3(s * tr * 0.8, lerpf(ty, 0.0, 0.5), 0), Vector3(0, 0.004, 0)], [0.0035, 0.0032, 0.0032], TWINE, 4, seed))


# A slice off a ham (or any round of meat), its foot on xf's origin, lying flat: 2 r across, h thick, fat round its rim.
static func round_slice(k: Dictionary, xf: Transform3D, r: float, h: float, col: Color, seed := 0.3, n := 20) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var edge := []
		for j in n:
			var a := TAU * j / n
			var g := r * (1.0 + 0.05 * sin(a * 2.0 + seed * 9.0) + 0.025 * sin(a * 3.0 + seed))
			edge.append([Vector3(cos(a) * g, h, sin(a) * g * 0.86), Vector2(cos(a), sin(a))])
		var st := FK.s(kk, "x_meat")
		_face(st, edge, [Vector3(0, h, 0), Vector2.ZERO], [1.0, 0.88, 0.0], [0.0, 0.6, 1.0], col, Vector3.UP, seed)
		_rim(st, edge, h, col, seed))


# The side of a cut piece: down from its face's outline `edge` by h, a little fuller half way, all fat (alpha 0) or alphas[j].
static func _rim(st: SurfaceTool, edge: Array, h: float, col: Color, seed := 0.0, alphas := []) -> void:
	var n := edge.size()
	FK.sheet(st, 2, n, func(i: int, j: int) -> Array:
		var p: Vector3 = edge[j % n][0]
		var out := 1.0 + [0.0, 0.03, 0.0][i] as float
		var a: float = alphas[j % n] if alphas.size() > 0 else 0.0
		return [Vector3(p.x * out, p.y - h * float(i) * 0.5, p.z * out), Color(col.r, col.g, col.b, a), Vector2(float(j) / n * 14.0 - 7.0, float(i) - 1.0)], false, seed)


# A side of bacon hanging from the hook at xf's origin: streaky in front and behind, its rind down one side (-x).
static func flitch(k: Dictionary, xf: Transform3D, w := 0.25, h := 0.5, th := 0.055, seed := 0.2) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var n := 14
		var rows := [[0.0, 0.0], [0.012, 0.62], [0.06, 0.9], [0.3, 1.0], [0.62, 0.97], [0.93, 0.93], [0.985, 0.8], [1.0, 0.0]]
		FK.sheet(FK.s(kk, "x_meat"), rows.size() - 1, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var y := -float(rows[i][0]) * h
			var g: float = rows[i][1]
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.4) * w * 0.5 * g
			var z := signf(sin(a)) * pow(absf(sin(a)), 0.7) * th * 0.5 * minf(g * 1.1, 1.0)
			z += 0.014 * sin(y * 11.0 + seed * 9.0) + 0.05 * x * sin(y * 5.0)
			x += 0.012 * sin(y * 13.0 + seed * 20.0)
			var back := cos(a) < -0.8
			return [Vector3(x, y, z), Color(0.5, 0.26, 0.12, 0.1) if back else Color(0.8, 0.26, 0.23, 0.5), Vector2(x * 2.2, y * 15.0)], false, seed)
		var tw := FK.s(kk, "x_moist")
		_along(tw, [Vector3(-0.012, -0.035, 0.03), Vector3(-0.004, 0.012, 0.004), Vector3(0.008, -0.035, -0.03)], [0.0035, 0.0035, 0.0035], TWINE, 4, seed))


# ---------------------------------------------------------------- cuts on a tray

# A T-bone lying flat: w x d, h thick (fine_food.gd's steak, without the side it lies on).
static func tbone(k: Dictionary, xf: Transform3D, w: float, d: float, h: float, seed := 0.17, n := 26) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var rings := [0.0, 0.62, 0.92, 1.0]
		FK.sheet(FK.s(kk, "x_steak"), 3, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var f: float = rings[i]
			var g := FF._chop(a) * f * 0.985
			var x := cos(a) * g
			var z := sin(a) * g
			return [Vector3(x * w * 0.5, h * (1.0 - 0.09 * pow(f, 8.0)), z * d * 0.5), Color(LEAN.r, LEAN.g, LEAN.b, 1.0 - f), Vector2(x, z)], false, seed)
		FK.sheet(FK.s(kk, "x_meat"), 2, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var g := FF._chop(a) * [0.985, 1.012, 0.985][i] as float
			var fat := smoothstep(-0.05, 0.35, sin(a))
			return [Vector3(cos(a) * g * w * 0.5, h * [0.0, 0.5, 0.91][i], sin(a) * g * d * 0.5), Color(LEAN.r, LEAN.g, LEAN.b, fat * 0.9), Vector2(float(j) / n * 14.0 - 7.0, float(i) - 1.0)], true, seed))


# A rack of ribs lying meat side up, arched over its bones, their ends standing out toward +z.
static func rack(k: Dictionary, xf: Transform3D, w := 0.54, d := 0.34, ribs := 8, seed := 0.3) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var pitch := w / ribs
		var zs := [-1.0, -0.95, -0.55, 0.0, 0.55, 0.95, 1.0]
		var cols := ribs * 3 + 2
		FK.sheet(FK.s(kk, "x_meat"), 6, cols, func(i: int, j: int) -> Array:
			var u: float = -1.0 if j == 0 else (1.0 if j == cols else lerpf(-0.98, 0.98, float(j - 1) / (cols - 2)))
			var x := u * w * 0.5
			var v: float = zs[i]
			var foot := i == 0 or i == 6 or j == 0 or j == cols
			var ridge := cos((x + w * 0.5) / pitch * TAU + PI)   # (1 over a bone, -1 between two)
			var y := 0.003 if foot else 0.03 + 0.03 * cos(v * 1.35) + 0.0065 * ridge
			var edge := 1.0 + 0.03 * sin(u * 9.0 + seed * 7.0) - (0.05 * (0.5 - 0.5 * ridge) if v > 0.5 else 0.0)
			return [Vector3(x, y, v * d * 0.5 * edge), Color(0.64, 0.14, 0.1, 0.62 + 0.3 * ridge if not foot else 0.3), Vector2(x * 7.0, v * d * 3.2)], true, seed)
		for i in ribs:
			var x := (i + 0.5) * pitch - w * 0.5
			var z1 := d * 0.5 + 0.045 + 0.012 * sin(i * 2.7 + seed)
			_along(FK.s(kk, "x_bone"), [Vector3(x, 0.028, d * 0.5 - 0.05), Vector3(x, 0.023, z1 - 0.018), Vector3(x, 0.022, z1 - 0.003), Vector3(x, 0.022, z1)],
					[Vector2(0.0125, 0.01), Vector2(0.0125, 0.01), Vector2(0.0105, 0.008), 0.0], FF.BONE, 7, seed + i * 0.07, Vector3.RIGHT))


# A chop lying flat, its bone frenched toward +z with a paper frill on it. s 1: 0.17 across.
static func chop(k: Dictionary, xf: Transform3D, s := 1.0, seed := 0.2, frill := Color(0.97, 0.96, 0.92)) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var n := 18
		var h := 0.034 * s
		var edge := []
		var al := []
		for j in n:
			var a := TAU * j / n
			var g := 0.088 * s * (1.0 + 0.13 * cos(a - 0.5) + 0.07 * sin(a * 2.0 + 0.4) + 0.02 * sin(a * 5.0 + seed * 9.0))
			edge.append([Vector3(cos(a) * g, h, sin(a) * g * 0.9), Vector2(cos(a), sin(a))])
			al.append(0.9 * smoothstep(0.1, 0.8, sin(a)))   # (the back's fat, away from the bone)
		var st := FK.s(kk, "x_meat")
		_face(st, edge, [Vector3(0.0, h, 0.0), Vector2.ZERO], [1.0, 0.8, 0.0], [0.0, 0.72, 1.0], PORK, Vector3.UP, seed, h * 0.08)
		_rim(st, edge, h, PORK, seed, al)
		_along(FK.s(kk, "x_bone"), [Vector3(-0.04, h * 0.62, 0.045) * Vector3(s, 1, s), Vector3(-0.03, h * 0.66, 0.1) * Vector3(s, 1, s), Vector3(-0.005, h * 0.7, 0.155) * Vector3(s, 1, s), Vector3(0.008, h * 0.72, 0.176) * Vector3(s, 1, s), Vector3(0.0085, h * 0.72, 0.179) * Vector3(s, 1, s)],
				[0.012 * s, 0.0095 * s, 0.009 * s, 0.009 * s, 0.0], FF.BONE, 7, seed)
		if frill.a > 0.0:
			var ax := Vector3(0.45, 0.02, 0.9).normalized()
			FK.into(FK.s(kk, "x_moist"), Transform3D(Basis(Vector3.UP.cross(ax).normalized(), ax, Vector3.UP.cross(ax).normalized().cross(ax)), Vector3(-0.005 * s, h * 0.7, 0.152 * s)), func(t: SurfaceTool) -> void:
				var c := Color(frill.r, frill.g, frill.b, 0.0)
				FK.turn(t, [[0.0098 * s, 0.0, c.darkened(0.08)], [0.0125 * s, 0.004 * s], [0.016 * s, 0.026 * s, c], [0.0095 * s, 0.03 * s], [0.0088 * s, 0.022 * s]], 12, seed, func(_v: float, a: float) -> float: return 1.0 + 0.1 * cos(a * 6.0))))


# Mince as it fell from the mincer: a mound of worms, some of them loose on it and round its foot.
static func mince(k: Dictionary, xf: Transform3D, r := 0.21, h := 0.12, seed := 0.4) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var n := 22
		var col := Color(0.84, 0.28, 0.25)
		var prof := [[1.0, 0.0], [1.05, 0.09], [1.0, 0.25], [0.88, 0.47], [0.7, 0.68], [0.48, 0.85], [0.24, 0.96], [0.0, 1.0]]
		var skin := func(f: float, v: float, a: float) -> Vector3:
			var g := f * (1.0 + 0.06 * sin(a * 3.0 + v * 5.0) + 0.05 * sin(a * 5.0 - v * 7.0 + seed))
			return Vector3(cos(a) * g * r, h * v * (1.0 + 0.09 * sin(a * 2.0 + v * 6.0) * f), sin(a) * g * r * 0.88)
		FK.sheet(FK.s(kk, "x_mince"), prof.size() - 1, n, func(i: int, j: int) -> Array:
			var f: float = prof[i][0]
			var v: float = prof[i][1]
			return [skin.call(f, v, TAU * (j % n) / n), col, Vector2(float(j) / n * 5.0 * r, (1.0 - f) * r * 1.1 + v * h * 0.8)], true, seed)
		var rng := RandomNumberGenerator.new()
		rng.seed = 13
		for i in 15:
			var a := TAU * (i * 0.382 + rng.randf() * 0.06)
			var at: Array = prof[1 + i % 6]
			var turn := rng.randf_range(0.5, 1.0) * (1.0 if i % 2 == 0 else -1.0)
			var pts := []
			for q in 5:
				var t := q / 4.0 - 0.5
				var ff: float = float(at[0]) + 0.02 - absf(t) * 0.05
				var p: Vector3 = skin.call(ff, float(at[1]) + t * 0.14 * signf(turn), a + t * turn * 0.75 / maxf(ff, 0.3))
				pts.append(p + Vector3(p.x, r * 0.6, p.z).normalized() * (0.004 - absf(t) * 0.004))
			_along(FK.s(kk, "x_mince"), pts, [0.0, 0.0066, 0.007, 0.0066, 0.0], col.lightened(0.07 * (i % 4)), 5, 0.1 * i, Vector3.UP, [9.0, 9.0, 9.0, 9.0, 9.0]))


# Two joints of a chicken wing in a hot glaze, lying on xf's origin, their ends toward +z: the drumette, a little club with its
# bone out, and the flat, its two bones showing.
const HOT := Color(0.85, 0.34, 0.07, 1.0)
const HOT_DARK := Color(0.55, 0.16, 0.04, 1.0)

static func drumette(k: Dictionary, xf: Transform3D, seed := 0.1, s := 1.0) -> void:
	FK.place(k, xf.scaled_local(Vector3.ONE * s), func(kk: Dictionary) -> void:
		var pts := [Vector3(0, 0.036, -0.082), Vector3(0, 0.036, -0.076), Vector3(0.001, 0.037, -0.05), Vector3(0.002, 0.036, -0.018), Vector3(0.0, 0.031, 0.014), Vector3(-0.001, 0.028, 0.036), Vector3(-0.001, 0.028, 0.044), Vector3(-0.001, 0.028, 0.043)]
		_along(FK.s(kk, "x_rind"), pts, [0.0, 0.021, 0.036, Vector2(0.034, 0.036), 0.022, 0.0125, 0.0135, 0.0], [HOT, HOT, HOT.lightened(0.05), HOT, HOT, HOT_DARK, HOT_DARK, HOT_DARK], 9, seed)
		_along(FK.s(kk, "x_bone"), [Vector3(-0.001, 0.028, 0.04), Vector3(-0.001, 0.028, 0.066), Vector3(-0.001, 0.028, 0.073), Vector3(-0.001, 0.028, 0.08), Vector3(-0.001, 0.028, 0.082)], [0.0068, 0.0062, 0.0105, 0.0092, 0.0], FF.BONE, 7, seed))


static func flat_joint(k: Dictionary, xf: Transform3D, seed := 0.1, s := 1.0) -> void:
	FK.place(k, xf.scaled_local(Vector3.ONE * s), func(kk: Dictionary) -> void:
		_along(FK.s(kk, "x_rind"), [Vector3(0, 0.02, -0.068), Vector3(0, 0.02, -0.064), Vector3(0.002, 0.021, -0.035), Vector3(0.004, 0.022, 0.0), Vector3(0.002, 0.021, 0.035), Vector3(0, 0.02, 0.06), Vector3(0, 0.02, 0.058)],
				[0.0, Vector2(0.018, 0.013), Vector2(0.026, 0.019), Vector2(0.023, 0.017), Vector2(0.025, 0.018), Vector2(0.0185, 0.012), 0.0], [HOT, HOT, HOT.lightened(0.06), HOT_DARK.lerp(HOT, 0.6), HOT, HOT_DARK, HOT_DARK], 9, seed, Vector3.RIGHT)
		for x: float in [-0.0085, 0.0085]:
			_along(FK.s(kk, "x_bone"), [Vector3(x, 0.02, 0.056), Vector3(x, 0.02, 0.068), Vector3(x, 0.02, 0.0705)], [0.0055, 0.0062, 0.0], FF.BONE, 6, seed))


# A white enamel tray, its rim rolled, its middle's foot at c; w x d.
static func tray(k: Dictionary, c: Vector3, w: float, d: float, col := Color(0.95, 0.95, 0.93, 1.0)) -> void:
	var st := FK.s(k, "x_enamel")
	var ring := func(inset: float, y: float) -> Array:
		var out := []
		var hw := w * 0.5 - inset
		var hd := d * 0.5 - inset
		var cut := 0.022 - inset * 0.4
		for p: Vector2 in [Vector2(-hw + cut, hd), Vector2(hw - cut, hd), Vector2(hw, hd - cut), Vector2(hw, -hd + cut), Vector2(hw - cut, -hd), Vector2(-hw + cut, -hd), Vector2(-hw, -hd + cut), Vector2(-hw, hd - cut)]:
			out.append([c + Vector3(p.x, y, p.y), col, p])
		return out
	var rings := [ring.call(0.004, 0.0), ring.call(0.0, 0.02), ring.call(0.01, 0.022), ring.call(0.022, 0.006)]
	for i in 3:
		FK.grp(st)
		for j in 8:
			var j2 := (j + 1) % 8
			var mid: Vector3 = ((rings[i][j][0] as Vector3) + (rings[i][j2][0] as Vector3)) * 0.5 - c
			mid.y = 0.0
			mid = mid.normalized()
			FK.quad(st, rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j], [mid, Vector3.UP, Vector3.UP - mid * 0.6][i])
	FK.grp(st)
	for j in range(1, 7):
		FK.tri(st, rings[3][0], rings[3][j], rings[3][j + 1], Vector3.UP)


# ---------------------------------------------------------------- the pig's head

# [z, its middle's height, half width, how far up, how far down]: from the back of the neck to the snout's flange.
const HEAD := [[-0.165, 0.15, 0.0, 0.0, 0.0], [-0.155, 0.15, 0.075, 0.07, 0.07], [-0.12, 0.15, 0.13, 0.118, 0.118], [-0.065, 0.152, 0.164, 0.146, 0.136], [-0.005, 0.152, 0.176, 0.15, 0.14],
		[0.045, 0.148, 0.168, 0.132, 0.134], [0.085, 0.143, 0.142, 0.1, 0.112], [0.115, 0.142, 0.106, 0.07, 0.075], [0.145, 0.146, 0.079, 0.056, 0.048], [0.185, 0.15, 0.071, 0.054, 0.044],
		[0.203, 0.152, 0.081, 0.064, 0.05], [0.217, 0.152, 0.082, 0.065, 0.051], [0.224, 0.152, 0.074, 0.058, 0.045]]


# A point on the head's skin at z, a round it (0 its left ear's side, a quarter turn up).
static func _head_at(z: float, a: float) -> Vector3:
	for i in HEAD.size() - 1:
		if z <= float(HEAD[i + 1][0]):
			var t := inverse_lerp(HEAD[i][0], HEAD[i + 1][0], z)
			var g := []
			for q in 5:
				g.append(lerpf(HEAD[i][q], HEAD[i + 1][q], t))
			return Vector3(cos(a) * g[2], float(g[1]) + sin(a) * (g[3] if sin(a) > 0.0 else g[4]), z)
	return Vector3.ZERO


# A grinning pig's head on a platter, facing +z: its eyes shut, an apple in its mouth, a little devil's horns, lettuce round it.
static func pig(k: Dictionary, xf: Transform3D, seed := 0.1) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var skin := FK.s(kk, "x_rind")
		var n := 20
		var blush := Color(0.93, 0.42, 0.42, 0.0)
		FK.sheet(skin, HEAD.size() - 1, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var h: Array = HEAD[i]
			var z: float = h[0]
			var p := Vector3(cos(a) * float(h[2]), float(h[1]) + sin(a) * float(h[3] if sin(a) > 0.0 else h[4]), z)
			if z > -0.1 and z < 0.1:   # (jowls: fuller low down)
				p.x *= 1.0 + 0.06 * smoothstep(0.1, -0.7, sin(a))
			var cheek := exp(-pow((z - 0.06) / 0.035, 2.0)) * smoothstep(0.75, 0.98, absf(cos(a + (0.12 if cos(a) > 0.0 else -0.12))))
			return [p, PIG.lerp(blush, clampf(cheek * 0.6 + smoothstep(0.15, 0.21, z) * 0.35, 0.0, 1.0)), Vector2(float(j) / n, float(i) / (HEAD.size() - 1))], false, seed)
		# the snout's disc, two nostrils in it
		var edge := []
		for j in n:
			var a := TAU * j / n
			var h: Array = HEAD[HEAD.size() - 1]
			edge.append([Vector3(cos(a) * float(h[2]), float(h[1]) + sin(a) * float(h[3] if sin(a) > 0.0 else h[4]), h[0]), Vector2(cos(a), sin(a))])
		_face(skin, edge, [Vector3(0, 0.156, 0.224), Vector2.ZERO], [1.0, 0.0], [0.0, 0.0], PIG.lerp(blush, 0.45), Vector3.BACK, seed, 0.004)
		for s: float in [-1.0, 1.0]:
			FK.into(FK.s(kk, "x_moist"), Transform3D(Basis(Vector3.BACK, -s * 0.25), Vector3(s * 0.028, 0.162, 0.2255)), func(t: SurfaceTool) -> void:
				FK.egg(t, Vector3(0.0115, 0.0185, 0.005), Color(0.3, 0.08, 0.09, 0.1), 4, 8, seed))
			# an eye: a plump lid, shut, its lash line under it, a brow over it
			var ea := PI * 0.5 - s * 0.66
			var p := _head_at(0.092, ea)
			var out := (p - Vector3(0, 0.143, 0.0)).normalized()
			var ax := Vector3.UP.cross(out).normalized()
			var eb := Basis(ax, out.cross(ax), out)
			FK.into(skin, Transform3D(eb, p - out * 0.004), func(t: SurfaceTool) -> void:
				FK.egg(t, Vector3(0.03, 0.023, 0.014), PIG.lerp(blush, 0.3), 5, 9, seed))
			var lash := []
			for i in 5:
				var t := i / 2.0 - 1.0
				lash.append(p + eb * Vector3(t * 0.0285, -0.0115 + 0.0125 * t * t, 0.0085 - 0.009 * t * t))
			_along(FK.s(kk, "x_moist"), lash, [0.0, 0.0027, 0.0032, 0.0027, 0.0], Color(0.2, 0.06, 0.06, 0.3), 5, seed, out)
			_along(FK.s(kk, "x_moist"), [p + eb * Vector3(-s * 0.026, 0.026, 0.0), p + eb * Vector3(-s * 0.02, 0.028, 0.004), p + eb * Vector3(s * 0.018, 0.041, 0.001), p + eb * Vector3(s * 0.026, 0.041, -0.004)], [0.0, 0.0042, 0.0036, 0.0], Color(0.32, 0.1, 0.09, 0.1), 5, seed, out)
			# an ear: broad, flopping forward over the brow's corner
			var er := _head_at(-0.04, PI * 0.5 - s * 0.74)
			_along(skin, [er - Vector3(s * 0.018, 0.03, 0.0), er + Vector3(s * 0.022, 0.032, 0.002), er + Vector3(s * 0.052, 0.068, 0.014), er + Vector3(s * 0.082, 0.074, 0.044), er + Vector3(s * 0.1, 0.044, 0.072), er + Vector3(s * 0.106, 0.008, 0.08)],
					[Vector2(0.034, 0.016), Vector2(0.052, 0.013), Vector2(0.057, 0.01), Vector2(0.047, 0.008), Vector2(0.027, 0.007), 0.0], [PIG, PIG, PIG.lerp(blush, 0.3), PIG.lerp(blush, 0.6), blush, blush], 8, seed, Vector3(-s * 0.8, 0.6, 0.0))
			# a horn
			horn(FK.s(kk, "x_moist"), _head_at(0.012, PI * 0.5 - s * 0.36), Vector3(s * 0.5, 1.0, 0.12), Vector3(-s, 0.35, 0.0), 0.115, 0.021, HORN, HORN_ROOT, 7, 8)
			# the corner of its grin
			var grin := []
			for i in 4:
				grin.append(_head_at(0.16 - i * 0.021, (-0.62 + i * 0.1 + (0.12 if i == 3 else 0.0)) if s > 0.0 else PI + 0.62 - i * 0.1 - (0.12 if i == 3 else 0.0)))
			_along(FK.s(kk, "x_moist"), grin, [0.003, 0.0036, 0.0032, 0.0], Color(0.42, 0.1, 0.1, 0.1), 5, seed)
		# its chin, the apple
		FK.into(skin, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.06, 0.118)), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3(0.078, 0.036, 0.082), PIG, 6, 12, seed))
		FK.into(FK.s(kk, "x_apple"), Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 0.058, 0.2)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, 0.004, Color(0.74, 0.05, 0.05)], [0.02, 0.0], [0.037, 0.013], [0.043, 0.034], [0.041, 0.055], [0.028, 0.07], [0.012, 0.069], [0.0, 0.062]], 14, 0.31))
		platter(kk, Vector3.ZERO, 0.262, 1.1, 24)
		for i in 9:
			var a := PI * 0.5 + 0.5 + (TAU - 1.0) * i / 8.0
			var d := Vector3(cos(a), 0.0, sin(a) * 0.9)
			FF.leaf(kk, d * 0.15 + Vector3(0, 0.014, 0), (d + Vector3.UP * (0.42 + 0.2 * (i % 2))).normalized(), (Vector3.UP - d * 0.4).normalized(), 0.115, 0.13, Color(0.34, 0.58, 0.15, 0.8), 0.9, 0.3, 0.02, 3, 6, 0.13 * i,
					func(v: float) -> float: return 0.45 + 0.6 * sin(PI * minf(v * 0.8 + 0.12, 1.0))))


# An oval enamel platter with a red line round its rim, its foot at c.
static func platter(k: Dictionary, c: Vector3, r: float, wide := 1.1, n := 22) -> void:
	var white := Color(0.95, 0.94, 0.91, 1.0)
	FK.into(FK.s(k, "x_enamel"), Transform3D(Basis.from_scale(Vector3(wide, 1, 1)), c), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 0.72, 0.0, white], [r * 0.98, 0.02, Color(0.68, 0.07, 0.06, 1.0)], [r, 0.026], [r * 0.95, 0.027, white], [r * 0.76, 0.012], [0.0, 0.011]], n))
