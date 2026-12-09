# The Cultist: a demon STARTER set (Dec 8 night; on demon_body.gd, so every piece goes with any other starter set's).
# A small, solemn (and slightly silly) acolyte: a deep hood that is the head piece (the face in its shadow, the eyes
# glowing out of it, the team's horns poking through it, a gold-trimmed rim and a cowl over the shoulders); a dark plum
# robe painted over the torso and arms with gold cuffs and a gold sigil, wide bell sleeves, a string of bone beads with a
# fang at its middle; the robe's skirt to the knee under a wine-red sash, a candle-lantern hanging at the left hip, dark
# wraps up the shins, bare clawed feet; ashen violet skin; dusky purple wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "DemonCultist"
const LABEL := "Cultist"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const OUTFIT := 2
const PALETTE := {
	"skin": "#8a4a7a",
	"eye": "#ff8a1c", "eye_hot": "#fff0a0", "brow": "#2a0c20",
	"robe": "#3a2244", "robe_dark": "#120a16", "trim": "#c69a40",
	"hair": "#1c1020", "hair_dark": "#0a0508", "hair_light": "#5a3a5a",
}
const ROBE := Color("#3a2244")
const TRIM := Color("#c69a40")
const SASH := Color("#7a1a2a")
const WRAP := Color("#3c2c38")
const BRASS := Color("#d6a64a")

static var _cache := {}


static func mat(skin_hex: String, opts := {}) -> ShaderMaterial:
	var o := opts.duplicate()
	o["hooded"] = 1.0
	return DB.material(PALETTE, skin_hex, OUTFIT, o)


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	match slot:
		"head":
			K.put(sk, "DCultist_Head", _head_mesh(), mat(skin_hex))
			K.put(sk, "DCultist_Hood", _hood_mesh(), mat(skin_hex, {"two_sided": true}))
			K.put(sk, "DCultist_Neck", DB.neck_mesh(), mat(skin_hex, {"no_shadows": true}))
		"upper":
			K.put(sk, "DCultist_Body", DB.upper_body_mesh(), mat(skin_hex))
			K.put(sk, "DCultist_Beads", _beads_mesh(), mat(skin_hex))
			K.put(sk, "DCultist_Sleeves", _sleeves_mesh(), mat(skin_hex, {"two_sided": true}))
		"lower":
			K.put(sk, "DCultist_Legs", _legs_mesh(), mat(skin_hex))
			K.put(sk, "DCultist_Skirt", _skirt_mesh(), mat(skin_hex, {"two_sided": true}))


static func hull() -> PackedVector3Array:
	if not _cache.has("hull"):
		_cache["hull"] = DB.hull_of([_hood_mesh()], 2.02, 0.16)
	return _cache["hull"]


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#3a1a44"), Color("#120616"), Color("#24102a"), Color("#c03aff"))


# ---------------- the head: the face (no ears: they're tucked in the hood) and the hood ----------------

static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	DB.head(b, false)
	_cache["head"] = b.commit()
	return _cache["head"]


# The opening for the face: its half-width (radians round from the front) at a height qy from HEAD_C.
const OPEN_TOP := 0.074
const OPEN_BOT := -0.142
static func _open(qy: float) -> float:
	var c := (OPEN_TOP + OPEN_BOT) * 0.5
	var h := (OPEN_TOP - OPEN_BOT) * 0.5
	var t := (qy - c) / h
	if absf(t) >= 1.0:
		return 0.0
	return 0.98 * pow(1.0 - t * t, 0.42) * (1.0 - 0.12 * smoothstep(0.0, -1.0, t))


