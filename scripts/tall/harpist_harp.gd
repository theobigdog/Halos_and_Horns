# The Harpist's harp, her two hands, and how she holds it (harpist.gd puts these on; her brief: "a golden lap harp, a
# proper harp, held properly in every gait").
#   - the harp: a real lap harp's three sides. The SOUNDBOX leans on her left shoulder and runs down and away from her,
#     widening to its foot (a rounded gold back, a pale honey soundboard with a string rib and a painted laurel); the
#     PILLAR stands up from the foot, fluted, to a carved head (acanthus leaves, a scroll on each side); the curved NECK
#     (the harmonic curve) joins the two along the top and carries the tuning pins. STRINGS_N strings run from the rib
#     up to their pins, all parallel to the pillar, the C strings red and the F strings teal as on a real harp. It stands
#     in one upright plane that starts at her shoulder and goes forward and out to her left (PSI), so her face, her bust
#     and the wings are all behind it.
#   - her hold (HoldHarp, a SkeletonModifier3D after the animation, before the rig's crouch; the two-bone IK is
#     lantern_guide_staff.gd's ArmHold.deltas): the LEFT arm goes round the outside of the harp and grips the pillar, and
#     never lets go: the harp rides her chest, so it stays in that fist through every gait, the jump, the crouch and the
#     throw. The RIGHT hand is at the strings; for a one-off (a throw, a cheer, a hit) it leaves them, does it, and comes
#     back (early in a throw's follow-through, so it never swings through the harp). Standing still it drifts slowly
#     along the strings: she is playing.
#   - the strings are at least about a pixel wide at any distance (the vertex shader widens them), so they never shimmer.
# Model space at rest (tall_kit.gd), skinned to the chest alone.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const ThrowLayer = preload("res://scripts/throw_layer.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")

const PALETTE := {
	"gold": "#f3b63e", "gold_dark": "#96611a", "gold_hi": "#fff0c0",
	"board": "#f3dca4", "string": "#fff4d6", "string_c": "#d4583f", "string_f": "#1f9a98", "gem": "#25b3ad",
}

# Part ids (CUSTOM0.w)
const P_GOLD := 0.0        # COLOR.a 1 plain; 0.7 the fluted pillar (UV.x round it); 0.4 the soundbox's back (UV)
const P_BOARD := 1.0       # the soundboard: UV.x across (-1 .. 1), UV.y down it
const P_STRING := 2.0      # COLOR.rgb as seen, COLOR.a its place in the row
const P_GEM := 3.0

# ---------------------------------------------------------------- where it stands
# Harp space: h out from her along the plane, y up, n across it (+ her left, the outer side).
const PSI := 0.62                               # the plane's turn from straight ahead toward her left
const P0 := Vector3(0.165, 0.0, 0.2)            # h 0: just in front of her left shoulder
const SB_TOP := Vector2(0.015, 1.87)            # the soundboard's middle line, its top ...
const SB_BOT := Vector2(0.325, 1.3)             # ... and bottom
const PIL_BOT := Vector2(0.352, 1.29)
const PIL_TOP := Vector2(0.428, 2.115)
const NECK_PTS := [Vector2(0.03, 1.838), Vector2(0.008, 1.872), Vector2(-0.001, 1.915), Vector2(0.022, 1.96), Vector2(0.075, 1.985),
		Vector2(0.155, 1.984), Vector2(0.24, 1.996), Vector2(0.32, 2.045), Vector2(0.385, 2.108), Vector2(0.43, 2.135)]
const STRINGS_N := 17
const GRIP_Y := 1.565                           # her left fist's height on the pillar
const PIL_R := 0.0195
const PIN_N := -0.0225                          # the strings hang off the neck's inner face (the side seen from her front)

static var _cache := {}


static func dir_h() -> Vector3:
	return Vector3(sin(PSI), 0.0, cos(PSI))


static func dir_n() -> Vector3:
	return Vector3(cos(PSI), 0.0, -sin(PSI))


static func hp(q: Vector2, n := 0.0) -> Vector3:
	return P0 + dir_h() * q.x + Vector3.UP * q.y + dir_n() * n


static func dv(q: Vector2) -> Vector3:
	return dir_h() * q.x + Vector3.UP * q.y


# The strings' (and the pillar's) direction, up.
static func up_dir() -> Vector2:
	return (PIL_TOP - PIL_BOT).normalized()


static func pillar_at(y: float) -> Vector2:
	return PIL_BOT.lerp(PIL_TOP, (y - PIL_BOT.y) / (PIL_TOP.y - PIL_BOT.y))


