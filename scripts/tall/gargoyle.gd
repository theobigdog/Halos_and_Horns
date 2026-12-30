# The Cathedral Gargoyle (demon; the Stained-glass Saint / Cathedral Gargoyle pair, Dec 7 night). An ORIGINAL design
# from Ted's to-do ("a stone demon that reads as a statue"; the SDXL pictures in tools/previews/concepts/saint/gargoyle_*
# were mood only): a weathered cathedral gargoyle come to life, cheeky and lovable, not scary.
#   - his body of its own (Characters.TALL_FIGURE has no entry: only his own pieces mix with him), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms, legs and their joins, so every joint bends as theirs do) and
#     carved out of grey limestone: chisel marks, pits, rain streaks, a few straight cracks, lichen blotches and soft
#     moss in the crevices and on what faces up (all in gargoyle_head.gd's SHADER, from the rest position); carved
#     reliefs (a medallion with a quatrefoil on his chest, scrolls on his shoulders and thighs, a blocky abdomen, rope
#     bands at the wrists and ankles, bosses on his knees);
#   - a mantle of carved acanthus leaves over his shoulders, a row of knobs down his spine, a carved girdle of leaf
#     tassets round his hips with a little grinning boss at the front;
#   - clawed stone hands (three thick fingers and a thumb) and feet (three splayed toes and a dewclaw);
#   - a long tail with an arrowhead tip that swishes lazily (in the shader's vertex(): looks only);
#   - his head (gargoyle_head.gd): a wide cheeky grin of stone teeth, pointed ears, a heavy carved brow, faint amber
#     eyes that blink; his crown: curled stone ram horns with a moss tuft and a tiny flower;
#   - stone bat wings: demon_wings.gd's skeleton of a wing, rebuilt thick in stone with ribbed bones, the membranes
#     carved with gothic tracery, lancet windows pierced right through (tagged for wing_motion.gd).
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (gargoyle_head.gd's) for all of him but his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const GH = preload("res://scripts/tall/gargoyle_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "Gargoyle"
const LABEL := "Cathedral Gargoyle"
const ROLE := "demon"
const CROWN := "horns_gargoyle"
const CROWN_LABEL := "Gargoyle horns"
const PALETTE := GH.PALETTE

const P_STONE := GH.P_STONE
const P_CLAW := GH.P_CLAW
const P_CARVE := GH.P_CARVE
const P_TAIL := GH.P_TAIL

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var m := GH.material()   # (Ted, Dec 11: "he'll always look the same": stone takes no Wardrobe skin, like Krampus)
	match slot:
		"head":
			var mat := m
			if role in MOUTH_ROLES:
				# standing about his jaw drops now and then (scripts/mouth_rig.gd sets `mouth_open` on his own copy)
				mat = GH.own(m)
				MouthRig.mouth_material(sk, mat)
			GH.add(sk, mat)
		"upper":
			K.put(sk, "Gargoyle_Body", _upper_mesh(), m)
			K.put(sk, "Gargoyle_Mantle", _mantle_mesh(), m)
		"lower":
			K.put(sk, "Gargoyle_Legs", _lower_mesh(), m)
			K.put(sk, "Gargoyle_Tabard", _tabard_mesh(), m)
			K.put(sk, "Gargoyle_Tail", _tail_mesh(), m)


static func hull() -> PackedVector3Array:
	return GH.hull()


# ---------------- small tools ----------------

# The bag's mesh with its first `count` points (all if -1) moved through GH.bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape, rest normals in CUSTOM1 (GH.finish).
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = GH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return GH.finish(out)

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A claw along the points: thick at the root, hooked, to a point (UV.y along it: the shader polishes the point).
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 8)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return r * (1.0 - pow(t, 1.3) * 0.96))


# A thick stone finger along the points (knuckled), its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3) -> void:
	var path := K.spline(pts, 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STONE)
	b.round_tube(path, Vector3.UP, 9, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.16 * g(t - 0.42, 0.07) + 0.12 * g(t - 0.76, 0.06)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.9, last + dir * claw_len * 0.5 + curl * claw_len * 0.12, last + dir * claw_len * 0.85 + curl * claw_len * 0.55], r * 0.82)


