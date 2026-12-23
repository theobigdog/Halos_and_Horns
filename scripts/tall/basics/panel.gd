# The basics' cutting table (Dec 22): what the second round of tops is cut from, over cloth.gd's Shell (how a top hangs), its
# sleeves and its shader. knits.gd (henley, sweater), fronts.gd (shirts and jackets that open) and tank.gd build with it.
#   Weave            where a point of a top lies on the cloth it was cut from: `u` metres round, the same stripe from the hem
#                    up to the shoulder (cloth.gd's own UV follows the body's angles: its lines would lean in to the neck)
#   body(...)        the body of a top, closed or open down the front, in any columns (closed_cols, Front.cols)
#   Front            the two edges of an open front: where they run, how far they stand off, how they turn in
#   collar(...)      a folded collar with points on its stand       ring(...)  a band round the neck of any cross-section,
#                    closed or with two ends (crew collars, ribbed and standing ones)
#   roll(...)        a shirt's sleeve rolled up      sleeve(...)  cloth.gd's sleeve in another cloth
#   disc(...)        an oval patch that follows what it is sewn on      buttonhole(...)
# Every point is a function of the body's surface: no RNG. Model space at rest.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const Fit = preload("res://scripts/tall/basics/fit.gd")
const Table = preload("res://scripts/tall/basics/body_table.gd")

const FRONT := PI * 0.5          # (a torso's angle: straight ahead)
const ROUND := TAU * 0.17        # a top's girth on its cloth (cloth.gd's ROUND)
const HEM_LIP := [[-0.0012, -0.0014], [0.0004, -0.0034], [0.018, -0.0042]]


# ================================================================ where a point lies on the cloth

class Weave:
	const REF := 1.6             # (the height the cloth is measured round at)
	const N := 48
	var arcs := PackedFloat32Array()      # 0 ahead .. N behind: metres round from the front's middle, ROUND / 2 behind
	var xs := PackedFloat32Array()        # how far to the side each of them is
	var wide := 0                         # the widest

	func _init(sh) -> void:
		var sum := 0.0
		var was := Vector2.ZERO
		for i in N + 1:
			var th := PI * i / N
			var r: float = (sh.radius(REF, th) + sh.radius(REF, -th)) * 0.5
			var p := Vector2(sin(th) * r, cos(th) * r)
			if i > 0:
				sum += p.distance_to(was)
			was = p
			arcs.append(sum)
			xs.append(p.x)
			if p.x > xs[wide]:
				wide = i
		for i in N + 1:
			arcs[i] *= ROUND * 0.5 / sum

	# (the arc on the front, or behind, at x to the side; past the body's side it runs straight on)
	func _across(x: float, front: bool) -> float:
		var most := xs[wide] * 0.88
		var over := maxf(x - most, 0.0)
		x = minf(x, most)
		var i := 0 if front else N
		var d := 1 if front else -1
		while i != wide and xs[i + d] < x:
			i += d
		var x0 := xs[i]
		var x1 := xs[i + d]
		return lerpf(arcs[i], arcs[i + d], clampf((x - x0) / maxf(x1 - x0, 1e-6), 0.0, 1.0)) + over * d

	func u(p: Vector3) -> float:
		var th := atan2(p.x, p.z - Cut.AXIS_Z)
		var t := absf(th) / PI * N
		var i := mini(int(t), N - 1)
		var out := lerpf(arcs[i], arcs[i + 1], t - i)
		var k := smoothstep(REF, REF + 0.07, p.y) * smoothstep(0.12, 0.45, absf(cos(th)))
		if k > 0.0:
			out = lerpf(out, _across(absf(p.x), cos(th) > 0.0), k)
		return out * (1.0 if p.x >= 0.0 else -1.0)


# ================================================================ the body of a top

# The heights of a body's rows, from the neckline (as at the shoulder) down to `end`.
static func rows(sh, end: float, step := 0.021, top_step := 0.0085) -> Array:
	var ys := []
	var top: Array = sh.c.fig.torso_ys(1.62, 1.9035)
	for i in range(top.size() - 1, -1, -1):
		if ys.is_empty() or i == 0 or float(ys[-1]) - float(top[i]) > top_step + 0.008 * smoothstep(1.88, 1.8, float(top[i])):
			ys.append(float(top[i]))
	var n := int(ceil((1.62 - end) / step))
	for i in range(1, n + 1):
		ys.append(lerpf(1.62, end, float(i) / n))
	return ys