# The neck's middle line, finely sampled (harp space).
static func _neck_path() -> Array:
	if not _cache.has("neck_path"):
		var pts := NECK_PTS.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0.0))
		_cache["neck_path"] = K.spline(pts, 42).map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y))
	return _cache["neck_path"]


# String i (0 the shortest, by her shoulder): [where it leaves the soundboard, its pin on the neck], harp space.
static func string_ends(i: int) -> Array:
	var u := up_dir()
	var f := float(i) / (STRINGS_N - 1)
	# (evenly spaced across the harp, a little closer in the treble, the last well clear of the fist on the pillar)
	var s := lerpf(0.085, 0.8, lerpf(f, f * f, 0.12))
	var b := SB_TOP.lerp(SB_BOT, s)
	var path := _neck_path()
	var best: Vector2 = path[-1]
	for k in range(8, path.size() - 1):
		var c0: float = (path[k] - b).cross(u)
		var c1: float = (path[k + 1] - b).cross(u)
		if c0 * c1 <= 0.0 and absf(c1 - c0) > 1e-9:
			best = (path[k] as Vector2).lerp(path[k + 1], c0 / (c0 - c1))
	return [b, best]


# The strings' plane at a point of it: how far to the inner side they hang there (they lean from the rib to the pins).
static func string_n(q: Vector2) -> float:
	var u := up_dir()
	var w := (SB_BOT - SB_TOP).normalized()
	var t := (q - SB_TOP).cross(u) / w.cross(u)
	var b := SB_TOP + w * t
	return PIN_N * clampf((q - b).length() / maxf(2.0 - b.y, 0.1), 0.0, 1.0)


# ================================================================ her hold

# The left hand: the palm on the pillar's outer side, the fingers pointing on past it and closing round its front, the
# thumb up along it. R: rest directions -> held (rest: fingers +-x, palm -y, thumb +z).
static func left_frame() -> Array:
	var ax := dv(up_dir())
	var f := (dir_h() * 0.97 + dir_n() * 0.1).normalized()
	f = (f - ax * f.dot(ax)).normalized()
	var palm := -ax.cross(f).normalized()      # (toward the harp: -n)
	if palm.dot(dir_n()) > 0.0:
		palm = -palm
	return [f, palm]


static func right_frame() -> Array:
	var f := (dir_h() * 0.9 + Vector3.UP * 0.24 + dir_n() * 0.14).normalized()
	var palm := (dir_n() * 0.97 - Vector3.UP * 0.1)
	palm = (palm - f * palm.dot(f)).normalized()
	return [f, palm]


static func _turn(side: float, fr: Array) -> Basis:
	var f: Vector3 = fr[0]
	var p: Vector3 = fr[1]
	return Basis(f * side, -p, p.cross(f) * side)


# Where the pillar crosses the left hand at rest (it lies across the palm along z), and the wrist that puts it there.
const GRIP_X := 1.052
static func grip_c() -> Vector3:
	return Vector3(GRIP_X, F.ARM_Y - 0.002 - 0.0185 - PIL_R - 0.0015, hand_z0())


static func left_wrist() -> Vector3:
	var w0 := K.rest("wrist.l").origin
	return hp(pillar_at(GRIP_Y)) - _turn(1.0, left_frame()) * (grip_c() - w0)


# The right hand's fingertips meet the strings at PLUCK (harp space), its middle finger's tip taken as the point.
const PLUCK := Vector2(0.245, 1.7)
static func right_wrist() -> Vector3:
	var w0 := K.rest("wrist.r").origin
	var tip: Vector3 = (_pluck_joints(1) as Array)[3]
	return hp(PLUCK, string_n(PLUCK) - 0.0085) - _turn(-1.0, right_frame()) * (tip - w0)


const LEFT_POLE := Vector3(0.5, -1.0, -0.75)
const RIGHT_POLE := Vector3(-1.0, -0.42, 0.0)


