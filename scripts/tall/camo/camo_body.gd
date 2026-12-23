# The camouflage demons (Dec 22, Ted: "some solid color demon options for people who want to camouflage, rather than
# hide as a prop"). One builder for all of them: a demon the colour and texture of one common surface from head to toe
# (LOOKS), on the shared bodies only (tall_figure_m.gd / tall_figure.gd, so head, upper and lower mix with every other
# set of that figure). Each skin is a thin script that names its look and its figure and calls add / crown / wings here.
#
# FAIR TO ANGELS: it is only paint. Nothing samples what is behind, nothing is see-through, the shader is the same on
# every graphics setting, and the eyes always glow a little: the same ember eyes on every one of them, so an angel
# learns to look for two amber glints. LEVELS says how far from the wall's own colour a look stands.
#
# Model space at rest (tall_kit.gd: KayKit units, +Z the front, +X the left), skinned by the Bag. The colours are
# constants in the shader (linear), never Color uniforms: the piece cache's scene saver wipes those.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")

# base / dark / light: close shades of one colour, as seen. kind: which pattern the shader draws.
# (from the main colours of the game's grounds and buildings, tools/camo_view.gd)
const LOOKS := {
	"stone": {"kind": 0, "base": "#928a7e", "dark": "#625b52", "light": "#ada598", "rough": 0.92},
	"wood": {"kind": 1, "base": "#785a42", "dark": "#4a3425", "light": "#967454", "rough": 0.85},
	"moss": {"kind": 2, "base": "#426e34", "dark": "#24411c", "light": "#668e46", "rough": 0.97},   # (lighter than the hedge: at 20 m the hedge's own colour was all but impossible to find)
	"brick": {"kind": 3, "base": "#9a4b38", "dark": "#652f25", "light": "#b98f7e", "rough": 0.92},
	"soot": {"kind": 4, "base": "#2e2828", "dark": "#171313", "light": "#48403f", "rough": 0.7},
	"sand": {"kind": 5, "base": "#cdae70", "dark": "#8f7443", "light": "#e2ca92", "rough": 0.95},
	"plaster": {"kind": 6, "base": "#d9d2c6", "dark": "#a39b8d", "light": "#ece6db", "rough": 0.9},
}
# How well it blends: tone (the body's brightness against the wall's own), eye (how much the eyes glow), tip (how far
# the horns' tips stand out).
const LEVELS := [{"tone": 0.97, "eye": 0.25, "tip": 0.12}, {"tone": 0.88, "eye": 0.55, "tip": 0.4}, {"tone": 0.7, "eye": 2.2, "tip": 0.8}]

const P_BODY := 0.0
const P_FACE := 1.0
const P_WRAP := 2.0
const P_CHUNK := 3.0
const P_CLAW := 4.0
const P_HORN := 5.0     # UV2.x along it

const MEN_C := Vector3(0.0, 2.093, 0.016)
const WING_ROOT := Vector3(0.12, 1.72, -0.15)

static var level := 1       # (LEVELS; tools/camo_view.gd draws each)
static var _cache := {}


# ---------------- the pieces ----------------

