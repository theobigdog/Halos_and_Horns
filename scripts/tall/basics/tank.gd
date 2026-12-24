# A tank top (Dec 22), over panel.gd: washed jersey with deep armholes and a scooped neck bound in another color, a torn hem over a
# layer under it, clawed across the front (cloth.gd's print), and studded leather wristbands. A piece is a list of options over TANK:
#   top(sk, prefix, skin_hex, o)
# Its armholes are cut: the body and the shoulders are built whole, as a T-shirt's, and clipped along one line (panel.gd's cut), so
# the edge is clean however coarse the cloth is, and lies on the shoulder it was cut from. The skin it leaves bare (chest, shoulders,
# armpits, arms) is the body's own, in the one skin the head's neck is drawn with.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")
const Cut = preload("res://scripts/tall/basics/cut.gd")
const Cloth = preload("res://scripts/tall/basics/cloth.gd")
const T = preload("res://scripts/tall/basics/trim.gd")
const P = preload("res://scripts/tall/basics/panel.gd")
const Fit = preload("res://scripts/tall/basics/fit.gd")

const TANK := {
	"cut": "tee",
	"cloth": "#cfc8b8",
	"stitch": "",
	"bind": "#1d1b1f",           # the neck's and the armholes' edges
	"bind_w": 0.0102,            # half as wide as they are
	"neck": [1.765, 1.838, 0.089],      # how low it is in front and behind, and how far out its straps begin
	# how far out the armhole's edge runs: [height, in front, behind]
	"hole": [[1.92, 0.163, 0.163], [1.84, 0.158, 0.156], [1.78, 0.147, 0.147], [1.73, 0.142, 0.146], [1.695, 0.149, 0.154], [1.662, 0.168, 0.171], [1.634, 0.2, 0.2], [1.61, 0.27, 0.27]],
	"hem": 1.1, "hem_cut": "torn",
	"under": null,               # another layer below the hem: {"col", "drop", "edge"}
	"bands": null,               # wristbands: {"col", "studs", "x": where, "w": how wide}
	"sleeve": 0.0,
	"ease": 0.021, "sleeve_ease": 0.0,
	"fold": 1.0,
	"band": 1.0, "neck_edge": "", "cuff": null, "rib": "",
	"paint": {},
}

static var _cache := {}
static var _bare := {}
static var _necks := {}


# The shell of a top that lies on bare shoulders: nothing pulled straight over them.
class Bare extends Cloth.Shell:
	func yoke(_p: Vector3, _n: Vector3) -> float:
		return 0.0

	func sloped(p: Vector3) -> Vector3:
		return p


static func top(sk: Skeleton3D, prefix: String, skin_hex: String, opts: Dictionary) -> void:
	var o: Dictionary = TANK.merged(opts, true)
	var c = Cut.on(sk)
	var nl = _scoop(c, o["neck"])
	var key := "%s %s" % [c.kind, str(o)]
	if c.kind == "woman":
		F.use_bones(1.0)      # (its scoop bares the collarbones, the straps lie over them)
	else:
		M.use_bones(DB.BONES if c.kind == "demon_starter" else 1.0)
	if not _cache.has(key):
		_cache[key] = _mesh(c, o, nl)
	_skin(sk, prefix, skin_hex, c, o)
	F.use_bones()
	M.use_bones(0.0)
	K.put(sk, prefix + "Cloth", _cache[key], Cloth.look_mat(o, Cloth.col(o["stitch"], Cloth.col(o["cloth"]).darkened(0.2))))
	Fit.attach(sk, prefix)


# How high the neckline is, x to the side.
static func _neck_y(neck: Array, x: float, front: bool) -> float:
	var low := float(neck[0 if front else 1])
	return low + (1.9 - low) * pow(clampf(x / float(neck[2]), 0.0, 1.0), 2.8)


# A scooped neckline (cut.gd's are round: on a body's front their sides run far out): straight straps from `x` out.
static func _scoop(c, neck: Array) -> Cut.Neckline:
	var key := "%s %s" % [c.kind, str(neck)]
	if _necks.has(key):
		return _necks[key]
	var n := Cut.Neckline.new()
	n.ys.resize(72)
	for i in 72:
		# (the two sides the same)
		var m := posmod(36 - i, 72)
		if i > 18 and i < 54:
			continue
		var a := TAU * i / 72.0
		var lo := 1.7
		var hi := 1.9
		for q in 13:
			var y := (lo + hi) * 0.5
			if y > _neck_y(neck, absf((c.torso(y, a) as Vector3).x), sin(a) > 0.0):
				hi = y
			else:
				lo = y
		n.ys[i] = (lo + hi) * 0.5
		n.ys[m] = n.ys[i]
	_necks[key] = n
	return n


