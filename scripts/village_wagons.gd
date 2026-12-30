# The wagons of a medieval street (village_street.gd lists them and puts them up). Length along z, the horse would stand at +z.
#   wagon_covered   plank box, six ash bows, canvas laced down to pegs: one can crouch in through either end
#   wagon_hay       the same wheels and undercarriage, slatted sides, 25 bales in four steps
#   wagon_broken    a cart whose axle arm snapped: that end lies on a stone, its wheel leans on the side with a felloe gone
#
# Their own substances (OWN):
#   wg_wood     old wood, its grain along UV.x (metres), v across; UV2.y: what it is (0 long grain, 1 sawn end, 2 broken fibers)
#               plus a number of its own (0.05..0.95); alpha: how gray and cracked
#   wg_canvas   canvas, UV metres along the wagon and round the bows, seen from both sides; UV2: metres from its edge, 1 a patch;
#               alpha: how dirty
#   wg_hay      a bale's face, UV metres along and across the stalks
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const MS = preload("res://scripts/medieval_shapes.gd")

const OWN := ["wg_wood", "wg_canvas", "wg_hay"]   # (buckets with a material of this file's own)

const BROWN := Color(0.47, 0.345, 0.225, 0.4)
const BROWN_D := Color(0.39, 0.28, 0.185, 0.4)
const GRAY := Color(0.5, 0.43, 0.35, 0.8)
const GRAY_D := Color(0.42, 0.355, 0.285, 0.8)
const WORN := Color(0.44, 0.38, 0.315, 0.95)
const WORN_D := Color(0.355, 0.3, 0.245, 0.95)
const FRESH := Color(0.7, 0.57, 0.41, 0.1)     # wood where it broke
const IRON := Color(0.25, 0.25, 0.265, 0.8)
const RUST := Color(0.36, 0.29, 0.25, 1.0)
const WORN_IRON := Color(0.42, 0.42, 0.43, 0.7)
const CANVAS := Color(0.93, 0.88, 0.77)
const HAY := Color(0.9, 0.75, 0.39)

const FZ := 1.14       # the axles
const RZ := -1.14
const FR := 0.425      # the wheels
const RR := 0.525
const WX := 0.8        # the middle of a rim, from the middle of the wagon

static var _mats := {}


# (null: fine_kit.gd's)
static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if not b in OWN:
		return null
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		var code: String = {"wg_wood": WOOD, "wg_canvas": CLOTH, "wg_hay": BALE}[b]
		m.shader = load("res://scripts/shader_ahead.gd").of(code.replace("NOISE", FS.NOISE + HELP))
		_mats[b] = m
	return _mats[b]


static func draw(id: String, k: Dictionary) -> void:
	match id:
		"village/wagon_covered": _covered(k)
		"village/wagon_hay": _hay(k)
		"village/wagon_broken": _broken(k)


# ---------------------------------------------------------------- the kit

static func _seed(p: Vector3, more := 0.0) -> float:
	return MS._h(p.x * 7.1 + p.y * 13.7 + p.z * 3.3 + more)


# x along `x`, y as near `y` as it goes.
static func _b(x: Vector3, y: Vector3) -> Basis:
	x = x.normalized()
	y = (y - x * y.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


static func _t(o: Vector3, b := Basis()) -> Transform3D:
	return Transform3D(b, o)


# A board, its middle at xf: s long (x, its grain), thick (y), wide (z), every edge planed off and each face in its own light.
# o: c the edge, n stretches along it, wave how uneven its long edges are, w0 / w1 how wide its ends are (1: all of s.z), sag, seed,
# snap0 / snap1 how far its ends are splintered (counted in s.x).
static func _board(k: Dictionary, xf: Transform3D, s: Vector3, col: Color, o := {}) -> void:
	var st := FK.s(k, "wg_wood")
	var own: float = o.get("seed", _seed(xf.origin, s.x))
	var sd := 0.05 + 0.9 * own
	var c: float = minf(o.get("c", 0.005), minf(s.y, s.z) * 0.42)
	var h := s * 0.5
	var snap := [float(o.get("snap0", 0.0)), float(o.get("snap1", 0.0))]
	var m := 1 if snap[0] + snap[1] <= 0.0 else clampi(roundi(s.z / 0.017), 3, 10)
	var n: int = o.get("n", 1)
	var wave: float = o.get("wave", 0.0)
	var w0: float = o.get("w0", 1.0)
	var w1: float = o.get("w1", 1.0)
	var sag: float = o.get("sag", 0.0)
	var al := col.a
	col = col.lightened(0.2 * (own - 0.5)) if own > 0.5 else col.darkened(0.3 * (0.5 - own))
	col.a = al
	# the rows: [x, how far drawn in, how far broken off]
	var rows := []
	var x0: float = -h.x + snap[0]
	var x1: float = h.x - snap[1]
	rows.append([x0, 0.0 if snap[0] > 0.0 else c, -snap[0]])
	if snap[0] <= 0.0:
		x0 += c
	if snap[1] <= 0.0:
		x1 -= c
	for i in n + 1:
		rows.append([lerpf(x0, x1, float(i) / n), 0.0, 0.0])
	rows.append([h.x - snap[1], 0.0 if snap[1] > 0.0 else c, snap[1]])
	var np := 2 * m + 6
	var jag := func(j: int, e: int, low: float) -> float:   # (how far each fiber reaches, 0..1)
		var f := float(j) / m
		return clampf(0.32 * absf(f - (0.9 if own > 0.5 else 0.0)) + 0.68 * (MS._h(j + e * 17.0, own) * 0.55 + 0.45 * float((j + e) % 2)) + low * (MS._h(j, own + 0.3) - 0.4), 0.02, 1.0)
	var g := []
	for i in rows.size():
		var r: Array = rows[i]
		var f := clampf((float(r[0]) + h.x) / s.x, 0.0, 1.0)
		var w := clampi(i, 1, rows.size() - 2)
		var wide := h.z * lerpf(w0, w1, f)
		var zl: float = -wide + float(r[1]) + wave * (MS._h(w, own) - 0.5) * 2.0
		var zr: float = wide - float(r[1]) + wave * (MS._h(w, own + 0.4) - 0.5) * 2.0
		var ht: float = h.y - float(r[1])
		var hs := maxf(ht - c, ht * 0.35)
		var y := -sag * (1.0 - pow(f * 2.0 - 1.0, 2.0)) + 0.3 * wave * (MS._h(w, own + 0.7) - 0.5)
		var ring := []
		for p in np + 1:
			var q := p % np
			var v: Vector3
			var j := 0
			var low := 0.0
			if q <= m:
				j = q
				v = Vector3(0, ht, lerpf(zl + c, zr - c, float(q) / m))
			elif q <= m + 2:
				j = m
				low = 0.12
				v = Vector3(0, hs if q == m + 1 else -hs, zr)
			elif q <= 2 * m + 3:
				j = 2 * m + 3 - q
				low = 0.25
				v = Vector3(0, -ht, lerpf(zl + c, zr - c, float(j) / m))
			else:
				low = 0.12
				v = Vector3(0, -hs if q == 2 * m + 4 else hs, zl)
			v.x = r[0]
			if r[2] != 0.0:
				var a: float = jag.call(j, 0 if r[2] < 0.0 else 1, low)
				v.x += float(r[2]) * a
				v.y *= lerpf(0.95, 0.3, a)
			v.y += y
			ring.append(v)
		g.append(ring)
	# its eight long faces
	var last := rows.size() - 1
	for e: Array in [[0, m, Vector3(0, 1, 0), 0.0], [m, m + 1, Vector3(0, 1, 1), 0.12], [m + 1, m + 2, Vector3(0, 0, 1), -0.05], [m + 2, m + 3, Vector3(0, -1, 1), 0.02],
			[m + 3, 2 * m + 3, Vector3(0, -1, 0), -0.12], [2 * m + 3, 2 * m + 4, Vector3(0, -1, -1), 0.02], [2 * m + 4, 2 * m + 5, Vector3(0, 0, -1), -0.05], [2 * m + 5, np, Vector3(0, 1, -1), 0.12]]:
		var dir: Vector3 = e[2]
		var tone: float = e[3]
		var cc := col.lightened(tone) if tone > 0.0 else col.darkened(-tone)
		cc.a = al
		var zone := -1
		for i in last:
			var now := 0 if i == 0 and snap[0] <= 0.0 else (2 if i == last - 1 and snap[1] <= 0.0 else 1)
			if now != zone:
				FK.grp(st, sd)
				zone = now
			var out: Vector3 = xf.basis * (dir + Vector3([-1.0, 0.0, 1.0][now], 0, 0))
			for p in range(e[0], e[1]):
				var q := []
				for v: Vector2i in [Vector2i(i, p), Vector2i(i + 1, p), Vector2i(i + 1, p + 1), Vector2i(i, p + 1)]:
					var a: Vector3 = g[v.x][v.y]
					var cv: Color = cc if rows[v.x][2] == 0.0 else cc.lerp(FRESH, 0.75)
					q.append([xf * a, cv, Vector2(a.x + own * 7.0, (a.y + 3.0) if dir.y == 0.0 else (a.z + 1.7 * dir.y))])
				FK.quad(st, q[0], q[1], q[2], q[3], out)
	# its ends: sawn, or broken
	for e in 2:
		var ring: Array = g[last if e == 1 else 0]
		var out: Vector3 = xf.basis.x * (1.0 if e == 1 else -1.0)
		if snap[e] <= 0.0:
			FK.grp(st, 1.0 + sd)
			var ce := col.lightened(0.04)
			ce.a = al
			var mid := Vector3.ZERO
			for p in np:
				mid += (ring[p] as Vector3) / np
			for p in np:
				var a: Vector3 = ring[p]
				var b: Vector3 = ring[p + 1]
				FK.tri(st, [xf * mid, ce, Vector2(mid.z, mid.y)], [xf * a, ce, Vector2(a.z, a.y)], [xf * b, ce, Vector2(b.z, b.y)], out)
			continue
		var bits := []
		for j in m:
			bits.append([j, j + 1, 2 * m + 2 - j, 2 * m + 3 - j])
		bits.append([m, m + 1, m + 2, m + 3])
		bits.append([0, 2 * m + 5, 2 * m + 4, 2 * m + 3])
		for q: Array in bits:
			FK.grp(st, 2.0 + sd)
			var c4 := []
			for p: int in q:
				var a: Vector3 = ring[p]
				c4.append([xf * a, FRESH.darkened(0.25 * MS._h(p, own)), Vector2(a.z, a.y)])
			FK.quad(st, c4[0], c4[1], c4[2], c4[3], out)


# A board from a to b, t thick towards `up`, w wide.
static func _bar(k: Dictionary, a: Vector3, b: Vector3, up: Vector3, t: float, w: float, col: Color, o := {}) -> void:
	_board(k, _t((a + b) * 0.5, _b(b - a, up)), Vector3(a.distance_to(b), t, w), col, o)


# Something drawn along pts; radii[i] a number or Vector2(half along `side`, half the other way). square: four flat sides.
# caps: 1 its first end, 2 its last. UVs in metres.
static func _rod(k: Dictionary, bucket: String, pts: Array, radii: Array, col: Color, n := 8, side := Vector3.RIGHT, caps := 3, square := false, own := 0.4) -> void:
	var st := FK.s(k, bucket)
	var wood := bucket == "wg_wood"
	var m := pts.size()
	var sd := 0.05 + 0.9 * own
	if square:
		n = 4
	var rings := []
	var run := 0.0
	var s := side
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		s = (s - t * s.dot(t)).normalized()
		var up := t.cross(s)
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var r: Vector2 = radii[i] if radii[i] is Vector2 else Vector2(radii[i], radii[i])
		var ring := []
		for j in n + 1:
			var a := TAU * ((j % n) + (0.5 if square else 0.0)) / n
			var big := 1.41421 if square else 1.0
			ring.append([(pts[i] as Vector3) + s * cos(a) * big * r.x + up * sin(a) * big * r.y, col, Vector2(run + own * 9.0, TAU * j / n * (r.x + r.y) * 0.5)])
		rings.append(ring)
	if not square:
		FK.grp(st, sd)
	for j in n:
		if square:
			FK.grp(st, sd)
		for i in m - 1:
			var out: Vector3 = ((rings[i][j][0] as Vector3) + rings[i][j + 1][0]) * 0.5 - pts[i] + ((rings[i + 1][j][0] as Vector3) + rings[i + 1][j + 1][0]) * 0.5 - pts[i + 1]
			FK.quad(st, rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1], out)
	for e in 2:
		if (caps & (e + 1)) == 0:
			continue
		var i := 0 if e == 0 else m - 1
		var out: Vector3 = ((pts[0] as Vector3) - pts[1]) if e == 0 else ((pts[m - 1] as Vector3) - pts[m - 2])
		FK.grp(st, (1.0 if wood else 0.0) + sd)
		var mid: Vector3 = pts[i]
		var v2 := s.cross(out.normalized())
		for j in n:
			var q := []
			for v: Vector3 in [mid, rings[i][j][0], rings[i][j + 1][0]]:
				q.append([v, col, Vector2((v - mid).dot(s), (v - mid).dot(v2))])
			FK.tri(st, q[0], q[1], q[2], out)


# Turned round xf's x: prof [[x, radius, a new edge here?, color?], ...] from one end over the outside to the other.
static func _spin(k: Dictionary, bucket: String, xf: Transform3D, prof: Array, n: int, col: Color, own := 0.4) -> void:
	var st := FK.s(k, bucket)
	var wood := bucket == "wg_wood"
	var sd := 0.05 + 0.9 * own
	var kind := -1
	for i in prof.size() - 1:
		var d := Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1]))
		var now := 1 if wood and absf(d.y) > absf(d.x) * 1.6 else 0
		if now != kind or (prof[i].size() > 2 and prof[i][2]):
			FK.grp(st, now + sd)
			kind = now
		if prof[i].size() > 3:
			col = prof[i][3]
		var c := col.darkened(0.12) if now == 1 else col
		c.a = col.a
		for j in n:
			var q := []
			for v: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var a := TAU * (v.y % n) / n
				var r: float = prof[v.x][1]
				var p := Vector3(prof[v.x][0], cos(a) * r, sin(a) * r)
				q.append([xf * p, c, Vector2(p.y, p.z) if now == 1 else Vector2(p.x + own * 9.0, TAU * v.y / n * 0.08)])
			var am := TAU * (j + 0.5) / n
			var out := xf.basis * Vector3(-d.y, d.x * cos(am), d.x * sin(am))
			if float(prof[i][1]) < 0.0001:
				FK.tri(st, q[0], q[1], q[2], out)
			elif float(prof[i + 1][1]) < 0.0001:
				FK.tri(st, q[0], q[1], q[3], out)
			else:
				FK.quad(st, q[0], q[1], q[2], q[3], out)


# A plain block, six faces.
static func _block(k: Dictionary, bucket: String, xf: Transform3D, s: Vector3, col: Color) -> void:
	var st := FK.s(k, bucket)
	for f in 6:
		var o := Vector3.ZERO
		o[f / 2] = 1.0 if f % 2 == 0 else -1.0
		var u := Vector3.ZERO
		u[(f / 2 + 1) % 3] = 1.0
		var w := Vector3.ZERO
		w[(f / 2 + 2) % 3] = 1.0
		FK.grp(st, 0.4)
		var q := []
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([xf * ((o + u * e.x + w * e.y) * s * 0.5), col, e * 0.05])
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * o)


