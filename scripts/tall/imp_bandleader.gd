# The Imp Bandleader (demon; the Choir Cherub / Imp Bandleader pair, Dec 8). An ORIGINAL design from Ted's to-do
# ("Choir cherub / Imp bandleader ... a tiny tuba"; the SDXL pictures in tools/previews/concepts/more/imp_band_* were
# mood only): a cheeky, strutting little marching-band leader from hell, goofy and charming, not scary.
#   - a small wiry build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on
#     the tall men's figure (tall_figure_m.gd, M: its torso, arms and legs, so every joint bends as theirs do) and
#     moved through imp_bandleader_head.gd's `bulk`: a narrow little body, the chest puffed out proud, a small tummy,
#     thin arms, spindly legs, a thin neck under a big head;
#   - a crimson band jacket: gold frogging across the chest (six rows of cord, a loop and a ball button at each end), a
#     gold piped closure, braid down the back seams, a high stand collar edged in gold, gold epaulettes with a bullion
#     fringe lying down the arm, gold-braided cuffs with an Austrian knot over each, swallow tails behind with gold
#     piping and a black lining, two gold buttons at the small of the back; a black belt with a gold buckle;
#   - black trousers with a double gold stripe; black patent boots with a gold-trimmed cuff and long pointed toes
#     curling up to a little gold ball;
#   - red clawed hands: his left a fist round the stem of a tiny polished brass tuba (a wide bell turned up and forward
#     past his shoulder, a chunky body of bow and coiled wraps, three upright piston valves with pearl buttons, a silver
#     mouthpiece; rigid on hand.l, so it swings with his arm), his
#     right a fist round a drum major's mace (black lacquer wound with gold cord, a gold orb with two little horns);
#   - an arrow-tipped tail out of the vent between his coat tails, swishing (the shader's vertex());
#   - small red bat wings (demon_wings.gd's, scaled down);
#   - his head and crown (a flame-plumed shako): imp_bandleader_head.gd.
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but his wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const IH = preload("res://scripts/tall/imp_bandleader_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "ImpBandleader"
const LABEL := "Imp Bandleader"
const ROLE := "demon"
const CROWN := "shako_imp"
const CROWN_LABEL := "Bandleader's Shako"
const PALETTE := IH.PALETTE

# (Dec 13, Ted: "bring the pants higher, it will look more comical": high-waisted trousers up to his natural waist,
# just under the lowest row of frogging; the jacket stops there in front, its tails hang from it behind)
const BELT_Y := 1.385

# The hands at the first frame of the tall rig's Idle (probed with a scratch tool, model space): the tuba and the mace are
# laid out where they hang as he stands, then carried back to the rest pose on their hand bones.
const IDLE_HAND_L := Transform3D(Basis(Vector3(0.234534, 0.023317, 0.971828), Vector3(-0.533796, -0.832419, 0.148794),
		Vector3(0.812438, -0.553655, -0.182785)), Vector3(0.411083, 1.086977, 0.044918))
const IDLE_HAND_R := Transform3D(Basis(Vector3(0.11147, 0.00835, -0.993732), Vector3(0.551424, -0.832418, 0.05486),
		Vector3(-0.826744, -0.554083, -0.097394)), Vector3(-0.381706, 1.102811, 0.159855))
# where each fist closes round its pole (at rest), and how the pole stands while he idles (tilts: out, forward)
const GRIP_L := Vector3(1.098, 1.792, 0.0)
const GRIP_R := Vector3(-1.098, 1.792, 0.0)
const TUBA_TILT := Vector2(0.14, 0.05)
const MACE_TILT := Vector2(0.1, -0.06)
const TUBA_R := 0.02
const TUBA_K := 1.0           # the whole tuba scaled about its grip
const MACE_R := 0.011

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var m := IH.material(skin_hex)
	match slot:
		"head":
			var mat := m
			if role in MOUTH_ROLES:
				mat = IH.own(m)
				MouthRig.mouth_material(sk, mat)
			IH.add(sk, mat)
		"upper":
			K.put(sk, "Imp_Body", _body_mesh(), m)
			K.put(sk, "Imp_Trim", _trim_mesh(), m)
			K.put(sk, "Imp_Hands", _hands_mesh(), m)
			K.hang(sk, "hand.l", "Imp_Tuba", _tuba_mesh(), m)
			K.hang(sk, "hand.r", "Imp_Mace", _mace_mesh(), m)
		"lower":
			K.put(sk, "Imp_Legs", _legs_mesh(), m)
			K.put(sk, "Imp_Tail", _tail_mesh(), m)


static func hull() -> PackedVector3Array:
	return IH.hull()


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A point on his jacket (the figure's torso, bulked) at height y, angle a (M's: 0 his left, PI/2 his front), `d` out.
static func _tp(y: float, a: float, d := 0.0) -> Vector3:
	var p := IH.bulk(M.torso_point(y, a, 1.0))
	if d == 0.0:
		return p
	var e := 0.003
	var pa := IH.bulk(M.torso_point(y, a + e, 1.0)) - IH.bulk(M.torso_point(y, a - e, 1.0))
	var py := IH.bulk(M.torso_point(minf(y + e, M.TOP_Y), a, 1.0)) - IH.bulk(M.torso_point(maxf(y - e, M.CROTCH_Y), a, 1.0))
	var n := pa.cross(py).normalized()
	var zc := IH._zc(y)
	if n.dot(Vector3(p.x, 0.0, p.z - zc)) < 0.0:
		n = -n
	return p + n * d


# A point on his sleeve (the figure's arm, bulked): x out, phi round from its top toward his front, `d` out.
static func _ap(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	var p := IH.bulk(M.arm_point(side, x, phi, 0.0))
	if d == 0.0:
		return p
	var c := IH.bulk(M.arm_center(side, maxf(x, M.ARM_JOIN)))
	var e := 0.003
	var pp := IH.bulk(M.arm_point(side, x, phi + e, 0.0)) - IH.bulk(M.arm_point(side, x, phi - e, 0.0))
	var px := IH.bulk(M.arm_point(side, x + e, phi, 0.0)) - IH.bulk(M.arm_point(side, x - e, phi, 0.0))
	var n := pp.cross(px).normalized()
	var o := p - c
	o.x = 0.0 if x >= M.ARM_JOIN else o.x
	if n.dot(o) < 0.0:
		n = -n
	return p + n * d


# A point of a leg (bulked), `a` round from his front toward his outside, `d` out.
static func _lp(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var p := IH.bulk(M.leg_point(side, y, a, 0.0))
	if d == 0.0:
		return p
	var c := IH.bulk(M.leg_center(side, y))
	var o := p - c
	o.y = 0.0
	return p + o.normalized() * d


# ---------------- the body: the jacket over his torso and arms (bulked) ----------------

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_JACKET)
	M.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_JACKET)
		M.arm_tube(b, side, M.ARM_X0, 0.95, 0.0, 22, false)
	_cache["body"] = IH.bulked(b)
	return _cache["body"]


# ---------------- the jacket's trim ----------------

static func _trim_mesh() -> ArrayMesh:
	if _cache.has("trim"):
		return _cache["trim"]
	var b := K.Bag.new()
	b.use(M.rule())
	_frogging(b)
	_collar(b)
	for side: float in [-1.0, 1.0]:
		_epaulette(b, side)
		_cuff(b, side)
	_belt(b)
	_tails(b)
	_cache["trim"] = b.commit()
	return _cache["trim"]


# A gold cord along points lying on him (`r` thick).
static func _cord(b, pts: Array, r: float, n := 20) -> void:
	var path := K.spline(pts, n)
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_BRAID)
	b.round_tube(path, Vector3.UP, 6, func(_t: float) -> float: return r, true)


