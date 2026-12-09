# The Brawler: a demon STARTER set (Dec 8 night; on demon_body.gd, so every piece goes with any other starter set's).
# A cocky little pit fighter: a short flame-orange mohawk over shaved sides; a leather harness crossed over the bare
# chest with an iron ring at each crossing, a studded pad with three spikes on the left shoulder, spiked leather bracers,
# stripes of war paint round the upper arms and three claw marks on the chest; a studded leather kilt over dark leather
# breeches on a broad belt with an iron buckle; heavy boots with turned-down cuffs and iron toe caps; deep crimson skin;
# dark crimson wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "DemonBrawler"
const LABEL := "Brawler"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const OUTFIT := 1
const PALETTE := {
	"skin": "#a8282a",
	"hair": "#ff7a1c", "hair_dark": "#9a2a08", "hair_light": "#ffe08a",
	"eye": "#ffc21c", "brow": "#3a0a08", "paint": "#1c0a0a",
}
const LEATHER := Color("#5a321e")
const LEATHER_DARK := Color("#2e1a12")
const IRON := Color("#8e8c94")
const BRASS := Color("#d6a64a")

static var _cache := {}


static func mat(skin_hex: String, opts := {}) -> ShaderMaterial:
	var o := opts.duplicate()
	o["stubble"] = 1.0
	return DB.material(PALETTE, skin_hex, OUTFIT, o)


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	match slot:
		"head":
			K.put(sk, "DBrawler_Head", _head_mesh(), mat(skin_hex))
			K.put(sk, "DBrawler_Neck", DB.neck_mesh(), mat(skin_hex, {"no_shadows": true}))
		"upper":
			K.put(sk, "DBrawler_Body", DB.upper_body_mesh(), mat(skin_hex))
			K.put(sk, "DBrawler_Gear", _gear_mesh(), mat(skin_hex))
		"lower":
			K.put(sk, "DBrawler_Legs", _legs_mesh(), mat(skin_hex))


static func hull() -> PackedVector3Array:
	return DB.skull_hull()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#5a0e12"), Color("#1c0406"), Color("#320608"), Color("#ff3a1c"))


# ---------------- the head: a short mohawk ----------------

static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	DB.head(b, true)
	# the crest: a leaf-shaped section swept along the middle of the skull from the hairline over the top to the crown's
	# back, in seven spiky tufts leaning back (UV2.x up a strand, UV2.y along the crest)
	var n_path := 56
	var ring_n := 10
	var rows := []
	var u2 := []
	for i in n_path + 1:
		var t := float(i) / n_path
		var e := lerpf(0.62, 2.72, t)
		var d := Vector3(0.0, sin(e), cos(e))
		var base := DB.HEAD_C + DB.head_r(d) - d * 0.004
		var tang := Vector3(0.0, cos(e), -sin(e))
		var sp := pow(absf(sin(t * PI * 7.0)), 0.55)
		var hgt := (0.026 + 0.022 * sp) * smoothstep(0.0, 0.08, t) * lerpf(1.0, 0.55, smoothstep(0.6, 1.0, t)) + 0.004
		var w := 0.017 * (1.0 - 0.3 * t)
		var ring := []
		var ur := []
		for j in ring_n:
			var a := TAU * j / ring_n
			var v := 0.5 - 0.5 * cos(a)
			var px := sin(a) * w * (1.0 - 0.75 * v)
			# (leaning back toward the crown's back, more toward the tip)
			ring.append(base + Vector3(px, 0, 0) + d * hgt * v - tang * hgt * 0.45 * v * v)
			ur.append(Vector2(v, t * 3.0 + 0.1 * float(j)))
		rows.append(ring)
		u2.append(ur)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_HAIR)
	var b0: int = b.v.size()
	DB.grid_fixed(b, rows, func(p: Vector3) -> Vector3:
		var q := p - DB.HEAD_C
		return Vector3(q.x * 4.0, q.y, q.z).normalized(), true)
	for i in rows.size():
		for j in ring_n:
			b.uv2[b0 + i * ring_n + j] = u2[i][j]
	_cache["head"] = b.commit()
	return _cache["head"]