# A flat iron strap lying on something: its middle at xf on that face, x along it, y out of it. Its back isn't drawn unless
# it is `free` (reaches over a gap).
static func _plate(k: Dictionary, xf: Transform3D, s: Vector3, col := IRON, free := false) -> void:
	var st := FK.s(k, "x_iron")
	var g := []
	for e: Array in [[-0.004, 0.0], [s.y * 0.6, 0.0], [s.y, minf(s.y * 0.7, 0.004)]]:
		var ring := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			ring.append([xf * Vector3(c.x * (s.x * 0.5 - float(e[1])), e[0], c.y * (s.z * 0.5 - float(e[1]))), col, c])
		g.append(ring)
	var small := s.x < 0.08
	FK.grp(st, 0.3)
	FK.quad(st, g[2][0], g[2][1], g[2][2], g[2][3], xf.basis.y)
	if free:
		FK.grp(st, 0.3)
		FK.quad(st, g[0][0], g[0][1], g[0][2], g[0][3], -xf.basis.y)
	for j in 4:
		var jj := (j + 1) % 4
		var way: Vector3 = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][j]
		FK.grp(st, 0.3)
		if small:
			FK.quad(st, g[0][j], g[2][j], g[2][jj], g[0][jj], xf.basis * way)
			continue
		FK.quad(st, g[0][j], g[1][j], g[1][jj], g[0][jj], xf.basis * way)
		FK.grp(st, 0.3)
		FK.quad(st, g[1][j], g[2][j], g[2][jj], g[1][jj], xf.basis * way + xf.basis.y)


# A hand-made nail's head at p, seen from d.
static func _nail(k: Dictionary, p: Vector3, d: Vector3, r := 0.009, col := IRON) -> void:
	var st := FK.s(k, "x_iron")
	d = d.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(d)
	FK.grp(st, 0.3)
	var tip := [p + d * r * 0.62, col.lightened(0.1), Vector2(0.5, 1)]
	var a := _seed(p) * TAU
	var g := []
	for j in 6:
		var e := x * cos(a + TAU * (j % 5) / 5.0) + z * sin(a + TAU * (j % 5) / 5.0)
		g.append([[p + e * r - d * r * 0.3, col, Vector2(j / 5.0, 0)], [p + e * r * 0.82 + d * r * 0.36, col, Vector2(j / 5.0, 0.5)]])
	for j in 5:
		FK.quad(st, g[j][0], g[j][1], g[j + 1][1], g[j + 1][0], (g[j][0][0] as Vector3) - p)
		FK.tri(st, tip, g[j][1], g[j + 1][1], d)


# A ring of round iron about c, flat until bas turns it.
static func _ring(k: Dictionary, c: Vector3, r: float, t: float, bas: Basis, col := IRON) -> void:
	FK.sheet(FK.s(k, "x_iron"), 11, 4, func(i: int, j: int) -> Array:
		var d := Vector3(cos(TAU * (i % 11) / 11.0), 0, sin(TAU * (i % 11) / 11.0))
		var b := TAU * (j % 4) / 4.0
		return [c + bas * (d * (r + cos(b) * t) + Vector3.UP * sin(b) * t), col, Vector2(i / 11.0, j / 4.0)], false, 0.3)


# ---------------------------------------------------------------- the wheel

# Where a wheel's angle a points (0 up, on to +z).
static func _way(a: float) -> Vector3:
	return Vector3(0, cos(a), sin(a))


# One felloe (a bent block of the rim) from a0 to a1; `open`: an end nobody joins (1 its first, 2 its last), 4 no tyre over it.
static func _felloe(k: Dictionary, xf: Transform3D, ro: float, a0: float, a1: float, steps: int, col: Color, open := 0, own := 0.4) -> void:
	var st := FK.s(k, "wg_wood")
	var sd := 0.05 + 0.9 * own
	var ri := ro - 0.066
	var h := 0.03
	var c := 0.011
	var sec := [Vector2(ro, -h), Vector2(ri + c, -h), Vector2(ri, c - h), Vector2(ri, h - c), Vector2(ri + c, h), Vector2(ro, h)]
	var mid := Vector2((ri + ro) * 0.5, 0.0)
	var al := col.a
	col = col.lightened(0.16 * (own - 0.5)) if own > 0.5 else col.darkened(0.25 * (0.5 - own))
	col.a = al
	var dark := Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, al)
	var rows := [[a0, 0.93, (open & 1) == 0]]   # [angle, how full its section, in the shadow of a joint?]
	var e := 0.004 / ro
	for i in steps + 1:
		rows.append([lerpf(a0 + e, a1 - e, float(i) / steps), 1.0, false])
	rows.append([a1, 0.93, (open & 2) == 0])
	var g := []
	for r: Array in rows:
		var ring := []
		for q: Vector2 in sec:
			var p := mid + (q - mid) * float(r[1])
			ring.append(_way(r[0]) * p.x + Vector3(p.y, 0, 0))
		g.append(ring)
	var outs := [Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 0)]
	for p in (6 if (open & 4) != 0 else 5):
		FK.grp(st, sd)
		var cp := col.lightened(0.1) if p % 2 == 1 else col
		cp.a = al
		var o: Vector2 = outs[p]
		for i in rows.size() - 1:
			var q := []
			for v: Vector2i in [Vector2i(i, p), Vector2i(i + 1, p), Vector2i(i + 1, (p + 1) % 6), Vector2i(i, (p + 1) % 6)]:
				var s: Vector2 = sec[v.y]
				q.append([xf * (g[v.x][v.y] as Vector3), dark if rows[v.x][2] else cp, Vector2(float(rows[v.x][0]) * ro + own * 5.0, (s.x if p in [0, 4] else s.y) + p)])
			var am: float = (float(rows[i][0]) + float(rows[i + 1][0])) * 0.5
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * (_way(am) * o.x + Vector3(o.y, 0, 0)))
	for end in 2:
		if (open & (end + 1)) == 0:
			continue
		var ring: Array = g[0 if end == 0 else g.size() - 1]
		var out := xf.basis * (_way((a0 if end == 0 else a1) + PI * 0.5) * (-1.0 if end == 0 else 1.0))
		FK.grp(st, 1.0 + sd)
		for j in 4:
			var q := []
			for v: int in [0, j + 1, j + 2]:
				q.append([xf * (ring[v] as Vector3), Color(col.lightened(0.08), al), sec[v]])
			FK.tri(st, q[0], q[1], q[2], out)


# The iron round it, from a0 to a1 (a whole turn: closed). curl: how far its last end has sprung away from the rim.
static func _tyre(k: Dictionary, xf: Transform3D, R: float, n: int, col: Color, a0 := 0.0, a1 := TAU, curl := 0.0) -> void:
	var st := FK.s(k, "x_iron")
	var whole := a1 - a0 > TAU - 0.001
	var prof := [Vector2(R - 0.014, -0.028), Vector2(R - 0.004, -0.0325), Vector2(R, -0.0285), Vector2(R, 0.0285), Vector2(R - 0.004, 0.0325), Vector2(R - 0.014, 0.028)]
	var g := []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i % n if whole else i) / n)
		var off := curl * pow(maxf(float(i) / n - 0.8, 0.0) / 0.2, 2.0)
		var ring := []
		for q: Vector2 in prof:
			ring.append(xf * (_way(a) * (q.x + off) + Vector3(q.y, 0, 0)))
		g.append(ring)
	var outs := [Vector2(0, -1), Vector2(0.7, -0.7), Vector2(1, 0), Vector2(0.7, 0.7), Vector2(0, 1), Vector2(-1, 0)]
	for p in (5 if whole else 6):
		FK.grp(st, 0.2)
		var o: Vector2 = outs[p]
		for i in n:
			var am := lerpf(a0, a1, (i + 0.5) / n)
			var q := []
			for v: Vector2i in [Vector2i(i, p), Vector2i(i + 1, p), Vector2i(i + 1, (p + 1) % 6), Vector2i(i, (p + 1) % 6)]:
				q.append([g[v.x][v.y], col, Vector2(float(v.x) / n, v.y / 5.0)])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * (_way(am) * o.x + Vector3(o.y, 0, 0)))
	if not whole:
		for e: int in [0, n]:
			FK.grp(st, 0.2)
			var out := xf.basis * (_way((a0 if e == 0 else a1) + PI * 0.5) * (-1.0 if e == 0 else 1.0))
			for j in 4:
				FK.tri(st, [g[e][0], col, Vector2.ZERO], [g[e][j + 1], col, Vector2.ZERO], [g[e][j + 2], col, Vector2.ZERO], out)


# The older way to shoe a wheel: short iron plates nailed on, each lapping over the next; the last before a gap bent up, half off.
static func _strakes(k: Dictionary, xf: Transform3D, R: float, gone: int, parts: int, col: Color) -> void:
	var st := FK.s(k, "x_iron")
	var each := 3
	var to := parts * each
	for i in to:
		if gone >= 0 and i / each == gone and i % each > 0:
			continue
		var loose := gone >= 0 and i / each == gone
		var a0 := TAU * i / to - 0.02
		var a1 := TAU * (i + 1) / to + 0.035
		var c := Color(col.lightened(0.16 * MS._h(i, 0.6)), col.a)
		var g := []
		for j in 4:
			var f := j / 3.0
			var a := lerpf(a0, a1, f)
			var r := R - 0.006 + 0.006 * f + (0.13 * f * f if loose else 0.0) + 0.0015 * MS._h(i, 0.2)
			var wide := 0.0335 + 0.0015 * MS._h(i + j, 0.8)
			var ring := []
			for q: Vector2 in [Vector2(r - 0.009, -wide), Vector2(r - 0.002, -wide), Vector2(r, 0.004 - wide), Vector2(r, wide - 0.004), Vector2(r - 0.002, wide), Vector2(r - 0.009, wide)]:
				ring.append(xf * (_way(a) * q.x + Vector3(q.y, 0, 0)))
			g.append(ring)
		var outs := [Vector2(0, -1), Vector2(0.7, -0.7), Vector2(1, 0), Vector2(0.7, 0.7), Vector2(0, 1), Vector2(-1, 0)]
		for p in 6:
			FK.grp(st, 0.2)
			var o: Vector2 = outs[p]
			for j in 3:
				var q := []
				for v: Vector2i in [Vector2i(j, p), Vector2i(j + 1, p), Vector2i(j + 1, (p + 1) % 6), Vector2i(j, (p + 1) % 6)]:
					q.append([g[v.x][v.y], c, Vector2(v.x, v.y)])
				FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * (_way(lerpf(a0, a1, (j + 0.5) / 3.0)) * o.x + Vector3(o.y, 0, 0)))
		for e: int in [0, 3]:
			FK.grp(st, 0.2)
			for j in 4:
				FK.tri(st, [g[e][0], c, Vector2.ZERO], [g[e][j + 1], c, Vector2.ZERO], [g[e][j + 2], c, Vector2.ZERO], xf.basis * _way(a0 + PI * 0.5) * (-1.0 if e == 0 else 1.0))
		if not loose:
			for x: float in [-0.017, 0.017]:
				_nail(k, xf * (_way(lerpf(a0, a1, 0.8)) * (R - 0.0045) + Vector3(x, 0, 0)), xf.basis * _way(lerpf(a0, a1, 0.8)), 0.0075, c)


# A wheel: the middle of its rim at xf, its axle's end out along +x. The spokes lean out to the rim (its dish). o: spin, gone (a
# felloe that is missing), short {spoke: how far it still reaches}, iron, strakes (plates for its tyre).
static func _wheel(k: Dictionary, xf: Transform3D, R: float, spokes: int, col: Color, o := {}) -> void:
	var gone: int = o.get("gone", -1)
	var iron: Color = o.get("iron", IRON)
	var wheel := xf * Transform3D(Basis(Vector3.RIGHT, float(o.get("spin", 0.0))), Vector3.ZERO)
	var parts := spokes / 2
	var steps := 7 if parts < 6 else 6
	var ro := R - 0.011
	var own := _seed(xf.origin, 0.4)
	var before := posmod(gone - 1, parts) if gone >= 0 else -1
	for i in parts:
		if i == gone:
			continue
		var open := (1 if gone >= 0 and i == (gone + 1) % parts else 0) + (2 if i == before else 0)
		_felloe(k, wheel, ro, TAU * i / parts, TAU * (i + 1) / parts, steps, col, open, MS._h(i, own))
		for d: float in [-0.028, 0.028]:   # pinned either side of the joint
			if i != before or d < 0.0:
				_nail(k, wheel * (_way(TAU * (i + 1) / parts + d / R) * (R - 0.044) + Vector3(0.03, 0, 0)), wheel.basis.x, 0.0085, iron)
	if o.has("strakes"):
		_strakes(k, wheel, R, gone, parts, iron)
	elif gone < 0:
		_tyre(k, wheel, R, parts * steps, iron)
	var short: Dictionary = o.get("short", {})
	for i in spokes:
		var d := _way(TAU * (i + 0.5) / spokes)
		var t := wheel.basis * _way(TAU * (i + 0.5) / spokes + PI * 0.5)
		var a := wheel * (d * 0.072 + Vector3(-0.046, 0, 0))
		var b := wheel * (d * (ro - 0.05))
		var c := Color(col.lightened(0.1 * MS._h(i, own)), col.a)
		if short.has(i):
			_bar(k, a, a.lerp(b, short[i]), t, 0.036, 0.038, c, {"snap1": 0.09, "c": 0.012})
			continue
		_rod(k, "wg_wood", [a, a.lerp(b, 0.76), b], [Vector2(0.0205, 0.028), Vector2(0.0165, 0.0175), Vector2(0.0205, 0.022)], c, 8, t, 0, false, MS._h(i, own + 0.3))
	# the hub, hooped at both ends and either side of its spokes
	_spin(k, "wg_wood", wheel, [[-0.17, 0.0], [-0.17, 0.062, true], [-0.166, 0.067], [-0.125, 0.074], [-0.108, 0.09, true], [-0.014, 0.094, true], [0.03, 0.079], [0.074, 0.066], [0.1, 0.061, true], [0.105, 0.056], [0.105, 0.0]], 14, Color(col.darkened(0.08), col.a), own)
	for e: Array in [[-0.16, 0.0665, -0.134, 0.073], [-0.012, 0.0935, 0.012, 0.0855], [0.07, 0.067, 0.098, 0.0615]]:
		_spin(k, "x_iron", wheel, [[e[0], float(e[1]) - 0.006, true], [e[0], float(e[1]) + 0.005, true], [e[2], float(e[3]) + 0.005, true], [e[2], float(e[3]) - 0.006]], 14, iron)
	# the axle's end, a washer, the linch pin through it
	_spin(k, "x_iron", wheel, [[0.1, 0.044, true], [0.111, 0.044, true], [0.111, 0.03, true], [0.141, 0.029, true], [0.1455, 0.023], [0.1455, 0.0]], 10, iron)
	var pin := wheel * Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.127, 0.006, 0))
	_block(k, "x_iron", pin, Vector3(0.011, 0.1, 0.015), iron.lightened(0.06))
	_block(k, "x_iron", pin * _t(Vector3(0, 0.05, 0)), Vector3(0.017, 0.016, 0.026), iron.lightened(0.06))


# ---------------------------------------------------------------- what it all rides on

