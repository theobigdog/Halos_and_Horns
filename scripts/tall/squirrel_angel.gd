# The Squirrel Angel, "The Great Equalizer" (DJ Sqrltail_ until Dec 30; angel; the Squirrel Angel / Skunk Demon pair, Dec 10: Ted's "A squirrel angel and
# a matching skunk demon for mr squirrel tail and his wife"). A tribute to a friend who DJs, by theme and props only: an
# ORIGINAL anthropomorphic red squirrel, never anyone's likeness.
#   - (Dec 13, the note with its picture: "share the same upper body model as winter, amari, rowan") he is on the SHARED
#     men's figure (tall_figure_m.gd, M; Characters.TALL_FIGURE "man"), and his pieces follow its rules so they mix with
#     every other man's: his upper is the whole torso from the crotch up (the joggers' hips drawn on its own surface
#     below HIP_TOP, the tee above, fur at the neck), his shirt, his furred arms and hands; his lower is his legs from
#     M.LEG_TOP down, his feet and his tail. Another man's head goes into his torso's neck sheath, his head's neck into
#     another man's;
#   - russet fur, cream from the chin down the throat, furry hands with small dark claws, long squirrel feet with four
#     toes;
#   - (Dec 15, Ted: "I want him wearing something more reminiscent of a House DJ") a soft white tee with a print (a
#     black record with a Dutch-orange label over a row of equalizer bars in the halo's spectrum) and a ribbed crew neck,
#     under an open short-sleeved camp shirt in black with a scatter of small Dutch-orange records, hanging loose to the
#     hips (a camp collar lying open, a placket and buttons, a pocket stitched in orange); charcoal fleece joggers with a
#     fine orange piping down the outside seams, cargo pockets and ribbed ankle cuffs (his bare furry feet below). All
#     drawn in the head file's shader (P_CLOTH). (The gold lame tracksuit of Dec 13 is gone.)
#   - orange DJ headphones round his neck (black band, Dutch-orange cups, silver rims), resting on the collar;
#   - (Dec 17) while his full-set aura shows, the equalizer bars printed on his tee bounce to its beat (EqLive, near the
#     end: a copy of his material swapped in only then; with no aura nothing changes);
#   - a huge fluffy tail out of the joggers' back under the shirt's hem, down and up behind him in a tall S, tufted
#     all over (locks round a lobed shell), on helper bones of its own (Sway);
#   - (Dec 15) his own wings, squirrel_angel_wings.gd: swept-back charcoal feathers going Dutch orange at the tips, an LED
#     strip in the halo's spectrum along the leading edge (the gold wings he wore before are kept for a future angel:
#     scripts/tall/archive/gold_shimmer_wings.gd);
#   - his head (bigger since Dec 13, its skull rebuilt longer and oval on Dec 15) and glasses: squirrel_angel_head.gd;
#     his crown, the Equalizer halo: eq_halo.gd (its bars in spectrum colours since Dec 15; the acorn halo he wore
#     before is its own crown now: squirrel_angel_acorn.gd).
# Model space at rest (tall_kit.gd), skinned by the Bag; one material (the head file's) for all of him but the
# lenses, the wings and the crown.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const SH = preload("res://scripts/tall/squirrel_angel_head.gd")
const HH = preload("res://scripts/tall/hellhound_head.gd")
const EQ = preload("res://scripts/tall/eq_halo.gd")
const WINGS = preload("res://scripts/tall/squirrel_angel_wings.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")

const NAME := "SquirrelAngel"
const LABEL := "The Great Equalizer"
const ROLE := "angel"
const CROWN := "eq_halo"
const CROWN_LABEL := "Equalizer"
const PALETTE := SH.PALETTE

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := SH.material(skin_hex)
	match slot:
		"head":
			SH.add(sk, m)
		"upper":
			K.put(sk, "SquirrelAngel_Body", _upper_mesh(), m)
			K.put(sk, "SquirrelAngel_Jacket", _jacket_mesh(), m)
			K.put(sk, "SquirrelAngel_Gear", _gear_mesh(), m)
			if sk.get_node_or_null("SquirrelAngelEq") == null:
				var eq := EqLive.new()   # (his tee's bars bounce while his aura shows: see EqLive)
				eq.name = "SquirrelAngelEq"
				sk.add_child(eq)
		"lower":
			K.put(sk, "SquirrelAngel_Legs", _lower_mesh(), m)
			K.put(sk, "SquirrelAngel_Tail", Sway.remapped(_tail_mesh(), sk, tail), m)
			if tail and sk.get_node_or_null("SquirrelAngelSway") == null:
				var s := Sway.new()
				s.name = "SquirrelAngelSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return SH.hull()


# How much further back than his hull says a disc behind the head has to stand (Characters.tilt_crown), in meters: his neck's
# fur.
static func crown_behind() -> float:
	return 0.014


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _at(p: Vector3) -> Callable:
	var w: Dictionary = M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


static func _const_w(w: Dictionary) -> Callable:
	return func(_p: Vector3) -> Dictionary: return w


static func torso_out(y: float, a: float, d: float) -> Vector3:
	return M.torso_out(y, a, d, 0.0)


static func torso_nrm(y: float, a: float) -> Vector3:
	return (M.torso_out(y, a, 0.02, 0.0) - M.torso_out(y, a, 0.0, 0.0)).normalized()