class HoldHarp extends SkeletonModifier3D:
	const HOLDS := ["Idle", "Unarmed_Idle", "Walking", "Running", "Sprint", "Sneak", "Jump"]
	const CHAIN := ["upperarm", "lowerarm", "wrist", "hand"]
	const AWAY := 9.0             # how fast the right hand leaves the strings (a share a second) ...
	const BACK := 3.6             # ... and comes back
	const THROW_DONE := 0.56      # past this share of a throw the arm is already on its way back
	const ELBOW_BACK := 0.0      # in a throw her elbow never swings further behind her than this (a share of the arm)
	const PLAY := 0.03            # how far the hand drifts along the strings while she stands

	var _left := {}               # bone index -> its held rotation (local)
	var _right := {}
	var _rests := {}
	var _w := 1.0
	var _still := 0.0
	var _throw := 0.0
	var _t := 0.0
	var _rw := Vector3.ZERO
	var _rf: Array = []
	var _along := Vector3.ZERO
	var _pole_r := Vector3.ZERO
	var _ap: AnimationPlayer = null
	var _looked := false
	var _A = null

	func _locals(sd: float, wrist: Vector3, fr: Array, pole: Vector3) -> Dictionary:
		var q: Dictionary = _A.deltas(_rests, sd, wrist, fr[0], fr[1], pole)
		var sfx := ".l" if sd > 0.0 else ".r"
		var parent_b := (_rests["chest"] as Transform3D).basis
		var out := {}
		for c in CHAIN:
			var n: String = c + sfx
			var gb := Basis(q[n] as Quaternion) * (_rests[n] as Transform3D).basis
			out[get_skeleton().find_bone(n)] = (parent_b.inverse() * gb).get_rotation_quaternion()
			parent_b = gb
		return out

	func _setup(sk: Skeleton3D) -> bool:
		var h: Script = load("res://scripts/tall/harpist_harp.gd")
		_A = (load("res://scripts/tall/lantern_guide_staff.gd") as Script).ArmHold
		if sk.find_bone("hand.l") < 0 or sk.find_bone("hand.r") < 0:
			return false
		_rests = _A.rests_of(sk)
		_left = _locals(1.0, h.left_wrist(), h.left_frame(), h.LEFT_POLE)
		_rw = h.right_wrist()
		_rf = h.right_frame()
		_along = h.dv(Vector2(0.8, 0.35).normalized())
		_pole_r = h.RIGHT_POLE
		_right = _locals(-1.0, _rw, _rf, _pole_r)
		return true

	func _find() -> void:
		_looked = true
		var n: Node = get_skeleton()
		while n != null and _ap == null:
			for c in n.get_children():
				if c is AnimationPlayer:
					_ap = c
			n = n.get_parent()

	# In a throw's wind-up the elbow swings far behind her, into the wing, and the arm looked cut off there: it is kept
	# level with her back instead (the whole arm turned at the shoulder, in the chest's own space; the release, in
	# front of her, is untouched).
	func _clear_wing(sk: Skeleton3D, k: float) -> void:
		var ua := sk.find_bone("upperarm.r")
		var la := sk.find_bone("lowerarm.r")
		var turn := sk.get_bone_global_pose(sk.find_bone("chest")).basis.orthonormalized() * (_rests["chest"] as Transform3D).basis.orthonormalized().inverse()
		var up := sk.get_bone_global_pose(ua)
		var dir := (turn.inverse() * (sk.get_bone_global_pose(la).origin - up.origin)).normalized()
		var z := dir.z - ELBOW_BACK
		if z > 0.15:
			return
		# (a soft stop: it eases in over the last stretch, so the arm never jerks)
		var want := ELBOW_BACK + 0.15 * exp(minf(z - 0.15, 0.0) / 0.15)
		var flat := Vector2(dir.x, dir.y).normalized() * sqrt(1.0 - want * want)
		var q := Quaternion.IDENTITY.slerp(Quaternion(dir, Vector3(flat.x, flat.y, want)), k)
		var gb := turn * Basis(q) * turn.inverse() * up.basis.orthonormalized()
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(ua)).basis.orthonormalized()
		sk.set_bone_pose_rotation(ua, (pb.inverse() * gb).get_rotation_quaternion())

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _left.is_empty() and not _setup(sk):
			return
		if not _looked:
			_find()
		var played: Array = ThrowLayer.now(_ap) if _ap != null else ["", 0.0]
		var a: String = played[0]
		var hold := a == ""
		for h: String in HOLDS:
			hold = hold or a.begins_with(h)
		if a == "Throw" and played[1] > _ap.get_animation("Throw").length * THROW_DONE:
			hold = true
		var d := clampf(delta, 0.0, 0.1)
		_w = move_toward(_w, 1.0 if hold else 0.0, d * (BACK if hold else AWAY))
		_still = move_toward(_still, 1.0 if (a.contains("Idle") and not a.begins_with("Jump")) else 0.0, d * 2.0)
		_t += d
		for bi: int in _left:
			sk.set_bone_pose_rotation(bi, _left[bi])
		_throw = move_toward(_throw, 1.0 if a == "Throw" else 0.0, d * 12.0)
		if _throw > 0.001:
			_clear_wing(sk, _throw)
		if _w <= 0.001:
			return
		var r := _right
		if _still > 0.001:
			# (she plays: the hand drifts out along the strings and back, never quite the same way twice)
			var s := 0.62 * sin(_t * 1.1) + 0.38 * sin(_t * 1.83 + 1.0)
			r = _locals(-1.0, _rw + _along * (s * PLAY * _still), _rf, _pole_r)
		var w := smoothstep(0.0, 1.0, _w)
		for bi: int in r:
			sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp(r[bi], w))