static func _ball(b, c: Vector3, r: float, squash := Vector3.ONE) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_GOLD)
	IH.blob_fixed(b, c, 4, 7, func(d: Vector3) -> Vector3: return d * r * squash)


# Six rows of gold frogging across his chest (shorter toward his waist, a V), each ending in a little loop with a ball
# button in it, either side.
const FROG_YS := [1.775, 1.715, 1.655, 1.595, 1.535, 1.475, 1.415]
static func _frogging(b) -> void:
	for i in FROG_YS.size():
		var y: float = FROG_YS[i]
		var half := lerpf(0.112, 0.066, float(i) / (FROG_YS.size() - 1))
		var pts := []
		for k in 9:
			var x := lerpf(-half, half, float(k) / 8.0)
			pts.append(_tp(y + 0.004 * (1.0 - pow(x / half, 2.0)), M.front_a(y, x), 0.0045))
		_cord(b, pts, 0.0038, 14)
		for s: float in [-1.0, 1.0]:
			# the loop beyond the end, lying on the jacket, and a ball button inside it
			var cx := (half + 0.011) * s
			var c := _tp(y, M.front_a(y, cx), 0.004)
			var n := (_tp(y, M.front_a(y, cx), 0.02) - c).normalized()
			var u := Vector3.UP
			var w := n.cross(u).normalized()
			var loop := []
			for k in 11:
				var a := TAU * k / 10.0
				loop.append(c + (w * cos(a) * 1.15 + u * sin(a)) * 0.0105)
			b.group()
			b.paint(Color(1, 1, 1, 1), IH.P_BRAID)
			b.round_tube(loop, n, 4, func(_t: float) -> float: return 0.0026, false)
			_ball(b, c + n * 0.003, 0.0068)


# The high stand collar round his neck, open a little at his throat: a solid crimson band snug round the neck itself
# (measured off the head's own neck tube, so it never sinks into it), a gold braid cord along its top and up both front
# edges.
const COLLAR_LO := 1.882
const COLLAR_HI := 1.958
static func _neck_at(th: float, y: float) -> Vector3:
	var r := K.curve(M.NECK, minf(y, 2.04))
	return IH.bulk(Vector3(sin(th) * r, y, cos(th) * r * 1.05 + M.neck_zc(y)))


static func _collar_pt(th: float, y: float, off: float) -> Vector3:
	# (out from whichever is further out there: the head's neck tube or the jacket's own sheath up the neck, so the
	# collar never shares a surface with either: the two showed through it as a grey shimmer)
	var c := Vector3(0.0, y, IH._zc(y))
	var p1 := _neck_at(th, y)
	var p2 := _tp(minf(y, M.TOP_Y - 0.002), PI * 0.5 - th)
	var h1 := Vector2(p1.x - c.x, p1.z - c.z)
	var h2 := Vector2(p2.x - c.x, p2.z - c.z)
	var dir := Vector2(sin(th), cos(th) * 1.05).normalized()
	var r := maxf(h1.length(), h2.length()) + off
	return c + Vector3(dir.x * r, 0.0, dir.y * r)