# A leaf of carved acanthus lying on a surface: along `path` (points on / just off the surface), its face up `nrm`,
# width w(t), lobed at the edge, a thick rounded section (UV.x across: the shader carves its vein).
static func _leaf(b, path: Array, nrm: Vector3, wid: float, thick: float, lobes: float, seed: float) -> void:
	var p := K.spline(path, 12)
	var cnt := p.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CARVE)
	b.sweep(p, nrm, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 10.0
		var w := wid * pow(sin(PI * clampf(0.08 + 0.92 * t, 0.0, 1.0)), 0.7) * (1.0 - 0.45 * t)
		w *= 1.0 + 0.16 * (0.5 + 0.5 * cos(t * lobes * TAU + seed)) * smoothstep(0.1, 0.3, t)
		var th := thick * (0.5 + 0.5 * sin(PI * clampf(t * 1.1, 0.0, 1.0)))
		# (the face a little hollowed either side of the midrib)
		var y := sin(a) * th
		if y > 0.0:
			y -= th * 0.35 * pow(absf(cos(a)), 2.0)
		return Vector2(cos(a) * w, y), true)


# ---------------- the upper body: torso, arms, hands, mantle ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STONE)
	M.torso(b, 48, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_STONE)
		M.arm(b, side)
		_hand(b, side)
	_cache["upper"] = _bulked(b)
	return _cache["upper"]


# A clawed stone hand: a broad blocky palm, three thick fingers curled a little, a thumb forward, each with a claw.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.09, t)
		var hw := lerpf(0.04, 0.048, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.03, 0.019, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			var c := cos(a)
			# a squarer section (a carved block), the knuckles' ridge across the back
			var sq := Vector2(signf(c) * pow(absf(c), 0.7), signf(up) * pow(absf(up), 0.7))
			ring.append(Vector3(x * side, y0 + sq.y * (hh + 0.003 * g(t - 0.86, 0.1) * maxf(up, 0.0)) - 0.002, z0 + sq.x * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STONE)
	b.tube(rings, false)
	# (a cap over the end of the palm, behind the fingers)
	b.group()
	b.blob(Vector3(1.084 * side, y0 - 0.004, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.016, 0.018, 0.044))
	for f in 3:
		var z := z0 + lerpf(0.032, -0.032, f / 2.0)
		var len: float = [0.1, 0.11, 0.095][f]
		var x0 := 1.078
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.42) * side, y0 - 0.004, z0 + (z - z0) * 1.25),
				Vector3((x0 + len * 0.78) * side, y0 - 0.014, z0 + (z - z0) * 1.45), Vector3((x0 + len) * side, y0 - 0.03, z0 + (z - z0) * 1.55)]
		_finger(b, pts, 0.0135, 0.046, Vector3.DOWN)
	var thumb := [Vector3(0.99 * side, y0 - 0.006, z0 + 0.034), Vector3(1.03 * side, y0 - 0.014, z0 + 0.06),
			Vector3(1.064 * side, y0 - 0.026, z0 + 0.07)]
	_finger(b, thumb, 0.0135, 0.034, Vector3.DOWN)