# How far outside the armhole's line p is (under 0: cloth).
static func _out(hole: Array, p: Vector3) -> float:
	var y := p.y
	var i := 0
	while i < hole.size() - 2 and y < float(hole[i + 1][0]):
		i += 1
	var t := clampf((float(hole[i][0]) - y) / (float(hole[i][0]) - float(hole[i + 1][0])), 0.0, 1.0)
	var back := smoothstep(0.03, -0.05, p.z)
	var x := lerpf(lerpf(float(hole[i][1]), float(hole[i][2]), back), lerpf(float(hole[i + 1][1]), float(hole[i + 1][2]), back), t)
	if y < float(hole[-1][0]):
		x = 1.0
	return absf(p.x) - x


static func _mesh(c, o: Dictionary, nl) -> ArrayMesh:
	var sh := Bare.new(c, o)
	var weave := P.Weave.new(sh)
	var tint := Cloth.col(o["cloth"])
	var bind := Cloth.col(o["bind"])
	var hole: Array = o["hole"]
	var out := func(p: Vector3) -> float: return _out(hole, p)
	var b := K.Bag.new()
	var fix := []
	b.use(Cloth._hem_rule(c.rule()))
	var first: int = b.idx.size()
	var cols := P.closed_cols(Cloth.COLS)
	P.body(b, sh, nl, P.rows(sh, sh.hem, 0.0235, 0.0098), func(_i: int) -> Array: return cols, {"part": Cloth.P_WASH, "tint": tint}, fix, weave)
	var lines := P.cut(b, first, out)
	b.use(c.rule())
	for side: float in [-1.0, 1.0]:
		first = b.idx.size()
		_shoulder(b, sh, side, tint, fix, weave, hole)
		lines.append_array(P.cut(b, first, out))
	for side: float in [-1.0, 1.0]:
		_bind(b, lines, side, bind, float(o["bind_w"]))
	_neck(b, c, sh, nl, bind, float(o["bind_w"]))
	b.use(Cloth._hem_rule(c.rule()))
	if o["under"] != null:
		Cloth._under(b, sh, o["under"])
	b.use(c.rule())
	if o["bands"] != null:
		for side: float in [-1.0, 1.0]:
			_wrist(b, c, side, o["bands"])
	return P.compact(P.finish(b, fix))


# The top of the shoulder is the arm's own root: the strap's cloth over it.
static func _shoulder(b, sh, side: float, tint: Color, fix: Array, weave, hole: Array) -> void:
	var c = sh.c
	var sides := 26
	var tab: Array = c.arm_table(side, sides) if c.kind != "woman" else []
	var xs := []
	for x: float in c.fig.arm_xs(c.fig.ARM_X0, 0.3):
		xs.append(x)
	var rows := []
	for x: float in xs:
		var row := []
		var most := 0.0
		for j in sides:
			var p := _root(c, side, x, TAU * j / sides, sh.lie)
			row.append(p)
			most = minf(most, _out(hole, p))
		rows.append(row)
		if most >= 0.0:      # (all of it outside the armhole from here)
			break
	var us := []
	for row: Array in rows:
		us.append(row.map(func(p: Vector3) -> float: return weave.u(p)))
	b.group()
	var base := T.sheet(b, rows, true, func(p: Vector3) -> Vector3:
			var cc: Vector3 = c.arm_c(side, 0.3)
			return Vector3(0.0, p.y - cc.y, p.z - cc.z),
			func(i: int, j: int) -> Vector2: return Vector2(us[i][j % sides], (rows[i][j % sides] as Vector3).y),
			Cloth.flat2,
			func(_i: int, _j: int) -> Color: return tint,
			func(_i: int) -> float: return Cloth.P_WASH)
	for i in rows.size():
		for j in sides + 1:
			fix.append([base + i * (sides + 1) + j, Cut.arm_nrm(tab, xs[i], j % sides) if not tab.is_empty() else _root_n(side, xs[i], TAU * j / sides, true), 1.0])


# The woman's shoulder. In front, the bend her arm's root sets out with (tall_figure.gd's _foot) jumps twice within a hand's
# breadth, where the chest's own bend does, and the root ripples: every other top covers it. The same surface with that bend
# evened out round the loop; the other three bodies' as they are.
static var _bends := PackedVector3Array()

