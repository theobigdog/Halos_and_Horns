# The tall body's run and sprint (Ted, Dec 6: "The running animation still looks a bit off, almost like the feet are
# stabbing straight down with every step, rather than pulling the body forward... it just isn't smooth looking motion
# right now, that matches the speed it looks like it should be going").
#
# KayKit's Running_A is a cartoon bound: most of the cycle in the air with the legs held split, then one brief touch
# with the foot almost under the hips. On the long tall legs that reads as a stab. This makes the tall body's own run,
# generated once from the skeleton (cached with the tall library, scripts/tall_rig.gd):
#   - a real stance: the foot lands a little ahead of the hips with the knee slightly bent, then sweeps back under and
#     behind the body at exactly one speed (so character_rig.gd's pacing plants it with no sliding), rolling from the
#     heel to the ball; the hips are lowest as it passes under them;
#   - toe-off, then the swing: the heel folds up toward the seat, the knee drives forward, the shin unfolds to reach,
#     and the foot paws back a little before it lands;
#   - a little forward lean, the hips and shoulders turning against each other, the arms pumping opposite the legs
#     with the elbows bent (the arms' turn-in, tall_rig ARM_IN, goes on top like every other animation).
# The stance is solved by two-bone IK in the leg's plane (thigh, shin, then the foot pitched about the heel or ball,
# whichever is on the ground); the swing is a smooth curve through a few joint-angle keys that joins the stance with
# no kink. The same cycle and phase as Walking_A and Running_A (the left foot passes under the hips at UNDER), so a
# walk, run, sprint or sneak cross-fade in step.
#
# Why a run and a sprint: the legs are only so long, so a stance can only cover so much ground. One cycle played
# faster for more speed would either bound (long flights, the old look) or blur. The sprint is the same machine with a
# shorter stance share, a longer reach, a deeper knee drive and more lean, for Shift speeds (character_rig.gd picks).
#
#   RunGait.make(name, src, sk)   the clip "Running_A" or "Sprinting" for this (tall) skeleton; src is any KayKit clip
#                                 (only its track paths are used).
extends RefCounted

const SPRINT := "Sprinting"
const N := 64                     # keys a cycle
const LENGTH := 0.8               # seconds a cycle at rate 1 (Running_A's, so rates stay in the range they were)
const UNDER := 0.15               # the phase at which the left mid-foot passes under the hips (Walking_A ~0.11,
                                  # Running_A ~0.17): the gaits cross-fade in step. The right foot half a cycle on.

# Lengths are in leg lengths (hip joint to ankle, straight), angles in degrees.
#   duty            share of a leg's cycle on the ground
#   front, back     where the mid-foot lands ahead of the hips, and leaves behind them
#   squat           knee bend as the foot passes under the hips (sets how low the hips ride)
#   bob             the hips' rise from there to the top of the flight
#   strike, push    the foot's pitch landing (toes up) and leaving (heel up); flat between flat[0] and flat[1] of stance
#   narrow          how far in from under its hip a foot lands (skeleton units)
#   swing           [share of the swing, thigh forward, knee bend, ankle (+ toes down)] between toe-off and landing
#   hip_yaw, hip_roll, sway, shoulders    the pelvis turning with the legs, its tilt, its shift over the standing foot,
#                   and the shoulders turning against it
#   lean            [hips, spine, chest] forward
#   arm             [mean swing forward (from straight down), swing either way, drop from level (before ARM_IN), elbow
#                   bend, elbow pump (more bent forward), turn-in (the forearm across the body)]
const SPECS := {
	"Running_A": {
		"duty": 0.22, "front": 0.32, "back": 0.5, "squat": 42.0, "bob": 0.045,
		"strike": -8.0, "push": 60.0, "flat": [0.14, 0.5], "narrow": 0.045,
		"swing": [[0.25, -4.0, 108.0, 24.0], [0.5, 36.0, 104.0, 14.0], [0.72, 48.0, 62.0, 4.0], [0.88, 36.0, 26.0, -4.0]],
		"hip_yaw": 7.0, "hip_roll": 3.0, "sway": 0.012, "shoulders": 8.0,
		"lean": [2.0, 5.0, 2.0],
		"arm": [-6.0, 34.0, 56.0, 96.0, 16.0, 18.0],
	},
	"Sprinting": {
		"duty": 0.17, "front": 0.36, "back": 0.55, "squat": 44.0, "bob": 0.05,
		"strike": -5.0, "push": 65.0, "flat": [0.12, 0.45], "narrow": 0.05,
		"swing": [[0.22, -8.0, 124.0, 26.0], [0.48, 48.0, 118.0, 14.0], [0.72, 60.0, 72.0, 4.0], [0.88, 44.0, 30.0, -4.0]],
		"hip_yaw": 8.0, "hip_roll": 3.0, "sway": 0.01, "shoulders": 10.0,
		"lean": [3.0, 8.0, 3.0],
		"arm": [-2.0, 42.0, 56.0, 96.0, 16.0, 14.0],
	},
}

