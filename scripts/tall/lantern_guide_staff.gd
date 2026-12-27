# The Lantern Guide's staff and lantern, and his crown (lantern_guide.gd calls these; the lights share one glow); and
# the hands and the held arm that his left fist (and the Veiled Warden's orb hand, veiled_warden.gd) are built with.
#   - his hold (Dec 10, Ted: "The Lantern Guide's hands are bizarre and do some weird clipping shit especially against
#     the lantern staff"): his left arm no longer hangs with the staff jammed along his forearm. ArmHold (a
#     SkeletonModifier3D) bends his elbow and brings his fist forward to his waist, thumb up, the way an old walker holds
#     a tall staff; the fist is a real fist (palm on the wood, each finger three phalanges wrapped round it, the thumb
#     over the front), and the staff is built straight up through it, planted by his left foot while he stands;
#   - the staff (Ted: "L16 style of lantern with more of an L5 handle, but a little more gnarled"): a crooked walking
#     staff of old wood, knotted and twisted, worn smooth where his fist holds it, its top curling out into a crook
#     above his shoulder; rigid in his LEFT fist (K.hang on hand.l: the right hand does the throwing). Built upright
#     in "held space" (model space with his arm in the hold) and carried back into the hand's rest pose;
#   - the lantern (Dec 10, Ted: "Can we make the lantern itself slightly larger?": LANTERN_K, a quarter bigger)
#     hangs from the crook by a ring: a six-sided brass lantern, worn, with a pierced dome cap, warm glass and a candle
#     flame inside that breathes and flickers (TIME in the shader); it swings a little on its ring (the shader turns
#     it about the ring), and a small warm OmniLight (no specular, no fog) sits in it;
#   - the crown ("thorn_lights_halo", "Wayfinder's wreath"; Ted: "Something like H12 but little lights of some kind
#     instead of the flowers"): a thick floating wreath woven of five gilded thorny twigs, its twig ends and sprigs
#     poking out, little lanterns hanging under it and firefly glows drifting round it, each twinkling in its own
#     time (its phase is in its vertex colour). Not the slim braided halo_thorn: this is a nest-thick wreath with
#     lights in it.
# Model space at rest (tall_kit.gd); the crown is built in head-bone space round the hull's top.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const ThrowLayer = preload("res://scripts/throw_layer.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const PALETTE := {
	"wood": "#6b4a2e", "wood_dark": "#2f2015", "wood_worn": "#a27a52",
	"brass": "#c9a04e", "brass_dark": "#5e4218", "brass_hi": "#f6dea0",
	"glass": "#ffcf7a", "flame": "#fff2c2", "glow": "#ffb54d",
	"gold": "#d8b25a", "gold_dark": "#7c5a22", "gold_hi": "#fff0b8",
}

# Part ids (CUSTOM0.w)
const P_WOOD := 0.0
const P_BRASS := 1.0       # COLOR.a 1 plain, 0.5 the pierced cap
const P_GLASS := 2.0
const P_FLAME := 3.0
const P_GOLD := 4.0        # the wreath's twigs (COLOR.r: 1 a thorn)
const P_BEAD := 5.0        # a light's glowing heart (COLOR.g: its phase)

static var _cache := {}


# ================================================================ hands (rigid on the hand bone: no finger bones)
# Built in the rest pose (palm down, the fingers out along +x * side, the thumb toward +z). The palm is the men's
# figure's (M.hand's block, capped at the knuckles); each finger and the thumb are three phalanges laid joint to joint
# (a curled finger bends AT its knuckles, it isn't a bent sausage), a knuckle's swell at each joint, a rounded tip.

const KNUCKLE_X := 1.076
const FINGER_LEN := [0.088, 0.098, 0.093, 0.074]       # index, middle, ring, little
const FINGER_R := [0.0098, 0.0098, 0.0095, 0.0086]
const PHALANX := [0.46, 0.31, 0.23]                    # of a finger's length: proximal, middle, distal
const THUMB_LEN := [0.042, 0.031, 0.026]               # metacarpal (in the ball of the thumb), proximal, distal
const THUMB_R := 0.0118


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func hand_z0() -> float:
	return K.curve(M.ARM_ZS, 1.0) + 0.004


static func finger_root(side: float, f: int) -> Vector3:
	return Vector3(KNUCKLE_X * side, M.ARM_Y - 0.001, hand_z0() + lerpf(0.029, -0.028, f / 3.0))


static func thumb_root(side: float) -> Vector3:
	return Vector3(0.985 * side, M.ARM_Y - 0.006, hand_z0() + 0.032)


# The palm's underside (y) at x along the hand, its middle (no cup): where something held in it can lie.
static func palm_bottom(x: float, d := 0.0) -> float:
	var t := clampf((absf(x) - 0.972) / 0.114, 0.0, 1.0)
	return M.ARM_Y - 0.002 - lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, t)) - d