static func hold() -> SkeletonModifier3D:
	var h := HoldHarp.new()
	h.name = "HoldHarp"
	return h


# ================================================================ her hands (rigid on the hand bones, rest pose)
# The women's figure's palm (F.hand's) closed at the knuckles, with real fingers: three bones each, bent at the joints.

const FINGER_LEN := [0.081, 0.09, 0.085, 0.068]
const FINGER_R := [0.0088, 0.0088, 0.0086, 0.0077]
const KNUCKLE_X := 1.071
const THUMB_LEN := [0.036, 0.03, 0.025]
const THUMB_R := 0.0102


static func hand_z0() -> float:
	return K.curve(F.ARM_ZS, 1.0) + 0.004


static func _root(side: float, f: int) -> Vector3:
	return Vector3(KNUCKLE_X * side, F.ARM_Y - 0.002, hand_z0() + lerpf(0.0265, -0.0255, f / 3.0))


static func _palm(b, side: float) -> void:
	var z0 := hand_z0()
	var rings := []
	for i in 9:
		var t := minf(float(i) / 6.0, 1.0)
		var x := lerpf(0.972, 1.076, t)
		var hw := lerpf(0.033, 0.037, smoothstep(0.0, 0.5, t))
		var hh := lerpf(0.0245, 0.0135, smoothstep(0.0, 0.7, t))
		if i > 6:
			x += [0.005, 0.0075][i - 7]
			hw *= [0.9, 0.6][i - 7]
			hh *= [0.72, 0.3][i - 7]
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			ring.append(Vector3(x * side, F.ARM_Y + sin(a) * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, false)


static func _curl(side: float, f: int, bends: Vector3, spread: float) -> Array:
	var p := _root(side, f)
	var out := [p]
	var th := 0.0
	var sp := deg_to_rad(spread)
	for k in 3:
		th += deg_to_rad(bends[k])
		p += Vector3(cos(th) * cos(sp) * side, -sin(th), cos(th) * sin(sp)) * float(FINGER_LEN[f]) * float(ST.PHALANX[k])
		out.append(p)
	return out


# The right hand at the strings: a harpist's soft curve, each finger a little more bent than the one before, spread
# along the strings.
static func _pluck_joints(f: int) -> Array:
	var bends: Vector3 = [Vector3(22, 34, 26), Vector3(30, 38, 26), Vector3(37, 42, 26), Vector3(43, 44, 26)][f]
	return _curl(-1.0, f, bends, [7.0, 1.0, -4.0, -10.0][f])


static func hands(b) -> void:
	# ---- the left: a fist round the pillar
	b.group()
	_palm(b, 1.0)
	var c := grip_c()
	for f in 4:
		var L: float = FINGER_LEN[f]
		var r: float = FINGER_R[f]
		var pts: Array = ST.wrapped(_root(1.0, f), [L * ST.PHALANX[0], L * ST.PHALANX[1], L * ST.PHALANX[2]], c, Vector3(0, 0, 1),
				PIL_R + r + 0.0014, -1.0)
		b.group()
		ST.digit(b, pts, r, Vector3(0, 0, 1))
	# (the thumb lies up along the pillar's near side)
	var z0 := hand_z0()
	b.group()
	ST.digit(b, [Vector3(0.99, F.ARM_Y - 0.01, z0 + 0.026), Vector3(1.012, F.ARM_Y - 0.021, z0 + 0.05),
			Vector3(1.03, F.ARM_Y - 0.0265, z0 + 0.075), Vector3(1.041, F.ARM_Y - 0.0275, z0 + 0.099)], THUMB_R, Vector3(0, 0, 1))
	# ---- the right: at the strings
	b.group()
	_palm(b, -1.0)
	for f in 4:
		b.group()
		ST.digit(b, _pluck_joints(f), FINGER_R[f], Vector3.UP)
	b.group()
	ST.digit(b, [Vector3(-0.99, F.ARM_Y - 0.008, z0 + 0.026), Vector3(-1.015, F.ARM_Y - 0.018, z0 + 0.05),
			Vector3(-1.04, F.ARM_Y - 0.029, z0 + 0.064), Vector3(-1.061, F.ARM_Y - 0.041, z0 + 0.068)], THUMB_R, Vector3.UP)


# ================================================================ the harp's mesh

static func mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["chest"])
	_soundbox(b)
	_foot(b)
	_pillar(b)
	_neck(b)
	_strings(b, false)
	_cache["mesh"] = b.commit()
	return _cache["mesh"]