const ROT_BONES := ["root", "hips", "spine", "chest", "head", "upperarm.l", "lowerarm.l", "hand.l", "upperarm.r",
	"lowerarm.r", "hand.r", "upperleg.l", "lowerleg.l", "foot.l", "toes.l", "upperleg.r", "lowerleg.r", "foot.r", "toes.r"]
const POS_BONES := ["root", "hips", "upperleg.l", "upperleg.r"]
const REACH := 0.985              # the most a stance leg straightens (of its full length): never quite locked
const WRIST_HOLD := 0.85          # how much of the arm's swing the wrist takes back (0 none, 1 the hand holds still)


static func make(name: String, src: Animation, sk: Skeleton3D) -> Animation:
	var spec: Dictionary = SPECS[name].duplicate(true)
	var g := _geometry(sk)
	spec["td"] = UNDER - spec["duty"] * spec["front"] / (spec["front"] + spec["back"])   # the left foot lands
	spec["base"] = _base(g, spec)
	var a := Animation.new()
	a.length = LENGTH
	a.loop_mode = Animation.LOOP_LINEAR
	a.set_meta("ball_contact", true)   # (character_rig.gd paces it by the ball of the foot, which is what stays put)
	var prefix := str(src.track_get_path(0)).get_slice(":", 0)
	var rt := {}
	var pt := {}
	for b in ROT_BONES:
		rt[b] = _track(a, prefix, b, Animation.TYPE_ROTATION_3D)
	for b in POS_BONES:
		pt[b] = _track(a, prefix, b, Animation.TYPE_POSITION_3D)
	var legs := {"l": _leg(g, spec, "l"), "r": _leg(g, spec, "r")}
	# the hands held as KayKit's run holds them (its average): every animation turns them well off the rest pose, and
	# a held thing (Krampus's staff) is set in the fist to suit that, so it slants as it did instead of jabbing like a lance
	# (taken as the hand's turn against the chest, through KayKit's own average upper and forearm: our elbow bends
	# differently, and the hand's local turn alone held the staff out level)
	var hands := {}
	for s in ["l", "r"]:
		var held := Quaternion.IDENTITY
		for b in ["upperarm.", "lowerarm.", "hand."]:
			var m: Quaternion = g["rest_q"][b + s]
			for t in src.get_track_count():
				if src.track_get_type(t) == Animation.TYPE_ROTATION_3D and str(src.track_get_path(t)).get_slice(":", 1) == b + s:
					m = _mean(src, t)
			held = held * m
		hands[s] = held
	var was := {}
	for i in N:
		var ph := float(i) / N
		var t := ph * LENGTH
		var q := {}
		var hips := _hips(g, spec, ph)
		q["root"] = g["rest_q"]["root"]
		q["hips"] = hips.basis.get_rotation_quaternion()
		# the trunk: lean, and the shoulders turning against the hips (the chest ends up at `turn`, the head ahead)
		var lean: Array = spec["lean"]
		var turn := deg_to_rad(spec["shoulders"]) * cos(TAU * (ph - spec["td"]))
		var hip_turn := -deg_to_rad(spec["hip_yaw"]) * cos(TAU * (ph - spec["td"]))
		var nod := deg_to_rad(1.2) * cos(2.0 * TAU * (ph - UNDER))   # a touch more lean as each foot takes the weight
		q["spine"] = Quaternion(Vector3.UP, (turn - hip_turn) * 0.5) * Quaternion(Vector3.RIGHT, deg_to_rad(lean[1]) + nod)
		q["chest"] = Quaternion(Vector3.UP, (turn - hip_turn) * 0.5) * Quaternion(Vector3.RIGHT, deg_to_rad(lean[2]))
		q["head"] = Quaternion(Vector3.UP, -turn) * Quaternion(Vector3.RIGHT, -deg_to_rad(lean[0] + lean[1] + lean[2]) - nod)
		# the arms, opposite the legs: the left arm forward as the right leg reaches
		var arm: Array = spec["arm"]
		for s in ["l", "r"]:
			var side := 1.0 if s == "l" else -1.0
			var c := cos(TAU * (ph - spec["td"] - (0.5 if s == "l" else 0.0)))
			# (the swing is measured from straight down in the world: leaning forward swings a hanging arm back)
			var sw := deg_to_rad(arm[0] + arm[1] * c + lean[0] + lean[1] + lean[2])
			# (turned in about its own length, so the bent forearm swings across in front of the body, not straight out)
			q["upperarm." + s] = (Quaternion(Vector3.RIGHT, -sw) * Quaternion(Vector3.BACK, -side * deg_to_rad(arm[2]))
				* (g["rest_q"]["upperarm." + s] as Quaternion) * Quaternion(Vector3.UP, side * deg_to_rad(arm[5])))
			q["lowerarm." + s] = Quaternion(Vector3.BACK, -side * deg_to_rad(arm[3] + arm[4] * c))
			# the wrist takes back part of the swing, as a hand carrying a stick does: a held staff keeps its slant
			# instead of see-sawing through a hundred degrees with the arm
			var mid_sw := deg_to_rad(arm[0] + lean[0] + lean[1] + lean[2])
			var mid: Quaternion = (Quaternion(Vector3.RIGHT, -mid_sw) * Quaternion(Vector3.BACK, -side * deg_to_rad(arm[2]))
				* (g["rest_q"]["upperarm." + s] as Quaternion) * Quaternion(Vector3.UP, side * deg_to_rad(arm[5]))
				* Quaternion(Vector3.BACK, -side * deg_to_rad(arm[3])))
			var steady: Quaternion = ((q["upperarm." + s] as Quaternion) * (q["lowerarm." + s] as Quaternion)).inverse() * hands[s]
			q["hand." + s] = (mid.inverse() * hands[s]).normalized().slerp(steady.normalized(), WRIST_HOLD)
		# the legs
		for s in ["l", "r"]:
			var bones := _leg_bones(g, s, hips, legs[s][i])
			for k in bones:
				q[k] = bones[k]
		for b in ROT_BONES:
			var v: Quaternion = (q[b] as Quaternion).normalized()
			if was.has(b) and (was[b] as Quaternion).dot(v) < 0.0:
				v = -v
			was[b] = v
			a.rotation_track_insert_key(rt[b], t, v)
		a.position_track_insert_key(pt["root"], t, g["rest_p"]["root"])
		a.position_track_insert_key(pt["hips"], t, hips.origin)
		a.position_track_insert_key(pt["upperleg.l"], t, g["rest_p"]["upperleg.l"])
		a.position_track_insert_key(pt["upperleg.r"], t, g["rest_p"]["upperleg.r"])
	return a