# The carved mantle over his shoulders (overlapping acanthus leaves lying over the trapezius and the deltoid caps, the
# tips curling out), a row of knobs down his spine, and carved cuffs at his wrists' rope bands (painted).
static func _mantle_mesh() -> ArrayMesh:
	if _cache.has("mantle"):
		return _cache["mantle"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# over the shoulder: leaves fanned from the top of the shoulder down over the cap, front to back
		for k in 5:
			var u := float(k) / 4.0                     # 0 his front .. 1 his back
			var phi := lerpf(1.25, -1.25, u)            # round the arm from its front over the top to its back
			var x0 := 0.235 + 0.01 * absf(u - 0.5)
			var d0 := 0.009
			var pts := []
			for s in 4:
				var f := float(s) / 3.0
				var x := x0 + f * 0.13
				var ph := phi * (1.0 + 0.12 * f)
				pts.append(M.arm_point(side, x, ph, d0 + 0.006 * f + 0.012 * f * f))
			var at: Vector3 = pts[1]
			var nrm := (at - M.arm_center(side, maxf(x0 + 0.04, M.ARM_JOIN))).normalized()
			_leaf(b, pts, nrm, 0.046, 0.011, 2.0, k * 1.7 + side)
		# a second, shorter row higher up, from the trapezius out over the top of the shoulder (the arm's root)
		for k in 4:
			var u := float(k) / 3.0
			var phi := lerpf(0.8, -0.8, u)
			var pts := []
			for s in 4:
				var f := float(s) / 3.0
				pts.append(M.arm_point(side, lerpf(0.145, 0.25, f), phi * (1.0 + 0.1 * f), 0.008 + 0.006 * f))
			var nrm := (M.arm_point(side, 0.2, phi, 0.01) - M.arm_point(side, 0.2, phi, 0.0)).normalized()
			_leaf(b, pts, nrm, 0.04, 0.009, 2.0, k * 2.3 + side * 3.0)
	# knobs down his spine, between the wings (bigger up top)
	for k in 7:
		var y := lerpf(1.84, 1.24, float(k) / 6.0)
		var a := -PI * 0.5
		var p := M.torso_point(y, a, 0.0)
		var nrm := M.torso_normal(y, a, 0.0)
		var r := lerpf(0.02, 0.013, float(k) / 6.0)
		b.group()
		b.paint(Color(1, 1, 1, 0.0), P_CARVE)
		b.blob(p + nrm * r * 0.3, 6, 10, func(d: Vector3) -> Vector3:
			return Vector3(d.x * r * 0.9, d.y * r * 1.2, 0.0) + nrm * (d.z * r * 0.8))
	var n := b.v.size()
	# his shoulder blades: two carved stone plates on his back that the wings' roots grow out of
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var y := 1.69
		var a := M.back_a(y, 0.1 * side)
		var p := GH.bulk(M.torso_point(y, a, 0.0))
		var nrm := (GH.bulk(M.torso_out(y, a, 0.02, 0.0)) - p).normalized()
		var right := Vector3.UP.cross(nrm).normalized()
		var upv := nrm.cross(right).normalized()
		b.group()
		b.paint(Color(1, 1, 1, 0.0), P_CARVE)
		b.blob(p + nrm * 0.006, 8, 14, func(d: Vector3) -> Vector3:
			var q := right * d.x * 0.09 + upv * d.y * 0.12 + nrm * d.z * 0.045
			# the top and outer edge heavier, toward the wing
			q += nrm * 0.012 * maxf(d.z, 0.0) * smoothstep(-0.2, 0.8, d.y)
			return q)
	_cache["mantle"] = _bulked(b, n)
	return _cache["mantle"]


# ---------------- the lower body: legs, feet, girdle ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_STONE)
		M.leg_tube(b, side, M.LEG_TOP, 0.1, 0.0, 20, true)
		_foot(b, side)
	_girdle(b)
	_cache["lower"] = _bulked(b)
	return _cache["lower"]


# A clawed stone foot: a broad pad from heel to the ball, three splayed toes, each with a hooked claw down to the
# floor, a dewclaw behind.
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.06, -0.1), Vector3(x, 0.07, -0.04), Vector3(x, 0.058, 0.05), Vector3(x, 0.045, 0.11)], 12)
	var n := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STONE)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.04 + 0.016 * smoothstep(0.2, 0.9, t)
		var h := lerpf(0.06, 0.04, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t)))
		return Vector2(cos(a) * w * round_end, yy), true)
	for k in 3:
		var u := float(k - 1)
		var spread := u * 0.36 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.03 * side, 0.05, 0.085)
		var len := 0.1 - absf(u) * 0.012
		var pts := [root, root + dir * len * 0.45 + Vector3(0, 0.002, 0), root + dir * len * 0.85 + Vector3(0, -0.012, 0),
				root + dir * len + Vector3(0, -0.02, 0)]
		_finger(b, pts, 0.021, 0.058, Vector3.DOWN)
	var dew := [Vector3(x, 0.06, -0.1), Vector3(x, 0.045, -0.13), Vector3(x, 0.022, -0.148), Vector3(x, 0.006, -0.145)]
	_claw(b, dew, 0.014)