static func add(look: String, woman: bool, sk: Skeleton3D, slot: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	if woman:
		F.use_cup(F.CUP_C)
		F.use_open(-1.0)
	var tag := "Camo%s" % look.capitalize()
	var m := material(look, woman)
	match slot:
		"head":
			var skin := _face_mesh(look, woman)
			WF.put_skin(sk, tag + "Head_Skin", skin, m, 2.0)
			K.put(sk, tag + "Head_Neck", _neck_mesh(woman), material(look, woman, true))
			K.put(sk, tag + "Head_Crest", _crest_mesh(look, woman), m)
		"upper":
			K.put(sk, tag + "_Upper", _upper_mesh(look, woman), m)
		"lower":
			K.put(sk, tag + "_Lower", _lower_mesh(look, woman), m)
			DT.put(sk, tag + "_Tail", {
				"pts": [Vector3(0, 1.2, -0.105), Vector3(0, 1.18, -0.2), Vector3(-0.02, 1.1, -0.28), Vector3(-0.06, 0.96, -0.33),
						Vector3(-0.12, 0.8, -0.34), Vector3(-0.19, 0.68, -0.31), Vector3(-0.25, 0.64, -0.26)],
				"r": [[0.0, 0.034], [0.3, 0.023], [1.0, 0.01]], "sides": 9, "n": 40, "part": DT.P_PLAIN, "col": "#ffffff",
				"tip": ["spade", 1.5, "#ffffff", DT.P_PLAIN], "mat": m, "swish": 0.8, "stiff": 1.0}, tail)


static func hull(look: String, woman: bool) -> PackedVector3Array:
	var key := "hull_%s_%s" % [look, woman]
	if not _cache.has(key):
		var out := PackedVector3Array()
		var to_bone := K.space("head")
		for p: Vector3 in _face_mesh(look, woman).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97 and absf(p.x) < 0.12:
				out.append(to_bone * p)
		_cache[key] = out
	return _cache[key]


# The head with the shards or lumps it has for hair, for a crown that lies on it (Characters.crown_hull): hull() is the bare
# skull, the same for every look.
static func worn_hull(look: String, woman: bool) -> PackedVector3Array:
	var out := hull(look, woman).duplicate()
	var to_bone := K.space("head")
	for p: Vector3 in _crest_mesh(look, woman).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		out.append(to_bone * p)
	return out


# ---------------- small tools ----------------

static func _fig(woman: bool):
	return F if woman else M


static func _hc(woman: bool) -> Vector3:
	return WF.PIVOT + (WF.DC - WF.PIVOT) * WF.GROW if woman else MEN_C


static func _r(i: int, s := 0) -> float:
	var h := (i * 374761393 + s * 668265263 + 974711) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	return float((h ^ (h >> 16)) & 0xffffff) / 16777215.0


# A lump of the stuff it is made of (a slab, a bark plate, a brick, a cushion of moss), sunk into the surface at c:
# n the way out, up along it, half sizes (across, along, out). Rigid on what it grows from. sq: how square; jag: how rough.
static func _chunk(b, woman: bool, c: Vector3, n: Vector3, up: Vector3, size: Vector3, sq: float, jag: float, seed: int, soft := false) -> void:
	var w: Dictionary = _fig(woman).body_weights(c)
	_lump(b, c, n, up, size, sq, jag, seed, soft, func(_q: Vector3) -> Dictionary: return w)


static func _lump(b, c: Vector3, n: Vector3, up: Vector3, size: Vector3, sq: float, jag: float, seed: int, soft: bool, rule) -> void:
	n = n.normalized()
	var y := (up - n * up.dot(n)).normalized()
	var x := y.cross(n).normalized()
	b.use(rule)
	b.paint(Color(_r(seed, 5), 1, 1, 1), P_CHUNK)
	var lat := 7
	var lon := 10
	var pts := []
	for i in lat + 1:
		var row := []
		for j in lon:
			var th := PI * i / lat
			var ph := TAU * (j + 0.5) / lon
			var d := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th))
			var e := 2.0 / sq
			d = Vector3(signf(d.x) * pow(absf(d.x), e), signf(d.y) * pow(absf(d.y), e), signf(d.z) * pow(absf(d.z), e))
			var k := 1.0 + jag * (_r(seed * 131 + i * 17 + (j if i > 0 and i < lat else 0), 3) - 0.5)
			row.append(c + (x * d.x * size.x + y * d.y * size.y) * k + n * d.z * size.z * (1.0 + 0.5 * (k - 1.0)))
		pts.append(row)
	if soft:
		b.group()
		b.grid(pts, func(p: Vector3) -> Vector3: return p - c, true)
		return
	# (chipped: every facet flat)
	for i in lat:
		for j in lon:
			var q := [pts[i][j], pts[i][(j + 1) % lon], pts[i + 1][(j + 1) % lon], pts[i + 1][j]]
			b.group()
			var o: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25 - c
			var i0: int = b.add(q[0])
			var i1: int = b.add(q[1])
			var i2: int = b.add(q[2])
			var i3: int = b.add(q[3])
			if i > 0:
				b.tri(i0, i1, i2, o)
			if i < lat - 1:
				b.tri(i0, i2, i3, o)


# How each look's lumps are cut: [square, jag, soft, size (across, along, out)].
static func _cut(look: String) -> Array:
	match look:
		"stone":
			return [4.0, 0.34, false, Vector3(0.05, 0.05, 0.026)]
		"wood":
			return [5.0, 0.22, false, Vector3(0.028, 0.085, 0.015)]
		"moss":
			return [2.0, 0.24, true, Vector3(0.058, 0.055, 0.026)]
		"brick":
			return [9.0, 0.05, false, Vector3(0.056, 0.027, 0.02)]
		"soot":
			return [6.0, 0.2, false, Vector3(0.04, 0.048, 0.018)]
		"sand":
			return [6.0, 0.12, false, Vector3(0.056, 0.036, 0.02)]
	return [5.0, 0.26, false, Vector3(0.056, 0.05, 0.012)]