# The palm: M.hand's block, closed at the knuckles. cup: how far the middle of its underside rises (a cupped hand).
# Its heel runs back into the wrist and narrows there (a flat cap at the wrist's own size stood out of the sleeve's
# skin whenever the wrist bent).
static func palm(b, side: float, d := 0.0, cup := 0.0) -> void:
	var z0 := hand_z0()
	var rings := []
	for i in 10:
		var t := float(i - 1) / 8.0
		var x := lerpf(0.97, 1.086, t) if i > 0 else 0.948
		var shrink := 0.68 if i == 0 else 1.0
		t = maxf(t, 0.0)
		var hw := (lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, t)) - 0.003 * smoothstep(0.85, 1.0, t)) * shrink + d
		var hh := lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, t)) * shrink + d
		var knuck := 0.0025 * g(t - 0.86, 0.1)
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			var yy := up * (hh + (knuck if up > 0.0 else 0.0))
			if up < 0.0:
				yy += cup * up * up * sin(PI * clampf(t * 1.15, 0.0, 1.0))
			ring.append(Vector3(x * side, M.ARM_Y + yy - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, true)


# A finger or the thumb through its joints [root, j1, j2, tip] (three phalanges): straight between the joints, a
# swell at each knuckle, tapering a little, the tip rounded. r: its radius at the root; up: about the back of it.
static func digit(b, joints: Array, r: float, up: Vector3) -> void:
	var j0: Vector3 = joints[0]
	var lead: Vector3 = j0 - ((joints[1] as Vector3) - j0).normalized() * 0.007    # (from inside the palm)
	var pts := [lead]
	for i in joints.size() - 1:
		var a: Vector3 = joints[i]
		var c: Vector3 = joints[i + 1]
		pts.append(a)
		pts.append(a.lerp(c, 0.5))
	pts.append(joints[joints.size() - 1])
	var path := K.spline(pts, 11)
	var n := pts.size() - 1
	var k1 := 3.0 / n
	var k2 := 5.0 / n
	b.round_tube(path, up, 7, func(t: float) -> float:
		var knuckle := 1.0 + 0.09 * g(t - k1, 0.045) + 0.07 * g(t - k2, 0.04)
		var tip := sqrt(maxf(1.0 - pow(smoothstep(0.88, 1.0, t), 2.0) * 0.9, 0.0))
		return r * (1.0 - 0.2 * t) * knuckle * tip)


# A finger's joints curled by `bends` (degrees at its three knuckles, toward the palm), spread (degrees, toward the
# thumb's side) at its root.
static func curled(side: float, f: int, bends: Vector3, spread := 0.0) -> Array:
	var p := finger_root(side, f)
	var out := [p]
	var th := 0.0
	var sp := deg_to_rad(spread)
	for k in 3:
		th += deg_to_rad(bends[k])
		var dirv := Vector3(cos(th) * cos(sp) * side, -sin(th), cos(th) * sin(sp))
		p += dirv * float(FINGER_LEN[f]) * float(PHALANX[k])
		out.append(p)
	return out


# The joints of a digit wrapped round a cylinder (axis through c along `axis`, radius rc out to the digit's middle
# line), in the plane through its root across the axis, starting from `root` and going round by `turn` (+1 or -1 seen
# along the axis): its first bone reaches the round, then each bone is a chord of it, laid far enough out that none
# cuts into what it holds.
static func wrapped(root: Vector3, lens: Array, c: Vector3, axis: Vector3, rc: float, turn: float, drift := Vector3.ZERO) -> Array:
	var ax := axis.normalized()
	var rel := root - c
	var along := rel.dot(ax)
	var q := rel - ax * along
	var e1 := q.normalized()
	var e2 := ax.cross(e1) * turn
	var R := 0.0
	for l in lens.slice(1):
		R = maxf(R, sqrt(rc * rc + float(l) * float(l) * 0.25))
	var dq := q.length()
	var l0: float = lens[0]
	# (the first bone: from the root to the round, a circle-circle meeting in the plane)
	var ang := 0.0
	if dq > 1e-5:
		var ca := (dq * dq + R * R - l0 * l0) / (2.0 * dq * R)
		ang = acos(clampf(ca, -1.0, 1.0))
	var pts := [root]
	for i in lens.size():
		if i > 0:
			ang += 2.0 * asin(clampf(float(lens[i]) / (2.0 * R), -1.0, 1.0))
		var w := float(i + 1) / lens.size()
		pts.append(c + ax * along + (e1 * cos(ang) + e2 * sin(ang)) * R + drift * w)
	return pts


# ================================================================ an arm held in a pose (his staff; the Warden's orb)
# One arm posed to hold something, as a SkeletonModifier3D after the animation and before the rig's crouch
# (choir_cherub.gd's HoldBook, for one arm and any grip): the upper arm, forearm and wrist turned (two-bone IK from the
# skeleton's own rests) so the wrist joint lands on `wrist`, the fingers point along `fingers` and the palm faces
# `palm` (model space, the chest at rest), the elbow toward `pole`. The pose is kept as each bone's turn from its
# parent, so it rides the chest through every gait, the jump and the crouch, and the Wardrobe's turn. One-off actions
# (throws, cheers, punches, hits) let go for their length, easing out and back in.
class ArmHold extends SkeletonModifier3D:
	const HOLDS := ["Idle", "Unarmed_Idle", "Walking", "Running", "Sprint", "Sneak", "Jump"]
	const EASE := 7.0
	const CHAIN := ["upperarm", "lowerarm", "wrist", "hand"]

	var side := 1.0
	var wrist := Vector3.ZERO
	var fingers := Vector3.FORWARD
	var palm := Vector3.UP
	var pole := Vector3(0.3, -0.3, -1.0)
	var _local := {}
	var _w := 1.0
	var _ap: AnimationPlayer = null
	var _looked := false

	static func rests_of(sk: Skeleton3D) -> Dictionary:
		var out := {}
		for n in ["chest", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "upperarm.r", "lowerarm.r", "wrist.r", "hand.r"]:
			var i := sk.find_bone(n) if sk else -1
			out[n] = sk.get_bone_global_rest(i) if i >= 0 else K.rest(n)
		return out

	# Each bone's turn (model space, the chest at rest) for the hold.
	static func deltas(rests: Dictionary, sd: float, W: Vector3, fing: Vector3, palm_n: Vector3, pole_d: Vector3) -> Dictionary:
		var sfx := ".l" if sd > 0.0 else ".r"
		var S: Vector3 = (rests["upperarm" + sfx] as Transform3D).origin
		var E0: Vector3 = (rests["lowerarm" + sfx] as Transform3D).origin
		var W0: Vector3 = (rests["wrist" + sfx] as Transform3D).origin
		var H0: Vector3 = (rests["hand" + sfx] as Transform3D).origin
		var fingers_d := fing.normalized()
		var pl := (palm_n - fingers_d * palm_n.dot(fingers_d)).normalized()
		var a := S.distance_to(E0)
		var bl := E0.distance_to(W0)
		var sw := W - S
		var d := clampf(sw.length(), absf(a - bl) + 0.001, a + bl - 0.001)
		var u := sw.normalized()
		var pn := pole_d.normalized()
		var v := (pn - u * pn.dot(u)).normalized()
		var ca := (a * a + d * d - bl * bl) / (2.0 * a * d)
		var E := S + u * a * ca + v * a * sqrt(maxf(1.0 - ca * ca, 0.0))
		var du := (E - S).normalized()
		var dl := (W - E).normalized()
		var qu := Quaternion((E0 - S).normalized(), du)
		var ql := Quaternion((qu * (W0 - E0).normalized()).normalized(), dl) * qu
		# (the forearm takes most of the palm's turn, so the wrist doesn't wring)
		var pd := Vector3.DOWN
		var p0 := ql * pd
		p0 = (p0 - dl * p0.dot(dl)).normalized()
		var pt := (pl - dl * pl.dot(dl)).normalized()
		var tw := atan2(dl.dot(p0.cross(pt)), p0.dot(pt))
		ql = Quaternion(dl, tw * 0.65) * ql
		var qw := Quaternion((ql * (H0 - W0).normalized()).normalized(), fingers_d) * ql
		var p1 := qw * pd
		p1 = (p1 - fingers_d * p1.dot(fingers_d)).normalized()
		var pt2 := (pl - fingers_d * pl.dot(fingers_d)).normalized()
		qw = Quaternion(fingers_d, atan2(fingers_d.dot(p1.cross(pt2)), p1.dot(pt2))) * qw
		return {"upperarm" + sfx: qu, "lowerarm" + sfx: ql, "wrist" + sfx: qw, "hand" + sfx: qw, "elbow": E}

	# Where a point on the hand at rest goes in the hold (model space, the chest at rest).
	static func hand_map(rests: Dictionary, sd: float, W: Vector3, fing: Vector3, palm_n: Vector3, pole_d: Vector3) -> Transform3D:
		var q: Dictionary = deltas(rests, sd, W, fing, palm_n, pole_d)
		var W0: Vector3 = (rests["wrist" + (".l" if sd > 0.0 else ".r")] as Transform3D).origin
		return Transform3D(Basis(q["hand" + (".l" if sd > 0.0 else ".r")] as Quaternion), W) * Transform3D(Basis(), -W0)

	func _setup(sk: Skeleton3D) -> void:
		var rests := rests_of(sk)
		var q := deltas(rests, side, wrist, fingers, palm, pole)
		var sfx := ".l" if side > 0.0 else ".r"
		var parent_b := (rests["chest"] as Transform3D).basis
		for c in CHAIN:
			var n: String = c + sfx
			var bi := sk.find_bone(n)
			if bi < 0:
				return
			var gb := Basis(q[n] as Quaternion) * (rests[n] as Transform3D).basis
			_local[bi] = (parent_b.inverse() * gb).get_rotation_quaternion()
			parent_b = gb

	func _holding() -> bool:
		if not _looked:
			_looked = true
			var n: Node = get_skeleton()
			while n != null and _ap == null:
				for c in n.get_children():
					if c is AnimationPlayer:
						_ap = c
				n = n.get_parent()
		if _ap == null or _ap.current_animation == "":
			return true
		var a: String = ThrowLayer.now(_ap)[0]
		for h: String in HOLDS:
			if a.begins_with(h):
				return true
		return false

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _local.is_empty():
			_setup(sk)
		_w = move_toward(_w, 1.0 if _holding() else 0.0, clampf(delta, 0.0, 0.1) * EASE)
		if _w <= 0.001:
			return
		for bi: int in _local:
			sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp(_local[bi], _w))


