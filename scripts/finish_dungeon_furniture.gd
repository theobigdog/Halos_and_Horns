# The dungeon's furniture, at the finish of the new halos and horns (Ted, Dec 23: "The same level of finish please"; the
# review's numbers 21 to 31). refined_dungeon.gd's g_table, g_box, g_trunk... call these; its sizes and heights are kept, because
# maps have things standing on them.
#
# Each make fills a Dictionary of fine_kit.gd buckets. Two substances were made for it (fine_shaders.gd 60 and 61):
#   x_oak    u, v metres along and across a board (100 + u on a sawn end), alpha 1 on its face and 0 at an edge hands have rubbed,
#            seed + 1 a table's top (rings, knife cuts). One material for every board, whichever way it lies.
#   x_hide   the same for leather; seed + 1 a strap, v then -1..1 across it: stitched along its edges.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")

const OAK := Color(0.47, 0.315, 0.195)
const OAK_L := Color(0.55, 0.385, 0.245)
const OAK_D := Color(0.36, 0.235, 0.15)
const IRON := Color(0.3, 0.31, 0.33, 0.9)
const IRON_W := Color(0.4, 0.41, 0.43, 0.25)   # (rubbed bright)
const BRASS := Color(0.84, 0.64, 0.28, 0.0)
const HIDE := Color(0.35, 0.155, 0.1)
const HIDE_D := Color(0.2, 0.1, 0.075)
const STRAP := Color(0.36, 0.2, 0.11)
const LINING := Color(0.55, 0.47, 0.35, 0.6)


# ---------------------------------------------------------------- the kit

# A bucket of k's. Our two substances are put where fine_kit.gd looks for a material by its bucket's name, before anything asks.
static func _s(k: Dictionary, b: String) -> SurfaceTool:
	if not FK._mats.has("x_hide"):
		for e: Array in [["x_oak", 60], ["x_hide", 61]]:
			var m := ShaderMaterial.new()
			m.shader = (FK.material("x_wood") as ShaderMaterial).shader
			m.set_shader_parameter("mode", e[1])
			FK._mats[e[0]] = m
	return FK.s(k, b)


static func _h(i: float, s := 0.0) -> float:   # (a number 0..1 of its own for each i)
	return fposmod(sin(i * 12.9898 + s * 78.233 + 0.7) * 43758.547, 1.0)


static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func _shade(col: Color, seed: float, by := 0.13) -> Color:
	var f := _h(seed * 31.0, 0.37) - 0.5
	return col.lightened(by * f) if f > 0.0 else col.darkened(-1.6 * by * f)


# The turn that lays +y along d.
static func _to(d: Vector3) -> Basis:
	d = d.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	return Basis(x, d, x.cross(d))


# A board from a to b, `w` wide and `t` thick (its thickness along `up`), its corners worn round by about r, unevenly, over `seg`
# stretches. o: "top" a table's top, "dip" metres its upper face is worn down by in the middle, "in" another
# bucket, "joint" its long edges lie against other boards (dirt in them, not rubbed pale).
static func board(k: Dictionary, a: Vector3, b: Vector3, w: float, t: float, up: Vector3, col: Color, seed: float, r := 0.005, seg := 2, o := {}) -> void:
	var st := _s(k, o.get("in", "x_oak"))
	var X := (b - a).normalized()
	var Y := (up - X * up.dot(X)).normalized()
	var Z := X.cross(Y)
	var L := a.distance_to(b)
	var sd: float = fposmod(seed, 0.999) + (1.0 if o.has("top") else 0.0)
	r = minf(r, minf(w, t) * 0.3)
	var ins := clampf(minf(w, t) * 0.4, 0.006, 0.016)
	var hy := t * 0.5
	var hz := w * 0.5
	var dip: float = o.get("dip", 0.0)
	var long := 0.55 if o.has("joint") else 0.0
	var xs := [r, r + ins]
	for i in range(1, seg):
		xs.append(lerpf(r + ins, L - r - ins, float(i) / seg))
	xs.append_array([L - r - ins, L - r])
	var m := xs.size()
	var rr := func(c: int, i: int) -> float: return r if i == 0 or i == m - 1 else minf(r * lerpf(0.6, 1.7, _h(i * 5 + c, seed)), minf(hy, hz) * 0.8)
	# corners: 0 (+y, -z), 1 (+y, +z), 2 (-y, +z), 3 (-y, -z); side s runs from corner s to the next
	var end := func(s: int, i: int, far: bool) -> Vector2:   # (y, z)
		var q: float = rr.call((s + 1) % 4 if far else s, i)
		var top := hy - dip * pow(sin(PI * float(xs[i]) / L), 2.0)
		match s:
			0: return Vector2(top, hz - q if far else -hz + q)
			1: return Vector2(-hy + q if far else top - q, hz)
			2: return Vector2(-hy, -hz + q if far else hz - q)
		return Vector2(top - q if far else -hy + q, -hz)
	var vat := func(s: int, p: Vector2) -> float:
		match s:
			0: return p.y
			1: return hz + hy - p.x
			2: return hz + t + hz - p.y
		return hz + t + w + p.x + hy
	var at := func(s: int, i: int, f: float, al: float) -> Array:
		var e0: Vector2 = end.call(s, i, false)
		var e1: Vector2 = end.call(s, i, true)
		var p := e0.lerp(e1, f)
		return [a + X * float(xs[i]) + Y * p.x + Z * p.y, _a(col, long if o.has("joint") and al < long else minf(al, 0.0 if i == 0 or i == m - 1 else 1.0)), Vector2(xs[i], vat.call(s, p))]
	var outs := [Y, Z, -Y, -Z]
	var acr := []
	for s in 4:
		var wide := w if s % 2 == 0 else t
		acr.append([[0.0, 0.0], [ins / wide, 1.0], [1.0 - ins / wide, 1.0], [1.0, 0.0]] if wide > 0.045 else [[0.0, 0.5], [1.0, 0.5]])
	for s in 4:
		FK.grp(st, sd)
		var f: Array = acr[s]
		for i in m - 1:
			for j in f.size() - 1:
				FK.quad(st, at.call(s, i, f[j][0], f[j][1]), at.call(s, i + 1, f[j][0], f[j][1]), at.call(s, i + 1, f[j + 1][0], f[j + 1][1]), at.call(s, i, f[j + 1][0], f[j + 1][1]), outs[s])
		FK.grp(st, sd)
		var p := (s + 3) % 4
		for i in m - 1:
			FK.quad(st, at.call(p, i, 1.0, 0.0), at.call(p, i + 1, 1.0, 0.0), at.call(s, i + 1, 0.0, 0.0), at.call(s, i, 0.0, 0.0), outs[s] + outs[p])
	for e: int in [0, m - 1]:
		var x := 0.0 if e == 0 else L
		var o2 := -X if e == 0 else X
		var c := []
		for q: Vector2 in [Vector2(hy - r, -hz + r), Vector2(hy - r, hz - r), Vector2(-hy + r, hz - r), Vector2(-hy + r, -hz + r)]:
			c.append([a + X * x + Y * q.x + Z * q.y, _a(col, 0.0), Vector2(x, q.y)])
		for s in 4:
			FK.grp(st, sd)
			var f: Array = acr[s]
			var n := f.size()
			for j in n - 1:
				FK.tri(st, c[s], at.call(s, e, f[j][0], 0.0), at.call(s, e, f[j + 1][0], 0.0), o2 + outs[s])
			FK.tri(st, c[s], at.call(s, e, 1.0, 0.0), c[(s + 1) % 4], o2 + outs[s])
			FK.tri(st, c[s], at.call((s + 3) % 4, e, 1.0, 0.0), at.call(s, e, 0.0, 0.0), o2 + outs[s] + outs[(s + 3) % 4])
		FK.grp(st, sd)
		var cap := []
		for i in 4:
			var q: Vector2 = [Vector2(hy - r, -hz + r), Vector2(hy - r, hz - r), Vector2(-hy + r, hz - r), Vector2(-hy + r, -hz + r)][i]
			cap.append([c[i][0], _a(col, 0.7), Vector2(100.0 + q.y, q.x)])
		FK.quad(st, cap[0], cap[1], cap[2], cap[3], o2)