# The collar: an outside and an inside wall, a rolled top and the two front ends, each its own sheet wound to face out
# (a thin closed tube was wound by guesswork).
static func _collar(b) -> void:
	b.use(["chest"])
	var gap := 0.34
	var na := 28
	var nh := 5
	var outer := []
	var inner := []
	var top := []
	var ths := []
	for i in na + 1:
		ths.append(lerpf(gap, TAU - gap, float(i) / na))
	for th: float in ths:
		var ro := []
		var ri := []
		for k in nh + 1:
			var y := lerpf(COLLAR_LO, COLLAR_HI, float(k) / nh)
			ro.append(_collar_pt(th, y, 0.0135 - 0.002 * float(k) / nh))
			ri.append(_collar_pt(th, y, 0.004))
		outer.append(ro)
		inner.append(ri)
		var rt := []
		for k in 4:
			var t := PI * float(k) / 3.0
			rt.append(_collar_pt(th, COLLAR_HI + 0.0035 * sin(t), lerpf(0.0115, 0.004, float(k) / 3.0)))
		top.append(rt)
	var radial := func(q: Vector3) -> Vector3: return Vector3(q.x, 0.0, q.z - IH._zc(q.y))
	b.group()
	b.paint(Color(1, 1, 1, 0.25), IH.P_JACKET)
	_sheet(b, outer, func(q: Vector3) -> Vector3: return radial.call(q), func(i: int, k: int) -> Vector2: return Vector2(float(i) / na, float(k) / nh))
	_sheet(b, inner, func(q: Vector3) -> Vector3: return -radial.call(q), func(i: int, k: int) -> Vector2: return Vector2(float(i) / na, float(k) / nh))
	_sheet(b, top, func(_q: Vector3) -> Vector3: return Vector3.UP, func(i: int, _k: int) -> Vector2: return Vector2(float(i) / na, 1.0))
	for e in [0, na]:
		var rows2 := []
		for k in nh + 1:
			rows2.append([outer[e][k], inner[e][k]])
		var th: float = ths[e]
		var tang := Vector3(cos(th), 0.0, -sin(th))
		var away: Vector3 = -tang if e == 0 else tang
		_sheet(b, rows2, func(_q: Vector3) -> Vector3: return away, func(_i: int, _k: int) -> Vector2: return Vector2(0.0, 0.5))
	# the braid: along the top, and down each front edge to the foot
	var cord := []
	for i in 25:
		cord.append(_collar_pt(lerpf(gap - 0.02, TAU - gap + 0.02, float(i) / 24.0), COLLAR_HI + 0.0025, 0.009))
	_cord(b, cord, 0.0034, 40)
	for e: float in [gap - 0.02, TAU - gap + 0.02]:
		var edge := []
		for k in 5:
			edge.append(_collar_pt(e, lerpf(COLLAR_HI + 0.0025, COLLAR_LO + 0.01, float(k) / 4.0), 0.009))
		_cord(b, edge, 0.0034, 10)
	b.use(M.rule())


# An epaulette: a gold strap from beside his collar over the shoulder to a domed crescent pad on the shoulder's cap, a
# fringe of gold bullion lying from it down the arm (built along the arm at rest, so it hangs as the arm comes down).
static func _epaulette(b, side: float) -> void:
	# the strap, from beside the collar out over the shoulder
	var rows := []
	for k in 7:
		var t := float(k) / 6.0
		var x := lerpf(0.12, 0.27, t)
		var row := []
		for j in 5:
			var ph := lerpf(-0.32, 0.32, float(j) / 4.0)
			row.append(_ap(side, maxf(x, M.ARM_X0 + 0.001), ph, 0.006 + 0.003 * sin(PI * float(j) / 4.0)))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_GOLD)
	_slab(b, rows, 0.0035)
	# the pad: a domed oval over the cap
	var c := _ap(side, 0.3, 0.0, 0.008)
	var up := (_ap(side, 0.3, 0.0, 0.03) - _ap(side, 0.3, 0.0, 0.0)).normalized()
	var ax := Vector3(side, 0, 0)
	ax = (ax - up * up.dot(ax)).normalized()
	var fz := up.cross(ax).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_GOLD)
	IH.blob_fixed(b, c, 7, 16, func(d: Vector3) -> Vector3:
		return ax * d.x * 0.05 + fz * d.z * 0.058 + up * d.y * (0.012 if d.y > 0.0 else 0.004))
	# a raised rim round it (a cord)
	var rim := []
	for k in 33:
		var a := TAU * k / 32.0
		rim.append(c + ax * cos(a) * 0.05 + fz * sin(a) * 0.058 + up * 0.0015)
	_cord(b, rim, 0.0042, 22)
	# the fringe: bullion strands from the pad's outer half lying down the arm, a bulb at each end
	var ns := 11
	for k in ns:
		var ph := lerpf(-1.55, 1.55, float(k) / (ns - 1))
		var x0 := 0.3 + 0.042 * cos(ph * 0.75)
		var len := 0.07 - 0.012 * absf(ph) / 1.55
		var spts := []
		for s in 4:
			var t := float(s) / 3.0
			spts.append(_ap(side, x0 + len * t, ph * (1.0 + 0.08 * t), 0.008 + 0.004 * (1.0 - t)))
		var path := K.spline(spts, 6)
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_BRAID)
		b.round_tube(path, Vector3.UP, 5, func(t: float) -> float: return 0.0042 * (1.0 + 0.25 * smoothstep(0.75, 1.0, t)), true)


# A thin closed slab over a grid of points (rows x cols lying on a surface), `th` thick, its top facing away from the
# surface (the grid's normal by the right hand).
static func _slab(b, rows: Array, th: float) -> void:
	var nr := rows.size()
	var nc: int = rows[0].size()
	var loops := []
	for i in nr:
		var a: Vector3 = rows[i][0]
		var z: Vector3 = rows[i][nc - 1]
		var i2 := mini(i + 1, nr - 1)
		var i1 := maxi(i - 1, 0)
		var along: Vector3 = (rows[i2][nc / 2] as Vector3) - (rows[i1][nc / 2] as Vector3)
		var n := (z - a).cross(along).normalized()
		var top := []
		var bot := []
		for j in nc:
			top.append((rows[i][j] as Vector3) + n * th * 0.5)
			bot.append((rows[i][j] as Vector3) - n * th * 0.5)
		bot.reverse()
		loops.append(top + bot)
	b.tube(loops, true)


