# The Griefer's gloves, cane, trousers, boots and belts (theo_demon.gd).
#   - The cane is in his LEFT hand: throws, punches and cheers are the right hand's. CaneHold (below) places the cane for
#     what he is doing and his arm reaches for it, so it stands on the ground and moves smoothly from one motion to the
#     next; now and then, standing, he taps it. He lets go of the hold only to fall down or sit.
#   - The trousers have no patches: plain pinstripes.
#   - Two belts (a big square buckle; a slung one with four brass tubes), a chain at his right hip, a strap round his left
#     thigh with two canisters.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/theo_demon_paint.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")

static var _cache := {}


# ================================================================ the gloves

const GLOVE_D := 0.0015
# His right hand, empty and relaxed (each finger's bend at its three knuckles, degrees; its spread).
const BENDS := [Vector3(12, 24, 14), Vector3(17, 30, 16), Vector3(22, 34, 18), Vector3(27, 38, 20)]
const SPREAD := [6.0, 1.5, -2.5, -7.0]


static func gloves(b) -> void:
	b.paint(Color(1, 0, 0), Q.GLOVE)
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		b.group()
		M.arm_tube(b, side, 0.9, 0.985, 0.0025, 14, false)
		b.group()
		b.use(["hand.r" if side < 0.0 else "hand.l"])
		ST.palm(b, side, GLOVE_D, 0.002)
		var tr := ST.thumb_root(side)
		if side < 0.0:
			for f in 4:
				b.group()
				ST.digit(b, ST.curled(side, f, BENDS[f], SPREAD[f]), float(ST.FINGER_R[f]) + GLOVE_D, Vector3(0, 1, 0))
			var tl: Array = ST.THUMB_LEN
			var j1 := tr + Vector3(0.68 * side, -0.4, 0.62).normalized() * float(tl[0])
			var j2 := j1 + Vector3(0.8 * side, -0.42, 0.3).normalized() * float(tl[1])
			var j3 := j2 + Vector3(0.78 * side, -0.58, 0.1).normalized() * float(tl[2])
			b.group()
			ST.digit(b, [tr, j1, j2, j3], ST.THUMB_R + GLOVE_D, Vector3(-0.3 * side, 1, 0.4).normalized())
			continue
		# his left, over the top of the cane: the pommel in his palm, the fingers down the front of the grip
		var z0 := ST.hand_z0()
		for f in 4:
			var r0 := ST.finger_root(1.0, f)
			var dz := r0.z - z0
			var k: float = [0.95, 1.0, 0.97, 0.86][f]
			b.group()
			ST.digit(b, [r0, Vector3(1.111, M.ARM_Y - 0.013, z0 + dz * 0.95), Vector3(1.113 - 0.006 * absf(dz) / 0.029, M.ARM_Y - 0.013 - 0.032 * k, z0 + dz * 0.84),
					Vector3(1.093 - 0.012 * absf(dz) / 0.029, M.ARM_Y - 0.014 - 0.058 * k, z0 + dz * 0.74)], float(ST.FINGER_R[f]) + GLOVE_D, Vector3(1, 0.4, 0).normalized())
		b.group()
		ST.digit(b, [tr, Vector3(1.012, M.ARM_Y - 0.026, z0 + 0.047), Vector3(1.037, M.ARM_Y - 0.047, z0 + 0.041), Vector3(1.052, M.ARM_Y - 0.068, z0 + 0.03)], ST.THUMB_R + GLOVE_D, Vector3(0, 0, 1))
	b.use(M.rule())


# ================================================================ the cane, and the arm that carries it

# His left arm's hold (model space, the chest at rest): the wrist by his hip and a little forward, the elbow easy, the
# palm down on the pommel.
const HOLD_WRIST := Vector3(0.43, 1.245, 0.175)
const HOLD_FINGERS := Vector3(0.05, -0.08, 1.0)
const HOLD_PALM := Vector3(0.0, -1.0, -0.08)
const HOLD_POLE := Vector3(0.75, -0.1, -0.7)
const FOOT_Y := 0.05           # (his idle stands a little lower than the rest pose: this meets the ground)
const POMMEL_R := 0.022