# Columns all the way round, from the middle of the back over his left, the front and his right: [[angle, off, edge, inner]].
# `more`: angles round the front's middle to put in besides (a slit's sides).
static func closed_cols(n: int, more := []) -> Array:
	var at := []
	for j in n + 1:
		var a := -PI * 0.5 + TAU * j / n
		var near := false
		for m: float in more:
			near = near or absf(a - FRONT - m) < TAU / n * 0.45
		if not near:
			at.append(a)
	for m: float in more:
		at.append(FRONT + m)
	at.sort()
	var out := []
	for a: float in at:
		out.append([a, 0.0, 1.0, false])
	return out


# The body: `ys` its rows, cols(i) -> row i's columns (all as many): [angle, how far off the shell, how far from an edge that is
# stitched (1: none), is it the cloth's inside]. o: "part", "tint", "hem" (turned up; false: goes on in ribbing), "u0" (which
# way round the first column is), "arm_x" (where a sleeve's cloth takes over), "hem_y" (where the hem is, if not the shell's), "tints" (a colour a row).
static func body(b, sh, nl, ys: Array, cols: Callable, o: Dictionary, fix: Array, weave: Weave) -> int:
	var c = sh.c
	var tab = Table.of(c.kind)
	tab.need_torso()
	var part := float(o["part"])
	var tint: Color = o["tint"]
	var hem: bool = o.get("hem", true)
	var lips := HEM_LIP if hem else []
	var grid := []
	var us := []
	var all_cols := []
	for i in ys.size() + lips.size():
		var k := mini(i, ys.size() - 1)
		var cs: Array = cols.call(k)
		all_cols.append(cs)
		var row := []
		var ur := []
		var was := float(o.get("u0", ROUND * 0.5))
		for e: Array in cs:
			var a: float = e[0]
			var y: float = sh.drop(Cloth._row_y(ys[k], a, nl), a)
			var off: float = e[1]
			if i >= ys.size():
				y += float(lips[i - ys.size()][0])
				off += float(lips[i - ys.size()][1]) * (0.3 if e[3] else 1.0)
			var p: Vector3 = sh.at(y, a, off)
			if o.has("arm_x") and p.y > 1.74:
				# (round the armhole the sleeve lies on top: two cloths in one place flicker, and with the arm down this one came through)
				var in_k := smoothstep(float(o["arm_x"]) - 0.035, float(o["arm_x"]) - 0.008, absf(p.x)) * smoothstep(1.74, 1.77, p.y)
				if in_k > 0.0:
					p -= (c.torso_n(y, a) as Vector3) * 0.009 * in_k
			elif y > 1.8 and not o.has("arm_x") and not sh is Outer:
				var n: Vector3 = tab.normal(y, a)
				p -= n * Cloth._under_collar(sh, nl, y, a, p, n)
			row.append(p)
			var u := weave.u(p)
			u += roundf((was - u) / ROUND) * ROUND
			was = u
			ur.append(u)
		grid.append(row)
		us.append(ur)
	b.group()
	var base := T.sheet(b, grid, false, func(p: Vector3) -> Vector3: return p - Vector3(0.0, minf(p.y, 1.62), Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(us[i][j], (grid[i][j] as Vector3).y),
			func(i: int, j: int) -> Vector2: return Vector2(float(ys[i]) - float(o.get("hem_y", sh.hem)) if hem and i < ys.size() else 1.0, all_cols[i][j][2]),
			func(i: int, j: int) -> Color:
				if i >= ys.size() or all_cols[i][j][3]:
					return T.shade(tint, 0.6)
				var p: Vector3 = grid[i][j]
				var ao := 1.0
				if p.y < 1.6:
					ao = lerpf(1.0, 0.8 + 0.2 * smoothstep(0.0, 0.0055, sh.fold(p.y, atan2(p.x, p.z - Cut.AXIS_Z))), smoothstep(1.6, 1.5, p.y))
				return T.shade(o["tints"][i] if o.has("tints") else tint, ao),
			func(_i: int) -> float: return part)
	var n: int = grid[0].size()
	for i in ys.size():
		var y := float(ys[i])
		var w := smoothstep(1.7, 1.76, y) * 0.9
		for j in n:
			if all_cols[i][j][3]:
				continue
			var p: Vector3 = grid[i][j]
			var away := 1.0 if float(all_cols[i][j][2]) > 0.03 else 0.35
			if w > 0.0:
				fix.append([base + i * n + j, soft_n(tab, p.y, all_cols[i][j][0]), w * away * lerpf(smoothstep(0.06, 0.11, absf(p.x)), 1.0, smoothstep(1.78, 1.83, y))])
			Cloth._armpit(fix, base + i * n + j, p, sh.woman)
	return base


# The body's normal evened out up and down (from its table).
static func soft_n(tab, y: float, a: float) -> Vector3:
	var n := Vector3.ZERO
	for d: float in [-0.03, -0.015, 0.0, 0.015, 0.03]:
		n += tab.normal(y + d, a)
	return n.normalized()


# ================================================================ an open front

# The front's two edges. edges: [[height, how far to his left the left one is, how far to his right the right one], ...] from the
# top down (they may pass each other: a buttoned front). lift(y) -> how far an edge stands off; over: his left one lies this much
# over the right.
class Front:
	var sh
	var nl
	var left := []
	var right := []
	var lift: Callable
	var over := 0.0
	var turn := 0.026            # how far the edge is turned in
	var n := 44
	var ys := []
	var inside := 0.0042         # how thick it is there

	func _init(shell, neck, edges: Array, lift_of: Callable, lap := 0.0) -> void:
		sh = shell
		nl = neck
		lift = lift_of
		over = lap
		for i in range(edges.size() - 1, -1, -1):
			var e: Array = edges[i]
			left.append([float(e[0]), _angle(e[0], e[1])])
			right.append([float(e[0]), _angle(e[0], -float(e[2]))])

	# (the torso's angle where the shell is x to the side in front)
	func _angle(y: float, x: float) -> float:
		var lo := 0.2
		var hi := PI - 0.2
		for i in 13:
			var mid := (lo + hi) * 0.5
			if sh.at(y, mid).x > x:
				lo = mid
			else:
				hi = mid
		return (lo + hi) * 0.5

	func a_left(y: float) -> float:
		return K.curve(left, y)

	func a_right(y: float) -> float:
		return K.curve(right, y)

	# how far off the shell the edge itself is
	func off(y: float, side: float) -> float:
		return float(lift.call(y, side)) + (over if side > 0.0 else 0.0)

	# metres to a radian there
	static func per(y: float) -> float:
		return lerpf(0.165, 0.105, smoothstep(1.72, 1.87, y))

	func cols(i: int) -> Array:
		var y: float = Cloth._row_y(ys[i], FRONT, nl)
		var m := 1.0 / per(y)
		var al := a_left(y)
		var ar := a_right(y)
		var out := []
		for side: float in [1.0, -1.0]:
			var top := off(y, side)
			var flat := over if side > 0.0 else 0.0
			var one := []
			for e: Array in [[turn, -inside, true], [0.0016, -inside, true], [0.0, -inside * 0.4, false], [0.0018, 0.0, false], [0.014, 0.0, false], [0.03, 0.0, false], [0.055, 0.0, false]]:
				var d: float = e[0]
				var k := smoothstep(0.1, 0.0, d)
				one.append([(al - d * m) if side > 0.0 else (ar + d * m), top * k + flat * smoothstep(0.12, 0.04, d) * (1.0 - k) + float(e[1]), 1.0 if e[2] else d, e[2]])
			if side > 0.0:
				out.append_array(one)
				var a0 := al - 0.055 * m
				var a1 := ar + 0.055 * m - TAU
				for j in range(1, n):
					var a := lerpf(a0, a1, float(j) / n)
					var dl := (al - a) / m
					var dr := (a + TAU - ar) / m
					out.append([a, off(y, 1.0) * smoothstep(0.1, 0.0, dl) + off(y, -1.0) * smoothstep(0.1, 0.0, dr), 1.0, false])
			else:
				one.reverse()
				for e: Array in one:
					e[0] = float(e[0]) - TAU
				out.append_array(one)
		return out

	# A point `d` in from an edge at height y, e off its cloth (side 1: his left one).
	func at(side: float, y: float, d: float, e := 0.0) -> Vector3:
		var m := 1.0 / per(y)
		var a := a_left(y) - d * m if side > 0.0 else a_right(y) + d * m
		return sh.at(y, a, off(y, side) * smoothstep(0.1, 0.0, d) + e)

	# A point of the open cloth as cloth.gd's on_top has them (q.x along from the front's middle, + to his left).
	func skin(q: Vector2, e: float) -> Vector3:
		var a := FRONT - q.x / 0.17
		var side := 1.0 if q.x > 0.0 else -1.0
		var d := ((a_left(q.y) - a) if side > 0.0 else (a - a_right(q.y))) * per(q.y)
		return sh.at(q.y, a, off(q.y, side) * smoothstep(0.1, 0.0, d) + e)

	# That as a surface for trim.gd: q.x in from the edge, q.y the height.
	func on(side: float) -> Callable:
		return func(q: Vector2, e: float) -> Vector3: return at(side, sh.drop(q.y, FRONT) if q.y < sh.hem + 0.19 else q.y, q.x, e)


# ================================================================ round the neck

# Heights at the distances `ss` along the surface from y on column a (all up, or all down).
static func walk(c, a: float, y: float, ss: Array) -> Array:
	var out := []
	var gone := 0.0
	var p: Vector3 = c.torso(y, a)
	for s: float in ss:
		var st := signf(s) * 0.004
		while absf(s) - gone > 1e-5:
			var y2 := clampf(y + st, 1.0, 1.955)
			var q: Vector3 = c.torso(y2, a)
			var l := maxf(q.distance_to(p), 1e-6)
			if gone + l >= absf(s):
				y = lerpf(y, y2, (absf(s) - gone) / l)
				p = c.torso(y, a)
				gone = absf(s)
				break
			gone += l
			y = y2
			p = q
			if y2 <= 1.0 or y2 >= 1.955:
				break
		out.append(y)
	return out


# A band round the neck: prof is [up from the seam, off the skin, light, across 0 .. 1]. a0 .. a1: from his left end round behind to
# his right (nothing: all the way). ends(t) -> [how much of its height, how far off] at t of the way round.
static func ring(b, c, nl, prof: Array, n: int, tint: Color, part: float, a0 := INF, a1 := INF, ends = null) -> int:
	var closed := a0 == INF
	var grid := []
	for i in prof.size():
		grid.append([])
	var m := n if closed else n + 1
	var ups := []
	for e: Array in prof:
		if float(e[0]) > 0.0 and not float(e[0]) in ups:
			ups.append(float(e[0]))
	ups.sort()
	var len := 0.0
	var along := [0.0]
	var was := Vector3.ZERO
	for j in m:
		var t := float(j) / n
		var a := TAU * t if closed else lerpf(a0, a1, t)
		var k: Array = ends.call(t) if ends != null else [1.0, 0.0]
		var y0: float = nl.y(a)
		var hs := walk(c, a, y0, ups.map(func(u: float) -> float: return u * float(k[0])))
		var shut := 0.0 if closed or (j > 0 and j < n) else 0.8      # (its two ends are sewn flat)
		for i in prof.size():
			var s := float(prof[i][0])
			var y := y0 + s if s <= 0.0 else float(hs[ups.find(s)])
			grid[i].append(c.torso(y, a, lerpf(float(prof[i][1]), (float(prof[2][1]) + float(prof[-3][1])) * 0.5, shut) + float(k[1]) * smoothstep(0.0, float(ups[-1]), s)))
		var p: Vector3 = grid[0][j]
		if j > 0:
			len += p.distance_to(was)
			along.append(len)
		was = p
	along.append(len + (grid[0][0] as Vector3).distance_to(was))
	# (a whole number of ribs round)
	var fit := 1.0
	if closed:
		fit = roundf(float(along[-1]) / 0.0109) * 0.0109 / float(along[-1])
	b.group()
	return T.sheet(b, grid, closed, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(float(along[j]) * fit, float(prof[i][0])),
			func(i: int, _j: int) -> Vector2: return Vector2(1.0, float(prof[i][3]) if prof[i].size() > 3 else 1.0),
			func(i: int, _j: int) -> Color: return T.shade(tint, prof[i][2]),
			func(_i: int) -> float: return part)


# A folded collar from his left end (angle a0) round behind to his right (a1). q: "stand" [behind, in front] its height, "leaf"
# [behind, at the side, at the point] how far it falls from the seam, "out" how far its points spread (radians), "d" off the skin,
# "part", "tint", "n".
static func collar(b, sh, nl, a0: float, a1: float, q: Dictionary) -> Dictionary:
	var c = sh.c
	var n := int(q.get("n", 34))
	var stand: Array = q["stand"]
	var leaf: Array = q["leaf"]
	var d := float(q["d"])
	var tint: Color = q["tint"]
	var cols := []
	var edge := []
	for j in n + 1:
		var t := float(j) / n
		t = lerpf(t, t - 0.05 * sin(TAU * t), 0.8)       # (closer steps toward the points)
		var a := lerpf(a0, a1, t)
		var near := minf(t, 1.0 - t) * 2.0
		var side := -1.0 if t < 0.5 else 1.0
		var y0: float = nl.y(a)
		var hs := lerpf(float(stand[1]), float(stand[0]), smoothstep(0.0, 0.6, near))
		var up := walk(c, a, y0, [hs * 0.5, hs])
		# (straight to its points)
		var tip := maxf(1.0 - near / 0.3, 0.0)
		var len := lerpf(lerpf(float(leaf[1]), float(leaf[2]), tip), float(leaf[0]), smoothstep(0.35, 0.95, near))
		var ae := a + side * float(q["out"]) * tip
		var ye: float = walk(c, ae, nl.y(ae), [-len])[0]
		var nn: Vector3 = c.torso_n(y0, a)
		# (over the shoulders it lies on the sleeve's root, which stands where the body dips under it)
		var root := smoothstep(0.55, 0.9, absf(cos(ae)))
		var e: Vector3 = sh.at(ye, ae, float(q.get("lie", 0.0045)) + (c.dip(ye, ae) + 0.0045) * root)
		var top: Vector3 = c.torso(up[1], a, d + 0.001)
		var f: Vector3 = c.torso(up[1], a, d + 0.0075)
		var ne: Vector3 = (nn + (c.torso_n(ye, ae) as Vector3)).normalized()
		var fold := f + Vector3(0.0, -0.001, 0.0)
		var col := [c.torso(y0 - 0.004, a, d - 0.003), c.torso(up[0], a, d), top, top.lerp(f, 0.5) + Vector3(0.0, 0.0032, 0.0), fold]
		for k: float in [0.35, 0.72]:
			col.append(fold.lerp(e, k) + ne * (0.0065 + 0.0035 * root) * sin(PI * k))
		col.append(e)
		col.append(e.lerp(fold, 0.04) - ne * 0.0032)
		col.append(fold.lerp(e, 0.5) + ne * 0.002)
		cols.append(col)
		edge.append(e + ne * 0.0004)
	# (its ends: each side's last column again, turned under)
	var rows := []
	for i in cols[0].size():
		var row := []
		for j in n + 1:
			row.append(cols[j][i])
		rows.append(row)
	var len2 := [0.0]
	for j in range(1, n + 1):
		len2.append(float(len2[-1]) + (rows[4][j] as Vector3).distance_to(rows[4][j - 1]))
	var light := [0.7, 0.85, 0.95, 1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.55]
	b.group()
	var first: int = b.idx.size()
	var base := T.sheet(b, rows, false, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, Cut.AXIS_Z),
			func(i: int, j: int) -> Vector2: return Vector2(float(len2[j]) - float(len2[-1]) * 0.5, 0.012 * i),
			func(i: int, j: int) -> Vector2:
				if i < 4 or i > 7:
					return Vector2(1.0, 1.0)
				var down: float = (rows[i][j] as Vector3).distance_to(rows[7][j])
				return Vector2(minf(down, minf(float(len2[j]), float(len2[-1]) - float(len2[j])) * 0.95), 1.0),
			func(i: int, _j: int) -> Color: return T.shade(tint, light[i]),
			func(_i: int) -> float: return float(q["part"]))
	_face(b, first, base + 4 * (n + 1), base + 8 * (n + 1), Vector3(0.0, 1.8, Cut.AXIS_Z))
	return {"edge": edge}