# A strap along points on him ([point, its outward normal] each): a flat band `w` wide and `t` thick, edges rounded.
# UV.x round its section, UV2.x metres along it. closed: the last point joins the first.
static func _strap(b, pts: Array, w: float, t: float, part: float, closed := false) -> void:
	var rings := []
	var u2 := []
	var along := 0.0
	var cnt := pts.size()
	for i in cnt + (1 if closed else 0):
		var e: Array = pts[i % cnt]
		var p: Vector3 = e[0]
		var nrm: Vector3 = e[1]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt][0] if (closed or i > 0) else p
		var nxt: Vector3 = pts[(i + 1) % cnt][0] if (closed or i < cnt - 1) else p
		var tg := (nxt - prev).normalized()
		var across := tg.cross(nrm).normalized()
		var up := across.cross(tg).normalized()
		if up.dot(nrm) < 0.0:
			up = -up
		if i > 0:
			along += p.distance_to(pts[(i - 1) % cnt][0])
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			var ca := cos(a)
			var sa := sin(a)
			var sx := signf(ca) * pow(absf(ca), 0.35)
			var sy := signf(sa) * pow(absf(sa), 0.35)
			ring.append(p + across * sx * w * 0.5 + up * (t * 0.5 + sy * t * 0.5))
		rings.append(ring)
		u2.append(Vector2(along, 0.0))
	b.group()
	b.paint(Color(0, 0, 0, 1), part)
	b.tube(rings, not closed, u2)


# A lathe round axis `ax` from `c`: [[radius, height along ax]] rings, capped.
static func _lathe(b, c: Vector3, ax: Vector3, prof: Array, segs: int, part: float) -> void:
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u).normalized()
	var rings := []
	for e in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + ax * float(e[1]) + (u * cos(a) + v * sin(a)) * maxf(float(e[0]), 0.0005))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), part)
	b.tube(rings, true)



# ---------------- the upper body: the torso (joggers' hips, the tee, fur at the neck), arms, hands ----------------
# (Dec 15, Ted: "I want him wearing something more reminiscent of a House DJ, so his clothing should get a rework as
# well") the gold lame tracksuit is gone. Now: a soft grey-white tee with a print on its chest (a black record with a
# Dutch-orange label over a row of little equalizer bars in the halo's spectrum), under an open short-sleeved camp shirt
# in black with a scatter of small orange records, hanging loose to the hips; charcoal joggers with an orange piping
# down the outside seams and ribbed ankle cuffs (lower). The headphones stay round his neck.

const HIP_TOP := 1.2          # the joggers' hips (the torso's own surface) up to here, under the tee's hem
const TEE_TOP := 1.915        # the tee on the torso's own surface from HIP_TOP up to here (round the neck), fur above

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the joggers' seat and hips (bridge 1: fitted cloth), the piping down each side (a = 0 his left, PI his right)
	b.group()
	b.paint(Color(1, 0, 0, 0.6), SH.P_CLOTH)
	var base: int = b.v.size()
	M.torso(b, 40, 1.0, 0.0, M.CROTCH_Y, HIP_TOP, true)
	_seam_col(b, base, 40, M.torso_ys(M.CROTCH_Y, HIP_TOP, true).size(), [10, 30])
	# the tee, on the torso's own surface (the shirt covers its sides)
	b.group()
	b.paint(Color(1, 0, 0, 0.2), SH.P_CLOTH)
	M.torso(b, 40, 1.0, 0.0, HIP_TOP, TEE_TOP, false)
	# his fur from the tee's neck up into the neck's sheath
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	M.torso(b, 40, 1.0, 0.0, TEE_TOP, M.TOP_Y)
	# the tee's hem, loose over the joggers' waist, and its ribbed crew neck round his neck
	_tee_hem(b)
	_tee_collar(b)
	for side: float in [-1.0, 1.0]:
		# his furred arm from the shoulder (the shirt's short sleeve over its top), the hand
		b.group()
		b.paint(Color(0, 0, 0, 1), SH.P_FUR)
		M.arm_tube(b, side, M.ARM_X0, 0.985, 0.0, 16, false)
		_hand(b, side)
	_cache["upper"] = HH.finish(M.true_normals(b, b.commit()))
	return _cache["upper"]


# The tee's hem: a turned band standing a little off the joggers' waist, all the way round.
static func _tee_hem(b) -> void:
	var rings := []
	for e in [[HIP_TOP - 0.018, 0.0005], [HIP_TOP - 0.014, 0.0052], [HIP_TOP + 0.004, 0.0062], [HIP_TOP + 0.012, 0.0038],
			[HIP_TOP + 0.014, 0.0004]]:
		var ring := []
		for j in 72:
			ring.append(M.torso_out(float(e[0]), TAU * j / 72.0 - PI * 0.5, float(e[1]), 1.0))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 0, 0, 0.2), SH.P_CLOTH)
	b.tube(rings, false)


# The crew neck: a ribbed band hugging the neck (his own thick neck: on a slimmer man's it stands a little loose),
# its foot down in the tee.
static func _tee_collar(b) -> void:
	var rings := []
	for e in [[1.872, -0.004], [1.876, 0.0035], [1.905, 0.0055], [1.913, 0.0035], [1.912, -0.0015]]:
		var y := float(e[0])
		var r := HH.neck_r(y) + float(e[1])
		var ring := []
		for j in 48:
			var a := TAU * j / 48.0 - PI * 0.5
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y)))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 0.5, 70.0 / 400.0, 0.4), SH.P_CLOTH)
	b.tube(rings, false)