static func _bump(b, look: String, woman: bool, p: Vector3, n: Vector3, up: Vector3, k: float, seed: int) -> void:
	var c := _cut(look)
	var s: Vector3 = c[3]
	_chunk(b, woman, p, n, up, Vector3(s.x * k, s.y * k, s.z * lerpf(1.0, k, 0.5)), c[0], c[1], seed, c[2])


# ---------------- the head ----------------

static func _surface(d: Vector3, woman: bool) -> Vector3:
	if woman:
		return WF.PIVOT + (WF.DC + WF.surface(d, {}) - WF.PIVOT) * WF.GROW
	var p: Vector3 = MF.surface(d, {"jaw": 0.03})
	var nz := p.z + MEN_C.z - M.neck_zc(p.y + MEN_C.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	return MEN_C + p


static func _face_mesh(look: String, woman: bool) -> ArrayMesh:
	var key := "face_%s" % woman
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color.WHITE, P_FACE)
	var c := _hc(woman)
	var rows := []
	for i in 65:
		var t := float(i) / 64.0
		var th := PI * (t + 0.09 * sin(TAU * t))   # (rows closest through the face)
		var row := []
		for j in 72:
			var u := -1.0 + 2.0 * j / 72.0
			var ph := PI * signf(u) * pow(absf(u), 1.6)
			row.append(_surface(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)), woman))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)
	for s: float in [-1.0, 1.0]:
		_ear(b, c, s, 0.92 if woman else 1.0)
	_cache[key] = b.commit()
	return _cache[key]


