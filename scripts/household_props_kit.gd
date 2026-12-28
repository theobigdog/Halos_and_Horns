# The tools the household and laundry props are built with (Dec 27): cloth that hangs, cloth that is folded, boards, sticks, turned wood.
# They fill the same buckets as electronics_kit.gd (EK: plastic, enamel, metal, lamps, glass), "part|material"; what is woven, grown or sawn
# goes into "<part>|soft" (household_props_look.gd). Everything has its normals written, uvs are metres.
extends RefCounted

const EK = preload("res://scripts/electronics_kit.gd")
const S = preload("res://scripts/finish2_b18.gd")
const SW = preload("res://scripts/finish_switches.gd")

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)

# the sorts of "soft"; a seed is one of these and a fraction of its own behind the point
const WEAVE := 0.0
const STRIPE := 1.0
const CHECK := 2.0
const DOTS := 3.0
const DENIM := 4.0
const KNIT := 5.0
const TERRY := 6.0
const WOOD := 7.0
const STRAW := 8.0
const WICKER := 9.0
const YARN := 10.0
const PLUME := 11.0
const CARD := 12.0
const WIRE := 13.0
const RIBBON := 14.0
const TUMBLE := 15.0

const BRASS := Color(0.86, 0.64, 0.30)
const CHROME := Color(0.80, 0.82, 0.85)
const CREAM := Color(0.94, 0.91, 0.83)


# ---------------------------------------------------------------- skins

# A sheet through rows of places, its normals worked out from its neighbors: [[Vector3, ...], ...]. o: "closed" (each row runs round), "pat" (the
# size of its pattern, m), "al", "flip" (the other side is the outer one), "cols" (a color for each row), "swap" (uv the other way round), "uvs" (a pattern place for each).
# (Closed rows that go counterclockwise seen from where the rows come from face outward.)
static func skin(k: Dictionary, b: String, xf: Transform3D, rows: Array, col: Color, seed: float, o := {}) -> void:
	var m := rows.size()
	var n: int = rows[0].size()
	var closed: bool = o.get("closed", false)
	var al: float = o.get("al", 0.35)
	var side := -1.0 if o.get("flip", false) else 1.0
	var cols: Array = o.get("cols", [])
	var swap: bool = o.get("swap", false)
	var bag := S.bag(k, b)
	bag.grain = o.get("pat", 0.0)
	var wide := 0
	var most := -1.0
	for i in m:
		var l := 0.0
		for j in n - 1:
			l += (rows[i][j] as Vector3).distance_to(rows[i][j + 1])
		if l > most:
			most = l
			wide = i
	var us := [0.0]
	for j in n:
		us.append(float(us[j]) + (rows[wide][j] as Vector3).distance_to(rows[wide][(j + 1) % n]))
	var vs := [0.0]
	for i in m - 1:
		var l := 0.0
		for j in n:
			l += (rows[i][j] as Vector3).distance_to(rows[i + 1][j])
		vs.append(float(vs[i]) + l / n)
	var mid := []
	for i in m:
		var c := Vector3.ZERO
		for p: Vector3 in rows[i]:
			c += p
		mid.append(c / n)
	var g := []
	for i in m:
		var line := []
		for j in n + 1:
			var q := j % n
			if j == n and not closed:
				break
			var a: Vector3 = rows[i][(q - 1 + n) % n] if closed else rows[i][maxi(q - 1, 0)]
			var c: Vector3 = rows[i][(q + 1) % n] if closed else rows[i][mini(q + 1, n - 1)]
			var nn := (c - a).cross((rows[mini(i + 1, m - 1)][q] as Vector3) - rows[maxi(i - 1, 0)][q])
			if nn.length_squared() < 1e-14:      # (a row drawn together to a point: it looks away from the next)
				nn = ((mid[i] as Vector3) - (mid[i + 1] if i == 0 else mid[i - 1])) * side
				if nn.length_squared() < 1e-14:
					nn = Y
			var cc: Color = cols[i] if not cols.is_empty() else col
			var uv := Vector2(us[j], vs[i])
			if o.has("uvs"):
				uv = o["uvs"][i][q]
			line.append([rows[i][q], nn.normalized() * side, Color(cc.r, cc.g, cc.b, al), Vector2(uv.y, uv.x) if swap else uv])
		g.append(line)
	for i in m - 1:
		for j in (n if closed else n - 1):
			bag.quad(xf, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)
	bag.grain = 0.0


