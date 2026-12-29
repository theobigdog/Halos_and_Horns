# The tall skeletons' shared figure (round 4, Dec 6-7 night: Ted asked for the original skins rebuilt on the tall body;
# the demons' four are KayKit's skeletons, so they all stand on this). A whole stylized skeleton on the tall rig
# (scripts/tall_rig.gd), 2.35 units tall like every tall body to the brow (its round dome tops out at 2.41): a big round skull with deep sockets and a hinged jaw, a
# neck and spine of stacked vertebrae, a ribcage with real gaps between the ribs, a pelvis, long bones with knobbly
# joints, and hands and feet with finger and toe bones. Cute-creepy, never gory (Ted: "whimsy is just as important as
# beauty"): the bones are smooth and carved-looking, a little toy-like, like the KayKit skeletons' charm drawn out to
# the tall proportions. Model space as tall_kit.gd: KayKit units, feet at 0, +Z its front, +X its left, arms straight
# out in the rig's rest T-pose.
#
# RIGID BONES, ROUND JOINTS. Every bone is skinned to its own rig bone alone, so it never bends or stretches (a bone
# that bends is a tube, and Ted wants no tubes). What keeps the joints from coming apart as the rig turns them: each
# joint is a knob centred ON the rig bone's pivot (the humerus's ball, the femur's condyles, the talus, the wrist's
# carpals), so the bone that turns about it turns the knob in place and the next bone's end stays seated against it,
# with a cup round the ball on the parent's side (the shoulder's glenoid, the hip's acetabulum: cup()). Soft blends
# only where real cartilage is: the discs between vertebrae where the rig's spine bones meet, and the cartilage tying
# the lower ribs (on the spine bone) to the breastbone (on the chest).
#
# ---------------------------------------------------------------- HOW TO BUILD A SKELETON SKIN ON IT
#   const SKF = preload("res://scripts/tall/tall_skeleton.gd")
#   static func add(sk, slot, role, skin_hex):
#       var made := SKF.add(sk, slot, role, skin_hex, OPTS)   # the bones for that slot (head: skull, jaw with the
#                                       # idle mouth for demons, neck; upper: spine, ribs, shoulders, arms, hands;
#                                       # lower: pelvis, legs, feet). Returns {"skull": MeshInstance3D, "jaw": the jaw's
#                                       # hinge Node3D for demons (hang a beard or a chin strap under it, it drops with
#                                       # the jaw) or its MeshInstance3D, "mesh": the slot's skinned MeshInstance3D}.
#       ...then your own gear on top, in your own material (armour, robes...), skinned with the same one-bone rules
#       (b.use(SKF.rigid("upperarm.l")) for a bracer: it must not bend where the bone doesn't).
#   static func hull(): return SKF.hull(OPTS)          (the skull's points in head-bone space: horns and halos sit on
#                                                       it; a helmet's skin should return its dome's points instead)
#   static func wings(skin): return SKF.wings(skin, OPTS)   (skeletal bat wings: bone struts, membrane between,
#                                                       rooted on the shoulder blades, tagged for wing_motion.gd)
#   SKF.material(skin_hex, eye, skull_k) is the bone's own material (the skin slot recolours the bone: "" = bone
#   white). Use it for anything of bone you add (a bone club, a skull buckle) so it matches and recolours with the rest;
#   paint it Color(1, 1, 1, 0) with part P_BONE.
#   OPTS (all optional; meshes are cached per set of opts):
#       "skull_k": float    the skull's size (1 = this figure's; the Minion's goofy one is bigger), scaled about the
#                           base of the skull so the neck still meets it
#       "bulk": float       every bone's thickness (0.85 spindly and gangly, 1.15 sturdy)
#       "hands": false      leave the hands out (gauntlets), "feet": false (boots), "ribs": false (a solid breastplate)
#       "eye": Color        the sockets' glow (sRGB; default the demons' hot orange-red)
#       "jaw_open": float   how far the idle mouth drops the jaw (radians; default JAW_OPEN)
#       "wing_k": float     the wings' size (default 0.86)
#       "grip_r" / "grip_l": {"at": Vector3, "dir": Vector3, "r": float}   that hand closed round a grip (a hilt, a
#                           staff) at rest: _fist()
#       "crack": float      a cracked skull, the cracks (CRACKS) glowing this much like the eyes (KayKit's Warrior bare
#                           and Minion); skull_surface(yaw, y) and crack_yaw() place staples or a nail on them
#   Placing gear: the landmarks below, cage(y) (the ribcage's outside at height y), spine_z(y), and each bone's own
#   numbers in its function. Anything that lies on the bones should clear them by ~5 mm. K.put makes the skeleton's
#   skin the first time it is called: a skin that adds helper bones (Krampus's coat panels) must add them BEFORE its
#   first SKF.add.
#
# THE SHADER (SHADER): bone, smooth and softly mottled, darker and warmer in its hollows, a satin sheen like carved and
# polished horn; the cranium's sutures as fine wiggly seams; cartilage greyer and glossier; teeth a little yellower;
# the face's holes painted to crisp edges in the shader (the carved geometry gives them depth and a lit rim, the paint
# their outline, which a mesh this light can't). And the eyes: a glowing ember deep in each socket, drawn like the
# KayKit skeletons' (Characters._glow_marks and its shader): a white-hot core, an iris ring with streaks round it, a
# demon's slit pupil, the fire moving in it, and its glow spilling onto the socket's walls. COLOR.r is how lit a vertex
# is (1 open bone .. 0 deep in a hollow); CUSTOM0 the rest position and part id (tall_kit's Bag).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

# Part ids (CUSTOM0.w)
const P_BONE := 0.0
const P_CART := 1.0
const P_TEETH := 2.0
const P_EYE := 3.0
const P_SKULL := 4.0

const BONE_WHITE := "#ede3c9"          # "natural": bone white, a touch warm (KayKit's skeletons are warmer still)
const EYE_DEMON := Color(1.0, 0.3, 0.06)   # the KayKit demons' eye glow (characters.gd _glow_mat)
const JAW_OPEN := 0.32                 # radians the idle mouth drops the jaw at its widest

# ---------------------------------------------------------------- landmarks (model space, at rest)
# The skull below is drawn at SKULL_K: a little bigger than the tables, for a cuter, chunkier head on the long body.
const SKULL_K := 1.1
const SKULL_BASE := Vector3(0.0, 1.99, -0.03)  # where the neck meets the skull (the skull scales about it)
const SKULL_TOP := 2.37                        # (the tables' top: 2.41 at SKULL_K, the crown of the head)
const SOCKET := Vector2(0.054, 2.158)          # the left socket's middle on the face (x, y; tables' units)
const SOCKET_R := 0.037                        # its radius (a little taller than wide: x 1.1)
const SOCKET_DEPTH := 0.042
const EYE_R := 0.02                            # the ember in each socket
const NOSE_Y := 2.074                          # the nose hole's point (it is an upside-down heart)
const TEETH_Y := 2.031                         # where the upper and lower teeth meet
const JAW_HINGE := Vector3(0.0, 2.072, -0.03)
const SHOULDER := Vector3(0.2544, 1.8213, 0.0)   # the left shoulder joint (upperarm.l); right ones are mirrored
const ELBOW := Vector3(0.6287, 1.8213, -0.0215)
const WRIST := Vector3(0.9793, 1.8213, -0.0028)
const KNUCKLES_X := 1.075                      # the hand bone (the fingers) starts here
const HIP := Vector3(0.1453, 1.1812, 0.0)       # the left hip joint (upperleg.l)
const KNEE := Vector3(0.1453, 0.6138, 0.0197)
const ANKLE := Vector3(0.1453, 0.1505, -0.0637)
const BALL := Vector3(0.1453, 0.0074, 0.0743)   # the ball of the foot (toes.l)
const STERNUM_TOP := 1.838
const STERNUM_BOTTOM := 1.565
const WING_ROOT := Vector3(0.078, 1.74, -0.135)  # each wing's root on its shoulder blade (x times the side)

# The skull's shape, row by row: [y, value] on a smooth curve (K.curve). Its half width, how far its face comes forward
# and its back goes back (from SKULL_ZC), and how much narrower the face is than the cranium (the maxilla, below the
# cheekbones, is a good deal narrower: the face is a soft U, not a box).
const SKULL_ZC := -0.008
# Above 2.2 the cranium is a tall round dome (a half ellipse 0.17 high: the lead, round 4, "squat and boxy, a flat
# top" when it closed over in 0.15).
const SK_W := [[1.99, 0.0], [1.992, 0.022], [1.997, 0.044], [2.006, 0.064], [2.02, 0.082], [2.04, 0.098], [2.07, 0.112],
		[2.11, 0.127], [2.16, 0.138], [2.2, 0.143], [2.24, 0.139], [2.27, 0.1303], [2.3, 0.1156], [2.32, 0.1013],
		[2.335, 0.0869], [2.35, 0.0673], [2.36, 0.0483], [2.366, 0.0308], [2.37, 0.0]]
const SK_ZF := [[1.99, 0.0], [1.992, 0.03], [1.997, 0.052], [2.006, 0.072], [2.02, 0.098], [2.035, 0.118], [2.06, 0.13],
		[2.1, 0.137], [2.15, 0.142], [2.2, 0.138], [2.24, 0.1341], [2.27, 0.1258], [2.3, 0.1116], [2.32, 0.0977],
		[2.335, 0.0839], [2.35, 0.0649], [2.36, 0.0466], [2.366, 0.0298], [2.37, 0.0]]
const SK_ZB := [[1.99, 0.0], [1.992, 0.03], [1.997, 0.055], [2.006, 0.078], [2.02, 0.1], [2.04, 0.118], [2.07, 0.138],
		[2.11, 0.152], [2.16, 0.16], [2.2, 0.163], [2.24, 0.1584], [2.27, 0.1485], [2.3, 0.1318], [2.32, 0.1155],
		[2.335, 0.0991], [2.35, 0.0767], [2.36, 0.0551], [2.366, 0.0352], [2.37, 0.0]]
const SK_N := [[1.99, 0.8], [2.02, 0.68], [2.05, 0.66], [2.08, 0.73], [2.11, 0.87], [2.14, 0.96], [2.17, 1.0], [2.35, 1.0]]