# A cuff round the end of each sleeve: a band a little out from it, flaring, rolled at its edge and turning in to the
# wrist (UV.y along it: the shader's two braids).
static func _cuff(b, side: float) -> void:
	var rings := []
	var xs := [0.882, 0.89, 0.905, 0.925, 0.945, 0.958, 0.962, 0.958]
	var ds := [0.0, 0.006, 0.0075, 0.008, 0.009, 0.008, 0.002, -0.012]
	for i in xs.size():
		var ring := []
		for j in 22:
			var ph := TAU * j / 22.0
			ring.append(_ap(side, xs[i], ph, ds[i]))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 0.75), IH.P_JACKET)
	b.tube(rings, false)


# A black belt at his waist, a domed gold buckle at the front.
static func _belt(b) -> void:
	var rings := []
	for k in 5:
		var y := BELT_Y - 0.018 + 0.009 * k
		var ring := []
		for s in 36:
			var a := TAU * s / 36 - PI * 0.5
			ring.append(_tp(y, a, 0.004 + 0.003 * sin(PI * k / 4.0)))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), IH.P_BOOT)
	b.tube(rings, false)
	var c := _tp(BELT_Y, PI * 0.5, 0.009)
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_GOLD)
	IH.blob_fixed(b, c, 8, 16, func(d: Vector3) -> Vector3: return d * Vector3(0.026, 0.021, 0.006))
	_cord(b, _ring_pts(c + Vector3(0, 0, 0.003), 0.026, 0.021, 20), 0.0028, 22)


static func _ring_pts(c: Vector3, rx: float, ry: float, n: int) -> Array:
	var out := []
	for k in n + 1:
		var a := TAU * k / n
		out.append(c + Vector3(cos(a) * rx, sin(a) * ry, 0.0))
	return out


# The swallow tails: two panels from the belt behind, down over his seat to a little above the knee at the vent
# (shorter at the sides, the front cut away), held clear of his legs; crimson outside piped with gold, black lining
# inside (UV.x < 0.5 the outside); two gold buttons where they meet the belt. Skinned to his hips at the top, easing onto
# both thighs lower down (the gargoyle's tabard), so they ride his stride.
static func _tail_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.1, 0.75, p.y) * 0.35
	var s := 0.5 + 0.5 * clampf(p.x / 0.12, -1.0, 1.0)
	var out := {"hips": 1.0 - t}
	if t > 0.0:
		out["upperleg.l"] = t * s
		out["upperleg.r"] = t * (1.0 - s)
	return out


static func _tails(b) -> void:
	b.use(_tail_weights)
	var top := BELT_Y - 0.004
	for s: float in [-1.0, 1.0]:
		var nc := 10
		var nr := 16
		var outs := []
		var ins := []
		for i in nr + 1:
			var v := float(i) / nr
			var outer := []
			var inner := []
			for j in nc + 1:
				var u := float(j) / nc                     # 0 the side .. 1 the vent
				var hem := lerpf(0.98, 0.7, smoothstep(0.0, 0.75, u)) - 0.03 * g(u - 0.55, 0.3)
				var y := lerpf(top, hem, v)
				var gap := 0.008 + 0.03 * smoothstep(0.95, 0.75, y)
				var th := lerpf(0.47 * PI, PI - gap / 0.12, u)        # from his front toward his back, on his side s
				var a := PI * 0.5 - th * s                             # (M's angle)
				var yc := maxf(y, 1.0)
				var p := _tp(yc, a, 0.009 + 0.014 * smoothstep(1.2, 1.0, y))
				var zc := IH._zc(yc)
				var radial := Vector3(p.x, 0.0, p.z - zc)
				var flare := 0.11 * (1.0 - smoothstep(0.85, 1.12, y)) * (yc - y + 0.02) / 0.3
				p += radial.normalized() * flare * smoothstep(0.0, 0.4, u)
				p.y = y
				# clear of the backs of his thighs
				for ls: float in [-1.0, 1.0]:
					if y < 1.12:
						var lc := IH.bulk(M.leg_center(ls, clampf(y, M.LEG_BOT, M.LEG_TOP)))
						var lr := M.leg_r(clampf(y, M.LEG_BOT, M.LEG_TOP)) * IH._tab(IH.LEG_F, y) * 1.1 + 0.04
						var dv := Vector2(p.x - lc.x, p.z - lc.z)
						if dv.length() < lr:
							var k := lr / maxf(dv.length(), 1e-4)
							p.x = lc.x + dv.x * k
							p.z = lc.z + dv.y * k
				outer.append(p)
				inner.append(p - radial.normalized() * 0.007)
			outs.append(outer)
			ins.append(inner)
		# (each sheet and edge its own grid, wound by which way it faces: one tube round so thin a panel was wound by
		# guesswork and came out in shreds)
		var axis := func(q: Vector3) -> Vector3: return Vector3(q.x, 0.0, q.z - IH._zc(clampf(q.y, 1.0, 1.9)))
		b.group()
		b.paint(Color(1, 1, 1, 0.5), IH.P_JACKET)
		_sheet(b, outs, func(q: Vector3) -> Vector3: return axis.call(q), func(i: int, j: int) -> Vector2: return Vector2(0.49 * j / nc, float(i) / nr))
		_sheet(b, ins, func(q: Vector3) -> Vector3: return -axis.call(q), func(i: int, j: int) -> Vector2: return Vector2(1.0 - 0.49 * j / nc, float(i) / nr))
		# the edges: the side, the vent and the hem (gold piped: UV.x 0 on the outside's paint)
		for j: int in [0, nc]:
			var rows2 := []
			for i in nr + 1:
				rows2.append([outs[i][j], ins[i][j]])
			var nb: int = 1 if j == 0 else nc - 1
			var away: Vector3 = ((outs[nr / 2][j] as Vector3) - (outs[nr / 2][nb] as Vector3)).normalized()
			_sheet(b, rows2, func(_q: Vector3) -> Vector3: return away, func(i: int, _j: int) -> Vector2: return Vector2(0.0, float(i) / nr))
		_sheet(b, [outs[nr], ins[nr]], func(_q: Vector3) -> Vector3: return Vector3.DOWN, func(_i: int, _j: int) -> Vector2: return Vector2(0.2, 1.0))
		# a gold button where the tail meets the belt
		var bp := _tp(BELT_Y - 0.038, PI * 0.5 - (PI - 0.42) * s, 0.02)
		b.use(["hips"])
		_ball(b, bp, 0.0085, Vector3(1, 1, 0.7))
		b.use(_tail_weights)
	b.use(M.rule())