# Give every ring of a tube (base, n a ring, `rings` of them) COLOR.r = its arc distance from the nearest of the
# columns `seams`, x STRIPE_K; anything after the rings (caps) gets 1. The other channels stay as painted.
static func _seam_col(b, base: int, n: int, rings: int, seams: Array) -> void:
	for i in rings:
		var o := base + i * n
		var best := PackedFloat32Array()
		best.resize(n)
		best.fill(INF)
		for j0: int in seams:
			for dirn: int in [1, -1]:
				var acc := 0.0
				var prev := j0
				best[j0] = 0.0
				for k in range(1, n):
					var j := posmod(j0 + k * dirn, n)
					acc += b.v[o + prev].distance_to(b.v[o + j])
					best[j] = minf(best[j], acc)
					prev = j
		for j in n:
			var c: Color = b.col[o + j]
			c.r = minf(best[j] * SH.STRIPE_K, 1.0)
			b.col[o + j] = c
	for k in range(base + rings * n, b.v.size()):
		var c: Color = b.col[k]
		c.r = 1.0
		b.col[k] = c


# ---------------- the shirt: an open short-sleeved camp shirt, hanging loose ----------------

const HEM_Y := 1.125          # the shirt's hem (straight, untucked, over the joggers' hips)
const V_TOP := 1.8            # its front edges run up to here, then the collar takes over
const EDGE_X0 := 0.062        # half the gap between its open fronts at the hem ...
const EDGE_X1 := 0.078        # ... and at V_TOP
const NECK_JY := 1.89         # the neckline round his sides and back
const SLEEVE_END := 0.52      # (x along the arm: the elbow is at 0.63)
const ROWS_S := 22
const COLS_S := 26

# How far the shirt stands off him at (y, a): loose over his belly, closer over his shoulders.
static func jd(y: float, a: float) -> float:
	var s := sin(a)
	var d := 0.014 + 0.006 * smoothstep(0.1, 0.8, s) * smoothstep(1.15, 1.3, y) * smoothstep(1.78, 1.6, y) \
			+ 0.003 * smoothstep(-0.2, -0.8, s) * g(y - 1.6, 0.15)
	return d * lerpf(1.0, 0.66, smoothstep(1.78, 1.89, y))


# A point on the shirt at (y, a), `extra` further out (drawn in under the arm's roots, where the sleeves grow out).
static func jk_pt(y: float, a: float, extra := 0.0) -> Vector3:
	return M.torso_out(y, a, jd(y, a) + extra - M._root_dip(y, a) * 2.5, 1.0)


# Half the gap between the fronts at y.
static func _edge_x(y: float) -> float:
	return lerpf(EDGE_X0, EDGE_X1, smoothstep(HEM_Y, V_TOP, y))


# The angle from his front (toward his left) of the front edge at y.
static func _th_edge(y: float) -> float:
	var key := "the%d" % int(round(y * 2000.0))
	if _cache.has(key):
		return _cache[key]
	var lo := 0.0
	var hi := 1.4
	var want := _edge_x(y)
	for i in 22:
		var m := (lo + hi) * 0.5
		if absf(M.torso_th(y, m, 0.0, 1.0).x) < want:
			lo = m
		else:
			hi = m
	_cache[key] = (lo + hi) * 0.5
	return _cache[key]


# The neckline's height at s (0 the front edge .. 1 the middle of his back).
static func _top(s: float) -> float:
	return lerpf(V_TOP, NECK_JY, smoothstep(0.0, 0.32, s))


# A point on one side's panel at height y and s (0 the front edge .. 1 the middle of his back), `extra` out.
static func _sp(y: float, s: float, side: float, extra := 0.0) -> Vector3:
	var th := lerpf(_th_edge(y), PI, s)
	return jk_pt(y, PI * 0.5 - th * side, extra)


static func _row_y(y0: float, y1: float, v: float) -> float:
	return lerpf(y0, y1, 1.0 - pow(1.0 - v, 1.35))


static func _jacket_mesh() -> ArrayMesh:
	if _cache.has("jacket"):
		return _cache["jacket"]
	var b := K.Bag.new()
	b.use(M.rule())
	var ss := []
	for j in COLS_S + 1:
		ss.append(pow(float(j) / COLS_S, 1.35))
	for side: float in [-1.0, 1.0]:
		# ---- the body: one panel a side from the open front round to the middle of his back
		b.group()
		b.paint(Color(1, 0, 0, 1), SH.P_CLOTH)
		var rows := []
		for i in ROWS_S + 1:
			var row := []
			for s: float in ss:
				row.append(_sp(_row_y(HEM_Y, _top(s), float(i) / ROWS_S), s, side))
			rows.append(row)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.12 * maxf(p.y - 1.8, 0.0) * 10.0, p.z))
		# ---- the front edge's placket and the turned hem: rounded edges, so the cloth has a thickness
		var edge := []
		for k in 23:
			var y := lerpf(HEM_Y + 0.002, V_TOP, k / 22.0)
			edge.append(_sp(y, 0.0, side, 0.0018))
		b.group()
		b.paint(Color(1, 0, 0, 0.7), SH.P_CLOTH)
		b.round_tube(edge, Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0032, true)
		var hem := []
		for s: float in ss:
			hem.append(_sp(HEM_Y + 0.002, s, side, 0.0012))
		b.group()
		b.round_tube(hem, Vector3.UP, 5, func(_t: float) -> float: return 0.0026, true)
		# ---- buttons down his right front (the left front's holes are under its placket's edge: open, unseen)
		if side < 0.0:
			for y: float in [1.29, 1.42, 1.55, 1.68]:
				var c := _sp(y, 0.045, side, 0.0032)
				var n := M.torso_normal(y, PI * 0.5 + _th_edge(y), 1.0)
				b.group()
				b.paint(Color(1, 1, 1, 1), SH.P_CUP)
				b.blob(c, 5, 10, func(d: Vector3) -> Vector3:
					var t := d - n * d.dot(n)
					return t * 0.0058 + n * d.dot(n) * 0.0022)
		# ---- the short sleeve: grown out of the shirt at the arm's root, wide and straight, a turned hem
		b.group()
		b.paint(Color(1, 0, 0, 0.8), SH.P_CLOTH)
		var srings := []
		for x: float in _sleeve_xs():
			var ring := []
			for j in 24:
				ring.append(_sleeve_pt(side, x, TAU * j / 24.0))
			srings.append(ring)
		b.tube(srings, false)
		var hrings := []
		for e in [[SLEEVE_END - 0.024, 0.0], [SLEEVE_END - 0.021, 0.0028], [SLEEVE_END - 0.002, 0.0032], [SLEEVE_END, 0.0014],
				[SLEEVE_END - 0.004, -0.003]]:
			var x := float(e[0])
			var c := M.arm_center(side, x)
			var ring := []
			for j in 24:
				var p := _sleeve_pt(side, x, TAU * j / 24.0)
				ring.append(p + (p - c).normalized() * float(e[1]))
			hrings.append(ring)
		b.group()
		b.paint(Color(1, 0, 0, 0.8), SH.P_CLOTH)
		b.tube(hrings, false)
	_collar(b, ss)
	_cache["jacket"] = HH.finish(b.commit())
	return _cache["jacket"]