static func pommel_c() -> Vector3:
	return Vector3(1.055, ST.palm_bottom(1.055, GLOVE_D) - POMMEL_R - 0.0004, ST.hand_z0())


static func held() -> Transform3D:
	if not _cache.has("held"):
		_cache["held"] = ST.ArmHold.hand_map(ST.ArmHold.rests_of(null), 1.0, HOLD_WRIST, HOLD_FINGERS, HOLD_PALM, HOLD_POLE)
	return _cache["held"]


# The hold. The cane is placed first, in the skeleton's own space, and the arm reaches for it (two bones to the wrist, the
# hand turning with the cane), so his palm never leaves the pommel and the foot of the cane is where it should be:
#   - standing, it stands on the ground beside him and stays there while he breathes; now and then he taps it: an easy lift,
#     a moment's wait, down, a small bounce, still again (tap(), TAP_EVERY);
#   - walking and sneaking it goes with his right foot, planted while that foot is; crouched, it leans out in front of him;
#   - running, jumping, flying and dashing he carries it clear of the ground, its foot trailing;
#   - throws, hits and punches leave it where it was; he lifts it to gloat ("Cheer"). Only when he falls or sits does the
#     arm go back to the animation.
# Everything is eased (each motion's share, then the cane itself), and what keeps it out of the floor lifts his hand by just
# as much as it needs. (The guard before this, up to v0.20.1, turned the cane away to one side the moment its foot sank
# 2 mm: twice in every breath it jumped 7 cm out and back.)
class CaneHold extends "res://scripts/tall/lantern_guide_staff.gd".ArmHold:
	const FLOOR := 0.004
	const KEEPS := ["Throw", "Hit_", "Dash_Punch", "Unarmed_Melee", "1H_", "Interact", "Taunt", "Spellcast", "Cheer"]
	const STAND := 0
	const WALK := 1
	const RUN := 2
	const AIR := 3
	const GLOAT := 4
	const EASE_IN := 11.0             # how fast one motion's pose gives way to the next (1/s, two easings in a row)
	const FOLLOW := 38.0              # ... and how closely the cane follows (1/s, the same)
	const LET_GO := 4.5               # the arm to the animation and back (a share a second)
	const OUT := Vector2(0.6, 0.8)    # (x, z) the way it leans when he crouches: out by his side and forward
	const LEAN := 1.7                 # how far its foot goes out for every unit his chest sinks
	const TAP_FIRST := 1.7            # seconds standing before the first tap
	const TAP_EVERY := 5.2            # ... and from one to the next
	const TAP_LIFT := 0.08            # his hand's share of the lift (model units)
	const TAP_TURN := 0.23            # the wrist's: the cane tips forward this far (radians)

	var top := Vector3.ZERO           # the pommel and the foot, as the hand is at rest
	var foot := Vector3.ZERO
	var _last := false
	var _rests := {}
	var _ids := {}
	var _held := Transform3D()        # the hand at rest -> held space
	var _p0 := Vector3.ZERO           # the pommel, and which way the cane points, in held space
	var _d0 := Vector3.DOWN
	var _len := 1.0
	var _anim := ""
	var _kind := STAND
	var _keep := true
	var _known := false
	var _mix_a := PackedFloat32Array([1, 0, 0, 0, 0])
	var _mix := PackedFloat32Array([1, 0, 0, 0, 0])
	var _pa := Vector3.ZERO
	var _p := Vector3.ZERO
	var _da := Vector3.DOWN
	var _d := Vector3.DOWN
	var _since := 0.0                 # how long he has stood

	# How far up the cane is, 0 to 1, t seconds into a tap (0 before and after).
	static func tap(t: float) -> float:
		if t <= 0.0 or t >= 1.36:
			return 0.0
		if t < 0.62:
			return smoothstep(0.0, 0.62, t)
		if t < 0.8:
			return 1.0
		if t < 1.0:
			return 1.0 - pow((t - 0.8) / 0.2, 2.0)
		if t < 1.2:
			return 0.13 * sin(PI * (t - 1.0) / 0.2)
		return 0.03 * sin(PI * (t - 1.2) / 0.16)

	# ... and `since` seconds after he came to a stand.
	static func tapping(since: float) -> float:
		return tap(fposmod(since - TAP_FIRST, TAP_EVERY)) if since > TAP_FIRST else 0.0

	func _look(sk: Skeleton3D) -> bool:
		for n in ["chest", "hips", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "upperleg.r", "foot.r"]:
			_ids[n] = sk.find_bone(n)
			if _ids[n] < 0:
				_ids = {}
				return false
		_rests = rests_of(sk)
		_held = hand_map(rests_of(null), 1.0, wrist, fingers, palm, pole)
		_p0 = _held * top
		_len = _p0.distance_to(_held * foot)
		_d0 = (_held * foot - _p0) / _len
		return true

	func _sort(a: String) -> void:
		_anim = a
		_keep = a == ""
		for h: String in HOLDS + KEEPS:
			_keep = _keep or a.begins_with(h)
		if a.begins_with("Walking") or a.begins_with("Sneak"):
			_kind = WALK
		elif a.begins_with("Running") or a.begins_with("Sprint"):
			_kind = RUN
		elif a.begins_with("Jump") or a.begins_with("Dash"):
			_kind = AIR
		elif a.begins_with("Cheer") or a.begins_with("Taunt"):
			_kind = GLOAT
		elif a.contains("Idle") or a == "" or _kind == GLOAT:
			_kind = STAND
		# (a throw or a hit: whatever he was doing)

	# Down onto the ground at `at` from a pommel at p (its height given by the cane's own length): [pommel, direction].
	func _stood(p: Vector3, at: Vector3) -> Array:
		var o := Vector2(at.x - p.x, at.z - p.z) / _len
		o = o.limit_length(0.82)
		var down := sqrt(1.0 - o.length_squared())
		return [Vector3(p.x, at.y + _len * down, p.z), Vector3(o.x, -down, o.y)]

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _last:
			# (after the crouch and the turn of his hips, which the rig adds once the body is built)
			_last = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _ids.is_empty() and not _look(sk):
			return
		_holding()      # (finds the AnimationPlayer)
		var a := String(_ap.assigned_animation) if _ap != null else ""
		if _ap != null and _ap.has_meta("over"):   # (throw_layer.gd: a throw over the running legs)
			a = _ap.get_meta("over")[0]
		if a != _anim or not _known:
			_sort(a)
		var dt := clampf(delta, 0.0, 0.1)
		_w = move_toward(_w, 1.0 if _keep else 0.0, dt * LET_GO) if _known else (1.0 if _keep else 0.0)
		var e := 1.0 - exp(-dt * EASE_IN)
		for i in 5:
			var want := 1.0 if i == _kind else 0.0
			_mix_a[i] = lerpf(_mix_a[i], want, e) if _known else want
			_mix[i] = lerpf(_mix[i], _mix_a[i], e) if _known else want
		# (a tap he is in the middle of as he sets off is not cut short: it fades with the standing)
		var stands := _kind == STAND and _keep
		_since = _since + dt if stands or tapping(_since) > 0.0 else 0.0

		var chest := sk.get_bone_global_pose(_ids["chest"])
		var chest_m := Transform3D(chest.basis.orthonormalized(), chest.origin) * (_rests["chest"] as Transform3D).affine_inverse()
		var cq := chest_m.basis.get_rotation_quaternion()
		var ride := chest_m * _p0
		# his right foot, from where it hangs under its hip, for the walk
		var hip := sk.get_bone_global_pose(_ids["upperleg.r"]).origin
		var fr := sk.get_bone_global_pose(_ids["foot.r"]).origin
		var step := Vector3(clampf((fr.x - hip.x) * 0.3, -0.03, 0.12), clampf((fr.y - 0.2) * 0.55, 0.0, 0.2), clampf(fr.z - hip.z + 0.03, -0.42, 0.42))
		var sink := maxf(_p0.y - 0.075 - ride.y, 0.0)
		var ground := Vector3(_p0.x + _d0.x * _len, FLOOR, _p0.z + _d0.z * _len) + Vector3(OUT.x, 0.0, OUT.y) * sink * LEAN
		var p := Vector3.ZERO
		var d := Vector3.ZERO
		var on := _stood(Vector3(_p0.x, 0.0, _p0.z), ground)
		p += on[0] * _mix[STAND]
		d += on[1] * _mix[STAND]
		on = _stood(Vector3(_p0.x + 0.045, 0.0, ride.z * 0.5 + _p0.z * 0.5 + step.z * 0.42), ground + Vector3(0.05, 0.0, 0.0) + step)
		p += on[0] * _mix[WALK]
		d += on[1] * _mix[WALK]
		p += (ride + Vector3(0.05, 0.05, step.z * 0.2)) * _mix[RUN]
		d += Vector3(0.12, -0.84, -0.5 + step.z * 0.35).normalized() * _mix[RUN]
		p += (ride + Vector3(0.05, 0.03, 0.0)) * _mix[AIR]
		d += cq * Vector3(0.16, -0.9, -0.34).normalized() * _mix[AIR]
		p += chest_m * (_p0 + Vector3(0.1, 0.3, 0.16)) * _mix[GLOAT]
		d += Vector3(0.3, -0.42, 0.85).normalized() * _mix[GLOAT]
		d = d.normalized()
		e = 1.0 - exp(-dt * FOLLOW)
		_pa = _pa.lerp(p, e) if _known else p
		_p = _p.lerp(_pa, e) if _known else p
		_da = _da.slerp(d, e).normalized() if _known else d
		_d = _d.slerp(_da, e).normalized() if _known else d
		_known = true
		if _w <= 0.001:
			return

		# the tap, on top (not eased: its own curve starts and stops softly)
		var up := tapping(_since) * _mix[STAND]
		p = _p + Vector3(0.0, TAP_LIFT * up, 0.0)
		d = Quaternion(Vector3.RIGHT, -TAP_TURN * up) * _d
		p.y += maxf(FLOOR - (p.y + d.y * _len), 0.0)
		# the hand turns with the cane (and with his body, thrown forward in a dash), and the arm reaches
		var body := Quaternion.IDENTITY.slerp(cq, _mix[AIR])
		var q := body * Quaternion(_d0, (body.inverse() * d).normalized())
		var back := chest_m.affine_inverse()
		var w := back * (p + q * (wrist - _p0))
		w -= back * sk.get_bone_global_pose(_ids["upperarm.l"]).origin - (_rests["upperarm.l"] as Transform3D).origin
		var qb := cq.inverse() * q
		var turns := deltas(_rests, 1.0, w, qb * fingers, qb * palm, pole)
		var share := smoothstep(0.0, 1.0, _w)
		var parent_b := (_rests["chest"] as Transform3D).basis
		for c: String in CHAIN:
			var n := c + ".l"
			var gb := Basis(turns[n] as Quaternion) * (_rests[n] as Transform3D).basis
			var bi: int = _ids[n]
			sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp((parent_b.inverse() * gb).get_rotation_quaternion(), share))
			parent_b = gb
		# (a punch squashes both hands to fists: this one is round the cane, which hangs on it)
		sk.set_bone_pose_scale(_ids["hand.l"], sk.get_bone_pose_scale(_ids["hand.l"]).lerp(Vector3.ONE, share))