# Four wheels, two axles, the reach between them, the turning plate at the front, hounds; bolsters up to y 0.855 to carry a body.
static func _undercarriage(k: Dictionary, col: Color, dk: Color, iron := IRON) -> void:
	for sx: float in [-1.0, 1.0]:
		var out := Basis() if sx > 0.0 else Basis(Vector3.UP, PI)
		_wheel(k, _t(Vector3(sx * WX, FR, FZ), out), FR, 10, col, {"spin": 0.31 + sx * 0.13, "iron": iron})
		_wheel(k, _t(Vector3(sx * WX, RR, RZ), out), RR, 12, col, {"spin": 0.2 - sx * 0.07, "iron": iron})
	# the axles
	_bar(k, Vector3(-0.634, RR, RZ), Vector3(0.634, RR, RZ), Vector3.UP, 0.12, 0.108, dk, {"c": 0.012})
	_bar(k, Vector3(-0.634, FR, FZ), Vector3(0.634, FR, FZ), Vector3.UP, 0.115, 0.108, dk, {"c": 0.012})
	# behind: blocks on the axle, the bolster on them, the reach between
	for sx: float in [-1.0, 1.0]:
		_bar(k, Vector3(sx * 0.12, 0.64, RZ), Vector3(sx * 0.5, 0.64, RZ), Vector3.UP, 0.122, 0.098, dk, {"c": 0.007})
	_bar(k, Vector3(-0.61, 0.776, RZ), Vector3(0.61, 0.776, RZ), Vector3.UP, 0.158, 0.104, col, {"c": 0.012})
	# in front: a block, two iron rings that turn on each other, the bolster
	_bar(k, Vector3(-0.44, 0.527, FZ), Vector3(0.44, 0.527, FZ), Vector3.UP, 0.096, 0.1, dk, {"c": 0.007})
	for y: float in [0.574, 0.59]:
		_spin(k, "x_iron", Transform3D(_b(Vector3.UP, Vector3.BACK), Vector3(0, y, FZ)), [[0.0, 0.268, true], [0.014, 0.268, true], [0.014, 0.225, true], [0.0, 0.225, true], [0.0, 0.268]], 26, iron.lightened(0.04))
	_bar(k, Vector3(-0.42, 0.652, FZ), Vector3(0.42, 0.652, FZ), Vector3.UP, 0.1, 0.098, dk, {"c": 0.007})
	_bar(k, Vector3(-0.61, 0.776, FZ), Vector3(0.61, 0.776, FZ), Vector3.UP, 0.158, 0.104, col, {"c": 0.012})
	# the reach, long from one to the other, and the hounds that keep the axles square to it
	_bar(k, Vector3(0, 0.645, RZ - 0.13), Vector3(0, 0.645, FZ - 0.03), Vector3.UP, 0.088, 0.092, col, {"c": 0.01, "n": 3, "wave": 0.003})
	for sx: float in [-1.0, 1.0]:
		_bar(k, Vector3(sx * 0.4, 0.548, RZ + 0.02), Vector3(sx * 0.055, 0.632, -0.36), Vector3.UP, 0.052, 0.056, dk, {"c": 0.008})
		_bar(k, Vector3(sx * 0.25, 0.532, FZ - 0.3), Vector3(sx * 0.085, 0.532, FZ + 0.52), Vector3.UP, 0.062, 0.05, col, {"c": 0.008})
		for e: Array in [[RZ, 0.46, 0.054], [FZ, 0.365, 0.054]]:   # straps round axle and bolster
			var z0: float = e[0]
			var y0: float = e[1]
			for sz: float in [-1.0, 1.0]:
				_plate(k, _t(Vector3(sx * 0.545, (y0 + 0.86) * 0.5, z0 + sz * float(e[2])), _b(Vector3.UP, Vector3(0, 0, sz))), Vector3(0.86 - y0, 0.007, 0.034), iron, true)
			_plate(k, _t(Vector3(sx * 0.545, y0 + 0.004, z0), _b(Vector3.BACK, Vector3.DOWN)), Vector3(0.122, 0.007, 0.034), iron, true)
		_plate(k, _t(Vector3(sx * 0.082, 0.645, -0.36), _b(Vector3.UP, Vector3(sx, 0, 0))), Vector3(0.094, 0.006, 0.045), iron, true)
	_plate(k, _t(Vector3(0, 0.689, -0.36), _b(Vector3.RIGHT, Vector3.UP)), Vector3(0.18, 0.006, 0.045), iron, true)
	_bar(k, Vector3(-0.2, 0.532, FZ - 0.27), Vector3(0.2, 0.532, FZ - 0.27), Vector3.UP, 0.05, 0.044, dk, {"c": 0.006})


# Wheels and axles, to bump into.
static func _running_solid(k: Dictionary, VS: GDScript) -> void:
	for sx: float in [-1.0, 1.0]:
		_wheel_solid(k, VS, sx * 0.768, sx * 0.833, FR, FZ)
		_wheel_solid(k, VS, sx * 0.768, sx * 0.833, RR, RZ)
	VS.box(k, Vector3(0, 0.61, FZ), Vector3(1.4, 0.49, 0.11))
	VS.box(k, Vector3(0, 0.66, RZ), Vector3(1.4, 0.39, 0.11))


# A wheel standing on the ground, from x0 to x1: round on top, below that flat before, behind and under, and steep between. (A round
# one's foot curves in over the ground, and whoever brushed past was lifted onto that as onto a step: Dec 29.)
static func _wheel_solid(k: Dictionary, VS: GDScript, x0: float, x1: float, r: float, z: float) -> void:
	var ring := func(x: float) -> Array:
		var out := [Vector3(x, 0, z - 0.52 * r), Vector3(x, 0, z + 0.52 * r), Vector3(x, 0.685 * r, z + r)]
		for i in 7:
			out.append(Vector3(x, r + r * sin(PI * i / 6.0), z + r * cos(PI * i / 6.0)))
		out.append(Vector3(x, 0.685 * r, z - r))
		return out
	VS.hull(k, ring.call(x0), ring.call(x1))


# The outline of a wagon's body at height y: x wide to each side, from z0 to z1, its corners cut off by c.
static func _outline8(x: float, z0: float, z1: float, c: float, y: float) -> Array:
	return [Vector3(x, y, z1 - c), Vector3(x - c, y, z1), Vector3(c - x, y, z1), Vector3(-x, y, z1 - c), Vector3(-x, y, z0 + c), Vector3(c - x, y, z0), Vector3(x - c, y, z0), Vector3(x, y, z0 + c)]


# ---------------------------------------------------------------- the covered wagon

const FLARE := 0.18      # how far its sides lean out (radians)
const BOWS := [-1.65, -0.99, -0.33, 0.33, 0.99, 1.65]
const PEGS := [-1.77, -1.32, -0.66, 0.0, 0.66, 1.32, 1.77]


# On the box's side: s up it from the floor, `off` out from the boards' inner face.
static func _side(sx: float, s: float, off: float, z: float) -> Vector3:
	return Vector3(sx * (0.64 + s * sin(FLARE) + off * cos(FLARE)), 0.945 + s * cos(FLARE) - off * sin(FLARE), z)


static func _covered(k: Dictionary) -> void:
	var c := BROWN
	var dk := BROWN_D
	_undercarriage(k, c, dk)
	# the floor
	for sx: float in [-1.0, 1.0]:
		_bar(k, Vector3(sx * 0.47, 0.882, -1.8), Vector3(sx * 0.47, 0.882, 1.8), Vector3.UP, 0.062, 0.065, dk, {"c": 0.008})
	for z: float in [-1.76, -0.88, 0.0, 0.88, 1.76]:
		_bar(k, Vector3(-0.7, 0.913, z), Vector3(0.7, 0.913, z), Vector3.UP, 0.036, 0.07, dk, {"c": 0.006})
	for i in 6:
		_bar(k, Vector3(-0.53875 + 0.2155 * i, 0.94, -1.835 - 0.012 * MS._h(i)), Vector3(-0.53875 + 0.2155 * i, 0.94, 1.84 + 0.01 * MS._h(i, 0.5)), Vector3.UP, 0.028, 0.2135, c, {"wave": 0.001})
		for z: float in [-1.76, 1.76]:
			_nail(k, Vector3(-0.53875 + 0.2155 * i, 0.954, z), Vector3.UP)
	# the sides: three boards, a rail along the top, stakes with broad feet, a post at each end
	for sx: float in [-1.0, 1.0]:
		var n := (_side(sx, 0, 1, 0) - _side(sx, 0, 0, 0)).normalized()
		var up := (_side(sx, 1, 0, 0) - _side(sx, 0, 0, 0)).normalized()
		for i in 3:
			var s := 0.092 + 0.187 * i
			_bar(k, _side(sx, s, 0.014, -1.81 + 0.012 * MS._h(i, sx)), _side(sx, s, 0.014, 1.81 - 0.012 * MS._h(i, sx + 2.0)), n, 0.028, 0.1855, c, {"n": 2, "wave": 0.0012})
		_bar(k, _side(sx, 0.572, 0.01, -1.83), _side(sx, 0.572, 0.01, 1.83), up, 0.034, 0.042, c.lightened(0.08), {"c": 0.01, "n": 2, "wave": 0.0015})
		for z: float in PEGS:
			var post := absf(z) > 1.5
			_bar(k, _side(sx, -0.05 if post else -0.075, 0.047, z), _side(sx, 0.552, 0.045, z), n, 0.042, 0.066 if post else 0.076, dk.lightened(0.06), {"c": 0.013, "w1": 1.0 if post else 0.66})
			for s: float in [0.09, 0.4]:
				_nail(k, _side(sx, s, 0.068, z), n, 0.009)
			# the peg its canvas is tied down to
			_rod(k, "wg_wood", [_side(sx, 0.2, 0.055, z), _side(sx, 0.222, 0.118, z)], [0.0105, 0.0135], c.lightened(0.15), 6, Vector3.BACK, 2)
		for z: float in BOWS:   # what holds the bows' feet
			for s: float in [0.32, 0.47]:
				_plate(k, _t(_side(sx, s, 0.027, z), _b(Vector3.BACK, n)), Vector3(0.078, 0.021, 0.024))
		for z: float in [-1.0, 1.0]:   # iron round the corners
			for s: float in [0.1, 0.46]:
				_plate(k, _t(_side(sx, s, 0.028, z * 1.665), _b(Vector3.BACK, n)), Vector3(0.19, 0.005, 0.034))
				_nail(k, _side(sx, s, 0.033, z * 1.6), n, 0.0085)
	# the board across the front
	for i in 2:
		var w := 0.662 + (0.092 + 0.187 * i) * tan(FLARE)
		_bar(k, Vector3(-w, 1.045 + 0.187 * i, 1.828), Vector3(w, 1.045 + 0.187 * i, 1.828), Vector3.BACK, 0.026, 0.184, c, {"n": 3, "wave": 0.002})
	for x: float in [-0.36, 0.36]:
		_bar(k, Vector3(x, 0.93, 1.852), Vector3(x, 1.335, 1.852), Vector3.BACK, 0.03, 0.06, dk, {"c": 0.01})
		for y: float in [1.045, 1.232]:
			_nail(k, Vector3(x, y, 1.867), Vector3.BACK)
	# the tailboard, let down: it hangs from its strap hinges
	var tail := Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, 0.925, -1.862))
	for i in 2:
		_board(k, tail * _t(Vector3(0, -0.115 - 0.212 * i, 0), _b(Vector3.RIGHT, Vector3.BACK)), Vector3(1.25, 0.026, 0.209), c, {"seed": 0.3 + 0.4 * i, "n": 3, "wave": 0.002})
	for x: float in [-0.4, 0.4]:
		_board(k, tail * _t(Vector3(x, -0.22, -0.025), _b(Vector3.UP, Vector3.FORWARD)), Vector3(0.4, 0.028, 0.062), dk, {"c": 0.01})
		_plate(k, tail * _t(Vector3(x, -0.125, -0.038), _b(Vector3.UP, Vector3.FORWARD)), Vector3(0.25, 0.006, 0.036))
		_spin(k, "x_iron", tail * _t(Vector3(x - 0.03, 0.006, -0.03)), [[0.0, 0.0], [0.0, 0.015, true], [0.06, 0.015, true], [0.06, 0.0]], 10, IRON)
		_plate(k, _t(Vector3(x, 0.953, -1.8), _b(Vector3.BACK, Vector3.UP)), Vector3(0.19, 0.006, 0.036), IRON, true)
		for y: float in [-0.07, -0.21]:
			_nail(k, tail * Vector3(x, y, -0.044), -tail.basis.z, 0.0085)
	for x: float in [-0.56, 0.56]:   # rings it is pinned up by
		_ring(k, tail * Vector3(x, -0.402, -0.021), 0.024, 0.0045, tail.basis * Basis(Vector3.RIGHT, PI * 0.5 - 0.2))
		_nail(k, tail * Vector3(x, -0.38, -0.013), -tail.basis.z, 0.011)
	_bows(k)
	_canvas(k)
	_lacing(k)
	_pole(k, c)
	_keg(k)
	_blanket(k)
	_pail(k)
	_covered_solid(k)


# The bows' own line: a 0 at the box's rail .. PI / 2 at the top, `more` metres outside it (x out, y up).
static func _arch(a: float, more := 0.0) -> Vector2:
	return Vector2(0.786 * pow(maxf(cos(a), 0.0), 0.86), 1.5 + 1.045 * pow(sin(a), 0.94)) + Vector2(cos(a) / 0.786, sin(a) / 1.045).normalized() * more


static func _bows(k: Dictionary) -> void:
	for z: float in BOWS:
		var pts := [_side(1.0, 0.27, 0.0345, z), _side(1.0, 0.43, 0.0345, z)]
		for i in 19:
			var p := _arch(PI * 0.5) if i == 9 else _arch(PI * (mini(i, 18 - i) + 0.35) / 18.7)
			pts.append(Vector3(p.x * (1.0 if i < 9 else -1.0), p.y, z))
		pts.append(_side(-1.0, 0.43, 0.0345, z))
		pts.append(_side(-1.0, 0.27, 0.0345, z))
		var r := []
		r.resize(pts.size())
		r.fill(Vector2(0.0195, 0.0075))
		_rod(k, "wg_wood", pts, r, Color(0.6, 0.44, 0.27, 0.3), 4, Vector3.BACK, 3, true, _seed(Vector3(z, 0, 0)))


static func _wave(x: float, s := 0.0) -> float:   # (smooth, -1..1)
	return 0.6 * sin(x + s * 5.1) + 0.4 * sin(x * 2.3 + 1.7 + s * 3.3)


const COLS := 42         # round the bows (6 to a pleat)
const ROLL := 3          # a hem, turned in
const BAY := 0.66        # from bow to bow
const WEFT := 6          # rows in a bay

static var _line := []   # each column of the canvas on its bare outline: [place, out of it, metres round]


static func _outline() -> Array:
	if not _line.is_empty():
		return _line
	var all := [Vector2(0.872, 1.33), Vector2(0.852, 1.42), Vector2(0.829, 1.5), Vector2(0.808, 1.585)]
	for i in 41:
		all.append(_arch(lerpf(0.17, PI * 0.5, i / 40.0), 0.0175))
	for i in range(all.size() - 2, -1, -1):
		all.append((all[i] as Vector2) * Vector2(-1, 1))
	var run := [0.0]
	for i in range(1, all.size()):
		run.append(float(run[i - 1]) + (all[i] as Vector2).distance_to(all[i - 1]))
	var last := all.size() - 1
	var to := 0
	var out := []
	for j in COLS + 1:
		var at := float(run[last]) * j / COLS
		while to < last - 1 and float(run[to + 1]) < at:
			to += 1
		var d: Vector2 = ((all[mini(to + 2, last)] as Vector2) - all[maxi(to - 1, 0)]).normalized()
		out.append([(all[to] as Vector2).lerp(all[to + 1], (at - float(run[to])) / (float(run[to + 1]) - float(run[to]))), Vector2(d.y, -d.x), at])
	_line = out
	return _line