# The girdle: a carved band round his hips (the tabard hangs from it, front and back), a little grinning boss on it
# at his front.
const GIRDLE_Y := 1.15
const WRAP_D := 0.007
static func _girdle(b) -> void:
	b.use(M.rule())
	var rings := []
	for k in 5:
		var y := GIRDLE_Y - 0.032 + 0.016 * k
		rings.append(M.torso_ring(y, 48, WRAP_D + 0.004 + 0.007 * sin(PI * k / 4.0), 0.0))
	b.group()
	b.paint(Color(1, 1, 1, 0.0), P_CARVE)
	b.tube(rings, false)
	# the boss: a round little face of stone (two eyes and a grin, carved), on the band at his front
	var p := M.torso_out(GIRDLE_Y, PI * 0.5, 0.022, 0.0)
	b.group()
	b.paint(Color(1, 1, 1, 0.0), P_CARVE)
	b.blob(p, 8, 12, func(d: Vector3) -> Vector3:
		var q := d * Vector3(0.03, 0.028, 0.014)
		if d.z > 0.3:
			q.z -= 0.004 * (g(Vector2(absf(d.x) - 0.35, d.y - 0.25).length(), 0.14)) + 0.004 * g(d.y + 0.3 - 0.5 * d.x * d.x, 0.08) * smoothstep(0.75, 0.55, absf(d.x))
		return q)


# The tabard: a carved stone panel hanging from the girdle in front and another behind, down past the crotch to a
# pointed hem (the carved border and lozenge are the shader's: P_CARVE, COLOR.a 0.25). Built where he is (after his
# build), hanging straight from the band, held clear of his thighs; skinned to his hips at the top, easing onto both
# thighs lower down so it rides them in a run and a crouch.
const TAB_TOP := 1.14
static func _tab_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.08, 0.86, p.y)
	var s := 0.5 + 0.22 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


static func _tabard_mesh() -> ArrayMesh:
	if _cache.has("tabard"):
		return _cache["tabard"]
	var b := K.Bag.new()
	b.use(_tab_weights)
	for front: bool in [true, false]:
		var sg := 1.0 if front else -1.0
		var y1 := 0.8 if front else 0.83
		var a_mid := PI * 0.5 * sg
		var belt := GH.bulk(M.torso_out(TAB_TOP, a_mid, 0.0, 0.0)).z + 0.014 * sg
		var rows := []
		var nr := 18
		var nc := 12
		for i in nr + 1:
			var t := float(i) / nr
			var front_pts := []
			var back_pts := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var ybot := y1 - 0.045 * (1.0 - absf(u))
				var y := lerpf(TAB_TOP, ybot, t)
				var w := lerpf(0.115, 0.1, t)
				var x := u * w
				var z := belt
				if y > M.CROTCH_Y + 0.01:
					var a := M.front_a(y, x) if front else M.back_a(y, x)
					var zs := GH.bulk(M.torso_out(y, a, 0.0, 0.0)).z + 0.012 * sg
					z = maxf(z * sg, zs * sg) * sg
				for side: float in [-1.0, 1.0]:
					var lp := GH.bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0))
					z = maxf(z * sg, (lp.z + 0.042 * sg) * sg) * sg
				z -= sg * 0.6 * x * x
				front_pts.append(Vector3(x, y, z))
				back_pts.append(Vector3(x, y, z - 0.013 * sg))
			back_pts.reverse()
			rows.append(front_pts + back_pts)
		# the hem closed: a last ring with no thickness
		var last: Array = rows[rows.size() - 1]
		var closed := []
		var half := last.size() / 2
		for j in last.size():
			var k := j if j < half else last.size() - 1 - j
			closed.append(((last[k] as Vector3) + (last[last.size() - 1 - k] as Vector3)) * 0.5)
		rows.append(closed)
		b.group()
		b.paint(Color(1, 1, 1, 0.25), P_CARVE)
		b.tube(rows, false)
	_cache["tabard"] = GH.finish(b.commit())
	return _cache["tabard"]


# ---------------- the tail ----------------