# An outline drawn in by d (its corners kept, no further than their neighbours let them).
static func _inset(q: Array, d: float) -> Array:
	var n := q.size()
	var out := []
	for i in n:
		var p: Vector2 = q[i]
		var e0: Vector2 = (p - q[(i + n - 1) % n]).normalized()
		var e1: Vector2 = ((q[(i + 1) % n] as Vector2) - p).normalized()
		var n0 := Vector2(-e0.y, e0.x)   # (inward, the outline running anticlockwise)
		var n1 := Vector2(-e1.y, e1.x)
		var b := (n0 + n1).normalized()
		out.append(p + b * d / maxf(b.dot(n0), 0.45))
	return out


# A board sawn to a shape: outline (Vector2s, anticlockwise, metres) in xf's x and y, t thick either side of z = 0, its edges rubbed
# by r. grain: the way it runs. b "x_iron" and so on for plate instead (then only its front and edge are made: `back` false).
static func cut(k: Dictionary, xf: Transform3D, outline: Array, t: float, col: Color, seed: float, r := 0.004, grain := Vector2.RIGHT, b := "x_oak", back := true, wear := 0.0) -> void:
	var st := _s(k, b)
	var n := outline.size()
	var g2 := Vector2(-grain.y, grain.x)
	var hz := t * 0.5
	var ins := 0.012 if b == "x_oak" else 0.007
	var r1 := _inset(outline, r)
	var r2 := _inset(outline, r + ins)
	var ix := Geometry2D.triangulate_polygon(PackedVector2Array(r2))
	var uv := func(p: Vector2, z: float) -> Vector2: return Vector2(p.dot(grain), p.dot(g2) + z)
	for sz: float in ([1.0, -1.0] if back else [1.0]):
		var out := xf.basis.z * sz
		var pt := func(p: Vector2, z: float, al: float) -> Array: return [xf * Vector3(p.x, p.y, z * sz), _a(col, al), uv.call(p, z * sz)]
		FK.grp(st, seed)
		for i in range(0, ix.size(), 3):
			FK.tri(st, pt.call(r2[ix[i]], hz, 1.0), pt.call(r2[ix[i + 1]], hz, 1.0), pt.call(r2[ix[i + 2]], hz, 1.0), out)
		for i in n:
			var j := (i + 1) % n
			FK.quad(st, pt.call(r1[i], hz, wear), pt.call(r1[j], hz, wear), pt.call(r2[j], hz, 1.0), pt.call(r2[i], hz, 1.0), out)
		var turn := true
		for i in n:
			var j := (i + 1) % n
			var e0: Vector2 = ((outline[i] as Vector2) - outline[(i + n - 1) % n]).normalized()
			var e1: Vector2 = ((outline[j] as Vector2) - outline[i]).normalized()
			if turn or e0.dot(e1) < 0.8:
				FK.grp(st, seed)
			turn = false
			var o3 := xf.basis * Vector3(e1.y, -e1.x, 0.0)
			FK.quad(st, pt.call(outline[i], hz - r, wear), pt.call(outline[j], hz - r, wear), pt.call(r1[j], hz, wear), pt.call(r1[i], hz, wear), out + o3)
	for i in n:
		var j := (i + 1) % n
		var e0: Vector2 = ((outline[i] as Vector2) - outline[(i + n - 1) % n]).normalized()
		var e1: Vector2 = ((outline[j] as Vector2) - outline[i]).normalized()
		if i == 0 or e0.dot(e1) < 0.8:
			FK.grp(st, seed)
		var o3 := Vector2(e1.y, -e1.x)
		var ends := b == "x_oak" and absf(o3.dot(grain)) > 0.85
		var pt := func(p: Vector2, z: float) -> Array: return [xf * Vector3(p.x, p.y, z), _a(col, 0.45), Vector2(100.0 + p.dot(g2), z) if ends else uv.call(p, z)]
		FK.quad(st, pt.call(outline[i], hz - r), pt.call(outline[j], hz - r), pt.call(outline[j], -hz + (r if back else 0.0)), pt.call(outline[i], -hz + (r if back else 0.0)), xf.basis * Vector3(o3.x, o3.y, 0))


# Something turned on a lathe, standing at xf: prof [[radius, height, null, new group?, sharp?], ...] through FK.curve; its beads rubbed.
static func turned(k: Dictionary, xf: Transform3D, prof: Array, col: Color, seed: float, n := 14, steps := 3, b := "x_oak") -> void:
	var c := FK.curve(prof, steps)
	var m := c.size()
	var st := _s(k, b)
	var from := 0
	for i in range(1, m):   # (a stretch of one smoothness at a time)
		if i < m - 1 and not (c[i].size() > 3 and c[i][3]):
			continue
		var a0 := from
		FK.sheet(st, i - a0, n, func(r: int, j: int) -> Array:
			var q := a0 + r
			var a := TAU * (j % n) / n
			var near: float = (float(c[maxi(q - 2, 0)][0]) + float(c[mini(q + 2, m - 1)][0])) * 0.5
			var al := clampf(1.0 - (float(c[q][0]) - near) / 0.006, 0.0, 1.0)
			return [xf * Vector3(cos(a) * float(c[q][0]), c[q][1], sin(a) * float(c[q][0])), _a(col, al), Vector2(c[q][1], j / float(n) * 0.24)], true, seed)
		from = i


# A forged nail's head: four facets struck to a point.
static func rose(k: Dictionary, at: Vector3, d: Vector3, r: float, seed := 0.0, b := "x_iron", col := IRON_W) -> void:
	var st := _s(k, b)
	var bs := _to(d) * Basis(Vector3.UP, 0.6 * (_h(seed, 0.2) - 0.5))
	var tip := [at + bs * Vector3(r * 0.12, r * 0.62, 0), _a(col, 0.0), Vector2.ZERO]
	for i in 4:
		var p := []
		for j: int in [i, i + 1]:
			var a := TAU * (j % 4) / 4.0 + PI * 0.25
			var e := Vector3(cos(a), 0, sin(a)) * r * (1.0 + 0.16 * (_h(j % 4, seed) - 0.5))
			p.append([at + bs * (e + Vector3(0, r * 0.14, 0)), col, Vector2.ZERO])
			p.append([at + bs * (e * 1.04 - Vector3(0, r * 0.3, 0)), col, Vector2.ZERO])
		var o: Vector3 = (p[0][0] as Vector3) + p[2][0] - at * 2.0
		FK.grp(st, seed)
		FK.tri(st, tip, p[0], p[2], o + d * r)
		FK.grp(st, seed)
		FK.quad(st, p[0], p[2], p[3], p[1], o - d * o.dot(d))


# A domed stud or rivet.
static func dome(k: Dictionary, at: Vector3, d: Vector3, r: float, b := "x_iron", col := IRON_W, n := 8, seed := 0.3) -> void:
	FK.into(_s(k, b), Transform3D(_to(d), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r, -r * 0.2, col], [r * 0.78, r * 0.42], [0.0, r * 0.66]], n, seed))