static func _bend(phi: float) -> Vector3:
	if _bends.is_empty():
		var raw := []
		for i in 72:
			raw.append(F._foot(TAU * i / 72.0)[6])
		for i in 72:
			var sum := Vector3.ZERO
			var w := 0.0
			for k in range(-14, 15):
				var g := exp(-pow(k / 7.0, 2.0))
				sum += (raw[posmod(i + k, 72)] as Vector3) * g
				w += g
			_bends.append(sum / w)
	var f := fposmod(phi, TAU) / TAU * 72.0
	return _bends[int(f) % 72].lerp(_bends[(int(f) + 1) % 72], f - floorf(f))


# (her left side)
static func _flare(x: float, phi: float, over := false) -> Vector3:
	var s := clampf((x - F.ARM_X0) / (F.ARM_JOIN - F.ARM_X0), 0.0, 1.0)
	var foot: Array = F._foot(phi)
	var l0: float = foot[3] * F.FOOT_LEAVE
	var s2 := s * s
	var s3 := s2 * s
	return F._boned(F._flare(s, phi) + (_bend(phi) - (foot[6] as Vector3)) * l0 * l0 * (0.5 * s2 - 1.5 * s3 + 1.5 * s3 * s - 0.5 * s3 * s2), 1.0, over)


static func _root_n(side: float, x: float, phi: float, over := false) -> Vector3:
	var x0 := clampf(x - 0.0006, F.ARM_X0, F.ARM_JOIN)
	var x1 := clampf(x + 0.0006, F.ARM_X0, F.ARM_JOIN)
	var n := (_flare(x, phi + 0.01, over) - _flare(x, phi - 0.01, over)).cross(_flare(x1, phi, over) - _flare(x0, phi, over)).normalized()
	var s := (x - F.ARM_X0) / (F.ARM_JOIN - F.ARM_X0)
	if n.dot((F._foot(phi)[1] as Vector3) * (1.0 - s) + Vector3(0.0, cos(phi), sin(phi)) * s) < 0.0:
		n = -n
	return Vector3(n.x * side, n.y, n.z)


static func _root(c, side: float, x: float, phi: float, d := 0.0) -> Vector3:
	if c.kind != "woman" or x >= F.ARM_JOIN:
		return c.arm(side, x, phi, d)
	var p := _flare(x, phi, d != 0.0)
	p.x *= side
	return p + _root_n(side, x, phi, true) * d if d != 0.0 else p


# The binding round an armhole: along the outer of the cut edges (the body's cloth runs on under the shoulder's).
static func _bind(b, lines: Array, side: float, tint: Color, w0: float) -> void:
	var mid := Vector2(1.755, Cut.AXIS_Z)
	var n := 90
	var far := PackedFloat32Array()
	far.resize(n)
	far.fill(-1.0)
	var at := PackedFloat32Array()
	at.resize(n)
	for line: Array in lines:
		for i in line.size() - 1:
			var p: Vector3 = line[i]
			var q: Vector3 = line[i + 1]
			if p.x * side < 0.0:
				continue
			var p2 := Vector2(p.y, p.z) - mid
			var q2 := Vector2(q.y, q.z) - mid
			var a0 := p2.angle()
			var da := wrapf(q2.angle() - a0, -PI, PI)
			if absf(da) < 1e-6:
				continue
			for k in n:
				var t := wrapf(TAU * k / n - a0, -PI, PI) / da
				if t < 0.0 or t > 1.0:
					continue
				var s: Vector3 = p.lerp(q, t)
				var r := (Vector2(s.y, s.z) - mid).length()
				if r > far[k]:
					far[k] = r
					at[k] = s.x
	var ks := range(n).filter(func(k: int) -> bool: return far[k] > 0.0)
	var m := ks.size()
	if m < 8:
		return
	# (over the step from the one cloth to the other in an even line, on top of both)
	var pts := []
	for i in m:
		var r := 0.0
		var x := 0.0
		var w := 0.0
		for d in range(-3, 4):
			var most := 0.0
			for e in [-1, 0, 1]:
				most = maxf(most, far[ks[posmod(i + d + e, m)]])
			var g := exp(-d * d / 4.0)
			r += lerpf(far[ks[posmod(i + d, m)]], most, 0.7) * g
			x += at[ks[posmod(i + d, m)]] * g
			w += g
		var a: float = TAU * ks[i] / n
		pts.append(Vector3(x / w, mid.x + cos(a) * r / w, mid.y + sin(a) * r / w))
	pts.append(pts[0])
	pts = P.even(pts, 0.0148)
	if (pts[0] as Vector3).distance_to(pts[-1]) < 0.004:
		pts.remove_at(pts.size() - 1)
	var outs := []
	for p: Vector3 in pts:
		outs.append((p - Vector3(0.055 * side, minf(p.y, 1.745), Cut.AXIS_Z)).normalized())
	for i in pts.size():
		pts[i] += outs[i] * 0.0018
	# (which way is out to the arm depends on the way round)
	var way: float = ((pts[1] as Vector3) - (pts[0] as Vector3)).cross(outs[0]).x * side
	T.band(b, [pts, outs], _fold(way), tint, Cloth.P_RIB, true, false, w0)