# The ribs, top to bottom: [back y (on its vertebra), half width, half depth, how far its front end is below its back].
# They slope well down toward the front, as ribs do (level ribs read as a coiled spring).
const RIBS := [[1.84, 0.1, 0.086, 0.07], [1.792, 0.132, 0.1, 0.1], [1.743, 0.151, 0.108, 0.12],
		[1.694, 0.16, 0.111, 0.13], [1.646, 0.161, 0.108, 0.135], [1.597, 0.153, 0.1, 0.13]]
const RIB_BONY := 4                    # ribs below this many end short, tied to the breastbone by cartilage

static var _cache := {}
static var _bulk := 1.0                # the opts' "bulk" while a mesh is being built


# ---------------------------------------------------------------- the pieces a skin asks for

# The bones for one slot of the body (see the header). Returns what it made: {"skull", "jaw", "mesh"}.
static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String, opts := {}) -> Dictionary:
	var m := material(skin_hex, opts.get("eye", EYE_DEMON), opts.get("skull_k", 1.0), opts.get("crack", 0.0))
	var out := {}
	match slot:
		"head":
			out["skull"] = K.hang(sk, "head", "Skull", skull_mesh(opts), m).get_child(0)
			var jaw := K.hang(sk, "head", "SkullJaw", jaw_mesh(opts), m).get_child(0) as MeshInstance3D
			out["jaw"] = jaw
			if role == "demon":
				# standing about, its jaw drops now and then (scripts/mouth_rig.gd; a skeleton's is a natural hinge)
				out["jaw"] = MouthRig.hinge_jaw(sk, jaw, _skull_xf(opts) * JAW_HINGE, opts.get("jaw_open", JAW_OPEN))
			out["mesh"] = K.put(sk, "SkeletonNeck", neck_mesh(opts), m)
		"upper":
			out["mesh"] = K.put(sk, "SkeletonUpper", upper_mesh(opts), m)
		"lower":
			out["mesh"] = K.put(sk, "SkeletonLower", lower_mesh(opts), m)
	return out


# The skull's points in head-bone space (horns and halos sit on it): the cranium, not the jaw, teeth or eyes.
static func hull(opts := {}) -> PackedVector3Array:
	var key := "hull" + str(opts)
	if _cache.has(key):
		return _cache[key]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	var xf := _skull_xf(opts)
	for i in 5:
		var y := lerpf(2.09, SKULL_TOP, float(i) / 4.0)
		for j in 24:
			out.append(to_bone * (xf * _skull_pt(y, TAU * j / 24.0)))
	out.append(to_bone * (xf * Vector3(0, SKULL_TOP, SKULL_ZC)))
	_cache[key] = out
	return out


# Skeletal bat wings (wing_mesh), sized and rooted on the shoulder blades. `skin`: the outfit's skin slot as
# Characters gives it to wings(): its id ("natural", "hellred"...), or a hex.
static func wings(skin := "", opts := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var bone := material(skin_hex(skin), opts.get("eye", EYE_DEMON), opts.get("skull_k", 1.0))
	var membrane := membrane_material()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = WING_ROOT * Vector3(side, 1, 1)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = wing_mesh(side)
		mi.scale = Vector3.ONE * float(opts.get("wing_k", 0.86))
		mi.set_surface_override_material(0, bone)
		mi.set_surface_override_material(1, membrane)
		wing.add_child(mi)
	return n


# ---------------------------------------------------------------- the materials

# The bone's material: `skin_hex` recolours the bone ("" = bone white), `eye` the sockets' glow (sRGB). `skull_k`: the
# opts' skull size (the shader finds the eyes, teeth and sutures in the skull as drawn at 1).
static func material(skin_hex := "", eye := EYE_DEMON, skull_k := 1.0, crack := 0.0) -> ShaderMaterial:
	var bone := Color(skin_hex) if skin_hex != "" else Color(BONE_WHITE)
	return K.material("tall_skeleton", "shader_type spatial;\nrender_mode diffuse_burley;\n" + SHADER,
			{"bone_col": bone, "eye_col": Vector3(eye.r, eye.g, eye.b), "eye_c": eye_center(), "eye_r": EYE_R,
			"sock": Vector3(SOCKET.x, SOCKET.y, SOCKET_R), "nose_teeth": Vector2(NOSE_Y, TEETH_Y), "skull_k": skull_k * SKULL_K,
			"skull_base": SKULL_BASE, "crack": crack})


# ---------------------------------------------------------------- a cracked skull (opts "crack")

# The cracks a cracked skull has (the KayKit Warrior's bare skull and the Minion's), glowing from inside like its eyes:
# [lowest y, highest y, yaw at the lowest, yaw at the highest, zigzag], in the skull's tables (yaw: round from the face,
# + toward its left). A long one from the crown down to the brow over its left eye, a branch off it, a short one on the
# right of the crown. The shader draws the same lines (crack_d there): keep the two in step.
const CRACKS := [[2.21, 2.355, 0.38, 0.62, 0.035], [2.262, 2.292, 0.727, 0.507, 0.02], [2.25, 2.33, -1.25, -1.0, 0.03]]


# Crack i's yaw at height y (straight zigzag segments: a crack drawn as a noise's level line curls).
static func crack_yaw(i: int, y: float) -> float:
	var c: Array = CRACKS[i]
	var t := clampf((y - c[0]) / (c[1] - c[0]), 0.0, 1.0)
	var z := y * 48.0 + i * 0.37
	return lerpf(c[2], c[3], t) + c[4] * 2.0 * (absf(z - floorf(z) - 0.5) * 2.0 - 0.5)


# The skull's surface (features carved) at `yaw` round from its face and height y (tables): [model-space point, its
# outward normal], for the skull as drawn with `opts`. For things that sit on the skull: a crack's staples, a nail.
static func skull_surface(yaw: float, y: float, opts := {}) -> Array:
	var find := func(yy: float) -> Vector3:
		var lo := -PI * 0.5
		var hi := PI * 1.5
		for i in 30:   # (yaw falls as a rises: the left side, the face, then round the right)
			var mid := (lo + hi) * 0.5
			var p := _skull_pt(yy, mid)
			if atan2(p.x, p.z - SKULL_ZC) > yaw:
				lo = mid
			else:
				hi = mid
		return _skull_features(_skull_pt(yy, (lo + hi) * 0.5))[0]
	var xf := _skull_xf(opts)
	var p: Vector3 = find.call(y)
	var c := Vector3(0.0, 2.17, SKULL_ZC)
	var n := (p - c).normalized()
	return [xf * p, n]


# A skin slot's colour: a hex as it is, an id ("hellred") looked up in Characters.SKINS ("natural" and unknown: "").
static func skin_hex(skin: String) -> String:
	if skin.begins_with("#") or skin == "":
		return skin
	for k in load("res://scripts/characters.gd").SKINS:
		if k[0] == skin:
			return k[2]
	return ""


# The wings' membrane: the demons' own leathery skin (demon_wings.gd).
static func membrane_material() -> ShaderMaterial:
	return DemonWings.materials()[0]


# The left eye's ember, its centre (in the skull's tables' units): deep in its socket.
static func eye_center() -> Vector3:
	var front := _skull_front(SOCKET.x, SOCKET.y)
	return Vector3(SOCKET.x, SOCKET.y, front - SOCKET_DEPTH + 0.012)


# ---------------------------------------------------------------- placing gear: the figure's surfaces

# The ribcage's outside at height y: [half width, front z, back z] (y 1.45 .. 1.86; ~1 cm outside the ribs).
static func cage(y: float) -> Array:
	var w := K.curve([[1.45, 0.14], [1.5, 0.155], [1.6, 0.17], [1.7, 0.17], [1.78, 0.152], [1.84, 0.12], [1.88, 0.09]], y)
	var zf := K.curve([[1.45, 0.09], [1.55, 0.108], [1.65, 0.12], [1.75, 0.118], [1.82, 0.104], [1.88, 0.085]], y)
	var zb := K.curve([[1.45, -0.09], [1.55, -0.105], [1.65, -0.118], [1.75, -0.12], [1.82, -0.112], [1.88, -0.09]], y)
	return [w, zf, zb]


# Where the spine's centre is at height y (z): a gentle S, the lumbar curve forward, the back rounded.
static func spine_z(y: float) -> float:
	return K.curve([[1.25, -0.078], [1.33, -0.062], [1.45, -0.056], [1.55, -0.064], [1.65, -0.076], [1.76, -0.074],
			[1.85, -0.058], [1.93, -0.04], [2.0, -0.03]], y)


# ---------------------------------------------------------------- building blocks (skins may use them too)

# The rule for one rig bone, for the Bag: rigid.
static func rigid(bone: String) -> Array:
	return [bone]


# A blend between two bones (cartilage): `t` of the way from a to b.
static func blend(a: String, b2: String, t: float) -> Callable:
	return func(_p: Vector3) -> Dictionary:
		return {a: 1.0 - t, b2: t}


# A bone's shaft along `pts` (a smooth curve through them, n + 1 rings), radius r(t) (t 0..1 along it), its
# cross-section an ellipse `squash` as deep (along `up`) as it is wide: no bone is a perfect tube.
static func shaft(b, pts: Array, up: Vector3, r: Callable, sides := 8, squash := 1.0, n := 10, caps := true) -> void:
	var path := K.spline(pts, n)
	var cnt := path.size()
	b.group()
	b.sweep(path, up, sides, func(i: int, j: int) -> Vector2:
		var a := TAU * j / sides
		var rr: float = r.call(float(i) / (cnt - 1)) * _bulk
		return Vector2(cos(a) * rr, sin(a) * rr * squash), caps)


# A long bone's radius along it: flared at both ends (where the knobs are), narrowest a little past the middle.
static func long_r(r0: float, mid: float, r1: float) -> Callable:
	return func(t: float) -> float:
		return K.curve([[0.0, r0], [0.12, lerpf(r0, mid, 0.55)], [0.3, mid * 1.06], [0.55, mid], [0.8, mid * 1.08],
				[0.92, lerpf(mid, r1, 0.6)], [1.0, r1]], t)


# A knob (a joint's head, a condyle, a knuckle): an ellipsoid of radii `r` in `basis`; `round` < 1 squarer.
static func knob(b, c: Vector3, r: Vector3, basis := Basis(), lat := 6, lon := 8, round := 1.0) -> void:
	b.group()
	var rr := r * _bulk
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3:
		var q := d if round >= 0.999 else Vector3(_sp(d.x, round), _sp(d.y, round), _sp(d.z, round))
		return basis * (q * rr))