# Turns the triangles from `first` on over if those between the points v0 .. v1 look toward `middle` instead of away from it (a sheet
# folded back on itself has as much of it facing either way: trim.gd's vote can't tell).
static func _face(b, first: int, v0: int, v1: int, middle: Vector3) -> void:
	var vote := 0.0
	for t in range(first, b.idx.size(), 3):
		var i: int = b.idx[t]
		var j: int = b.idx[t + 1]
		var k: int = b.idx[t + 2]
		if mini(i, mini(j, k)) >= v0 and maxi(i, maxi(j, k)) < v1:
			vote += ((b.v[j] as Vector3) - b.v[i]).cross((b.v[k] as Vector3) - b.v[i]).dot((b.v[i] as Vector3) - middle)
	if vote > 0.0:
		for t in range(first, b.idx.size(), 3):
			var j: int = b.idx[t + 1]
			b.idx[t + 1] = b.idx[t + 2]
			b.idx[t + 2] = j


# ================================================================ sleeves

# cloth.gd's sleeve in another cloth: `part`, its weave `up` the arm (the UV's y is minus how far out along it), `turns` repeats of
# `p` metres round it. Inside the armhole (x < arm_x) it is the body's cloth.
static func sleeve(b, sh, side: float, tint: Color, fix: Array, part: float, p: float, turns: int, weave: Weave = null, arm_x := 0.0, cuff_part := -1.0) -> void:
	var from: int = b.v.size()
	Cloth._sleeve(b, sh, side, tint, fix, {"x": arm_x, "col": tint, "lift": 0.0} if arm_x > 0.0 else null)
	var plain := Cloth.P_FLEECE if sh.hoodie else Cloth.P_JERSEY
	var row := (18 if sh.hoodie else 20) + 1
	var k := turns * p / (TAU * 0.07)
	var was: PackedVector2Array = b.uv.slice(from)
	for i in range(from, b.v.size()):
		if b.part[i] != plain:
			if cuff_part >= 0.0:
				b.part[i] = cuff_part
			continue
		b.part[i] = part
		var x: float = b.uv[i].y
		var inner := x < arm_x - 1e-5
		if not inner and arm_x > 0.0 and absf(x - arm_x) < 1e-5:
			# (its doubled row: the first of the two is the body's)
			inner = (i - from) >= row and absf(was[i - from - row].y - arm_x) > 1e-5
		if inner and weave != null:
			var q: Vector3 = b.v[i]
			# (the front's cloth in front, the back's behind, changing over under the arm's back: measured round the body like the
			# rest, all the stripes from the one to the other were squeezed into the front of the armhole)
			var u := weave._across(absf(q.x), q.z > (sh.c.arm_c(side, absf(q.x)) as Vector3).z - 0.02)
			b.uv[i] = Vector2(u * side, q.y)
		else:
			b.uv[i] = Vector2(b.uv[i].x * k, -x)
		b.uv2[i] = Vector2.ONE