# A grid (rows x cols, not wrapped) wound to face out(p), its UVs from uvf(row, col).
static func _sheet(b, rows: Array, out: Callable, uvf: Callable) -> void:
	var base: int = b.v.size()
	IH.grid_fixed(b, rows, out, false)
	var nc: int = rows[0].size()
	for i in rows.size():
		for j in nc:
			b.uv[base + i * nc + j] = uvf.call(i, j)


# ---------------- the hands: fists round the tuba and the mace ----------------

# The idle pose's grip and pole frame for a hand: [grip (rest), pole direction (rest), idle->rest transform,
# grip (idle), up, out, front (idle)].
static func grip_frame(side: float) -> Array:
	var key := "gf_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bone := "hand.l" if side > 0.0 else "hand.r"
	var idle: Transform3D = IDLE_HAND_L if side > 0.0 else IDLE_HAND_R
	var to_rest := K.rest(bone) * idle.affine_inverse()
	var grip: Vector3 = GRIP_L if side > 0.0 else GRIP_R
	var gi := to_rest.affine_inverse() * grip
	var tilt: Vector2 = TUBA_TILT if side > 0.0 else MACE_TILT
	var up := Vector3(sin(tilt.x) * side, cos(tilt.x) * cos(tilt.y), sin(tilt.y)).normalized()
	var fr := (Vector3.BACK - up * up.z).normalized()
	var outv := up.cross(fr).normalized() * side
	var dax := (to_rest.basis * up).normalized()
	var out := [grip, dax, to_rest, gi, up, outv, fr]
	_cache[key] = out
	return out


static func _hands_mesh() -> ArrayMesh:
	if _cache.has("hands"):
		return _cache["hands"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		var sd := "l" if side > 0.0 else "r"
		# the wrist, out of the cuff
		b.use(M.rule())
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_SKIN)
		var rings := []
		for i in 6:
			var x := lerpf(0.9, 1.0, float(i) / 5.0)
			var c := IH.bulk(M.arm_center(side, x))
			var r := lerpf(0.0275, 0.03, float(i) / 5.0)
			var ring := []
			for j in 14:
				var a := TAU * j / 14.0
				ring.append(c + Vector3(0, cos(a) * r * 0.9, sin(a) * r * 1.1))
			rings.append(ring)
		b.tube(rings, false)
		# the palm, its back rounded
		b.use(["wrist." + sd, "hand." + sd])
		var z0 := K.curve(M.ARM_ZS, 1.0)
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_SKIN)
		IH.blob_fixed(b, Vector3(1.038 * side, M.ARM_Y - 0.004, z0), 8, 14, func(d: Vector3) -> Vector3:
			return d * Vector3(0.05, 0.026 if d.y > 0.0 else 0.022, 0.038))
		# four thin fingers stacked along the pole, each wrapped round it, the claws showing; the thumb over them
		var gf := grip_frame(side)
		var grip: Vector3 = gf[0]
		var dax: Vector3 = gf[1]
		var pr := TUBA_R * TUBA_K + 0.004 if side > 0.0 else MACE_R + 0.002
		var palm := Vector3(1.03 * side, M.ARM_Y + 0.01, z0)
		var d0 := (palm - grip) - dax * (palm - grip).dot(dax)
		d0 = d0.normalized()
		var d1 := dax.cross(d0)
		for f in 4:
			var c := grip + dax * lerpf(0.026, -0.03, f / 3.0)
			var pts := []
			var rr := pr + 0.0105
			for k in 8:
				var th := lerpf(-0.35, 4.6, float(k) / 7.0)
				pts.append(c + (d0 * cos(th) + d1 * sin(th)) * rr * (1.0 + 0.25 * smoothstep(0.3, 0.0, th + 0.35)))
			_finger(b, pts, 0.0098 if f < 3 else 0.0088)
		var tc := grip + dax * 0.047
		var tp := []
		for k in 6:
			var th := lerpf(0.3, -2.4, float(k) / 5.0)
			tp.append(tc + (d0 * cos(th) + d1 * sin(th)) * (pr + 0.011))
		_finger(b, tp, 0.0108)
	_cache["hands"] = b.commit()
	return _cache["hands"]


# A thin red finger along the points, a little black pointed nail on its end.
static func _finger(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 10)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_SKIN)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.18 * t) * (1.0 + 0.08 * g(t - 0.45, 0.08) + 0.06 * g(t - 0.75, 0.07)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	var claw := K.spline([last - dir * r * 0.6, last + dir * r * 1.2, last + dir * r * 2.1], 6)
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_CLAW)
	b.round_tube(claw, Vector3.UP, 7, func(t: float) -> float: return r * 0.78 * (1.0 - t * 0.95))


# ---------------- the tuba (a tiny upright tuba, rigid on hand.l) ----------------

# A surface of revolution round `axis` from `c`: prof [r, h] rows (closed loops of `n`), facing out (or in, toward the
# axis). UV.y along the profile.
static func _revolve(b, c: Vector3, axis: Vector3, side0: Vector3, prof: Array, n: int, inward := false) -> void:
	var side := (side0 - axis * side0.dot(axis)).normalized()
	var w := axis.cross(side).normalized()
	var rows := []
	for pr: Vector2 in prof:
		var row := []
		for k in n:
			var a := TAU * k / n
			row.append(c + axis * pr.y + (side * cos(a) + w * sin(a)) * pr.x)
		rows.append(row)
	var base: int = b.v.size()
	IH.grid_fixed(b, rows, func(p: Vector3) -> Vector3:
		var q := p - c
		var rad := q - axis * q.dot(axis)
		return -rad if inward else rad, true)
	for i in rows.size():
		for k in n:
			b.uv[base + i * n + k] = Vector2(float(k) / n, float(i) / maxf(rows.size() - 1, 1))