# The camp collar: from one front edge round the back of his neck to the other, a band standing up off the neckline
# and folded down outward over it, lying open at the front (more lean toward its ends).
const COLLAR := [[0.0016, -0.009], [0.004, 0.01], [0.0085, 0.028], [0.0118, 0.0365], [0.0085, 0.0405], [0.0035, 0.035],
		[-0.0005, 0.016], [-0.0042, -0.007]]

static func _collar(b, ss: Array) -> void:
	var bases := []    # [point on the neckline, how near a front end (0..1)]
	for side: float in [1.0, -1.0]:
		var order := ss.duplicate()
		if side < 0.0:
			order.reverse()
		for s: float in order:
			if side < 0.0 and s >= 1.0:
				continue
			bases.append([_sp(_top(s), s, side), smoothstep(0.4, 0.0, s)])
	var rings := []
	for e: Array in bases:
		var base: Vector3 = e[0]
		var ends: float = e[1]
		var o := Vector3(base.x, 0.0, base.z - M.neck_zc(base.y)).normalized()
		var lean := 0.3 + 0.95 * ends
		var ring := []
		for c in COLLAR:
			var up := float(c[1]) * (1.0 - 0.3 * ends)
			ring.append(base + o * (float(c[0]) + maxf(up, 0.0) * lean) + Vector3.UP * up * (1.0 - 0.35 * ends))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 0, 0, 0.7), SH.P_CLOTH)
	b.tube(rings, true)


# The sleeve's ring positions: close at the root and round the shoulder, then even to its hem.
static func _sleeve_xs() -> Array:
	var out := []
	var x := M.ARM_X0
	while x < SLEEVE_END - 0.026:
		out.append(x)
		var step := 0.028
		step = minf(step, lerpf(0.028, 0.005, g(x - M.ARM_X0, 0.025)))
		step = minf(step, lerpf(0.028, 0.008, g(x - 0.3, 0.07)))
		x += step
	out.append(SLEEVE_END - 0.024)
	return out


# The sleeve at x, phi (Winter's coat sleeve's way): out of the shirt at the root (the shirt's distance where each part
# of the root's foot loop lies), then a wide straight short sleeve that no longer follows the arm, flaring a little.
static func _sleeve_raw(side: float, x: float, phi: float) -> Vector3:
	var s := clampf((x - M.ARM_X0) / (M.ARM_JOIN - M.ARM_X0), 0.0, 1.0)
	var f: Array = M._foot(phi)
	var fy := float(f[4].x)
	var fa := float(f[4].y)
	var at_foot := jd(fy, fa) - M._root_dip(fy, fa) * 2.5
	var d := lerpf(at_foot, 0.012, smoothstep(0.0, 1.0, s))
	return M.arm_point(side, x, phi, d)


static func _sleeve_pt(side: float, x: float, phi: float) -> Vector3:
	var here := _sleeve_raw(side, x, phi)
	var stiff := smoothstep(0.3, 0.42, x)
	if stiff <= 0.0:
		return here
	var c := M.arm_center(side, x)
	var x0 := 0.4
	var r0 := (_sleeve_raw(side, x0, phi) - M.arm_center(side, x0)).length()
	var a := r0 + 0.01 * smoothstep(x0, SLEEVE_END, x)
	var m := (M.arm_point(side, x, phi) - c).length() + 0.014
	var r := _smaxf(a, m, 0.006)
	return here.lerp(c + (here - c).normalized() * r, stiff)


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# ---------------- gear: the headphones round his neck ----------------

const CUP_TH := 0.66      # the cups' place round his neck (from his front toward his side)
const CUP_Y := 1.852      # ... and how high on him (they rest on the shirt at the foot of its collar)