# ================================================================ his hold, his fist, and the staff in it

# His left arm's hold (model space, the chest at rest): the fist at his waist out by his side, a little forward,
# the forearm sloping down to it from an elbow kept back by his side, the thumb straight up (fingers and palm level).
const HOLD_WRIST := Vector3(0.375, 1.5, 0.16)       # (forearm level and the wrist straight: no bend for the sleeve to show)
const HOLD_FINGERS := Vector3(0.1, 0.0, 1.0)
const HOLD_PALM := Vector3(-1.0, 0.0, 0.1)
const HOLD_POLE := Vector3(0.3, -1.0, -0.3)

# The grip at rest: the shaft runs across his palm (along +z, the thumb's way), just under it, near the knuckles.
const STAFF_R := 0.0205        # the shaft where he holds it (worn round and smooth)
const GRIP_X := 1.047


static func grip_c() -> Vector3:
	return Vector3(GRIP_X, palm_bottom(GRIP_X) - STAFF_R - 0.0012, hand_z0())


static func hold() -> ArmHold:
	var h := ArmHold.new()
	h.name = "StaffHold"
	h.side = 1.0
	h.wrist = HOLD_WRIST
	h.fingers = HOLD_FINGERS
	h.palm = HOLD_PALM
	h.pole = HOLD_POLE
	return h


# Rest (his left hand at rest) -> held space (model space with the arm in the hold): the staff is built upright there.
static func held() -> Transform3D:
	if not _cache.has("held"):
		_cache["held"] = ArmHold.hand_map(ArmHold.rests_of(null), 1.0, HOLD_WRIST, HOLD_FINGERS, HOLD_PALM, HOLD_POLE)
	return _cache["held"]