# A strip lying along pts, nrm[i] its face's way there, `side` across it: w wide (a number, or one a point), th thick, its long edges
# bevelled. `strap`: UVs as x_hide's straps want them. Its underside is made only from point `under` on (where it hangs free).
static func strip(k: Dictionary, b: String, pts: Array, nrm: Array, side: Vector3, w, th: float, col: Color, seed: float, strap := false, wear := 0.2, ends := true, under := 9999) -> void:
	var st := _s(k, b)
	var m := pts.size()
	var sd := fposmod(seed, 0.999) + (1.0 if strap else 0.0)
	var run := [0.0]
	for i in range(1, m):
		run.append(float(run[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var bv := minf(th * 0.6, 0.004)
	var row := func(i: int) -> Array:
		var hw: float = (w[i] if w is Array else w) * 0.5
		var hi := maxf(hw - bv, 0.0004)
		var mid := maxf(hi - 0.007, hi * 0.5)
		var out := []
		for e: Array in [[-hw, 0.0, wear], [-hw, th - bv, wear], [-hi, th, wear], [-mid, th, 1.0], [mid, th, 1.0], [hi, th, wear], [hw, th - bv, wear], [hw, 0.0, wear]]:
			out.append([(pts[i] as Vector3) + side * float(e[0]) + (nrm[i] as Vector3) * float(e[1]), _a(col, float(e[2]) * col.a if b != "x_hide" else e[2]), Vector2(run[i], float(e[0]) / hw if strap else float(e[0]))])
		return out
	var rows := []
	for i in m:
		rows.append(row.call(i))
	for part: Array in [[0, 1, -1.0, 0.0], [1, 2, -1.0, 1.0], [2, 5, 0.0, 1.0], [5, 6, 1.0, 1.0], [6, 7, 1.0, 0.0]]:
		FK.grp(st, sd)
		for i in m - 1:
			for j in range(part[0], part[1]):
				FK.quad(st, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], side * float(part[2]) + ((nrm[i] as Vector3) + nrm[i + 1]) * float(part[3]))
	FK.grp(st, sd)
	for i in range(under, m - 1):
		FK.quad(st, rows[i][0], rows[i + 1][0], rows[i + 1][7], rows[i][7], -(nrm[i] as Vector3) - nrm[i + 1])
	if not ends:
		return
	for e: int in [0, m - 1]:
		FK.grp(st, sd)
		var o: Vector3 = (pts[0] - pts[1]) if e == 0 else (pts[m - 1] - pts[m - 2])
		for j in range(1, 7):
			FK.tri(st, rows[e][0], rows[e][j], rows[e][j + 1], o)


# A round bar bent into a closed ring through pts.
static func ring(k: Dictionary, b: String, pts: Array, r: float, col: Color, n := 6, seed := 0.4) -> void:
	var m := pts.size()
	var c := Vector3.ZERO
	for p: Vector3 in pts:
		c += p / m
	var ax := ((pts[0] as Vector3) - c).cross((pts[m / 4] as Vector3) - c).normalized()
	FK.sheet(_s(k, b), m, n, func(i: int, j: int) -> Array:
		var p: Vector3 = pts[i % m]
		var tg: Vector3 = ((pts[(i + 1) % m] as Vector3) - pts[(i + m - 1) % m]).normalized()
		var o: Vector3 = tg.cross(ax)
		var a := TAU * (j % n) / n
		return [p + (o * cos(a) + ax * sin(a)) * r, col, Vector2(float(j) / n, float(i) / m)], false, seed)


static func circle(c: Vector3, u: Vector3, v: Vector3, r: float, n: int) -> Array:
	var out := []
	for i in n:
		out.append(c + (u * cos(TAU * i / n) + v * sin(TAU * i / n)) * r)
	return out


# ---------------------------------------------------------------- 22: the small table

# A tavern table on y = 0, its top at h: three boards let into cleats at their ends and pegged, a bow-tie key across a joint that
# opened, turned legs, a rail with a sawn edge, and stretchers worn hollow by feet.
static func table_small(k: Dictionary, w: float, d: float, h: float, pegs := true) -> void:
	var t := 0.044
	var cl := 0.078   # (the cleats' width)
	var y := h - t * 0.5
	var share := [0.31, 0.39, 0.3]
	var x := -w * 0.5
	for i in 3:
		var bw: float = w * share[i]
		board(k, Vector3(x + bw * 0.5, y, -d * 0.5 + cl - 0.004), Vector3(x + bw * 0.5, y, d * 0.5 - cl + 0.004), bw - 0.0035, t, Vector3.UP, _shade(OAK_L, i + 0.3), 0.21 + 0.27 * i, 0.0045, 3, {"top": 1, "joint": 1})
		x += bw
	for sz: float in [-1.0, 1.0]:
		var z := sz * (d * 0.5 - cl * 0.5)
		board(k, Vector3(-w * 0.5, y, z), Vector3(w * 0.5, y, z), cl, t - 0.0015, Vector3.UP, _shade(OAK, 4.0 + sz), 0.6 + 0.2 * sz, 0.006, 3, {"top": 1})
		if pegs:
			for i in 3:
				var px: float = -w * 0.5 + w * (share[0] * 0.5 if i == 0 else (share[0] + share[1] * 0.5 if i == 1 else 1.0 - share[2] * 0.5))
				for q: float in [-0.035, 0.035]:
					peg(k, Vector3(px + q, h - 0.0008, z), Vector3.UP, 0.0085, i + q)
	if pegs:   # (the key: a darker bow tie let into the two boards)
		var jx: float = w * (share[0] - 0.5)
		var kz := d * 0.12
		cut(k, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(jx, h - 0.0045, kz)), [Vector2(-0.046, -0.025), Vector2(0.0, -0.011), Vector2(0.046, -0.025), Vector2(0.046, 0.025), Vector2(0.0, 0.011), Vector2(-0.046, 0.025)], 0.011, OAK_D.darkened(0.3), 0.83, 0.0012, Vector2.RIGHT, "x_oak", false, 0.8)
	# the legs
	var lx := w * 0.5 - 0.098
	var lz := d * 0.5 - 0.098
	var sq := 0.074
	var under := h - t
	var y1 := under - 0.155   # (the turning runs from y0 to y1, square above and below)
	var y0 := 0.185
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var s := 0.5 + sx * 0.17 + sz * 0.31
			var c := _shade(OAK, s * 9.0)
			board(k, Vector3(sx * lx, y1, sz * lz), Vector3(sx * lx, under + 0.002, sz * lz), sq, sq, Vector3.BACK, c, s, 0.006, 1)
			board(k, Vector3(sx * lx, 0.062, sz * lz), Vector3(sx * lx, y0, sz * lz), sq, sq, Vector3.BACK, c, s + 0.05, 0.007, 1)
			var H := y1 - y0
			turned(k, Transform3D(Basis(Vector3.UP, s * 7.0), Vector3(sx * lx, y0, sz * lz)), [[0.03, -0.004], [0.036, 0.004], [0.036, 0.016], [0.025, 0.026, null, false, true], [0.026, 0.034], [0.0415, H * 0.36], [0.034, H * 0.6], [0.0225, H * 0.78], [0.022, H - 0.05, null, false, true], [0.034, H - 0.042], [0.034, H - 0.028], [0.025, H - 0.02, null, false, true], [0.036, H - 0.012], [0.03, H + 0.004]], c, s, 14, 2)
			turned(k, Transform3D(Basis(Vector3.UP, s * 5.0), Vector3(sx * lx, 0.0, sz * lz)), [[0.0, 0.0], [0.024, 0.0, null, true, true], [0.034, 0.012], [0.037, 0.028], [0.03, 0.044], [0.022, 0.053, null, false, true], [0.029, 0.066]], c.darkened(0.1), s, 12, 1)
	# the rails: a sawn lower edge, a scratched bead over it, pegged through the legs
	for f in 4:
		var bas := Basis(Vector3.UP, PI * 0.5 * f)
		var half := (lx if f % 2 == 0 else lz) - sq * 0.5 + 0.004
		var out := (lz if f % 2 == 0 else lx) + 0.012
		var top := 0.0
		var pts := [Vector2(-half, top), Vector2(-half, -0.128), Vector2(-half + 0.03, -0.128)]
		var n := 7
		for i in n + 1:   # (two hollows and a point between them)
			var u := float(i) / n
			pts.append(Vector2(lerpf(-half + 0.036, -0.012, u), -0.12 + 0.054 * pow(sin(PI * u), 0.75)))
		pts.append(Vector2(0.0, -0.134))
		for i in n + 1:
			var u := float(i) / n
			pts.append(Vector2(lerpf(0.012, half - 0.036, u), -0.12 + 0.054 * pow(sin(PI * u), 0.75)))
		pts.append_array([Vector2(half - 0.03, -0.128), Vector2(half, -0.128), Vector2(half, top)])
		cut(k, Transform3D(bas, bas * Vector3(0, under + 0.001, out)), pts, 0.022, _shade(OAK_L.darkened(0.08), f + 20.0), 0.13 + 0.21 * f, 0.003)
		for e: float in [0.022, 0.034]:   # (two scratched lines: raised beads)
			strip(k, "x_oak", [bas * Vector3(-half + 0.002, under - e, out + 0.0105), bas * Vector3(half - 0.002, under - e, out + 0.0105)], [bas.z, bas.z], bas.y, 0.0065, 0.0032, OAK, 0.4 + e, false, 0.2, false)
		for sx: float in [-1.0, 1.0]:
			for q: Vector2 in [Vector2(-0.014, -0.045), Vector2(0.012, -0.1)]:
				peg(k, bas * Vector3(sx * (lx if f % 2 == 0 else lz) + q.x, under + q.y, (lz if f % 2 == 0 else lx) + sq * 0.5 - 0.001), bas.z, 0.0075, f + q.x + sx)
	# the stretchers, hollowed by boots, their tenons right through and wedged
	for f in 4:
		var bas := Basis(Vector3.UP, PI * 0.5 * f)
		var half := lx if f % 2 == 0 else lz
		var out := lz if f % 2 == 0 else lx
		var yy := 0.142 if f % 2 == 0 else 0.108
		var reach := half + sq * 0.5 + (0.012 if f % 2 == 0 else -0.01)
		board(k, bas * Vector3(-half + sq * 0.5 - 0.004, yy, out), bas * Vector3(half - sq * 0.5 + 0.004, yy, out), 0.036, 0.05, Vector3.UP, _shade(OAK, f + 40.0), 0.27 + 0.19 * f, 0.007, 4, {"dip": 0.012 if f == 0 else 0.006})
		if f % 2 == 0:
			for sx: float in [-1.0, 1.0]:
				board(k, bas * Vector3(sx * (half + sq * 0.5 - 0.01), yy, out), bas * Vector3(sx * reach, yy, out), 0.02, 0.034, Vector3.UP, OAK_L, 0.7 + 0.1 * sx, 0.0025, 1)


# A peg's end, a hair proud and not quite round.
static func peg(k: Dictionary, at: Vector3, d: Vector3, r: float, seed: float) -> void:
	var st := _s(k, "x_oak")
	var bs := _to(d)
	var n := 7
	var sd := _h(seed, 0.7)
	var col := OAK_D.darkened(0.15)
	var rim := []
	for j in n:
		var a := TAU * j / n + seed
		rim.append(Vector2(cos(a), sin(a)) * r * (1.0 + 0.14 * (_h(j, sd) - 0.5)))
	FK.grp(st, sd)
	var mid := [at + bs * Vector3(0, 0.0022, 0), _a(col, 1.0), Vector2(100.0, 0.0)]
	for j in n:
		var p: Vector2 = rim[j]
		var q: Vector2 = rim[(j + 1) % n]
		FK.tri(st, mid, [at + bs * Vector3(p.x, 0.0014, p.y), _a(col, 0.3), Vector2(100.0 + p.x, p.y)], [at + bs * Vector3(q.x, 0.0014, q.y), _a(col, 0.3), Vector2(100.0 + q.x, q.y)], d)
	FK.grp(st, sd)
	for j in n:
		var p: Vector2 = rim[j]
		var q: Vector2 = rim[(j + 1) % n]
		FK.quad(st, [at + bs * Vector3(p.x, 0.0014, p.y), _a(col, 0.3), Vector2(100.0, 0)], [at + bs * Vector3(q.x, 0.0014, q.y), _a(col, 0.3), Vector2(100.0, 0)],
				[at + bs * Vector3(q.x * 1.1, -0.003, q.y * 1.1), _a(col.darkened(0.4), 1.0), Vector2(100.0, 0)], [at + bs * Vector3(p.x * 1.1, -0.003, p.y * 1.1), _a(col.darkened(0.4), 1.0), Vector2(100.0, 0)], bs * Vector3(p.x + q.x, 0, p.y + q.y))


# ---------------------------------------------------------------- 28: the iron-bound box

# Angle irons along the twelve edges of a box (its middle c, half its size `half`), e wide, and a pointed bracket riveted over each corner.
static func irons(k: Dictionary, c: Vector3, half: Vector3, e: float, arm: float, lod := 0) -> void:
	var st := _s(k, "x_iron")
	var sink := 0.02
	for ax in 3:
		var p := (ax + 1) % 3
		var q := (ax + 2) % 3
		var run := half[ax] - e * 1.02
		var n := 1 if lod > 0 else 3
		for sp: float in [-1.0, 1.0]:
			for sq: float in [-1.0, 1.0]:
				var sd := _h(ax * 4 + sp + sq * 2.0 + 9.0, 0.3)
				var rows := []
				for i in n + 1:
					var u := lerpf(-run, run, float(i) / n)
					var wa := e * (1.0 + 0.09 * (_h(i, sd) - 0.5))   # (drawn out by hand: never quite one width)
					var wb := e * (1.0 + 0.09 * (_h(i, sd + 0.4) - 0.5))
					var row := []
					for v: Array in [[-sink, wa, 0.9], [-0.003, wa, 0.2], [0.0, wa - 0.005, 0.2], [0.0, wa - 0.014, 0.95], [0.0, 0.016, 0.95], [0.0, 0.006, 0.05], [-1.0, 0.006, 0.05], [-1.0, 0.016, 0.95], [-1.0, wb - 0.014, 0.95], [-1.0, wb - 0.005, 0.2], [-1.003, wb, 0.2], [-1.0 - sink, wb, 0.9]]:
						var at := Vector3.ZERO
						at[ax] = u
						if float(v[0]) > -0.5:   # (on the face across p)
							at[p] = sp * (half[p] + float(v[0]))
							at[q] = sq * (half[q] - float(v[1]))
						else:
							at[q] = sq * (half[q] + float(v[0]) + 1.0)
							at[p] = sp * (half[p] - float(v[1]))
						row.append([c + at, _a(IRON, v[2]), Vector2(u, 0.0)])
					rows.append(row)
				var np := Vector3.ZERO
				np[p] = sp
				var nq := Vector3.ZERO
				nq[q] = sq
				for part: Array in [[0, 1, -nq], [1, 2, np - nq], [2, 5, np], [5, 6, np + nq], [6, 9, nq], [9, 10, nq - np], [10, 11, -np]]:
					FK.grp(st, sd)
					for i in n:
						for j in range(part[0], part[1]):
							FK.quad(st, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], part[2])
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				corner(k, c, half, Vector3(sx, sy, sz), e * 1.24, arm, 0.006, "x_iron", IRON.lightened(0.12), lod)