# A brass tube along points (idle space, then carried to rest by `T`), radius r(t).
static func _pipe(b, T: Transform3D, pts: Array, r: float, n := 10, sides := 10, caps := false, a := 1.0) -> void:
	var rest := []
	for p: Vector3 in pts:
		rest.append(T * p)
	var path := K.spline(rest, n) if rest.size() > 2 else rest
	b.group()
	b.paint(Color(1, 1, 1, a), IH.P_BRASS)
	b.round_tube(path, Vector3.UP, sides, func(_t: float) -> float: return r, caps)


static func _tuba_mesh() -> ArrayMesh:
	if _cache.has("tuba"):
		return _cache["tuba"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	var gf := grip_frame(1.0)
	var T: Transform3D = gf[2]
	var G: Vector3 = gf[3]
	var U: Vector3 = gf[4]
	var O: Vector3 = gf[5]
	var F: Vector3 = gf[6]
	var Ur := (T.basis * U).normalized()
	var Or := (T.basis * O).normalized()
	var Gr := T * G
	# (idle space: f forward, u up, o out from his side, from the grip)
	var P := func(f: float, u: float, o: float) -> Vector3: return G + F * f + U * u + O * o
	var R := func(p: Vector3) -> Vector3: return T * p
	# the bell's stem through his fist, straight up
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_BRASS)
	_revolve(b, Gr, Ur, Or, [Vector2(0.024, -0.21), Vector2(TUBA_R, -0.06), Vector2(TUBA_R, 0.0), Vector2(0.022, 0.08), Vector2(0.025, 0.152)], 16)
	# the bell: turned up and forward, out past his shoulder, flaring wide, its rim rolled; its inside
	var A := (T.basis * (U + F * 0.5 + O * 0.22)).normalized()
	var bc: Vector3 = R.call(P.call(0.0, 0.15, 0.0))
	var bell := func(h: float) -> float: return 0.025 + 0.042 * pow(h / 0.34, 1.25) + 0.05 * pow(h / 0.34, 4.0)
	var outer := []
	for i in 16:
		var h := 0.34 * float(i) / 15.0
		outer.append(Vector2(bell.call(h), h))
	for e: Vector2 in [Vector2(0.1195, 0.3425), Vector2(0.1175, 0.3465), Vector2(0.1125, 0.3445)]:
		outer.append(e)
	b.group()
	_revolve(b, bc, A, Or, outer, 18, false)
	var inner := []
	for i in 8:
		var h := lerpf(0.3435, 0.14, float(i) / 7.0)
		inner.append(Vector2(float(bell.call(h)) - 0.0045, h))
	b.group()
	_revolve(b, bc, A, Or, inner, 18, true)
	# a ferrule over the stem's bend into the bell, and one at its foot
	var mid := (Ur + A).normalized()
	b.group()
	_revolve(b, bc, mid, Or, [Vector2(0.0245, -0.01), Vector2(0.0285, -0.006), Vector2(0.0285, 0.006), Vector2(0.0245, 0.01)], 16)
	b.group()
	_revolve(b, Gr, Ur, Or, [Vector2(0.0235, -0.192), Vector2(0.0272, -0.186), Vector2(0.0272, -0.174), Vector2(0.0232, -0.168)], 16)
	# the bottom bow, round under and up the front branch into the first valve
	_pipe(b, T, [P.call(0.0, -0.2, 0.0), P.call(0.0, -0.25, 0.0), P.call(0.027, -0.285, 0.0), P.call(0.07, -0.296, 0.0),
			P.call(0.106, -0.272, 0.0), P.call(0.117, -0.22, 0.0), P.call(0.115, -0.13, 0.0), P.call(0.115, -0.062, 0.0)], 0.0245, 18, 10)
	# three upright piston valves in a row along the front, silver stems and pearl buttons on top; a slide off each
	for v in 3:
		var vc: Vector3 = P.call(0.115 + 0.033 * v, 0.0, 0.0)
		var vr: Vector3 = R.call(vc)
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_BRASS)
		_revolve(b, vr, Ur, Or, [Vector2(0.0, -0.058), Vector2(0.0145, -0.056), Vector2(0.0158, -0.05), Vector2(0.0146, -0.044),
				Vector2(0.0146, 0.034), Vector2(0.0164, 0.039), Vector2(0.0164, 0.047), Vector2(0.0, 0.05)], 12)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), IH.P_BRASS)
		_revolve(b, vr, Ur, Or, [Vector2(0.0036, 0.048), Vector2(0.0036, 0.07), Vector2(0.0, 0.071)], 6)
		b.group()
		b.paint(Color(1, 1, 1, 0.25), IH.P_BRASS)
		_revolve(b, vr, Ur, Or, [Vector2(0.0, 0.067), Vector2(0.0118, 0.069), Vector2(0.0124, 0.074), Vector2(0.0, 0.078)], 10)
		var s0 := vc + U * -0.018
		_pipe(b, T, [s0, s0 + O * 0.032, s0 + O * 0.045 + U * -0.013, s0 + O * 0.032 + U * -0.027, s0 + U * -0.027], 0.0062, 10, 7)
	# the coils: the main tuning slide, a big oval wrapped round the body outside, and a smaller wrap inside it
	var loop := [P.call(0.181, 0.02, 0.014)]
	for k in 13:
		var a := lerpf(-0.2, TAU - 0.75, float(k) / 12.0)
		loop.append(P.call(0.065 + cos(a) * 0.105, -0.11 + sin(a) * 0.175, 0.076))
	loop.append(P.call(0.148, -0.03, 0.03))
	_pipe(b, T, loop, 0.0205, 26, 10)
	var wrap := [P.call(0.148, -0.03, -0.014)]
	for k in 11:
		var a := lerpf(0.3, TAU - 0.6, float(k) / 10.0)
		wrap.append(P.call(0.068 + cos(a) * 0.072, -0.13 + sin(a) * 0.125, -0.044))
	wrap.append(P.call(0.115, -0.04, -0.014))
	_pipe(b, T, wrap, 0.017, 20, 9)
	# the leadpipe from the first valve, curling up toward him, a silver mouthpiece on its end
	var lp := [P.call(0.115, 0.02, -0.014), P.call(0.1, 0.05, -0.046), P.call(0.082, 0.098, -0.062), P.call(0.072, 0.135, -0.066)]
	_pipe(b, T, lp, 0.0065, 12, 7)
	var mp: Vector3 = R.call(lp[3])
	var md := (T.basis * ((lp[3] as Vector3) - (lp[2] as Vector3))).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 0.5), IH.P_BRASS)
	_revolve(b, mp, md, Or, [Vector2(0.0052, -0.004), Vector2(0.0052, 0.012), Vector2(0.0105, 0.023), Vector2(0.0122, 0.027),
			Vector2(0.0, 0.026)], 10)
	# a brace from the stem to the valves
	_pipe(b, T, [P.call(0.0, 0.04, 0.0), P.call(0.1, 0.03, 0.0)], 0.0032, 1, 6)
	for i in b.v.size():
		b.v[i] = Gr + (b.v[i] - Gr) * TUBA_K
	_cache["tuba"] = b.commit_rigid()
	return _cache["tuba"]