# The canvas at z, column j: sagging between the bows, creased towards its ties. Gives [place, how deep in a fold 0..1].
static func _cloth(z: float, j: int) -> Array:
	var p: Vector2 = _outline()[j][0]
	var nrm: Vector2 = _outline()[j][1]
	var bay := 1.0 - pow(absf(fposmod((z - float(BOWS[0])) / BAY + 0.0001, 1.0) * 2.0 - 1.0), 1.7)
	var up := smoothstep(1.55, 2.3, p.y)
	var low := smoothstep(2.15, 1.5, p.y)
	var side := signf(p.x)
	var sag := bay * (lerpf(0.012, 0.05, up) + 0.012 * _wave(z * 3.0, side) * up)
	var fold := low * (0.017 * sin(z * 19.0 + p.y * 2.6 * side + side) + 0.009 * sin(z * 11.3 - p.y * 4.0 + side * 2.0)) + (1.0 - low) * 0.007 * _wave(z * 9.0 + p.y * 6.0 + p.x * 4.0, 1.0)
	var q := p + nrm * (-sag + fold * (0.12 + 0.88 * bay) + 0.016 * low * bay)
	if j == 0 or j == COLS:   # pulled down between the bows, where the pegs are
		q.y -= 0.022 * bay
	return [Vector3(q.x, q.y, z), clampf((sag * 0.35 - fold * 1.2) / 0.034, 0.0, 1.0)]


static func _canvas(k: Dictionary) -> void:
	var zs := []            # [z, how far into the end's pucker]
	for e in 5:
		zs.append([BOWS[0], 1.0 - e / 5.0])
	for i in 5 * WEFT:
		zs.append([float(BOWS[0]) + BAY * i / WEFT, 0.0])
	for e in 6:
		zs.append([BOWS[5], e / 5.0])
	var line := _outline()
	var g := []             # corners: [place, how deep in a fold, metres along, metres round]
	for r: Array in zs:
		var row := []
		var e: float = r[1]
		var way := signf(float(r[0]))
		for j in COLS + 1:
			var at := _cloth(r[0], j)
			var p: Vector3 = at[0]
			var deep: float = at[1]
			var u: float = r[0]
			if e > 0.0:   # past the last bow a cord gathers it in
				var a := e * 1.85
				var gather := smoothstep(0.1, 1.0, e)
				var pleat := sin(TAU * j / 6.0) * (0.7 + 0.6 * MS._h(j / 6, way))
				var kk := 1.0 - 0.17 * (1.0 - cos(a)) + 0.026 * gather * pleat
				p = Vector3(p.x * kk, 1.84 + (p.y - 1.84) * kk, p.z + way * (0.235 * sin(a) + 0.016 * gather * pleat))
				deep = clampf(maxf(deep * (1.0 - e), gather * (0.5 - 0.5 * pleat)), 0.0, 1.0)
				u += way * 0.36 * e
			row.append([p, deep, u, line[j][2]])
		g.append(row)
	# hems: rolled in over a cord, along both sides, then round both ends
	var total: float = line[COLS][2]
	for row: Array in g:
		for e in 2:
			var at: Array = row[0 if e == 0 else row.size() - 1]
			var nx: Array = row[1 if e == 0 else row.size() - 2]
			var add := _roll(at[0], nx[0], Vector3(signf((at[0] as Vector3).x), 0, 0), 0.024)
			for q in ROLL:
				var pt := [add[q], 0.15 + 0.2 * q, at[2], float(at[3]) + (q + 1) * (0.02 if e == 1 else -0.02)]
				if e == 0:
					row.push_front(pt)
				else:
					row.append(pt)
	for e in 2:
		var edge: Array = g[0 if e == 0 else g.size() - 1]
		var by: Array = g[1 if e == 0 else g.size() - 2]
		var add := []
		for q in ROLL:
			add.append([])
		for j in edge.size():
			var ring := _roll(edge[j][0], by[j][0], Vector3(0, 0, -1.0 if e == 0 else 1.0), 0.022)
			for q in ROLL:
				add[q].append([ring[q], maxf(edge[j][1], 0.12 * q), float(edge[j][2]) + (q + 1) * (0.016 if e == 1 else -0.016), edge[j][3]])
		for q in ROLL:
			if e == 0:
				g.push_front(add[q])
			else:
				g.append(add[q])
	var st := FK.s(k, "wg_canvas")
	FK.grp(st, 0.0)
	var corner := func(c: Array) -> void:
		var edge := maxf(minf(c[3], total - float(c[3])), 0.0)
		var col := CANVAS.darkened(0.36 * float(c[1])).lerp(Color(0.62, 0.52, 0.38), 0.35 * smoothstep(0.25, 0.0, edge))
		col.a = clampf(smoothstep(0.5, 0.02, edge) * 0.9 + 0.35 * smoothstep(1.7, 2.0, absf(c[2])), 0.0, 1.0)
		st.set_color(col)
		st.set_uv(Vector2(c[2], c[3]))
		st.set_uv2(Vector2(minf(edge, 2.05 - absf(float(c[2]))), 0.0))
		st.add_vertex(c[0])
	for i in g.size() - 1:
		for j in g[0].size() - 1:
			for q: Array in [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j], g[i + 1][j + 1], g[i][j + 1]]:
				corner.call(q)
	_patch(k, 1.29, 9.6, 0.17, 0.2)


# The turn of a hem past its edge `at` (from `nx`, the outer side towards `out`), back in on itself.
static func _roll(at: Vector3, nx: Vector3, out: Vector3, r: float) -> Array:
	var d := (at - nx).normalized()
	out = (out - d * out.dot(d)).normalized()
	var l := []
	for q in ROLL:
		var a := TAU * (q + 1.0) / (ROLL + 1.3)
		l.append(at + out * r * (cos(a) - 1.0) + d * r * sin(a))
	return l


# A patch sewn on over a hole, from column j on, `w` along by `h` round.
static func _patch(k: Dictionary, z: float, j: float, w: float, h: float) -> void:
	var st := FK.s(k, "wg_canvas")
	FK.grp(st, 0.0)
	var n := 5
	var line := _outline()
	var step: float = line[1][2]
	var on := func(x: float, f: float) -> Vector3:   # (on the cloth as it is drawn, flat between its corners)
		var i := (x - float(BOWS[0])) / BAY * WEFT
		var z0 := float(BOWS[0]) + floorf(i) * BAY / WEFT
		var j0 := int(f)
		var a := (_cloth(z0, j0)[0] as Vector3).lerp(_cloth(z0 + BAY / WEFT, j0)[0], i - floorf(i))
		return a.lerp((_cloth(z0, j0 + 1)[0] as Vector3).lerp(_cloth(z0 + BAY / WEFT, j0 + 1)[0], i - floorf(i)), f - j0)
	for a in n:
		for b in n:
			for q: Vector2i in [Vector2i(a, b), Vector2i(a + 1, b), Vector2i(a + 1, b + 1), Vector2i(a, b), Vector2i(a + 1, b + 1), Vector2i(a, b + 1)]:
				var x := z + w * (q.x / float(n) - 0.5) + 0.012 * sin(q.y * 1.3)
				var f := j + h / step * q.y / n
				var out: Vector2 = line[int(f)][1]
				st.set_color(Color(0.68, 0.59, 0.45, 0.25))
				st.set_uv(Vector2(x, h * q.y / n))
				st.set_uv2(Vector2(minf(minf(q.x, n - q.x) * w, minf(q.y, n - q.y) * h) / n, 1.0))
				st.add_vertex((on.call(x, f) as Vector3) + Vector3(out.x, out.y, 0) * (0.0095 if q.x % n != 0 and q.y % n != 0 else 0.0055))


# Rope through the hem, down round each peg and up again; the cords that draw the ends in.
static func _lacing(k: Dictionary) -> void:
	var hemp := Color(0.62, 0.52, 0.37)
	for sx: float in [-1.0, 1.0]:
		var j := 0 if sx > 0.0 else COLS
		var pts := []
		for i in PEGS.size():
			var peg := _side(sx, 0.208, 0.094, PEGS[i])
			pts.append_array([peg + Vector3(0, 0.004, -0.015), peg + Vector3(sx * 0.004, -0.0165, 0), peg + Vector3(0, 0.004, 0.015)])
			if i < BOWS.size():
				var hem: Vector3 = _cloth(BOWS[i], j)[0]
				var eye := hem.lerp(_cloth(BOWS[i], j + (1 if sx > 0.0 else -1))[0], 0.75) + Vector3(sx * 0.013, 0, 0)
				hem += Vector3(sx * 0.013, -0.018, 0)
				pts.append_array([hem - Vector3(0, 0, 0.018), eye - Vector3(0, 0, 0.008), eye + Vector3(0, 0, 0.008), hem + Vector3(0, 0, 0.018)])
		pts.push_front((pts[0] as Vector3) + Vector3(sx * 0.012, -0.1, -0.012))
		pts.push_front((pts[0] as Vector3) + Vector3(-sx * 0.004, -0.07, 0.006))
		pts.append((pts[pts.size() - 1] as Vector3) + Vector3(sx * 0.006, -0.12, 0.004))
		MS._rope(k, pts, 0.0068, hemp, 4)
		for sz: float in [-1.0, 1.0]:   # (from the mouth's lower corner to the end post)
			var a := Vector3(sx * 0.742, 1.42, sz * 1.876)
			var b := _side(sx, 0.4, 0.074, sz * 1.79)
			MS._rope(k, [a + Vector3(-sx * 0.02, 0.05, -sz * 0.004), a, a.lerp(b, 0.5) + Vector3(sx * 0.012, -0.012, sz * 0.008), b, b + Vector3(-sx * 0.02, -0.02, -sz * 0.03)], 0.0068, hemp, 4)


# A draw pole between the hounds, its tip let down on the ground; the bar the traces hook to.
static func _pole(k: Dictionary, c: Color) -> void:
	var a := Vector3(0, 0.532, FZ + 0.33)
	var b := Vector3(0, 0.044, 2.47)
	_rod(k, "wg_wood", [a, a.lerp(b, 0.12), a.lerp(b, 0.35), a.lerp(b, 0.75), b], [Vector2(0.04, 0.042), Vector2(0.041, 0.043), Vector2(0.036, 0.038), Vector2(0.03, 0.031), Vector2(0.027, 0.028)], c.lightened(0.06), 10, Vector3.RIGHT, 1, false, 0.7)
	var xf := _t(b, _b(b - a, Vector3.UP))
	_spin(k, "x_iron", xf, [[-0.11, 0.024, true], [-0.11, 0.0345, true], [0.0, 0.033, true], [0.012, 0.026], [0.016, 0.0]], 10, IRON)
	_block(k, "x_iron", xf * _t(Vector3(-0.045, 0.042, 0)), Vector3(0.014, 0.03, 0.014), IRON)
	_ring(k, xf * Vector3(-0.045, 0.072, 0), 0.026, 0.0055, xf.basis * Basis(Vector3.RIGHT, PI * 0.5))
	# (the bolt it hinges on)
	_spin(k, "x_iron", _t(Vector3(-0.15, 0.532, FZ + 0.44)), [[0.0, 0.0], [0.0, 0.016, true], [0.012, 0.016, true], [0.012, 0.0085, true], [0.288, 0.0085, true], [0.288, 0.016, true], [0.3, 0.016, true], [0.3, 0.0]], 8, IRON)
	_swingletree(k, c)


static func _swingletree(k: Dictionary, c: Color) -> void:
	var at := Vector3(0, 0.591, FZ + 0.48)
	_bar(k, Vector3(-0.13, 0.547, at.z), Vector3(0.13, 0.547, at.z), Vector3.UP, 0.046, 0.062, BROWN_D, {"c": 0.008})
	var pts := []
	for x: float in [-0.5, -0.3, 0.0, 0.3, 0.5]:
		pts.append(at + Vector3(x, 0, -0.03 * absf(x)))
	_rod(k, "wg_wood", pts, [Vector2(0.021, 0.02), Vector2(0.026, 0.025), Vector2(0.034, 0.031), Vector2(0.026, 0.025), Vector2(0.021, 0.02)], c.lightened(0.1), 8, Vector3.BACK, 3, false, 0.2)
	_spin(k, "x_iron", _t(at + Vector3(0, -0.04, 0), _b(Vector3.UP, Vector3.BACK)), [[0.0, 0.0], [0.0, 0.011], [0.07, 0.011, true], [0.07, 0.022, true], [0.084, 0.018], [0.084, 0.0]], 8, IRON)
	for sx: float in [-1.0, 1.0]:
		_spin(k, "x_iron", _t(at + Vector3(sx * 0.455 - 0.015, 0, -0.0137)), [[0.0, 0.018, true], [0.0, 0.0262, true], [0.03, 0.0262, true], [0.03, 0.018]], 10, IRON)
		_ring(k, at + Vector3(sx * 0.455, -0.012, 0.03), 0.021, 0.005, Basis(Vector3.BACK, PI * 0.5))


# A water keg on two brackets on the left, under a strap.
static func _keg(k: Dictionary) -> void:
	var c := Vector3(-0.812, 1.022, 0.33)
	var L := 0.44
	for z: float in [0.19, 0.47]:
		_bar(k, Vector3(-0.42, 0.878, z), Vector3(-0.925, 0.878, z), Vector3.UP, 0.034, 0.046, BROWN_D, {"c": 0.007})
		_block(k, "wg_wood", _t(Vector3(-0.905, 0.902, z), Basis(Vector3.BACK, 0.5)), Vector3(0.03, 0.03, 0.044), BROWN)
	var xf := _t(c - Vector3(0, 0, L * 0.5), _b(Vector3.BACK, Vector3(sin(0.2), cos(0.2), 0)))
	var rad := func(f: float) -> float: return 0.105 + 0.021 * sin(PI * f)
	var n := 16
	var st := FK.s(k, "wg_wood")
	for i in n:   # staves, each flat across
		var own := MS._h(i, 0.77)
		FK.grp(st, 0.05 + 0.9 * own)
		var col := Color(Color(0.55, 0.38, 0.22).lightened(0.12 * own), 0.3)
		for r in 4:
			var q := []
			for v: Vector2i in [Vector2i(r, i), Vector2i(r + 1, i), Vector2i(r + 1, i + 1), Vector2i(r, i + 1)]:
				var a := TAU * (v.y % n) / n
				var f := v.x / 4.0
				var R: float = rad.call(f)
				q.append([xf * Vector3(L * f, cos(a) * R, sin(a) * R), col, Vector2(L * f + own * 5.0, (v.y - i) * 0.05)])
			var am := TAU * (i + 0.5) / n
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(0, cos(am), sin(am)))
	_spin(k, "wg_wood", xf, [[0.022, 0.0], [0.022, 0.092, true], [0.0, 0.093, true], [0.0, 0.1055]], n, Color(0.5, 0.35, 0.21, 0.3))   # its heads, sunk in
	_spin(k, "wg_wood", xf, [[L, 0.1055, true], [L, 0.093, true], [L - 0.022, 0.092, true], [L - 0.022, 0.0]], n, Color(0.5, 0.35, 0.21, 0.3))
	for f: float in [0.05, 0.27, 0.73, 0.95]:
		var r0: float = rad.call(f - 0.03)
		var r1: float = rad.call(f + 0.03)
		_spin(k, "x_iron", xf, [[L * (f - 0.03), r0 - 0.004, true], [L * (f - 0.03), r0 + 0.003, true], [L * (f + 0.03), r1 + 0.003, true], [L * (f + 0.03), r1 - 0.004]], n, IRON)
	_spin(k, "wg_wood", _t(c + Vector3(-0.03, 0.115, 0.0), _b(Vector3(-0.25, 1, 0), Vector3.BACK)), [[0.0, 0.017, true], [0.024, 0.014, true], [0.024, 0.0]], 8, Color(0.7, 0.53, 0.33, 0.1))
	var strap := [_side(-1.0, 0.25, 0.031, 0.41), _side(-1.0, 0.23, 0.045, 0.41)]   # leather over it, nailed to the side above, to the bracket below
	for i in 9:
		var a := lerpf(0.5, 2.9, i / 8.0)
		strap.append(Vector3(c.x + cos(a) * 0.1325, c.y + sin(a) * 0.1325, 0.41))
	strap.append_array([Vector3(-0.932, 0.9, 0.44), Vector3(-0.929, 0.872, 0.46)])
	_strap(k, strap, 0.014, Color(0.3, 0.18, 0.1))
	_nail(k, _side(-1.0, 0.245, 0.035, 0.41), Vector3(-1, 0, 0), 0.009)