# The strings alone (they cast no shadow: seventeen hairlines of it crawled over her arm).
static func string_mesh() -> ArrayMesh:
	if not _cache.has("strings"):
		var b := K.Bag.new()
		b.use(["chest"])
		_strings(b, true)
		_cache["strings"] = b.commit()
	return _cache["strings"]


static func _gold(b, kind := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1, kind), P_GOLD)


# Half the soundboard's width, and how deep the box is behind it, s down it.
static func _sb_w(s: float) -> float:
	return lerpf(0.023, 0.066, pow(clampf(s, 0.0, 1.0), 0.85))


static func _sb_d(s: float) -> float:
	return lerpf(0.03, 0.068, pow(clampf(s, 0.0, 1.0), 0.9))


static func _soundbox(b) -> void:
	var w2 := (SB_BOT - SB_TOP).normalized()
	var back2 := Vector2(w2.y, -w2.x)        # away from the strings: toward her and down
	if back2.x > 0.0:
		back2 = -back2
	var rows := 12
	# the rounded back
	_gold(b, 0.4)
	var grid := []
	var uvs := []
	for i in rows + 1:
		var s := float(i) / rows
		var c := SB_TOP.lerp(SB_BOT, s)
		var row := []
		var uvr := []
		for j in 13:
			var a := PI * j / 12.0
			var n := cos(a) * _sb_w(s)
			# (a little squarer than a half round, as staved harps are)
			var dp := pow(sin(a), 0.75) * _sb_d(s)
			row.append(hp(c + back2 * dp, n))
			uvr.append(Vector2(float(j) / 12.0, s))
		grid.append(row)
		uvs.append(uvr)
	var mid := func(p: Vector3) -> Vector3:
		var y := clampf((SB_TOP.y - (p.y + 0.02)) / (SB_TOP.y - SB_BOT.y), 0.0, 1.0)
		return p - hp(SB_TOP.lerp(SB_BOT, y))
	b.grid(grid, mid, false, uvs)
	# the soundboard, set a hair inside the rims
	b.group()
	b.paint(Color(1, 1, 1), P_BOARD)
	grid = []
	uvs = []
	for i in rows + 1:
		var s := float(i) / rows
		var c := SB_TOP.lerp(SB_BOT, s)
		var row := []
		var uvr := []
		for j in 7:
			var v := float(j) / 3.0 - 1.0
			row.append(hp(c - back2 * 0.0035 * (1.0 - v * v), v * _sb_w(s) * 0.97))
			uvr.append(Vector2(v, s))
		grid.append(row)
		uvs.append(uvr)
	var fwd := -dv(back2)
	b.grid(grid, func(_p: Vector3) -> Vector3: return fwd, false, uvs)
	# the rims, and the string rib down the middle
	for v: float in [-1.0, 1.0]:
		_gold(b)
		var path := []
		for i in rows + 1:
			var s := float(i) / rows
			path.append(hp(SB_TOP.lerp(SB_BOT, s) - back2 * 0.0015, v * _sb_w(s)))
		b.round_tube(path, dir_n(), 6, func(t: float) -> float: return lerpf(0.0042, 0.0062, t))
	_gold(b)
	var rib := []
	for i in 7:
		rib.append(hp(SB_TOP.lerp(SB_BOT, lerpf(0.03, 0.95, i / 6.0)) - back2 * 0.0055, 0.0))
	b.round_tube(rib, dir_n(), 6, func(_t: float) -> float: return 0.0044)
	# its top closed by the neck's knee (a rounded block)
	_gold(b)
	b.blob(hp(SB_TOP + Vector2(0.0, -0.008)), 6, 12, func(d: Vector3) -> Vector3:
		return dir_h() * d.x * 0.026 + Vector3.UP * d.y * 0.03 + dir_n() * d.z * 0.0245)


# A rounded square's outline (superellipse) at angle a.
static func _sq(a: float, p := 4.0) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	var r := pow(pow(absf(c), p) + pow(absf(s), p), -1.0 / p)
	return Vector2(c, s) * r