# ---------------- the upper: harness, shoulder pad, bracers ----------------

static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the harness: two straps crossed over the chest and the back, each over one shoulder
	var A := PI * 0.5
	for s: float in [1.0, -1.0]:
		var knots := []
		if s > 0.0:
			knots = [Vector2(1.262, -A - 0.5), Vector2(1.56, -A), Vector2(1.85, -0.62), Vector2(1.912, 0.0), Vector2(1.85, 0.62),
					Vector2(1.56, A), Vector2(1.262, A + 0.5)]
		else:
			knots = [Vector2(1.262, -A + 0.5), Vector2(1.56, -A), Vector2(1.85, -PI + 0.62), Vector2(1.912, -PI),
					Vector2(1.85, -PI - 0.62), Vector2(1.56, A - TAU), Vector2(1.262, A - 0.5 - TAU)]
		b.group()
		b.paint(Color(LEATHER.r, LEATHER.g, LEATHER.b, 0.5), DB.P_LEATHER)
		DB.strap(b, knots, 0.034, 0.0045, 0.003 + 0.0006 * (s + 1.0), 48)
	# iron rings where they cross, front and back
	for a: float in [A, -A]:
		var c := DB.tp(1.56, a, 0.011)
		DB.torus(b, c, DB.tn(1.56, a), 0.021, 0.0052, IRON)
	# the shoulder pad (his left): a domed leather cap over the shoulder, a rim, three spikes
	var rows := []
	for i in 9:
		var x := lerpf(0.2, 0.39, float(i) / 8.0)
		var row := []
		for j in 11:
			var ph := lerpf(-1.55, 1.55, float(j) / 10.0)
			var dome := 0.012 + 0.006 * sin(PI * float(i) / 8.0) * cos(ph * 0.6)
			row.append(DB.ap(1.0, x, ph, dome))
		rows.append(row)
	b.group()
	b.paint(Color(LEATHER_DARK.r, LEATHER_DARK.g, LEATHER_DARK.b, 0.5), DB.P_LEATHER)
	DB.slab(b, rows, 0.006)
	for k in 3:
		var x := 0.25 + 0.055 * k
		var c := DB.ap(1.0, x, 0.0, 0.019 + 0.004 * sin(PI * (x - 0.2) / 0.19))
		var n := (DB.ap(1.0, x, 0.0, 0.05) - DB.ap(1.0, x, 0.0, 0.0)).normalized()
		DB.spike(b, c, (n + Vector3(0.25, 0, 0)).normalized(), 0.011, 0.04 - 0.006 * absf(k - 1.0), IRON)
	for k in 4:
		var c := DB.ap(1.0, 0.215 + 0.055 * k, 1.25, 0.016)
		DB.stud(b, c, (DB.ap(1.0, 0.215 + 0.055 * k, 1.25, 0.04) - c).normalized(), 0.006, BRASS)
	# bracers: leather round each forearm, iron-rimmed, three rows of spikes along the outside
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(LEATHER.r, LEATHER.g, LEATHER.b, 0.5), DB.P_LEATHER)
		DB.arm_shell(b, side, 0.7, 0.945, func(x: float) -> float: return 0.009 + 0.003 * smoothstep(0.75, 0.94, x), 6, 22)
		for e: float in [0.703, 0.942]:
			var rim := []
			for j in 25:
				rim.append(DB.ap(side, e, TAU * j / 24.0, 0.011 + 0.003 * smoothstep(0.75, 0.94, e)))
			b.group()
			b.paint(Color(IRON.r, IRON.g, IRON.b, 1), DB.P_METAL)
			b.round_tube(rim, Vector3.RIGHT, 6, func(_t: float) -> float: return 0.0042, false)
		for x: float in [0.75, 0.82, 0.89]:
			for ph: float in [-0.75, 0.0, 0.75]:
				var dd := 0.011 + 0.003 * smoothstep(0.75, 0.94, x)
				var c := DB.ap(side, x, ph, dd)
				var n := (DB.ap(side, x, ph, dd + 0.03) - c).normalized()
				DB.spike(b, c, n, 0.0075, 0.03, IRON)
	_cache["gear"] = b.commit()
	return _cache["gear"]