# ---------------- the mace (a drum major's, rigid on hand.r) ----------------

static func _mace_mesh() -> ArrayMesh:
	if _cache.has("mace"):
		return _cache["mace"]
	var b := K.Bag.new()
	b.use(["hand.r"])
	var gf := grip_frame(-1.0)
	var T: Transform3D = gf[2]
	var G: Vector3 = gf[3]
	var U: Vector3 = gf[4]
	var O: Vector3 = gf[5]
	var Ur := (T.basis * U).normalized()
	var Or := (T.basis * O).normalized()
	var Gr := T * G
	var lo := -0.36
	var hi := 0.5
	# the shaft: black lacquer
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_BOOT)
	_revolve(b, Gr, Ur, Or, [Vector2(0.0, lo + 0.03), Vector2(MACE_R, lo + 0.03), Vector2(MACE_R, hi - 0.02), Vector2(0.0, hi - 0.02)], 12)
	# the gold cord wound round it
	var sp := []
	var turns := 7.0
	var w := Ur.cross(Or).normalized()
	for k in 58:
		var t := float(k) / 57.0
		var h := lerpf(lo + 0.06, hi - 0.05, t)
		var a := TAU * turns * t
		if h > -0.06 and h < 0.06:
			continue
		sp.append([Gr + Ur * h + (Or * cos(a) + w * sin(a)) * (MACE_R + 0.0012), h])
	# (two runs, below and above his fist)
	for part in [sp.filter(func(e): return float(e[1]) < 0.0), sp.filter(func(e): return float(e[1]) > 0.0)]:
		var pts := []
		for e in part:
			pts.append(e[0])
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_BRAID)
		b.round_tube(pts, Ur, 5, func(_t: float) -> float: return 0.0026, true)
	# the ferrule: a gold point at the foot
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_GOLD)
	_revolve(b, Gr, Ur, Or, [Vector2(0.0, lo - 0.035), Vector2(0.004, lo - 0.03), Vector2(0.0135, lo + 0.0), Vector2(0.014, lo + 0.03),
			Vector2(0.012, lo + 0.04), Vector2(0.0, lo + 0.04)], 14)
	# the head: a collar, a gold orb, a little crown of points round its top, and two small horns
	b.group()
	_revolve(b, Gr, Ur, Or, [Vector2(0.0, hi - 0.04), Vector2(0.013, hi - 0.04), Vector2(0.019, hi - 0.02), Vector2(0.016, hi),
			Vector2(0.021, hi + 0.008), Vector2(0.0, hi + 0.012)], 16)
	var oc := Gr + Ur * (hi + 0.052)
	_ball(b, oc, 0.046)
	var band := []
	for k in 41:
		var a := TAU * k / 40.0
		band.append(oc + (Or * cos(a) + w * sin(a)) * 0.0465)
	_cord(b, band, 0.0035, 60)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var dir := (Or * cos(a) + w * sin(a))
		var p0 := oc + Ur * 0.034 + dir * 0.028
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_GOLD)
		b.round_tube(K.spline([p0, p0 + Ur * 0.016 + dir * 0.004, p0 + Ur * 0.03 + dir * 0.006], 5), dir, 6, func(t: float) -> float:
			return 0.007 * (1.0 - 0.9 * t), true)
	_ball(b, oc + Ur * 0.047, 0.0085)
	for s: float in [-1.0, 1.0]:
		var hr := oc + Or * (0.04 * s) + Ur * 0.012
		var hp := [hr, hr + Or * (0.018 * s) + Ur * 0.012, hr + Or * (0.026 * s) + Ur * 0.034, hr + Or * (0.02 * s) + Ur * 0.05]
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_HORN)
		b.round_tube(K.spline(hp, 10), Or, 8, func(t: float) -> float: return 0.0105 * (1.0 - 0.92 * t), true)
	_cache["mace"] = b.commit_rigid()
	return _cache["mace"]


# ---------------- the legs: trousers and boots ----------------