# A long pointed ear, swept out and back.
static func _ear(b, c: Vector3, s: float, k: float) -> void:
	var root := c + Vector3(0.09 * s, -0.008, -0.012) * k
	var along := Vector3(0.84 * s, 0.4, -0.38).normalized()
	var fn := Vector3(0.3 * s, 0.05, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.y < 0.0:
		across = -across
	b.group()
	b.paint(Color.WHITE, P_BODY)
	var rows := []
	for i in 13:
		var t := i / 12.0
		var prof := pow(sin(PI * clampf(0.1 + 0.9 * t, 0.0, 1.0)), 0.7) * (1.0 - 0.38 * t)
		var row := []
		for j in 12:
			var a := TAU * j / 12.0
			var v := cos(a)
			var gutter := -0.011 * prof * (1.0 - v * v) * smoothstep(0.0, 0.3, t)
			row.append(root + (along * (t * 0.135 - 0.02) + across * (v * 0.043 * prof + 0.018 * t * t * t)
					+ fn * (0.0085 * prof * sin(a) + gutter)) * k)
		rows.append(row)
	b.tube(rows)


static func _neck_mesh(woman: bool) -> ArrayMesh:
	if woman:
		return WF.neck_mesh(F.NECK, P_BODY)
	if _cache.has("neck_m"):
		return _cache["neck_m"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color.WHITE, P_BODY)
	M.neck(b)
	_cache["neck_m"] = b.commit()
	return _cache["neck_m"]


# In place of hair: shards of the stuff itself, swept back over the skull from the brow to the nape.
static func _crest_mesh(look: String, woman: bool) -> ArrayMesh:
	var key := "crest_%s_%s" % [look, woman]
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var c := _hc(woman)
	var cut := _cut(look)
	var seed := 11
	for row in 9:
		var t := row / 8.0
		var el := lerpf(0.62, 2.75, t)    # over the head, from the hairline (0.62 up from the front) to the nape
		var n := 5 + int(round(4.0 * sin(PI * clampf(t * 0.9 + 0.1, 0.0, 1.0))))
		for i in n:
			var u := (float(i) + (0.5 if row % 2 == 0 else 0.0)) / (n - 0.5) * 2.0 - 1.0
			seed += 1
			var side := u * lerpf(0.75, 1.32, smoothstep(0.0, 0.35, t)) * lerpf(1.0, 0.8, smoothstep(0.75, 1.0, t))
			var d := Vector3(sin(side), cos(side) * sin(el), cos(side) * cos(el)).normalized()
			if absf(side) > 0.95 and el < 1.5:
				continue
			var at := _surface(d, woman)
			var back := (Vector3(0.12 * signf(side) * absf(u), 0.18 - 0.75 * t, -1.0))
			back = (back - d * back.dot(d)).normalized()
			var long := lerpf(0.075, 0.1, sin(PI * t)) * (1.25 if woman and t > 0.55 else 1.0) * (0.85 + 0.4 * _r(seed, 1))
			if look in ["brick", "sand", "plaster", "moss"]:
				# (lumps lapped like slates)
				var s: Vector3 = cut[3]
				_lump(b, at + d * 0.008 + back * 0.015, (d - back * 0.28).normalized(), back, Vector3(0.034, long * 0.52, minf(s.z, 0.02)),
						cut[0], cut[1], seed, cut[2], K.HEAD)
				continue
			b.group()
			b.paint(Color(_r(seed, 5), 1, 1, 1), P_CHUNK)
			var path := K.spline([at - d * 0.012 - back * 0.02, at + d * 0.018 + back * long * 0.45, at + d * 0.024 + back * long], 5)
			var r0 := 0.026 + 0.008 * _r(seed, 2)
			var turn := 0.3 * _r(seed, 7)
			var last := float(path.size() - 1)
			b.sweep(path, d, 5, func(k: int, j: int) -> Vector2:
				var a := TAU * j / 5.0 + turn
				return Vector2(cos(a) * r0 * 1.15, sin(a) * r0 * 0.62) * (1.0 - pow(k / last, 1.4) * 0.94))
	_cache[key] = b.commit()
	return _cache[key]


# ---------------- the body ----------------

static func _claws(b, tips: Array) -> void:
	for t in tips:
		var c: Vector3 = t[0]
		var d: Vector3 = t[1]
		b.group()
		b.paint(Color.WHITE, P_CLAW)
		b.round_tube(K.spline([c, c + d * 0.02, c + d * 0.036 + Vector3(0, -0.01, 0)], 4), Vector3.UP, 6,
				func(k: float) -> float: return 0.0085 * (1.0 - k * 0.92))


static func _upper_mesh(look: String, woman: bool) -> ArrayMesh:
	var key := "up_%s_%s" % [look, woman]
	if _cache.has(key):
		return _cache[key]
	var g = _fig(woman)
	var b := K.Bag.new()
	b.use(g.rule())
	g.add_figure(b, {"torso": P_BODY, "arm": P_BODY, "hand": P_BODY}, Color.WHITE, 1.0)
	# hers: a wrap of the same stuff round the chest, its edges broken
	if woman:
		_band(b, woman, 1.5, 1.755, 0.009)
	var seed := 100
	for s: float in [-1.0, 1.0]:
		# the shoulders: lumps lapped down over the cap
		for i in 7:
			var x := 0.215 + 0.034 * (i / 2) + 0.012 * _r(seed, 1)
			var phi: float = PI * 0.5 + ([-0.55, 0.55][i % 2] if i < 6 else 0.0) + 0.3 * (_r(seed, 2) - 0.5)
			var p: Vector3 = g.arm_point(s, maxf(x, 0.2), phi, 0.0)
			var q: Vector3 = g.arm_point(s, maxf(x, 0.2), phi, 0.02)
			_bump(b, look, woman, p, q - p, Vector3(s, -0.1, 0), 1.08 - 0.06 * (i / 2), seed)
			seed += 1
		# the forearm's outside
		for i in 5:
			var x := 0.69 + 0.055 * i
			var phi := PI * 0.5 + 0.55 * (1.0 if i % 2 == 0 else -1.0)
			var p: Vector3 = g.arm_point(s, x, phi, -0.002)
			var q: Vector3 = g.arm_point(s, x, phi, 0.02)
			_bump(b, look, woman, p, q - p, Vector3(s, 0, 0), 0.66 - 0.03 * i, seed)
			seed += 1
	# down the back, either side of the spine and between the wings
	for i in 8:
		var y := 1.3 + 0.058 * i
		var a := -PI * 0.5 + (0.13 if i % 2 == 0 else -0.13)
		var p: Vector3 = g.torso_out(y, a, 0.0)
		var q: Vector3 = g.torso_out(y, a, 0.02)
		_bump(b, look, woman, p, q - p, Vector3.UP, 0.72, seed)
		seed += 1
	_cache[key] = g.true_normals(b, b.commit())
	return _cache[key]


# A band of the same stuff round the trunk, its top and bottom edges broken.
static func _band(b, woman: bool, y0: float, y1: float, d: float) -> void:
	var g = _fig(woman)
	b.use(g.rule())
	b.group()
	b.paint(Color.WHITE, P_WRAP)
	var rings := []
	for i in 14:
		var t := i / 13.0
		var ring := []
		for j in 72:
			var a := TAU * j / 72.0
			var lo := y0 + 0.014 * sin(a * 9.0) * sin(a * 4.0 + 1.0) + 0.012 * (_r(j / 3, 21) - 0.5)
			var hi := y1 + 0.012 * sin(a * 11.0 + 2.0) * sin(a * 3.0) + 0.012 * (_r(j / 3, 22) - 0.5)
			ring.append(g.torso_out(lerpf(lo, hi, t), a, d if i > 0 and i < 13 else -0.003))
		rings.append(ring)
	b.tube(rings, false)


static func _lower_mesh(look: String, woman: bool) -> ArrayMesh:
	var key := "lo_%s_%s" % [look, woman]
	if _cache.has(key):
		return _cache[key]
	var g = _fig(woman)
	var b := K.Bag.new()
	b.use(g.rule())
	g.add_figure(b, {"leg": P_BODY, "foot": P_BODY}, Color.WHITE, 1.0)
	# the hips: a shell of the same stuff, broken off ragged at the waist and down the thighs
	b.group()
	b.paint(Color.WHITE, P_WRAP)
	g.torso(b, 48, 1.0, 0.012, g.CROTCH_Y, 1.36, true)
	for s: float in [-1.0, 1.0]:
		var rings := []
		for i in 12:
			var ring := []
			for j in 28:
				var a := TAU * j / 28.0
				var hem := 0.83 + 0.035 * sin(a * 3.0 + s) + 0.03 * (_r(j / 2, 31 + int(s)) - 0.5)
				ring.append(g.leg_point(s, lerpf(1.12, hem, i / 11.0), a, 0.013 if i < 11 else -0.003))
			rings.append(ring)
		b.group()
		b.paint(Color.WHITE, P_WRAP)
		b.tube(rings, false)
	var seed := 300
	# a broken belt of lumps round the waist
	for i in 15:
		var a := TAU * (i + 0.3 * _r(seed, 1)) / 15.0
		var y := 1.315 + 0.02 * (_r(seed, 2) - 0.5)
		var p: Vector3 = g.torso_out(y, a, 0.01)
		var q: Vector3 = g.torso_out(y, a, 0.03)
		_bump(b, look, woman, p, q - p, Vector3.UP, 0.62, seed)
		seed += 1
	for s: float in [-1.0, 1.0]:
		for i in 4:   # the outer thigh
			var y := 1.12 - 0.075 * i
			var a := (0.0 if s > 0.0 else PI) + 0.4 * (_r(seed, 1) - 0.5)
			var p: Vector3 = g.leg_point(s, y, a, 0.008)
			_bump(b, look, woman, p, g.leg_point(s, y, a, 0.03) - p, Vector3.UP, 0.85, seed)
			seed += 1
		for i in 5:   # the knee and the shin
			var y := 0.625 - 0.075 * i
			var a := PI * 0.5 + 0.35 * (1.0 if i % 2 == 0 else -1.0)
			var p: Vector3 = g.leg_point(s, y, a, -0.003)
			_bump(b, look, woman, p, g.leg_point(s, y, a, 0.02) - p, Vector3.UP, 0.7 - 0.03 * i, seed)
			seed += 1
	_cache[key] = b.commit()
	return _cache[key]


# ---------------- the horns and the wings ----------------

static func crown(look: String, hull_pts: PackedVector3Array, woman := false) -> Node3D:   # (woman: whose shader the horns share)
	var n := Node3D.new()
	n.name = "CamoHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horns()
	mi.material_override = material(look, woman)
	var own := hull(look, false)
	var ext := func(h: PackedVector3Array) -> Vector2:
		var o := Vector2(-INF, 0.0)
		for p in h:
			o = Vector2(maxf(o.x, p.y), maxf(o.y, absf(p.x)))
		return o
	var e0: Vector2 = ext.call(own)
	var e1: Vector2 = ext.call(hull_pts)
	if e1.y > 0.0:
		var k := clampf(e1.y / e0.y, 0.5, 2.5)
		mi.scale = Vector3.ONE * k
		mi.position.y = e1.x - e0.x * k
	n.add_child(mi)
	return n


static func _horns() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for s: float in [-1.0, 1.0]:
		var d := Vector3(0.5 * s, 0.8, 0.42).normalized()
		var root := _surface(d, false) - d * 0.015
		var pts := []
		for q: Vector3 in [Vector3.ZERO, Vector3(0.018, 0.04, 0.008), Vector3(0.042, 0.082, 0.002), Vector3(0.056, 0.124, -0.018), Vector3(0.05, 0.158, -0.03)]:
			pts.append(to_bone * (root + Vector3(q.x * s, q.y, q.z)))
		b.group()
		b.paint(Color.WHITE, P_HORN)
		b.round_tube(K.spline(pts, 18), Vector3.BACK, 10, func(t: float) -> float:
			return 0.0215 * (1.0 - pow(t, 1.3) * 0.93) * (1.0 + 0.07 * sin(t * 44.0) * (1.0 - t)))
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


static func wings(look: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * 0.78
		mi.set_surface_override_material(0, material(look, false, false, 1))
		mi.set_surface_override_material(1, material(look, false, false, 2))
		wing.add_child(mi)
	return n


# ---------------- the material ----------------

static func _lin(hex: String) -> String:
	var c := Color(hex).srgb_to_linear()
	return "vec3(%.5f, %.5f, %.5f)" % [c.r, c.g, c.b]


# (Few shaders on purpose: each one compiles the first time a body is seen. A whole demon is three: the body and its
# horns, the neck without shadows, the wings.)
# wing: 1 its skin, 2 its bones (wing_motion.gd leaves the resting position in their CUSTOM0 too, so the same stuff runs over them)
static func material(look: String, woman: bool, shadowless := false, wing := 0) -> ShaderMaterial:
	var L: Dictionary = LOOKS[look]
	var lv: Dictionary = LEVELS[level]
	var eye := WF.EYE if woman else MF.EYE
	var hc := _hc(woman)
	var k := WF.GROW if woman else 1.0
	var c := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n#define KIND %d\n#define WING %d\n" % [
			", shadows_disabled" if shadowless else "", ", cull_disabled" if wing > 0 else "", int(L["kind"]), mini(wing, 1)]
	c += "const vec3 BASE = %s;\nconst vec3 DARK = %s;\nconst vec3 PALE = %s;\n" % [_lin(L["base"]), _lin(L["dark"]), _lin(L["light"])]
	c += "const float ROUGH = %.3f;\nconst float TONE = %.4f;\nconst float EYE_GLOW = %.3f;\nconst float TIP = %.3f;\n" % [L["rough"],
			pow(float(lv["tone"]), 2.2), lv["eye"], lv["tip"]]
	c += "const vec3 HC = vec3(%.5f, %.5f, %.5f);\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\n" % [hc.x, hc.y, hc.z,
			eye.x * k, eye.y * k, (WF.EYE_W if woman else MF.EYE_W) * k]
	c += "const float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float NOSE_Y = %.5f;\n" % [
			(WF.MOUTH_Y if woman else MF.MOUTH_Y) * k, (WF.MOUTH_W if woman else MF.MOUTH_W) * k, (WF.NOSE_Y if woman else MF.NOSE_Y) * k]
	return K.material("camo_%s_%s_%s_%d_%d" % [look, woman, shadowless, mini(wing, 1), level], c + SHADER,
			{"wing_bone": float(wing == 2)} if wing > 0 else {})


const SHADER := """
varying vec3 rp;
varying float part;
varying float tint;
varying float along;
#if WING > 0
uniform float wing_bone = 0.0;   // 1 the wing's bones, 0 its skin
#endif

void vertex() {
	rp = CUSTOM0.xyz;
#if WING > 0
	part = 6.0;
	along = UV.x;
#else
	part = CUSTOM0.w;
	along = UV.y;
#endif
	tint = COLOR.r;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	return float(ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u))) & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// noise that settles to its middle once it is finer than the pixels
float nf(vec3 p, float s) { return mix(n3(p * s), 0.5, smoothstep(0.35, 1.1, length(fwidth(p)) * s)); }

// cracks: x how near a crack (0 on it), y the block's own number
vec2 cells(vec3 p) {
	vec3 ip = floor(p); vec3 fp = fract(p);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int k = -1; k <= 1; k++) for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec3 o = vec3(float(i), float(j), float(k));
		vec3 c = ip + o;
		vec3 r = o + vec3(h3(c), h3(c + 57.0), h3(c + 113.0)) * 0.85 - fp;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = h3(c + 211.0); } else if (d < d2) { d2 = d; }
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}

// where on the body, unrolled: x round the limb or the trunk, y along it (up the trunk and legs, out along the arms)
vec2 unroll(vec3 p) {
#if WING > 0
	return p.xy;
#endif
	float ax = abs(p.x);
	if (ax > 0.27 && p.y > 1.6 && p.y < 1.97) return vec2(atan(p.z, p.y - 1.82) * 0.075, ax);
	if (p.y < 0.96) return vec2(atan(ax - 0.145, p.z + 0.01) * 0.075, p.y);
	if (p.y > 1.96) return vec2(atan(p.x, p.z) * 0.1, p.y);
	return vec2(atan(p.x, p.z + 0.01) * 0.19, p.y);
}

vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V); vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N); vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	return normalize(abs(det) * N - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}

// t: -1 the dark shade .. 0 the colour .. 1 the light one; h the height (model units)
void stuff(vec3 p, float big, float calm, out float t, out float h) {
	float grime = nf(p + 3.0, 5.0) - 0.5;
	float fw = length(fwidth(p));
#if KIND == 0
	vec2 c = cells(p * vec3(6.0, 7.5, 6.0) * big + 0.5 * (n3(p * 9.0) - 0.5));
	float cr = mix(smoothstep(0.0, 0.11 + fw * 9.0, c.x), 1.0, calm * 0.85);
	float sp = nf(p, 95.0) - 0.5;
	t = (c.y - 0.5) * 0.9 * (1.0 - calm) + grime * 1.1 + sp * 0.7 - (1.0 - cr) * 0.6;
	h = cr * 0.0032 + sp * 0.0016 + c.y * 0.002;
#elif KIND == 1
	vec2 q = unroll(p);
	float warp = 0.02 * (n3(vec3(q * vec2(9.0, 3.5), 2.0)) - 0.5);
	float g1 = nf(vec3((q.x + warp) * 46.0, q.y * 2.6, 1.0), 1.0);
	float g2 = nf(vec3((q.x + warp) * 130.0, q.y * 7.0, 4.0), 1.0);
	float fis = smoothstep(0.34, 0.2, g1);
	t = ((g1 - 0.5) * 1.5 - fis * 0.7) * (1.0 - 0.75 * calm) + (g2 - 0.5) * 0.9 + grime * 0.6;
	h = (g1 * 0.006 - fis * 0.003) * (1.0 - 0.8 * calm) + g2 * 0.0018;
#elif KIND == 2
	float a = nf(p, 24.0); float b2 = nf(p + 9.0, 62.0); float c2 = nf(p + 5.0, 150.0);
	t = (a - 0.5) * 1.3 + (b2 - 0.5) * 1.2 + (c2 - 0.5) * 0.9 + grime * 0.8;
	h = (a * 0.009 + b2 * 0.005) * (1.0 - 0.6 * calm) + c2 * 0.0022;
#elif KIND == 3
	vec2 q = unroll(p);
	vec2 bs = vec2(0.118, 0.058);
	float row = floor(q.y / bs.y);
	vec2 f = vec2(q.x / bs.x + 0.5 * mod(row, 2.0), q.y / bs.y);
	vec2 cell = floor(f);
	vec2 e = (0.5 - abs(fract(f) - 0.5)) * bs;
	float m = smoothstep(0.0028, 0.0055 + fw * 0.8, min(e.x, e.y));
	m = mix(m, 1.0, calm * 0.8);
	float id = h3(vec3(cell, 5.0));
	float sp = nf(p, 80.0) - 0.5;
	t = mix(0.85 + sp * 0.5 + grime * 0.6, min((id - 0.6) * 0.9 + grime * 0.6 + sp * 0.6, 0.25), m);   // (the mortar pale)
	h = m * 0.0045 + sp * 0.002 + nf(p, 30.0) * 0.002;
#elif KIND == 4
	vec2 q = unroll(p);
	vec2 c = cells(vec3(q.x * 15.0, q.y * 11.0, 3.0) * big);
	float cr = mix(smoothstep(0.0, 0.12 + fw * 12.0, c.x), 1.0, calm * 0.8);
	float sp = nf(p, 70.0) - 0.5;
	t = (c.y - 0.4) * 0.8 * (1.0 - calm) + sp * 0.6 + grime * 0.7 - (1.0 - cr) * 0.9;
	h = cr * 0.0055 + sp * 0.0012;
#elif KIND == 5
	// (sandstone: courses of cut blocks, each its own shade, wind-worn layers in them, and pits)
	vec2 q = unroll(p);
	vec2 bs = vec2(0.17, 0.098);
	float row = floor(q.y / bs.y);
	vec2 f = vec2(q.x / bs.x + 0.5 * mod(row, 2.0) + 0.2 * h3(vec3(row, 2.0, 8.0)), q.y / bs.y);
	vec2 e = (0.5 - abs(fract(f) - 0.5)) * bs;
	float m = mix(smoothstep(0.001, 0.0045 + fw * 0.8, min(e.x, e.y)), 1.0, calm * 0.9);
	float id = h3(vec3(floor(f), 5.0));
	float w = p.y * 70.0 + 5.0 * n3(p * vec3(6.0, 3.0, 6.0));
	float r = mix(0.5 + 0.5 * sin(w), 0.5, smoothstep(0.8, 2.2, fwidth(w)));
	float sp = nf(p, 170.0) - 0.5;
	float pit = smoothstep(0.7, 0.8, nf(p * vec3(1.0, 1.7, 1.0) + 4.0, 42.0)) * (1.0 - 0.7 * calm);
	t = (id - 0.5) * 1.1 * (1.0 - calm) + (r - 0.5) * 0.25 + sp * 0.6 + grime * 0.9 - (1.0 - m) * 0.8 - pit * 0.6;
	h = m * 0.004 + r * 0.0006 + sp * 0.0009 - pit * 0.0025;
#else
	vec2 c = cells(p * 4.6 + 0.5 * (n3(p * 11.0) - 0.5));
	float cr = mix(smoothstep(0.0, 0.022 + fw * 5.0, c.x), 1.0, calm * 0.85);
	float fl = smoothstep(0.6, 0.66, n3(p * 7.5 + 20.0)) * (1.0 - calm);
	float sp = nf(p, 60.0) - 0.5;
	t = grime * 0.7 + sp * 0.45 - (1.0 - cr) * 0.9 - fl * 0.55 + 0.1;
	h = cr * 0.002 - fl * 0.0035 + sp * 0.0012;
#endif
}

void fragment() {
	float t; float h;
	// (calm: no crack or course runs across the eyes, the nose and the mouth)
	float calm = 0.0;
	if (abs(part - 1.0) < 0.5) calm = smoothstep(0.02, 0.06, rp.z - HC.z) * (1.0 - smoothstep(0.045, 0.085, abs(rp.y - HC.y - (EYE.y + MOUTH_Y) * 0.5)));
	stuff(rp, 1.0, calm, t, h);
	vec3 N = NORMAL;
	float rough = ROUGH;
	vec3 glow = vec3(0.0);
	if (abs(part - 2.0) < 0.5) t -= 0.22;
	if (abs(part - 3.0) < 0.5) t += (tint - 0.5) * 0.7;
	if (abs(part - 4.0) < 0.5) { t = -0.8; h = 0.0; rough = 0.55; }
	if (abs(part - 5.0) < 0.5) t = mix(t * 0.5 - 0.5, 1.4, TIP * smoothstep(0.35, 1.0, along));
#if WING > 0
	float skin_t = t * 0.7 - 0.35 * (1.0 - smoothstep(0.0, 0.5, tint)) - 0.3 * smoothstep(0.8, 1.0, along);   // (darker at the bones and the edge)
	t = mix(skin_t, t * 0.6 - 0.1, wing_bone);
	h *= mix(0.6, 0.4, wing_bone);
#endif
	vec3 col = t < 0.0 ? mix(BASE, DARK, min(-t, 1.15)) : mix(BASE, PALE, min(t, 1.6));
	if (abs(part - 1.0) < 0.5 && rp.z > HC.z + 0.03) {
		vec3 q = rp - HC;
		vec2 e = vec2(abs(q.x) - EYE.x, q.y - EYE.y);
		e = vec2(e.x * 0.956 + e.y * 0.292, -e.x * 0.292 + e.y * 0.956);   // (slanted up to the outside)
		float wx = e.x / (EYE_W * 1.02);
		float lid = EYE_W * (e.y > 0.0 ? 0.42 : 0.5) * (1.0 - wx * wx);
		float d = abs(e.y) - lid;
		float fw = max(fwidth(e.y), 1e-5);
		float socket = 1.0 - smoothstep(0.0, 0.014, d);
		col *= 1.0 - 0.5 * socket;
		float inn = (1.0 - smoothstep(-fw, fw, d)) * step(abs(wx), 1.0);
		float pup = 1.0 - smoothstep(0.0022, 0.0022 + fw * 1.5, abs(e.x) + e.y * e.y * 14.0);
		vec3 ember = vec3(1.0, 0.42, 0.07);
		col = mix(col, ember * 0.32 * (1.0 - 0.9 * pup), inn);
		glow = ember * EYE_GLOW * inn * (1.0 - 0.95 * pup) * (0.55 + 0.45 * smoothstep(1.0, 0.0, abs(wx)));
		h *= 1.0 - inn;
		// the brow's heavy ridge, and a crooked smirk
		float by = q.y - (EYE.y + EYE_W * 0.72 + 0.32 * (abs(q.x) - EYE.x));
		float br = (1.0 - smoothstep(0.003, 0.0075, abs(by))) * smoothstep(0.012, 0.018, abs(q.x)) * (1.0 - smoothstep(EYE.x + 0.026, EYE.x + 0.034, abs(q.x)));
		col = mix(col, DARK * 0.8, br * 0.75);
		float mx = q.x / (MOUTH_W * 1.25);
		float my = q.y - (MOUTH_Y + 0.0045 * mx * mx + 0.003 * mx);
		float mo = (1.0 - smoothstep(0.0009, 0.0024 + fw, abs(my))) * (1.0 - smoothstep(0.85, 1.0, abs(mx)));
		col = mix(col, DARK * 0.45, mo * 0.9);
	}
	NORMAL = bump(N, VERTEX, h);
	ALBEDO = col * TONE;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	EMISSION = glow;
}
"""