# [cushion's middle, axis (the cushion faces back along it), outward] for one side.
static func _cup_frame(side: float) -> Array:
	var a := PI * 0.5 - CUP_TH * side
	var s := jk_pt(CUP_Y, a)
	var n := M.torso_normal(CUP_Y, a, 1.0)
	var out := Vector3(n.x, 0.0, n.z).normalized()
	var ax := (n * 0.7 + Vector3.UP * 0.72).normalized()
	var c := s + n * 0.004 + Vector3.UP * 0.006 + out * 0.012
	return [c, ax, out]


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(_at(Vector3(0.0, 1.87, -0.01)))
	var tops := []
	for side: float in [-1.0, 1.0]:
		var f := _cup_frame(side)
		var c: Vector3 = f[0]
		var ax: Vector3 = f[1]
		# cushion (black), shell (orange), a silver rim and an orange cap
		_lathe(b, c, ax, [[0.03, -0.001], [0.043, 0.0], [0.048, 0.006], [0.046, 0.013]], 24, SH.P_DARK)
		_lathe(b, c, ax, [[0.044, 0.012], [0.051, 0.016], [0.051, 0.03], [0.045, 0.037]], 24, SH.P_CUP)
		_lathe(b, c, ax, [[0.046, 0.0355], [0.042, 0.04], [0.034, 0.041]], 24, SH.P_SILVER)
		_lathe(b, c, ax, [[0.035, 0.0405], [0.022, 0.0435], [0.0, 0.0445]], 24, SH.P_CUP)
		# the yoke: a silver fork from the band down to the cup's back edge (the edge toward his neck)
		var zc := M.neck_zc(1.9)
		var inward := (Vector3(0, c.y, zc) - c)
		inward = (inward - ax * inward.dot(ax)).normalized()
		tops.append(c + ax * 0.02 + inward * 0.055)
		b.group()
		b.paint(Color(1, 1, 1, 1), SH.P_SILVER)
		b.round_tube(K.spline([c + ax * 0.02 + inward * 0.049, c + ax * 0.022 + inward * 0.058], 3), ax, 6,
				func(_t: float) -> float: return 0.006)
	# the band: from each cup's yoke round the back of his neck, lying on the collar, padded, black
	var zc := M.neck_zc(1.9)
	var t0: Vector3 = tops[0]     # (his right cup's: the sides went -1, +1)
	var t1: Vector3 = tops[1]
	var a0 := atan2(t0.z - zc, t0.x)      # (his front is +z: both near PI / 2, the right one above it)
	var a1 := atan2(t1.z - zc, t1.x)
	if a1 < a0:
		a1 += TAU                          # (so from a0 up to a1 passes 3 PI / 2: round his back)
	var pts := []
	var n := 24
	for i in n + 1:
		var t := float(i) / n
		var a := lerpf(a0, a1, t)
		var back := 1.0 - absf(t - 0.5) * 2.0
		var r := lerpf(Vector2(t0.x, t0.z - zc).length(), 0.13, smoothstep(0.0, 0.35, minf(t, 1.0 - t)))
		var y := lerpf(t0.y, 1.935, smoothstep(0.0, 0.35, minf(t, 1.0 - t))) + 0.004 * back
		var p := Vector3(cos(a) * r, y, zc + sin(a) * r)
		if i == 0:
			p = t0
		elif i == n:
			p = t1
		pts.append([p, Vector3(cos(a), 0.4, sin(a)).normalized()])
	_strap(b, pts, 0.024, 0.01, SH.P_DARK)
	_cache["gear"] = HH.finish(b.commit())
	return _cache["gear"]


static func _claw(b, pts: Array, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), SH.P_CLAW)
	b.round_tube(K.spline(pts, 4), Vector3.UP, 5, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


static func _finger(b, pts: Array, r: float, claw_len: float) -> void:
	var path := K.spline(pts, 6)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	b.round_tube(path, Vector3.UP, 7, func(t: float) -> float:
		return r * (1.0 - 0.22 * t) * (1.0 + 0.1 * g(t - 0.45, 0.08) + 0.08 * g(t - 0.78, 0.07)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.7, last + dir * claw_len * 0.55 + Vector3.DOWN * claw_len * 0.1,
			last + dir * claw_len * 0.85 + Vector3.DOWN * claw_len * 0.5], r * 0.7)


# A furry hand: a slim palm, four long fingers a little curled, a thumb forward, each with a small dark claw.
static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.962, 1.072, t)
		var hw := lerpf(0.041, 0.043, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.029, 0.017, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.067 * side, y0 - 0.004, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.013, 0.016, 0.04))
	for f in 4:
		var z := z0 + lerpf(0.03, -0.03, f / 3.0)
		var len: float = [0.088, 0.098, 0.093, 0.076][f]
		var x0 := 1.062
		var spread := (z - z0) * 1.2
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.42) * side, y0 - 0.005, z0 + spread),
				Vector3((x0 + len * 0.78) * side, y0 - 0.015, z0 + spread * 1.12), Vector3((x0 + len) * side, y0 - 0.03, z0 + spread * 1.18)]
		_finger(b, pts, 0.0098 if f < 3 else 0.009, 0.02)
	var thumb := [Vector3(0.982 * side, y0 - 0.006, z0 + 0.032), Vector3(1.024 * side, y0 - 0.014, z0 + 0.056),
			Vector3(1.056 * side, y0 - 0.024, z0 + 0.063)]
	_finger(b, thumb, 0.011, 0.017)



# ---------------- the lower body: the trousers' legs, ankle cuffs, feet ----------------

# The joggers from the men's LEG_TOP (inside the hips: the hips are the upper's) down to ribbed ankle cuffs,
# a little roomy below the knee and gathered into the cuff, a cream stripe pair down each outside seam; his fur below.
const CUFF_Y := 0.158         # the ankle cuff's foot
const CUFF_TOP := 0.205       # its top
const TRACK := {"hem": CUFF_TOP - 0.006, "gather": 0.0072, "cuff_top": CUFF_TOP, "ease_top": 0.006, "ease_knee": 0.018,
		"hang": 0.078, "taper": 0.88, "stack": 0.0048, "knee": 0.0, "fold_h": 0.12}   # (no ripples behind the knee: a loose nylon leg, and the budget)

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	_trousers(b)
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	_cache["lower"] = HH.finish(b.commit())
	return _cache["lower"]