# The fist round the staff (lantern_guide.gd's body, skinned to the hand): the palm lying on the wood, four fingers
# each wrapped round it in three bones, the little finger nearest his wrist's side of the grip; the thumb round the
# front of the shaft above the index finger, its tip over the index's middle bone.
static func fist(b, d := 0.0) -> void:
	palm(b, 1.0, d, 0.002)
	var c := grip_c()
	var ax := Vector3(0, 0, 1)
	for f in 4:
		var root := finger_root(1.0, f)
		var L: float = FINGER_LEN[f]
		var lens := [L * PHALANX[0], L * PHALANX[1], L * PHALANX[2]]
		var r: float = FINGER_R[f] + d
		var pts := wrapped(root, lens, c, ax, STAFF_R + r + 0.0012, -1.0, Vector3(0, 0, lerpf(0.002, -0.002, f / 3.0)))
		digit(b, pts, r, Vector3(0, 0, 1))
	# the thumb: from the ball of his thumb over the top of the shaft, then down round its front beside the index
	var tr := thumb_root(1.0)
	var rt := THUMB_R + d
	var tc := c + Vector3(0, 0, 0.046 - c.z + hand_z0())
	var tpts := wrapped(tr, THUMB_LEN, Vector3(c.x, c.y, tr.z), ax, STAFF_R + rt + 0.0015, 1.0)
	# (it sits beyond the index finger along the shaft, its tip turning in over the index's middle bone)
	for i in tpts.size():
		var w := float(i) / (tpts.size() - 1)
		var p: Vector3 = tpts[i]
		p.z = lerpf(tr.z, tc.z, smoothstep(0.0, 0.5, w)) - 0.006 * smoothstep(0.6, 1.0, w)
		tpts[i] = p
	digit(b, tpts, rt, Vector3(0, 0, 1))


# The staff's foot and top in held space (model units; the ground is 0).
const FOOT_Y := 0.045           # (his idle stands a little lower than the rest pose: this meets the ground)
const TOP_Y := 2.2             # where the shaft turns into the crook (over his shoulder)
const CROOK_R := 0.072
const LANTERN_K := 1.25        # the lantern a quarter bigger than v0.12.19's
const LANTERN_H := 0.15 * LANTERN_K
const LANTERN_R := 0.05 * LANTERN_K


# The shaft's line in held space: straight up through his fist.
static func _axis_w() -> Vector3:
	return held() * grip_c()


# The shaft at height y in held space: wandering and crooked, but straight through his fist (and less so near the top).
static func _shaft_pt(y: float) -> Vector3:
	var A := _axis_w()
	var s := y - A.y
	var calm := smoothstep(0.05, 0.2, absf(s))
	var wx := (K.noise2(s * 3.2, 1.0) - 0.5) * 0.05 * calm
	var wz := ((K.noise2(s * 3.2, 7.0) - 0.5) * 0.05 + 0.012 * sin(s * 5.0)) * calm
	var k := smoothstep(TOP_Y - A.y + 0.02, TOP_Y - A.y - 0.22, s) * 0.7 + 0.3
	return Vector3(A.x + wx * k, y, A.z + wz * k)


# Where the lantern's ring hangs, in held space (the crook's end, out from him).
static func _hang_w() -> Vector3:
	var cc := _shaft_pt(TOP_Y) + Vector3.RIGHT * CROOK_R
	var ph := -0.25
	return cc + Vector3(cos(ph), sin(ph), 0.0) * CROOK_R * 0.9 + Vector3.DOWN * 0.012


# Where the lantern's ring hangs and its down, at rest on his hand (for the shader and the light).
static func hang_point() -> Vector3:
	return held().affine_inverse() * _hang_w()


static func hang_down() -> Vector3:
	return (held().affine_inverse().basis * Vector3.DOWN).normalized()


static func add(sk: Skeleton3D) -> void:
	var mount := K.hang(sk, "hand.l", "LG_Staff", _staff_mesh(), material())
	var l := OmniLight3D.new()
	l.name = "LanternLight"
	l.light_color = Color(1.0, 0.74, 0.4)
	l.light_energy = 0.6
	l.omni_range = 1.5
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.shadow_enabled = false
	l.position = K.space("hand.l") * (hang_point() + hang_down() * 0.105 * LANTERN_K)
	mount.add_child(l)


# ================================================================ the staff and the lantern

static func _staff_mesh() -> ArrayMesh:
	if _cache.has("staff"):
		return _cache["staff"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	var A := _axis_w()
	var gy := A.y
	var U := Vector3.UP
	var E1 := Vector3.RIGHT        # (out, away from him)
	var E2 := Vector3.BACK         # (his front)
	# the shaft from the floor up to the crook, wandering and crooked (straight and smooth through his fist), then
	# the crook curling over and out
	var path := []
	var n := 30
	for i in n + 1:
		path.append(_shaft_pt(lerpf(FOOT_Y, TOP_Y, float(i) / n)))
	var top: Vector3 = path[path.size() - 1]
	var cc := top + E1 * CROOK_R
	for i in range(1, 15):
		var ph := lerpf(PI, -0.95, float(i) / 14.0)
		var r := CROOK_R * (1.0 - 0.12 * float(i) / 14.0)
		path.append(cc + (E1 * cos(ph) + U * sin(ph)) * r + E2 * 0.01 * sin(float(i) * 0.5))
	var pc := path.size()
	var t_grip := float(n) * (gy - FOOT_Y) / (TOP_Y - FOOT_Y) / (pc - 1)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_WOOD)
	b.sweep(path, E2, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (pc - 1)
		var a := TAU * j / 10.0
		var smooth := smoothstep(0.035, 0.075, absf(t - t_grip))       # (worn round where he holds it)
		var knots := 0.3 * exp(-pow((t - 0.12) / 0.018, 2.0)) + 0.26 * exp(-pow((t - 0.58) / 0.016, 2.0)) \
				+ 0.3 * exp(-pow((t - 0.74) / 0.016, 2.0)) + 0.36 * exp(-pow((t - 0.82) / 0.02, 2.0))
		var r := STAFF_R * (lerpf(0.8, 1.0, smoothstep(0.0, 0.2, t)) + knots * smooth * (0.55 + 0.45 * sin(a * 2.0 + t * 11.0)))
		r *= 1.0 + (0.09 * sin(a * 3.0 + t * 56.0) + 0.04 * sin(a * 5.0 - t * 28.0)) * smooth    # twisted ridges
		r *= 1.0 - 0.45 * smoothstep(0.92, 1.0, t)                                                # (the crook's end, cut round)
		return Vector2(cos(a), sin(a)) * r, true)
	# a broken-off side shoot below the crook, and a little stub lower down
	for sh: Array in [[0.42, 0.06, 0.0115, 1.0], [-0.5, 0.04, 0.009, -1.0]]:
		var base := Vector3(A.x, gy + float(sh[0]), A.z)
		var dirv: Vector3 = (U * 0.6 + E2 * float(sh[3]) * 0.8 - E1 * 0.2).normalized()
		var L: float = sh[1]
		var r0: float = sh[2]
		b.group()
		b.round_tube([base, base + dirv * L * 0.5, base + dirv * L], E1, 7, func(t: float) -> float: return r0 * (1.0 - 0.4 * t))
	_lantern(b, _hang_w(), Vector3.DOWN, E1, E2, LANTERN_K)
	# back into the hand's rest pose (the mesh rides hand.l)
	var back := held().affine_inverse()
	for i in b.v.size():
		b.v[i] = back * b.v[i]
	_cache["staff"] = b.commit_rigid()
	return _cache["staff"]