static func _cane_foot() -> Vector3:       # (in held space)
	var t: Vector3 = held() * pommel_c()
	return Vector3(t.x - 0.02, FOOT_Y, t.z + 0.07)


static func add_cane(sk: Skeleton3D) -> void:
	K.hang(sk, "hand.l", "TheoDemon_Cane", _cane_mesh(), Q.solid())
	var h := CaneHold.new()
	h.top = pommel_c()
	h.foot = held().affine_inverse() * _cane_foot()
	h.name = "CaneHold"
	h.side = 1.0
	h.wrist = HOLD_WRIST
	h.fingers = HOLD_FINGERS
	h.palm = HOLD_PALM
	h.pole = HOLD_POLE
	sk.add_child(h)


static func _cane_mesh() -> ArrayMesh:
	if _cache.has("cane"):
		return _cache["cane"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	# (built standing in held space, then taken back to the hand at rest)
	var top: Vector3 = held() * pommel_c()
	var foot := _cane_foot()
	var d := (foot - top).normalized()
	var L := top.distance_to(foot)
	b.paint(Color(1, 0, 0), Q.WOOD)
	G.lathe(b, top, d, [[0.18, 0.0148], [0.5, 0.0138], [L - 0.05, 0.0118]], 9, false)
	b.paint(Color(1, 0, 0), Q.GOLD)
	G.lathe(b, top, d, [[L - 0.066, 0.0118], [L - 0.063, 0.016], [L - 0.05, 0.016], [L - 0.047, 0.0135], [L - 0.012, 0.0115], [L, 0.008]], 9)
	G.lathe(b, top, d, [[-0.022, 0.003], [-0.018, 0.0125], [-0.008, 0.0205], [0.002, 0.022], [0.012, 0.0185], [0.018, 0.0145]], 12)
	b.paint(Color(1, 0, 0), Q.LEATHER)
	var grip := []
	for i in 15:
		grip.append([0.017 + i * 0.0083, 0.0145 + 0.0018 * (i % 2)])
	G.lathe(b, top, d, grip, 9, false)
	b.paint(Color(1, 0, 0), Q.GOLD)
	G.lathe(b, top, d, [[0.13, 0.015], [0.134, 0.0225], [0.15, 0.0225], [0.158, 0.0185], [0.18, 0.0215], [0.19, 0.0165], [0.215, 0.015]], 10, false)
	var c := top + d * 0.146
	var s := Vector3(0.25, 0.0, 1.0).normalized()
	G.cord(b, K.spline([c - s * 0.082 + d * 0.052, c - s * 0.088 + d * 0.022, c - s * 0.06, c - s * 0.02 + d * 0.004, c, c + s * 0.02 - d * 0.004, c + s * 0.05 - d * 0.004, c + s * 0.07 - d * 0.024, c + s * 0.06 - d * 0.046], 20),
			func(t: float) -> float: return 0.0052 + 0.0045 * pow(absf(t * 2.0 - 1.0), 3.0) + 0.004 * G.g(t - 0.5, 0.12), 6)
	var back := held().affine_inverse()
	for i in b.v.size():
		b.v[i] = back * b.v[i]
	_cache["cane"] = b.commit_rigid()
	return _cache["cane"]


# ================================================================ trousers, boots, belts

static func legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	_trousers(b)
	_boots(b)
	_belts(b)
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _wrinkle(side: float, y: float, an: float) -> float:
	var cx := cos(an)
	var sx := sin(an)
	var f := (1.12 - y) / 0.165
	var w := G.g(f - 3.1, 0.8) * G.crease(f * 2.2 + 0.8 * sx + 1.6 * K.noise2(cx * 1.7 + side * 3.0, f * 1.7 + sx * 1.7))
	w += 0.45 * G.g(f - 0.8, 0.6) * G.crease(f * 1.5 - 1.2 * absf(sx) + side)
	w += 0.8 * (K.noise2(cx * 2.2 + side * 5.0, f * 2.4 + sx * 2.2) - 0.5)
	return w


static func _trousers(b) -> void:
	var sides := 18
	for side: float in [-1.0, 1.0]:
		var rows := []
		var uvs := []
		var cols := []
		var arc := 0.0
		var ys := M.leg_ys(M.LEG_TOP, 0.4)
		for i in ys.size():
			var y: float = ys[i]
			if i > 0:
				arc += float(ys[i - 1]) - y
			var row := []
			var u := []
			var cc := []
			for j in sides + 1:
				var an := TAU * (j % sides) / sides
				var wr := _wrinkle(side, y, an) * smoothstep(1.12, 1.0, y)
				row.append(M.leg_point(side, y, an, 0.0085 + 0.004 * smoothstep(0.9, 0.6, y) + 0.0045 * wr))
				u.append(Vector2(float(j) * 20.0 / sides, y))
				cc.append(Color(clampf(0.84 + 0.3 * wr, 0.3, 1.0) * lerpf(1.0, 0.7, smoothstep(0.94, 1.0, y)), 0, 0))
			rows.append(row)
			uvs.append(u)
			cols.append(cc)
		b.group()
		b.paint(Color.WHITE, Q.TROUSER)
		G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3:
			var c := M.leg_center(side, p.y)
			return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)
	# over his hips (the lower brings its own)
	b.group()
	b.paint(Color(0.86, 0, 0), Q.TROUSER)
	var base: int = b.v.size()
	M.torso(b, 26, 1.0, 0.005, M.CROTCH_Y, 1.4)
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		b.uv[i] = Vector2(fposmod(atan2(p.x, p.z + 0.01), TAU) / TAU * 44.0, p.y)