# The end of a shirt's sleeve rolled up, twice over. at: where the sleeve ends; h: how deep the roll is.
static func roll(b, sh, side: float, h: float, tint: Color, part: float, p: float, turns: int) -> void:
	var c = sh.c
	var x1 := float(sh.o["sleeve"])
	var prof := [[h + 0.001, 0.0002, 0.55], [h + 0.0022, 0.0042, 0.85], [h - 0.002, 0.0074, 1.0], [h * 0.62, 0.0092, 1.0], [h * 0.5, 0.0072, 0.72], [h * 0.46, 0.0104, 0.95],
			[h * 0.2, 0.0112, 1.0], [0.002, 0.0098, 1.0], [-0.0026, 0.0062, 0.85], [-0.0016, 0.0, 0.6], [0.016, -0.0034, 0.5]]
	var rows := []
	var n := 22
	for i in prof.size():
		var e: Array = prof[i]
		var row := []
		for j in n:
			var phi := TAU * j / n
			# (rolled by hand: not quite straight)
			var x := x1 - float(e[0]) - 0.0035 * sin(phi + 0.8 * side) * float(i < 6)
			row.append(c.arm(side, x, phi, Cloth._sleeve_d(sh, minf(x, x1), phi, side) + float(e[1]) + 0.001 * sin(phi * 3.0 + i)))
		rows.append(row)
	b.group()
	T.sheet(b, rows, true, func(q: Vector3) -> Vector3:
			var cc: Vector3 = c.arm_c(side, absf(q.x))
			return Vector3(0.0, q.y - cc.y, q.z - cc.z),
			func(i: int, j: int) -> Vector2: return Vector2(float(j) / n * turns * p, float(prof[i][0]) + p * 0.3),
			func(i: int, _j: int) -> Vector2: return Vector2([0.0, 0.002, 0.006, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0][i], 1.0),
			func(i: int, _j: int) -> Color: return T.shade(tint, prof[i][2]),
			func(_i: int) -> float: return part)