# A leather strap, `w` half as wide along z.
static func _strap(k: Dictionary, pts: Array, w: float, col: Color) -> void:
	var r := []
	r.resize(pts.size())
	r.fill(Vector2(w, 0.003))
	_rod(k, "x_leather", pts, r, col, 4, Vector3.BACK, 3, true)


# A rolled blanket on the right, in two straps.
static func _blanket(k: Dictionary) -> void:
	var c := Vector3(0.796, 1.0, -0.33)
	var wool := Color(0.33, 0.3, 0.255, 0.08)
	var red := Color(0.235, 0.1, 0.085, 0.08)
	_spin(k, "x_cloth", _t(c, _b(Vector3.BACK, Vector3.UP)), [[-0.25, 0.045, true, wool.darkened(0.3)], [-0.264, 0.08, true, wool], [-0.255, 0.09], [-0.178, 0.0835], [-0.156, 0.091], [-0.125, 0.0935, true, red], [-0.065, 0.097, true, wool], [0.065, 0.0955, true, red], [0.125, 0.0935, true, wool], [0.156, 0.091], [0.178, 0.0835], [0.255, 0.09], [0.264, 0.08, true, wool.darkened(0.3)], [0.25, 0.045]], 15, wool)
	var st := FK.s(k, "x_cloth")
	for e: float in [-1.0, 1.0]:   # its edge winds in to the middle
		FK.grp(st, 0.3)
		var last := 42
		var at := func(i: int, s: float) -> Array:
			var a := TAU * i / 14.0
			var r := lerpf(0.078, 0.01, float(i) / last)
			return [c + Vector3(cos(a) * r, sin(a) * r, e * (0.265 - 0.02 * s)), wool.darkened(0.6 * s), Vector2(TAU * r * i / 14.0, s * 0.02)]
		for i in last:
			var j := mini(i + 14, last)
			var jj := mini(i + 15, last)
			var am := TAU * (i + 0.5) / 14.0
			FK.tri(st, at.call(i, 0.0), at.call(i + 1, 0.0), at.call(jj, 1.0), Vector3(0, 0, e))
			if j != jj:
				FK.tri(st, at.call(i, 0.0), at.call(jj, 1.0), at.call(j, 1.0), Vector3(0, 0, e))
				FK.quad(st, at.call(j, 0.0), at.call(jj, 0.0), at.call(jj, 1.0), at.call(j, 1.0), Vector3(cos(am), sin(am), 0))
	for z: float in [-0.178, 0.178]:
		var pts := [_side(1.0, 0.2, 0.03, c.z + z), _side(1.0, 0.185, 0.042, c.z + z)]
		for i in 11:
			var a := lerpf(2.1, -2.35, i / 10.0)
			pts.append(c + Vector3(cos(a) * 0.0875, sin(a) * 0.0875, z))
		pts.append_array([_side(1.0, -0.02, 0.04, c.z + z), _side(1.0, -0.035, 0.024, c.z + z)])
		_strap(k, pts, 0.0125, Color(0.27, 0.16, 0.09))
		_block(k, "x_iron", _t(c + Vector3(0.0905, 0.012, z), Basis(Vector3.BACK, 0.13)), Vector3(0.007, 0.034, 0.036), IRON.lightened(0.1))
		_nail(k, _side(1.0, 0.2, 0.033, c.z + z), Vector3(1, 0, 0), 0.0085)


# A bucket from an iron hook on the right.
static func _pail(k: Dictionary) -> void:
	var hook := _side(1.0, 0.235, 0.03, 0.36)
	var c := Vector3(0.822, hook.y - 0.351, 0.36)
	var h := 0.205
	var n := 12
	var st := FK.s(k, "wg_wood")
	var rad := func(f: float) -> float: return lerpf(0.094, 0.114, f)
	for i in n:
		var own := MS._h(i, 0.31)
		var col := Color(0.6, 0.43, 0.26).lightened(0.12 * own)
		var am := TAU * (i + 0.5) / n
		for e: Array in [[0.0, 0.0, 1.0, 0.0, 1.0, 1.0], [0.09, 0.014, 1.0, 0.014, -1.0, 0.6], [1.0, 0.0, 1.0, 0.014, 0.0, 1.1]]:   # outside, inside, rim: [height, in, height, in, facing, light]
			FK.grp(st, 0.05 + 0.9 * own)
			var q := []
			for v: Vector2i in [Vector2i(0, i), Vector2i(2, i), Vector2i(2, i + 1), Vector2i(0, i + 1)]:
				var f: float = e[v.x]
				var r := float(rad.call(f)) - float(e[v.x + 1])
				q.append([c + Vector3(cos(TAU * v.y / n) * r, h * f, sin(TAU * v.y / n) * r), Color(col.r * float(e[5]), col.g * float(e[5]), col.b * float(e[5]), 0.4), Vector2(h * f + own * 3.0, (v.y - i) * 0.05)])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP if e[4] == 0.0 else Vector3(cos(am), 0, sin(am)) * float(e[4]))
	var up := _t(c, _b(Vector3.UP, Vector3.RIGHT))
	_spin(k, "wg_wood", up, [[0.0015, 0.0], [0.0015, 0.0938]], n, Color(0.5, 0.36, 0.22, 0.4))
	_spin(k, "wg_wood", up, [[0.03, 0.092], [0.03, 0.0]], n, Color(0.32, 0.23, 0.15, 0.4))
	for y: float in [0.028, 0.15]:
		var r0: float = rad.call(y / h)
		_spin(k, "x_iron", up, [[y, r0 - 0.004, true], [y, r0 + 0.004, true], [y + 0.022, r0 + 0.006, true], [y + 0.022, r0 - 0.002]], n, IRON)
	var bail := []
	for i in 9:
		var a := PI * i / 8.0
		bail.append(c + Vector3(0, 0.175 + pow(sin(a), 0.8) * 0.17, cos(a) * 0.119))
	var r := []
	r.resize(9)
	r.fill(0.0042)
	_rod(k, "x_iron", bail, r, IRON, 5, Vector3.RIGHT)
	_rod(k, "x_iron", [hook, hook + Vector3(0.05, 0.004, 0), Vector3(c.x - 0.012, hook.y - 0.012, c.z), Vector3(c.x + 0.004, hook.y - 0.016, c.z), Vector3(c.x + 0.02, hook.y + 0.008, c.z)], [0.0065, 0.0065, 0.006, 0.0055, 0.004], IRON, 6, Vector3.BACK)
	_plate(k, _t(_side(1.0, 0.235, 0.0275, c.z), _b(Vector3.UP, Vector3(1, -0.18, 0))), Vector3(0.09, 0.006, 0.035))


# One runs along it with the key held, so at body height it is one flat side, upright, from end to end: under the canvas's hem, a hair
# outside the wheels, the corners cut off. (Dec 29: the boards slant in and the wheels stood 17 cm out from them: one was caught at each.)
# Under the floor it stays open between the wheels, and over the front board and the tail one climbs in.
# Just over a demon's shoulders (1.02) and an angel's (1.51) it comes out 3 cm more: past a corner the step-up (player.gd) finds the way
# clear half a metre higher and hops; with something over our shoulders there is no headroom for that.
static func _covered_solid(k: Dictionary) -> void:
	var VS: GDScript = load("res://scripts/village_street.gd")
	_running_solid(k, VS)
	VS.hull(k, _outline8(0.86, -1.885, 1.845, 0.12, 0.85), _outline8(0.86, -1.885, 1.845, 0.12, 0.954))
	VS.box(k, Vector3(0, 1.18, 1.85), Vector3(1.5, 0.32, 0.05))
	# (the tailboard hangs a little aslant: upright here, its foot more than a step up, or one is lifted onto it in passing)
	VS.box(k, Vector3(0, 0.73, -1.86), Vector3(1.25, 0.34, 0.05))
	for sx: float in [-1.0, 1.0]:   # inside: the boards as drawn; outside: [from, to, how wide, how far to the front]
		for e: Array in [[0.945, 1.02, 0.86, 1.845], [1.02, 1.51, 0.89, 1.875], [1.51, 1.6, 0.92, 1.905]]:
			var ring := func(y: float) -> Array:
				var out := _outline8(e[2], -1.885, e[3], 0.12 + (float(e[2]) - 0.86) * 0.6, y)
				var x0 := minf(0.64 + (y - 0.945) * 0.182, 0.745)
				return [out[7], out[0], out[1], Vector3(x0, y, e[3]), Vector3(x0, y, -1.885), out[6]].map(func(q: Vector3) -> Vector3: return Vector3(q.x * sx, y, q.z))
			VS.hull(k, ring.call(e[0]), ring.call(e[1]))
	# the canvas: slabs round the arch, the lowest drawn in at the ends like the corners under them
	var all := [Vector2(0.9, 1.6)]
	for f: float in [0.42, 0.65, 0.86]:
		all.append(_arch(PI * 0.5 * f))
	all.append(Vector2(0, 2.545))
	for i in range(all.size() - 2, -1, -1):
		all.append((all[i] as Vector2) * Vector2(-1, 1))
	for i in all.size() - 1:
		var ring := func(way: float) -> Array:
			var out := []
			for j: int in [i, i + 1]:
				var q: Vector2 = all[j]
				var z := way * (1.88 if j > 0 and j < all.size() - 1 else 1.8)
				out.append_array([Vector3(q.x, q.y, z), Vector3(q.x * 0.96, q.y - 0.03, z)])
			return [out[0], out[2], out[3], out[1]]
		VS.hull(k, ring.call(-1.0), ring.call(1.0))


# ---------------------------------------------------------------- the hay wagon

const DECK := 1.19       # what the bales stand on
const BH := 0.35         # a bale's height


# On its slatted side, y up, `off` out from the middle of the stakes.
static func _slat(sx: float, y: float, off: float, z: float) -> Vector3:
	return Vector3(sx * (0.852 + (y - 1.1) * 0.1 + off), y, z)


static func _hay(k: Dictionary) -> void:
	var c := GRAY
	var dk := GRAY_D
	_undercarriage(k, c, dk, IRON.lerp(RUST, 0.4))
	var iron := IRON.lerp(RUST, 0.4)
	# a shallow box between the wheels
	for sx: float in [-1.0, 1.0]:
		_bar(k, Vector3(sx * 0.47, 0.882, -1.74), Vector3(sx * 0.47, 0.882, 1.74), Vector3.UP, 0.062, 0.065, dk, {"c": 0.008})
		_bar(k, Vector3(sx * 0.665, 1.018, -1.72), Vector3(sx * 0.665, 1.018, 1.72), Vector3(sx, -0.35, 0), 0.028, 0.185, c, {"n": 6, "wave": 0.004})
	for z: float in [-1.68, -0.84, 0.0, 0.84, 1.68]:
		_bar(k, Vector3(-0.645, 0.922, z), Vector3(0.645, 0.922, z), Vector3.UP, 0.04, 0.07, dk, {"c": 0.006})
		_bar(k, Vector3(-0.79, 1.125, z), Vector3(0.79, 1.125, z), Vector3.UP, 0.062, 0.08, c, {"c": 0.009})
	for i in 4:
		_bar(k, Vector3(-0.465 + 0.31 * i, 0.952, -1.73), Vector3(-0.465 + 0.31 * i, 0.952, 1.73), Vector3.UP, 0.026, 0.306, dk)
	for sz: float in [-1.0, 1.0]:
		_bar(k, Vector3(-0.645, 1.02, sz * 1.735), Vector3(0.645, 1.02, sz * 1.735), Vector3(0, 0, sz), 0.028, 0.17, c, {"n": 3, "wave": 0.003})
	# the raves over the wheels, the deck between
	for sx: float in [-1.0, 1.0]:
		_bar(k, Vector3(sx * 0.8, 1.128, -1.87), Vector3(sx * 0.8, 1.128, 1.89), Vector3.UP, 0.08, 0.085, c, {"c": 0.013, "n": 5, "wave": 0.005})
		for z: float in [-1.68, 0.0, 1.68]:
			_nail(k, Vector3(sx * 0.8, 1.169, z), Vector3.UP, 0.013, iron)
	for i in 5:
		_bar(k, Vector3(-0.605 + 0.3025 * i, 1.176, -1.78), Vector3(-0.605 + 0.3025 * i, 1.176, 1.78), Vector3.UP, 0.026, 0.299, c, {"n": 2, "wave": 0.0015})
	# its sides: stakes, two rails inside them; the ends the same with a broad plank at each corner
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx, -0.1, 0)
		for i in 5:
			var z := -1.7 + 0.85 * i
			_bar(k, _slat(sx, 1.07, 0, z), _slat(sx, 1.59 + 0.05 * MS._h(i, sx), 0, z + 0.02 * (MS._h(i, sx + 4.0) - 0.5)), out, 0.042, 0.085, c, {"c": 0.01, "n": 2, "wave": 0.004, "w1": 0.86})
			_nail(k, _slat(sx, 1.125, 0.021, z), out, 0.013, iron)
			for y: float in [1.305, 1.48]:
				_nail(k, _slat(sx, y, 0.021, z), out, 0.01, iron)
		for y: float in [1.305, 1.48]:
			_bar(k, _slat(sx, y, -0.032, -1.8), _slat(sx, y + 0.006, -0.032, 1.8), out, 0.027, 0.09 if y < 1.4 else 0.082, c, {"c": 0.008, "n": 6, "wave": 0.006})
	for sz: float in [-1.0, 1.0]:
		for i in 4:
			var x: float = [-0.74, -0.26, 0.24, 0.74][i]
			var broad := absf(x) > 0.5
			_bar(k, Vector3(x, 1.07, sz * 1.742), Vector3(x + 0.03 * signf(x), 1.6 + (0.05 if broad else 0.0) + 0.04 * MS._h(i, sz), sz * 1.765), Vector3(0, 0, sz), 0.04, 0.15 if broad else 0.085, c, {"c": 0.01, "n": 2, "wave": 0.005})
			for y: float in [1.125, 1.305, 1.48]:
				_nail(k, Vector3(x + 0.03 * signf(x) * (y - 1.07) / 0.53, y, sz * (1.7625 + (y - 1.07) * 0.043)), Vector3(0, 0, sz), 0.0105, iron)
		for y: float in [1.305, 1.48]:
			_bar(k, Vector3(-0.83, y + 0.01, sz * 1.722), Vector3(0.83, y, sz * 1.722), Vector3(0, 0, sz), 0.027, 0.088, c, {"c": 0.008, "n": 4, "wave": 0.006})
	# the load
	for i in 6:
		for sx: float in [-1.0, 1.0]:
			_bale(k, Vector3(sx * 0.402, DECK, -1.41 + 0.564 * i), Vector3(0.8, BH + 0.01, 0.572), 0.0, i * 2.0 + sx, (1 if sx > 0.0 else 2) + (4 if i == 5 else 0) + (8 if i == 0 else 0) + (16 if i in [0, 1, 4, 5] else 32))
	for i in 4:
		for sx: float in [-1.0, 1.0]:
			_bale(k, Vector3(sx * 0.385 + 0.012 + 0.03 * (MS._h(i, sx + 3.0) - 0.5), DECK + BH, -0.85 + 0.57 * i), Vector3(0.765, BH + 0.01, 0.576), 0.1 * (MS._h(i, sx) - 0.5), 20.0 + i * 2.0 + sx, (1 if sx > 0.0 else 2) + (4 if i == 3 else 0) + (8 if i == 0 else 0) + (16 if i in [0, 3] else 32))
	for i in 2:
		for sx: float in [-1.0, 1.0]:
			_bale(k, Vector3(sx * 0.345 - 0.01, DECK + BH * 2.0, -0.27 + 0.575 * i), Vector3(0.69, BH + 0.01, 0.58), 0.16 * (MS._h(i, sx + 7.0) - 0.5), 40.0 + i * 2.0 + sx, (1 if sx > 0.0 else 2) + (4 if i == 1 else 8) + 16)
	_bale(k, Vector3(0.05, DECK + BH * 3.0, 0.01), Vector3(0.74, BH, 0.56), PI * 0.5 + 0.16, 51.0, 31)
	_wisps(k)
	_fork(k, Vector3(0.45, DECK + BH * 2.0 - 0.11, 0.98), Vector3(-0.62, 0.55, 0.42).normalized())
	_shafts(k, c, iron)
	# solid: what one climbs, step by step. Its sides upright and flat from end to end, a hair outside the wheels, a little further out over
	# our shoulders (_covered_solid says why): one runs along it with the key held, and used to be caught on a wheel or pushed down by the
	# slats' slant (Dec 29). Under it, between the wheels, it is open
	var VS: GDScript = load("res://scripts/village_street.gd")
	_running_solid(k, VS)
	for e: Array in [[0.855, 1.05, 0.86, 1.79], [1.05, 1.51, 0.905, 1.835], [1.51, 1.56, 0.935, 1.865]]:   # [from, to, how wide, how long]
		var cut := 0.11 + (float(e[2]) - 0.86) * 0.6
		VS.hull(k, _outline8(e[2], -float(e[3]), e[3], cut, e[0]), _outline8(e[2], -float(e[3]), e[3], cut, e[1]))
	VS.box(k, Vector3(0.012, DECK + BH * 1.5 + 0.01, 0.005), Vector3(1.54, BH + 0.02, 2.29))
	VS.box(k, Vector3(-0.01, DECK + BH * 2.5 + 0.01, 0.0175), Vector3(1.39, BH + 0.02, 1.16))
	VS.box(k, Vector3(0.05, DECK + BH * 3.5 + 0.005, 0.01), Vector3(0.56, BH, 0.74), Basis(Vector3.UP, 0.16))