# The foot the soundbox and the pillar both stand in: a moulded gold block.
static func _foot(b) -> void:
	_gold(b)
	var c := Vector2(0.318, 0.0)
	var rings := []
	for e: Array in [[1.208, 0.0], [1.208, 0.8], [1.2105, 0.94], [1.218, 1.0], [1.228, 1.0], [1.2355, 0.94], [1.238, 0.87],
			[1.243, 0.85], [1.285, 0.83], [1.29, 0.88], [1.297, 0.9], [1.303, 0.86], [1.314, 0.66], [1.322, 0.4], [1.325, 0.0]]:
		var ring := []
		for j in 20:
			var q := _sq(TAU * j / 20.0) * float(e[1])
			ring.append(hp(Vector2(c.x + q.x * 0.079, float(e[0])), q.y * 0.079))
		rings.append(ring)
	b.tube(rings, false)
	# a teal stone set on each side of it
	for sd: float in [-1.0, 1.0]:
		_boss(b, hp(Vector2(0.318, 1.264), sd * 0.0655), dir_n() * sd, 0.0135)


# A cabochon in a gold rim.
static func _boss(b, c: Vector3, n: Vector3, r: float) -> void:
	var ax := Vector3.UP.cross(n).normalized()
	var ay := n.cross(ax).normalized()
	for part in 2:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD if part == 0 else P_GEM)
		var prof := [[1.35, -0.2], [1.4, 0.15], [1.22, 0.42], [1.0, 0.3]] if part == 0 else [[1.02, 0.25], [0.8, 0.55], [0.42, 0.74], [0.0, 0.8]]
		var rings := []
		for e: Array in prof:
			var ring := []
			for j in 12:
				var a := TAU * j / 12.0
				ring.append(c + (ax * cos(a) + ay * sin(a)) * r * float(e[0]) + n * r * float(e[1]))
			rings.append(ring)
		b.tube(rings, false)


static func _pillar(b) -> void:
	var u := up_dir()
	var ax := dv(u)
	var e1 := dir_n()
	var e2 := ax.cross(e1).normalized()
	var at := func(y: float) -> Vector3: return hp(pillar_at(y))
	var ring_at := func(y: float, r: float, m: int) -> Array:
		var ring := []
		for j in m:
			var a := TAU * j / m
			ring.append((at.call(y) as Vector3) + (e1 * cos(a) + e2 * sin(a)) * r)
		return ring
	# the shaft
	_gold(b, 0.7)
	var rings := []
	for i in 8:
		var y := lerpf(1.32, 2.05, float(i) / 7.0)
		rings.append(ring_at.call(y, PIL_R * lerpf(1.04, 0.92, float(i) / 7.0), 16))
	b.tube(rings, false, [], true)
	# its mouldings: a base, a ring above and below her hand, the capital
	for m: Array in [
			[[1.3, 0.031], [1.312, 0.034], [1.322, 0.031], [1.327, 0.025], [1.335, 0.0265], [1.342, 0.024], [1.347, 0.0195]],
			[[1.496, 0.019], [1.499, 0.0235], [1.505, 0.025], [1.511, 0.0235], [1.514, 0.019]],
			[[1.985, 0.018], [1.99, 0.024], [1.998, 0.026], [2.006, 0.024], [2.011, 0.0195]],
			[[2.02, 0.019], [2.045, 0.021], [2.07, 0.027], [2.092, 0.036], [2.1, 0.038], [2.108, 0.036], [2.112, 0.02]]]:
		_gold(b)
		var rr := []
		for e: Array in m:
			rr.append(ring_at.call(float(e[0]), float(e[1]), 16))
		b.tube(rr, false)
	# acanthus leaves round the capital, curling out at their tips
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var out := e1 * cos(a) + e2 * sin(a)
		var sd := ax.cross(out).normalized()
		_gold(b)
		var rows := []
		for e: Array in [[2.018, 0.0225, 0.005], [2.045, 0.026, 0.0105], [2.068, 0.034, 0.0105], [2.084, 0.044, 0.007], [2.083, 0.0505, 0.0015]]:
			var c: Vector3 = (at.call(float(e[0])) as Vector3) + out * float(e[1])
			rows.append([c - sd * float(e[2]), c + out * 0.0028 + ax * 0.001, c + sd * float(e[2]), c - out * 0.003])
		b.tube(rows, true)