# ================================================================ small things

# An oval patch round `at` that follows the surface (trim.gd's patch is four-sided, its plate flat).
static func disc(b, on: Callable, at: Vector2, rx: float, ry: float, th: float, tint: Color, part: float, n := 18) -> void:
	b.group()
	var base: int = b.v.size()
	var prof := [[1.0, -0.0006, 0.65], [0.985, th * 0.8, 1.0], [0.8, th, 1.0], [0.42, th, 1.0], [0.0, th, 1.0]]
	for e: Array in prof:
		b.paint(T.shade(tint, e[2]), part)
		for j in n + 1:
			var q := Vector2(cos(TAU * j / n) * rx, sin(TAU * j / n) * ry) * float(e[0])
			b.add(on.call(at + q, float(e[1])), at + q, Vector2(1.0, 1.0))
	var o: Vector3 = b.v[base + (n + 1) * 2]
	var out := T.nrm(on, at + Vector2(rx * 0.8, 0.0))
	T.join(b, base, prof.size(), n + 1, ((b.v[base + (n + 1) * 3] as Vector3) - o).cross((b.v[base + (n + 1) * 2 + 1] as Vector3) - o).dot(out) > 0.0)


# The flat of a surface round q (a garment's own metres are only nearly metres: a button on them comes out oval).
static func spot(on: Callable, q: Vector2, d := 0.0) -> Callable:
	return T.flat(on.call(q, d), T.nrm(on, q, d))