# A pressed bale standing at `at` (the middle of its foot), s long, high, wide, turned by yaw, two strings round it. see: which of its
# sides show (1 +x, 2 -x, 4 +z, 8 -z, 16 its top, 32 its top but for the rim); the others are drawn plain.
static func _bale(k: Dictionary, at: Vector3, s: Vector3, yaw: float, id: float, see: int) -> void:
	var st := FK.s(k, "wg_hay")
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var own := MS._h(id, 0.13)
	var h := Vector3(s.x * 0.5, s.y * 0.5, s.z * 0.5)
	var cr := 0.034
	var tie := s.x * 0.27
	# round it: [y, z, metres round, which side (-1 a corner)]
	var loop := []
	var run := own * 7.0
	for f in 4:   # top, +z, bottom, -z
		var seen: bool = [(see & 48) != 0, (see & 4) != 0, false, (see & 8) != 0][f]
		var n := 3 if seen else 1
		var half: float = h.z if f % 2 == 0 else h.y
		for i in n + 1:
			var t := lerpf(-half + cr, half - cr, float(i) / n)
			var p: Vector2 = [Vector2(h.y, t), Vector2(-t, h.z), Vector2(-h.y, -t), Vector2(t, -h.z)][f]
			if not loop.is_empty():
				run += p.distance_to(Vector2(loop[-1][0], loop[-1][1]))
			loop.append([p.x, p.y, run, f])
	var np := loop.size()
	loop.append([loop[0][0], loop[0][1], run + cr * 1.414, 0])
	# along it: [x, how full, how dark]
	var xs := [[-h.x, 0.86, 0.12], [-h.x + 0.03, 0.985, 0.0], [-tie - 0.05, 1.01, 0.0], [-tie, 0.915, 0.45], [-tie + 0.05, 1.015, 0.0], [tie - 0.05, 1.015, 0.0], [tie, 0.915, 0.45], [tie + 0.05, 1.01, 0.0], [h.x - 0.03, 0.985, 0.0], [h.x, 0.86, 0.12]]
	var col := HAY.lightened(0.1 * own) if own > 0.5 else HAY.darkened(0.16 * (0.5 - own) * 2.0)
	var place := func(i: int, p: int, more := 0.0) -> Vector3:
		var q := p % np
		var f: float = xs[i][1]
		var rough := 0.012 * (MS._h(i * 3.0 + q, own) - 0.5) * 2.0
		var y: float = float(loop[q][0]) * f
		var z: float = float(loop[q][1]) * f
		var d := Vector2(y, z).normalized() * (rough + more)
		return xf * Vector3(float(xs[i][0]) + 0.01 * (MS._h(q + i, own + 0.6) - 0.5), h.y + y + d.x, z + d.y)
	var tone := func(i: int, p: int) -> Color:
		var y: float = loop[p % np][0]
		return col.darkened(clampf(float(xs[i][2]) + 0.34 * smoothstep(0.02, -h.y, y), 0.0, 0.8)).lightened(0.06 * smoothstep(h.y * 0.6, h.y, y))
	FK.grp(st, own)
	for i in xs.size() - 1:
		for p in np:
			var q := []
			for v: Vector2i in [Vector2i(i, p), Vector2i(i + 1, p), Vector2i(i + 1, p + 1), Vector2i(i, p + 1)]:
				q.append([place.call(v.x, v.y), tone.call(v.x, v.y), Vector2(loop[v.y][2], float(xs[v.x][0]) + own * 3.0)])
			var mid := Vector2(float(loop[p][0]) + float(loop[p + 1][0]), float(loop[p][1]) + float(loop[p + 1][1]))
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(0, mid.x, mid.y))
	for e in 2:   # its cut ends
		var i := 0 if e == 0 else xs.size() - 1
		var way := -1.0 if e == 0 else 1.0
		var c := xf * Vector3(way * (h.x + 0.014), h.y, 0)
		FK.grp(st, own)
		for p in np:
			var a: Vector3 = place.call(i, p)
			var b: Vector3 = place.call(i, p + 1)
			var q := []
			for v: Vector3 in [a, b, c, c.lerp(a, 0.62) + xf.basis.x * way * 0.01, c.lerp(b, 0.62) + xf.basis.x * way * 0.01]:
				var u := xf.affine_inverse() * v
				q.append([v, col.darkened(0.06 + 0.3 * smoothstep(0.1, 0.0, u.y)), Vector2(u.y + own * 5.0, u.z + e * 2.0)])
			FK.quad(st, q[0], q[1], q[4], q[3], xf.basis.x * way)
			FK.tri(st, q[3], q[4], q[2], xf.basis.x * way)
	# two strings, sunk in where they pull it tight
	var tw := FK.s(k, "x_rope")
	for i: int in [3, 6]:
		FK.grp(tw, 0.3)
		for p in np:
			var f: int = loop[p][3]
			if f == 2 or (f == 1 and (see & 4) == 0) or (f == 3 and (see & 8) == 0) or (f == 0 and (see & 48) == 0):
				continue
			var a: Vector3 = place.call(i, p, 0.002)
			var b: Vector3 = place.call(i, p + 1, 0.002)
			var out: Vector3 = xf.basis * Vector3(0, float(loop[p][0]) + float(loop[p + 1][0]), float(loop[p][1]) + float(loop[p + 1][1])).normalized()
			var x := xf.basis.x * 0.009
			var hemp := Color(0.62, 0.47, 0.27, 0.075)
			for w: float in [-1.0, 1.0]:
				FK.quad(tw, [a + x * w, hemp, Vector2(0.25 - 0.25 * w, loop[p][2])], [a + out * 0.0095, hemp, Vector2(0.25, loop[p][2])], [b + out * 0.0095, hemp, Vector2(0.25, loop[p + 1][2])], [b + x * w, hemp, Vector2(0.25 - 0.25 * w, loop[p + 1][2])], out + x * w * 60.0)
	# straws standing out of the edges and faces that show
	var id2 := id * 31.0
	for side in 4:
		if (see & [1, 2, 4, 8][side]) == 0:
			continue
		var out: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][side]
		var along := Vector3(0, 0, 1) if side < 2 else Vector3(1, 0, 0)
		var wide := h.z if side < 2 else h.x
		var deep := h.x if side < 2 else h.z
		var rim := int(wide * 200.0)
		for i in rim + 34:
			var a := MS._h(i, id2 + side)
			var b := MS._h(i, id2 + side + 0.37)
			var c := MS._h(i, id2 + side + 0.71)
			var t := (a * 2.0 - 1.0) * wide * 0.98
			var p := out * (deep - 0.012 - 0.03 * b) + along * t + Vector3(0, s.y - 0.003, 0)
			var d := out + along * (b - 0.5) * 1.8 + Vector3(0, 0.25 - 1.1 * c, 0)
			if i >= rim + 20:   # (off the face of it)
				p = out * (deep - 0.008) + along * t + Vector3(0, lerpf(0.06, s.y - 0.05, b), 0)
				d = out * 0.3 + along * (c - 0.5) * 0.7 + Vector3(0, 1.0 if c > 0.6 else -1.0, 0)
			elif i >= rim:   # (its upright edges)
				var w := 1.0 if i % 2 else -1.0
				p = out * (deep - 0.012) + along * w * (wide - 0.012) + Vector3(0, lerpf(0.03, s.y - 0.03, a), 0)
				d = out * b + along * w * (1.0 - b) + Vector3(0, (c - 0.6) * 1.6, 0)
			_straw(k, xf * p, xf.basis * d.normalized(), lerpf(0.03, 0.06, c) if i % 6 else lerpf(0.08, 0.12, b), xf.basis * out, a)


# One loose straw from p along d, bent down a little, a flat strip facing `face`.
static func _straw(k: Dictionary, p: Vector3, d: Vector3, long: float, face: Vector3, a: float) -> void:
	var st := FK.s(k, "x_straw")
	FK.grp(st, a)
	var side := d.cross(face + Vector3(0, 0.6, 0)).normalized() * lerpf(0.0022, 0.0038, fposmod(a * 7.0, 1.0))
	var c := Color(0.95, 0.82, 0.5).darkened(0.35 * fposmod(a * 13.0, 1.0))
	var m := p + d * long * 0.55
	var e := p + d * long + Vector3(0, -0.22 * long * fposmod(a * 5.0, 1.0), 0)
	var n := side.cross(d)
	if long < 0.061:
		FK.tri(st, [p - side, c, Vector2(0, -0.003)], [p + side, c, Vector2(0, 0.003)], [e, c.lightened(0.1), Vector2(long, 0)], n)
		return
	FK.quad(st, [p - side, c, Vector2(0, -0.003)], [p + side, c, Vector2(0, 0.003)], [m + side, c, Vector2(long * 0.5, 0.003)], [m - side, c, Vector2(long * 0.5, -0.003)], n)
	FK.tri(st, [m - side, c, Vector2(long * 0.5, -0.003)], [m + side, c, Vector2(long * 0.5, 0.003)], [e, c.lightened(0.1), Vector2(long, 0)], n)


# What fell off: on the rails, the raves, the wheels.
static func _wisps(k: Dictionary) -> void:
	for i in 150:
		var a := MS._h(i, 0.11)
		var b := MS._h(i, 0.47)
		var c := MS._h(i, 0.83)
		var sx := 1.0 if i % 2 == 0 else -1.0
		var p: Vector3
		var d := Vector3(sx * 0.4 * (c - 0.3), -0.25 + 0.3 * b, c - 0.5)
		if i < 60:   # over the rails
			p = _slat(sx, 1.522 if i % 3 else 1.35, -0.03, lerpf(-1.75, 1.75, a))
			d = Vector3(sx * (0.3 + b), -0.6 * c, (a * 7.0 - floorf(a * 7.0) - 0.5) * 2.0)
		elif i < 100:   # lying on the raves
			p = Vector3(sx * (0.775 + 0.06 * b), 1.172, lerpf(-1.8, 1.8, a))
			d = Vector3(sx * (b - 0.3), 0.12, (c - 0.5) * 3.0)
		else:   # caught on the wheels
			var back := i % 4 < 2
			var R := RR if back else FR
			var t := lerpf(-2.6, 2.6, a)
			p = Vector3(sx * (WX + 0.034 * (b * 2.0 - 1.0)), (RR if back else FR) + cos(t) * (R - 0.02 * c), (RZ if back else FZ) + sin(t) * (R - 0.02 * c))
			d = Vector3(sx * (b - 0.35), cos(t) * 0.35 - 0.5 * c, sin(t) * 0.5 + (c - 0.5))
			if p.y < 0.12:
				continue
		_straw(k, p, d.normalized(), lerpf(0.06, 0.13, c), Vector3.UP, a)


# A hay fork left standing in it: its points at p, its handle away along d.
static func _fork(k: Dictionary, p: Vector3, d: Vector3) -> void:
	var b := _b(d, Vector3.UP)
	var xf := _t(p, b)
	var ash := Color(0.66, 0.5, 0.31, 0.35)
	_rod(k, "wg_wood", [0.33, 0.45, 0.8, 1.15, 1.36, 1.38].map(func(x: float) -> Vector3: return xf * Vector3(x, 0.006 * sin(x * 3.0), 0.006 * sin(x * 5.0))), [0.0155, 0.0165, 0.0165, 0.0155, 0.017, 0.012], ash, 9, b.z, 2)
	_spin(k, "x_iron", xf, [[0.3, 0.0], [0.3, 0.013, true], [0.35, 0.021, true], [0.44, 0.0195, true], [0.44, 0.014]], 10, IRON)
	for z: float in [-1.0, 0.0, 1.0]:
		var pts := []
		for e: Array in [[0.33, 0.0, 0.0], [0.275, 0.75, 0.012], [0.21, 1.0, 0.02], [0.1, 0.96, 0.012], [0.0, 0.9, -0.012]]:
			pts.append(xf * Vector3(e[0], e[2], z * 0.078 * float(e[1])))
		_rod(k, "x_iron", pts, [0.008, 0.0072, 0.0066, 0.0052, 0.002], IRON.lightened(0.05), 6, b.y)