static func _sp(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e)


# A socket round a ball joint (the shoulder's glenoid, the hip's acetabulum): a bowl of bone round ball `c` of radius
# r, open toward `axis` (the ball shows that way), its rim `depth` (times r) up the ball.
static func cup(b, c: Vector3, axis: Vector3, r: float, depth := 0.45, sides := 12) -> void:
	var ax := axis.normalized()
	var e1 := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var e2 := ax.cross(e1)
	# (distance from the axis, height along it), times r: the outside, over the rim, back down the inside
	var prof := [Vector2(0.0, -0.62), Vector2(0.55, -0.56), Vector2(0.98, -0.3), Vector2(1.2, 0.05), Vector2(1.24, depth - 0.06),
			Vector2(1.13, depth + 0.02), Vector2(1.02, depth - 0.04), Vector2(0.9, 0.0), Vector2(0.5, -0.32), Vector2(0.0, -0.4)]
	var rings := []
	for pr: Vector2 in prof:
		var loop := []
		for j in sides:
			var a := TAU * j / sides
			loop.append(c + (e1 * cos(a) + e2 * sin(a)) * pr.x * r * _bulk + ax * pr.y * r)
		rings.append(loop)
	b.group()
	var base: int = b.v.size()
	for loop in rings:
		for p: Vector3 in loop:
			b.add(p)
	for i in rings.size() - 1:
		var outside := i < 4
		for j in sides:
			var j2 := (j + 1) % sides
			var a0 := base + i * sides + j
			var a1 := base + i * sides + j2
			var a2 := base + (i + 1) * sides + j2
			var a3 := base + (i + 1) * sides + j
			var mid: Vector3 = (b.v[a0] + b.v[a2]) * 0.5
			var rad: Vector3 = mid - c - ax * ax.dot(mid - c)
			# (outside and over the rim the surface faces away from the axis; inside the bowl, toward it)
			var o: Vector3 = rad if outside or i == 4 else -rad
			if i == 4:
				o = ax
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)


# ---------------------------------------------------------------- the skull

# The skull's transform for the opts (its size, about the base of the skull).
static func _skull_xf(opts: Dictionary) -> Transform3D:
	var k: float = SKULL_K * float(opts.get("skull_k", 1.0))
	return Transform3D(Basis().scaled(Vector3.ONE * k), SKULL_BASE - SKULL_BASE * k)


# The skull's surface before its features, at height y and angle a round it (0 its left, PI/2 its front).
static func _skull_pt(y: float, a: float) -> Vector3:
	var w := K.curve(SK_W, y)
	var zf := K.curve(SK_ZF, y)
	var zb := K.curve(SK_ZB, y)
	var c := cos(a)
	var s := sin(a)
	var e := 2.12                      # (a touch squarer than round: carved, not a ball; any squarer reads boxy)
	var x := _sp(c, 2.0 / e) * w
	if s > 0.0:
		x *= lerpf(1.0, K.curve(SK_N, y), s * s)
	return Vector3(x, y, _sp(s, 2.0 / e) * (zf if s > 0.0 else zb) + SKULL_ZC)


# How far forward the bare face is at (x, y) (before the sockets and nose are carved): found along its row.
static func _skull_front(x: float, y: float) -> float:
	var lo := 0.0
	var hi := PI * 0.5
	for i in 24:   # (x falls as a goes from the side to the front)
		var mid := (lo + hi) * 0.5
		if _skull_pt(y, mid).x > absf(x):
			lo = mid
		else:
			hi = mid
	return _skull_pt(y, (lo + hi) * 0.5).z


# The nose hole's shape: 1 inside the upside-down heart, 0 outside (soft-edged), at face point (|x|, y). The shader
# paints the same shape crisp (nose() there).
static func _nose(ax: float, y: float) -> float:
	var u := (y - NOSE_Y) / 0.036
	var halfw := 0.0165 * pow(clampf(u, 0.0, 1.0), 0.55) * (1.0 - 0.35 * smoothstep(0.82, 1.05, u))
	var m := smoothstep(halfw + 0.004, halfw - 0.004, ax) * smoothstep(-0.06, 0.1, u) * smoothstep(1.1, 0.9, u)
	return m * (1.0 - smoothstep(0.75, 1.0, u) * exp(-pow(ax / 0.005, 2.0)))


# The face's features carved into a point of the skull: [moved point, shade (1 lit .. 0 deep)]. Pushed straight back
# (the face is near enough a height field, so nothing folds over), soft-sided; the shader draws the crisp edges.
static func _skull_features(p: Vector3) -> Array:
	var fw := smoothstep(0.02, 0.075, p.z)       # how much a point is on the face
	var ax := absf(p.x)
	var sx := signf(p.x) if p.x != 0.0 else 1.0
	var shade := 1.0
	var q := p
	# the sockets: deep round bowls, big for a cute face, a soft brow ridge over each
	var d := Vector2((ax - SOCKET.x) / SOCKET_R, (p.y - SOCKET.y) / (SOCKET_R * 1.1))
	var r := d.length()
	var bowl := smoothstep(1.12, 0.55, r)
	bowl = bowl * bowl * (3.0 - 2.0 * bowl)
	q.z -= SOCKET_DEPTH * bowl * fw
	var brow := exp(-pow((r - 1.22) / 0.24, 2.0)) * (0.3 + 0.7 * smoothstep(-0.5, 0.6, d.y))
	q.z += 0.005 * brow * fw
	shade -= 0.55 * bowl * fw
	# the nose: an upside-down heart, its point down
	var nose := _nose(ax, p.y)
	q.z -= 0.02 * nose * fw
	shade -= 0.5 * nose * fw
	# cheekbones: a soft bump under and outside each socket, and the arch running back along the side to the ear
	# (the cheekbones stand out past the jaw below them: the lead, round 4)
	var cheek := exp(-pow((ax - 0.09) / 0.026, 2.0) - pow((p.y - 2.103) / 0.022, 2.0))
	q.x += sx * 0.012 * cheek
	q.z += 0.004 * cheek * fw
	var side := smoothstep(0.08, 0.12, ax)
	q.x += sx * 0.006 * exp(-pow((p.y - 2.098) / 0.011, 2.0)) * smoothstep(-0.04, 0.02, p.z) * side
	# below the arch, a hollow where the jaw muscle would be, and the temples pinched in above it
	q.x -= sx * 0.007 * exp(-pow((p.y - 2.066) / 0.016, 2.0)) * smoothstep(-0.02, 0.03, p.z) * side
	q.x -= sx * 0.008 * exp(-pow((p.y - 2.17) / 0.035, 2.0) - pow((p.z - 0.06) / 0.04, 2.0)) * side
	# the mouth: inside, below the upper teeth, in shadow
	if p.y < TEETH_Y + 0.006 and p.z > 0.0:
		shade = minf(shade, lerpf(1.0, 0.25, smoothstep(TEETH_Y + 0.006, TEETH_Y - 0.008, p.y)))
	return [q, clampf(shade, 0.1, 1.0)]


static func skull_mesh(opts := {}) -> ArrayMesh:
	var key := "skull" + str(opts)
	if _cache.has(key):
		return _cache[key]
	_bulk = float(opts.get("bulk", 1.0))
	var xf := _skull_xf(opts)
	var b := K.Bag.new()
	b.use(rigid("head"))
	# rows close together across the face (eyes, nose, teeth), columns close together at the front
	var ys := []
	var y := 1.99
	while y < SKULL_TOP:
		ys.append(y)
		y += 0.006 if (y > 2.02 and y < 2.215) else (0.003 if y < 2.0 or y > 2.361 else 0.013)
	ys.append(SKULL_TOP)
	var cols := 52
	var base: int = b.v.size()
	b.group()
	for yy: float in ys:
		for j in cols:
			var u := -1.0 + 2.0 * j / cols
			var f := _skull_features(_skull_pt(yy, PI * 0.5 + PI * signf(u) * pow(absf(u), 1.6)))
			b.paint(Color(f[1], 1.0, 1.0, 0.0), P_SKULL)
			b.add(xf * (f[0] as Vector3))
	# (every quad wound the same way round, as the back of the head needs: the sockets' and nose's walls face every
	# which way, and winding each by its own direction from the middle turned some inside out)
	var probe := base + (ys.size() / 2) * cols
	var back_out: bool = (b.v[probe + 1] - b.v[probe]).cross(b.v[probe + cols + 1] - b.v[probe]).dot(b.v[probe] - xf * Vector3(0, 2.17, SKULL_ZC)) > 0.0
	for i in ys.size() - 1:
		for j in cols:
			var j2 := (j + 1) % cols
			var a0 := base + i * cols + j
			var a1 := base + i * cols + j2
			var a2 := base + (i + 1) * cols + j2
			var a3 := base + (i + 1) * cols + j
			# (Godot's front is clockwise seen from outside: tall_kit's tri())
			if back_out:
				b.idx.append_array([a0, a2, a1, a0, a3, a2])
			else:
				b.idx.append_array([a0, a1, a2, a0, a2, a3])
	# the upper teeth, hanging from the maxilla along its curve
	_teeth(b, xf, true)
	# the eyes: an ember deep in each socket
	var ec := eye_center()
	var k := xf.basis.get_scale().x
	for sx: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 0), P_EYE)
		knob(b, xf * Vector3(ec.x * sx, ec.y, ec.z), Vector3(EYE_R, EYE_R * 1.05, EYE_R * 0.6) * k / _bulk, Basis(), 6, 10)
	_bulk = 1.0
	_cache[key] = b.commit_rigid()
	return _cache[key]