# The average turn of a rotation track (sign-aligned keys, summed and normalised: fine for a spread of tens of degrees).
static func _mean(a: Animation, t: int) -> Quaternion:
	var first: Quaternion = a.track_get_key_value(t, 0)
	var sum := Vector4.ZERO
	for i in a.track_get_key_count(t):
		var q: Quaternion = a.track_get_key_value(t, i)
		if q.dot(first) < 0.0:
			q = -q
		sum += Vector4(q.x, q.y, q.z, q.w)
	sum = sum.normalized()
	return Quaternion(sum.x, sum.y, sum.z, sum.w)


static func _track(a: Animation, prefix: String, bone: String, type: int) -> int:
	var t := a.add_track(type)
	a.track_set_path(t, NodePath(prefix + ":" + bone))
	a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
	a.track_set_interpolation_loop_wrap(t, true)
	return t


# What the run is built from: the rest skeleton's leg lengths, joints and foot.
static func _geometry(sk: Skeleton3D) -> Dictionary:
	var g := {"rest_q": {}, "rest_p": {}}
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		g["rest_q"][sk.get_bone_name(i)] = r.basis.get_rotation_quaternion()
		g["rest_p"][sk.get_bone_name(i)] = r.origin
	var gr := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(n))
	g["L1"] = (g["rest_p"]["lowerleg.l"] as Vector3).length()
	g["L2"] = (g["rest_p"]["foot.l"] as Vector3).length()
	g["L"] = g["L1"] + g["L2"]
	for s in ["l", "r"]:
		var ankle: Vector3 = gr.call("foot." + s).origin
		var ball: Vector3 = gr.call("toes." + s).origin
		g["ankle." + s] = ankle
		g["ball." + s] = ball
		g["mid." + s] = (ankle + ball) * 0.5
		g["heel." + s] = Vector3(ankle.x, ball.y, ankle.z - 0.35 * (ball.z - ankle.z))
		g["foot_b." + s] = gr.call("foot." + s).basis.orthonormalized()
		g["toes_b." + s] = gr.call("toes." + s).basis.orthonormalized()
		g["hip_off." + s] = g["rest_p"]["upperleg." + s]
	var shin: Vector3 = gr.call("lowerleg.l").basis.y.normalized()
	g["shin_rest"] = atan2(shin.z, -shin.y)
	return g