static func _trousers(b) -> void:
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the leg, down to inside the cuff (column 4 of 16 is the outside: a = PI / 2). (Dec 14) a real track-pant leg
		# now (garment_kit.gd): falling loose from the knee, bloused over the ribbed cuff in stacked folds, ripples
		# behind the knee; it was a legging
		b.group()
		b.paint(Color(1, 0, 0, 0.6), SH.P_CLOTH)
		var base: int = b.v.size()
		GK.trouser_leg(b, M, side, M.LEG_TOP, TRACK.merged({"phase": 0.6 if side > 0.0 else 2.0}), 16, false)
		_seam_col(b, base, 16, (b.v.size() - base) / 16, [4])
		# the ribbed cuff: snug round the ankle, its foot rolled under onto the fur
		var rings := []
		for e in [[CUFF_Y - 0.004, 0.0015], [CUFF_Y + 0.001, 0.0062], [CUFF_TOP - 0.003, 0.0078], [CUFF_TOP + 0.002, 0.004],
				[CUFF_TOP - 0.004, 0.001]]:
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, float(e[0]), TAU * j / 20.0, float(e[1])))
			rings.append(ring)
		b.group()
		b.paint(Color(1, 0, 46.0 / 400.0, 0.4), SH.P_CLOTH)
		b.tube(rings, false)
		# his fur from inside the cuff down to the foot
		b.group()
		b.paint(Color(0, 0, 0, 1), SH.P_FUR)
		M.leg_tube(b, side, CUFF_TOP - 0.01, M.LEG_BOT, 0.0, 20, true)


# A long squirrel foot flat on the floor, heel to toes, broadening to four toes with small dark claws.
static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	b.use(K.LEG_L if side > 0.0 else K.LEG_R)
	var path := K.spline([Vector3(x, 0.07, -0.105), Vector3(x, 0.08, -0.045), Vector3(x, 0.058, 0.06), Vector3(x, 0.04, 0.15),
			Vector3(x, 0.032, 0.195)], 14)
	var cnt := path.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), SH.P_FUR)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 14.0
		var w := lerpf(0.036, 0.05, smoothstep(0.25, 0.95, t)) - 0.012 * smoothstep(0.93, 1.0, t)
		var h := lerpf(0.062, 0.03, smoothstep(0.15, 1.0, t)) * lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.15, t)))
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		return Vector2(cos(a) * w * (1.0 - 0.3 * smoothstep(0.92, 1.0, t)), yy), true)
	for k in 4:
		var u := float(k) / 3.0 - 0.5
		var tz := 0.205 - 0.03 * absf(u) * 2.0
		var c := Vector3(x + u * 0.072 * side, 0.022, tz)
		b.group()
		b.paint(Color(0, 0, 0, 1), SH.P_FUR)
		b.blob(c, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.0145, 0.019, 0.03))
		var fwd := Vector3(u * 0.4 * side, 0.0, 1.0).normalized()
		var tip := c + fwd * 0.026 + Vector3(0, 0.004, 0)
		_claw(b, [tip - fwd * 0.006, tip + fwd * 0.012, tip + fwd * 0.02 + Vector3(0, -0.014, 0)], 0.0058)



# ---------------- the tail (its own bones: Sway) ----------------

# Out of the joggers' back under the shirt's hem, down behind him and up in a tall S, its tip curling back. Skinned to
# four bones in a chain (Sway).
const TAIL := [Vector3(0.0, 1.095, -0.1), Vector3(0.0, 1.05, -0.2), Vector3(0.0, 1.05, -0.33), Vector3(0.0, 1.13, -0.46),
		Vector3(0.0, 1.32, -0.55), Vector3(0.0, 1.58, -0.585), Vector3(0.0, 1.82, -0.57), Vector3(0.0, 2.03, -0.53),
		Vector3(0.0, 2.2, -0.53), Vector3(0.0, 2.3, -0.61), Vector3(0.0, 2.29, -0.73), Vector3(0.0, 2.2, -0.78),
		Vector3(0.0, 2.12, -0.74)]
const TAIL_SPLIT := [0.2, 0.45, 0.72]
const TAIL_N := 56


static func _tail_path() -> Array:
	if not _cache.has("tail_path"):
		_cache["tail_path"] = K.spline(TAIL, TAIL_N)
	return _cache["tail_path"]


static func _tail_r(t: float) -> float:
	return K.curve([[0.0, 0.032], [0.07, 0.05], [0.2, 0.095], [0.4, 0.13], [0.6, 0.14], [0.78, 0.125], [0.9, 0.09],
			[0.97, 0.045], [1.0, 0.01]], t)