# A row of teeth (upper on the skull, lower on the jaw): big, square-ish, toy-like, along the mouth's curve, the front
# ones a little longer. Their roots are buried in the bone.
static func _teeth(b, xf: Transform3D, upper: bool) -> void:
	var n := 8
	var k := xf.basis.get_scale().x
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.0142
		var z := (0.116 if upper else 0.11) - 2.3 * x * x + SKULL_ZC + 0.004
		var yaw := atan(-4.6 * x)      # (the curve's slope: each tooth faces out from it)
		var hy := (0.0125 if absf(x) < 0.03 else 0.0108) * (1.0 + 0.06 * sin(i * 2.7 + (0.0 if upper else 1.3)))
		var cc := Vector3(x, TEETH_Y + hy * 0.82 if upper else TEETH_Y - hy * 0.82, z)
		b.paint(Color(0.97, 1, 1, 0), P_TEETH)
		knob(b, xf * cc, Vector3(0.0062, hy, 0.0058) * k / _bulk, xf.basis.orthonormalized() * Basis(Vector3.UP, yaw), 4, 6, 0.55)


# The jaw (mandible): a horseshoe of bone, the chin a soft round U, the rami rising behind the cheeks to the hinge
# under each ear, a knob (the condyle) at each hinge; the lower teeth along its top. Rigid on the head and hinged at
# JAW_HINGE (MouthRig.hinge_jaw).
static func jaw_mesh(opts := {}) -> ArrayMesh:
	var key := "jaw" + str(opts)
	if _cache.has(key):
		return _cache[key]
	_bulk = float(opts.get("bulk", 1.0))
	var xf := _skull_xf(opts)
	var k := xf.basis.get_scale().x
	var b := K.Bag.new()
	b.use(rigid("head"))
	b.paint(Color(1, 1, 1, 0), P_BONE)
	# (the body runs right under the lower teeth, which follow the mouth's curve, so they sit IN the bone; the angles
	# and rami stay inside the cranium's outline seen from the front: wider and they read as a bucket handle)
	# (seen from the front the underside curves all the way across, lowest at the chin: flat, it read as a box)
	var half := [Vector3(0.08, 2.074, -0.024), Vector3(0.083, 2.05, -0.016), Vector3(0.082, 2.03, -0.002),
			Vector3(0.076, 2.012, 0.042), Vector3(0.062, 2.004, 0.084), Vector3(0.038, 1.999, 0.103), Vector3(0.0, 1.996, 0.107)]
	var pts := []
	for p: Vector3 in half:
		pts.append(xf * Vector3(p.x, p.y, p.z + SKULL_ZC))
	for i in range(half.size() - 2, -1, -1):
		var p: Vector3 = half[i]
		pts.append(xf * Vector3(-p.x, p.y, p.z + SKULL_ZC))
	var path := K.spline(pts, 40)
	var cnt := path.size()
	b.group()
	b.sweep(path, Vector3.BACK, 10, func(i: int, j: int) -> Vector2:
		var t := absf(float(i) / (cnt - 1) * 2.0 - 1.0)   # 0 the chin .. 1 a hinge
		var a := TAU * j / 10.0
		# across (thickness) and up (its height; on the rami, front to back)
		var th := K.curve([[0.0, 0.015], [0.3, 0.0135], [0.6, 0.011], [0.85, 0.009], [1.0, 0.0082]], t)
		var h := K.curve([[0.0, 0.021], [0.25, 0.02], [0.55, 0.019], [0.7, 0.019], [0.85, 0.015], [0.95, 0.0105], [1.0, 0.0095]], t)
		return Vector2(_sp(cos(a), 0.7) * th, _sp(sin(a), 0.7) * h) * k * _bulk)
	for sx: float in [-1.0, 1.0]:
		knob(b, xf * Vector3(0.08 * sx, 2.075, -0.024 + SKULL_ZC), Vector3(0.011, 0.009, 0.014) * k)
	_teeth(b, xf, false)
	_bulk = 1.0
	_cache[key] = b.commit_rigid()
	return _cache[key]


# The neck: four cervical vertebrae from the top of the ribcage up under the skull (chest, then head).
static func neck_mesh(opts := {}) -> ArrayMesh:
	var key := "neck" + str(opts)
	if _cache.has(key):
		return _cache[key]
	_bulk = float(opts.get("bulk", 1.0))
	var b := K.Bag.new()
	_column(b, [[1.872, 0.026, 0.02], [1.906, 0.025, 0.0195], [1.94, 0.024, 0.019], [1.974, 0.024, 0.0185]], 1.853, 1.998)
	_bulk = 1.0
	_cache[key] = b.commit()
	return _cache[key]


# ---------------------------------------------------------------- the spine

static func _bone_at(y: float) -> String:
	if y < 1.2672:
		return "hips"
	if y < 1.6872:
		return "spine"
	if y < 1.9479:
		return "chest"
	return "head"


# A ring of the spine at height y, radius r (an oval, a little shallower than wide).
static func _spine_ring(y: float, r: float) -> Array:
	var c := Vector3(0, y, spine_z(y))
	var loop := []
	for j in 8:
		var a := TAU * j / 8.0
		loop.append(c + Vector3(cos(a) * r, 0, sin(a) * r * 0.85))
	return loop


# A stack of vertebrae ([y, height, radius] each), with discs of cartilage between them (and from y0 below the first
# to y1 above the last): each vertebra a spool, a knob sticking back from it (the spinous process); the lumbar ones
# (radius over 0.026) little wings to the sides too. A disc where two rig bones meet is blended between them.
static func _column(b, verts: Array, y0: float, y1: float) -> void:
	for i in verts.size():
		var yc: float = verts[i][0]
		var h: float = verts[i][1]
		var r: float = verts[i][2] * _bulk
		var bone := _bone_at(yc)
		b.use(rigid(bone))
		b.paint(Color(1, 1, 1, 0), P_BONE)
		var rings := []
		for pr in [[-0.5, 0.88], [-0.36, 1.0], [0.0, 0.86], [0.36, 1.0], [0.5, 0.88]]:
			rings.append(_spine_ring(yc + h * pr[0], r * pr[1]))
		b.group()
		b.tube(rings, true)
		var back := Vector3(0, yc, spine_z(yc) - r * 0.6)
		var tip := back + Vector3(0, -h * 0.55, -r * 0.55 - 0.024)
		shaft(b, [back, tip], Vector3.RIGHT, func(t: float) -> float: return lerpf(r * 0.42, r * 0.3, t) / _bulk, 5, 1.6, 2)
		knob(b, tip, Vector3(r * 0.3, r * 0.36, r * 0.3) / _bulk, Basis(), 4, 6)
		if r > 0.026:
			for sx: float in [-1.0, 1.0]:
				var root := Vector3(sx * r * 0.7, yc, spine_z(yc) - r * 0.2)
				shaft(b, [root, root + Vector3(sx * 0.03, 0.004, -0.008)], Vector3.UP, func(t: float) -> float:
					return lerpf(r * 0.34, r * 0.26, t) / _bulk, 5, 1.5, 2)
		# the disc below it (and above the last), on the bones of the vertebrae either side
		for e in ([0, 1] if i == verts.size() - 1 else [0]):
			var lo: float
			var hi: float
			var b_lo: String
			var b_hi: String
			if e == 0:
				lo = (verts[i - 1][0] + verts[i - 1][1] * 0.48) if i > 0 else y0
				hi = yc - h * 0.48
				b_lo = _bone_at(verts[i - 1][0]) if i > 0 else _bone_at(y0 - 0.006)
				b_hi = bone
			else:
				lo = yc + h * 0.48
				hi = y1
				b_lo = bone
				b_hi = _bone_at(y1 + 0.006)
			b.use(rigid(b_lo) if b_lo == b_hi else blend(b_lo, b_hi, 0.5))
			b.paint(Color(0.92, 1, 1, 0), P_CART)
			b.group()
			b.tube([_spine_ring(lo, r * 0.74), _spine_ring(hi, r * 0.74)], true)


# ---------------------------------------------------------------- the upper body

static func upper_mesh(opts := {}) -> ArrayMesh:
	var key := "upper" + str(opts)
	if _cache.has(key):
		return _cache[key]
	_bulk = float(opts.get("bulk", 1.0))
	var b := K.Bag.new()
	# the spine, lumbar (big, winged) and thoracic, from the sacrum up to the neck
	var verts := []
	for i in 5:
		verts.append([1.297 + i * 0.0412, 0.033, 0.03 - i * 0.0008])
	for i in 8:
		verts.append([1.5 + i * 0.0486, 0.034, 0.0245 - i * 0.0004])
	_column(b, verts, 1.268, 1.853)
	if opts.get("ribs", true):
		_ribcage(b)
	_shoulders(b)
	for side: float in [-1.0, 1.0]:
		_arm(b, side)
		if opts.get("hands", true):
			var grip: Dictionary = opts.get("grip_l" if side > 0 else "grip_r", {})
			if grip.is_empty():
				_hand(b, side)
			else:
				_fist(b, side, grip)
	_bulk = 1.0
	_cache[key] = b.commit()
	return _cache[key]