# ---------------- the lower: breeches, a studded kilt, a belt, boots ----------------

const BELT_Y := 1.243
const KILT_TOP := 1.225
const HEM := 0.8


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	DB.legs(b, LEATHER_DARK, DB.P_LEATHER, 1.0, 0.11)
	# breeches down to the knee over the thighs (the figure's space, bulked)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var rings := []
		for i in 9:
			var y := lerpf(1.14, 0.66, float(i) / 8.0)
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, y, TAU * j / 20.0, 0.006 + 0.002 * sin(y * 40.0)))
			rings.append(ring)
		b.group()
		b.paint(Color(LEATHER_DARK.r, LEATHER_DARK.g, LEATHER_DARK.b, 1), DB.P_LEATHER)
		b.tube(rings, false)
	var nb: int = b.v.size()
	DB.tail(b)
	for side: float in [-1.0, 1.0]:
		_boot(b, side)
	# the belt: a broad band, stitched, a big iron buckle at the front
	b.use(M.rule())
	b.group()
	b.paint(Color(LEATHER.r, LEATHER.g, LEATHER.b, 0.5), DB.P_LEATHER)
	DB.torso_band(b, func(_a: float) -> float: return BELT_Y - 0.026, func(_a: float) -> float: return BELT_Y + 0.026, DB.WAIST_D + 0.004, 3, 48, 0.002)
	var bc := DB.tp(BELT_Y, PI * 0.5, DB.WAIST_D + 0.012)
	var bn := DB.tn(BELT_Y, PI * 0.5)
	var frame := []
	for k in 5:
		var q: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)][k]
		frame.append(bc + Vector3(q.x * 0.03, q.y * 0.026, 0))
	b.group()
	b.paint(Color(IRON.r, IRON.g, IRON.b, 1), DB.P_METAL)
	b.round_tube(_corners(frame), bn, 6, func(_t: float) -> float: return 0.0055, false)
	DB.spike(b, bc - Vector3(0.03, 0, 0) + bn * 0.002, Vector3(1, 0, 0.2).normalized(), 0.004, 0.045, IRON)
	# the kilt: ten leather panels hanging from under the belt, gapped behind for the tail, studded
	b.use(func(p: Vector3) -> Dictionary: return DB.skirt_weights(p, 0.8, 0.05))
	var n_p := 10
	for k in n_p:
		var ac := -PI * 0.5 + PI / n_p + TAU * k / n_p
		var wid := 0.5 if k != 0 and k != n_p - 1 else 0.38
		if k == 0:
			ac += 0.06
		if k == n_p - 1:
			ac -= 0.06
		var rows := []
		var nr := 10
		var nc := 5
		for i in nr + 1:
			var v := float(i) / nr
			var y := lerpf(KILT_TOP, HEM + 0.03 * absf(sin(ac)), v)
			var row := []
			for j in nc + 1:
				var a := ac + (float(j) / nc - 0.5) * wid
				row.append(_kilt_pt(y, a))
			rows.append(row)
		b.group()
		b.paint(Color(LEATHER.r * (0.9 + 0.12 * float(k % 2)), LEATHER.g * (0.9 + 0.12 * float(k % 2)), LEATHER.b, 0.5), DB.P_LEATHER)
		DB.slab(b, rows, 0.005)
		for i in [3, 6, 9]:
			var c: Vector3 = rows[i][nc / 2]
			var n := _kilt_pt(lerpf(KILT_TOP, HEM, float(i) / nr), ac, 0.03) - _kilt_pt(lerpf(KILT_TOP, HEM, float(i) / nr), ac)
			DB.stud(b, c + n.normalized() * 0.0025, n.normalized(), 0.0065, BRASS)
	var m := DB.bulked(b, 0, nb)
	_cache["legs"] = m
	return m