# One corner's bracket: three arms from the corner, each a leaf folded over the box's edge with its tip on that edge.
static func corner(k: Dictionary, c: Vector3, half: Vector3, s: Vector3, w: float, L: float, th: float, b := "x_iron", col := IRON, lod := 0) -> void:
	var st := _s(k, b)
	var cb := 0.005
	var ups := [th, th if s.y > 0.0 else 0.0015, th]   # (thin underneath: a box stands as high as it always did)
	var sd := _h(s.x + s.y * 2.0 + s.z * 4.0 + 8.0, 0.6)
	var at := func(a: int, dp: float, dq: float, up: float) -> Vector3:   # (on face a, dp and dq in from the other two)
		var p := (a + 1) % 3
		var q := (a + 2) % 3
		var v := Vector3.ZERO
		v[a] = s[a] * (half[a] + up)
		v[p] = s[p] * (half[p] + th - dp)
		v[q] = s[q] * (half[q] + th - dq)
		return c + v
	var tip := L + w * 0.62
	var ln := [Vector2(cb, cb), Vector2(tip, cb), Vector2(L + w * 0.33, w * 0.24), Vector2(L + w * 0.17, w * 0.52), Vector2(L + w * 0.1, w * 0.82), Vector2(L - w * 0.1, w), Vector2(w * 1.6, w), Vector2(w * 1.25, w * 1.07)]
	for i in range(7, 0, -1):   # (the other arm the same)
		ln.append(Vector2(ln[i].y, ln[i].x))
	var n := ln.size()
	var inn := _inset(ln, 0.008)
	var ix := Geometry2D.triangulate_polygon(PackedVector2Array(inn))
	for a in 3:
		var nn := Vector3.ZERO
		nn[a] = s[a]
		var tu: float = ups[a]
		var pt := func(q: Vector2, up: float, al: float) -> Array: return [at.call(a, q.x, q.y, up), _a(col, al), q]
		FK.grp(st, sd)
		for i in range(0, ix.size(), 3):
			FK.tri(st, pt.call(inn[ix[i]], tu, 0.72), pt.call(inn[ix[i + 1]], tu, 0.72), pt.call(inn[ix[i + 2]], tu, 0.72), nn)
		for i in n:
			FK.quad(st, pt.call(ln[i], tu, 0.15), pt.call(ln[(i + 1) % n], tu, 0.15), pt.call(inn[(i + 1) % n], tu, 0.72), pt.call(inn[i], tu, 0.72), nn)
		for i in range(1, n - 1):   # (its edge, down past the iron under it)
			var e: Vector2 = ((ln[i + 1] as Vector2) - ln[i]).normalized()
			var o := Vector2(e.y, -e.x) * 0.003
			FK.grp(st, sd)
			var out: Vector3 = at.call(a, o.x, o.y, 0.0) - at.call(a, 0.0, 0.0, 0.0)
			FK.quad(st, pt.call(ln[i], tu, 0.6), pt.call(ln[i + 1], tu, 0.6), pt.call((ln[i + 1] as Vector2) + o, -0.014, 0.9), pt.call((ln[i] as Vector2) + o, -0.014, 0.9), out)
		# the rolled edge it shares with the next face, and that edge's end
		var a2 := (a + 1) % 3
		var n2 := nn
		n2[a2] = s[a2]
		FK.grp(st, sd)
		var p0 := [at.call(a, cb, cb, tu), _a(col, 0.0), Vector2.ZERO]
		var p1 := [at.call(a, cb, tip, tu), _a(col, 0.1), Vector2.ZERO]
		var q0 := [at.call(a2, cb, cb, ups[a2]), _a(col, 0.0), Vector2.ZERO]
		var q1 := [at.call(a2, tip, cb, ups[a2]), _a(col, 0.1), Vector2.ZERO]
		FK.quad(st, p0, p1, q1, q0, n2)
		FK.grp(st, sd)
		var a3 := (a + 2) % 3
		var away := Vector3.ZERO
		away[a3] = -s[a3]
		FK.quad(st, p1, q1, [at.call(a2, tip + 0.003, cb, -0.014), _a(col, 0.9), Vector2.ZERO], [at.call(a, cb, tip + 0.003, -0.014), _a(col, 0.9), Vector2.ZERO], away)
		if nn.y < 0.0:   # (what it stands on: no rivets under it)
			continue
		for q: Vector2 in ([Vector2(w * 0.52, w * 0.52), Vector2(L - w * 0.1, w * 0.5), Vector2(w * 0.5, L - w * 0.1)] if lod == 0 else [Vector2(w * 0.52, w * 0.52)]):
			dome(k, at.call(a, q.x, q.y, th), nn, w * 0.12, b, IRON_W if b == "x_iron" else col, 8, sd)
	FK.grp(st, sd)
	FK.tri(st, [at.call(0, cb, cb, ups[0]), _a(col, 0.0), Vector2.ZERO], [at.call(1, cb, cb, ups[1]), _a(col, 0.0), Vector2.ZERO], [at.call(2, cb, cb, ups[2]), _a(col, 0.0), Vector2.ZERO], s)