# The ribs: six pairs, each a flat, carved band from its vertebra round the side to the front, sloping down as ribs do;
# the top four meet the breastbone, the two below end short and are tied up to it by cartilage. Real gaps between.
static func _ribcage(b) -> void:
	for i in RIBS.size():
		var yb: float = RIBS[i][0]
		var w: float = RIBS[i][1]
		var dp: float = RIBS[i][2]
		var drop: float = RIBS[i][3]
		var bone := _bone_at(yb)
		var zs := spine_z(yb)
		var bony := i < RIB_BONY
		for sx: float in [-1.0, 1.0]:
			var m := Vector3(sx, 1, 1)
			var pts := [Vector3(0.016, yb, zs), Vector3(0.05, yb - 0.004, zs - 0.024), Vector3(0.6 * w, yb - drop * 0.08, -0.86 * dp),
					Vector3(0.93 * w, yb - drop * 0.22, -0.42 * dp), Vector3(w, yb - drop * 0.42, 0.06 * dp),
					Vector3(0.87 * w, yb - drop * 0.66, 0.6 * dp), Vector3(0.52 * w, yb - drop * 0.88, 0.92 * dp)]
			if bony:
				pts.append(Vector3(0.024, yb - drop, dp + 0.004))
			var mp := pts.map(func(p: Vector3) -> Vector3: return p * m)
			b.use(rigid(bone))
			b.paint(Color(1, 1, 1, 0), P_BONE)
			# (a flat band: tall up and down, thin through; its head by the spine rounder)
			var path := K.spline(mp, 16)
			var cnt := path.size()
			b.group()
			b.sweep(path, Vector3.UP, 6, func(ii: int, j: int) -> Vector2:
				var t := float(ii) / (cnt - 1)
				var a := TAU * (j + 0.5) / 6.0
				var wd := K.curve([[0.0, 0.0085], [0.08, 0.0078], [0.3, 0.0115], [0.75, 0.0125], [1.0, 0.0105 if bony else 0.0085]], t)
				var th := K.curve([[0.0, 0.0075], [0.1, 0.0055], [1.0, 0.0045]], t)
				return Vector2(_sp(cos(a), 0.7) * th, _sp(sin(a), 0.7) * wd) * _bulk, true)
			if not bony:
				# the costal cartilage: from the rib's end up to the breastbone's foot
				var end: Vector3 = mp[-1]
				var foot := Vector3(0.016 * sx, STERNUM_BOTTOM + 0.024, 0.106)
				var cart := [end, end.lerp(foot, 0.5) + Vector3(0.012 * sx, -0.004, 0.006), foot]
				b.use(blend(bone, "chest", 0.5))
				b.paint(Color(0.95, 1, 1, 0), P_CART)
				shaft(b, cart, Vector3.UP, func(t: float) -> float: return lerpf(0.0068, 0.0058, t), 6, 1.3, 6)
	# the breastbone: a carved plate down the front, broad at the top (where the collarbones and first ribs meet it)
	b.use(rigid("chest"))
	b.paint(Color(1, 1, 1, 0), P_BONE)
	var st := [Vector3(0, STERNUM_TOP, 0.086), Vector3(0, 1.78, 0.104), Vector3(0, 1.7, 0.113), Vector3(0, 1.62, 0.112),
			Vector3(0, STERNUM_BOTTOM, 0.104)]
	var sp := K.spline(st, 14)
	var sc := sp.size()
	b.group()
	b.sweep(sp, Vector3.BACK, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (sc - 1)
		var a := TAU * (j + 0.5) / 8.0
		var hw := K.curve([[0.0, 0.019], [0.12, 0.026], [0.25, 0.017], [0.35, 0.02], [0.75, 0.019], [0.9, 0.012], [1.0, 0.004]], t)
		return Vector2(_sp(cos(a), 0.65) * hw, _sp(sin(a), 0.75) * 0.0075) * _bulk, true)


# The shoulders: collarbones from the breastbone out to each shoulder, a shoulder blade on the back with its ridge
# running out to the point of the shoulder (the acromion, a cap over the arm's ball), and the shallow socket the ball
# turns in. All on the chest.
static func _shoulders(b) -> void:
	b.use(rigid("chest"))
	b.paint(Color(1, 1, 1, 0), P_BONE)
	for sx: float in [-1.0, 1.0]:
		var m := Vector3(sx, 1, 1)
		# the collarbone: a gentle S, knobbed at both ends
		var cl := [Vector3(0.022, 1.836, 0.09), Vector3(0.08, 1.846, 0.094), Vector3(0.15, 1.858, 0.062), Vector3(0.2, 1.866, 0.022),
				Vector3(0.232, 1.866, -0.006)]
		shaft(b, cl.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.011, 0.0085, 0.011), 6, 0.8, 10)
		knob(b, Vector3(0.026, 1.836, 0.09) * m, Vector3(0.011, 0.01, 0.011), Basis(), 4, 6)
		# the acromion: a cap over the top of the arm's ball
		knob(b, Vector3(0.238, 1.866, -0.012) * m, Vector3(0.022, 0.011, 0.02), Basis(), 5, 8)
		# the shoulder blade: a rounded triangle lying on the back of the ribs, its ridge out to the acromion
		var e3 := Vector3(0.28 * sx, 0.0, -1.0).normalized()           # its back face's normal (back, a little out)
		var e2 := (Vector3.UP - e3 * e3.y).normalized()
		var e1 := e2.cross(e3).normalized()
		# (a rounded triangle, point down: corners at the medial top, lateral top and bottom; the edges bent in round
		# the ribs)
		plate(b, Vector3(0.124 * sx, 1.752, -0.126), e1, e2, e3, func(ang: float) -> float:
			var tri := cos(PI / 3.0) / cos(fposmod(ang - PI / 2.0 + PI / 3.0, TAU / 3.0) - PI / 3.0)
			return lerpf(tri, 0.62, 0.3) * 0.078,
			0.013, 0.02, 6, 15)
		var ridge := [Vector3(0.07, 1.79, -0.13), Vector3(0.15, 1.81, -0.128), Vector3(0.21, 1.84, -0.08), Vector3(0.238, 1.862, -0.02)]
		shaft(b, ridge.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.007, 0.0065, 0.011), 6, 1.5, 8)
		# the socket (the glenoid): a shallow bowl round the inside of the arm's ball
		cup(b, (SHOULDER + Vector3(0.004, 0.002, -0.002)) * m, Vector3(sx, 0, 0), 0.033, 0.0, 10)


# An arm (side +1 its left): the humerus with its ball at the shoulder and a broad, two-lobed end at the elbow; the
# forearm's two bones (radius in front, ulna behind, a real gap between), the ulna's point behind the elbow.
static func _arm(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.paint(Color(1, 1, 1, 0), P_BONE)
	b.use(rigid("upperarm" + s))
	knob(b, Vector3(SHOULDER.x + 0.004, SHOULDER.y + 0.002, -0.002) * m, Vector3(0.033, 0.032, 0.032), Basis(), 8, 10)
	var hum := [Vector3(0.276, 1.818, 0.0), Vector3(0.36, 1.816, -0.008), Vector3(0.47, 1.817, -0.014), Vector3(0.59, 1.821, -0.02)]
	shaft(b, hum.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.024, 0.0155, 0.02), 8, 0.92, 12)
	# the elbow's end: two lobes along the hinge (up and down in the rest pose: the forearm bends forward)
	for dy: float in [-1.0, 1.0]:
		knob(b, Vector3(ELBOW.x - 0.012, ELBOW.y + 0.0125 * dy, ELBOW.z + 0.002) * m, Vector3(0.021, 0.0155, 0.022))
	b.use(rigid("lowerarm" + s))
	# the ulna's point (the olecranon) behind the elbow, and its long shaft along the back of the forearm
	knob(b, Vector3(ELBOW.x + 0.004, ELBOW.y, -0.046) * m, Vector3(0.017, 0.018, 0.015))
	var ul := [Vector3(0.632, 1.8213, -0.04), Vector3(0.72, 1.8213, -0.03), Vector3(0.86, 1.8213, -0.022), Vector3(0.968, 1.8213, -0.019)]
	shaft(b, ul.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.0135, 0.0085, 0.0105), 6, 1.1, 10)
	# the radius: a round head by the elbow, thickening down to the wrist
	knob(b, Vector3(0.647, 1.8213, 0.0) * m, Vector3(0.012, 0.0145, 0.0145), Basis(), 5, 8)
	var ra := [Vector3(0.652, 1.8213, 0.003), Vector3(0.74, 1.8215, 0.007), Vector3(0.87, 1.8215, 0.01), Vector3(0.968, 1.8213, 0.016)]
	shaft(b, ra.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.0105, 0.0085, 0.0135), 6, 1.05, 10)
	# the knobs at the wrist (each bone's end)
	knob(b, Vector3(0.966, 1.8213, -0.02) * m, Vector3(0.011, 0.012, 0.011), Basis(), 4, 6)
	knob(b, Vector3(0.966, 1.8213, 0.017) * m, Vector3(0.012, 0.012, 0.014), Basis(), 4, 6)