# The lantern hanging from hp along D (down), X and Z across, k its size (1: v0.12.19's).
static func _lantern(b, hp: Vector3, D: Vector3, X: Vector3, Z: Vector3, k: float) -> void:
	b.paint(Color(1, 1, 1, 1), P_BRASS)
	b.group()
	_torus(b, hp + D * 0.002 * k, Z, 0.012 * k, 0.0028 * k, 12, 5)
	var top := hp + D * 0.035 * k
	# the bail: a wire loop from the ring to the cap
	var bail := []
	for i in 9:
		var a := lerpf(-1.25, 1.25, float(i) / 8.0)
		bail.append(top - D * 0.032 * k + X * sin(a) * 0.03 * k + D * (1.0 - cos(a)) * 0.012 * k)
	b.group()
	b.round_tube(bail, Z, 5, func(_t: float) -> float: return 0.0022 * k, false)
	# the cap: a finial, a dome (pierced: alpha 0.5), a skirt; six posts, a base with a foot ring
	var H := 0.15 * k
	var R := 0.05 * k
	var up := -D
	b.group()
	_lathe(b, top, D, X, [[0.0, -0.012 * k], [0.006 * k, -0.012 * k], [0.008 * k, -0.004 * k], [0.012 * k, 0.0]], 8)
	b.paint(Color(1, 1, 1, 0.5), P_BRASS)
	b.group()
	_lathe(b, top, D, X, [[0.012 * k, 0.0], [R * 0.55, 0.008 * k], [R * 0.85, 0.022 * k], [R * 1.08, 0.036 * k], [R * 1.12, 0.042 * k]], 14, 6)
	b.paint(Color(1, 1, 1, 1), P_BRASS)
	b.group()
	_lathe(b, top, D, X, [[R * 1.12, 0.042 * k], [R * 1.12, 0.048 * k], [R * 0.95, 0.05 * k]], 14, 6)
	var g0 := top + D * 0.05 * k
	var g1 := top + D * (H - 0.022 * k)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var o := (X * cos(a) + Z * sin(a)) * R * 0.97
		b.group()
		b.round_tube([g0 + o, g1 + o], up, 5, func(_t: float) -> float: return 0.0036 * k, true)
	b.group()
	_lathe(b, g1, D, X, [[R * 1.02, 0.0], [R * 1.08, 0.004 * k], [R * 1.08, 0.014 * k], [R * 0.9, 0.02 * k], [R * 0.7, 0.024 * k], [0.0, 0.026 * k]], 14, 6)
	# the glass: six panes between the posts (a prism a little inside them)
	b.paint(Color(1, 1, 1, 1), P_GLASS)
	b.group()
	var rings := []
	for e in [g0, g1]:
		var ring := []
		for i in 6:
			var a := TAU * i / 6.0
			ring.append(e + (X * cos(a) + Z * sin(a)) * R * 0.92)
		rings.append(ring)
	b.tube(rings, false)
	# the candle and its flame
	b.paint(Color(1, 1, 1, 0.3), P_FLAME)
	b.group()
	_lathe(b, g1, D, X, [[0.012 * k, 0.0], [0.012 * k, -0.045 * k], [0.0, -0.047 * k]], 8)
	b.paint(Color(1, 1, 1, 1), P_FLAME)
	b.group()
	var fc := g1 - D * 0.058 * k
	b.blob(fc, 6, 8, func(d: Vector3) -> Vector3:
		var u := d.dot(up)
		var w := 0.0085 * k * (1.0 - 0.55 * maxf(u, 0.0))
		return (d - up * u) * w + up * u * (0.019 * k if u > 0.0 else 0.008 * k))


# A ring round c in the plane facing nrm.
static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5) -> void:
	var a0 := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
	var a1 := nrm.cross(a0).normalized()
	var path := []
	for i in n + 1:
		var t := TAU * i / n
		path.append(c + (a0 * cos(t) + a1 * sin(t)) * R)
	b.round_tube(path, nrm, m, func(_t: float) -> float: return r, false)


# Lathe: a profile [radius, distance along axis] round `axis` from c.
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, _flat := 0) -> void:
	var ax := axis.normalized()
	var e1 := (x0 - ax * x0.dot(ax)).normalized()
	var e2 := ax.cross(e1)
	var rings := []
	for p: Array in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + ax * float(p[1]) + (e1 * cos(a) + e2 * sin(a)) * maxf(float(p[0]), 0.0002))
		rings.append(ring)
	b.tube(rings, false)


# ================================================================ the crown: the Wayfinder's wreath