# A strongbox of thick boards, s each way, standing on y = 0: boards of odd widths set a little back in angle irons, nailed; a strap round
# its middle, a ring on each side to carry it by.
static func box(k: Dictionary, s: float, col := OAK_L, lod := 0) -> void:
	var h := s * 0.5
	var c := Vector3(0, h, 0)
	var e := maxf(s * 0.078, 0.046)
	FK.chunk(_s(k, "x_oak"), c, Vector3.ONE * (s - 0.075), 0.004, _a(OAK_D.darkened(0.72), 1.0), Basis(), 0.5, 2)   # (dark in the joints)
	var faces := [Basis(), Basis(Vector3.UP, PI * 0.5), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI * 0.5), Basis(Vector3.RIGHT, -PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5)]
	for f in 6:
		var b: Basis = faces[f]
		var n := 5 if s > 0.9 else 4
		var ws := []
		var sum := 0.0
		for i in n:
			ws.append(0.8 + 0.5 * _h(i, f * 0.31 + 0.1))
			sum += ws[i]
		var span := s - e * 1.1
		var x := -span * 0.5
		var out := h - (0.001 if f == 4 else (0.004 if f == 5 else 0.009))   # (the top's boards end up where they always were)
		for i in n:
			var bw: float = span * ws[i] / sum
			var set := 0.0 if f >= 4 else 0.003 * _h(i, f + 0.5)
			var th := 0.03
			var z := out - set - th * 0.5
			board(k, c + b * Vector3(x + bw * 0.5, -h + e * 0.4, z), c + b * Vector3(x + bw * 0.5, h - e * 0.4, z), bw - 0.006, th, b.z, _shade(col, f * 7 + i + 0.5, 0.2), _h(f * 6 + i, 0.8), 0.007, 1 if f == 5 or lod > 0 else 2, {"joint": 1})
			if f != 5:
				for sy: float in [-1.0, 1.0]:
					for q: float in ([-0.26, 0.26] if bw > 0.17 and lod == 0 else [0.0]):
						if absf(x + bw * (0.5 + q)) > h - e * 2.2:   # (the bracket has it)
							continue
						rose(k, c + b * Vector3(x + bw * (0.5 + q) + 0.008 * (_h(i, f + q) - 0.5), sy * (h - e * 1.34 + 0.008 * _h(i, q + sy)), out - set), b.z, 0.0085, i + f * 0.7 + q)
			x += bw
	irons(k, c, Vector3.ONE * (h + 0.0025), e, s * 0.2, lod)
	# the strap round its middle, a rivet to every board or so
	var sw := e * 0.72
	for f in 4:
		var b: Basis = faces[f]
		var z := h - 0.0115
		var L := h - e * 0.9
		var pts := []
		var ws := []
		for i in 6:
			pts.append(c + b * Vector3(lerpf(-L, L, i / 5.0), 0.0015 * sin(i * 2.3 + f), z))
			ws.append(sw * (1.0 + 0.1 * (_h(i, f + 0.7) - 0.5)))
		strip(k, "x_iron", pts, pts.map(func(_p): return b.z), b.y, ws, 0.0095, IRON, _h(f, 0.15), false, 0.2, false)
		for i in 5:
			if f % 2 == 1 and i == 2:
				continue
			dome(k, c + b * Vector3(lerpf(-L, L, (i + 0.5) / 5.0), 0.0, z + 0.0095), b.z, sw * 0.17, "x_iron", IRON_W, 8, _h(i, f))
		if f % 2 == 1:   # a ring hanging from a staple on a plate
			var r := s * 0.09
			cut(k, Transform3D(b, c + b * Vector3(0, 0, z + 0.0105)), _rosette(sw * 0.98, 6), 0.008, IRON, 0.3, 0.002, Vector2.RIGHT, "x_iron", false, 0.2)
			ring(k, "x_iron", circle(c + b * Vector3(0, 0.0, z + 0.017), b.y, b.z, 0.0125, 10), 0.0045, IRON_W, 5)
			var tilt := Basis(b.x, 0.02)
			ring(k, "x_iron", circle(c + b * Vector3(0, 0.006 - r, z + 0.0175), b.x, tilt * b.y, r, 22), 0.0085, _a(IRON, 0.55), 6)


# A plate's outline, r out, with n scallops.
static func _rosette(r: float, n: int) -> Array:
	var out := []
	for i in n * 3:
		var a := TAU * i / (n * 3)
		out.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 3 != 0 else 0.86))
	return out


# ---------------------------------------------------------------- 29: trunk C, the traveller's

# Points round a rectangle w x d with rounded corners r, outset by o: [place in x and z, its way out, how rubbed]. Anticlockwise from above.
static func _around(w: float, d: float, r: float, o := 0.0) -> Array:
	var out := []
	for q in 4:
		var a0 := PI * 0.5 * q
		var cx := (w * 0.5 - r) * (1.0 if q in [0, 3] else -1.0)
		var cz := (d * 0.5 - r) * (1.0 if q in [0, 1] else -1.0)
		var lip0 := Vector2(cos(a0), sin(a0))
		var lip1 := Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5))
		out.append([Vector2(cx, cz) + lip0 * (r + o) - lip1 * 0.01, lip0, 1.0])
		for i in 4:
			var a := a0 + PI * 0.5 * i / 3.0
			out.append([Vector2(cx, cz) + Vector2(cos(a), sin(a)) * (r + o), Vector2(cos(a), sin(a)), 0.25])
		out.append([Vector2(cx, cz) + lip1 * (r + o) - lip0 * 0.01, lip1, 1.0])
	return out