# Out of the small of his back under the girdle, down behind him in an S, the end curling up, an arrowhead (a pointed
# spade) on the tip. On the hips; it swishes lazily in the shader (vertex(), from its distance down the tail).
# It swings out behind his right leg (never down between his legs, where from the front it would read as something
# else entirely), the end curling up beside his hip like a question mark.
# (It comes out above the girdle, clear over the tabard's back panel.)
const TAIL := [Vector3(0.0, 1.21, -0.06), Vector3(0.01, 1.18, -0.2), Vector3(0.05, 1.08, -0.31), Vector3(0.13, 0.93, -0.39),
		Vector3(0.23, 0.83, -0.44), Vector3(0.32, 0.81, -0.47), Vector3(0.38, 0.88, -0.48), Vector3(0.4, 0.98, -0.46)]
static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(["hips"])
	var path := K.spline(TAIL, 44)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	b.sweep(path, Vector3(-1.0, 1.0, -1.0).normalized(), 12, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 12.0
		var r := lerpf(0.05, 0.013, pow(t, 0.8))
		# carved in segments, a ridge along its top
		r *= 1.0 + 0.07 * pow(absf(sin(t * 60.0)), 3.0) * (1.0 - t)
		var ridge := 0.25 * pow(maxf(sin(a), 0.0), 8.0)
		return Vector2(cos(a) * r, sin(a) * r * (1.0 + ridge)), true)
	# the arrowhead: a pointed spade, flat, set on along the tail's last direction
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 4] as Vector3)).normalized()
	var flat := dir.cross(Vector3.RIGHT).normalized()      # the spade's thin direction (it lies in the tail's plane)
	var spade := []
	for s in 5:
		spade.append(tip + dir * (-0.01 + 0.1 * s / 4.0))
	var sc := K.spline(spade, 14)
	var sn := sc.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	b.sweep(sc, flat, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (sn - 1)
		var a := TAU * j / 10.0
		# flares fast to its barbs, then runs straight to a point
		var w := lerpf(0.012, 0.05, smoothstep(0.0, 0.22, t)) * (1.0 - smoothstep(0.22, 1.0, t)) + 0.001
		w = maxf(w, 0.012 * (1.0 - t))
		var th := 0.011 * (1.0 - 0.7 * t) + 0.002
		return Vector2(cos(a) * w, sin(a) * th), true)
	_cache["tail"] = GH.finish(b.commit())
	return _cache["tail"]


# ---------------- his crown: curled stone ram horns ----------------

# Any demon can wear them: built for his head and fitted to whatever head the hull describes (scaled to its width,
# set on its top), as Krampus's are.
static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "GargoyleHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = GH.horn_mesh()
	mi.material_override = GH.material()
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# ---------------- wings: stone, with gothic tracery ----------------

const WING_ROOT := Vector3(0.1, 1.68, -0.17)
const WING_SCALE := 1.0

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", {"back": 0.01, "reach": 0.9, "hand": Vector3(0.05, -0.99, -0.02)})   # (shut, wing_fold.gd: clear of his curling tail)
	var mats := wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = _wing_mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# The wing: demon_wings.gd's bones (S, E, W, FINGERS) and panels, the bones thick stone with carved rings and knuckles,