const HALO_R := 0.15           # the wreath's middle line (head-bone units, for a head as wide as his)
const HALO_CLEAR := 0.075      # its middle over the top of the head
const HALO_TILT := -0.2
const N_LIGHTS := 6            # little lanterns hanging under it
const N_FLIES := 7             # firefly glows round it


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "WayfinderWreath"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Wreath"
	holder.position = Vector3(0, top + HALO_CLEAR * k, (z0 + z1) * 0.5 - 0.02 * k)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Twigs"
	mi.mesh = _wreath_mesh()
	mi.material_override = material()
	holder.add_child(mi)
	var gl := MeshInstance3D.new()
	gl.name = "Glows"
	gl.mesh = _glow_mesh()
	gl.material_override = glow_material()
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(gl)
	var l := OmniLight3D.new()
	l.name = "WreathLight"
	l.light_color = Color(1.0, 0.8, 0.45)
	l.light_energy = 0.25
	l.omni_range = 0.7
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, -0.02, 0.05)
	holder.add_child(l)
	return n


# The wreath's lights: [place round it (radians), kind (0 a hanging lantern, 1 a firefly), phase]
static func _lights() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	var out := []
	for i in N_LIGHTS:
		out.append([TAU * (i + 0.5) / N_LIGHTS + rng.randf_range(-0.12, 0.12), 0, rng.randf()])
	for i in N_FLIES:
		out.append([TAU * (i + 0.15) / N_FLIES + rng.randf_range(-0.2, 0.2), 1, rng.randf()])
	return out


static func _ring_pt(a: float, r := HALO_R) -> Vector3:
	return Vector3(sin(a) * r, 0.0, cos(a) * r)