# A band of `b` round that, rows [[height, outset, alpha], ...] from its foot up.
static func _band(k: Dictionary, b: String, w: float, d: float, r: float, rows: Array, col: Color, seed: float) -> void:
	var st := _s(k, b)
	var rings := []
	for q: Array in rows:
		var row := []
		var run := 0.0
		var pr := _around(w, d, r, q[1])
		for j in pr.size() + 1:
			var e: Array = pr[j % pr.size()]
			if j > 0:
				run += ((pr[(j - 1) % pr.size()][0] as Vector2) - e[0]).length()
			row.append([Vector3(e[0].x, q[0], e[0].y), _a(col, minf(e[2], q[2])), Vector2(run, q[0]), Vector3(e[1].x, 0, e[1].y)])
		rings.append(row)
	for i in rows.size() - 1:
		var lean := float(rows[i][1]) - float(rows[i + 1][1])
		var rise := float(rows[i + 1][0]) - float(rows[i][0])
		if i == 0 or absf(lean) > 0.001 or absf(float(rows[i][1]) - float(rows[i - 1][1])) > 0.001:
			FK.grp(st, seed)
		for j in rings[i].size() - 1:
			var a: Array = rings[i][j]
			var c: Array = rings[i + 1][j + 1]
			FK.quad(st, a, rings[i + 1][j], c, rings[i][j + 1], (a[3] + c[3]) * maxf(rise, 0.0002) + Vector3.UP * lean * 2.0)


# A buckle on a belt running down (dn) a face whose way out is n: a brass frame, its tongue, a keeper of leather under it.
static func _buckle(k: Dictionary, at: Vector3, n: Vector3, side: Vector3, w: float) -> void:
	var up := side.cross(n) if side.cross(n).y > 0.0 else n.cross(side)
	var hw := w * 0.5 + 0.011
	var hh := w * 0.5 + 0.002
	var pts := []
	for q in 4:
		var c := Vector2(1.0 if q in [0, 3] else -1.0, 1.0 if q in [0, 1] else -1.0)
		for i in 3:
			var a := PI * 0.5 * q + PI * 0.25 * i
			pts.append(at + side * (c.x * (hw - 0.008) + cos(a) * 0.008) + up * (c.y * (hh - 0.008) + sin(a) * 0.008))
	ring(k, "x_coin", pts, 0.0042, BRASS, 6, 0.2)
	FK.sweep(_s(k, "x_coin"), [at + up * hh + n * 0.001, at + up * hh * 0.4 + n * 0.0065, at - up * hh * 0.5 + n * 0.006, at - up * (hh + 0.003) + n * 0.0045], [0.003, 0.003, 0.0028, 0.002], BRASS, 5, 0.3)


# The hide trunk: body(k) standing on y = 0, lid(k) round its hinge (the back edge at the seam). Hide nailed over boards with brass, oak slats
# along the lid, three belts over the lot, buckled in front, a leather handle at each end.
const BELTS := [-0.31, 0.0, 0.31]
const SLATS := [0.42, 0.98, PI * 0.5, PI - 0.98, PI - 0.42]   # (angles round the lid)