static func _tail_weights(t: float) -> Dictionary:
	var w := {}
	var ks := []
	for s in TAIL_SPLIT:
		ks.append(smoothstep(float(s) - 0.07, float(s) + 0.07, t))
	var ws := [1.0 - ks[0], ks[0] - ks[1], ks[1] - ks[2], ks[2]]
	for i in 4:
		if ws[i] > 0.001:
			w[Sway.BONES[i][2]] = ws[i]
	return w


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 22
	var base: int = b.v.size()
	b.group()
	b.use(func(_p: Vector3) -> Dictionary: return {})
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := _tail_r(t)
		var tg: Vector3 = fr[i][2]
		for j in sides:
			var a := TAU * j / sides
			# tufts: soft ridges spiralling along it, their crests standing out (a ragged, fluffy outline)
			var x := float(j) / sides * 7.0 + t * 6.0
			var tooth := 1.0 - absf(fposmod(x, 1.0) * 2.0 - 1.0)
			var lobe := (0.26 * tooth * tooth - 0.08) * smoothstep(0.03, 0.2, t) * (1.0 - smoothstep(0.93, 1.0, t))
			var rr := r * (1.0 + lobe)
			b.paint(Color(tg.x * 0.5 + 0.5, tg.y * 0.5 + 0.5, tg.z * 0.5 + 0.5, tooth * tooth), SH.P_TAIL)
			b.add((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * rr + (fr[i][1] as Vector3) * sin(a) * rr,
					Vector2(float(j) / sides, t))
	for i in cnt - 1:
		var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var a := base + i * sides + j
			var bb := base + i * sides + j2
			var c := base + (i + 1) * sides + j2
			var d := base + (i + 1) * sides + j
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	for i in cnt:
		b.use(_const_w(_tail_weights(float(i) / (cnt - 1))))
		var ri: int = b.cur_rule
		for j in sides:
			b.wfn[base + i * sides + j] = ri
	# locks all over it, lying along it toward the tip and flaring out: the fluff
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	# (thin wisps, many, scattered: broad blades in rows read as a pinecone)
	for i in 190:
		var t := lerpf(0.08, 0.96, pow(rng.randf(), 0.85))
		var k0 := int(t * (cnt - 1))
		var r := _tail_r(t)
		var tg: Vector3 = fr[k0][2]
		b.use(_const_w(_tail_weights(t)))
		var a := rng.randf() * TAU
		var out: Vector3 = ((fr[k0][0] as Vector3) * cos(a) + (fr[k0][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[k0] as Vector3) + out * r * 0.8
		var L := r * rng.randf_range(1.0, 1.5) * (1.0 - 0.4 * smoothstep(0.85, 0.96, t))
		var dir := (tg * 0.85 + out * rng.randf_range(0.25, 0.45)).normalized()
		var side := out.cross(tg).normalized() * rng.randf_range(-0.15, 0.15)
		# (lying along it and curling back in at the tip: soft, not bristling)
		HH.lock(b, [root, root + dir * L * 0.35, root + dir * L * 0.7 + tg * L * 0.1 - out * L * 0.04 + side * L,
				root + dir * L + tg * L * 0.3 - out * L * 0.2 + side * L * 1.6],
				out, r * rng.randf_range(0.3, 0.45), r * 0.1, 0.0, SH.P_LOCK, 5, 4)
	# a crest of locks off the curled tip
	var tipi := cnt - 1
	b.use(_const_w(_tail_weights(1.0)))
	var ttg: Vector3 = fr[tipi][2]
	for k in 4:
		var a := TAU * k / 4.0
		var out: Vector3 = ((fr[tipi][0] as Vector3) * cos(a) + (fr[tipi][1] as Vector3) * sin(a)).normalized()
		var root: Vector3 = (path[tipi - 2] as Vector3)
		var dir := (ttg * 0.9 + out * 0.2).normalized()
		HH.lock(b, [root, root + dir * 0.025, root + dir * 0.045 - out * 0.004, root + dir * 0.055 - out * 0.012], out, 0.032, 0.009, 0.0, SH.P_LOCK, 6, 6)
	_cache["tail"] = HH.finish(b.commit())
	return _cache["tail"]


# What sways: the tail, on four helper bones in a chain off his hips (each at rest exactly on the hips, so without Sway
# the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot: a lazy
# sway side to side that runs up the tail, a squirrel's flick now and then, a damped spring pushed by his motion
# (streaming back as he runs, held back off his wings as he bends forward). (hellhound.gd's Sway, a squirrel's.)
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, yaw range, pitch range (+ forward), stiffness,
	#  damping, sway amplitude (radians), sway phase lag]
	const BONES := [
		["squirrel.tail0", "hips", "kneeIK.l", Vector2(-0.3, 0.3), Vector2(-0.9, 0.2), 40.0, 6.0, 0.05, 0.0],
		["squirrel.tail1", "squirrel.tail0", "kneeIK.r", Vector2(-0.35, 0.35), Vector2(-0.5, 0.3), 32.0, 5.0, 0.07, 0.7],
		["squirrel.tail2", "squirrel.tail1", "elbowIK.l", Vector2(-0.45, 0.45), Vector2(-0.5, 0.4), 26.0, 4.0, 0.09, 1.4],
		["squirrel.tail3", "squirrel.tail2", "elbowIK.r", Vector2(-0.6, 0.6), Vector2(-0.6, 0.6), 22.0, 3.2, 0.12, 2.1],
	]

	var _b := []
	var _th := []
	var _om := []
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if arr[Mesh.ARRAY_CUSTOM1] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.set_meta(key, out)
		return out

	# Where each bone turns: the tail's root, then its path at each split.
	static func pivots() -> Array:
		var path := K.spline(TAIL, TAIL_N)
		var out := [TAIL[0]]
		for s in TAIL_SPLIT:
			out.append(path[int(round(float(s) * (path.size() - 1)))])
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			var pv := pivots()
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					_b.clear()
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (pv[i] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var gx := sk.global_transform
		var gb := gx.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		var at := gx * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(gx.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		# (the hips' pitch: bent forward in a crouch the tail leans back so it stays off his back and wings)
		var bend := clampf(-(turn * Vector3.UP).z, -1.0, 1.0)
		# a flick now and then: the upper tail snaps forward and back
		var flick := pow(maxf(sin(_t * 0.85 + _ph), 0.0), 18.0) * (1.0 - run)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			var sw := float(e[7]) * (1.0 - 0.5 * run) * (sin(_t * 1.7 + _ph - float(e[8])) + 0.3 * sin(_t * 0.71 + _ph * 1.7 - float(e[8])))
			var lean := -(0.62 if i == 0 else 0.12) * run - (0.55 if i == 0 else 0.0) * maxf(bend, 0.0)
			lean += flick * (0.0 if i < 2 else 0.35) * sin(_t * 14.0)
			var push := Vector2(-al.x * 0.01, -al.z * 0.008) * (1.0 + i * 0.4)
			var lo := Vector2((e[3] as Vector2).x, (e[4] as Vector2).x)
			var hi := Vector2((e[3] as Vector2).y, (e[4] as Vector2).y)
			var aim := (Vector2(sw, lean) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[5]) * (aim - th) - float(e[6]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var bs := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - bs * piv)
			sk.set_bone_pose_rotation(bi, bs.get_rotation_quaternion())
		_known = true


# ---------------- his tee's equalizer bars, live while his aura shows ----------------
# (Ted, Dec 17: "Would it be possible to make the equalizer bars on his shirt become animated as part of his aura?")
# While his full-set aura shows (set_auras.gd: its SetAura node's Sprites are on; scripts/auras/squirrel_angel.gd), his
# body piece (SquirrelAngel_Body: the tee is on it) is drawn with a copy of his material whose shader has a few lines
# more after the bars' height (squirrel_angel_head.gd, the tee's print): the seven bars bounce like a music visualizer,
# the bass ones on the aura's beat (0.8 Hz, the acorns' hop), the treble ones on slow noise (under ~2 bounces a second),
# smoothly; only their height moves, never the light, and they stay under the record. It is his own shader drawing his
# own tee, so the bars stay on his chest however he moves. With no aura nothing changes at all: the same material as
# always (so the same look and the same Wardrobe pictures). If that line of the head file ever changes, no copy is made
# and the bars just stay still. Heights and speeds are first guesses.
class EqLive extends Node:
	const LINE := "float bh = 0.012 + 0.026 * h3(vec3(bi, 7.0, 3.0));"
	const LIVE := """
			// (live while his aura shows: squirrel_angel.gd EqLive) bass on the beat, treble on slow noise
			float eq_b = clamp(bi / 6.0, 0.0, 1.0);
			float eq_f = fract((TIME - eq_b * 0.06) / 1.25);
			float eq_k = smoothstep(0.0, 0.16, eq_f) * exp(-max(eq_f - 0.16, 0.0) * 3.2);
			float eq_lv = 0.12 + 0.55 * eq_k * (1.0 - 0.6 * eq_b) + 0.5 * n3(vec3(bi * 1.7 + 3.0, TIME * (1.2 + 0.9 * eq_b), 4.0)) * (0.45 + 0.55 * eq_b);
			bh = 0.008 + 0.036 * clamp(eq_lv, 0.0, 1.0);"""
	static var _shader: Shader = null
	static var _made := false
	static var _live := {}     # his material -> its live copy
	static var _names := []    # his shader's uniforms

	var _body: MeshInstance3D = null
	var _base: Material = null   # his body's own material (whatever it was when the aura was found)
	var _aura: Node = null
	var _tries := 0
	var _wait := 0.0

	# The live copy of material m (null if the head file's bar line isn't there). Copied value by value, never
	# Material.duplicate() (skin_cycle.gd `_copy`: that drops the vec3 colours of copy and original).
	static func live_of(m: Material) -> Material:
		if not _made:
			_made = true
			var code: String = SH._shader_code()
			if code.contains(LINE):
				_shader = Shader.new()
				_shader.code = code.replace(LINE, LINE + LIVE)
		if _shader == null or not m is ShaderMaterial:
			return null
		if not _live.has(m):
			var c := ShaderMaterial.new()
			c.shader = _shader
			c.render_priority = (m as ShaderMaterial).render_priority
			_live[m] = c
			_sync(m, c)
		return _live[m]

	static func _sync(m: ShaderMaterial, c: ShaderMaterial) -> void:
		if _names.is_empty():
			_names = m.shader.get_shader_uniform_list().map(func(u): return str(u["name"]))
		for n in _names:
			var v = m.get_shader_parameter(n)
			if v != null and c.get_shader_parameter(n) != v:
				c.set_shader_parameter(n, v)

	func _process(delta: float) -> void:
		if not is_instance_valid(_aura):
			_aura = null
			_wait -= delta
			if _wait > 0.0:
				return
			_wait = 0.5
			_aura = _find()
			if _aura == null:
				_tries += 1
				if _tries > 6:
					set_process(false)   # (no aura on this body: not a full set)
				return
			_body = get_parent().get_node_or_null("SquirrelAngel_Body") as MeshInstance3D
			if _body == null:
				set_process(false)
				return
			_base = _body.material_override
			live_of(_base)   # (made now, as the body is dressed, not the moment it first shows)
		var spr := _aura.get_node_or_null("Sprites") as Node3D
		var on := spr != null and spr.visible
		var live := live_of(_base)
		if live == null:
			return
		if on:
			if _body.material_override == _base:
				_body.material_override = live
			if _body.material_override == live:
				_sync(_base as ShaderMaterial, live)   # (a moving skin, skin_cycle.gd, changes his colours as it goes)
		elif _body.material_override == live:
			_body.material_override = _base

	# His aura's node: set_auras.gd puts it ("SetAura") on the body's rig, a few levels above the skeleton.
	func _find() -> Node:
		var n := get_parent()
		for i in 5:
			if n == null:
				return null
			var a := n.get_node_or_null("SetAura")
			if a != null:
				return a
			n = n.get_parent()
		return null



# ---------------- his crown: the Equalizer halo (eq_halo.gd) ----------------

static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return EQ.crown(hull_pts)


# ---------------- wings: his own (squirrel_angel_wings.gd, Dec 15) ----------------
# (the shimmering gold wings he wore from Dec 13 are kept for a future angel: scripts/tall/archive/gold_shimmer_wings.gd)

static func wings(skin := "") -> Node3D:
	return WINGS.wings(skin)