static func _neck(b) -> void:
	var path := _neck_path()
	var np := path.size()
	_gold(b)
	var rings := []
	for i in np:
		var p: Vector2 = path[i]
		var t := ((path[mini(i + 1, np - 1)] as Vector2) - (path[maxi(i - 1, 0)] as Vector2)).normalized()
		var m := Vector2(-t.y, t.x)
		var f := float(i) / (np - 1)
		var hh := lerpf(0.021, 0.0285, smoothstep(0.1, 0.8, f)) + 0.006 * smoothstep(0.22, 0.02, f)
		var hn := 0.0165 + 0.0085 * smoothstep(0.22, 0.03, f)
		var ring := []
		for j in 12:
			var q := _sq(TAU * j / 12.0 + 0.001, 3.2)
			ring.append(hp(p + m * q.x * hh, q.y * hn))
		rings.append(ring)
	b.tube(rings, true)
	# a bead along each upper edge
	for sd: float in [-1.0, 1.0]:
		_gold(b)
		var bead := []
		for i in range(9, np - 2, 2):
			var p: Vector2 = path[i]
			var t := ((path[i + 1] as Vector2) - (path[i - 1] as Vector2)).normalized()
			var m := Vector2(-t.y, t.x)
			if m.y < 0.0:
				m = -m
			bead.append(hp(p + m * lerpf(0.0175, 0.024, smoothstep(0.1, 0.8, float(i) / np)), sd * 0.0165))
		b.round_tube(bead, dir_n(), 5, func(_t: float) -> float: return 0.0036)
	# the head: a drum over the pillar with a scroll and a stone on each face
	var hc := Vector2(0.437, 2.147)
	_gold(b)
	var drum := []
	for e: Array in [[-0.0225, 0.0], [-0.0225, 0.034], [-0.0205, 0.0385], [-0.012, 0.041], [0.012, 0.041], [0.0205, 0.0385],
			[0.0225, 0.034], [0.0225, 0.0]]:
		var ring := []
		for j in 20:
			var a := TAU * j / 20.0
			ring.append(hp(hc + Vector2(cos(a), sin(a)) * float(e[1]), float(e[0])))
		drum.append(ring)
	b.tube(drum, false)
	for sd: float in [-1.0, 1.0]:
		_gold(b)
		var sp := []
		for i in 27:
			var t := float(i) / 26.0
			var a := PI * 1.05 - t * TAU * 1.6
			sp.append(hp(hc + Vector2(cos(a), sin(a)) * lerpf(0.0345, 0.0125, t), sd * 0.0235))
		b.round_tube(sp, dir_n(), 5, func(t: float) -> float: return lerpf(0.0052, 0.0034, t))
		_boss(b, hp(hc, sd * 0.0235), dir_n() * sd, 0.0072)


static func _strings(b, strings: bool) -> void:
	for i in STRINGS_N:
		var e := string_ends(i)
		var a := hp(e[0] as Vector2, 0.0)
		var pin: Vector2 = e[1]
		# (the pins in two staggered rows, as a real neck's)
		var off := up_dir() * (0.0045 if i % 2 == 0 else -0.0045)
		var c := hp(pin + off, PIN_N)
		if not strings:
			# (the pin: through the neck, a collar where the string winds on, its squared end out of the other side)
			_gold(b)
			_pin(b, hp(pin + off, -0.015), -dir_n(), [[0.0, 0.0036], [0.0055, 0.0036], [0.0055, 0.0053], [0.0105, 0.0053], [0.0118, 0.0]])
			_gold(b)
			_pin(b, hp(pin + off, 0.015), dir_n(), [[0.0, 0.0044], [0.0115, 0.0032], [0.0122, 0.0]])
			continue
		var note := i % 7
		var col := Color(PALETTE["string_c"]) if note == 2 else (Color(PALETTE["string_f"]) if note == 5 else Color(PALETTE["string"]))
		col.a = float(i) / STRINGS_N
		b.group()
		b.paint(col, P_STRING)
		var r := lerpf(0.0017, 0.0025, float(i) / STRINGS_N)
		b.round_tube([a, a.lerp(c, 0.5), c], dir_n(), 5, func(_t: float) -> float: return r, false)


static func _pin(b, c: Vector3, n: Vector3, prof: Array) -> void:
	var ax := Vector3.UP
	var ay := n.cross(ax).normalized()
	var rings := []
	for e: Array in prof:
		var ring := []
		for j in 4:
			var a := TAU * (j + 0.5) / 4.0
			ring.append(c + n * float(e[0]) + (ax * cos(a) + ay * sin(a)) * float(e[1]))
		rings.append(ring)
	b.tube(rings, false)


# ================================================================ the material