static func trunk_hide(body: Dictionary, lid: Dictionary, w: float, h: float, d: float) -> void:
	var hb := h * 0.56
	var rise := h - hb
	var u := clampf(w / 0.71, 0.72, 1.5)   # (how big its fittings are)
	var r := 0.02 * u
	var o := -0.006   # (the hide lies this far inside the outline, so slats and belts end up on it)
	var bw := 0.05 * u
	var foot := 0.02 * u
	# ---- the body
	for sx: float in [-1.0, 1.0]:   # bearers under it
		board(body, Vector3(sx * w * 0.33, foot * 0.5, -d * 0.5 + 0.015), Vector3(sx * w * 0.33, foot * 0.5, d * 0.5 - 0.015), 0.055 * u, foot + 0.004, Vector3.UP, OAK_D, 0.5 + 0.2 * sx, 0.005, 1)
	_band(body, "x_hide", w, d, r, [[foot, o, 0.3], [foot + 0.03 * u, o, 1.0], [hb - 0.03 * u, o, 1.0], [hb, o, 0.3]], HIDE, 0.23)
	for e: Array in [[foot, 0.034 * u], [hb - 0.03 * u, 0.0285 * u]]:   # darker bindings round its foot and its mouth
		var y0: float = e[0]
		var y1: float = y0 + float(e[1])
		_band(body, "x_hide", w, d, r, [[y0, o, 0.4], [y0 + 0.0015, o + 0.0028, 0.15], [y0 + 0.008 * u, o + 0.0028, 1.0], [y1 - 0.008 * u, o + 0.0028, 1.0], [y1 - 0.0015, o + 0.0028, 0.15], [y1, o, 0.4]], HIDE_D, 0.51)
	var st := _s(body, "x_oak")   # the boards' top edge, and the floor under it all
	var rim := _around(w, d, r, o)
	var inn := _around(w - 0.05 * u, d - 0.05 * u, r * 0.6)
	var m := rim.size()
	var fl := foot + 0.02
	FK.grp(st, 0.3)
	for j in m:
		var j2 := (j + 1) % m
		var q := func(e: Array, y: float, al: float) -> Array: return [Vector3(e[0].x, y, e[0].y), _a(OAK_D, al), Vector2(e[0].x + e[0].y, 0.0)]
		FK.quad(st, q.call(rim[j], hb, 0.3), q.call(rim[j2], hb, 0.3), q.call(inn[j2], hb, 0.6), q.call(inn[j], hb, 0.6), Vector3.UP)
	FK.grp(st, 0.35)
	for j in m:
		var j2 := (j + 1) % m
		var q := func(e: Array) -> Array: return [Vector3(e[0].x, foot, e[0].y), _a(OAK_D.darkened(0.4), 1.0), Vector2(e[0].x, e[0].y)]
		FK.tri(st, [Vector3(0, foot, 0), _a(OAK_D.darkened(0.4), 1.0), Vector2.ZERO], q.call(rim[j]), q.call(rim[j2]), Vector3.DOWN)
	var cl := _s(body, "x_cloth")   # lined with sacking (hollow: Sara, Dec 13)
	FK.grp(cl, 0.2)
	for j in m:
		var a: Array = inn[j]
		var b: Array = inn[(j + 1) % m]
		var q := func(e: Array, y: float, al: float, run: float) -> Array: return [Vector3(e[0].x, y, e[0].y), LINING.darkened(al), Vector2(run, y)]
		var run := (a[0] as Vector2).angle() * 0.4
		var run2 := run + (a[0] as Vector2).distance_to(b[0])
		FK.quad(cl, q.call(a, fl, 0.62, run), q.call(b, fl, 0.62, run2), q.call(b, hb, 0.2, run2), q.call(a, hb, 0.2, run), -Vector3(a[1].x + b[1].x, 0, a[1].y + b[1].y))
	FK.grp(cl, 0.2)
	for j in m:
		var a: Array = inn[j]
		var b: Array = inn[(j + 1) % m]
		FK.tri(cl, [Vector3(0, fl, 0), LINING.darkened(0.45), Vector2.ZERO], [Vector3(a[0].x, fl, a[0].y), LINING.darkened(0.62), a[0]], [Vector3(b[0].x, fl, b[0].y), LINING.darkened(0.62), b[0]], Vector3.UP)
	# brass nails along both bindings
	for y: float in [foot + 0.017 * u, hb - 0.0155 * u]:
		for f in 4:
			var bas := Basis(Vector3.UP, PI * 0.5 * f)
			var half := (w if f % 2 == 0 else d) * 0.5 - r * 0.9
			var out := (d if f % 2 == 0 else w) * 0.5 + o + 0.0028
			var n := maxi(5, int(roundf(half * 2.0 / (0.05 * u))))
			for i in n + 1:
				var x := lerpf(-half, half, float(i) / n)
				if f % 2 == 0 and BELTS.any(func(q): return absf(x - q * w) < bw * 0.62):
					continue
				dome(body, bas * Vector3(x, y, out), bas.z, 0.0062 * u, "x_coin", BRASS, 6)
	# shoes on its bottom corners
	for q in 4:
		_shoe(body, w, d, r, o + 0.003, foot - 0.001, 0.075 * u, q, u)
	# the belts' lower halves: up the back, and from the buckle down the front
	for bx: float in BELTS:
		var x := bx * w
		var zf := d * 0.5 + o + 0.003
		var by := hb - 0.075 * u
		strip(body, "x_hide", [Vector3(x, foot + 0.002, zf), Vector3(x, hb * 0.5, zf + 0.0015), Vector3(x, by + 0.03 * u, zf)], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Vector3.RIGHT, bw, 0.004, STRAP, 0.31 + bx, true, 0.3)
		strip(body, "x_hide", [Vector3(x, foot + 0.002, -zf), Vector3(x, hb * 0.5, -zf - 0.001), Vector3(x, hb - 0.001, -zf)], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], Vector3.RIGHT, bw, 0.004, STRAP, 0.36 + bx, true, 0.3)
		_buckle(body, Vector3(x, by, zf + 0.0105), Vector3.BACK, Vector3.RIGHT, bw)
		var ky := by - bw * 0.95   # (the keeper the belt's end is tucked under)
		strip(body, "x_hide", [Vector3(x - bw * 0.56, ky, zf - 0.002), Vector3(x - bw * 0.54, ky, zf + 0.0105), Vector3(x + bw * 0.54, ky, zf + 0.0105), Vector3(x + bw * 0.56, ky, zf - 0.002)], [Vector3(-1, 0, 0.3).normalized(), Vector3(-0.7, 0, 0.7), Vector3(0.7, 0, 0.7), Vector3(1, 0, 0.3).normalized()], Vector3.UP, 0.014 * u, 0.003, HIDE_D, 0.8, false, 0.3)
	# a handle at each end
	for sx: float in [-1.0, 1.0]:
		var xo := sx * (w * 0.5 + o)
		var hy := hb * 0.62
		var hz := d * 0.17
		var pts := []
		var nr := []
		for i in 9:
			var f := i / 8.0 * 2.0 - 1.0
			pts.append(Vector3(xo + sx * (0.0035 + 0.02 * u * (1.0 - pow(absf(f), 2.6))), hy - 0.022 * u * (1.0 - f * f), f * hz))
			nr.append(Vector3(sx, 0.0, f * absf(f) * 0.7).normalized())
		FK.sweep(_s(body, "x_hide"), pts, [Vector2(0.012, 0.004), Vector2(0.011, 0.005), Vector2(0.01, 0.0065), Vector2(0.01, 0.0075), Vector2(0.01, 0.008), Vector2(0.01, 0.0075), Vector2(0.01, 0.0065), Vector2(0.011, 0.005), Vector2(0.012, 0.004)].map(func(v): return v * u), _a(STRAP, 0.7), 8, 0.44, Vector3.UP)
		for sz: float in [-1.0, 1.0]:
			var pb := Basis(Vector3.UP, sx * PI * 0.5)
			cut(body, Transform3D(pb, Vector3(xo + sx * 0.0055, hy, sz * (hz + 0.004 * u))), _plate(0.02 * u, 0.026 * u), 0.005, BRASS, 0.2, 0.0012, Vector2.RIGHT, "x_coin", false)
			for sy: float in [-1.0, 1.0]:
				dome(body, Vector3(xo + sx * 0.0078, hy + sy * 0.0165 * u, sz * (hz + 0.004 * u)), Vector3(sx, 0, 0), 0.0045 * u, "x_coin", BRASS.darkened(0.2), 6)
	# ---- the lid, about its hinge
	var c := Vector3(0, 0.0012, d * 0.5)
	var steps := 14 if d < 0.8 else 18
	var hz := d * 0.5 + o
	var ry := rise - 0.0092
	var xs := []
	for i in 4:   # (its ends rounded over like the body's corners)
		var a := PI * 0.5 * i / 3.0
		xs.append([r * (1.0 - cos(a)), r * (1.0 - sin(a)), 0.25])
	xs.append([r + 0.01, 0.0, 1.0])
	var prof := []
	for e: Array in xs:
		prof.append([-(w * 0.5 + o) + float(e[0]), e[1], e[2]])
	for i in range(xs.size() - 1, -1, -1):
		prof.append([(w * 0.5 + o) - float(xs[i][0]), xs[i][1], xs[i][2]])
	var arc := func(a: float, off: float) -> Vector3: return c + Vector3(0, sin(a) * (ry + off), cos(a) * (hz + off))
	var way := func(a: float) -> Vector3: return Vector3(0, sin(a) * hz, cos(a) * ry).normalized()
	var hl := _s(lid, "x_hide")
	FK.grp(hl, 0.27)
	for i in prof.size() - 1:
		for j in steps:
			var q := func(ii: int, jj: int) -> Array:
				var a := PI * jj / steps
				var p: Vector3 = arc.call(a, -float(prof[ii][1]))
				p.x = prof[ii][0]
				return [p, _a(HIDE, minf(prof[ii][2], 0.35 if jj == 0 or jj == steps else 1.0)), Vector2(p.x, a * hz)]
			FK.quad(hl, q.call(i, j), q.call(i + 1, j), q.call(i + 1, j + 1), q.call(i, j + 1), way.call(PI * (j + 0.5) / steps))
	for sx: float in [-1.0, 1.0]:   # its ends
		var ex := sx * (w * 0.5 + o)
		FK.grp(hl, 0.33)
		for j in steps:
			var tri := [[c + Vector3(ex, 0, 0), _a(HIDE, 1.0), Vector2.ZERO]]
			for jj: int in [j, j + 1]:
				var p: Vector3 = arc.call(PI * jj / steps, -r)
				p.x = ex
				tri.append([p, _a(HIDE, 0.3), Vector2(p.z, p.y)])
			FK.tri(hl, tri[0], tri[1], tri[2], Vector3(sx, 0, 0))
	# underneath: the boards' edge, and a hollow lined like the box
	var lo := _s(lid, "x_oak")
	var ix := w * 0.5 - 0.028 * u
	var iz := d * 0.5 - 0.028 * u
	FK.grp(lo, 0.4)
	for i in prof.size() - 1:
		for sz: float in [-1.0, 1.0]:
			var p0 := c + Vector3(prof[i][0], 0, sz * (hz - float(prof[i][1])))
			var p1 := c + Vector3(prof[i + 1][0], 0, sz * (hz - float(prof[i + 1][1])))
			var ed := func(p: Vector3) -> Array: return [p, _a(OAK_D, 0.6), Vector2(p.x, p.z)]
			FK.quad(lo, ed.call(p0), ed.call(p1), ed.call(c + Vector3(clampf(p1.x, -ix, ix), 0, sz * iz)), ed.call(c + Vector3(clampf(p0.x, -ix, ix), 0, sz * iz)), Vector3.DOWN)
	for sx: float in [-1.0, 1.0]:
		var ex := sx * (w * 0.5 + o)
		var ed := func(p: Vector3) -> Array: return [p, _a(OAK_D, 0.6), Vector2(p.x, p.z)]
		FK.quad(lo, ed.call(c + Vector3(ex, 0, -hz + r)), ed.call(c + Vector3(ex, 0, hz - r)), ed.call(c + Vector3(sx * ix, 0, iz)), ed.call(c + Vector3(sx * ix, 0, -iz)), Vector3.DOWN)
	var li := _s(lid, "x_cloth")
	FK.grp(li, 0.2)
	var n2 := 8
	var inside := func(j: int, x: float, dk: float) -> Array:
		var a := PI * j / n2
		return [c + Vector3(x, sin(a) * (ry - 0.022 * u), cos(a) * iz), LINING.darkened(dk), Vector2(x, a * hz)]
	for j in n2:
		FK.quad(li, inside.call(j, -ix, 0.35), inside.call(j, ix, 0.35), inside.call(j + 1, ix, 0.35), inside.call(j + 1, -ix, 0.35), -way.call(PI * (j + 0.5) / n2))
	for sx: float in [-1.0, 1.0]:
		FK.grp(li, 0.2)
		for j in n2:
			FK.tri(li, [c + Vector3(sx * ix, 0, 0), LINING.darkened(0.35), Vector2.ZERO], inside.call(j, sx * ix, 0.35), inside.call(j + 1, sx * ix, 0.35), Vector3(-sx, 0, 0))
	# bindings over its ends and along its mouth, nailed
	for sx: float in [-1.0, 1.0]:
		var bx2 := sx * (w * 0.5 + o - r - 0.018 * u)
		var pts := []
		var nr := []
		for j in steps + 1:
			var p: Vector3 = arc.call(PI * j / steps, 0.0)
			pts.append(Vector3(bx2, p.y, p.z))
			nr.append(way.call(PI * j / steps))
		strip(lid, "x_hide", pts, nr, Vector3.RIGHT, 0.036 * u, 0.0028, HIDE_D, 0.6 + 0.1 * sx, false, 0.2)
		var n3 := int(roundf(PI * hz / (0.058 * u)))
		for j in n3 + 1:
			var a := lerpf(0.13, PI - 0.13, float(j) / n3)
			var p: Vector3 = arc.call(a, 0.0028)
			dome(lid, Vector3(bx2, p.y, p.z), way.call(a), 0.0062 * u, "x_coin", BRASS, 6)
		var n4 := int(roundf(PI * (hz - r) / (0.05 * u)))   # (and round the end's own edge)
		for j in n4 + 1:
			var a := lerpf(0.1, PI - 0.1, float(j) / n4)
			var p: Vector3 = arc.call(a, -r - 0.011 * u)
			dome(lid, Vector3(sx * (w * 0.5 + o), p.y, p.z), Vector3(sx, 0, 0), 0.0056 * u, "x_coin", BRASS, 6)
	# oak slats along it, each held by a brass clip at its ends
	for a: float in SLATS:
		var p: Vector3 = arc.call(a, 0.0035)
		var nn: Vector3 = way.call(a)
		var L := w * 0.5 + o - r - 0.04 * u
		var s := 0.15 + a * 0.23
		board(lid, Vector3(-L, p.y, p.z), Vector3(L, p.y, p.z), 0.038 * u, 0.009, nn, _shade(OAK_L, a * 5.0), s, 0.0032, 3)
		for sx: float in [-1.0, 1.0]:
			var q := Vector3(sx * (L - 0.016 * u), p.y, p.z)
			var sd := nn.cross(Vector3.RIGHT)
			strip(lid, "x_coin", [q - sd * 0.0215 * u - nn * 0.004, q - sd * 0.021 * u + nn * 0.0048, q + sd * 0.021 * u + nn * 0.0048, q + sd * 0.0215 * u - nn * 0.004], [(-sd * 2.0 + nn * 0.4).normalized(), (nn - sd).normalized(), (nn + sd).normalized(), (sd * 2.0 + nn * 0.4).normalized()], Vector3.RIGHT, 0.014 * u, 0.0016, BRASS, 0.3)
	# the belts over it all, their ends hanging down through the buckles
	for bx: float in BELTS:
		var x := bx * w
		var pts := []
		var nr := []
		var on := 0.0195 * u / hz + 0.03
		var way2 := [[PI, 0.0]]   # [angle, how far off the hide]
		for i in range(SLATS.size() - 1, -1, -1):
			way2.append_array([[SLATS[i] + on, 0.0088], [SLATS[i] - on, 0.0088]])
			way2.append([(SLATS[i] + (SLATS[i - 1] if i > 0 else 0.0)) * 0.5, 0.0034 if i > 0 else 0.002])
		way2.append([0.0, 0.0])
		for e: Array in way2:   # (over the slats, and pressed down by the years between them)
			var p: Vector3 = arc.call(e[0], 0.0008 + float(e[1]))
			pts.append(Vector3(x, p.y, p.z))
			nr.append(way.call(e[0]))
		var wide := []
		for q in pts:
			wide.append(bw)
		var zf := d + o + 0.0075
		for e: Array in [[-0.03, 1.0], [-0.075, 1.0], [-0.125, 0.98], [-0.15, 0.7], [-0.163, 0.22]]:
			pts.append(Vector3(x, float(e[0]) * u, zf + (0.0012 if float(e[0]) > -0.1 else 0.0004)))
			nr.append(Vector3.BACK)
			wide.append(bw * float(e[1]))
		strip(lid, "x_hide", pts, nr, Vector3.RIGHT, wide, 0.0034, STRAP, 0.34 + bx, true, 0.3, true, pts.size() - 6)
		for i in 2:   # (holes for the buckle's tongue)
			dome(lid, Vector3(x, (-0.112 - 0.022 * i) * u, zf + 0.0036), Vector3.BACK, 0.0028 * u, "x_iron", Color(0.05, 0.04, 0.035, 0.9), 6)