# A round button.
static func button(b, on: Callable, at: Vector2, r: float, tint: Color, part: float, d := 0.0) -> void:
	T.button(b, spot(on, at, d), Vector2.ZERO, r, tint, part)


# A stitched slit, `w` long.
static func buttonhole(b, over: Callable, q: Vector2, w: float, tint: Color, dir := Vector2.UP, d := 0.0) -> void:
	var on := spot(over, q, d)
	var at := Vector2.ZERO
	for s: float in [-1.0, 1.0]:
		var side := Vector2(-dir.y, dir.x) * 0.0017 * s
		T.piping(b, T.run(on, [at + side - dir * w * 0.5, at + side, at + side + dir * w * 0.5], 0, 0.0003, false), 0.0016, tint, T.P_SATIN)


# Cuts a hole: the bag's triangles from `first` on are clipped to where out(p) < 0, cleanly through the ones it crosses. Returns the
# cut's edge as lines of points, end to end.
static func cut(b, first: int, out: Callable) -> Array:
	var f := {}
	var keep := PackedInt32Array(b.idx.slice(0, first))
	var made := {}
	var next := {}           # (the edge's pieces: position -> the positions it is joined to)
	var at := {}
	var cross := func(i: int, j: int) -> int:
		var key := Vector2i(mini(i, j), maxi(i, j))
		if not made.has(key):
			var t: float = f[i] / (f[i] - f[j])
			b.v.append((b.v[i] as Vector3).lerp(b.v[j], t))
			b.col.append((b.col[i] as Color).lerp(b.col[j], t))
			b.uv.append((b.uv[i] as Vector2).lerp(b.uv[j], t))
			b.uv2.append((b.uv2[i] as Vector2).lerp(b.uv2[j], t))
			b.part.append(b.part[i])
			b.grp.append(b.grp[i])
			b.wfn.append(b.wfn[i])
			made[key] = b.v.size() - 1
		return made[key]
	for t in range(first, b.idx.size(), 3):
		var tri := [b.idx[t], b.idx[t + 1], b.idx[t + 2]]
		var ins := 0
		for i: int in tri:
			if not f.has(i):
				f[i] = float(out.call(b.v[i]))
			ins += int(f[i] < 0.0)
		if ins == 3:
			keep.append_array(tri)
		if ins == 0 or ins == 3:
			continue
		var poly := []
		var edge := []
		for k in 3:
			var i: int = tri[k]
			var j: int = tri[(k + 1) % 3]
			if f[i] < 0.0:
				poly.append(i)
			if (f[i] < 0.0) != (f[j] < 0.0):
				var x: int = cross.call(i, j)
				poly.append(x)
				edge.append(x)
		for k in range(1, poly.size() - 1):
			keep.append_array([poly[0], poly[k], poly[k + 1]])
		var ks := []
		for x: int in edge:
			var kk := Vector3i(((b.v[x] as Vector3) * 5000.0).round())
			at[kk] = b.v[x]
			ks.append(kk)
		if ks[0] != ks[1]:
			for w in 2:
				if not next.has(ks[w]):
					next[ks[w]] = []
				next[ks[w]].append(ks[1 - w])
	b.idx = keep
	var lines := []
	var used := {}
	# (open lines from their ends first, then what goes all the way round)
	for whole in [false, true]:
		for start: Vector3i in next:
			if used.has(start) or (not whole and next[start].size() != 1):
				continue
			var line := []
			var k := start
			while true:
				used[k] = true
				line.append(at[k])
				var on := false
				for q: Vector3i in next[k]:
					if not used.has(q):
						k = q
						on = true
						break
				if not on:
					break
			if whole:
				line.append(line[0])
			if line.size() > 3:
				lines.append(line)
	return lines