static func _corners(pts: Array) -> Array:
	var out := []
	for i in pts.size() - 1:
		for k in 4:
			out.append((pts[i] as Vector3).lerp(pts[i + 1], k / 4.0))
	out.append(pts[pts.size() - 1])
	return out


# A point of the kilt at height y, angle a (M's): out from the hips and flaring below them, clear of the thighs.
static func _kilt_pt(y: float, a: float, extra := 0.0) -> Vector3:
	var yc := maxf(y, 1.02)
	var p := DB.tp(yc, a, DB.WAIST_D + 0.008 + extra + 0.03 * smoothstep(1.2, 1.0, y))
	var c := Vector3(0, yc, DB.zc(yc))
	var radial := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
	p += radial * 0.12 * smoothstep(1.02, 0.78, y) * (1.0 - smoothstep(1.02, 0.78, y) * 0.3)
	p.y = y
	for ls: float in [-1.0, 1.0]:
		if y < 1.1:
			var lc := DB.leg_c(ls, y)
			var lr := M.leg_r(clampf(y, M.LEG_BOT, M.LEG_TOP)) * 0.95 + 0.035
			var dv := Vector2(p.x - lc.x, p.z - lc.z)
			if dv.length() < lr:
				var k := lr / maxf(dv.length(), 1e-4)
				p.x = lc.x + dv.x * k
				p.z = lc.z + dv.y * k
	return p


# A heavy boot: a leather shaft to mid-shin with a turned-down cuff, a chunky foot, an iron toe cap, a thick sole.
static func _boot(b, side: float) -> void:
	b.use(M.rule())
	var rings := []
	var ys := [0.43, 0.425, 0.4, 0.37, 0.3, 0.22, 0.16, 0.12, 0.09]
	var ds := [0.024, 0.028, 0.027, 0.02, 0.014, 0.014, 0.016, 0.018, 0.02]
	for i in ys.size():
		var ring := []
		for j in 20:
			ring.append(DB.lp(side, ys[i], TAU * j / 20.0, ds[i]))
		rings.append(ring)
	# (the cuff's lip turned in to the leg)
	var lip := []
	for j in 20:
		lip.append(DB.lp(side, 0.432, TAU * j / 20.0, 0.012))
	rings.insert(0, lip)
	b.group()
	b.paint(Color(LEATHER_DARK.r, LEATHER_DARK.g, LEATHER_DARK.b, 0.5), DB.P_LEATHER)
	b.tube(rings, false)
	var x := M.HIP_X * side * 0.97
	var path := K.spline([Vector3(x, 0.072, -0.11), Vector3(x, 0.08, -0.04), Vector3(x, 0.066, 0.06), Vector3(x, 0.052, 0.14),
			Vector3(x, 0.05, 0.185)], 16)
	var cnt := path.size()
	b.group()
	b.paint(Color(LEATHER_DARK.r, LEATHER_DARK.g, LEATHER_DARK.b, 1), DB.P_LEATHER)
	b.sweep(path, Vector3.UP, 16, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.045 + 0.006 * sin(PI * clampf(t * 1.2, 0.0, 1.0)) - 0.012 * smoothstep(0.82, 1.0, t)
		var h := lerpf(0.07, 0.04, smoothstep(0.2, 1.0, t)) * lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.14, t)))
		var a := TAU * j / 16.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.02))
		var re := (1.0 - 0.35 * smoothstep(0.88, 1.0, t)) * lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.14, t)))
		return Vector2(cos(a) * w * re, yy), true)
	# the sole
	DB.blob_fixed(b, Vector3(x, 0.012, 0.035), 4, 20, func(d: Vector3) -> Vector3: return d * Vector3(0.05, 0.012, 0.16))
	# the iron toe cap
	b.group()
	b.paint(Color(IRON.r, IRON.g, IRON.b, 1), DB.P_METAL)
	DB.blob_fixed(b, Vector3(x, 0.05, 0.16), 6, 12, func(d: Vector3) -> Vector3:
		return d * Vector3(0.042, 0.034, 0.04) * (1.0 if d.z > -0.2 else 0.6))