static func _plate(hx: float, hy: float) -> Array:
	return [Vector2(-hx, -hy * 0.6), Vector2(-hx * 0.55, -hy), Vector2(hx * 0.55, -hy), Vector2(hx, -hy * 0.6), Vector2(hx, hy * 0.6), Vector2(hx * 0.55, hy), Vector2(-hx * 0.55, hy), Vector2(-hx, hy * 0.6)]


# A pressed brass shoe wrapped round bottom corner q, its top edge drawn up to a point on the corner, nailed.
static func _shoe(k: Dictionary, w: float, d: float, r: float, o: float, y0: float, hh: float, q: int, u: float) -> void:
	var pr := _around(w, d, r, o)
	var six := pr.slice(q * 6, q * 6 + 6)
	var reach := 0.055 * u
	var a: Array = six[0]
	var b: Array = six[5]
	var tan0 := Vector2(a[1].y, -a[1].x)
	var tan1 := Vector2(-b[1].y, b[1].x)
	var cols := [[a[0] + tan0 * reach, a[1], 0.42], [a[0] + tan0 * reach * 0.45, a[1], 0.52], [a[0], a[1], 0.86]]
	for i in range(1, 5):
		cols.append([six[i][0], six[i][1], 1.0 if i in [2, 3] else 0.95])
	cols.append_array([[b[0], b[1], 0.86], [b[0] + tan1 * reach * 0.45, b[1], 0.52], [b[0] + tan1 * reach, b[1], 0.42]])
	var st := _s(k, "x_coin")
	var n := cols.size()
	var pt := func(i: int, y: float, out: float) -> Array:
		var p: Vector2 = cols[i][0] + cols[i][1] * out
		return [Vector3(p.x, y, p.y), BRASS, Vector2.ZERO]
	FK.grp(st, 0.2)
	for i in n - 1:
		FK.quad(st, pt.call(i, y0, 0.0), pt.call(i + 1, y0, 0.0), pt.call(i + 1, y0 + hh * float(cols[i + 1][2]), 0.0), pt.call(i, y0 + hh * float(cols[i][2]), 0.0), Vector3(cols[i][1].x + cols[i + 1][1].x, 0, cols[i][1].y + cols[i + 1][1].y))
	FK.grp(st, 0.2)
	for i in n - 1:   # (its top edge)
		FK.quad(st, pt.call(i, y0 + hh * float(cols[i][2]), 0.0), pt.call(i + 1, y0 + hh * float(cols[i + 1][2]), 0.0), pt.call(i + 1, y0 + hh * float(cols[i + 1][2]) + 0.001, -0.004), pt.call(i, y0 + hh * float(cols[i][2]) + 0.001, -0.004), Vector3(0, 3, 0) + Vector3(cols[i][1].x, 0, cols[i][1].y))
	for i: int in [0, n - 1]:
		FK.grp(st, 0.2)
		var t2: Vector2 = tan0 if i == 0 else tan1
		FK.quad(st, pt.call(i, y0, 0.0), pt.call(i, y0 + hh * float(cols[i][2]), 0.0), pt.call(i, y0 + hh * float(cols[i][2]), -0.004), pt.call(i, y0, -0.004), Vector3(t2.x, 0, t2.y))
		var j := 1 if i == 0 else n - 2
		for e: Array in [[i, 0.21], [j, 0.26]]:
			var c2: Array = cols[e[0]]
			var p: Vector2 = c2[0] - (t2 * 0.009 * u if e[0] == i else Vector2.ZERO)
			dome(k, Vector3(p.x, y0 + hh * float(e[1]) + (0.006 if e[0] == j else 0.0), p.y), Vector3(c2[1].x, 0, c2[1].y), 0.0045 * u, "x_coin", BRASS.darkened(0.2), 6)