# The hood's surface over the head at elevation e and angle ph (from the front toward his left): roomy, rising to a soft
# point behind the crown.
static func _hood_head(e: float, ph: float) -> Vector3:
	var d := Vector3(cos(e) * sin(ph), sin(e), cos(e) * cos(ph))
	var back := smoothstep(0.2, -0.8, cos(ph))
	var off := 0.026 + 0.012 * back + 0.008 * smoothstep(0.3, -0.3, e)
	off += 0.014 * back * g2(e - 0.45, 0.0, 0.5, 1.0) * smoothstep(-0.4, -1.0, cos(ph))
	# (more room at the sides, where the ears are tucked)
	off += 0.012 * pow(absf(sin(ph)), 2.0) * g2(e + 0.05, 0.0, 0.4, 1.0)
	return DB.HEAD_C + DB.head_r(d) + d * off


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# The cowl's ring at its foot (on the shoulders, clear of the torso): lower in front and behind than at the sides.
static func _cowl_foot(ph: float) -> Vector3:
	var a := PI * 0.5 - ph
	var y := 1.835 + 0.07 * pow(absf(sin(ph)), 2.0)
	return DB.tp(y, a, DB.COWL_CLEAR + 0.008)


static func _hood_weights(p: Vector3) -> Dictionary:
	var w := smoothstep(2.0, 1.87, p.y)
	if w <= 0.0:
		return {"head": 1.0}
	return {"head": 1.0 - w, "chest": w}


static func _hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var b := K.Bag.new()
	b.use(_hood_weights)
	var nh := 22        # rows over the head
	var nc := 10        # rows down the cowl
	var cols := 44
	var e_lo := -0.42
	var rows := []
	var row_y := []
	for i in nh + nc + 1:
		var row := []
		# the face opening: by the row's height at its front
		var qy: float
		var head_row := i <= nh
		var e := 0.0
		var t := 0.0
		if head_row:
			e = lerpf(PI * 0.5 - 0.02, e_lo, float(i) / nh)
			qy = (_hood_head(e, 0.0) - DB.HEAD_C).y
		else:
			t = float(i - nh) / nc
			qy = lerpf((_hood_head(e_lo, 0.0) - DB.HEAD_C).y, (_cowl_foot(0.0) - DB.HEAD_C).y, t)
		var po := _open(qy)
		for j in cols + 1:
			var ph := lerpf(po, TAU - po, float(j) / cols)
			var p: Vector3
			if head_row:
				p = _hood_head(e, ph)
			else:
				var a0 := _hood_head(e_lo, ph)
				var a1 := _cowl_foot(ph)
				p = a0.lerp(a1, t)
				# (draping out a little between, and never inside the neck)
				var axis := Vector3(0, p.y, M.neck_zc(clampf(p.y, 1.84, 2.06)))
				var rad := Vector3(p.x, 0, p.z - axis.z)
				p += rad.normalized() * 0.018 * sin(PI * t)
				var need := K.curve(M.NECK, minf(p.y, 2.04)) * DB.NECK_K + DB.COWL_CLEAR
				if rad.length() < need:
					p = Vector3(0, p.y, axis.z) + rad.normalized() * need
			row.append(p)
		rows.append(row)
		row_y.append(qy)
	b.group()
	b.paint(Color(ROBE.r, ROBE.g, ROBE.b, 1.0), DB.P_CLOTH)
	var c := DB.HEAD_C
	DB.grid_fixed(b, rows, func(p: Vector3) -> Vector3:
		var q := p - Vector3(0, minf(p.y, c.y), c.z)
		return q if q.length() > 0.01 else Vector3.UP, false)
	# the rim round the opening: a rolled gold-embroidered edge
	var rim := []
	for i in range(rows.size() - 1, -1, -1):
		if _open(row_y[i]) > 0.005:
			rim.append(rows[i][cols])
	for i in rows.size():
		if _open(row_y[i]) > 0.005:
			rim.append(rows[i][0])
	if rim.size() > 4:
		var path := K.spline(rim, rim.size() * 2)
		b.group()
		b.paint(Color(TRIM.r, TRIM.g, TRIM.b, 0.5), DB.P_CLOTH)
		b.round_tube(path, Vector3.FORWARD, 8, func(_t: float) -> float: return 0.0065, true)
	# the cowl's hem: a trim
	var hem := []
	for j in cols + 1:
		hem.append(rows[rows.size() - 1][j])
	b.group()
	b.paint(Color(TRIM.r, TRIM.g, TRIM.b, 0.5), DB.P_CLOTH)
	b.round_tube(hem, Vector3.UP, 6, func(_t: float) -> float: return 0.005, true)
	_cache["hood"] = b.commit()
	return _cache["hood"]