# The hips (skeleton space) at phase ph: lowest as either foot passes under them, highest mid-flight.
static func _hips(g: Dictionary, spec: Dictionary, ph: float) -> Transform3D:
	var L: float = g["L"]
	var y: float = spec["base"] + spec["bob"] * L * 0.5 * (1.0 - cos(2.0 * TAU * (ph - UNDER)))
	var x: float = spec["sway"] * cos(TAU * (ph - UNDER))
	var yaw := -deg_to_rad(spec["hip_yaw"]) * cos(TAU * (ph - spec["td"]))
	var roll := deg_to_rad(spec["hip_roll"]) * cos(TAU * (ph - UNDER))
	var pitch := deg_to_rad(spec["lean"][0])
	var b := Basis(Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, roll) * Quaternion(Vector3.RIGHT, pitch))
	return Transform3D(b, Vector3(x, y, 0.0))


# How low the hips ride: the knee bent `squat` as the foot passes under them; lower still if any part of the stance
# would need a longer leg than the body has.
static func _base(g: Dictionary, spec: Dictionary) -> float:
	var L1: float = g["L1"]
	var L2: float = g["L2"]
	var k := deg_to_rad(spec["squat"])
	var d := sqrt(L1 * L1 + L2 * L2 + 2.0 * L1 * L2 * cos(k))
	var ankle: Vector3 = g["ankle.l"]
	var mid: Vector3 = g["mid.l"]
	var dz := ankle.z - mid.z
	var dx: float = (g["hip_off.l"] as Vector3).x - (ankle.x - spec["narrow"])
	var base: float = ankle.y + sqrt(maxf(d * d - dz * dz - dx * dx, 0.01)) - (g["hip_off.l"] as Vector3).y
	spec["base"] = base
	var short := 0.0
	for j in 40:
		var s := float(j) / 39.0
		var ph: float = spec["td"] + s * spec["duty"]
		var foot := _stance_foot(g, spec, "l", s)
		var hip := _hips(g, spec, ph) * (g["hip_off.l"] as Vector3)
		short = maxf(short, (foot["ankle"] as Vector3).distance_to(hip) - REACH * (L1 + L2))
	return base - short * 1.15