# Two shafts let down on the ground.
static func _shafts(k: Dictionary, c: Color, iron: Color) -> void:
	_bar(k, Vector3(-0.42, 0.594, FZ + 0.43), Vector3(0.42, 0.594, FZ + 0.43), Vector3.UP, 0.07, 0.075, GRAY_D, {"c": 0.01})
	for sx: float in [-1.0, 1.0]:
		var pts := [Vector3(sx * 0.31, 0.602, FZ + 0.36), Vector3(sx * 0.31, 0.585, FZ + 0.55), Vector3(sx * 0.315, 0.45, FZ + 0.86), Vector3(sx * 0.3, 0.22, FZ + 1.14), Vector3(sx * 0.27, 0.031, FZ + 1.34)]
		var fine := []
		var r := []
		for i in 4:
			for j in 3:
				var t := j / 3.0
				fine.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, 4)], t))
				r.append(lerpf(0.034, 0.022, (i + t) / 4.0))
		fine.append(pts[4])
		r.append(0.021)
		_rod(k, "wg_wood", fine, r, c, 9, Vector3.RIGHT, 3, false, 0.35 + sx * 0.2)
		_plate(k, _t(Vector3(sx * 0.31, 0.632, FZ + 0.43), _b(Vector3.RIGHT, Vector3.UP)), Vector3(0.1, 0.008, 0.04), iron)
		for e: float in [-0.045, 0.045]:
			_plate(k, _t(Vector3(sx * 0.31 + e, 0.6, FZ + 0.47), _b(Vector3.UP, Vector3.BACK)), Vector3(0.075, 0.007, 0.016), iron)
		var tip: Vector3 = pts[4]
		var d: Vector3 = (tip - fine[fine.size() - 2]).normalized()
		_spin(k, "x_iron", _t(tip, _b(d, Vector3.UP)), [[-0.06, 0.018, true], [-0.06, 0.0262, true], [0.0, 0.0245, true], [0.006, 0.018], [0.006, 0.0]], 9, iron)
		_ring(k, (fine[7] as Vector3) + Vector3(sx * 0.031, -0.012, 0), 0.02, 0.0045, Basis(Vector3.BACK, PI * 0.5), iron)
		_nail(k, (fine[7] as Vector3) + Vector3(sx * 0.025, 0.008, 0), Vector3(sx, 0, 0), 0.011, iron)


# ---------------------------------------------------------------- the broken cart

const CR := 0.52         # its wheels


static func _broken(k: Dictionary) -> void:
	var c := WORN
	var dk := WORN_D
	var roll := 0.16
	var cart := Transform3D(Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, 0.21), Vector3(0, CR * cos(roll) - 0.74 * sin(roll), 0))
	var lo := func(x: float, y: float, z: float) -> Vector3: return cart * Vector3(x, y, z)
	var up := cart.basis.y
	# the wheel that still stands, on its axle; the other arm snapped off short, the beam down on a stone
	_wheel(k, Transform3D(Basis(Vector3.BACK, roll), lo.call(0.74, 0.0, 0.0)), CR, 10, c, {"spin": 0.24, "iron": WORN_IRON, "strakes": true})
	_bar(k, lo.call(-0.72, 0, 0), lo.call(0.575, 0, 0), up, 0.115, 0.11, dk, {"c": 0.012, "snap0": 0.15, "seed": 0.36})
	_stone(k, Vector3(-0.47, 0.0, 0.0), Vector3(0.23, 0.263, 0.2))
	# the wheel that came off with the end of the arm in it: a felloe and three spokes short, leaning on the side
	var lean := 0.27
	var fallen := Transform3D(Basis(Vector3.UP, 0.09) * Basis(Vector3.BACK, -lean) * Basis(Vector3.UP, PI), Vector3(-0.841, CR * cos(lean) + 0.0095, -0.12))
	_wheel(k, fallen, CR, 10, c, {"spin": 0.1, "gone": 4, "short": {8: 0.48, 9: 0.7, 5: 0.42}, "iron": WORN_IRON, "strakes": true})
	# two long sills that run on as the shafts: the left one down on the ground, the right one broken off
	_bar(k, lo.call(-0.43, 0.088, -0.87), lo.call(-0.43, 0.088, 0.86), up, 0.07, 0.066, c, {"c": 0.009, "n": 3, "wave": 0.003})
	_rod(k, "wg_wood", [[0.8, 0.032], [1.0, 0.0315], [1.3, 0.027], [1.6, 0.0245], [1.83, 0.023]].map(func(e: Array) -> Vector3: return lo.call(-0.43, 0.088 + 0.02 * sin((float(e[0]) - 0.8) * 3.0), e[0])), [0.036, 0.0335, 0.028, 0.0245, 0.022], c, 10, cart.basis.x, 3, false, 0.6)
	_spin(k, "x_iron", Transform3D(cart.basis * _b(Vector3.BACK, Vector3.UP), lo.call(-0.43, 0.088, 0.83)), [[0.0, 0.03, true], [0.0, 0.052, true], [0.045, 0.0475, true], [0.045, 0.03]], 10, RUST)
	_bar(k, lo.call(0.43, 0.088, -0.87), lo.call(0.43, 0.088, 1.24), up, 0.07, 0.066, c, {"c": 0.009, "n": 4, "wave": 0.003, "snap1": 0.24, "seed": 0.7})
	_bar(k, Vector3(0.62, 0.036, 1.22), Vector3(0.4, 0.028, 1.86), Vector3.UP, 0.052, 0.054, c, {"c": 0.014, "snap0": 0.2, "w1": 0.8, "seed": 0.55})
	for x: float in [-0.43, 0.43]:   # held to the axle by iron
		for sz: float in [-1.0, 1.0]:
			_plate(k, Transform3D(cart.basis * _b(Vector3.UP, Vector3(0, 0, sz)), lo.call(x, 0.03, sz * 0.055)), Vector3(0.18, 0.007, 0.034), RUST, true)
		_plate(k, Transform3D(cart.basis * _b(Vector3.BACK, Vector3.UP), lo.call(x, 0.122, 0)), Vector3(0.124, 0.007, 0.034), RUST, true)
	for z: float in [-0.76, -0.02, 0.64]:
		_bar(k, lo.call(-0.57, 0.14, z), lo.call(0.57, 0.14, z), up, 0.042, 0.075, dk, {"c": 0.008, "n": 2, "wave": 0.003})
	# what is left of its floor
	var fl := 0.175
	_bar(k, lo.call(-0.475, fl, -0.86), lo.call(-0.475, fl, 0.7), up, 0.032, 0.178, c, {"n": 6, "wave": 0.005, "seed": 0.62})
	_bar(k, lo.call(-0.285, fl, -0.2), lo.call(-0.285, fl + 0.002, 0.7), up, 0.03, 0.172, c, {"n": 3, "wave": 0.005, "snap0": 0.17, "seed": 0.21})
	_bar(k, lo.call(-0.095, -0.13, 0.13), lo.call(-0.1, fl + 0.012, 0.7), up, 0.028, 0.165, c, {"n": 2, "wave": 0.005, "snap0": 0.2, "seed": 0.83})
	_bar(k, lo.call(0.1, fl, -0.9), lo.call(0.095, fl, 0.7), up, 0.034, 0.18, c, {"n": 6, "wave": 0.006, "seed": 0.12, "sag": 0.006})
	_bar(k, lo.call(0.285, fl, -0.62), lo.call(0.285, fl, 0.7), up, 0.03, 0.17, c, {"n": 4, "wave": 0.005, "snap0": 0.12, "seed": 0.44})
	_bar(k, lo.call(0.475, fl, -0.88), lo.call(0.475, fl, 0.7), up, 0.032, 0.175, c, {"n": 6, "wave": 0.005, "seed": 0.95})
	for e: Array in [[-0.475, -0.76], [-0.475, -0.02], [-0.475, 0.62], [-0.285, 0.62], [-0.1, 0.63], [0.1, -0.76], [0.1, -0.02], [0.285, -0.02], [0.475, -0.76], [0.475, -0.02], [0.475, 0.62]]:
		_nail(k, lo.call(float(e[0]) + 0.03 * (MS._h(float(e[1]) * 9.0, e[0]) - 0.5), fl + 0.0155, e[1]), up, 0.0105, RUST)
	_headboard(k, cart, c, dk)
	_cart_sides(k, cart, c, dk)
	# on the ground: the felloe, a spoke, boards
	_felloe(k, Transform3D(_b(Vector3.UP, Vector3(-0.5, 0, 0.86)), Vector3(-0.46, 0.031, 0.6)), CR - 0.011, -0.56, 0.56, 7, c, 7, 0.7)
	_bar(k, Vector3(-0.2, 0.02, 0.98), Vector3(-0.02, 0.019, 0.72), Vector3.UP, 0.036, 0.038, c, {"c": 0.012, "snap0": 0.08, "seed": 0.3})
	_bar(k, Vector3(-0.12, 0.017, 1.72), Vector3(-0.86, 0.017, 1.4), Vector3.UP, 0.032, 0.165, c, {"n": 4, "wave": 0.006, "snap1": 0.18, "seed": 0.52})
	_bar(k, Vector3(0.2, 0.0165, 1.12), Vector3(0.05, 0.042, 1.7), Vector3(0.1, 1, 0), 0.03, 0.14, c, {"n": 3, "wave": 0.006, "snap0": 0.15, "seed": 0.18})
	_grass(k)
	# solid: bed, headboard, sides, the two wheels
	var VS: GDScript = load("res://scripts/village_street.gd")
	VS.box(k, lo.call(0, 0.13, -0.08), Vector3(1.16, 0.12, 1.58), cart.basis)
	VS.box(k, lo.call(0, 0.64, 0.75), Vector3(1.16, 0.94, 0.075), cart.basis * Basis(Vector3.RIGHT, 0.09))
	VS.box(k, lo.call(-0.07, 0, 0), Vector3(1.26, 0.12, 0.12), cart.basis)
	VS.box(k, Vector3(-0.47, 0.12, 0), Vector3(0.34, 0.24, 0.3))
	VS.box(k, lo.call(0.625, 0.28, -0.07), Vector3(0.06, 0.34, 1.5), cart.basis * Basis(Vector3.BACK, -0.2))
	VS.box(k, lo.call(-0.625, 0.36, -0.07), Vector3(0.06, 0.13, 1.5), cart.basis * Basis(Vector3.BACK, 0.2))
	var hub: Vector3 = lo.call(0.74, 0, 0)
	var ax := cart.basis.x * 0.033
	VS.prism(k, hub - ax, hub + ax, CR, 20)
	VS.prism(k, fallen.origin - fallen.basis.x * 0.033, fallen.origin + fallen.basis.x * 0.033, CR, 20)


# Upright planks of any length behind three posts, two rails across the outside.
static func _headboard(k: Dictionary, cart: Transform3D, c: Color, dk: Color) -> void:
	var xf := cart * Transform3D(Basis(Vector3.RIGHT, 0.09), Vector3(0, 0.1, 0.725))
	var set_up := func(x: float, y0: float, y1: float, z: float, t: float, w: float, col: Color, o: Dictionary) -> void:
		_board(k, xf * _t(Vector3(x, (y0 + y1) * 0.5, z), _b(Vector3(float(o.get("tilt", 0.0)), 1, 0), Vector3.BACK)), Vector3(y1 - y0, t, w), col, o)
	set_up.call(-0.515, 0.0, 0.93, -0.034, 0.05, 0.105, c, {"c": 0.011, "n": 3, "wave": 0.004, "seed": 0.75})
	set_up.call(0.0, 0.0, 0.99, -0.034, 0.05, 0.085, c, {"c": 0.011, "n": 3, "wave": 0.004, "seed": 0.9})
	set_up.call(0.51, 0.0, 1.13, -0.036, 0.055, 0.14, c, {"c": 0.012, "n": 3, "wave": 0.004, "seed": 0.66})
	var tops := [0.8, 0.9, 0.52, 0.0, 0.94, 0.87, 1.0]
	for i in 7:
		if i == 3:
			continue
		var x := -0.485 + 0.1615 * i
		set_up.call(x, 0.03, tops[i], 0.002, 0.026, 0.157, dk if i % 2 else c, {"n": 4, "wave": 0.004, "seed": MS._h(i, 0.29), "snap1": 0.17 if i == 2 else 0.0, "tilt": [0.0, 0.01, -0.01, 0.0, 0.012, -0.008, 0.0][i]})
	for y: float in [0.2, 0.68]:
		_board(k, xf * _t(Vector3(0, y, 0.026), Basis(Vector3.BACK, 0.02 if y < 0.5 else -0.025) * _b(Vector3.RIGHT, Vector3.BACK)), Vector3(1.19 if y < 0.5 else 1.16, 0.028, 0.09), dk, {"c": 0.008, "n": 5, "wave": 0.005, "seed": y})
		for i in 7:
			if i != 3 and not (i == 2 and y > 0.4):
				_nail(k, xf * Vector3(-0.485 + 0.1615 * i, y, 0.0395), xf.basis.z, 0.01, RUST)
	for x: float in [-0.515, 0.0, 0.51]:
		for y: float in [0.2, 0.68]:
			_nail(k, xf * Vector3(x, y + 0.02, -0.0605 - (0.003 if x > 0.4 else 0.0)), -xf.basis.z, 0.0115, RUST)


# Low sides on leaning stakes: two boards on the right; on the left a rail and the stub of a board.
static func _cart_sides(k: Dictionary, cart: Transform3D, c: Color, dk: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		var on := func(y: float, off: float, z: float) -> Vector3: return cart * Vector3(sx * (0.56 + (y - 0.1) * 0.2 + off), y, z)
		var out := cart.basis * Vector3(sx, -0.2, 0)
		for z: float in [-0.76, -0.02, 0.62]:
			var gone := sx < 0.0 and z == -0.02
			_bar(k, on.call(0.06, 0.0, z), on.call(0.27 if gone else 0.47, 0.0, z), out, 0.044, 0.07, dk, {"c": 0.01, "n": 2, "wave": 0.003, "snap1": 0.1 if gone else 0.0, "seed": 0.5 + 0.3 * z})
		if sx > 0.0:
			for y: float in [0.24, 0.405]:
				_bar(k, on.call(y, 0.033, -0.84), on.call(y + 0.005, 0.033, 0.7), out, 0.026, 0.155, c, {"n": 6, "wave": 0.005, "seed": y * 2.0})
				for z: float in [-0.76, -0.02, 0.62]:
					_nail(k, on.call(y, 0.045, z), out, 0.0105, RUST)
		else:
			_bar(k, on.call(0.375, 0.033, -0.86), on.call(0.38, 0.033, 0.7), out, 0.027, 0.125, c, {"n": 6, "wave": 0.006, "seed": 0.58})
			_bar(k, on.call(0.225, 0.033, 0.28), on.call(0.225, 0.033, 0.7), out, 0.026, 0.14, c, {"n": 2, "wave": 0.005, "snap0": 0.13, "seed": 0.85})
			for e: Vector2 in [Vector2(0.375, -0.76), Vector2(0.38, 0.62), Vector2(0.225, 0.62)]:
				_nail(k, on.call(e.x, 0.045, e.y), out, 0.0105, RUST)


# A field stone lying half in the ground at p, s its half width, its height, its half depth.
static func _stone(k: Dictionary, p: Vector3, s: Vector3) -> void:
	var st := FK.s(k, "x_stone")
	var n := 14
	FK.sheet(st, 7, n, func(i: int, j: int) -> Array:
		var a := TAU * (j % n) / n
		var f := i / 7.0
		var r := pow(cos(f * PI * 0.5), 0.55) * (1.0 + 0.09 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 5.0 + f * 4.0)) + 0.05 * sin(f * 9.0 + a * 2.0) * sin(f * PI)
		return [p + Vector3(cos(a) * r * s.x, s.y * minf(sin(f * PI * 0.5) * 1.03, 1.0), sin(a) * r * s.z), Color(0.5, 0.48, 0.44, 0.4), Vector2(float(j) / n, f)], true, 0.4)