# Outlines to draw along a path, counterclockwise.
static func ring(r: float, n: int, squash := 1.0) -> Array:
	return range(n).map(func(i: int) -> Vector2: return Vector2(cos(TAU * i / n) * r, sin(TAU * i / n) * r * squash))


# A flat band w wide and t thick with round edges.
static func band(w: float, t: float, seg := 2, mids := 0) -> Array:
	var out := []
	var h := w * 0.5 - t * 0.5
	for s: float in [1.0, -1.0]:
		for i in seg + 1:
			var a := (-0.5 + float(i) / seg) * PI
			out.append(Vector2(cos(a) * t * 0.5 + h, sin(a) * t * 0.5) * s)
		for i in mids:
			out.append(Vector2(lerpf(h, -h, (i + 1.0) / (mids + 1.0)), t * 0.5) * s)
	return out


# An outline drawn along a path. o: skin()'s, and "side" (which way the outline's x looks), "size" (Vector2 for each place, or a number),
# "ends" [0 open, 1 cut flat, 2 rounded].
static func loft(k: Dictionary, b: String, xf: Transform3D, path: Array, sec: Array, col: Color, seed: float, o := {}) -> void:
	var m := path.size()
	var sd: Vector3 = o.get("side", X)
	var size: Array = o.get("size", [])
	var ends: Array = o.get("ends", [1, 1])
	var fr := []
	for i in m:
		var t := ((path[mini(i + 1, m - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.02:
			sd = t.cross(Z if absf(t.z) < 0.9 else X)
		sd = sd.normalized()
		var s := Vector2.ONE
		if not size.is_empty():
			s = size[i] if size[i] is Vector2 else Vector2.ONE * float(size[i])
		fr.append([path[i], t, sd, t.cross(sd), s])
	var big := 0.0
	for p: Vector2 in sec:
		big = maxf(big, minf(absf(p.x), 9.0))
	var thick := 0.0
	for p: Vector2 in sec:
		thick = maxf(thick, absf(p.y))
	for e in 2:      # (rounded over)
		if int(ends[e]) == 2:
			var f: Array = fr[0] if e == 0 else fr[fr.size() - 1]
			var out: Vector3 = (f[1] as Vector3) * (-1.0 if e == 0 else 1.0)
			var add := []
			for a: float in [0.5, 0.8, 1.0]:
				var g := a * PI * 0.5
				var r := thick * (f[4] as Vector2).y
				var in_x := (1.0 - cos(g)) * r / maxf(big * (f[4] as Vector2).x, 0.0001)
				add.append([(f[0] as Vector3) + out * sin(g) * r, f[1], f[2], f[3], Vector2((f[4] as Vector2).x * (1.0 - in_x), (f[4] as Vector2).y * maxf(cos(g), 0.02))])
			for z: Array in add:
				if e == 0:
					fr.push_front(z)
				else:
					fr.append(z)
	var rows := []
	for f: Array in fr:
		var line := []
		for p: Vector2 in sec:
			line.append((f[0] as Vector3) + (f[2] as Vector3) * p.x * (f[4] as Vector2).x + (f[3] as Vector3) * p.y * (f[4] as Vector2).y)
		rows.append(line)
	var oo := o.duplicate()
	oo["closed"] = true
	if oo.has("cols") and (oo["cols"] as Array).size() != rows.size():
		oo.erase("cols")
	skin(k, b, xf, rows, col, seed, oo)
	var bag := S.bag(k, b)
	bag.grain = o.get("pat", 0.0)
	for e in 2:
		if int(ends[e]) == 0:
			continue
		var line: Array = rows[0] if e == 0 else rows[rows.size() - 1]
		var f: Array = fr[0] if e == 0 else fr[fr.size() - 1]
		var out: Vector3 = (f[1] as Vector3) * (-1.0 if e == 0 else 1.0)
		var c := Color(col.r, col.g, col.b, o.get("al", 0.35))
		var mid := Vector3.ZERO
		for p: Vector3 in line:
			mid += p / line.size()
		for j in line.size():
			var q0: Vector3 = line[j]
			var q1: Vector3 = line[(j + 1) % line.size()]
			bag.tri(xf, [mid, out, c, Vector2.ZERO], [q0, out, c, Vector2((q0 - mid).dot(f[2]), (q0 - mid).dot(f[3]))], [q1, out, c, Vector2((q1 - mid).dot(f[2]), (q1 - mid).dot(f[3]))], seed)
	bag.grain = 0.0


# A round stick from a to c (radius r, or r to r1), its grain along it.
static func stick(k: Dictionary, b: String, a: Vector3, c: Vector3, r: float, col: Color, seed: float, o := {}) -> void:
	var r1: float = o.get("r1", r)
	var oo := {"al": 0.6, "ends": [2, 2], "size": [1.0, r1 / r]}
	oo.merge(o, true)
	loft(k, b, Transform3D(), [a, c], ring(r, o.get("n", 10)), col, seed, oo)


# Turned round xf's y: rows [[radius, height, color?], ...] up the outside, over and down inside; sharp turns stay sharp.
static func turn(k: Dictionary, b: String, xf: Transform3D, rows: Array, n: int, col: Color, seed: float, al := 0.4, pat := 0.0, squash := 1.0) -> void:
	var sub := {}
	S.bag(sub, "t").grain = pat
	S.ring(sub, "t", Vector3.ZERO, Y, rows.map(func(r: Array) -> Array: return [r[0], r[1], al, 0.0] if r.size() < 3 else [r[0], r[1], al, 0.0, r[2]]), n, col, seed, true, squash)
	var from: SW.Bag = sub["t"]
	var to := S.bag(k, b)
	for i in from.v.size():
		to.v.append(xf * from.v[i])
		to.n.append((xf.basis * from.n[i]).normalized())
	to.c.append_array(from.c)
	to.u.append_array(from.u)
	to.w.append_array(from.w)


# A board, its arrises cut by e, its grain along axis g (0 x, 1 y, 2 z). 44 triangles.
static func board(k: Dictionary, b: String, c: Vector3, s: Vector3, g: int, col: Color, seed: float, e := 0.004, al := 0.45, bas := Basis()) -> void:
	var xf := Transform3D(bas, c)
	var bag := S.bag(k, b)
	var h := s * 0.5
	e = minf(e, minf(h.x, minf(h.y, h.z)) * 0.6)
	var cc := Color(col.r, col.g, col.b, al)
	var rub := col.lightened(0.10)
	rub.a = al
	var uv := func(p: Vector3, nx: int) -> Vector2:
		var o := []
		for a in 3:
			if a != g:
				o.append(p[a])
		if nx == g:      # (its end: the rings)
			return Vector2(o[0], float(o[1]) * 0.1 + 3.0)
		var across: float = o[0] if nx != (0 if g != 0 else 1) else o[1]
		return Vector2(across + nx * 0.37, p[g] + c[g] * 0.7 + nx * 1.7)
	for a in 3:
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var nn := Vector3.ZERO
			nn[a] = sg
			var q := []
			for w: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[a] = sg * h[a]
				p[u] = w.x * (h[u] - e)
				p[v] = w.y * (h[v] - e)
				q.append([p, nn, cc, uv.call(p, a)])
			bag.quad(xf, q[0], q[1], q[2], q[3], seed)
		for s1: float in [-1.0, 1.0]:      # (the four arrises along axis a)
			for s2: float in [-1.0, 1.0]:
				var nn := Vector3.ZERO
				nn[u] = s1
				nn[v] = s2
				nn = nn.normalized()
				var q := []
				for w: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
					var p := Vector3.ZERO
					p[a] = w.x * (h[a] - e)
					p[u] = s1 * (h[u] - (e if w.y > 0.5 else 0.0))
					p[v] = s2 * (h[v] - (0.0 if w.y > 0.5 else e))
					q.append([p, nn, rub, uv.call(p, u)])
				bag.quad(xf, q[0], q[1], q[2], q[3], seed)
	for i in 8:
		var sg := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var q := []
		for a in 3:
			var p := sg * (h - Vector3.ONE * e)
			p[a] = sg[a] * h[a]
			q.append([p, sg.normalized(), rub, uv.call(p, 0)])
		bag.tri(xf, q[0], q[1], q[2], seed)


# ---------------------------------------------------------------- cloth on a hanger

# One thing on a hanger, its hook's bend at the origin, its front toward +z. g: "col", "sd" (sort and seed), "pat", "sh" half across the shoulders,
# "rows" [[y, half wide, half deep, how deep its folds], ...] below them; perhaps "sleeve" [how long, radius at the top, at the wrist, how far out],
# "collar", "trim" (the hem's color), "buttons" (their color), "belt", "waves", "hook" false (none: it lies or hangs on something else).
static func garment(k: Dictionary, b: String, xf: Transform3D, g: Dictionary) -> void:
	var col: Color = g["col"]
	var sd: float = g["sd"]
	var pat: float = g.get("pat", 0.03)
	var sh: float = g["sh"]
	var waves: float = g.get("waves", 2.6)
	var ph := fposmod(sd, 1.0) * 40.0
	var n := 18
	if g.get("hook", true):
		var hook := []
		for i in 8:
			var a := lerpf(-0.35, PI * 1.05, i / 7.0)
			hook.append(Vector3(cos(a) * 0.0165, sin(a) * 0.0165 - 0.0005, 0))
		hook.reverse()
		hook.append_array([Vector3(0.008, -0.019, 0), Vector3(0, -0.030, 0), Vector3(0, -0.066, 0)])
		loft(k, b, xf, hook, ring(0.0019, 5), CHROME, WIRE + 0.4, {"side": Z, "al": 0.7, "ends": [2, 1]})
		loft(k, b, xf, [Vector3(-sh * 0.96, -0.121, 0), Vector3(-sh * 0.55, -0.088, 0), Vector3(-0.02, -0.062, 0), Vector3(0.02, -0.062, 0), Vector3(sh * 0.55, -0.088, 0), Vector3(sh * 0.96, -0.121, 0)],
				band(0.026, 0.012), Color(0.66, 0.44, 0.24), WOOD + 0.3, {"side": Z, "al": 0.6})
	var at := func(a: float, y: float, w: float, d: float, f: float) -> Vector3:
		var c := cos(a)
		var s := sin(a)
		var x := signf(c) * pow(absf(c), 0.72)
		return Vector3(x * w, y + 0.006 * sin(a * 3.0 + ph) * minf(f * 40.0, 1.0), signf(s) * pow(absf(s), 0.8) * d + f * sin(x * waves * PI + ph + (1.9 if s < 0.0 else 0.0)) * (1.0 - pow(absf(x), 5.0)))
	var def := [[-0.070, 0.050, 0.026, 0.0], [-0.080, 0.075, 0.032, 0.0], [-0.103, sh * 0.70, 0.036, 0.0], [-0.128, sh * 0.96, 0.036, 0.0], [-0.150, sh * 1.01, 0.040, 0.001]]
	def.append_array(g["rows"])
	var rows := []
	var cols := []
	for r: Array in def:
		var line := []
		for i in n:
			line.append(at.call(TAU * i / n, r[0], r[1], r[2], r[3]))
		rows.append(line)
		cols.append(col)
	if g.has("trim"):
		var last: Array = def[def.size() - 1]
		for e: Array in [[0.0012, 0.0], [0.030, 1.0]]:
			var y: float = float(last[0]) - float(e[0])
			var line := []
			for i in n:
				line.append(at.call(TAU * i / n, y, float(last[1]) * 1.004, float(last[2]) + 0.002, last[3]) as Vector3)
			rows.append(line)
			cols.append(g["trim"])
	skin(k, b, xf, rows, col, sd, {"closed": true, "pat": pat, "al": g.get("fuzz", 0.35), "cols": cols})
	if g.has("sleeve"):
		var sl: Array = g["sleeve"]
		for s: float in [-1.0, 1.0]:
			var x0 := s * sh * 0.90
			var out: float = sl[3] if sl.size() > 3 else 0.02
			var path := []
			var size := []
			var sc := []
			for i in 7:
				var u := i / 6.0
				path.append(Vector3(x0 + s * out * sin(u * PI * 0.75) + s * 0.006 * sin(u * 9.0 + ph), -0.133 - float(sl[0]) * u, 0.004 + 0.012 * sin(u * 3.0 + ph) * u))
				size.append(Vector2(lerpf(float(sl[1]) * 0.80, sl[2], u) * (1.0 + 0.10 * sin(u * 14.0 + ph)), lerpf(float(sl[1]), sl[2], u)))
				sc.append(col)
			if g.has("cuff"):
				sc[6] = g["cuff"]
				path.append((path[6] as Vector3) - Vector3(0, 0.028, 0))
				path[6] = (path[6] as Vector3) - Vector3(0, 0.0008, 0)
				size.append((size[6] as Vector2) * 1.03)
				sc.append(g["cuff"])
			loft(k, b, xf, path, ring(1.0, 8), col, sd, {"size": size, "ends": [2, 0], "pat": pat, "al": g.get("fuzz", 0.35), "cols": sc})
	var front := func(y: float) -> Array:      # how deep it is there, how wide
		for i in def.size() - 1:
			if y <= float(def[i][0]) and y >= float(def[i + 1][0]):
				var u := (float(def[i][0]) - y) / maxf(float(def[i][0]) - float(def[i + 1][0]), 0.0001)
				return [lerpf(def[i][2], def[i + 1][2], u), lerpf(def[i][1], def[i + 1][1], u), lerpf(def[i][3], def[i + 1][3], u)]
		return [def[def.size() - 1][2], def[def.size() - 1][1], def[def.size() - 1][3]]
	if g.has("collar"):      # (two points folded down over the neck, and a band behind)
		var c: Color = g["collar"]
		var stand := []
		for e: Array in [[-0.074, 0.055, 0.031], [-0.050, 0.047, 0.028], [-0.046, 0.050, 0.031], [-0.080, 0.075, 0.043]]:
			var line := []
			for i in 15:
				var a := lerpf(PI * 0.5 + 0.35, PI * 2.5 - 0.35, i / 14.0)
				line.append(Vector3(cos(a) * float(e[1]), float(e[0]) - (0.020 if float(e[2]) > 0.04 else 0.004) * maxf(sin(a), 0.0), sin(a) * float(e[2])))
			stand.append(line)
		skin(k, b, xf, stand, c, sd, {"pat": pat, "al": 0.3})
	if g.has("buttons"):
		var y0 := -0.115
		var y1: float = float(def[def.size() - 1][0]) + 0.05
		var strip := []
		for i in 9:
			var y := lerpf(y0, y1, i / 8.0)
			var f: Array = front.call(y)
			var z: float = float(f[0]) + float(f[2]) * sin(ph) + 0.0025
			strip.append([Vector3(-0.013, y, z), Vector3(0.013, y, z)])
		skin(k, b, xf, strip, col.darkened(0.12), sd, {"pat": pat, "flip": false, "al": 0.3})
		for i in 5:
			var y := lerpf(y0 - 0.02, y1 + 0.02, i / 4.0)
			var f: Array = front.call(y)
			turn(k, b, xf * EK.at(0, y, float(f[0]) + float(f[2]) * sin(ph) + 0.0028) * Transform3D(Basis(X, PI * 0.5), Vector3.ZERO), [[0.0065, 0.0], [0.0062, 0.0022], [0.004, 0.0030], [0.0, 0.0022]], 8, g["buttons"], WIRE + 0.6, 0.3)
	if g.has("belt"):
		var y: float = g.get("waist", -0.42)
		var f: Array = front.call(y)
		var br := []
		for e: Array in [[0.014, 0.0], [0.012, 0.005], [-0.012, 0.005], [-0.014, 0.0]]:
			var line := []
			for i in n:
				line.append(at.call(TAU * i / n, y + float(e[0]), float(f[1]) + float(e[1]), float(f[0]) + float(e[1]) + float(f[2]), 0.0))
			br.append(line)
		skin(k, b, xf, br, g["belt"], WEAVE + 0.7, {"closed": true, "al": 0.2})


# What they are made of: a few that hang well together.
const WARDROBE := {
	"robe": {"col": Color(0.93, 0.92, 0.89), "sd": 0.12, "sh": 0.205, "trim": Color(0.90, 0.70, 0.30), "cuff": Color(0.90, 0.70, 0.30), "belt": Color(0.90, 0.70, 0.30), "waist": -0.43, "sleeve": [0.44, 0.060, 0.062, 0.026],
			"rows": [[-0.26, 0.196, 0.046, 0.004], [-0.42, 0.176, 0.044, 0.006], [-0.62, 0.200, 0.050, 0.011], [-0.84, 0.215, 0.056, 0.015], [-1.06, 0.222, 0.060, 0.018]]},
	"sailor": {"col": Color(0.18, 0.27, 0.47), "sd": 1.31, "pat": 0.034, "sh": 0.200, "sleeve": [0.45, 0.050, 0.034, 0.022],
			"rows": [[-0.26, 0.190, 0.044, 0.004], [-0.40, 0.186, 0.044, 0.007], [-0.54, 0.190, 0.046, 0.009], [-0.66, 0.194, 0.048, 0.010]]},
	"jacket": {"col": Color(0.25, 0.38, 0.58), "sd": 4.52, "sh": 0.212, "collar": Color(0.28, 0.41, 0.60), "buttons": Color(0.80, 0.55, 0.32), "cuff": Color(0.22, 0.34, 0.53), "trim": Color(0.22, 0.34, 0.53), "fuzz": 0.1, "sleeve": [0.45, 0.056, 0.042, 0.028],
			"rows": [[-0.26, 0.204, 0.050, 0.003], [-0.40, 0.200, 0.050, 0.004], [-0.56, 0.200, 0.050, 0.004]]},
	"gown": {"col": Color(0.62, 0.13, 0.17), "sd": 0.63, "sh": 0.165, "belt": Color(0.16, 0.13, 0.15), "waist": -0.40, "sleeve": [0.11, 0.050, 0.052, 0.024], "waves": 3.2,
			"rows": [[-0.24, 0.155, 0.046, 0.002], [-0.40, 0.125, 0.040, 0.003], [-0.52, 0.170, 0.056, 0.012], [-0.74, 0.215, 0.066, 0.020], [-0.96, 0.245, 0.072, 0.025]]},
	"gingham": {"col": Color(0.86, 0.36, 0.40), "sd": 2.24, "pat": 0.030, "sh": 0.165, "collar": Color(0.95, 0.93, 0.89), "waist": -0.40, "belt": Color(0.95, 0.93, 0.89), "sleeve": [0.12, 0.052, 0.050, 0.026], "waves": 3.0,
			"rows": [[-0.24, 0.155, 0.046, 0.002], [-0.40, 0.128, 0.040, 0.003], [-0.52, 0.175, 0.055, 0.011], [-0.70, 0.215, 0.064, 0.018], [-0.86, 0.240, 0.070, 0.022]]},
	"cardigan": {"col": Color(0.85, 0.62, 0.22), "sd": 5.41, "sh": 0.205, "buttons": Color(0.45, 0.28, 0.16), "cuff": Color(0.74, 0.51, 0.16), "trim": Color(0.74, 0.51, 0.16), "fuzz": 0.6, "sleeve": [0.45, 0.056, 0.042, 0.022],
			"rows": [[-0.26, 0.200, 0.052, 0.003], [-0.42, 0.200, 0.052, 0.005], [-0.60, 0.202, 0.052, 0.005]]},
	"dots": {"col": Color(0.20, 0.52, 0.52), "sd": 3.72, "pat": 0.040, "sh": 0.160, "waist": -0.39, "belt": Color(0.94, 0.80, 0.36), "sleeve": [0.09, 0.048, 0.050, 0.022], "waves": 3.4,
			"rows": [[-0.24, 0.150, 0.045, 0.002], [-0.39, 0.122, 0.038, 0.003], [-0.52, 0.175, 0.056, 0.012], [-0.72, 0.225, 0.068, 0.020], [-0.92, 0.250, 0.074, 0.024]]},
	"coat": {"col": Color(0.24, 0.23, 0.29), "sd": 0.87, "sh": 0.215, "collar": Color(0.55, 0.12, 0.15), "buttons": Color(0.84, 0.66, 0.32), "cuff": Color(0.55, 0.12, 0.15), "fuzz": 0.5, "sleeve": [0.48, 0.060, 0.050, 0.028],
			"rows": [[-0.26, 0.206, 0.054, 0.003], [-0.45, 0.196, 0.052, 0.005], [-0.68, 0.208, 0.056, 0.008], [-0.94, 0.220, 0.060, 0.010]]},
}


# ---------------------------------------------------------------- cloth folded away

# A thing folded flat, its middle on the ground at xf: a band of cloth w wide and t thick, laid to and fro d long `lay` times; the fold it is
# shown by looks to +z. Returns how high it is.
static func folded(k: Dictionary, b: String, xf: Transform3D, w: float, d: float, t: float, lay: int, col: Color, sd: float, o := {}) -> float:
	var path := []
	var gap := t * 1.04
	var h := d * 0.5 - t * 0.55
	for i in lay:
		var y := t * 0.5 + gap * i
		var way := -1.0 if (lay - 1 - i) % 2 == 0 else 1.0       # (the top one runs to the back: it is folded over in front)
		var sag := 0.05 * t
		for e: float in [-1.0, -0.86, 0.0, 0.86, 1.0]:
			path.append(Vector3(0, y + (sag if absf(e) < 0.5 else 0.0), h * e * way))
		if i < lay - 1:      # (round the bend, up to the next)
			for a: float in [0.28, 0.5, 0.72]:
				path.append(Vector3(0, y + gap * 0.5 - cos(a * PI) * gap * 0.5, (h + sin(a * PI) * gap * 0.55) * way))
	path.reverse()
	var oo := {"ends": [2, 2], "pat": o.get("pat", 0.03), "al": o.get("al", 0.35)}
	var size := []
	for i in path.size():
		var e := absf((path[i] as Vector3).z) / (d * 0.5)      # (its corners rounded, seen from above)
		size.append(Vector2(1.0 - 0.012 * sin(i * 2.3 + sd * 31.0) - 0.050 * smoothstep(0.80, 1.0, e), 1.0))
	oo["size"] = size
	loft(k, b, xf, path, band(w, t, o.get("seg", 3), 1), col, sd, oo)
	return t + gap * (lay - 1)


# A shirt's neck lying on a folded one, its top at y.
static func neck(k: Dictionary, b: String, xf: Transform3D, col: Color, sd: float, pat := 0.03) -> void:
	var rows := []
	for e: Array in [[0.056, 0.036, 0.000], [0.052, 0.033, 0.0075], [0.045, 0.027, 0.0095], [0.038, 0.021, 0.0070], [0.036, 0.019, 0.0005]]:
		rows.append(ring(1.0, 14).map(func(p: Vector2) -> Vector3: return Vector3(p.x * float(e[0]), e[2], p.y * float(e[1]) + 0.004)))
	skin(k, b, xf, rows, col, sd, {"closed": true, "pat": pat, "flip": true})
	EK.put(k, b, xf * EK.face(Vector3(0, 0.0009, 0.004), Y, -Z), EK.poly(EK.oval(0.037, 0.020, 14)), [[0.0, 0.0], [0.0, 0.0004]], col.darkened(0.45), WEAVE + 0.5, 0.2, {"bev": 0.0})


# A heap or a wad of cloth: a dome r across and h high, crumpled. squash: how deep for its width.
static func crumple(k: Dictionary, b: String, xf: Transform3D, r: float, h: float, col: Color, sd: float, o := {}) -> void:
	var n: int = o.get("n", 16)
	var rings: int = o.get("rings", 6)
	var squash: float = o.get("squash", 1.0)
	var ph := fposmod(sd, 1.0) * 60.0
	var rough: float = o.get("rough", 0.16)
	var rows := []
	var uvs := []      # (its cloth is laid over it from the top, so that no stripe runs to a point there)
	for i in rings + 1:
		var a := PI * 0.5 * i / rings
		var line := []
		uvs.append(range(n).map(func(j: int) -> Vector2: return Vector2(cos(TAU * j / n), sin(TAU * j / n)) * (PI * 0.5 - a) * (r + h) * 0.5))
		for j in n:
			var g := TAU * j / n
			var d := Vector3(cos(g) * cos(a), sin(a), sin(g) * cos(a))
			var f := 1.0 + rough * (sin(g * 3.0 + ph + a * 4.0) * 0.5 + sin(g * 5.0 - ph * 1.7 + a * 7.0) * 0.35 + sin(g * 2.0 + a * 9.0 + ph * 0.6) * 0.45) * (0.35 + 0.65 * sin(a + 0.35))
			line.append(Vector3(d.x * r * f, maxf(d.y * h * f, 0.0), d.z * r * squash * f))
		rows.append(line)
	if o.get("round", false):      # (a wad: its other half too)
		for i in range(1, rings):
			var line := []
			for p: Vector3 in rows[i]:
				line.append(Vector3(p.x, -p.y * 0.9, p.z))
			rows.push_front(line)
			var a := PI * 0.5 * i / rings
			uvs.push_front(range(n).map(func(j: int) -> Vector2: return Vector2(cos(TAU * j / n), sin(TAU * j / n)) * (PI * 0.5 + a) * (r + h) * 0.5))
	skin(k, b, xf, rows, col, sd, {"closed": true, "flip": true, "uvs": uvs, "pat": o.get("pat", 0.03), "al": o.get("al", 0.35)})


# A sock from its opening down through the heel to its toe, along pts.
static func sock(k: Dictionary, b: String, xf: Transform3D, pts: Array, r: float, col: Color, sd: float, tip: Color, pat := 0.02) -> void:
	var path := S.bend(pts, 4)
	var size := []
	var cols := []
	for i in path.size():
		var u := float(i) / (path.size() - 1)
		size.append(Vector2(1.0, 1.0) * (1.06 if u < 0.12 else lerpf(0.96, 0.88, u)))
		cols.append(tip if u < 0.13 or u > 0.84 else col)
	var line := {"size": size, "cols": cols, "ends": [0, 2], "pat": pat, "al": 0.4}
	for i in 3:      # (rounded at the toe)
		(line["cols"] as Array).append(tip)
	loft(k, b, xf, path, ring(r, 9, 0.62), col, sd, line)


# A cloud or a bubble: a ball that E shows and lets grow. bubble: only its rim and a glint are seen.
static func puff(k: Dictionary, part: String, at: Vector3, r: float, col: Color, bubble := false) -> void:
	EK.piv(k, part, Transform3D(Basis(), at))
	hide(k, part)
	for e: Array in [[Vector3.ZERO, 1.0]] if bubble else [[Vector3(0, 0.10, 0), 0.78], [Vector3(0.50, -0.12, 0.18), 0.56], [Vector3(-0.46, -0.05, 0.22), 0.60], [Vector3(0.10, 0.44, -0.20), 0.52], [Vector3(-0.08, -0.32, -0.36), 0.55]]:      # (a cloud is five of them, one in another)
		var rows := []
		var s := r * float(e[1])
		for i in 7:
			var a := PI * (float(i) / 6.0 - 0.5)
			rows.append([maxf(cos(a) * s, 0.0001), sin(a) * s])
		turn(k, part + "|puff", Transform3D(Basis(), (e[0] as Vector3) * r), rows, 12, col, 0.0, 0.9 if bubble else 0.40)


# A part that is out of sight until E shows it.
static func hide(k: Dictionary, part: String) -> void:
	var h: Array = k.get("@hid", [])
	h.append(part)
	k["@hid"] = h


# A wheel lying along x, its middle at c, in its fork.
static func castor(k: Dictionary, c: Vector3, r: float, wide: float, up: float, col := EK.BLACK) -> void:
	turn(k, "body|case", Transform3D(Basis(Z, PI * 0.5), c), [[r * 0.55, -wide * 0.5], [r * 0.9, -wide * 0.5], [r, -wide * 0.28], [r, wide * 0.28], [r * 0.9, wide * 0.5], [r * 0.55, wide * 0.5], [r * 0.5, wide * 0.3], [0.0, wide * 0.3]], 14, col, EK.R, 0.3)
	turn(k, "body|case", Transform3D(Basis(Z, -PI * 0.5), c), [[r * 0.5, wide * 0.3], [0.0, wide * 0.3]], 14, col, EK.R, 0.3)
	for s: float in [-1.0, 1.0]:
		EK.box(k, "body|case", c + Vector3(s * (wide * 0.5 + 0.003), up * 0.5, 0), Vector3(0.003, up + r * 0.5, r * 0.7), 0.0, EK.STEEL, EK.M, 0.5)
	EK.box(k, "body|case", c + Vector3(0, up + r * 0.25, 0), Vector3(wide + 0.009, 0.004, r * 0.9), 0.0, EK.STEEL, EK.M, 0.5)


# A bar of steel (or plastic) along pts.
static func bar(k: Dictionary, b: String, pts: Array, r: float, col := CHROME, kind := EK.M, al := 0.7, n := 7, bends := 0, ends := [2, 2]) -> void:
	S.pipe(k, b, S.bend(pts, bends) if bends > 0 else pts, r, n, Color(col.r, col.g, col.b, al), ends, {"seed": kind})