# A hand (palm down at rest, thumb forward): the wrist's carpals in a knob on the wrist joint, four slim bones across
# the palm, and four fingers curling a little, each one sweep with knuckles swelling along it; the thumb from the
# carpals, forward and out.
static func _hand(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.paint(Color(1, 1, 1, 0), P_BONE)
	b.use(rigid("wrist" + s))
	knob(b, Vector3(0.992, 1.8213, -0.002) * m, Vector3(0.019, 0.0135, 0.03), Basis(), 5, 8, 0.8)
	var zs := [0.023, 0.008, -0.007, -0.021]
	for f in 4:
		var z0: float = zs[f] * 0.75
		var z1: float = zs[f] * 1.18
		shaft(b, [Vector3(1.0, 1.822, z0) * m, Vector3(1.04, 1.8225, (z0 + z1) * 0.5) * m, Vector3(1.072, 1.8205, z1) * m], Vector3.UP,
				long_r(0.0068, 0.0052, 0.0078), 5, 0.9, 4)
	# the thumb: its palm bone, then two joints, forward and a little down
	var th := [Vector3(0.995, 1.817, 0.026), Vector3(1.02, 1.812, 0.048), Vector3(1.045, 1.806, 0.064), Vector3(1.07, 1.8, 0.074),
			Vector3(1.09, 1.795, 0.079)]
	_finger(b, th.map(func(p: Vector3) -> Vector3: return p * m), 0.0072, [0.0, 0.45, 0.75])
	b.use(rigid("hand" + s))
	var lens := [0.088, 0.1, 0.094, 0.078]
	for f in 4:
		var z: float = zs[f] * 1.2
		var L: float = lens[f]
		var x0 := KNUCKLES_X - 0.002
		var pts := [Vector3(x0, 1.8205, z), Vector3(x0 + L * 0.4, 1.818, z * 1.06), Vector3(x0 + L * 0.72, 1.808, z * 1.1),
				Vector3(x0 + L * 0.95, 1.794, z * 1.1), Vector3(x0 + L * 1.05, 1.784, z * 1.08)]
		_finger(b, pts.map(func(p: Vector3) -> Vector3: return p * m), 0.0068 - f * 0.0003, [0.0, 0.42, 0.74])


# A hand closed round a grip (opts "grip_r" / "grip_l": {"at": the grip's middle at rest, "dir": its axis at rest,
# "r": its radius}; a staff, a sword's hilt): the palm as _hand's, the four fingers each wrapped round the grip side by
# side along it, the thumb round the other way over them. Hang what it holds on "hand.r" / "hand.l" (K.hang) along the
# same axis.
static func _fist(b, side: float, grip: Dictionary) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	var g: Vector3 = grip["at"]
	var ax: Vector3 = (grip["dir"] as Vector3).normalized()
	var gr: float = grip["r"]
	b.paint(Color(1, 1, 1, 0), P_BONE)
	b.use(rigid("wrist" + s))
	knob(b, Vector3(0.992, 1.8213, -0.002) * m, Vector3(0.019, 0.0135, 0.03), Basis(), 5, 8, 0.8)
	var zs := [0.023, 0.008, -0.007, -0.021]
	for f in 4:
		var z0: float = zs[f] * 0.75
		var z1: float = zs[f] * 1.18
		shaft(b, [Vector3(1.0, 1.822, z0) * m, Vector3(1.04, 1.8225, (z0 + z1) * 0.5) * m, Vector3(1.072, 1.8205, z1) * m], Vector3.UP,
				long_r(0.0068, 0.0052, 0.0078), 5, 0.9, 4)
	# the fingers, each from its knuckle round the grip (on the hand bone)
	b.use(rigid("hand" + s))
	for f in 4:
		var knuckle := Vector3(KNUCKLES_X - 0.002, 1.8205, float(zs[f]) * 1.2) * m
		var along := (knuckle - g).dot(ax)
		var c := g + ax * along
		var d0 := (knuckle - c).normalized()
		var d1 := ax.cross(d0)
		# (wound the way that takes the finger down under the palm first: away from the back of the hand)
		if d1.y > 0.0:
			d1 = -d1
		var rr := gr + 0.0075
		var pts := [knuckle]
		for k in 7:
			var th := lerpf(0.35, 4.3, float(k) / 6.0)
			pts.append(c + (d0 * cos(th) + d1 * sin(th)) * rr)
		_finger(b, pts, 0.0068 - f * 0.0003, [0.0, 0.3, 0.62], 12)
	# the thumb: from the carpals over the front of the fingers, round the grip the other way
	b.use(rigid("wrist" + s))
	var t0 := Vector3(0.995, 1.817, 0.026) * m
	var tc := g + ax * ((t0 - g).dot(ax) + 0.028)
	var e0 := (t0 - tc).normalized()
	var e1 := ax.cross(e0)
	if e1.y < 0.0:
		e1 = -e1
	var tp := [t0]
	for k in 5:
		var th := lerpf(0.5, 2.6, float(k) / 4.0)
		tp.append(tc + (e0 * cos(th) + e1 * sin(th)) * (gr + 0.0085))
	_finger(b, tp, 0.0072, [0.0, 0.4, 0.75], 10)


# One finger or toe: a single smooth sweep, swelling into a knuckle at each joint (`knuckles`: where, 0..1 along it),
# its tip rounded.
static func _finger(b, pts: Array, r: float, knuckles: Array, n := 10) -> void:
	var path := K.spline(pts, n)
	var cnt := path.size()
	b.group()
	b.sweep(path, Vector3.UP, 6, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 6.0
		var kk := 0.0
		for kt: float in knuckles:
			kk = maxf(kk, exp(-pow((t - kt) / 0.09, 2.0)))
		var rr := r * (1.0 - 0.22 * t) * (1.0 + 0.42 * kk) * _bulk
		return Vector2(cos(a) * rr, sin(a) * rr * 0.9), true)
	knob(b, path[cnt - 1], Vector3.ONE * r * 0.82, Basis(), 4, 6)


# ---------------------------------------------------------------- the lower body

static func lower_mesh(opts := {}) -> ArrayMesh:
	var key := "lower" + str(opts)
	if _cache.has(key):
		return _cache[key]
	_bulk = float(opts.get("bulk", 1.0))
	var b := K.Bag.new()
	_pelvis(b)
	for side: float in [-1.0, 1.0]:
		_leg(b, side)
		if opts.get("feet", true):
			_foot(b, side)
	_bulk = 1.0
	_cache[key] = b.commit()
	return _cache[key]


# A curved plate of bone (a shoulder blade's or hip's kind): a lens round `c` in the plane of e1 (across) and e2 (up),
# its outline r(angle) (angle 0 along e1, PI/2 along e2), `th` thick in the middle, rounded at the rim, the edges bent
# `cup` back along -e3 (e3 the face it shows).
static func plate(b, c: Vector3, e1: Vector3, e2: Vector3, e3: Vector3, outline: Callable, th: float, cup_k := 0.0, lat := 6, lon := 16) -> void:
	b.group()
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3:
		var ang := atan2(d.z, d.x)
		var rr: float = outline.call(ang)
		var u2 := d.x * d.x + d.z * d.z
		return e1 * (d.x * rr) + e2 * (d.z * rr) + e3 * _sp(d.y, 0.6) * th * 0.5 * _bulk - e3 * cup_k * u2)


# A fan of bone from point `root` out to the curve `edge` (a hip's wing): rings across the fan, each a thin lens from
# the root to the edge (`th` thick, rounding off to the edge), dished `dish` toward the fan's back.
static func _fan(b, root: Vector3, edge: Array, th: float, dish: float) -> void:
	var steps := 6
	var loop_n := steps * 2
	var base: int = b.v.size()
	var mids := []        # per vertex: the fan's middle surface under it (to wind each face outward from)
	var ends := []
	b.group()
	for i in edge.size():
		var c: Vector3 = edge[i]
		var tang: Vector3 = (edge[mini(i + 1, edge.size() - 1)] as Vector3) - (edge[maxi(i - 1, 0)] as Vector3)
		var n := (c - root).cross(tang).normalized()
		if n.z < 0.0:
			n = -n        # (its face toward the front)
		# round the lens: out along the front face from the root to the edge, back along the back face
		for k in loop_n:
			var v := float(k) / steps if k <= steps else float(loop_n - k) / steps
			var face := 1.0 if k <= steps else -1.0
			var p := root.lerp(c, v) - n * absf(dish) * sin(PI * v) * 1.5
			var t := th * 0.5 * sqrt(maxf(0.0, 1.0 - pow(v, 4.0))) * _bulk
			b.add(p + n * t * face)
			mids.append(p - (c - root).normalized() * 0.004)
		if i == 0 or i == edge.size() - 1:
			ends.append([base + i * loop_n, -tang if i == 0 else tang])
	for i in edge.size() - 1:
		for k in loop_n:
			var k2 := (k + 1) % loop_n
			var a0 := base + i * loop_n + k
			var a1 := base + i * loop_n + k2
			var a2 := base + (i + 1) * loop_n + k2
			var a3 := base + (i + 1) * loop_n + k
			var o: Vector3 = Vector3.ZERO
			for a in [a0, a1, a2, a3]:
				o += b.v[a] - (mids[a - base] as Vector3)
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	for e in ends:
		var s0: int = e[0]
		var cen := Vector3.ZERO
		for k in loop_n:
			cen += b.v[s0 + k] / loop_n
		var ci: int = b.add(cen)
		for k in loop_n:
			b.tri(ci, s0 + k, s0 + (k + 1) % loop_n, e[1])


# The pelvis: a shield of a sacrum behind, a flared, dished blade each side rising from the hip socket (the iliac
# wings, their crests rounded), a cup round each hip's ball, a loop of bone below each socket round the oval hole (the
# obturator) to the sit bone behind and the pubic bones meeting in front, and a little curled tail. All on the hips.
static func _pelvis(b) -> void:
	b.use(rigid("hips"))
	b.paint(Color(1, 1, 1, 0), P_BONE)
	# the sacrum: a shield, point down, tipped back
	var s3 := Vector3(0, 0.25, -1).normalized()
	var s2 := Vector3(0, 1, 0.25).normalized()
	plate(b, Vector3(0, 1.2, -0.094), Vector3.RIGHT, s2, s3, func(a: float) -> float:
		var down := maxf(0.0, -sin(a))
		return 0.058 * (1.0 + 0.55 * down) * (1.0 - 0.5 * down * absf(cos(a))),
		0.022, 0.012, 7, 16)
	for sx: float in [-1.0, 1.0]:
		var m := Vector3(sx, 1, 1)
		# the iliac wing: a fan of bone from the hip socket up to its crest, which arcs from the sacrum round to the
		# front point of the hip; dished, its face turned forward and in; the crest a rounded rim
		var crest := (K.spline([Vector3(0.04, 1.262, -0.09), Vector3(0.085, 1.318, -0.08), Vector3(0.14, 1.338, -0.05),
				Vector3(0.185, 1.318, -0.005), Vector3(0.19, 1.272, 0.04)], 16) as Array).map(func(p: Vector3) -> Vector3: return p * m)
		_fan(b, HIP * m + Vector3(-0.012 * sx, 0.01, -0.006), crest, 0.012, 0.012 * sx)
		shaft(b, crest, Vector3.UP, long_r(0.0085, 0.0095, 0.0105), 6, 1.0, 16)
		# the socket round the femur's ball, open out and down
		cup(b, HIP * m, Vector3(0.82 * sx, -0.5, 0.1), 0.033, 0.38, 12)
		# below it: the loop round the obturator hole, the sit bone at its back, the pubic bone to the front
		var loop := [Vector3(0.128, 1.155, -0.032), Vector3(0.1, 1.085, -0.045), Vector3(0.07, 1.06, -0.02), Vector3(0.045, 1.064, 0.045),
				Vector3(0.012, 1.08, 0.08)]
		shaft(b, loop.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.013, 0.0105, 0.012), 6, 1.0, 12)
		var top := [Vector3(0.11, 1.175, 0.04), Vector3(0.06, 1.12, 0.07), Vector3(0.012, 1.098, 0.083)]
		shaft(b, top.map(func(p: Vector3) -> Vector3: return p * m), Vector3.UP, long_r(0.012, 0.0095, 0.011), 6, 1.0, 8)
		knob(b, Vector3(0.096, 1.08, -0.048) * m, Vector3(0.017, 0.022, 0.017), Basis(), 5, 8)
	# where the pubic bones meet in front
	knob(b, Vector3(0, 1.088, 0.083), Vector3(0.016, 0.02, 0.013), Basis(), 5, 8)
	# the coccyx: three little beads curling under the sacrum
	for k in 3:
		knob(b, Vector3(0, 1.098 - k * 0.017, -0.098 + k * 0.009), Vector3(0.011 - k * 0.002, 0.0085, 0.009), Basis(), 4, 6)