# A line of points made even: `step` apart, its little corners smoothed away.
static func even(line: Array, step: float) -> Array:
	var closed: bool = line[0] == line[-1]
	var pts := line
	for r in 3:
		var out := []
		for i in pts.size():
			if not closed and (i == 0 or i == pts.size() - 1):
				out.append(pts[i])
				continue
			var a: Vector3 = pts[i - 1] if i > 0 else pts[pts.size() - 2]
			var e: Vector3 = pts[i + 1] if i < pts.size() - 1 else pts[1]
			out.append((pts[i] as Vector3) * 0.5 + (a + e) * 0.25)
		pts = out
	var len := 0.0
	for i in pts.size() - 1:
		len += (pts[i] as Vector3).distance_to(pts[i + 1])
	var n := maxi(int(round(len / step)), 2)
	var out := [pts[0]]
	var gone := 0.0
	var next := len / n
	for i in pts.size() - 1:
		var l := (pts[i] as Vector3).distance_to(pts[i + 1])
		while gone + l >= next - 1e-6 and out.size() < n:
			out.append((pts[i] as Vector3).lerp(pts[i + 1], (next - gone) / maxf(l, 1e-6)))
			next += len / n
		gone += l
	if not closed:
		out.append(pts[-1])
	return out


# A mesh without the points no triangle uses.
static func compact(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n: int = arr[Mesh.ARRAY_VERTEX].size()
	var to := PackedInt32Array()
	to.resize(n)
	to.fill(-1)
	var from := PackedInt32Array()
	for t in idx.size():
		if to[idx[t]] < 0:
			to[idx[t]] = from.size()
			from.append(idx[t])
		idx[t] = to[idx[t]]
	arr[Mesh.ARRAY_INDEX] = idx
	for k in Mesh.ARRAY_MAX:
		if k == Mesh.ARRAY_INDEX or arr[k] == null:
			continue
		var was = arr[k]
		var per: int = was.size() / n
		var out = was.duplicate()
		out.resize(from.size() * per)
		for i in from.size():
			for q in per:
				out[i * per + q] = was[from[i] * per + q]
		arr[k] = out
	return Cut.packed(arr)


# The mesh of a bag of cloth, its normals settled.
static func finish(b, fix: Array, elbow := 0.0) -> ArrayMesh:
	var m := Cloth._settle(b.commit(), fix)
	if elbow > 0.0:
		Cloth._elbow(m, elbow)
	return m


# Puts a top on: its skin (sleeve: where the bare arm begins to show), its cloth in the family's one shader, its fit.
static func put(sk: Skeleton3D, prefix: String, skin_hex: String, o: Dictionary, nl, sleeve_x: float, m: ArrayMesh) -> void:
	Cut.on(sk).put_skin_top(sk, prefix, skin_hex, nl, sleeve_x)
	K.put(sk, prefix + "Cloth", m, Cloth.look_mat(o, Cloth.col(o.get("stitch", ""), Cloth.col(o["cloth"]).darkened(0.16))))
	Fit.attach(sk, prefix)


# A long sleeve as a hoodie's (folds down to its snug cuff) for a body cut as a tee: on the shoulder it lies as the tee does.
class Long extends Cloth.Shell:
	func _init(cut, opts: Dictionary, off: float) -> void:
		super(cut, opts.merged({"cut": "hoodie", "hoodless": true}, true))
		lie = off

	func sloped(p: Vector3) -> Vector3:
		hoodie = false
		var q := super(p)
		hoodie = true
		return q

	func yoke(p: Vector3, n: Vector3) -> float:
		hoodie = false
		var y := super(p, n)
		hoodie = true
		return y


# A shell worn over something: this far off the body at its closest; its shirt-tail hem ragged where it is burnt ("ragged").
class Outer extends Cloth.Shell:
	func _init(cut, opts: Dictionary, off: float) -> void:
		lie = off
		super(cut, opts)
		lie = off

	# (the woman's torso works out a table for every new angle it is asked at, 0.5 ms each, and an open front's columns are at
	# other angles in every row: 3 s a shirt. Between fixed angles instead: within 0.04 mm.)
	func at(y: float, a: float, e := 0.0) -> Vector3:
		if not woman:
			return super(y, a, e)
		var f := a / TAU * 144.0
		var i := floorf(f)
		var p := super(y, i / 144.0 * TAU, e)
		return p if f - i < 1e-4 else p.lerp(super(y, (i + 1.0) / 144.0 * TAU, e), f - i)

	func low(a: float) -> float:
		var y := super(a)
		if o.get("ragged", 0.0) > 0.0:
			y += float(o["ragged"]) * (0.5 * sin(a * 11.0 + 0.7) + 0.6 * sin(a * 17.0 + 2.0) * sin(a * 3.0) + 0.35 * sin(a * 7.0 + 4.0))
		return y