# a hooked stone thumb claw. Surface 0 the membranes (UV: x along the fingers, y = panel + across; COLOR.r how far from
# a bone), surface 1 the bones (UV.y along each, COLOR.g 1 a claw). CUSTOM0 the rest position, so the stone stays put
# as wing_motion.gd folds it.
static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var m := Vector3(side, 1.0, 1.0)
	var W := DemonWings.W
	var E := DemonWings.E
	var S := DemonWings.S
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm := DemonWings._curve([W, E, S], 10)
	var fingers := []
	for f in DemonWings.FINGERS:
		fingers.append(DemonWings._curve([W, W + f[0], W + f[1]], 10))
	var ribs: Array = fingers + [arm]
	for i in ribs.size() - 1:
		var inner := i == ribs.size() - 2
		_panel(skin, ribs[i], ribs[i + 1], -0.55 if inner else 0.2, float(i), m, side)
	skin.generate_normals()
	var out := skin.commit()
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root_pts := DemonWings._curve([Vector3(-0.1, -0.04, 0.07), Vector3(-0.02, 0.0, 0.0), E * 0.45], 6)
	_rib(bone, root_pts, [0.078, 0.072, 0.066, 0.062, 0.059, 0.057, 0.056], m, side, 12, 0.0, 1.0)
	var upper := DemonWings._curve([E * 0.4, E * 0.75, E], 6)
	_rib(bone, upper, _taper(upper.size(), 0.057, 0.046, 0.0), m, side, 10, 0.0, 0.5)
	var fore := DemonWings._curve([E, E.lerp(W, 0.5) + Vector3(0, 0.02, 0.01), W], 8)
	_rib(bone, fore, _taper(fore.size(), 0.05, 0.04, 0.008), m, side, 10, 0.0)
	for f in fingers:
		_rib(bone, f, _taper(f.size(), 0.034, 0.013, 0.006), m, side, 8, 0.0)
	_rib(bone, DemonWings._curve([E - Vector3(0.025, 0.0, 0.0), E + Vector3(0.03, 0.02, 0.0)], 3), [0.045, 0.064, 0.05], m, side, 10, 0.0)
	_rib(bone, DemonWings._curve([W - Vector3(0.03, 0.0, 0.0), W + Vector3(0.03, 0.0, 0.0)], 3), [0.04, 0.056, 0.04], m, side, 10, 0.0)
	_rib(bone, DemonWings._curve([W + Vector3(0.0, 0.03, 0.02), W + Vector3(0.02, 0.12, 0.06), W + Vector3(0.075, 0.18, 0.03)], 6),
			[0.034, 0.029, 0.022, 0.015, 0.008, 0.0], m, side, 8, 1.0)
	for f in DemonWings.FINGERS:
		var tip: Vector3 = W + f[1]
		var dir: Vector3 = (f[1] - f[0]).normalized()
		_rib(bone, DemonWings._curve([tip - dir * 0.01, tip + dir * 0.04 + Vector3(0, -0.01, -0.01), tip + dir * 0.065 + Vector3(0, -0.035, -0.02)], 4),
				[0.014, 0.011, 0.006, 0.0], m, side, 6, 1.0)
	bone.generate_normals()
	out = bone.commit(out)
	# the rest position in CUSTOM0 (wing_motion keeps it when it skins the wing)
	var final := ArrayMesh.new()
	for s in out.get_surface_count():
		var arr := out.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c0 := PackedFloat32Array()
		c0.resize(v.size() * 4)
		for i in v.size():
			c0[i * 4] = v[i].x
			c0[i * 4 + 1] = v[i].y
			c0[i * 4 + 2] = v[i].z
			c0[i * 4 + 3] = float(s)
		arr[Mesh.ARRAY_CUSTOM0] = c0
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	WingMotion.tag(final, WingMotion.membrane(S, E, W, DemonWings.FINGERS))
	_cache[key] = final
	return final


static func _taper(n: int, r0: float, r1: float, knuckle: float) -> Array:
	var out := []
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		out.append(lerpf(r0, r1, t) + knuckle * exp(-pow((t - 0.5) * 6.0, 2.0)))
	return out


# demon_wings.gd's panel, a little less billowed (stone), UV as there.
static func _panel(st: SurfaceTool, a: Array, b: Array, sag: float, panel: float, m: Vector3, side: float) -> void:
	var rows := 12
	var cols := 9
	var grid := []
	var root: Vector3 = a[0]
	for r in rows + 1:
		var u := float(r) / rows
		var pa := DemonWings._at(a, u)
		var pb := DemonWings._at(b, u)
		var row := []
		for c in cols + 1:
			var v := float(c) / cols
			var p := pa.lerp(pb, v)
			var bow := sin(PI * v)
			p = p.lerp(root, sag * bow * pow(u, 3.0))
			p.z -= 0.04 * bow * sin(PI * minf(u * 1.15, 1.0)) * (pa.distance_to(pb) / 0.6)
			row.append([p * m, Vector2(u, panel + v * 0.999), bow])
		grid.append(row)
	for r in rows:
		for c in cols:
			var q := [grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1]]
			for tri in ([[0, 1, 2], [0, 2, 3]] if side > 0.0 else [[0, 2, 1], [0, 3, 2]]):
				for k in tri:
					var e: Array = q[k]
					st.set_uv(e[1])
					st.set_color(Color(e[2], 0, 0))
					st.add_vertex(e[0])