# A strip folded over an edge, seen from both sides: its cross-section, the edge toward + (way > 0) or -.
static func _fold(way: float) -> Array:
	var prof := [[-1.05, -0.14, 0.7], [-0.95, 0.2, 0.95], [-0.2, 0.32, 1.0], [0.55, 0.24, 1.0], [0.85, -0.02, 0.9], [0.6, -0.34, 0.6], [-0.7, -0.42, 0.5]]
	if way >= 0.0:
		return prof
	prof = prof.map(func(e: Array) -> Array: return [-float(e[0]), e[1], e[2]])
	prof.reverse()
	return prof


# The neck's, the same, lying on the skin.
static func _neck(b, c, sh, nl, tint: Color, w: float) -> void:
	var pts := []
	for i in 145:
		var a := TAU * (i % 144) / 144.0
		pts.append(c.torso(c.along(a, nl.y(a), 0.001), a, sh.lie))
	pts = P.even(pts, 0.0125)
	if (pts[0] as Vector3).distance_to(pts[-1]) < 0.004:
		pts.remove_at(pts.size() - 1)
	var outs := []
	for p: Vector3 in pts:
		# (the torso's angle that gives this point's direction, near enough)
		var a := atan2((p.z - c.neck_zc(p.y)) / 1.05, p.x)
		for q in 2:
			var e: Vector3 = c.torso(p.y, a)
			a += wrapf(atan2(p.z - Cut.AXIS_Z, p.x) - atan2(e.z - Cut.AXIS_Z, e.x), -PI, PI)
		outs.append(c.torso_n(p.y, a))
	var up: float = ((pts[1] as Vector3) - (pts[0] as Vector3)).cross(outs[0]).y
	T.band(b, [pts, outs], _fold(up), tint, Cloth.P_RIB, true, false, w)


# A studded leather band round the wrist.
static func _wrist(b, c, side: float, w: Dictionary) -> void:
	var x := float(w.get("x", 0.918))
	var h := float(w.get("w", 0.046)) * 0.5
	var on := func(q: Vector2, d: float) -> Vector3: return c.arm(side, x + q.y, q.x / 0.05, d)
	var tint := Cloth.col(w["col"])
	T.band(b, T.ring(on, TAU * 0.05, 0.0, 26, 0.0), [[-h - 0.0004, -0.001, 0.6], [-h, 0.0034, 0.95], [-h + 0.003, 0.0046, 1.0], [h - 0.003, 0.0046, 1.0], [h, 0.0034, 0.95], [h + 0.0004, -0.001, 0.6]], tint, T.P_LEATHER, true, true)
	var n := 9
	for i in n:
		for r: float in [-1.0, 1.0]:
			T.stud(b, on, Vector2(TAU * 0.05 * (i + 0.25 * r + 0.25) / n, h * 0.42 * r), 0.0056, 0.0058, Cloth.col(w["studs"]), false, 0.0044)


# ================================================================ the skin it leaves bare

static func _skin(sk: Skeleton3D, prefix: String, skin_hex: String, c, o: Dictionary) -> void:
	var key := "%s %s %s" % [c.kind, str(o["neck"]), str(o["hole"])]
	if not _bare.has(key):
		_bare[key] = _skin_meshes(c, o["hole"], o["neck"])
	var got: Array = _bare[key]
	match c.kind:
		"man":
			c._put_skin(sk, prefix + "Skin", got[0], "man_bones", skin_hex)
		"woman":
			c._put_skin(sk, prefix + "Bare", got[1], "woman_bones_neck", skin_hex)
			c._put_skin(sk, prefix + "Skin", got[0], "woman_bones", skin_hex)
		"angel_starter":
			K.put(sk, prefix + "Skin", got[0], AB.material("basics", skin_hex))
		"demon_starter":
			K.put(sk, prefix + "Skin", got[0], DB.material({}, skin_hex, 0))