const FOLD_Y := 0.468          # the top of the boot's turned-down fold


static func _shaft_d(y: float) -> float:
	return lerpf(0.0135, 0.0175, smoothstep(0.1, 0.35, y)) + 0.0035 * sin(y * 95.0) * G.g(y - 0.17, 0.06)


static func _boots(b) -> void:
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 0, 0), Q.BOOT)
		var shaft := []
		for y: float in [0.45, 0.38, 0.31, 0.25, 0.205, 0.17, 0.14, 0.11, 0.075]:
			var ring := []
			for j in 16:
				ring.append(M.leg_point(side, y, TAU * j / 16.0, _shaft_d(y)))
			shaft.append(ring)
		b.tube(shaft, false)
		_foot(b, side)
		# the turned-down top with a ragged edge, a gold cord along it, three studs
		var rows := []
		var cols := []
		var rim := []
		for k in 7:
			var row := []
			var cc := []
			for j in 25:
				var an := TAU * (j % 24) / 24.0
				var ragged := 0.045 * G.torn((j % 24) / 24.0 * 7.0, 4.0 + side) + 0.018 * cos(an * 2.0 + side)
				var pr: Array = [[0.008, -0.03], [0.014, 0.0], [0.024, 0.008], [0.034, 0.0], [0.041, -0.03], [0.049, -0.062], [0.053, -0.083]][k]
				var y := FOLD_Y + float(pr[1]) - (ragged * smoothstep(0.0, -0.08, pr[1]) if k > 2 else 0.0)
				var p := M.leg_point(side, maxf(y, 0.38), an, float(pr[0]) + 0.004 * sin(an * 5.0 + side * 2.0) * smoothstep(0.0, 6.0, k))
				p.y = y
				row.append(p)
				cc.append(Color(0.86, 0, 0))
				if k == 6:
					rim.append(p + Vector3(0, 0.003, 0))
			rows.append(row)
			cols.append(cc)
		b.group()
		var lc := M.leg_center(side, 0.42)
		G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.02, p.z - lc.z) if p.y > FOLD_Y - 0.035 or absf(Vector2(p.x - lc.x, p.z - lc.z).length()) > 0.075 else Vector3(p.x - lc.x, 0.0, p.z - lc.z))
		# (the fold's underside, dark, seen from below and as he runs)
		b.paint(Color(0.35, 0, 0), Q.BOOT)
		b.group()
		b.grid([rows[6], rows[1].map(func(p): return p + Vector3(0, -0.075, 0))], func(p: Vector3) -> Vector3: return Vector3(lc.x - p.x, -0.5, lc.z - p.z))
		b.paint(Color(0.8, 0, 0), Q.GOLD)
		G.cord(b, rim, 0.0032, 4, false)
		for k in 3:
			var an := -0.9 + 0.9 * k
			var p := M.leg_point(side, 0.435, an, 0.0415)
			G.lathe(b, p, Vector3(sin(an) * side, 0, cos(an)), [[-0.002, 0.007], [0.003, 0.0065], [0.006, 0.0008]], 7, false)
		# two straps round the ankle, a buckle on each outside
		for sy: float in [0.165, 0.275]:
			var srings := []
			for q: Array in [[-1.0, -0.002], [-0.9, 0.0045], [0.9, 0.0045], [1.0, -0.002]]:
				var ring := []
				for j in 16:
					var a := TAU * j / 16.0
					var y := sy + 0.0105 * float(q[0]) + 0.014 * cos(a)
					ring.append(M.leg_point(side, y, a, _shaft_d(y) + 0.003 + float(q[1])))
				srings.append(ring)
			b.group()
			b.paint(Color(1, 0, 0), Q.LEATHER)
			b.tube(srings, false)
			var a0 := 1.05
			var bp := M.leg_point(side, sy + 0.014 * cos(a0), a0, _shaft_d(sy) + 0.011)
			b.paint(Color(1, 0, 0), Q.GOLD)
			G.buckle(b, bp, Vector3(sin(a0) * side, 0, cos(a0)), Vector3.UP, 0.016, 0.0145, 0.0027)