# A leg (side +1 its left): the femur, its ball in the hip's cup, a short neck out to the knob at the hip's side (the
# trochanter), the shaft angling in to the knee; two round condyles and a kneecap; the shin's two bones (the tibia in
# front, broad at the knee; the slim fibula behind and outside, a real gap between), and the ankle's knobs.
static func _leg(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.paint(Color(1, 1, 1, 0), P_BONE)
	b.use(rigid("upperleg" + s))
	knob(b, HIP * m, Vector3(0.033, 0.033, 0.033), Basis(), 8, 10)
	shaft(b, [Vector3(0.15, 1.176, 0.0) * m, Vector3(0.172, 1.162, -0.003) * m, Vector3(0.19, 1.15, -0.005) * m], Vector3.FORWARD,
			long_r(0.02, 0.018, 0.022), 6, 1.0, 3)
	knob(b, Vector3(0.194, 1.154, -0.007) * m, Vector3(0.028, 0.03, 0.027), Basis(), 6, 8)
	var fem := [Vector3(0.19, 1.15, -0.004), Vector3(0.18, 1.0, 0.004), Vector3(0.163, 0.82, 0.012), Vector3(0.149, 0.66, 0.017)]
	shaft(b, fem.map(func(p: Vector3) -> Vector3: return p * m), Vector3.FORWARD, long_r(0.024, 0.019, 0.026), 8, 0.95, 14)
	for dx: float in [-1.0, 1.0]:
		knob(b, Vector3(KNEE.x + 0.019 * dx, KNEE.y + 0.014, KNEE.z - 0.002) * m, Vector3(0.022, 0.026, 0.029))
	knob(b, Vector3(KNEE.x, KNEE.y + 0.03, KNEE.z + 0.034) * m, Vector3(0.019, 0.023, 0.009), Basis(Vector3.RIGHT, -0.15), 5, 8)
	b.use(rigid("lowerleg" + s))
	# the tibia: a broad top under the condyles, a bump below its front, the shaft down to the ankle's inner knob
	knob(b, Vector3(KNEE.x, KNEE.y - 0.022, KNEE.z) * m, Vector3(0.039, 0.016, 0.031), Basis(), 5, 10, 0.85)
	knob(b, Vector3(KNEE.x, KNEE.y - 0.055, KNEE.z + 0.02) * m, Vector3(0.011, 0.016, 0.008), Basis(), 4, 6)
	var tib := [Vector3(0.144, 0.585, 0.017), Vector3(0.143, 0.45, 0.002), Vector3(0.14, 0.3, -0.03), Vector3(0.138, 0.18, -0.055)]
	shaft(b, tib.map(func(p: Vector3) -> Vector3: return p * m), Vector3.FORWARD, long_r(0.026, 0.0165, 0.02), 8, 1.0, 14)
	knob(b, Vector3(0.124, 0.168, -0.058) * m, Vector3(0.013, 0.017, 0.015), Basis(), 4, 6)
	var fib := [Vector3(0.178, 0.57, -0.006), Vector3(0.18, 0.42, -0.02), Vector3(0.177, 0.28, -0.045), Vector3(0.172, 0.18, -0.066)]
	shaft(b, fib.map(func(p: Vector3) -> Vector3: return p * m), Vector3.FORWARD, long_r(0.0105, 0.0072, 0.009), 6, 1.0, 10)
	knob(b, Vector3(0.178, 0.575, -0.005) * m, Vector3(0.012, 0.013, 0.012), Basis(), 4, 6)
	knob(b, Vector3(0.172, 0.16, -0.068) * m, Vector3(0.012, 0.018, 0.013), Basis(), 4, 6)


# A foot: the talus on the ankle joint, the heel bone back and down, a block of small bones over the arch, four slim
# bones splaying to the ball of the foot, then the toes (on the toes bone), the big toe inside and thicker. Its soles
# just clear the floor.
static func _foot(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	var s := ".l" if side > 0 else ".r"
	b.paint(Color(1, 1, 1, 0), P_BONE)
	b.use(rigid("foot" + s))
	knob(b, Vector3(ANKLE.x, ANKLE.y - 0.012, ANKLE.z + 0.004) * m, Vector3(0.026, 0.022, 0.032))
	shaft(b, [Vector3(0.1453, 0.115, -0.07) * m, Vector3(0.1453, 0.07, -0.095) * m, Vector3(0.1453, 0.036, -0.112) * m], Vector3.RIGHT,
			long_r(0.024, 0.021, 0.026), 6, 1.0, 4)
	knob(b, Vector3(0.1453, 0.034, -0.114) * m, Vector3(0.022, 0.024, 0.024))
	knob(b, Vector3(0.1453, 0.085, -0.005) * m, Vector3(0.036, 0.024, 0.036), Basis(Vector3.RIGHT, 0.5), 5, 8, 0.8)
	# the talus's neck, forward and down from it into the block of the arch (without it the front of the foot floated
	# loose below the ankle: a gap that showed whenever the toes pointed, as in a jump)
	shaft(b, [Vector3(ANKLE.x, ANKLE.y - 0.014, ANKLE.z + 0.008) * m, Vector3(0.1453, 0.112, -0.03) * m, Vector3(0.1453, 0.09, -0.01) * m],
			Vector3.RIGHT, long_r(0.021, 0.0165, 0.022), 7, 0.8, 5)
	var xs := [-0.032, -0.011, 0.01, 0.03]      # (inside first: x falls toward the middle of the body)
	for f in 4:
		var x0 := 0.1453 + float(xs[f]) * 0.7
		var x1 := 0.1453 + float(xs[f]) * 1.25
		shaft(b, [Vector3(x0, 0.075, 0.012) * m, Vector3(x1, 0.022, 0.072) * m], Vector3.UP, long_r(0.0085, 0.0068, 0.0098), 5, 1.0, 4)
	b.use(rigid("toes" + s))
	for f in 4:
		var x := 0.1453 + float(xs[f]) * 1.3
		var r := 0.0105 if f == 0 else 0.0078
		var L := 0.07 if f == 0 else 0.058 - f * 0.004
		_finger(b, [Vector3(x, 0.022, 0.076) * m, Vector3(x, 0.02, 0.076 + L * 0.45) * m, Vector3(x, 0.016, 0.076 + L * 0.8) * m,
				Vector3(x, 0.013, 0.076 + L) * m], r, [0.0, 0.5], 7)


# ---------------------------------------------------------------- the wings

# A skeleton's bat wing (side +1 its left; wing space as demon_wings.gd: x out times the side, y up, z front, the root
# at the origin): the same joints as the demons' wings (so wing_motion folds and beats it like theirs: S, E, W and the
# FINGERS), but its arm and fingers are bones (in the bone's material, surface 0), knuckled at the joints and clawed
# at the tips, with the leathery membrane stretched between them (DemonWings' panels and skin, surface 1).
static func wing_mesh(side: float) -> ArrayMesh:
	var key := "wing%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	_bulk = 1.0
	var m := Vector3(side, 1, 1)
	var S: Vector3 = DemonWings.S
	var E: Vector3 = DemonWings.E
	var W: Vector3 = DemonWings.W
	var F: Array = DemonWings.FINGERS
	var mm := func(pts: Array) -> Array: return pts.map(func(p: Vector3) -> Vector3: return p * m)
	var b := K.Bag.new()
	b.use(rigid("chest"))
	b.paint(Color(1, 1, 1, 0), P_BONE)
	# the root: a knuckle against the shoulder blade, then the arm, the elbow, the forearm's two bones, the wrist
	knob(b, S * m, Vector3(0.05, 0.045, 0.046), Basis(), 6, 9)
	shaft(b, mm.call([S, S.lerp(E, 0.5) + Vector3(0, 0.025, 0.006), E]), Vector3.FORWARD, long_r(0.036, 0.022, 0.03), 8, 0.9, 10)
	knob(b, E * m, Vector3(0.036, 0.032, 0.032), Basis(), 6, 9)
	shaft(b, mm.call([E, E.lerp(W, 0.5) + Vector3(0, 0.024, 0.012), W]), Vector3.FORWARD, long_r(0.026, 0.016, 0.022), 7, 0.9, 10)
	shaft(b, mm.call([E + Vector3(0.01, -0.024, -0.012), E.lerp(W, 0.5) + Vector3(0, -0.006, -0.016), W + Vector3(-0.01, -0.016, -0.01)]),
			Vector3.FORWARD, long_r(0.017, 0.01, 0.014), 6, 1.0, 10)
	knob(b, W * m, Vector3(0.032, 0.03, 0.03), Basis(), 6, 9)
	# the fingers, a knuckle at the middle of each, a hooked claw at its tip; the thumb's claw at the wrist
	for f in F:
		var mid: Vector3 = W + (f[0] as Vector3)
		var tip: Vector3 = W + (f[1] as Vector3)
		_finger(b, mm.call([W, W.lerp(mid, 0.5), mid, mid.lerp(tip, 0.5), tip]), 0.0145, [0.0, 0.5], 12)
		var dir := (tip - mid).normalized()
		shaft(b, mm.call([tip, tip + dir * 0.03 + Vector3(0, -0.008, -0.006), tip + dir * 0.048 + Vector3(0, -0.03, -0.014)]),
				Vector3.FORWARD, func(t: float) -> float: return 0.01 * (1.0 - t * 0.92), 6, 1.0, 5)
	shaft(b, mm.call([W + Vector3(0.0, 0.03, 0.02), W + Vector3(0.02, 0.1, 0.05), W + Vector3(0.065, 0.14, 0.025)]), Vector3.FORWARD,
			func(t: float) -> float: return 0.018 * (1.0 - t * 0.9), 6, 1.0, 6)
	var out := b.commit_rigid()
	# the membrane between them
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ribs := []
	for f in F:
		ribs.append(DemonWings._curve([W, W + (f[0] as Vector3), W + (f[1] as Vector3)], 10))
	ribs.append(DemonWings._curve([W, E, S], 10))
	for i in ribs.size() - 1:
		DemonWings._panel(st, ribs[i], ribs[i + 1], -0.55 if i == ribs.size() - 2 else 0.2, float(i), m, side)
	st.generate_normals()
	out = st.commit(out)
	WingMotion.tag(out, WingMotion.membrane(S, E, W, F))
	_cache[key] = out
	return out


# ---------------------------------------------------------------- the shader

const SHADER := """
uniform vec3 bone_col : source_color = vec3(0.93, 0.89, 0.79);
uniform vec3 eye_col = vec3(1.0, 0.3, 0.06);     // (sRGB, made linear below, as the KayKit skeletons' eyes are)
uniform vec3 eye_c = vec3(0.054, 2.158, 0.09);   // the left eye's centre (in the skull's tables; the right mirrors it)
uniform float eye_r = 0.02;
uniform vec3 sock = vec3(0.054, 2.158, 0.037);   // the left socket's middle (x, y) and radius
uniform vec2 nose_teeth = vec2(2.074, 2.031);    // the nose's point, the teeth's line
uniform float skull_k = 1.1;                     // the skull's size: scaled about skull_base
uniform vec3 skull_base = vec3(0.0, 1.99, -0.03);
uniform float crack = 0.0;                       // a cracked skull (CRACKS), glowing this much
varying vec3 rp;
varying vec3 sp;                                 // rp back in the skull's tables (for the eyes, teeth, face and sutures)
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	sp = skull_base + (rp - skull_base) / skull_k;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c)); }
float aa(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// the eye's ember (as characters.gd draws the KayKit skeletons' eyes): white-hot in the middle, an iris ring with streaks
// round it, a slit pupil, darker and redder to the rim, the fire moving in it. q: offset from its centre / its radius.
vec3 ember_eye(vec2 q) {
	float g = clamp(length(q), 0.0, 1.0);
	float fl = n3(sp * 45.0 + vec3(0.0, -TIME * 1.3, TIME * 0.4)) * 0.6 + n3(sp * 110.0 + vec3(TIME * 0.8)) * 0.4;
	vec3 mid = eye_col;
	vec3 hot = mix(mid, vec3(1.0, 0.95, 0.75), 0.75);
	vec3 deep = mid * vec3(0.55, 0.2, 0.15);
	float k = smoothstep(1.0, 0.2, g + (fl - 0.5) * 0.35);
	vec3 e = mix(deep, mid, k);
	e = mix(e, hot, smoothstep(0.42, 0.05, g + (fl - 0.5) * 0.15));
	float ring = smoothstep(0.62, 0.7, g) * (1.0 - smoothstep(0.84, 0.95, g));
	e *= 1.0 - 0.45 * ring;
	float streak = 0.75 + 0.25 * sin(atan(q.y, q.x) * 14.0 + fl * 3.0);
	e *= mix(1.0, streak, smoothstep(0.25, 0.6, g));
	float slit = 1.0 - smoothstep(0.07, 0.13, abs(q.x) / max(0.15, 1.0 - q.y * q.y));
	e = mix(e, vec3(0.03, 0.0, 0.0), slit * step(abs(q.y), 0.75));
	e *= 1.0 - 0.6 * smoothstep(0.82, 1.0, g);
	return e;
}

// the nose hole, an upside-down heart (tall_skeleton.gd _nose): < 0 inside
float nose_d(float ax, float y) {
	float u = (y - nose_teeth.x) / 0.036;
	float halfw = 0.0165 * pow(clamp(u, 0.0, 1.0), 0.55) * (1.0 - 0.35 * smoothstep(0.82, 1.05, u));
	halfw *= 1.0 - smoothstep(0.75, 1.0, u) * exp(-pow(abs(ax / 0.005), 2.0));
	float d = ax - halfw;
	d = max(d, -u * 0.036);
	return max(d, (u - 1.0) * 0.036);
}

// one crack of CRACKS (tall_skeleton.gd crack_yaw): how far (metres, roughly) the point at yaw/y round the skull of
// horizontal radius rad is from it
float crack_seg(float yaw, float y, float rad, float y0, float y1, float a0, float a1, float zig, float i) {
	float t = clamp((y - y0) / (y1 - y0), 0.0, 1.0);
	float z = y * 48.0 + i * 0.37;
	float a = mix(a0, a1, t) + zig * 2.0 * (abs(fract(z) - 0.5) * 2.0 - 0.5);
	return max(abs(yaw - a) * rad, max(y0 - y, y - y1));
}
float crack_d(vec3 q) {
	float yaw = atan(q.x, q.z + 0.008);
	float rad = length(vec2(q.x, q.z + 0.008));
	float d = crack_seg(yaw, q.y, rad, 2.21, 2.355, 0.38, 0.62, 0.035, 0.0);
	d = min(d, crack_seg(yaw, q.y, rad, 2.262, 2.292, 0.727, 0.507, 0.02, 1.0));
	return min(d, crack_seg(yaw, q.y, rad, 2.25, 2.33, -1.25, -1.0, 0.03, 2.0));
}

void fragment() {
	float near = 1.0 - smoothstep(0.004, 0.02, length(fwidth(rp)));
	float lit = vcol.r;
	vec3 col = bone_col;
	float m1 = n3(rp * 16.0);
	float m2 = n3(rp * 60.0);
	// carved, polished bone: a soft mottle, an aged warmth in patches and in the hollows, finer grain close up
	col *= 0.9 + 0.14 * m1 + 0.05 * (m2 - 0.5) * near;
	col = mix(col, col * vec3(0.86, 0.78, 0.66), 0.35 * smoothstep(0.5, 0.85, n3(rp * 5.0 + 3.0)) + 0.5 * (1.0 - lit));
	float rough = 0.44 + 0.12 * m1;
	float spec = 0.5;
	float rim = 0.22;
	vec3 emit = vec3(0.0);
	vec3 eye_lin = to_linear(eye_col);
	if (abs(part - 1.0) < 0.5) {
		// cartilage: greyer, a little blue, glossy
		col = mix(col, bone_col * vec3(0.72, 0.76, 0.8), 0.55);
		rough = 0.3;
		spec = 0.6;
	} else if (abs(part - 2.0) < 0.5) {
		// teeth: a touch yellower toward the roots
		col *= mix(vec3(1.0), vec3(0.93, 0.86, 0.7), smoothstep(0.004, 0.016, abs(sp.y - nose_teeth.y)));
		rough = 0.32;
		spec = 0.6;
	} else if (abs(part - 4.0) < 0.5) {
		float ax = abs(sp.x);
		float face = smoothstep(0.035, 0.07, sp.z - 0.0);
		// the sockets: crisp dark openings, the ember's glow lighting their walls, a lit rim of bone round each
		vec2 sd = vec2((ax - sock.x) / sock.z, (sp.y - sock.y) / (sock.z * 1.1));
		float r = length(sd);
		float hole = aa(r - 0.9) * face;
		col = mix(col, col * mix(0.04, 0.3, smoothstep(0.35, 0.9, r)), hole);
		emit += eye_lin * hole * (0.12 + 0.5 * smoothstep(0.9, 0.3, r)) * (0.92 + 0.08 * sin(TIME * 3.0));
		col *= 1.0 + 0.12 * exp(-pow(abs((r - 1.0) / 0.08), 2.0)) * face;
		// the nose, dark inside its crisp edge
		float nd = nose_d(ax, sp.y);
		float nose = aa(nd) * face;
		col = mix(col, col * 0.08, nose);
		// the cranium's sutures: fine wiggly seams across the crown, down its middle and round the back
		vec3 q = sp - vec3(0.0, 2.17, -0.008);
		float wig = 0.004 * sin(q.x * 260.0 + 2.0 * sin(q.x * 90.0)) + 0.002 * sin(q.x * 610.0);
		float coronal = 1.0 - smoothstep(0.0008, 0.0022, abs(q.z - 0.035 + 0.25 * q.x * q.x - wig));
		coronal *= smoothstep(2.235, 2.27, sp.y);
		float wig2 = 0.004 * sin(q.z * 250.0 + 2.0 * sin(q.z * 80.0)) + 0.002 * sin(q.z * 640.0);
		float sagittal = (1.0 - smoothstep(0.0008, 0.0022, abs(q.x - wig2))) * step(q.z, 0.035) * smoothstep(2.28, 2.31, sp.y);
		float lam = 1.0 - smoothstep(0.0008, 0.0022, abs(q.z + 0.1 - 0.5 * (sp.y - 2.27) + 0.6 * q.x * q.x - wig));
		lam *= step(sp.y, 2.33) * smoothstep(2.2, 2.24, sp.y) * step(q.z, -0.03);
		col *= 1.0 - 0.45 * max(max(coronal, sagittal), lam) * near;
		if (crack > 0.0) {
			// a crack: a dark, crisp-edged gap with the fire inside showing through it, the bone scorched round it
			float cd = crack_d(sp);
			float gap = aa(cd - 0.0014);
			float halo = exp(-pow(abs(cd / 0.0045), 2.0));
			col = mix(col * (1.0 - 0.3 * halo), col * 0.12, gap);
			float fl = 0.85 + 0.15 * sin(TIME * 2.6 + sp.y * 90.0);
			emit += eye_lin * (gap * 2.4 + halo * 0.3) * crack * fl;
		}
	}
	col *= mix(0.1, 1.0, lit);
	if (abs(part - 3.0) < 0.5) {
		vec3 e = ember_eye(vec2(abs(sp.x) - eye_c.x, sp.y - eye_c.y) / eye_r);
		col = to_linear(e) * 0.35;
		emit = to_linear(e) * 3.2 * (0.9 + 0.1 * sin(TIME * 3.0 + rp.x * 40.0));
		rough = 0.35;
		spec = 0.6;
		rim = 0.0;
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.4;
	AO = mix(0.35, 1.0, lit);
	AO_LIGHT_AFFECT = 0.3;
}
"""