# A stone bone along `pts` with these radii (UV.y along it, UV.x round; COLOR.g 1 a claw).
static func _rib(st: SurfaceTool, pts: Array, radii: Array, m: Vector3, side: float, sides: int, claw: float, plain := 0.0) -> void:
	var n := pts.size()
	var rings := []
	var ref := Vector3.FORWARD
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[i] - pts[i - 1]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		var x := ref - t * ref.dot(t)
		if x.length() < 0.01:
			x = t.cross(Vector3.UP)
		x = x.normalized()
		var y := t.cross(x)
		var r: float = radii[mini(i, radii.size() - 1)]
		var ring := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := x * cos(a) + y * sin(a)
			ring.append([(pts[i] + d * r) * m, Vector2(float(j) / sides, float(i) / maxf(n - 1, 1))])
		rings.append(ring)
	var col := Color(1, claw, plain)
	for i in n - 1:
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5 * m
		for j in sides:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			var outward: Vector3 = (q[0][0] + q[2][0]) * 0.5 - mid
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var pa: Vector3 = q[tri[0]][0]
				var pb: Vector3 = q[tri[1]][0]
				var pc: Vector3 = q[tri[2]][0]
				var order := [tri[0], tri[1], tri[2]]
				if (pb - pa).cross(pc - pa).dot(outward) > 0.0:
					order = [tri[0], tri[2], tri[1]]
				for k in order:
					st.set_color(col)
					st.set_uv(q[k][1])
					st.add_vertex(q[k][0])
	if radii[0] > 0.0:
		var c0: Vector3 = pts[0] * m
		for j in sides:
			var pa: Vector3 = rings[0][j][0]
			var pb: Vector3 = rings[0][j + 1][0]
			var tdir: Vector3 = (pts[0] - pts[1]) * m
			var order := [c0, pa, pb] if (pa - c0).cross(pb - c0).dot(tdir) > 0.0 else [c0, pb, pa]
			for p in order:
				st.set_color(col)
				st.set_uv(Vector2(0, 0))
				st.add_vertex(p)


static func wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var params := {}
		for k in PALETTE:
			params[k + "_col"] = Color(PALETTE[k])
		var code := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + WING_SHADER
		var a := K.material("gargoyle_wing", code, params.merged({"ribs": false}))
		var b := K.material("gargoyle_wing", code, params.merged({"ribs": true}))
		_cache["wing_mats"] = [a, b]
	return _cache["wing_mats"]