static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	return K.material("harpist_harp", SHADER, params)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 board_col;
uniform vec3 string_col; uniform vec3 string_c_col; uniform vec3 string_f_col; uniform vec3 gem_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	if (part > 1.5 && part < 2.5) {
		// (a string is never thinner than about a pixel on screen: far off it is drawn a little thicker, so it can't
		// break up and shimmer; no thicker than a third of the gap between two)
		vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float px = 2.0 * -vp.z / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
		float k = length(MODEL_MATRIX[0].xyz);
		VERTEX += normalize(NORMAL) * clamp(px * 0.62 / max(k, 0.01) - 0.0021, 0.0, 0.0035);
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
// a leaf: p from its root, len long, w its half width, pointing along +x
float leaf(vec2 p, float len, float w) {
	float t = clamp(p.x / len, 0.0, 1.0);
	return inside(abs(p.y) - w * sin(3.14159 * pow(t, 0.75))) * step(0.0, p.x) * step(p.x, len);
}

void fragment() {
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	float ndv = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	vec3 gold = mix(gold_col, gold_hi_col, 0.34 * env) * (0.8 + 0.26 * env);
	vec3 c = gold;
	vec3 emit = vec3(0.0);
	float glow = 0.13 + 0.07 * env;      // (its own light, so gold in shade stays gold)
	float metal = 0.42;
	float rough = 0.27;
	float spec = 0.6;
	if (part < 0.5) {
		if (vcol.a < 0.5) {
			// the soundbox's back: staves, their joints finely drawn, and a line of beading along each edge
			float st = abs(fract(UV.x * 5.0) - 0.5);
			c = mix(c, gold_dark_col, (1.0 - smoothstep(0.0, 0.05, 0.5 - st)) * 0.4 * (1.0 - smoothstep(0.1, 0.3, fwidth(UV.x * 5.0))));
		} else if (vcol.a < 0.8) {
			// the pillar's flutes
			float fl = 0.5 + 0.5 * cos(UV.x * 6.28318 * 12.0);
			fl = mix(fl, 0.5, smoothstep(0.2, 0.6, fwidth(UV.x * 12.0)));
			c *= 0.78 + 0.3 * fl;
			c = mix(c, gold_dark_col, (1.0 - fl) * 0.22);
		}
		c = mix(c, gold_hi_col, fres * 0.25);
	} else if (part < 1.5) {
		// the soundboard: pale honey wood, its grain running down it, a gold laurel painted up each side of the rib
		float grain = n3(vec3(UV.x * 26.0, UV.y * 5.0, 3.0));
		c = board_col * (0.9 + 0.14 * grain);
		float s = UV.y * 13.0;
		float w = mix(0.023, 0.066, UV.y);
		vec2 q = vec2(0.0);
		float ax = abs(UV.x) * w;
		float cell = fract(s);
		vec2 lp = vec2((1.0 - cell) * 0.05 - 0.004, ax - w * 0.52);
		float cs = cos(0.55); float sn = sin(0.55);
		vec2 l1 = vec2(lp.x * cs + (ax - w * 0.52) * sn, -lp.x * sn + (ax - w * 0.52) * cs);
		vec2 l2 = vec2(lp.x * cs - (ax - w * 0.52) * sn, lp.x * sn + (ax - w * 0.52) * cs);
		float lf = max(leaf(l1, 0.026, 0.0042), leaf(l2, 0.026, 0.0042));
		lf = max(lf, band(ax - w * 0.52, 0.0009));
		lf *= smoothstep(0.1, 0.16, UV.y) * (1.0 - smoothstep(0.93, 0.95, UV.y));
		lf = max(lf, band(ax - w * 0.88, 0.0012));
		c = mix(c, mix(gold_dark_col, gold_col, 0.55 + 0.3 * env), lf * 0.85);
		// (a soft shade in under the rib and the rims)
		c *= 1.0 - 0.18 * exp(-pow(abs(ax / 0.007), 2.0));
		metal = 0.0;
		rough = 0.36;
		spec = 0.45;
		glow = 0.0;
	} else if (part < 2.5) {
		// a string: gut and gilt; a soft gleam runs slowly up it now and then
		c = vcol.rgb;
		float ph = fract(TIME * 0.16 + vcol.a * 1.7);
		float gl = exp(-pow(abs((UV.y - ph * 1.6 + 0.3) / 0.12), 2.0));
		emit = vcol.rgb * (0.3 + 0.3 * gl);
		metal = 0.0;
		glow = 0.0;
		rough = 0.45;
		spec = 0.4;
	} else {
		c = mix(gem_col * 0.7, vec3(0.8, 1.0, 0.97), pow(ndv, 6.0) * 0.4);
		emit = gem_col * 0.32;
		metal = 0.0;
		glow = 0.0;
		rough = 0.12;
		spec = 0.7;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2)) + ALBEDO * glow;
	RIM = 0.12;
	RIM_TINT = 0.5;
}
"""