# The boot's foot: rings along it, the sole a slab under it with a raised heel.
const SHOE_Z0 := -0.13
const SHOE_Z1 := 0.228
const SHOE_W := [[0.0, 0.036], [0.2, 0.041], [0.45, 0.049], [0.62, 0.053], [0.78, 0.05], [0.9, 0.041], [1.0, 0.027]]
const SHOE_TOP := [[0.0, 0.115], [0.1, 0.128], [0.28, 0.13], [0.42, 0.116], [0.58, 0.088], [0.74, 0.071], [0.88, 0.06], [1.0, 0.045]]
const SOLE_TOP := [[0.0, 0.036], [0.22, 0.036], [0.3, 0.026], [0.45, 0.018], [0.6, 0.015], [1.0, 0.016]]


static func _foot(b, side: float) -> void:
	var x0 := M.HIP_X * side
	var rings := []
	var srings := []
	var nr := 15
	for i in nr + 1:
		var t := 0.5 - 0.5 * cos(float(i) / nr * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)
		var top := K.curve(SHOE_TOP, t)
		var bot := K.curve(SOLE_TOP, t) - 0.001
		var w := K.curve(SHOE_W, t) * re + 0.0004
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			var cx := cos(a)
			var sy := sin(a)
			ring.append(Vector3(x0 + signf(cx) * pow(absf(cx), 0.74) * w - xin * side, (top + bot) * 0.5 + signf(sy) * pow(absf(sy), 0.74 if sy > 0.0 else 0.45) * hh, z))
		rings.append(ring)
		var sw := K.curve(SHOE_W, t) * re + 0.0034 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.013 * arch
		var s1 := K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for q: Vector2 in [Vector2(1, -1), Vector2(1, 0.6), Vector2(0.9, 1), Vector2(-0.9, 1), Vector2(-1, 0.6), Vector2(-1, -1)]:
			sring.append(Vector3(x0 + q.x * sw - xin * side, lerpf(s0, s1, q.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 0, 0), Q.BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(0.9, 1, 0), Q.BOOT)
	b.tube(srings, true)


static func _hip(th: float, y: float, d: float) -> Vector3:
	return M.torso_th(y, th, d, 1.0)


static func _belts(b) -> void:
	var strap := func(yf: Callable, half: float, d: float) -> void:
		b.paint(Color(1, 1, 0), Q.LEATHER)
		G.plate(b, func(s: float, t: float, dd: float) -> Vector3:
			var th := lerpf(-PI, PI, s)
			return _hip(th, float(yf.call(th)) + half * (1.0 - 2.0 * t), d + dd), 34, 5, 0.0, 0.0075, 0.02)
	# the wide one with the big buckle
	var y1 := func(th: float) -> float: return 1.205 - 0.012 * sin(th)
	strap.call(y1, 0.025, 0.0115)
	b.paint(Color(1, 0, 0), Q.GOLD)
	G.buckle(b, _hip(-0.02, 1.205, 0.027), Vector3(0, 0, 1), Vector3.UP, 0.037, 0.044, 0.0055)
	# the slung one, low on his left
	var y2 := func(th: float) -> float: return 1.122 - 0.055 * sin(th + 0.15)
	strap.call(y2, 0.02, 0.018)
	b.paint(Color(1, 0, 0), Q.GOLD)
	G.buckle(b, _hip(-0.62, float(y2.call(-0.62)), 0.032), Vector3(-0.5, 0, 0.85), Vector3.UP, 0.027, 0.026, 0.004)
	# four little brass-capped tubes in loops on it
	for k in 4:
		var th := 0.34 + 0.165 * k
		var p := _hip(th, float(y2.call(th)), 0.034)
		var up := Vector3(0.1, 1, 0).normalized()
		b.paint(Color(0.85, 0, 0), Q.GOLD)
		G.lathe(b, p - up * 0.036, up, [[0.0, 0.007], [0.003, 0.0112], [0.012, 0.0112], [0.0125, 0.0102], [0.047, 0.0102]], 8, true)
		b.paint(Color(1, float(k % 2), 0), Q.VIAL)
		G.lathe(b, p + up * 0.0105, up, [[0.0, 0.0108], [0.013, 0.0108]], 8, false)
		b.paint(Color(1, 0, 0), Q.GOLD)
		G.lathe(b, p + up * 0.023, up, [[0.0, 0.0114], [0.014, 0.0114], [0.019, 0.008], [0.025, 0.001]], 8, false)
		b.paint(Color(1, 0, 0), Q.LEATHER)
		G.lathe(b, p - up * 0.017, up, [[0.0, 0.0112], [0.002, 0.0133], [0.02, 0.0133], [0.022, 0.0112]], 8, false)
	# the chain hanging in a loop from the buckle to the coat's edge
	b.paint(Color(0.95, 0, 0), Q.STEEL)
	var h1 := _hip(-0.24, 1.17, 0.026)
	var h2 := _hip(-0.8, 1.175, 0.02)
	G.chain(b, K.spline([h1, h1.lerp(h2, 0.25) + Vector3(0.0, -0.095, 0.022), h1.lerp(h2, 0.62) + Vector3(0.0, -0.12, 0.02), h2], 18), 0.0235, 0.0036)
	# the strap round his left thigh with two canisters
	var ring := func(an: float, d: float, y: float) -> Vector3: return M.leg_point(1.0, y - 0.012 * sin(an), an, 0.014 + d)
	b.paint(Color(1, 1, 0), Q.LEATHER)
	G.plate(b, func(s: float, t: float, d: float) -> Vector3: return ring.call(lerpf(-PI, PI, s), d, 0.885 + 0.017 * (1.0 - 2.0 * t)), 22, 5, 0.0, 0.007, 0.03)
	b.paint(Color(1, 0, 0), Q.GOLD)
	G.buckle(b, ring.call(-0.35, 0.011, 0.885), Vector3(-0.3, 0, 1).normalized(), Vector3.UP, 0.024, 0.023, 0.0036)
	b.use(["upperleg.l"])
	for k in 2:
		var p: Vector3 = ring.call(0.55 + 0.6 * k, 0.027, 0.85)
		var up := Vector3(0.05, 1, 0.02).normalized()
		b.paint(Color(0.8, 0, 0), Q.GOLD)
		G.lathe(b, p, up, [[-0.046, 0.018], [-0.043, 0.024], [-0.031, 0.024], [-0.03, 0.0222], [0.028, 0.0222], [0.029, 0.024], [0.04, 0.024], [0.05, 0.018], [0.054, 0.0105], [0.07, 0.011], [0.0735, 0.001]], 10)
		b.paint(Color(1, 1.0 - k, 0), Q.VIAL)
		G.lathe(b, p, up, [[-0.027, 0.0229], [-0.008, 0.0229]], 10, false)
		b.paint(Color(1, float(k), 0), Q.VIAL)
		G.lathe(b, p, up, [[0.012, 0.0229], [0.025, 0.0229]], 10, false)
		b.paint(Color(1, 0, 0), Q.LEATHER)
		G.lathe(b, p, up, [[-0.006, 0.0228], [-0.004, 0.0256], [0.01, 0.0256], [0.012, 0.0228]], 10, false)
	b.use(M.rule())