# The wings' stone. The membranes: thin carved stone, each panel pierced by a pointed lancet window (and the big inner
# panel by a round window with a quatrefoil), each opening framed by a raised moulding, a groove round the panel's
# edges along the bones, moss along the top of the bones. The bones: the stone with carved rings along them.
const WING_SHADER := """
uniform vec3 stone_col; uniform vec3 stone_dark_col; uniform vec3 stone_light_col;
uniform vec3 moss_col; uniform vec3 moss_dark_col; uniform vec3 lichen_col; uniform vec3 lichen2_col;
uniform vec3 claw_col;
uniform bool ribs = false;
varying vec3 rp;
varying vec2 pv;
varying float thin;
varying float clawv;
varying float plainv;

void vertex() {
	rp = CUSTOM0.xyz;
	pv = UV;
	thin = COLOR.r;
	clawv = COLOR.g;
	plainv = COLOR.b;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
float groove(float d, float w) { return 1.0 - smoothstep(w * 0.4, w, abs(d)); }
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

// a pointed (equilateral) arch window, its springing at y = 0, w its half width, up to the point; down to -depth.
// < 0 inside.
float lancet(vec2 q, float w, float depth) {
	float ax = abs(q.x);
	float body = max(ax - w, max(q.y, -q.y - depth));
	// above the springing: the arc centred on the other side's jamb, radius 2w
	float arch = length(vec2(ax + w, q.y)) - 2.0 * w;
	float top = q.y > 0.0 ? arch : body;
	return q.y > 0.0 ? max(top, ax - w) : body;
}

void fragment() {
	vec3 p = rp * 1.4;
	float big = fbm(p * 5.0);
	float grain = aa(n3(p * 300.0), p.x * 300.0 + p.y * 300.0);
	vec3 c = mix(stone_dark_col, stone_col, 0.42 + 0.58 * big) * (0.9 + 0.12 * n3(p * 34.0)) * (0.93 + 0.12 * grain);
	float h = 0.0;
	float rough = 0.9;
	float moss = 0.0;
	if (ribs) {
		if (clawv > 0.5) {
			c = claw_col * (0.85 + 0.2 * n3(p * 200.0));
			rough = 0.55;
		} else {
			// carved rings along the bones, and moss along their tops
			float ring = 0.5 + 0.5 * cos(pv.y * 6.2832 * 7.0);
			// (the root plain dressed stone out of his shoulder blade, the rings starting along the arm)
			ring = mix(ring, 0.75, plainv > 0.75 ? 1.0 : plainv * smoothstep(0.5, 0.0, pv.y));
			h += 0.002 * pow(max(ring, 0.0), 3.0);
			c *= 0.84 + 0.2 * ring;
			float up = sin(pv.x * 6.2832);
			moss = smoothstep(0.62, 0.72, fbm(p * 7.0 + 13.0) + 0.25 * up);
		}
	} else {
		float panel = floor(pv.y);
		float across = fract(pv.y);
		float u = pv.x;
		// a groove along each bone (where the membrane meets it), and a moulding along the trailing edge
		float edge_g = groove(thin - 0.12, 0.06);
		h -= 0.0015 * edge_g;
		float trail = smoothstep(0.88, 0.97, u);
		h += 0.002 * trail;
		// the windows: a lancet in each finger panel; the big inner panel (3) a round window with a quatrefoil
		vec2 q = vec2((across - 0.5) * 2.0, u);
		float d;
		float holes = 0.0;
		if (panel < 2.5) {
			float w = 0.34;
			d = lancet(vec2(q.x, -(u - 0.36)) * vec2(1.0, 2.6), w, 1.0);
			d = max(d, (u - 0.82) * 2.6);
		} else {
			vec2 o = vec2((across - 0.42) * 1.6, (u - 0.5) * 1.0);
			float r = length(o);
			float a = atan(o.y, o.x);
			d = r - 0.3 - 0.05 * abs(cos(2.0 * a));
		}
		float fw = max(fwidth(d), 1e-4);
		// the stone mullion / cusps: in the round window a cross of stone bars; in the lancets a central mullion
		float bars = panel < 2.5 ? (abs(q.x) - 0.05) : (min(abs(dot(vec2((across - 0.42) * 1.6, (u - 0.5)), vec2(0.7071, 0.7071))), abs(dot(vec2((across - 0.42) * 1.6, (u - 0.5)), vec2(0.7071, -0.7071)))) - 0.035);
		float open = step(d, -0.06) * step(0.0, bars);
		if (open > 0.5) { discard; }
		// the moulding round the opening: raised, stepped
		float mould = smoothstep(0.12, 0.0, abs(d + 0.0)) ;
		h += 0.0035 * mould + 0.002 * smoothstep(0.06, 0.0, abs(bars)) * step(d, 0.0);
		c *= 0.82 + 0.22 * mould;
		c *= 1.0 - 0.35 * smoothstep(0.03, 0.0, abs(d + 0.06)) * step(d, 0.0);
		// fine lines of tracery carved over the rest of the panel: ribs fanning out from the wrist
		float fan = groove(fract(across * 5.0) - 0.5, 0.08) * smoothstep(0.1, 0.2, u) * step(0.05, d);
		h -= 0.0008 * fan;
		moss = smoothstep(0.7, 0.78, fbm(p * 6.0 + 4.0) + 0.3 * edge_g);
	}
	vec3 mc = mix(moss_dark_col, moss_col, 0.4 + 0.6 * n3(p * 90.0)) * (0.8 + 0.3 * aa(n3(p * 500.0), p.x * 500.0));
	c = mix(c, mc, moss);
	h += 0.0015 * moss;
	if (!FRONT_FACING) { c *= 0.75; }
	NORMAL = bump(NORMAL, VERTEX, h * 1.4);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
"""