static func _wreath_mesh() -> ArrayMesh:
	if _cache.has("wreath"):
		return _cache["wreath"]
	var b := K.Bag.new()
	b.use(["head"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9122026
	# five twigs woven round the ring, each wandering round its middle line at its own rate
	b.paint(Color(0, 0, 0, 1), P_GOLD)
	var npt := 48
	for t in 5:
		var ph := TAU * t / 5.0
		var turns: float = [5.0, -4.0, 6.0, -5.0, 3.0][t]
		var path := []
		for i in npt + 1:
			var a := TAU * i / npt
			var w := a * turns + ph
			var rr := 0.0135 + 0.005 * K.noise2(a * 3.0 + t * 5.0, 2.0)
			var out := Vector3(sin(a), 0.0, cos(a))
			path.append(_ring_pt(a) + out * cos(w) * rr + Vector3.UP * sin(w) * rr * 0.8)
		b.group()
		var r0 := 0.0058 + 0.0014 * float(t % 2)
		b.round_tube(path, Vector3.UP, 4, func(u: float) -> float: return r0 * (1.0 + 0.18 * sin(u * 97.0 + t)), false)
	# thorns: little hooked cones off the twigs, pointing every way but in
	for i in 32:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / 32.0
		var out := Vector3(sin(a), 0.0, cos(a))
		var tang := Vector3(cos(a), 0.0, -sin(a))
		var el := rng.randf_range(-1.2, 1.4)
		var dirv := (out * cos(el) + Vector3.UP * sin(el) + tang * rng.randf_range(-0.6, 0.6)).normalized()
		var base := _ring_pt(a) + (out * cos(el) + Vector3.UP * sin(el) * 0.8) * 0.012
		var L := rng.randf_range(0.009, 0.016)
		b.paint(Color(1, 0, 0, 1), P_GOLD)
		b.group()
		b.round_tube([base - dirv * 0.002, base + dirv * L * 0.55, base + dirv * L + tang * 0.002], tang, 3,
				func(u: float) -> float: return 0.0028 * (1.0 - u) + 0.0002)
	# sprigs: twig ends poking out of the weave, forking once, with a curl at the tip
	b.paint(Color(0, 0, 0, 1), P_GOLD)
	for i in 12:
		var a := TAU * (i + 0.5 + rng.randf_range(-0.25, 0.25)) / 12.0
		var out := Vector3(sin(a), 0.0, cos(a))
		var tang := Vector3(cos(a), 0.0, -sin(a)) * (1.0 if i % 2 == 0 else -1.0)
		var el := rng.randf_range(-0.2, 0.9)
		var d0 := (out * cos(el) * 0.7 + Vector3.UP * sin(el) + tang * 0.7).normalized()
		var p0 := _ring_pt(a) + out * 0.006
		var L := rng.randf_range(0.03, 0.05)
		var pts := []
		for kk in 6:
			var u := float(kk) / 5.0
			var bend := (Vector3.UP * 0.5 + out * 0.5) * u * u * 0.012
			pts.append(p0 + d0 * L * u + bend)
		b.group()
		b.round_tube(pts, Vector3.UP, 4, func(u: float) -> float: return 0.0034 * (1.0 - 0.75 * u))
		var fk: Vector3 = pts[3]
		var d1 := (d0 + out * 0.6 - tang * 0.8).normalized()
		b.group()
		b.round_tube([fk, fk + d1 * L * 0.25, fk + d1 * L * 0.45 + Vector3.UP * 0.004], Vector3.UP, 4,
				func(u: float) -> float: return 0.0022 * (1.0 - 0.7 * u))
	# the little lanterns hanging under it (brass, a glowing bead inside) and the fireflies' glowing bodies
	for L: Array in _lights():
		var a: float = L[0]
		var ph: float = L[2]
		var out := Vector3(sin(a), 0.0, cos(a))
		if int(L[1]) == 0:
			var hp := _ring_pt(a) + Vector3.DOWN * 0.012
			var c := hp + Vector3.DOWN * 0.03
			b.paint(Color(1, 1, 1, 1), P_BRASS)
			b.group()
			b.round_tube([hp + Vector3.UP * 0.004, c + Vector3.UP * 0.012], out, 4, func(_u: float) -> float: return 0.0012, false)
			b.group()
			_lathe(b, c + Vector3.UP * 0.012, Vector3.DOWN, out, [[0.0, -0.003], [0.007, 0.0], [0.0095, 0.004]], 6)
			b.group()
			_lathe(b, c + Vector3.DOWN * 0.011, Vector3.DOWN, out, [[0.0095, 0.0], [0.007, 0.003], [0.0, 0.004]], 6)
			for kk in 3:
				var aa := TAU * kk / 3.0 + a
				var o := Vector3(sin(aa), 0.0, cos(aa)) * 0.009
				b.group()
				b.round_tube([c + o + Vector3.UP * 0.008, c + o + Vector3.DOWN * 0.011], out, 3, func(_u: float) -> float: return 0.0011, false)
			b.paint(Color(1, ph, 0, 1), P_BEAD)
			b.group()
			b.blob(c, 4, 6, func(d: Vector3) -> Vector3: return d * Vector3(0.0068, 0.009, 0.0068))
		else:
			var c := _fly_pt(a, ph)
			b.paint(Color(1, ph, 1, 1), P_BEAD)
			b.group()
			b.blob(c, 4, 6, func(d: Vector3) -> Vector3: return d * 0.0042)
	_cache["wreath"] = b.commit_rigid()
	return _cache["wreath"]


static func _fly_pt(a: float, ph: float) -> Vector3:
	var out := Vector3(sin(a), 0.0, cos(a))
	return _ring_pt(a) + out * (0.022 + 0.014 * ph) + Vector3.UP * lerpf(-0.012, 0.03, fposmod(ph * 7.3, 1.0))


# The glows: a camera-facing square round each light (additive), its middle and phase in COLOR / UV2.
static func _glow_mesh() -> ArrayMesh:
	if _cache.has("glow"):
		return _cache["glow"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for L: Array in _lights():
		var a: float = L[0]
		var ph: float = L[2]
		var fly := int(L[1]) == 1
		var c := _fly_pt(a, ph) if fly else _ring_pt(a) + Vector3.DOWN * 0.042
		var s := 0.03 if fly else 0.045
		var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for q: Vector2 in corners:
			st.set_color(Color(ph, 1.0 if fly else 0.0, s, 1))
			st.set_uv(q)
			st.add_vertex(c)
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-0.3, -0.2, -0.3), Vector3(0.6, 0.4, 0.6))
	_cache["glow"] = m
	return m


static func glow_material() -> ShaderMaterial:
	var params := {"glow_col": Color(PALETTE["glow"])}
	return K.material("lantern_guide_glow", GLOW_SHADER, params)


const GLOW_SHADER := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 glow_col;
varying float ph;
varying float fly;
void vertex() {
	ph = COLOR.r;
	fly = COLOR.g;
	vec3 c = VERTEX;
	if (fly > 0.5) {
		// a firefly drifts a little round its place
		float t = TIME * 0.6 + ph * 40.0;
		c += vec3(sin(t * 1.3), sin(t * 0.9 + 1.0) * 0.8, cos(t * 1.1)) * 0.006;
	}
	vec3 cv = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
	float s = COLOR.b * length(MODEL_MATRIX[0].xyz);
	cv.xy += UV * s;
	POSITION = PROJECTION_MATRIX * vec4(cv, 1.0);
}
void fragment() {
	float r = length(UV);
	float tw;
	if (fly > 0.5) {
		// a firefly: slow pulses, dark between them, each out of step
		float t = fract(TIME * 0.23 + ph * 7.0);
		tw = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.25, 0.55, t));
	} else {
		// a little lantern: steady, a candle's flicker in it
		tw = 0.75 + 0.15 * sin(TIME * 7.0 + ph * 30.0) + 0.1 * sin(TIME * 13.0 + ph * 11.0);
	}
	float g = exp(-r * r * 9.0) * (1.0 - smoothstep(0.7, 1.0, r));
	vec3 c = pow(glow_col, vec3(2.2)) * g * tw * 1.4;
	// premultiplied, mostly added light: a little alpha so the glow also shows on a see-through
	// background (the Wardrobe's baked pictures drew black squares with blend_add)
	ALBEDO = c;
	ALPHA = clamp(g * tw, 0.0, 1.0) * 0.35;
}
"""


static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	params["hang"] = hang_point()
	params["down"] = hang_down()
	var back := held().affine_inverse().basis
	params["sw1"] = (back * Vector3.RIGHT).normalized()
	params["sw2"] = (back * Vector3.BACK).normalized()
	params["ls"] = LANTERN_K
	params["grip_pt"] = grip_c()
	return K.material("lantern_guide_staff", SHADER, params)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 wood_col; uniform vec3 wood_dark_col; uniform vec3 wood_worn_col;
uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col;
uniform vec3 glass_col; uniform vec3 flame_col; uniform vec3 glow_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 hang;
uniform vec3 down;
uniform vec3 sw1;
uniform vec3 sw2;
uniform float ls;
uniform vec3 grip_pt;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying float lantern;

vec3 rot(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the lantern swings a little on its ring (everything hanging under the ring point)
	vec3 d = rp - hang;
	lantern = step(0.5, part) * step(part, 3.5) * step(0.004, dot(d, down)) * step(length(d), 0.25 * ls);
	if (lantern > 0.5) {
		float a = 0.05 * sin(TIME * 1.7) + 0.025 * sin(TIME * 2.9 + 1.0);
		float b = 0.04 * sin(TIME * 1.3 + 2.0);
		vec3 ax1 = sw1;
		vec3 ax2 = sw2;
		vec3 q = rot(rot(VERTEX - hang, ax1, a), ax2, b);
		NORMAL = rot(rot(NORMAL, ax1, a), ax2, b);
		VERTEX = hang + q;
	}
	if (part > 2.5 && part < 3.5 && vcol.a > 0.9) {
		// the flame breathes and leans
		float f = 1.0 + 0.12 * sin(TIME * 9.0) + 0.07 * sin(TIME * 15.0 + 1.0);
		vec3 c = hang + down * 0.113 * ls;
		vec3 dd = VERTEX - c;
		VERTEX = c + dd + down * dot(dd, down) * (f - 1.0);
	}
}

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h3(vec3 p) { ivec3 i = ivec3(floor(p)); return float(hu(uint(i.x) * 73856093u ^ hu(uint(i.y) * 19349663u ^ hu(uint(i.z) * 83492791u)))) / 4294967295.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// polished metal indoors or out: the light faked from the reflected view
vec3 metalc(vec3 n, vec3 v, mat4 ivm, vec3 lo, vec3 mid, vec3 hi) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	return mix(mix(lo, mid, 0.35 + 0.65 * sky), hi, fres * 0.4 + 0.3 * pow(sky, 6.0));
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	vec3 c;
	float rough = 0.7;
	float metal = 0.0;
	float spec = 0.4;
	vec3 emit = vec3(0.0);
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	// the candle's light on the inside of the lantern (and a warm wash on the brass near it)
	vec3 flame_at = hang + down * 0.105 * ls;
	float near_flame = lantern * (1.0 - smoothstep(0.03 * ls, 0.09 * ls, length(rp - flame_at)));
	if (part < 0.5) {
		// old wood: grain along the staff, dark in the cracks, worn pale and smooth where his fist holds it
		vec3 q = rp * vec3(1.0);
		float grain = n3(vec3(q.x * 40.0, q.y * 40.0, q.z * 40.0) + vec3(n3(q * 9.0) * 3.0));
		float streak = n3(vec3(rp.x * 260.0, rp.y * 26.0, rp.z * 260.0));
		c = mix(wood_dark_col, wood_col, 0.45 + 0.55 * smoothstep(0.2, 0.8, grain));
		c *= 0.82 + 0.25 * streak;
		float crack = smoothstep(0.62, 0.7, n3(vec3(rp.x * 300.0, rp.y * 60.0, rp.z * 300.0)));
		c = mix(c, wood_dark_col * 0.6, crack * 0.6);
		float worn = 1.0 - smoothstep(0.05, 0.12, length(rp - grip_pt));
		c = mix(c, wood_worn_col, worn * 0.55);
		rough = mix(0.78, 0.45, worn);
		spec = 0.3;
	} else if (part < 1.5) {
		// worn brass: darker in the hollows, a patina of age, rubbed bright on the edges
		vec3 m = metalc(nv, VIEW, INV_VIEW_MATRIX, brass_dark_col, brass_col, brass_hi_col);
		float pat = smoothstep(0.45, 0.75, n3(rp * 180.0));
		c = mix(m, brass_dark_col * vec3(0.8, 0.95, 0.8), pat * 0.4);
		metal = 0.55;
		rough = mix(0.32, 0.6, pat);
		if (vcol.a < 0.75) {
			// the pierced cap: rows of little star holes, lit from inside
			float ang = atan(dot(rp - hang, sw1), dot(rp - hang, sw2));
			vec2 g = vec2(ang * 3.0, length(rp - hang) * 110.0 / ls);
			vec2 f = fract(g) - 0.5;
			float hole = 1.0 - smoothstep(0.16, 0.24, length(f));
			c = mix(c, vec3(1.0, 0.8, 0.45), hole);
			emit += glow_col * hole * 1.6;
			metal *= 1.0 - hole;
		}
		emit += brass_col * 0.06 + glow_col * near_flame * 0.4;
	} else if (part < 2.5) {
		// warm glass with the candle behind it: brightest round the flame's height, a little bubbly
		float d = length(rp - flame_at);
		float g = exp(-d * d * 500.0 / (ls * ls));
		float bub = smoothstep(0.7, 0.85, n3(rp * 900.0));
		float fl = 0.85 + 0.1 * sin(TIME * 7.0) + 0.05 * sin(TIME * 17.0 + 2.0);
		c = glass_col * (0.6 + 0.4 * g);
		emit = glass_col * (0.55 + 1.6 * g) * fl + vec3(0.1) * bub;
		rough = 0.08;
		spec = 0.7;
		c = mix(c, vec3(1.0), pow(1.0 - facing, 3.0) * 0.4);
	} else if (part < 3.5) {
		if (vcol.a < 0.5) {
			// the candle's wax, glowing a little through
			c = vec3(0.96, 0.9, 0.78);
			emit = glow_col * 0.25;
			rough = 0.5;
		} else {
			c = flame_col;
			emit = flame_col * 3.0;
		}
	} else if (part < 4.5) {
		// the wreath's gilded twigs: worn gold over dark wood, brighter on the thorns' points
		vec3 m = metalc(nv, VIEW, INV_VIEW_MATRIX, gold_dark_col, gold_col, gold_hi_col);
		float wear = smoothstep(0.5, 0.75, n3(rp * 140.0));
		float bark = n3(vec3(rp.x * 600.0, rp.y * 120.0, rp.z * 600.0));
		c = mix(m, wood_dark_col * 1.2, wear * 0.45) * (0.88 + 0.2 * bark);
		metal = mix(0.55, 0.1, wear * 0.45);
		rough = mix(0.35, 0.7, wear);
		emit = gold_col * 0.07 + glow_col * 0.05;
		c = mix(c, gold_hi_col, vcol.r * 0.25);
	} else {
		// a light's glowing heart: a little lantern's steady flicker, or a firefly's pulse, each in its own time
		float ph = vcol.g;
		float tw;
		if (vcol.b > 0.5) {
			float t = fract(TIME * 0.23 + ph * 7.0);
			tw = 0.15 + 0.85 * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.25, 0.55, t));
		} else {
			tw = 0.8 + 0.12 * sin(TIME * 7.0 + ph * 30.0) + 0.08 * sin(TIME * 13.0 + ph * 11.0);
		}
		c = mix(glow_col, flame_col, 0.5);
		emit = mix(glow_col, flame_col, 0.4) * 2.6 * tw;
		rough = 0.3;
	}
	emit += glow_col * near_flame * 0.25 * step(part, 0.5);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
}
"""