# Where the foot is at a share s of its stance: the flat foot slides back at one speed, rolling onto it from the heel
# and off it over the ball (each pivot stays put on the ground while it pivots). {ankle, pitch}
static func _stance_foot(g: Dictionary, spec: Dictionary, side: String, s: float) -> Dictionary:
	var L: float = g["L"]
	var sign := 1.0 if side == "l" else -1.0
	var m: float = spec["front"] * L - (spec["front"] + spec["back"]) * L * s
	var shift := Vector3(-sign * spec["narrow"], 0.0, m - (g["mid." + side] as Vector3).z)
	var flat: Array = spec["flat"]
	var ankle: Vector3 = g["ankle." + side]
	var pitch := 0.0
	var pivot := Vector3.ZERO
	if s < flat[0]:
		var w := _ease(s / float(flat[0]))
		pitch = deg_to_rad(spec["strike"]) * (1.0 - w)
		pivot = g["heel." + side]
	elif s > flat[1]:
		var w2: float = (s - flat[1]) / (1.0 - flat[1])
		pitch = deg_to_rad(spec["push"]) * _ease(w2)   # (settling at toe-off: no flick of the foot as it leaves)
		pivot = g["ball." + side]
	if pitch != 0.0:
		ankle = pivot + Basis(Vector3.RIGHT, pitch) * (ankle - pivot)
	return {"ankle": ankle + shift, "pitch": pitch}


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


# One leg through the cycle: per key [thigh forward, knee bend, ankle, plane tilt] (radians).
static func _leg(g: Dictionary, spec: Dictionary, side: String) -> Array:
	var duty: float = spec["duty"]
	var td: float = spec["td"] + (0.0 if side == "l" else 0.5)
	var stance := func(s: float) -> PackedFloat32Array:
		var ph := td + s * duty
		return _solve(g, side, _hips(g, spec, ph), _stance_foot(g, spec, side, s))
	# the swing's keys, in phase from toe-off to the next landing, with the stance's own slope at both ends
	var eps := 0.01
	var off: PackedFloat32Array = stance.call(1.0)
	var on: PackedFloat32Array = stance.call(0.0)
	var lift := _scale(_sub(off, stance.call(1.0 - eps)), 1.0 / (eps * duty))
	lift[1] = maxf(lift[1], 0.0)   # (the knee starts folding as the toe leaves, not straightening on into a locked leg)
	var keys := [[0.0, off, lift]]
	for k in spec["swing"]:
		var v := PackedFloat32Array([deg_to_rad(k[1]), deg_to_rad(k[2]), deg_to_rad(k[3]), lerpf(off[3], on[3], k[0])])
		keys.append([k[0] * (1.0 - duty), v, null])
	keys.append([1.0 - duty, on, _scale(_sub(stance.call(eps), on), 1.0 / (eps * duty))])
	for j in range(1, keys.size() - 1):
		keys[j][2] = _scale(_sub(keys[j + 1][1], keys[j - 1][1]), 1.0 / (keys[j + 1][0] - keys[j - 1][0]))
	var out := []
	for i in N:
		var u := fposmod(float(i) / N - td, 1.0)
		if u < duty:
			out.append(stance.call(u / duty))
			continue
		var x := u - duty
		var j := 0
		while j < keys.size() - 2 and x > keys[j + 1][0]:
			j += 1
		var k0: Array = keys[j]
		var k1: Array = keys[j + 1]
		var h: float = k1[0] - k0[0]
		var t: float = (x - k0[0]) / h
		var c := PackedFloat32Array()
		for n in 4:
			var h00 := 2.0 * t * t * t - 3.0 * t * t + 1.0
			var h10 := t * t * t - 2.0 * t * t + t
			var h01 := -2.0 * t * t * t + 3.0 * t * t
			var h11 := t * t * t - t * t
			c.append(h00 * k0[1][n] + h10 * h * k0[2][n] + h01 * k1[1][n] + h11 * h * k1[2][n])
		c[1] = maxf(c[1], deg_to_rad(2.0))   # (no knee bends backward)
		out.append(c)
	return out