# ---------------- the upper: bell sleeves, bone beads (the robe itself is the shader's paint) ----------------

static func _sleeves_mesh() -> ArrayMesh:
	if _cache.has("sleeves"):
		return _cache["sleeves"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(ROBE.r, ROBE.g, ROBE.b, 1.0), DB.P_CLOTH)
		DB.arm_shell(b, side, 0.6, 0.975, func(x: float) -> float: return 0.006 + 0.05 * pow(smoothstep(0.62, 0.975, x), 1.6), 12, 24)
		var rim := []
		for j in 33:
			rim.append(DB.ap(side, 0.975, TAU * j / 32.0, 0.056))
		b.group()
		b.paint(Color(TRIM.r, TRIM.g, TRIM.b, 0.5), DB.P_CLOTH)
		b.round_tube(rim, Vector3.RIGHT, 7, func(_t: float) -> float: return 0.0058, false)
	_cache["sleeves"] = b.commit()
	return _cache["sleeves"]


static func _beads_mesh() -> ArrayMesh:
	if _cache.has("beads"):
		return _cache["beads"]
	var b := K.Bag.new()
	b.use(M.rule())
	# a U of beads from the neck's sides down to the breastbone: round ones and little bones in turn, a fang in the middle
	var knots := []
	for k in 9:
		var t := float(k) / 8.0
		var a := lerpf(0.95, PI - 0.95, t)
		var y := 1.86 - 0.2 * sin(PI * t)
		knots.append(DB.tp(y, a, 0.016))
	var path := K.spline(knots, 60)
	var cnt := path.size()
	# the string
	b.group()
	b.paint(Color(0.25, 0.18, 0.12, 1.0), DB.P_ROPE)
	b.round_tube(path, Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0018, true)
	var nbead := 17
	for k in nbead:
		var t := (float(k) + 0.5) / nbead
		var i := int(t * (cnt - 1))
		var c: Vector3 = path[i]
		var tng: Vector3 = ((path[mini(i + 1, cnt - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		b.group()
		b.paint(Color(1, 1, 1, 1), DB.P_BONE)
		if k == nbead / 2:
			# the fang: hanging from the middle bead
			DB.blob_fixed(b, c, 5, 10, func(d: Vector3) -> Vector3: return d * 0.0095)
			var n := (c - Vector3(0, c.y, DB.zc(c.y))).normalized()
			var fp := K.spline([c + Vector3(0, -0.006, 0), c + Vector3(0, -0.028, 0) + n * 0.004, c + Vector3(0.006, -0.05, 0) + n * 0.002], 8)
			b.group()
			b.paint(Color(1, 1, 1, 1), DB.P_BONE)
			b.round_tube(fp, n, 8, func(u: float) -> float: return 0.0085 * (1.0 - 0.92 * u), true)
		elif k % 2 == 0:
			DB.blob_fixed(b, c, 5, 8, func(d: Vector3) -> Vector3: return d * 0.0078)
		else:
			# a little bone: long along the string, knobbed ends
			var bp := [c - tng * 0.011, c, c + tng * 0.011]
			b.round_tube(K.spline(bp, 6), Vector3.UP, 7, func(u: float) -> float: return 0.0042 + 0.0022 * pow(absf(u - 0.5) * 2.0, 3.0), true)
	_cache["beads"] = b.commit()
	return _cache["beads"]


# ---------------- the lower: the robe's skirt, a sash, the lantern, wrapped shins, bare feet ----------------

const SKIRT_TOP := 1.275
const SASH_Y := 1.243


static func _skirt_pt(y: float, a: float, extra := 0.0) -> Vector3:
	var yc := maxf(y, 1.02)
	var p := DB.tp(yc, a, DB.WAIST_D + 0.004 + extra + 0.025 * smoothstep(1.22, 1.02, y))
	var c := Vector3(0, yc, DB.zc(yc))
	var radial := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
	p += radial * (0.13 * smoothstep(1.02, 0.62, y) + extra)
	p.y = y
	for ls: float in [-1.0, 1.0]:
		if y < 1.1:
			var lc := DB.leg_c(ls, y)
			var lr := M.leg_r(clampf(y, M.LEG_BOT, M.LEG_TOP)) * 0.95 + 0.04
			var dv := Vector2(p.x - lc.x, p.z - lc.z)
			if dv.length() < lr:
				var k := lr / maxf(dv.length(), 1e-4)
				p.x = lc.x + dv.x * k
				p.z = lc.z + dv.y * k
	return p


static func _hem(a: float) -> float:
	return 0.62 + 0.02 * sin(a * 3.0 + 0.4) - 0.015 * smoothstep(0.0, -1.0, sin(a))


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(func(p: Vector3) -> Dictionary: return DB.skirt_weights(p, 0.85, 0.07))
	var n := 48
	var nr := 16
	var rows := []
	for i in nr + 1:
		var v := float(i) / nr
		var ring := []
		for s in n:
			var a := TAU * s / n - PI * 0.5
			var y := lerpf(SKIRT_TOP, _hem(a), v)
			# soft folds down the skirt, deepening toward the hem
			var fold := 0.012 * sin(a * 9.0) * smoothstep(1.1, 0.7, y)
			ring.append(_skirt_pt(y, a, fold))
		rows.append(ring)
	b.group()
	b.paint(Color(ROBE.r, ROBE.g, ROBE.b, 1.0), DB.P_CLOTH)
	b.tube(rows, false)
	# a gold hem
	var hem := []
	for s in n + 1:
		var a := TAU * s / n - PI * 0.5
		hem.append(_skirt_pt(_hem(a) + 0.004, a, 0.012 * sin(a * 9.0) * smoothstep(1.1, 0.7, _hem(a)) + 0.002))
	b.group()
	b.paint(Color(TRIM.r, TRIM.g, TRIM.b, 0.5), DB.P_CLOTH)
	b.round_tube(hem, Vector3.UP, 6, func(_t: float) -> float: return 0.0055, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	DB.legs(b, ROBE * 0.6, DB.P_CLOTH, 1.0)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(WRAP, DB.P_BANDAGE)
		var wr := []
		for i in 13:
			var y := lerpf(0.6, 0.085, float(i) / 12.0)
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, y, TAU * j / 20.0, 0.0045 + 0.0015 * sin(y * 120.0)))
			wr.append(ring)
		var wb: int = b.v.size()
		b.tube(wr, false)
		for i in 13:
			for j in 20:
				b.uv2[wb + i * 20 + j] = Vector2(lerpf(0.6, 0.085, float(i) / 12.0) * 0.8, float(j) / 20.0)
	var nb: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		DB.foot(b, side)
	DB.tail(b)
	# the sash, knotted at the right hip, two ends hanging
	b.use(M.rule())
	b.group()
	b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
	DB.torso_band(b, func(a: float) -> float: return SASH_Y - 0.03 + 0.006 * sin(a * 2.0), func(a: float) -> float: return SASH_Y + 0.03 + 0.006 * sin(a * 2.0),
			DB.WAIST_D + 0.022, 4, 48, 0.004)
	var kc := DB.tp(SASH_Y, PI - 0.5, DB.WAIST_D + 0.034)
	b.group()
	b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
	DB.blob_fixed(b, kc, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.022, 0.019, 0.016))
	b.use(func(p: Vector3) -> Dictionary: return DB.skirt_weights(p, 0.5, 0.07))
	for e in [[PI - 0.42, 0.95], [PI - 0.6, 1.0]]:
		var a0: float = e[0]
		var y_end: float = e[1]
		var pts := [kc, _skirt_pt(1.17, a0, 0.012), _skirt_pt(1.08, a0 + 0.03, 0.016), _skirt_pt(y_end, a0 + 0.05, 0.02)]
		var path := K.spline(pts, 12)
		var rr := []
		for i in path.size():
			var p: Vector3 = path[i]
			var c := Vector3(0, p.y, DB.zc(clampf(p.y, 0.95, 1.9)))
			var rad := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
			var acr := rad.cross(Vector3.UP).normalized()
			var w := lerpf(0.034, 0.042, float(i) / path.size())
			rr.append([p - acr * w * 0.5, p + acr * w * 0.5])
		b.group()
		b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
		DB.slab(b, rr, 0.004)
	# the lantern on its chain at the left hip
	b.use(["hips"])
	_lantern(b, _skirt_pt(1.07, 0.32, 0.05))
	var m := DB.bulked(b, 0, nb)
	_cache["legs"] = m
	return m


# A little candle-lantern hanging from `top`: a ring and two chain links, a pointed brass cap, four posts, glowing panes,
# a base, the candle's flame flickering up out of the panes under the cap.
static func _lantern(b, at: Vector3) -> void:
	var top := at + Vector3(0, 0.12, 0)
	var c := at
	# chain from the sash
	var sash := DB.tp(SASH_Y - 0.02, 0.36, DB.WAIST_D + 0.03)
	for k in 3:
		var p := sash.lerp(top, (float(k) + 0.5) / 3.0)
		DB.torus(b, p, Vector3(1, 0, 0) if k % 2 == 0 else Vector3(0, 0, 1), 0.007, 0.0018, BRASS, DB.P_METAL, 10)
	var H := 0.085
	var R := 0.026
	# cap
	b.group()
	b.paint(Color(BRASS.r, BRASS.g, BRASS.b, 1), DB.P_METAL)
	var cap := K.spline([c + Vector3(0, H * 0.5 + 0.03, 0), c + Vector3(0, H * 0.5 + 0.015, 0), c + Vector3(0, H * 0.5, 0)], 4)
	b.round_tube(cap, Vector3.RIGHT, 12, func(u: float) -> float: return lerpf(0.004, R * 1.25, u), true)
	DB.torus(b, c + Vector3(0, H * 0.5 + 0.036, 0), Vector3(1, 0, 0), 0.008, 0.002, BRASS, DB.P_METAL, 10)
	# base
	b.group()
	b.paint(Color(BRASS.r, BRASS.g, BRASS.b, 1), DB.P_METAL)
	b.round_tube([c + Vector3(0, -H * 0.5 - 0.008, 0), c + Vector3(0, -H * 0.5 + 0.004, 0)], Vector3.RIGHT, 12, func(_u: float) -> float: return R * 1.15, true)
	# posts
	for k in 4:
		var a := TAU * (float(k) + 0.5) / 4.0
		var o := Vector3(cos(a), 0, sin(a)) * R * 1.05
		b.group()
		b.paint(Color(BRASS.r, BRASS.g, BRASS.b, 1), DB.P_METAL)
		b.round_tube([c + o + Vector3(0, -H * 0.5, 0), c + o + Vector3(0, H * 0.5, 0)], Vector3.RIGHT, 5, func(_u: float) -> float: return 0.0028, false)
	# panes (glowing), lower than the cap: the flame shows above them
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_GLASS)
	b.round_tube([c + Vector3(0, -H * 0.5 + 0.004, 0), c + Vector3(0, H * 0.5 - 0.024, 0)], Vector3.RIGHT, 8, func(_u: float) -> float: return R * 0.92, true)
	# the flame
	var fb := c + Vector3(0, H * 0.5 - 0.026, 0)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_FLAME)
	var base: int = b.v.size()
	DB.blob_fixed(b, fb, 8, 10, func(d: Vector3) -> Vector3:
		var t := (d.y + 1.0) * 0.5
		var r := 0.009 * pow(sin(PI * clampf(t * 0.9 + 0.1, 0.0, 1.0)), 0.8) * (1.0 - 0.6 * t)
		return Vector3(d.x, 0, d.z).normalized() * r * minf(Vector2(d.x, d.z).length() * 1.5, 1.0) + Vector3(0, t * 0.032, 0))
	for k in range(base, b.v.size()):
		b.uv[k] = Vector2(0, clampf((b.v[k].y - fb.y) / 0.032, 0.0, 1.0))