# [the skin, the woman's neck (drawn without shadows, as her head's is)]
static func _skin_meshes(c, hole: Array, neck: Array) -> Array:
	var b := K.Bag.new()
	var m: ArrayMesh
	var from := 1.5
	var x0: float = c.fig.ARM_X0
	b.use(c.rule())
	b.paint(Color.WHITE, 0.0)
	match c.kind:
		"woman":
			F.torso(b, 38, 1.0, 0.0, from, F.TOP_Y, false)
			for side: float in [-1.0, 1.0]:
				b.group()
				F.arm_tube(b, side, x0, 0.985, 0.0, 20, false)
				b.group()
				F.hand(b, side)
			m = F.true_normals(b, b.commit(), true)
		"angel_starter":
			b.group()
			b.paint(Color.WHITE, AB.P_SKIN)
			var bare := func(_p: Vector3, _y := 0.0, _a := 0.0) -> Vector2: return Vector2(0.0, 1.0)
			AB.torso_garment(b, from, AB.TOP_Y, 40, bare)
			for side: float in [-1.0, 1.0]:
				b.group()
				AB.arm_garment(b, side, x0, 0.985, 18, bare)
				b.group()
				AB.hand(b, side)
			m = AB.true_normals(b, b.commit())
		"demon_starter":
			b.group()
			b.paint(Color(1, 1, 1, 0.6), DB.P_SKIN)
			b.set_meta("bones", true)
			M.torso(b, 40, 0.0, 0.0, from, M.TOP_Y, false)
			for side: float in [-1.0, 1.0]:
				b.group()
				b.paint(Color(1, 1, 1, 0.6), DB.P_SKIN)
				M.arm_tube(b, side, x0, 0.985, 0.0, 22, false)
				DB.hand(b, side)
			m = DB.bulked(b)
		_:
			M.torso(b, 40, 0.0, 0.0, from, M.TOP_Y, false)
			for side: float in [-1.0, 1.0]:
				b.group()
				M.arm_tube(b, side, x0, 0.985, 0.0, 22, false)
				b.group()
				M.hand(b, side)
			m = M.true_normals(b, b.commit())
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if c.kind == "woman":
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for e: Array in b.get_meta("f_true"):
			if e[0] != "r":
				continue
			for i in e[2].size():
				if float(e[2][i]) >= F.ARM_JOIN - 1e-5:
					break
				for j: int in e[3]:
					var k: int = e[1] + i * e[3] + j
					var phi: float = e[5][j] if e.size() > 5 else TAU * j / e[3]      # (more columns where the collarbone runs out)
					v[k] = _root(c, e[4], e[2][i], phi)
					nrm[k] = _root_n(e[4], e[2][i], phi)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
	# (left out: what lies well inside the cloth's edges; more of it is kept under an armhole, where one sees in)
	var seen := PackedByteArray()
	seen.resize(v.size())
	for i in v.size():
		var p := v[i]
		seen[i] = 1
		if absf(p.x) < 0.27 and p.y < 1.93:
			if p.y < _neck_y(neck, absf(p.x) - 0.02, p.z > Cut.AXIS_Z) - 0.025 and _out(hole, p) < -0.018 and _out(hole, p + Vector3(0.0, 0.05, 0.0)) < 0.0:
				seen[i] = 0
	var two := [PackedInt32Array(), PackedInt32Array()]
	for t in range(0, idx.size(), 3):
		if seen[idx[t]] + seen[idx[t + 1]] + seen[idx[t + 2]] == 0:
			continue
		var k := 0
		if c.kind == "woman":
			var mid := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
			if absf(mid.x) < 0.2 and (mid.y > 1.897 or (mid.z > 0.0 and mid.y > _neck_y(neck, absf(mid.x), true) - 0.03 and _out(hole, mid) < 0.0)):
				k = 1
		two[k].append_array([idx[t], idx[t + 1], idx[t + 2]])
	var out := []
	for k in 2:
		if two[k].is_empty():
			out.append(null)
			continue
		arr[Mesh.ARRAY_INDEX] = two[k]
		out.append(P.compact(Cut.packed(arr)))
	return out