static func _sub(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for n in a.size():
		o.append(a[n] - b[n])
	return o


static func _scale(a: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for n in a.size():
		o.append(a[n] * k)
	return o


# Two-bone IK for a stance leg: hip joint to ankle, the knee forward, in the plane through both that is nearest
# upright. Returned as joint angles (as _leg keys them).
static func _solve(g: Dictionary, side: String, hips: Transform3D, foot: Dictionary) -> PackedFloat32Array:
	var L1: float = g["L1"]
	var L2: float = g["L2"]
	var hip := hips * (g["hip_off." + side] as Vector3)
	var ankle: Vector3 = foot["ankle"]
	var to := ankle - hip
	var d := clampf(to.length(), absf(L1 - L2) + 0.01, (L1 + L2) * 0.9995)
	var dir := to.normalized()
	var x := (Vector3.RIGHT - dir * dir.dot(Vector3.RIGHT)).normalized()
	var fwd := dir.cross(x)
	var along := (L1 * L1 - L2 * L2 + d * d) / (2.0 * d)
	var knee := hip + dir * along + fwd * sqrt(maxf(L1 * L1 - along * along, 0.0))
	var tilt := atan2(x.y, x.x)
	var un := Basis(Vector3.BACK, -tilt)
	var th := un * (knee - hip).normalized()
	var sh := un * (ankle - knee).normalized()
	var alpha := atan2(th.z, -th.y)
	var sigma := atan2(sh.z, -sh.y)
	var pitch: float = foot["pitch"]
	return PackedFloat32Array([alpha, alpha - sigma, pitch + sigma - g["shin_rest"], tilt])


# A leg's bone rotations (local, as the animation keys them) from its joint angles.
static func _leg_bones(g: Dictionary, side: String, hips: Transform3D, c: PackedFloat32Array) -> Dictionary:
	var alpha := c[0]
	var sigma := c[0] - c[1]
	var tilt := Basis(Vector3.BACK, c[3])
	var x := tilt * Vector3.RIGHT
	var th := tilt * Vector3(0.0, -cos(alpha), sin(alpha))
	var sh := tilt * Vector3(0.0, -cos(sigma), sin(sigma))
	var thigh := Basis(x, th, x.cross(th))
	var shin := Basis(x, sh, x.cross(sh))
	var pitch: float = c[2] - sigma + g["shin_rest"]
	var foot := Basis(Vector3.RIGHT, pitch) * (g["foot_b." + side] as Basis)
	var toes_rigid := (g["foot_b." + side] as Basis).inverse() * (g["toes_b." + side] as Basis)
	var toes_flat := foot.inverse() * (g["toes_b." + side] as Basis)
	# the toes stay flat on the ground while the heel is up and the ball still down; otherwise they go with the foot
	var on_ball := clampf(pitch / deg_to_rad(8.0), 0.0, 1.0) if _low(g, side, hips, c) else 0.0
	return {
		"upperleg." + side: (hips.basis.inverse() * thigh).get_rotation_quaternion(),
		"lowerleg." + side: (thigh.inverse() * shin).get_rotation_quaternion(),
		"foot." + side: (shin.inverse() * foot).get_rotation_quaternion(),
		"toes." + side: toes_rigid.get_rotation_quaternion().slerp(toes_flat.get_rotation_quaternion(), on_ball),
	}


# Is the ball of this foot down on the ground (from the joint angles)?
static func _low(g: Dictionary, side: String, hips: Transform3D, c: PackedFloat32Array) -> bool:
	var L1: float = g["L1"]
	var L2: float = g["L2"]
	var tilt := Basis(Vector3.BACK, c[3])
	var hip := hips * (g["hip_off." + side] as Vector3)
	var sigma := c[0] - c[1]
	var ankle := hip + tilt * Vector3(0.0, -cos(c[0]), sin(c[0])) * L1 + tilt * Vector3(0.0, -cos(sigma), sin(sigma)) * L2
	var pitch: float = c[2] - sigma + g["shin_rest"]
	var ball_rest: Vector3 = g["ball." + side]
	var ankle_rest: Vector3 = g["ankle." + side]
	var ball := ankle + Basis(Vector3.RIGHT, pitch) * (ball_rest - ankle_rest)
	return ball.y < ball_rest.y + 0.02