# Grass that has come up round it since.
static func _grass(k: Dictionary) -> void:
	var st := FK.s(k, "x_leaf")
	for e: Array in [[Vector3(-0.92, 0, -0.02), 12, 0.18], [Vector3(-0.9, 0, -0.27), 8, 0.15], [Vector3(-0.3, 0, 0.19), 13, 0.24], [Vector3(-0.63, 0, 0.21), 10, 0.19], [Vector3(-0.42, 0, -0.24), 10, 0.2], [Vector3(0.74, 0, 0.14), 12, 0.17], [Vector3(-0.08, 0, 0.45), 11, 0.3], [Vector3(0.24, 0, 1.4), 9, 0.17], [Vector3(-0.5, 0, 1.42), 11, 0.18], [Vector3(0.7, 0, -0.18), 9, 0.15], [Vector3(-0.3, 0, 0.72), 8, 0.14]]:
		var c: Vector3 = e[0]
		for i: int in e[1]:
			var a := TAU * MS._h(i, c.x * 3.0)
			var b := MS._h(i, c.z * 5.0 + 0.3)
			var p := c + Vector3(cos(a), 0, sin(a)) * 0.07 * b
			var d := Vector3(cos(a * 3.0), 0, sin(a * 3.0))
			var side := d.cross(Vector3.UP) * lerpf(0.0035, 0.006, b)
			var h: float = float(e[2]) * lerpf(0.6, 1.1, b)
			var col := Color(0.33, 0.43, 0.15, 0.0).lerp(Color(0.6, 0.56, 0.26, 0.0), 0.55 * MS._h(i, c.x))
			FK.sheet(st, 3, 1, func(r: int, j: int) -> Array:
				var t := r / 3.0
				return [p + Vector3(0, h * (t - 0.22 * t * t), 0) + d * h * 0.5 * t * t + side * (j * 2.0 - 1.0) * (1.0 - 0.94 * pow(t, 1.6)), col.darkened(0.35 * (1.0 - t)), Vector2(j * 2.0 - 1.0, t)], false, b)


# ---------------------------------------------------------------- the substances

const HELP := """
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float line(float x, float w) { return 1.0 - smoothstep(w * 0.4, w, abs(x)); }
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
"""

const WOOD := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 col = COLOR.rgb;
	float old = COLOR.a;
	float what = floor(UV2.y);
	float sd = fract(UV2.y) * 61.0;
	float u = UV.x; float v = UV.y;
	float w = length(fwidth(lp)) + 1e-6;
	float hh = 0.0; float rough = 0.72;
	if (what < 0.5) {
		// long grain: growth lines drawn out along the board, wandering, bending round a knot here and there
		float cell = floor(u / 0.46);
		vec2 kc = vec2((cell + 0.25 + 0.5 * h3(vec3(cell, sd, 2.0))) * 0.46, floor(v / 0.2) * 0.2 + 0.03 + 0.14 * h3(vec3(cell, sd, 5.0)));
		vec2 kd = (vec2(u, v) - kc) * vec2(0.5, 1.0);
		float knot = step(0.62, h3(vec3(cell, sd, 9.0)));
		float near = exp(-dot(kd, kd) / 0.00035) * knot;
		float y = v + 0.016 * (n3(vec3(u * 1.6, v * 7.0, sd)) - 0.5) + 0.004 * (n3(vec3(u * 6.0, v * 20.0, sd + 4.0)) - 0.5) + near * 0.011 * sign(kd.y);
		float ring = y * 52.0 + 5.5 * n3(vec3(u * 0.55, y * 11.0, sd + 3.0)) + 1.2 * n3(vec3(u * 0.9, y * 41.0, sd + 5.0));   // (never evenly spaced)
		float t = fract(ring);
		float year = mix(0.5, smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(0.84, 1.0, t)), (1.0 - smoothstep(0.12, 0.45, fwidth(ring))) * (0.35 + 0.65 * n3(vec3(u * 0.8, y * 17.0, sd + 14.0))));
		float fib = mix(0.5, n3(vec3(u * 9.0, y * 520.0, sd)), seen(420.0, w));
		float broad = n3(vec3(u * 1.3, y * 26.0, sd + 8.0));
		// checks: long dark splits that open and close
		float lane = n3(vec3(u * 1.1, v * 31.0, sd + 11.0)) - 0.5;
		float steep = abs(n3(vec3(u * 1.1, v * 31.0 + 0.03, sd + 11.0)) - 0.5 - lane) / 0.00097;
		float open = smoothstep(0.52, 0.75, n3(vec3(u * 2.4, v * 9.0, sd + 21.0)) + 0.12 * old);
		float gap = 0.0006 + 0.0014 * open * old;            // (half as wide, metres)
		float away = abs(lane) / max(steep, 8.0);             // (metres from the middle of it)
		float px = fwidth(v) + 0.0003;
		float crack = (1.0 - smoothstep(gap, gap + px, away)) * min(1.0, 2.5 * gap / px) * open * (0.3 + 0.7 * old);
		col *= 0.66 + 0.2 * year + 0.2 * fib + 0.3 * broad;
		// the weather: silver on what stands proud
		float gray = dot(col, vec3(0.34, 0.5, 0.16));
		col = mix(col, vec3(gray) * vec3(1.1, 1.05, 0.98) + 0.03, old * (0.2 + 0.45 * year * broad));
		col = mix(col, col * vec3(0.34, 0.28, 0.24), crack);
		float heart = smoothstep(0.011, 0.007, length(kd)) * knot;
		col = mix(col, vec3(0.2, 0.12, 0.07) * (0.7 + 0.6 * fract(length(kd) * 420.0)), heart * 0.8);
		// (relief only as fine as the pixels can carry: finer than that it breaks up into combs)
		hh = (year * 0.0005 * (1.0 - smoothstep(0.03, 0.14, fwidth(ring))) + fib * 0.0002 * (1.0 - smoothstep(0.1, 0.35, fwidth(y) * 520.0))) * (0.4 + old)
			+ broad * 0.0007 - crack * 0.0022 * smoothstep(0.7, 2.5, gap / px);
		rough = 0.66 + 0.18 * old - 0.06 * year;
	} else if (what < 1.5) {
		// a sawn end: its rings, split from the heart outward
		vec2 q = UV - vec2(0.05 * sin(sd), -0.07 + 0.04 * cos(sd));
		float r = length(q);
		float an = atan(q.y, q.x);
		float ring = fract(r * 130.0 + 1.2 * n3(vec3(q * 30.0, sd)));
		float year = mix(0.5, smoothstep(0.0, 0.7, ring) * (1.0 - smoothstep(0.86, 1.0, ring)), seen(130.0, w));
		float ray = line(n3(vec3(an * 7.0, sd, r * 6.0)) - 0.5, 0.05) * smoothstep(0.45, 0.7, n3(vec3(an * 3.0, r * 9.0, sd + 3.0)));
		col *= 0.6 + 0.26 * year + 0.2 * n3(vec3(UV * 90.0, sd));
		col *= 1.0 - 0.6 * ray;
		hh = year * 0.0004 - ray * 0.0014;
		rough = 0.85;
	} else {
		// torn fibers
		float fib = n3(vec3(UV.x * 260.0, UV.y * 90.0, sd)) * 0.6 + n3(vec3(UV.x * 90.0, UV.y * 40.0, sd + 2.0)) * 0.4;
		col *= 0.5 + 0.8 * fib;
		hh = fib * 0.0016;
		rough = 0.9;
	}
	// mud up from the ground
	float mud = smoothstep(0.34, 0.0, lp.y + (fb(lp * 11.0) - 0.5) * 0.4);
	col = mix(col, vec3(0.33, 0.26, 0.18) * (0.75 + 0.5 * n3(lp * 60.0)), mud * 0.5);
	rough = mix(rough, 0.95, mud * 0.6);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	NORMAL = bump(NORMAL, VERTEX, hh);
}
"""

const CLOTH := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
NOISE
void fragment() {
	vec3 col = COLOR.rgb;
	float dirt = COLOR.a;
	float u = UV.x; float v = UV.y;
	float w = max(fwidth(u), fwidth(v)) + 1e-6;
	float sewn = step(0.5, UV2.y);
	// a coarse plain weave, threads of uneven thickness
	float over = sin(u * 1900.0) * sin(v * 1900.0) * seen(650.0, w);
	float slub = n3(vec3(u * 16.0, v * 260.0, 1.0)) * 0.5 + n3(vec3(u * 260.0, v * 16.0, 5.0)) * 0.5;
	slub = mix(0.5, slub, seen(130.0, w));
	float broad = fb(vec3(u * 2.3, v * 1.7, 3.0 + 9.0 * sewn));
	col *= 0.8 + 0.18 * slub + 0.1 * broad + 0.05 * over;
	// where rain ran down it and dried
	float pool = fb(vec3(u * 1.7, v * 1.5, 14.0)) + (n3(vec3(u * 13.0, v * 13.0, 11.0)) - 0.5) * 0.05;
	float ring = line(pool - 0.54, 0.014) + 0.6 * line(pool - 0.6, 0.011);
	col = mix(col, col * vec3(0.72, 0.61, 0.46), clamp(ring, 0.0, 1.0) * 0.14 * smoothstep(0.3, 0.7, n3(vec3(u * 5.0, v * 5.0, 31.0))));
	col *= mix(vec3(1.0), vec3(0.97, 0.94, 0.88), smoothstep(0.48, 0.62, pool));
	float streak = n3(vec3(u * 19.0, v * 1.3, 3.0)) * 0.6 + n3(vec3(u * 57.0, v * 2.6, 6.0)) * 0.4;
	col *= 1.0 - 0.07 * smoothstep(0.5, 0.8, streak);
	// the road, most of it at the hem
	float mud = smoothstep(0.62, 0.05, 1.0 - dirt + 0.55 * (fb(vec3(u * 7.0, v * 7.0, 21.0)) - 0.5));
	col = mix(col, vec3(0.42, 0.33, 0.22) * (0.75 + 0.5 * slub), mud * 0.5);
	float hh = over * 0.0002 + slub * 0.0004 + broad * 0.002 + n3(vec3(u * 8.0 + v * 1.3, v * 1.1, 8.0)) * 0.016 + n3(vec3(u * 17.0 - v * 2.0, v * 2.3, 18.0)) * 0.005;   // (it hangs in small folds)
	float vis = 1.0 - smoothstep(0.003, 0.014, w);
	if (sewn < 0.5) {
		// widths of cloth lapped and sewn together over the middle of each bay
		float d = abs(mod(u + 0.02, 0.66) - 0.02);
		float lap = 1.0 - smoothstep(0.018, 0.018 + max(w, 0.0012), d);
		float edge = line(d - 0.0185, 0.0022 + w);
		float dash = smoothstep(0.2, 0.35, abs(fract(v * 95.0) - 0.5) * 2.0);
		float th = line(d - 0.0135, 0.0014 + 0.6 * w) * dash;
		col *= 1.0 - 0.26 * edge * mix(0.45, 1.0, vis);
		col = mix(col, vec3(0.9, 0.84, 0.7), th * vis * 0.6);
		hh += (lap * 0.0012 + th * 0.0005) * vis;
		// the hem's stitching
		float run = abs(u) > 1.85 ? v : u;
		float hem = line(UV2.x - 0.05, 0.0016 + 0.6 * w) * smoothstep(0.2, 0.35, abs(fract(run * 95.0) - 0.5) * 2.0);
		col = mix(col, vec3(0.5, 0.42, 0.3), hem * vis * 0.7);
	} else {
		float d = UV2.x;
		float st = line(d - 0.009, 0.0024 + 0.5 * w) * smoothstep(0.1, 0.3, abs(fract((u + v) * 62.0) - 0.5) * 2.0);
		col *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.004, d));
		col = mix(col, vec3(0.3, 0.2, 0.12), st * vis * 0.9);
		hh += smoothstep(0.0, 0.004, d) * 0.001;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
	BACKLIGHT = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(1.7)) * 0.5;
	// (the sun through the cloth: whether it is in the shade is asked just over it, or it shades itself in specks)
	if (!FRONT_FACING) { LIGHT_VERTEX = VERTEX - NORMAL * 0.035; }
	NORMAL = bump(NORMAL, VERTEX, hh);
}
"""

const BALE := """
shader_type spatial;
render_mode diffuse_burley;
NOISE
// straws `wid` thick and `len` long lying along x: how high one is here (0 a gap) and a number of its own
vec2 straws(vec2 p, float wid, float len, float s) {
	float row = floor(p.y / wid);
	float x = p.x / len + h3(vec3(row, s, 1.7)) * 9.0;
	float id = floor(x);
	float a = h3(vec3(id, row, s + 3.1));
	float y = (fract(p.y / wid) - 0.5) * 2.0 + (a - 0.5) * 0.5;
	float body = sqrt(max(1.0 - y * y * 1.5, 0.0)) * smoothstep(0.5, 0.46, abs(fract(x) - 0.5));
	return vec2(body * step(0.3, a), fract(a * 17.3));
}
// how high the uppermost of them lies, and its number; `big` times life size
vec2 thatch(vec2 p, float big) {
	vec2 best = vec2(0.0, 0.5);
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		float an = i == 0 ? 0.05 : (i == 1 ? -0.19 : (i == 2 ? 0.34 : 0.85));
		vec2 q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * p;
		vec2 s = straws(q, (0.0052 + 0.0009 * f) * big, (0.085 + 0.02 * f) * big, f * 7.0 + 1.0 + big);
		float z = s.x * (0.45 + 0.55 * fract(s.y * 7.7)) * (i == 3 ? 0.8 : 1.0);
		if (z > best.x) { best = vec2(z, s.y); }
	}
	return best;
}
void fragment() {
	vec3 col = COLOR.rgb;
	float w = max(length(fwidth(UV)), 1e-6);
	vec2 p = UV + 0.007 * vec2(n3(vec3(UV * 9.0, 1.0)), n3(vec3(UV * 9.0, 5.0)));
	// from further off it is tufts one sees, twice, four, eight times a straw's size
	float lod = clamp(log2(w / 0.0021), 0.0, 3.0);
	float b0 = exp2(floor(lod));
	vec2 near = thatch(p, b0);
	vec2 next = thatch(p, b0 * 2.0);
	float f = smoothstep(0.25, 0.75, fract(lod));
	float high = mix(near.x, next.x, f);
	float own = mix(near.y, next.y, f);
	float k = 1.0 - smoothstep(0.012, 0.03, w);
	float clump = n3(vec3(UV.x * 6.0, UV.y * 13.0, 12.0));
	col *= mix(0.76, 0.3 + 0.86 * high, k) * (0.86 + 0.26 * clump);
	col = mix(col, col * vec3(1.08, 1.08, 1.2), smoothstep(0.55, 0.95, own) * 0.8 * k);
	col = mix(col, col * vec3(0.9, 0.95, 0.78), smoothstep(0.2, 0.05, own) * 0.7 * k / b0);   // (a stalk cut green)
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	NORMAL = bump(NORMAL, VERTEX, high * 0.0024 * k * min(b0, 3.0) + clump * 0.004);
}
"""