const BOOT_TOP := 0.36
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), IH.P_BLACK)
		# (the tops of the legs drawn in under the trousers' seat and front, so the one surface there is the body's and no
		# edge shows where a leg would come out of it)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, BOOT_TOP - 0.03):
			var ring := []
			for j in 18:
				ring.append(M.leg_point(side, y, TAU * j / 18.0, -0.022 * smoothstep(0.965, 1.06, y)))
			rings.append(ring)
		b.tube(rings, false)
	var n := b.v.size()
	for side: float in [-1.0, 1.0]:
		_boot(b, side)
	_cache["legs"] = IH.bulked(b, n)
	return _cache["legs"]


# A black patent boot: the shaft up the calf to a turned-down cuff trimmed in gold, the foot running out to a long
# pointed toe that curls up and back over itself, a little gold ball on its tip.
static func _boot(b, side: float) -> void:
	var rings := []
	var ys := [BOOT_TOP + 0.026, BOOT_TOP + 0.02, BOOT_TOP, BOOT_TOP - 0.04, 0.26, 0.2, 0.16, 0.12, 0.09]
	for i in ys.size():
		var y: float = ys[i]
		var add := 0.011 + 0.01 * smoothstep(BOOT_TOP - 0.03, BOOT_TOP + 0.02, y)
		var ring := []
		for j in 18:
			ring.append(_lp(side, y, TAU * j / 18.0, add))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_BOOT)
	b.tube(rings, false)
	# the cuff's gold edge
	var crs := []
	for j in 37:
		crs.append(_lp(side, BOOT_TOP + 0.022, TAU * j / 36.0, 0.022))
	_cord(b, crs, 0.0045, 40)
	# the foot
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.07, -0.085), Vector3(x, 0.072, -0.03), Vector3(x, 0.058, 0.05), Vector3(x, 0.04, 0.12),
			Vector3(x, 0.036, 0.18), Vector3(x, 0.05, 0.235), Vector3(x, 0.085, 0.262), Vector3(x, 0.115, 0.25), Vector3(x, 0.122, 0.225)], 40)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_BOOT)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.04 * (1.0 - 0.1 * smoothstep(0.0, 0.25, t)) * (1.0 - smoothstep(0.32, 0.98, t) * 0.92) + 0.0018
		var hh := lerpf(0.07, 0.03, smoothstep(0.1, 0.45, t)) * (1.0 - smoothstep(0.45, 0.98, t) * 0.85) + 0.0018
		hh *= lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.08, t)))
		w *= lerpf(0.8, 1.0, sqrt(smoothstep(0.0, 0.08, t)))
		var a := TAU * j / 14.0
		var yy := sin(a) * hh
		if t < 0.5:
			yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		return Vector2(cos(a) * w, yy), true)
	var tip: Vector3 = path[cnt - 1]
	var td: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	_ball(b, tip + td * 0.004, 0.0105)
	# a heel
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_BOOT)
	IH.blob_fixed(b, Vector3(x, 0.02, -0.07), 6, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.032, 0.02, 0.03))


# ---------------- the tail ----------------

# Out of the vent between his coat tails, down behind him and out to his right (never down between his legs), the end
# curling up beside his hip like a question mark, an arrowhead on the tip. On the hips; it swishes in the shader.
const TAIL := [Vector3(0.0, 1.12, -0.09), Vector3(0.0, 1.06, -0.18), Vector3(-0.03, 0.95, -0.26), Vector3(-0.1, 0.84, -0.32),
		Vector3(-0.2, 0.78, -0.36), Vector3(-0.29, 0.8, -0.38), Vector3(-0.34, 0.88, -0.38), Vector3(-0.35, 0.97, -0.36)]
static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(["hips"])
	var path := K.spline(TAIL, 34)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_TAIL)
	b.round_tube(path, Vector3(1.0, 1.0, -1.0).normalized(), 10, func(t: float) -> float: return lerpf(0.022, 0.009, pow(t, 0.8)), true)
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 4] as Vector3)).normalized()
	var flat := dir.cross(Vector3.BACK).normalized()
	var spade := []
	for s in 5:
		spade.append(tip + dir * (-0.008 + 0.075 * s / 4.0))
	var sc := K.spline(spade, 14)
	var sn := sc.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), IH.P_TAIL)
	b.sweep(sc, flat, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (sn - 1)
		var a := TAU * j / 10.0
		var wv := lerpf(0.009, 0.036, smoothstep(0.0, 0.25, t)) * (1.0 - smoothstep(0.25, 1.0, t)) + 0.001
		wv = maxf(wv, 0.009 * (1.0 - t))
		var th := 0.008 * (1.0 - 0.7 * t) + 0.0015
		return Vector2(cos(a) * wv, sin(a) * th), true)
	_cache["tail"] = b.commit()
	return _cache["tail"]


# ---------------- his crown: the shako ----------------

# Any demon can wear it: built for his head and fitted to whatever head the hull describes (scaled to its width, set
# on its top), as the gargoyle's horns are.
static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "ImpShako"
	var mi := MeshInstance3D.new()
	mi.name = "Shako"
	mi.mesh = IH.hat_mesh()
	mi.material_override = IH.material()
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


# ---------------- wings: small red bat wings ----------------

const WING_ROOT := Vector3(0.075, 1.71, -0.125)
const WING_SCALE := 0.56

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# demon_wings.gd's materials, the membrane a brighter red to go with his skin.
static func wing_materials() -> Array:
	if _cache.has("wing_mats"):
		return _cache["wing_mats"]
	var base: Array = DemonWings.materials()
	var skin := ShaderMaterial.new()
	skin.shader = (base[0] as ShaderMaterial).shader
	skin.set_shader_parameter("skin_col", Color("#a8201c"))
	skin.set_shader_parameter("edge_col", Color("#3c0608"))
	skin.set_shader_parameter("vein_col", Color("#5a0a0c"))
	skin.set_shader_parameter("through_col", Color("#ff4a1c"))
	_cache["wing_mats"] = [skin, base[1]]
	return _cache["wing_mats"]
