# The tall men's shared figure (MF; round 4, Dec 6-7 night: Ted asked for the original skins, Knight, Barbarian and the
# rest, rebuilt on the tall body, "whimsy is just as important as beauty"). One body for every tall man, the male twin of
# tall_figure.gd (F), with the same API, so a skin built on F ports by changing its preload: a heroic but friendly young
# man, stylized, NOT a bodybuilder. Broader shoulders and a fuller chest than F, a straight waist (barely in from the
# ribs), narrower hips, slimmer thighs, bigger hands and feet; arms contoured (deltoid, biceps, triceps, forearm) but
# moderate. Model space as tall_kit.gd: KayKit units (the figure is 2.35 tall, drawn at 1.7 m x Characters.TALL_SIZE),
# feet at 0, +Z his front, +X his left, arms straight out in the rig's rest T-pose (tall_rig.gd: the joints are the
# rig's, the same as F's, so every animation and F's weight rule fit as they are).
#
# WHAT IS THE SAME AS F (read F's header: the reasons are written there and hold here unchanged):
#  - the shoulder's weights (body_weights, SHOULDER_CONE): the arm's share by the angle round the joint, so the
#    trapezius stays put, the cap rounds over as the arm comes down, and layers on one ray from the joint turn together;
#  - THE JOINS: the arm's root (_flare) grows out of the torso on a quintic from a foot loop on it (trapezius, chest,
#    armpit, shoulder blade), tangent to it and bending as it does, out to the arm's tube at ARM_JOIN; the bare torso is
#    drawn ROOT_DIP inside under it; the neck is the torso's too (NECK_SHEATH, a soft fillet the head's neck slips into);
#    the collarbones are shape;
#  - true_normals: the torso, the root and the neck get the surface's own normals (no line where they meet).
# WHAT IS HIS OWN: the tables (TORSO, ARM, LEG, NECK), the front (_pecs: the pectorals, a broad plate each side with a
# crisp lower edge that rises toward the armpit, the upper chest full from the collarbones down; Ted's round-3 note
# "upper chest: full, not flat" holds here too), a flatter seat, broader shoulder blades and lats, stronger hands and
# feet, a thicker neck (his head module must use NECK: tall_head_m.gd's does, and its HEAD_* landmarks are listed
# there for halos and helmets).
#
# ---------------------------------------------------------------- HOW TO ADOPT (any new tall man)
#   const M = preload("res://scripts/tall/tall_figure_m.gd")
#   1. Skin: the same calls as F:
#        b.use(M.rule()); b.paint(skin_col, P_SKIN)
#        M.torso(b)            crotch up into the neck's sheath (y 0.955 .. TOP_Y 1.975); bridge 1.0 = fitted cloth
#                              (no breastbone groove, the pectorals' lower edge softened into a drape)
#        M.arm(b, side, root_part) / M.hand(b, side) / M.leg(b, side) / M.foot(b, side)
#      or M.add_figure(b, {"torso": P_X, "arm": P_SKIN, "hand": P_SKIN, "leg": P_Y, "foot": P_Z}),
#      then commit with M.true_normals(b, b.commit()).
#      His head's neck goes inside the torso's sheath: build it with M.neck(b) (or the same NECK in your own head).
#   2. Clothes and armour over the body, with the surface helpers (never your own copy of the tables):
#        M.torso_point(y, a, bridge) / torso_out(y, a, d, bridge) / torso_th(y, th, d, bridge) / torso_normal
#        M.torso_front(y, x, d) / front_a(y, x) / back_a(y, x) / torso_ring(y, n, d, bridge)
#        M.arm_point(side, x, phi, d), arm_r(x), arm_center(side, x), arm_tube(b, side, x0, x1, d)
#        M.leg_point(side, y, a, d), leg_at(side, y), leg_r(y), leg_tube(b, side, y0, y1, d)
#      Landmarks: NECK_Y, SHOULDER_Y, ARMPIT_Y, CHEST_Y (the pectorals' fullest; F's BUST_Y is an alias), PEC_LO (their
#      lower edge at the middle; alias UNDERBUST_Y), WAIST_Y, HIP_Y, HIP_W, CROTCH_Y, JOINT, ARM_Y, ELBOW_X, WRIST_X.
#   3. Weights: anything lying on the body uses b.use(M.rule()), so it moves exactly as the skin under it. Armour
#      plates: rule() too (they ride the skin: a pauldron over the shoulder MUST, or it parts from the arm), or
#      M.plate_rule(bone) for a stiff plate that takes one bone's share where the skin is mostly that bone and blends
#      at its edges. Long coat skirts: M.skirt_weights / skirt_rule (hips, easing onto the thighs low down).
#   4. Below the waist: the hips are HIP_W (0.215 half width at y 1.12), the seat behind z -0.13 at y 1.09, the thighs
#      leg_r 0.096 at y 1.05 (the outer thigh 0.222 out, a little outside the hips: the thighs come out of the torso
#      there, as on F, so clothe the hips). A tabard or coat skirt must clear the thighs swinging under it.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const FW = preload("res://scripts/tall/tall_figure.gd")

# ---------------------------------------------------------------- landmarks (model space, at rest)
const NECK_Y := 1.9            # where his head's neck meets the chest
const TOP_Y := 1.975           # the torso's top: up the neck in its sheath (NECK_SHEATH), capped inside the neck
const SHOULDER_Y := 1.885      # the top of the shoulder (trapezius meets the deltoid cap)
const ARMPIT_Y := 1.725
const CHEST_Y := 1.665         # the pectorals' fullest
const PEC_LO := 1.595          # the pectorals' lower edge, at the middle (it rises toward the armpit)
const BUST_Y := CHEST_Y        # (F's names, so skins built on F port as they are)
const UNDERBUST_Y := PEC_LO
const WAIST_Y := 1.4           # the waist (barely narrower than the ribs or the hips: a straight line)
# (Dec 14, Ted's wife: "All male's pants should go to their natural waist (just below the narrowest part)".)
# Every men's trousers, skirt or kilt tops out here, its waistband's lower seam at WAISTBAND_Y; a belt sits on the
# band. Skins don't have to read these, but new ones should start from them.
const TROUSER_TOP := 1.395
const WAISTBAND_Y := 1.358
const HIP_Y := 1.12            # the hips' widest
const HIP_W := 0.215
const CROTCH_Y := 0.955        # the torso's bottom
const JOINT := Vector3(0.254409, 1.821344, 0.0)    # his left shoulder joint (upperarm.l); the right is mirrored
const ARM_Y := 1.821344
const ELBOW_X := 0.628734
const WRIST_X := 0.979294
const HAND_X := 1.075267

# His head's neck: [y, radius], depth radius * 1.05, centre z neck_zc(y) (as F's, a man's: thicker, a little less flare)
const NECK := [[1.84, 0.095], [1.9, 0.0895], [1.918, 0.0785], [1.95, 0.0752], [2.04, 0.074]]
# The neck's sheath: the torso never falls inside it, so the chest and the trapezius flow up into the neck (F's,
# scaled to his neck: a millimetre or two outside it over the flare, slipping inside it at about 1.94).
# (It stands a clear 5 mm off the neck up to 1.92 and dives in steeply across 1.93: hugging the neck a millimetre or two
# out over a long stretch, the two surfaces' facets crossed back and forth and drew a zigzag round the base of the neck.)
const NECK_SHEATH := [[1.84, 0.07], [1.86, 0.088], [1.875, 0.0975], [1.89, 0.0975], [1.9, 0.0955], [1.91, 0.0905],
		[1.92, 0.0845], [1.927, 0.0805], [1.935, 0.0752], [1.945, 0.0712], [1.96, 0.0702], [1.975, 0.07]]
const SHEATH_K := 0.013

# ---------------------------------------------------------------- the torso
# [y, half width, half depth, centre z] on a smooth curve (K.curve). The pectorals, the seat and the back's muscles are
# shaped on top (_pecs, _seat, _torso_raw). A V from the lats under the armpits (0.208) down a nearly straight waist
# (0.18) to the hips (0.215: the bones and the tops of the thighs, not a woman's flare); a deep ribcage; above the
# shoulders the trapezius slopes up the sides of the neck to a cap inside it at TOP_Y.
const TORSO := [
	[0.955, 0.04, 0.04, -0.012], [0.975, 0.09, 0.066, -0.013], [1.0, 0.138, 0.088, -0.014], [1.04, 0.182, 0.103, -0.015],
	[1.08, 0.206, 0.111, -0.015], [1.12, 0.215, 0.114, -0.014], [1.17, 0.21, 0.112, -0.011], [1.23, 0.198, 0.109, -0.007],
	[1.3, 0.187, 0.108, -0.003], [1.36, 0.182, 0.108, 0.0], [1.41, 0.18, 0.109, 0.002], [1.47, 0.184, 0.112, 0.004],
	[1.54, 0.193, 0.117, 0.006], [1.6, 0.201, 0.12, 0.006], [1.66, 0.207, 0.121, 0.005], [1.72, 0.208, 0.118, 0.002],
	[1.78, 0.203, 0.112, -0.002], [1.82, 0.198, 0.108, -0.005], [1.85, 0.194, 0.105, -0.006], [1.868, 0.187, 0.102, -0.007],
	[1.877, 0.18, 0.099, -0.008], [1.886, 0.168, 0.095, -0.009], [1.894, 0.153, 0.09, -0.01], [1.901, 0.136, 0.084, -0.011],
	[1.908, 0.117, 0.077, -0.012], [1.916, 0.095, 0.068, -0.013], [1.924, 0.074, 0.058, -0.013], [1.932, 0.054, 0.046, -0.013],
	[1.942, 0.033, 0.031, -0.012], [1.958, 0.015, 0.015, -0.011],
]
# the cross-section's squareness (2 = an ellipse): a man's is boxier through the ribs and the hips
const EXP := [[0.955, 2.0], [1.02, 2.2], [1.12, 2.35], [1.41, 2.35], [1.6, 2.45], [1.72, 2.5], [1.8, 2.45], [1.86, 2.3],
		[1.9, 2.1], [1.958, 2.0]]

# The seat (Dec 11, with F's rebuild: Ted, "males could use a touch-up too"): F.shape_lower with his own buttocks
# (flatter, higher, a shallower cleft) and his thighs; see tall_figure.gd. [x, y, z, across, up, down, depth]
const GLUTE := [0.068, 1.075, -0.042, 0.11, 0.17, 0.1, 0.103]
const CLEFT_K := [0.06, 0.12]

static var _cache := {}
static var _cols := {}


# One column of a table as [x, value] rows (for K.curve), made once per table and column.
static func _col(table: Array, k: int) -> Array:
	var key := Vector2i(table.size() * 1000 + int(table[0][0] * 1000.0) + int(table[1][1] * 100000.0), k)
	var c = _cols.get(key)
	if c == null:
		c = table.map(func(r): return [r[0], r[k]])
		_cols[key] = c
	return c


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The pectorals' forward fullness at (y, x). Each side a broad, nearly flat plate (a man's chest is a shelf, not two
# domes): it leaves the collarbones level (no hollow under them) and comes forward fast, so the upper chest is full;
# it is fullest at CHEST_Y and rounds under to a crisp lower edge that rises toward the armpit (the muscle's diagonal),
# easing off across him toward the armpit, where the arm's root carries the round on into the front of the shoulder.
# bridge 0: skin (a soft groove down the breastbone, the edge crisp); 1: fitted cloth (no groove, the edge softened
# into a drape that falls straighter from the fullest).
const PEC := 0.026             # how far the pectorals stand out of the chest at their fullest
const CHEST_TOP := 1.874       # where they start (on the collarbones' ridge)
static func _pecs(y: float, x: float, bridge: float) -> float:
	if y >= CHEST_TOP or y <= 1.5:
		return 0.0
	var ax := absf(x)
	var u := CHEST_TOP - y
	var ramp := sqrt(u * u + 0.014 * 0.014) - 0.014                 # (leaves level: no crease where it starts)
	var down := 1.0 - exp(-ramp / 0.055)
	var lo := PEC_LO + 0.045 * smoothstep(0.07, 0.19, ax)         # the lower edge, rising toward the armpit
	# (soft enough that the torso's rings, 1.1 cm apart there, draw it as a round, not a stepped crease)
	var soft := lerpf(0.065, 0.09, bridge)
	var under := smoothstep(lo - soft * 0.35, lo + soft, y)
	var across := smoothstep(0.215, 0.12, ax) * lerpf(lerpf(0.8, 1.0, bridge), 1.0, smoothstep(0.004, 0.035, ax))
	# a touch fuller over the middle of each plate, so it isn't a tilted board
	var round := 1.0 + 0.12 * g(ax - 0.085, 0.06) * g(y - CHEST_Y, 0.06)
	return PEC * down * under * across * round


static func _smin(a: float, b: float, k: float) -> float:
	return -_smax(-a, -b, k)


# The front's fullness: the pectorals, a soft belly under them, and the lower belly and pelvis (_pelvis).
static func _front(y: float, x: float, bridge: float) -> float:
	return _pecs(y, x, bridge) + 0.005 * g(y - 1.22, 0.07) * g(x, 0.1) + _pelvis(y, x, bridge)


# The lower belly and the front of the pelvis (Dec 14, Ted: "He needs slightly more lower abdomen, and his pelvis needs
# to stick out more in front. Right now, it just sucks in and it looks bizarre"). The front ran back from his belly
# toward the crotch, 1-3 cm behind his thighs' fronts at the middle, so trousers and skin dished in under the belt.
# Now the front between his hips comes forward over the whole lower belly, most just above the crotch, and rounds
# under into it: in profile one gentle convex line from the navel down. Skin and cloth alike (the bulge, clothed only,
# sits on top). Forward (z) by y, flat across his middle and easing off toward the hip bones (PELVIS_W).
const PELVIS := [[0.95, 0.0], [0.962, 0.007], [0.975, 0.014], [0.99, 0.02], [1.01, 0.024], [1.04, 0.026],
		[1.07, 0.0245], [1.1, 0.021], [1.14, 0.016], [1.19, 0.011], [1.25, 0.006], [1.31, 0.002], [1.36, 0.0]]
const PELVIS_W := [[0.95, 0.05], [0.975, 0.068], [1.0, 0.085], [1.05, 0.105], [1.12, 0.12], [1.2, 0.13], [1.36, 0.14]]
# Under cloth (bridge > 0) its lowest part is narrower (PELVIS_TUCK): the trousers lie back into the groin either side
# of the bulge and meet in a narrow crotch, instead of one broad pad rounding under between the thighs (Dec 15, Ted's
# wife: the old placement read as "a full diaper"). Bare skin is unchanged.
const PELVIS_TUCK := 0.5
static func _pelvis(y: float, x: float, bridge := 0.0) -> float:
	if y >= 1.36:
		return 0.0
	var w := K.curve(PELVIS_W, y) * (1.0 - PELVIS_TUCK * minf(bridge, 1.0) * smoothstep(1.06, 0.975, y))
	var u := absf(x) / w
	return K.curve(PELVIS, y) * exp(-u * u * u * u)


# The collarbones at (y, |x|): a soft ridge from the notch at the base of his neck out and a little up toward each
# shoulder (where the arm's root takes it over), a shallow hollow under it. A hint, not bones.
const CLAVICLE := 0.0022
static func _collarbones(y: float, ax: float) -> float:
	var along := smoothstep(0.014, 0.05, ax) * smoothstep(0.19, 0.135, ax)
	if along <= 0.0:
		return 0.0
	var yc := 1.868 + 0.018 * smoothstep(0.02, 0.18, ax)
	return along * (CLAVICLE * g(y - yc, 0.012) - 0.0009 * g(y - yc + 0.024, 0.015))


# His collarbones on bare skin (Dec 23; F's, tall_figure.gd "collarbones that show", in his own size: longer, thicker, a
# broader notch, the hollows shallower). A skin whose chest is bare asks for them while it builds (use_bones(), and
# use_bones(0.0) after, as F.use_open); `reach`: his skin shows this far out from the middle there (an open shirt, a V),
# and past it cloth lies over the bones without the hollows.
const BONE_H := 0.0056
const BONE_UP := 0.0108
const BONE_DN := 0.0162
const BONE_PIT := 0.0040
const BONE_NOTCH := 0.0040
const BONE_CORD := 0.0010
const BONE_DIR := Vector3(0.0, 0.42, 0.9075)
static var _bones := 0.0
static var _reach := 1.0
static var _smooth := false


static func use_bones(k := 1.0, reach := 1.0) -> void:
	_bones = k
	_reach = reach


# The shade that goes with them, for his skin's shader: bone_ao(rest position), F's drawn to his size.
static func bone_code() -> String:
	return FW.bone_code() + """
float bone_ao_m(vec3 p) { return bone_ao(vec3(p.x * 0.91, p.y - 0.001, p.z)); }
"""


static func bone_line(ax: float) -> float:
	return 1.8625 + 0.0255 * smoothstep(0.028, 0.22, ax)


static func _bone(y: float, ax: float, over: bool) -> float:
	if y < 1.785 or y > 1.945 or ax > 0.235:
		return 0.0
	var d := y - bone_line(ax)
	var along := lerpf(smoothstep(0.004, 0.036, ax), 1.0, 0.85 * smoothstep(0.004, -0.012, d))   # (the breastbone joins them)
	along *= lerpf(1.0, 0.65, smoothstep(0.06, 0.17, ax)) * smoothstep(0.232, 0.155, ax)
	along += 0.08 * g(ax - 0.03, 0.014)
	if over:
		return BONE_H * maxf(along, 0.8 * g(ax, 0.034)) * g(d, 0.022)
	var out := BONE_H * along * g(d, BONE_UP if d > 0.0 else BONE_DN)
	out -= BONE_PIT * smoothstep(0.034, 0.08, ax) * smoothstep(0.19, 0.13, ax) * g(d - 0.0205, 0.0148)
	out -= BONE_NOTCH * g(ax, 0.0205) * smoothstep(1.842, 1.877, y) * smoothstep(1.915, 1.881, y)
	var cx := lerpf(0.024, 0.047, clampf((y - 1.868) / 0.05, 0.0, 1.0))
	out += BONE_CORD * g(ax - cx, 0.0105) * smoothstep(1.866, 1.88, y) * smoothstep(1.93, 1.905, y)
	return out


static func _boned(p: Vector3, over := false) -> Vector3:
	return boned(p, NECK, over)


# (`neck`: the head's own neck there, [y, radius]: the starters' angel body is a man's too, with a slimmer one)
static func boned(p: Vector3, neck: Array, over := false, ends := 1.0) -> Vector3:
	if _smooth or _bones <= 0.0 or p.y < 1.785 or p.y > 1.945 or p.z < -0.04:
		return p
	var ax := absf(p.x)
	var bare := 0.0 if over else smoothstep(_reach + 0.012, _reach - 0.004, ax)
	var r := lerpf(_bone(p.y, ax, true), _bone(p.y, ax, false), bare)
	r *= smoothstep(-0.035, 0.012, p.z) * _bones * ends
	var q := p + BONE_DIR * r
	if r < 0.0 and q.y > 1.84 and q.y < 1.95:
		# (never inside the head's own neck, which runs down inside his chest: it would show in the notch)
		var v := Vector2(q.x, (q.z - neck_zc(q.y)) / 1.05)
		var l := v.length()
		v *= lerpf(l, _smax(l, K.curve(neck, q.y) + 0.0012, 0.002), smoothstep(0.0, -0.0008, r)) / maxf(l, 1e-5)
		q = Vector3(v.x, q.y, v.y * 1.05 + neck_zc(q.y))
	return q


# Both thighs at height y for F.shape_lower ([centre x, centre z, radius out, front, back]), or [] where not wrapped.
static func _thighs(y: float) -> Array:
	if FW.hug_w(y) <= 0.0:
		return []
	var out := []
	var r := leg_r(y)
	for side: float in [-1.0, 1.0]:
		var c := leg_center(side, y)
		out.append([c.x, c.z, r * (1.0 + 0.03 * g(y - 1.0, 0.12)), r * (1.0 + 0.07 * g(y - 0.6, 0.03) + 0.04 * g(y - 0.86, 0.12)), r])
	return out


# The neck's centre z at height y, and its sheath's radius (NECK_SHEATH).
static func neck_zc(y: float) -> float:
	return -0.006 + 0.012 * (y - 1.84) / 0.2


static func neck_base_r(y: float) -> float:
	return K.curve(NECK_SHEATH, y)


# The skin round his neck at height y (the head's neck or the torso's sheath over it, whichever is outside): for
# collars, gorgets and chains.
static func neck_skin_r(y: float) -> float:
	return maxf(K.curve(NECK, y), neck_base_r(y) if y < 1.94 else 0.0)


# The fullness at the front of his trousers (Dec 13, Ted: the men's trousers looked empty at the fly, "there needs to
# be something to fill the void"). Clothed only (bridge > 0: every man's trousers, his torso's fitted cloth, and
# anything laid over it with torso_out; bare skin, bridge 0, has none, so the monsters, the starter bodies and the
# furred men are unchanged): a soft rounded volume low between the thighs, standing a few millimetres proud of the
# thighs' front line, rounding under into the crotch and easing up into a flat fly; the cloth drawn over it makes two
# shallow folds each side that run up and out toward the hips. No outline, nothing more. Forward (z) by (y, x).
# (Dec 15, Ted's wife: "your placement makes it look like it's wearing a full diaper... Adding wrinkles in the pants...
# implies that there is something there"; the profile "somewhere between" her two pictures.) Rebuilt: the volume is
# narrower (BULGE_W, about half the old spread at the bottom) and sits at the front, its fullest just above where the
# thighs part, with a short round under into the crotch; the pelvis under the cloth is narrower low down (PELVIS_TUCK),
# so the trousers lie back into the groin beside it and the crotch meets in a narrow point, not a broad pad. In profile
# a small convex rise over the line from the belly, about 1 cm at real size. The folds are the "whiskers" of real
# trousers: shallow soft ridges with a valley under each, fanning up and out from beside the bulge toward the hips.
const BULGE := [[0.955, 0.0], [0.965, 0.006], [0.975, 0.0135], [0.985, 0.0205], [0.995, 0.0255], [1.005, 0.0275],
		[1.015, 0.027], [1.03, 0.0215], [1.05, 0.0125], [1.07, 0.0055], [1.09, 0.0015], [1.11, 0.0]]
const BULGE_K := 0.8
const BULGE_W := [[0.955, 0.018], [0.975, 0.024], [0.995, 0.03], [1.02, 0.034], [1.06, 0.04], [1.11, 0.046]]
# the folds: [x0, y0, x1, y1, depth] (his left; mirrored): two long thin creases (shallow grooves, no ridge), the
# "whiskers" of real trousers, running from beside the bulge out and a little up toward the hip pocket, far enough apart
# that they never merge into one patch, strongest a little way out from the bulge and fading at both ends
const BULGE_FOLDS := [[0.034, 0.99, 0.12, 1.04, 0.0035], [0.04, 1.022, 0.122, 1.078, 0.0028]]
const FOLD_S := 0.008
# The folds' shading is drawn deeper than their shape (FOLD_SHADE: true_normals works the torso's normals out with the
# folds that much deeper), so they read as crease lines at Wardrobe distance in any skin's cloth shader while the
# surface itself only dips a few millimetres. The clothed lower rings are close enough (torso_ys fine, _ring_a's
# gather) for a crease this thin to come out as a line, not patches.
const FOLD_SHADE := 5.0
static var _fold_shade := 1.0
static func _bulge(y: float, x: float) -> float:
	var ax := absf(x)
	var w := K.curve(BULGE_W, y)
	var u := ax / w
	var z := BULGE_K * K.curve(BULGE, y) * exp(-u * u)
	for f: Array in BULGE_FOLDS:
		var a := Vector2(f[0], f[1])
		var d := Vector2(float(f[2]) - a.x, float(f[3]) - a.y)
		var t := clampf((Vector2(ax, y) - a).dot(d) / d.length_squared(), 0.0, 1.0)
		var off := Vector2(ax, y) - (a + d * t)
		var nrm := Vector2(-d.y, d.x).normalized()       # (up and in: the ridge's upper side)
		var s := off.dot(nrm)
		var along := smoothstep(0.0, 0.15, t) * smoothstep(1.0, 0.6, t)
		z -= float(f[4]) * _fold_shade * along * g(s, FOLD_S)
	return z


# Clothed, in front: where the trouser legs come out of the torso's front either side of the bulge, the torso rises to
# meet each thigh tangentially from just inside it (a fillet), so the cloth runs on into the leg with a soft groin
# crease instead of a hard seam (Dec 15: that seam, round under the bulge and up both groins, was the outline of a
# diaper). It never comes outside the bare thigh (GROIN_IN - GROIN_K / 4 > 0), so no leg, bare or eased, is covered.
const GROIN_IN := 0.0065
const GROIN_K := 0.024
static func _groin(p: Vector3, zc: float, bridge: float) -> Vector3:
	var thighs := _thighs(p.y)
	if thighs.is_empty():
		return p
	var v := Vector2(p.x, p.z - zc)
	var r := v.length()
	if r < 1e-6:
		return p
	var u := v / r
	var wf := smoothstep(0.05, 0.4, u.y) * minf(bridge, 1.0) * smoothstep(0.957, 0.982, p.y) * smoothstep(1.215, 1.17, p.y)
	if wf <= 0.0:
		return p
	var r0 := r
	for t: Array in thighs:
		var th := FW.ray_out(u, Vector2(t[0], float(t[1]) - zc), t[2], t[3])
		r = _smax(r, th - GROIN_IN, GROIN_K)
	r = lerpf(r0, r, wf)
	return Vector3(u.x * r, p.y, zc + u.y * r)


# Clothed: the inseams. Real trousers meet between the legs in an upside-down Y: the cloth runs up the inside of each
# thigh to one crotch point just under the fly, with nothing rounded below it. Here the torso's lowest rings are drawn
# up at his middle (INSEAM_D at the bottom ring, none INSEAM_H above it), nothing at each inner thigh: from the front
# the torso's lower edge rises in straight lines from each inner thigh to a point under the bulge, and the bulge's
# underside is a short slope into that point (the point brought INSEAM_FWD forward, so it is shallow), instead of
# a round underside spanning the gap between the legs (Dec 15, Ted's wife: that read as "a full diaper"). Front and
# back alike: seen through the gap from the front, a level bottom behind would draw the line straight across again.
# The lift falls off evenly (linear) up the rings: a smoothstep piled the lowest rings into one near-level shelf
# under the bulge, which drew a hard dark band across the gap.
const INSEAM_H := 0.07
const INSEAM_D := 0.034
const INSEAM_FWD := 0.03
static func _inseam(p: Vector3, y: float, bridge: float) -> Vector3:
	if y >= CROTCH_Y + INSEAM_H:
		return p
	var inner := leg_center(1.0, y).x - leg_r(y)
	var w := 1.0 - clampf(absf(p.x) / inner, 0.0, 1.0)
	var t := clampf(1.0 - (y - CROTCH_Y) / INSEAM_H, 0.0, 1.0)
	var k := minf(bridge, 1.0) * t * w
	p.y += INSEAM_D * k
	p.z += INSEAM_FWD * k * smoothstep(0.0, 0.03, p.z)
	return p


# The angle round the torso of point j of n (torso_point's a; j 0 his back, n / 2 his front). Clothed lower rings
# (fine) gather their points in toward his front middle, for the bulge and its folds (fading out up to the belt).
const FINE_C := 0.6
const FINE_S := 0.15
static func _ring_a(j: int, n: int, y: float, fine: bool) -> float:
	var t := float(j) / n - 0.5
	if fine:
		var k := FINE_C * smoothstep(1.2, 1.13, y)
		t -= k * t * exp(-(t / FINE_S) * (t / FINE_S))
	if _bones > 0.0 and y > 1.79:     # (his collarbones: the notch between them is narrower than a column at his front)
		var k := 0.58 * smoothstep(1.795, 1.835, y) * smoothstep(1.955, 1.91, y)
		t -= k * t * exp(-(t / 0.12) * (t / 0.12))
	return TAU * t + PI * 0.5


# A smooth max (the fillet's): max(a, b) once they differ by k or more, rounded between.
static func _smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


# The torso's surface at height y, angle a (0 his left, PI / 2 his front). bridge: see _pecs. Round the neck it never
# falls inside the neck's sheath: the chest and the trapezius run up into the neck in a soft fillet.
static func torso_point(y: float, a: float, bridge := 0.0, over := false) -> Vector3:
	var p := _torso_raw(y, a, bridge)
	if y < 1.26:
		p = FW.shape_lower(p, K.curve(_col(TORSO, 3), y), bridge, GLUTE, CLEFT_K, _thighs(y))
		if bridge > 0.0:
			p = _groin(p, K.curve(_col(TORSO, 3), y), bridge)
			p = _inseam(p, y, bridge)
	if y > 1.835:
		var zc := neck_zc(y)
		var v := Vector2(p.x, p.z - zc)
		var l := v.length()
		if l > 1e-6:
			var u := v / l
			var rho := 1.0 / sqrt(u.x * u.x + (u.y / 1.05) * (u.y / 1.05))     # the neck's ellipse that way, per unit radius
			var d := _smax(l / rho, neck_base_r(y), SHEATH_K) * rho
			p = Vector3(u.x * d, y, zc + u.y * d)
	return _boned(p, over) if y > 1.785 else p


static func _torso_raw(y: float, a: float, bridge: float) -> Vector3:
	var hw := K.curve(_col(TORSO, 1), y)
	var hd := K.curve(_col(TORSO, 2), y)
	var zc := K.curve(_col(TORSO, 3), y)
	var e := K.curve(EXP, y)
	var c := cos(a)
	var s := sin(a)
	var x := signf(c) * pow(absf(c), 2.0 / e) * hw
	var z := signf(s) * pow(absf(s), 2.0 / e) * hd
	if s > 0.0:
		z += _front(y, x, bridge) * smoothstep(0.0, 0.6, s)
		if _bones <= 0.0:
			z += _collarbones(y, absf(x)) * smoothstep(0.2, 0.7, s)
		if y < 1.17 and bridge > 0.0:
			z += _bulge(y, x) * minf(bridge, 1.0) * smoothstep(0.0, 0.6, s)
	else:
		z += 0.007 * g(x, 0.026) * smoothstep(1.2, 1.35, y) * smoothstep(1.86, 1.7, y) * (-s)   # the spine's groove
		z -= 0.011 * g(y - 1.7, 0.075) * g(absf(x) - 0.085, 0.045) * (-s)                       # shoulder blades
		z -= 0.006 * g(y - 1.5, 0.12) * g(absf(x) - 0.06, 0.035) * (-s)                         # the long back muscles
	# the lats: a little fuller out at the sides under the armpits (the V from behind and the front)
	x += signf(x) * 0.006 * g(y - 1.66, 0.07) * smoothstep(0.55, 0.95, absf(c))
	return Vector3(x, y, z + zc)


# The torso's outward normal there.
static func torso_normal(y: float, a: float, bridge := 0.0, over := false) -> Vector3:
	var e := 0.002
	var da := torso_point(y, a + e, bridge, over) - torso_point(y, a - e, bridge, over)
	var dy := torso_point(minf(y + e, TOP_Y), a, bridge, over) - torso_point(maxf(y - e, CROTCH_Y), a, bridge, over)
	var n := da.cross(dy).normalized()
	var p := torso_point(y, a, bridge)
	if n.dot(Vector3(p.x, 0.0, p.z - K.curve(_col(TORSO, 3), y))) < 0.0:
		n = -n
	return n


# `d` out from the torso's surface along its normal: where clothes and armour go.
static func torso_out(y: float, a: float, d: float, bridge := 1.0) -> Vector3:
	if d == 0.0:
		return torso_point(y, a, bridge)
	return torso_point(y, a, bridge, true) + torso_normal(y, a, bridge, true) * d


# The same by `th`, measured from his front toward his left (0 front, PI / 2 his left, PI his back).
static func torso_th(y: float, th: float, d := 0.0, bridge := 1.0) -> Vector3:
	return torso_out(y, PI * 0.5 - th, d, bridge)


# The angle (for torso_point) of the point on his front / back at this x.
static func front_a(y: float, x: float) -> float:
	var hw := K.curve(_col(TORSO, 1), y)
	var e := K.curve(EXP, y)
	return acos(clampf(signf(x) * pow(minf(absf(x) / hw, 1.0), e * 0.5), -1.0, 1.0))


static func back_a(y: float, x: float) -> float:
	return -front_a(y, x)


static func torso_front(y: float, x: float, d := 0.0, bridge := 0.0) -> Vector3:
	return torso_out(y, front_a(y, x), d, bridge)


# A ring of n points round the torso at y (starting at his back, going round through his left), `d` out.
static func torso_ring(y: float, n: int, d := 0.0, bridge := 0.0) -> Array:
	var ring := []
	for s in n:
		ring.append(torso_out(y, TAU * s / n - PI * 0.5, d, bridge))
	return ring


# The heights the torso's rings sit at: closer together where it curves most (shoulders, pectorals, the bottom).
static func torso_ys(y0 := CROTCH_Y, y1 := TOP_Y, fine := false, bones := false) -> Array:
	var key := "ys_%.3f_%.3f%s%s" % [y0, y1, "f" if fine else "", "b" if bones else ""]
	if _cache.has(key):
		return _cache[key]
	var out := [y0]
	var y := y0
	while y < y1 - 0.004:
		var step := 0.022
		step = minf(step, lerpf(0.022, 0.0075, g(y - 1.9, 0.06)))      # collarbones, the shoulders' top, the neck
		step = minf(step, lerpf(0.022, 0.011, g(y - 1.6, 0.05)))       # the pectorals' lower edge
		step = minf(step, lerpf(0.022, 0.009, g(y - 0.97, 0.03)))      # the bottom closing
		step = minf(step, lerpf(0.022, 0.0065, g(y - 0.99, 0.028)))    # the buttocks' round under, the gluteal fold
		if bones:
			step = minf(step, lerpf(0.022, 0.0058, smoothstep(1.812, 1.843, y) * smoothstep(1.93, 1.9, y)))   # the collarbones
		if fine:
			step = minf(step, lerpf(0.022, 0.0055, g(y - 1.06, 0.06)))   # clothed: the fly's folds (_bulge)
		y = minf(y + step, y1)
		out.append(y)
	if out[-1] < y1:
		out.append(y1)
	_cache[key] = out
	return out


# The torso as a tube (capped top and bottom), skinned by whatever rule the bag is using. The skin (d = 0) is drawn a
# hair (ROOT_DIP) inside its true surface under each arm's root (see F.torso).
static func torso(b, segs := 48, bridge := 0.0, d := 0.0, y0 := CROTCH_Y, y1 := TOP_Y, caps := true) -> void:
	var rings := []
	var fine := bridge > 0.0 and y0 < 1.12
	var bones := d == 0.0 and _bones > 0.0
	_mark(b, ["t", b.v.size(), torso_ys(y0, y1, fine, bones), segs, bridge, fine])
	for y: float in torso_ys(y0, y1, fine, bones):
		var ring := []
		if d != 0.0:
			for s in segs:
				ring.append(torso_out(y, _ring_a(s, segs, y, fine), d, bridge))
			rings.append(ring)
			continue
		for s in segs:
			var a := _ring_a(s, segs, y, fine)
			var p := torso_point(y, a, bridge)
			var k := _root_dip(y, a)
			if k > 0.0:
				p -= torso_normal(y, a, bridge) * k
			ring.append(p)
		rings.append(ring)
	if bridge > 0.0 and y0 < 1.06:
		_torso_tube(b, rings, caps, torso_ys(y0, y1, fine, bones), segs, bridge, fine)
	else:
		b.tube(rings, caps)


# The bag's tube, but low on a clothed torso each face is turned by the surface's own normal: the inseams draw the
# front middle up into a short tuck under the bulge (_inseam), nearly level and facing down, and the bag's rule (the
# face's offset from the rings' middles) turned those faces inside out (holes seen from the front). The same vertices,
# order and UVs as tube(); only the faces' turn is decided differently.
static func _torso_tube(b, rings: Array, caps: bool, ys: Array, segs: int, bridge: float, fine: bool) -> void:
	var n: int = rings[0].size()
	var cen := []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p / n
		cen.append(c)
	var base: int = b.v.size()
	var last := maxf(rings.size() - 1, 1)
	for i in rings.size():
		for j in n:
			b.add(rings[i][j], Vector2(float(j) / n, float(i) / last), Vector2(float(i) / last, float(j) / n))
	for i in rings.size() - 1:
		var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
		var ym := 0.5 * (float(ys[i]) + float(ys[i + 1]))
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var o: Vector3 = (b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25 - mid
			if ym < 1.06:
				var a0 := _ring_a(j, n, ym, fine)
				var a1 := _ring_a(j + 1, n, ym, fine)
				o = torso_normal(ym, 0.5 * (a0 + a1), bridge)
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)
	if caps:
		for e in [0, rings.size() - 1]:
			var o2: int = 1 if e == 0 else rings.size() - 2
			var out: Vector3 = (cen[e] as Vector3) - (cen[o2] as Vector3)
			var m: int = b.add(cen[e], Vector2(0.5, 0.5), Vector2(float(e) / last, 0.0))
			for j in n:
				b.tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)


# How far the bare torso is drawn inside its surface at (y, a): 0 outside the arms' foot loops, easing in to
# ROOT_DIP a little way inside them (where the arm's root covers it).
const ROOT_DIP := 0.0015
const ROOT_DIP_IN := 0.008
static func _root_dip(y: float, a: float) -> float:
	var aa := wrapf(a, -PI, PI)
	if absf(aa) > PI * 0.5:
		aa = signf(aa) * PI - aa        # (his right: the mirror of his left)
	if absf(aa) >= FOOT_A or y < FOOT_BOT or y > FOOT_TOP:
		return 0.0
	var sn := aa / FOOT_A
	var c := sqrt(maxf(1.0 - sn * sn, 0.0))
	var half := (FOOT_TOP - FOOT_BOT) * 0.5
	var mid := (FOOT_TOP + FOOT_BOT) * 0.5 - FOOT_Y
	var yt := FOOT_Y + c * half + c * c * mid
	var yb := FOOT_Y - c * half + c * c * mid
	var m := minf(minf(y - yb, yt - y), (FOOT_A - absf(aa)) * 0.12)
	if m <= 0.0:
		return 0.0
	return ROOT_DIP * smoothstep(0.0, ROOT_DIP_IN, m)


# ---------------------------------------------------------------- the arms (straight out, the rest T-pose)
# [x out from his middle, centre drop, height radius, depth radius]: F's shape, about a sixth fuller: a broad oval
# "armhole" at the root narrowing over the joint to the upper arm, the narrowest at the elbow, the forearm fuller just
# below it, tapering to a wrist wider than deep. The muscles go on top (_arm_shape).
const ARM := [
	[0.13, -0.026, 0.085, 0.073], [0.18, -0.022, 0.085, 0.076], [0.23, -0.013, 0.079, 0.076], [0.28, -0.005, 0.072, 0.074],
	[0.34, -0.002, 0.066, 0.069], [0.4, 0.0, 0.0595, 0.0615], [0.46, 0.0, 0.0565, 0.0585], [0.52, 0.0, 0.0535, 0.056],
	[0.58, 0.0, 0.0475, 0.0508], [0.635, 0.0, 0.042, 0.047], [0.69, 0.0, 0.0462, 0.053], [0.75, 0.0, 0.0455, 0.0525],
	[0.82, 0.0, 0.042, 0.0505], [0.88, 0.0, 0.0365, 0.0462], [0.94, 0.0, 0.0328, 0.0428], [0.985, 0.0, 0.031, 0.0412],
]
const ARM_X0 := 0.13
# the arm's centre in z (the bones': the elbow a touch back)
const ARM_ZS := [[0.12, 0.0], [0.254, 0.0], [0.629, -0.0215], [0.979, -0.0028], [1.1, -0.0028]]


# The arm's muscles at x, phi (Ted, after round 3: "the arms are the same diameter, from shoulder to hand. Can they be
# contoured more naturally?"): F's set, a man's: a rounder deltoid cap (it is what makes the shoulders broad, the
# skeleton's joints being fixed), a biceps that reads, a fuller triceps behind, the forearm's swell below the elbow
# tapering to a slim wrist. Straight out, palm down: phi 0 the arm's top (its outside), PI/2 its front, PI under it.
const DELTOID := 0.019
const BICEPS := 0.012
const TRICEPS := 0.012
const OLECRANON := 0.005
const FOREARM := 0.0145
const FLEXORS := 0.0075
# Every man's forearm slimmed (Dec 14, Ted, after the Pan-Pipe Prankster's: "Yes, all the men"; his note: "they're about
# the same, or thicker than the biceps, and they stick out a little weird"). Most of the swell (FORE_SLIM of FOREARM and
# FLEXORS) and FORE_IN all round come off between the elbow and the wrist, none at either joint, so the upper arm, the
# elbow and the hand are as they were. Sleeves and armour built off the arm (`_arm_tube_point(..., d)`) follow it.
const FORE_SLIM := 0.85
const FORE_IN := 0.0045
static func _arm_shape(x: float, phi: float) -> float:
	var c := cos(phi)
	var top := maxf(c, 0.0)
	var v_end := 0.395 + 0.065 * top * sqrt(top)              # the deltoid's V: lowest on top
	var delt := DELTOID * smoothstep(-0.55, 0.45, c) * (lerpf(0.5, 1.0, smoothstep(0.27, 0.33, x)) if x <= 0.33 else smoothstep(v_end, 0.33, x))
	var bi := BICEPS * g(_ang(phi, PI * 0.5), 0.75) * g(x - 0.49, 0.07)
	var tri := TRICEPS * g(_ang(phi, -2.05), 0.85) * g(x - 0.44, 0.085)
	var ole := OLECRANON * g(_ang(phi, -PI * 0.5), 0.55) * g(x - 0.628, 0.02)
	var fore := smoothstep(0.62, 0.69, x) * smoothstep(0.95, 0.7, x)
	var brach := FOREARM * g(_ang(phi, 0.45), 0.95) * fore
	var flex := FLEXORS * g(_ang(phi, -2.4), 0.9) * smoothstep(0.63, 0.69, x) * smoothstep(0.88, 0.7, x)
	var slim_in := FORE_IN * smoothstep(0.64, 0.72, x) * smoothstep(0.97, 0.86, x)
	return delt + bi + tri + ole + (brach + flex) * (1.0 - FORE_SLIM) - slim_in


# The angle from b to a, -PI .. PI.
static func _ang(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


# The arm's radius at x: its fullest way round (what a sleeve or a vambrace must clear); in the root, the table's mean.
static func arm_r(x: float) -> float:
	if x < ARM_JOIN:
		return 0.5 * (K.curve(_col(ARM, 2), x) + K.curve(_col(ARM, 3), x))
	var c := arm_center(1.0, x)
	var r := 0.0
	for j in 16:
		r = maxf(r, (_arm_tube_point(1.0, x, TAU * j / 16.0) - c).length())
	return r


# The arm's centre at x (side +1 his left).
static func arm_center(side: float, x: float) -> Vector3:
	return Vector3(x * side, ARM_Y + K.curve(_col(ARM, 1), x), K.curve(ARM_ZS, x))


# A point on (or `d` off) his arm at x, `phi` round it from the top toward his front. In to ARM_X0 from ARM_JOIN the
# arm is its root (_flare), grown out of the torso's surface.
static func arm_point(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	if x < ARM_JOIN:
		var s := clampf((x - ARM_X0) / (ARM_JOIN - ARM_X0), 0.0, 1.0)
		var p := _boned(_flare(s, phi), d != 0.0)
		if d != 0.0:
			p += _flare_normal(s, phi, true) * d
		p.x *= side
		return p
	return _arm_tube_point(side, x, phi, d)


# The arm's tube (what the root grows into at ARM_JOIN): the table's oval with the muscles on it.
static func _arm_tube_point(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	var c := arm_center(side, x)
	var m := _arm_shape(x, phi) + d
	return c + Vector3(0, cos(phi) * (K.curve(_col(ARM, 2), x) + m), sin(phi) * (K.curve(_col(ARM, 3), x) + m))


# ---------------------------------------------------------------- the arm's root (his left; the right mirrors it)
# F's, on his torso (see F's notes on _foot and _flare: the quintic leaves the torso along its surface with its own
# bend and arrives along the arm, so the shoulder's cap, the deltoid's front and back and the armpit are one surface).
const ARM_JOIN := 0.3
const FOOT_Y := 1.795
const FOOT_TOP := 1.905        # (on his trapezius: a touch higher than hers, the slope is steeper)
const FOOT_BOT := 1.72
const FOOT_A := 1.1
const FOOT_LEAVE := 0.8
const FOOT_ARRIVE := 0.8
static var _feet := {}


static func _foot(phi: float) -> Array:
	var key := snappedf(fposmod(phi, TAU), 0.00001) + (10.0 if _bones > 0.0 else 0.0)   # (the old hint's gone with them on)
	var f = _feet.get(key)
	if f != null:
		return f
	var was := _smooth
	_smooth = true
	var c := cos(phi)
	var y := FOOT_Y + c * (FOOT_TOP - FOOT_BOT) * 0.5 + c * c * ((FOOT_TOP + FOOT_BOT) * 0.5 - FOOT_Y)
	var a := FOOT_A * sin(phi)
	var p := torso_point(y, a, 0.0)
	var n := torso_normal(y, a, 0.0)
	var d := _arm_tube_point(1.0, ARM_JOIN, phi) - p
	var t := (d - n * n.dot(d)).normalized()
	var e := 0.001
	var py := (torso_point(y + e, a, 0.0) - torso_point(y - e, a, 0.0)) / (2.0 * e)
	var pa := (torso_point(y, a + e, 0.0) - torso_point(y, a - e, 0.0)) / (2.0 * e)
	var m00 := py.dot(py)
	var m01 := py.dot(pa)
	var m11 := pa.dot(pa)
	var det := m00 * m11 - m01 * m01
	var r0 := py.dot(t)
	var r1 := pa.dot(t)
	var step := Vector2((m11 * r0 - m01 * r1) / det, (m00 * r1 - m01 * r0) / det)
	var e2 := 0.003
	var wp := torso_point(y + step.x * e2, a + step.y * e2, 0.0)
	var wm := torso_point(y - step.x * e2, a - step.y * e2, 0.0)
	var bend := (wp - 2.0 * p + wm) / (e2 * e2)
	_smooth = was
	f = [p, n, t, d.length(), Vector2(y, a), step, bend]
	_feet[key] = f
	return f


# The root's surface at s (0 the foot, 1 the arm's tube at ARM_JOIN), phi round (his left).
static func _flare(s: float, phi: float) -> Vector3:
	var f := _foot(phi)
	var p1 := _arm_tube_point(1.0, ARM_JOIN, phi)
	if s >= 1.0:
		return p1
	var chord: float = f[3]
	var l0 := chord * FOOT_LEAVE
	var t0: Vector3 = (f[2] as Vector3) * l0
	var t1 := (_arm_tube_point(1.0, ARM_JOIN + 0.004, phi) - _arm_tube_point(1.0, ARM_JOIN - 0.004, phi)).normalized() * chord * FOOT_ARRIVE
	var a0: Vector3 = f[6] * (l0 * l0)
	var s2 := s * s
	var s3 := s2 * s
	var s4 := s3 * s
	var s5 := s4 * s
	var h0 := 1.0 - 10.0 * s3 + 15.0 * s4 - 6.0 * s5
	var h1 := s - 6.0 * s3 + 8.0 * s4 - 3.0 * s5
	var h2 := 0.5 * s2 - 1.5 * s3 + 1.5 * s4 - 0.5 * s5
	var h4 := -4.0 * s3 + 7.0 * s4 - 3.0 * s5
	var h5 := 10.0 * s3 - 15.0 * s4 + 6.0 * s5
	return h0 * (f[0] as Vector3) + h1 * t0 + h2 * a0 + h4 * t1 + h5 * p1


# The root's outward normal (his left).
static func _flare_normal(s: float, phi: float, over := false) -> Vector3:
	var e := 0.002
	var s0 := clampf(s - e, 0.0, 1.0)
	var s1 := clampf(s + e, 0.0, 1.0)
	var ds := _boned(_flare(s1, phi), over) - _boned(_flare(s0, phi), over)
	var dp := _boned(_flare(s, phi + e), over) - _boned(_flare(s, phi - e), over)
	var n := dp.cross(ds).normalized()
	var ref: Vector3 = ((_foot(phi)[1] as Vector3) * (1.0 - s) + Vector3(0.0, cos(phi), sin(phi)) * s)
	return n if n.dot(ref) >= 0.0 else -n


# The x positions of the arm's rings: close together round the root's foot, the shoulder, the elbow and the wrist.
static func arm_xs(x0 := ARM_X0, x1 := 0.985) -> Array:
	var out := [x0]
	var x := x0
	while x < x1 - 0.004:
		var step := 0.03
		step = minf(step, lerpf(0.03, 0.0045, g(x - ARM_X0, 0.025)))
		step = minf(step, lerpf(0.03, 0.012, g(x - 0.24, 0.09)))
		step = minf(step, lerpf(0.03, 0.016, g(x - ELBOW_X, 0.05)))
		step = minf(step, lerpf(0.03, 0.02, g(x - WRIST_X, 0.04)))
		x = minf(x + step, x1)
		out.append(x)
	if out[-1] < x1:
		out.append(x1)
	return out


# A tube round the arm from x0 to x1, `d` out (the skin with d = 0; sleeves, vambraces further out).
static func arm_tube(b, side: float, x0 := ARM_X0, x1 := 0.985, d := 0.0, sides := 20, caps := false) -> void:
	var rings := []
	_mark(b, ["r", b.v.size(), arm_xs(x0, x1), sides, side])
	for x: float in arm_xs(x0, x1):
		var ring := []
		for j in sides:
			ring.append(arm_point(side, x, TAU * j / sides, d))
		rings.append(ring)
	b.tube(rings, caps)


# The bare arm (22 round). root_part >= 0: its root painted as that part (the torso's: a shirt carries on over the
# shoulder), the arm's own paint from ARM_JOIN.
static func arm(b, side: float, root_part := -1.0, sides := 22) -> void:
	if root_part < 0.0:
		arm_tube(b, side, ARM_X0, 0.985, 0.0, sides, false)
		return
	var col: Color = b.cur_col
	var part: float = b.cur_part
	b.paint(col, root_part)
	arm_tube(b, side, ARM_X0, ARM_JOIN, 0.0, sides, false)
	b.paint(col, part)
	arm_tube(b, side, ARM_JOIN, 0.985, 0.0, sides, false)


# ---------------------------------------------------------------- true normals (see F)
static func _mark(b, entry: Array) -> void:
	var marks: Array = b.get_meta("f_true", [])
	marks.append(entry)
	b.set_meta("f_true", marks)


static func _neck_normal(y: float, a: float) -> Vector3:
	var da := neck_point(y, a + 0.002) - neck_point(y, a - 0.002)
	var dy := neck_point(y + 0.002, a) - neck_point(y - 0.002, a)
	var n := da.cross(dy).normalized()
	var p := neck_point(y, a)
	if n.dot(Vector3(p.x, 0.0, p.z - neck_zc(y))) < 0.0:
		n = -n
	return n


# Clothed, between the legs (shading only): the slope under the bulge never faces further down than UNDER_MAX_DOWN
# (straight down it went near black, a hard band across the gap), and the torso's lowest ring along each inseam is
# turned down into the gap by CREASE_TURN, so the fork reads as a soft crease line up each inner thigh to the point.
const UNDER_MAX_DOWN := 0.3
const CREASE_TURN := 0.55
static func _crotch_shade(n: Vector3, y: float, a: float, bridge: float, edge: bool) -> Vector3:
	var p := torso_point(y, a, bridge)
	var inner := leg_center(1.0, y).x - leg_r(y)
	var w := smoothstep(inner + 0.01, inner * 0.6, absf(p.x)) * smoothstep(-0.01, 0.02, p.z)
	if w <= 0.0:
		return n
	if edge:
		var down := Vector3(signf(p.x) * 0.5, -1.0, 0.25).normalized()
		return n.lerp(down, CREASE_TURN * w).normalized()
	if n.y < -UNDER_MAX_DOWN:
		var h := Vector2(n.x, n.z).normalized() if Vector2(n.x, n.z).length() > 1e-4 else Vector2(0.0, 1.0)
		var r := sqrt(1.0 - UNDER_MAX_DOWN * UNDER_MAX_DOWN)
		var up := Vector3(h.x * r, -UNDER_MAX_DOWN, h.y * r)
		n = n.lerp(up, w).normalized()
	return n


# On a bare chest: the collarbones' own light on the plain surface's, that one averaged up and down over the throat as the
# women's is (F's _soft_collar_normal: the ledge under the collarbones and the one where the neck begins drew a box there).
static func bare_normal(y: float, a: float, bridge: float, n: Vector3) -> Vector3:
	_smooth = true
	var n0 := torso_normal(y, a, bridge)
	var w := smoothstep(1.815, 1.845, y) * smoothstep(1.932, 1.914, y) * smoothstep(0.14, 0.1, absf(torso_point(y, a, bridge).x)) * smoothstep(0.0, 0.3, sin(a))
	if w > 0.02:
		var avg := Vector3.ZERO
		for k in range(-3, 4):
			avg += torso_normal(y + k * 0.008, a, bridge) * g(k, 2.2)
		n = (n0.lerp(avg.normalized(), w).normalized() + n - n0).normalized()
	_smooth = false
	return n


static func true_normals(b, m: ArrayMesh) -> ArrayMesh:
	if not b.has_meta("f_true"):
		return m
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for e: Array in b.get_meta("f_true"):
		var base: int = e[1]
		var list: Array = e[2]
		var n_round: int = e[3]
		if e[0] == "t":
			var bridge: float = e[4]
			var fine: bool = e.size() > 5 and e[5]
			_fold_shade = FOLD_SHADE if bridge > 0.0 else 1.0
			for i in list.size():
				for j in n_round:
					var a := _ring_a(j, n_round, list[i], fine)
					var n := torso_normal(list[i], a, bridge)
					if _bones > 0.0 and list[i] > 1.79 and list[i] < 1.95 and sin(a) > 0.0:
						n = bare_normal(list[i], a, bridge, n)
					# just under where the sheath dives into the head's neck the torso takes the neck's own normal
					var to_neck := smoothstep(1.905, 1.94, float(list[i]))
					if to_neck > 0.0:
						var p := torso_point(list[i], a, bridge)
						var an := atan2((p.z - neck_zc(list[i])) / 1.05, p.x)
						n = n.lerp(_neck_normal(list[i], an), to_neck).normalized()
					if bridge > 0.0 and list[i] < CROTCH_Y + INSEAM_H:
						n = _crotch_shade(n, list[i], a, bridge, i == 0)
					nrm[base + i * n_round + j] = n
			_fold_shade = 1.0
		elif e[0] == "n":
			for i in list.size():
				for j in n_round:
					nrm[base + i * n_round + j] = _neck_normal(list[i], TAU * j / n_round)
		else:
			var side: float = e[4]
			for i in list.size():
				var x: float = list[i]
				if x >= ARM_JOIN - 1e-5:
					break
				var s := clampf((x - ARM_X0) / (ARM_JOIN - ARM_X0), 0.0, 1.0)
				for j in n_round:
					var n := _flare_normal(s, TAU * j / n_round)
					n.x *= side
					nrm[base + i * n_round + j] = n
	arr[Mesh.ARRAY_NORMAL] = nrm
	var fmt := 0
	var shifts := [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,
			Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]
	for c in 4:
		if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
			fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << int(shifts[c])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------------------------------------------------------- the hand
# A man's hand, palm down (the rest pose), fingers a little curled, the thumb forward: a broader, squarer palm than
# F's with the knuckles' ridge across its back, the fingers thicker, each with its knuckles.
static func hand(b, side: float, d := 0.0) -> void:
	var z0 := K.curve(ARM_ZS, 1.0) + 0.004
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.086, t)
		var hw := lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, t)) - 0.003 * smoothstep(0.85, 1.0, t) + d
		var hh := lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, t)) + d
		var knuck := 0.0025 * g(t - 0.86, 0.1)
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, ARM_Y + up * (hh + (knuck if up > 0.0 else 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, false)
	for f in 4:
		var z := z0 + lerpf(0.029, -0.028, f / 3.0)
		var len: float = [0.088, 0.098, 0.093, 0.074][f]
		var x0 := 1.076
		var path := K.spline([Vector3(x0 * side, ARM_Y - 0.001, z), Vector3((x0 + len * 0.42) * side, ARM_Y - 0.004, z),
				Vector3((x0 + len * 0.75) * side, ARM_Y - 0.012, z), Vector3((x0 + len) * side, ARM_Y - 0.025, z)], 8)
		var r := (0.0098 if f < 3 else 0.0087) + d
		b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
			var knuckle := 1.0 + 0.07 * g(t - 0.42, 0.07) + 0.05 * g(t - 0.75, 0.06)
			return r * (1.0 - 0.25 * t) * knuckle * sqrt(maxf(1.0 - pow(smoothstep(0.82, 1.0, t), 2.0) * 0.85, 0.0)))
	var thumb := K.spline([Vector3(0.985 * side, ARM_Y - 0.006, z0 + 0.032), Vector3(1.03 * side, ARM_Y - 0.013, z0 + 0.057),
			Vector3(1.066 * side, ARM_Y - 0.022, z0 + 0.066)], 7)
	b.round_tube(thumb, Vector3.UP, 8, func(t: float) -> float: return (0.0122 + d) * (1.0 - 0.25 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.8, 1.0, t), 2.0) * 0.85, 0.0)))


# ---------------------------------------------------------------- the legs
# [y, radius] (from the floor up): into the foot, a firm ankle, a calf that reads, a knee, straight strong thighs (no
# outer flare), inside the hips.
const LEG := [[0.09, 0.037], [0.16, 0.0355], [0.21, 0.038], [0.28, 0.047], [0.38, 0.058], [0.47, 0.0625], [0.56, 0.0575],
		[0.62, 0.0585], [0.67, 0.0625], [0.75, 0.073], [0.85, 0.083], [0.95, 0.091], [1.05, 0.096], [1.13, 0.093], [1.2, 0.083]]
const LEG_TOP := 1.2
const LEG_BOT := 0.09
const HIP_X := 0.145303
const KNEE := Vector3(0.145303, 0.613806, 0.019722)
const ANKLE := Vector3(0.145303, 0.150525, -0.063673)


static func leg_r(y: float) -> float:
	return K.curve(LEG, y)


# The leg's centre at height y: the bones' line, the thigh's top drawn in toward his middle.
static func leg_center(side: float, y: float) -> Vector3:
	var z: float
	if y > KNEE.y:
		z = lerpf(KNEE.z, 0.0, clampf((y - KNEE.y) / (1.181 - KNEE.y), 0.0, 1.0))
	else:
		z = lerpf(ANKLE.z, KNEE.z, clampf((y - ANKLE.y) / (KNEE.y - ANKLE.y), 0.0, 1.0))
	var x := HIP_X - 0.018 * smoothstep(0.72, 1.08, y)
	return Vector3(x * side, y, z)


# A point on (or `d` off) the leg at height y, `a` round it from his front toward his outside.
static func leg_point(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var r := leg_r(y)
	var c := leg_center(side, y)
	var sx := sin(a)
	var cz := cos(a)
	var calf := g(y - 0.47, 0.1)
	var kf := 1.0 - 0.12 * calf + 0.07 * g(y - 0.6, 0.03) + 0.04 * g(y - 0.86, 0.12)   # the kneecap, the thigh's front
	var kb := 1.0 + 0.26 * calf - 0.07 * g(y - 0.64, 0.04)           # the calf behind, the back of the knee
	var ko := 1.0 + 0.03 * g(y - 1.0, 0.12) + 0.05 * g(y - 0.5, 0.07)  # the outer thigh, the calf's outer head
	var ki := 1.0 - 0.05 * smoothstep(0.85, 0.5, y) + 0.04 * g(y - 0.44, 0.06)   # the shin's inside, the calf's inner head
	var rx := r * (ko if sx > 0.0 else ki) + d
	var rz := r * (kf if cz > 0.0 else kb) + d
	var p := c + Vector3(sx * rx * side, 0.0, cz * rz)
	# its top drawn a little inside where the torso wraps it (F.shape_lower), on its outer side and behind
	if FW.hug_w(y) > 0.0:
		var u := Vector2(p.x, p.z - K.curve(_col(TORSO, 3), y)).normalized()
		var pw := FW.HUG_PULL * FW.hug_w(y, u.y) * FW.hug_dir(u.y) * maxf(smoothstep(0.0, 0.5, sx), smoothstep(0.0, 0.5, -cz))
		p -= Vector3(sx * side, 0.0, cz) * pw
	return p


# [centre, radius] at height y.
static func leg_at(side: float, y: float) -> Array:
	return [leg_center(side, y), leg_r(y)]


static func leg_ys(y0 := LEG_TOP, y1 := LEG_BOT) -> Array:
	var out := [y0]
	var y := y0
	while y > y1 + 0.004:
		var step := 0.05
		step = minf(step, lerpf(0.05, 0.022, g(y - KNEE.y, 0.06)))
		step = minf(step, lerpf(0.05, 0.02, g(y - 0.16, 0.05)))
		step = minf(step, lerpf(0.05, 0.03, g(y - 1.1, 0.08)))
		step = minf(step, lerpf(0.05, 0.016, g(y - 0.975, 0.025)))   # where the torso stops wrapping it
		y = maxf(y - step, y1)
		out.append(y)
	return out


static func leg_tube(b, side: float, y0 := LEG_TOP, y1 := LEG_BOT, d := 0.0, sides := 20, caps := true) -> void:
	var rings := []
	for y: float in leg_ys(y0, y1):
		var ring := []
		for j in sides:
			ring.append(leg_point(side, y, TAU * j / sides, d))
		rings.append(ring)
	b.tube(rings, caps, [], true)    # (seam: see Bag.tube; Dec 17)


static func leg(b, side: float) -> void:
	leg_tube(b, side, LEG_TOP, LEG_BOT, 0.0, 20, true)


# A foot (or a soft shoe over it), heel to toe, flat on the floor: longer and broader than F's. `d` makes it fuller.
static func foot(b, side: float, d := 0.0) -> void:
	var x := HIP_X * side
	var path := K.spline([Vector3(x, 0.054, -0.108), Vector3(x, 0.062, -0.042), Vector3(x, 0.05, 0.06), Vector3(x, 0.036, 0.145),
			Vector3(x, 0.028, 0.2)], 14)
	var n := path.size()
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.037 + 0.008 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.018 * smoothstep(0.8, 1.0, t) + d
		var h := lerpf(0.054, 0.024, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t))) + d
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.003))
		var round_end := (1.0 - 0.3 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
		return Vector2(cos(a) * w * round_end, yy), true)


# ---------------------------------------------------------------- the neck (for heads: tall_head_m.gd builds the same)
# (Dec 7, note S6: "give the male models ... an Adam's apple".) The Adam's apple (_adam) is a soft knob on the front of
# his throat between where the torso's sheath dives into the neck (about 1.935) and the jaw's underside (about 1.968):
# a man's, plain but not big, its top a little fuller than its foot (the notch above, the windpipe running on below).
# The rings crowd round it (ADAM_RINGS), so its outline is smooth from the side.
const ADAM_Y := 1.954          # its middle
# (Dec 13, the owner-only set's owner's note on the men's faces: "Get rid of any adam's apples you added." Gone: the
# throat is plain, no knob and no windpipe ridge. Was ADAM_D 0.0076, pipe 0.0016.)
const ADAM_D := 0.0            # how far it stands out
const ADAM_PIPE := 0.0
const ADAM_RINGS := [1.932, 1.976, 0.0036]    # from, to, ring spacing there


static func neck(b, top := 2.04, rings_n := 17, segs := 22) -> void:
	var rings := []
	var ys := []
	for i in rings_n:
		var t := float(i) / (rings_n - 1)
		var y := lerpf(1.84, top, t)
		if y > ADAM_RINGS[0] - 0.001 and y < ADAM_RINGS[1] + 0.001 and top > ADAM_RINGS[1]:
			continue
		ys.append(y)
	if top > ADAM_RINGS[1]:
		var y2: float = ADAM_RINGS[0]
		while y2 <= ADAM_RINGS[1] + 1e-6:
			ys.append(y2)
			y2 += ADAM_RINGS[2]
		ys.sort()
	_mark(b, ["n", b.v.size(), ys, segs, 0.0])
	for y: float in ys:
		var ring := []
		for j in segs:
			ring.append(neck_point(y, TAU * j / segs))
		rings.append(ring)
	b.tube(rings, false)


# A point on his head's neck (NECK) at height y, angle a (0 his left, PI / 2 his front), the Adam's apple included.
static func neck_point(y: float, a: float) -> Vector3:
	var r := K.curve(NECK, y) + _adam(y, a)
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + neck_zc(y))


# The Adam's apple's height out of the neck at (y, a): a rounded knob, a touch narrower at its top (the thyroid
# notch) than its middle, fading down the front of the throat into a faint ridge (the windpipe).
static func _adam(y: float, a: float) -> float:
	var da := wrapf(a - PI * 0.5, -PI, PI)
	var dy := y - ADAM_Y
	var vy := dy / (0.0095 if dy > 0.0 else 0.013)
	var wide := 0.15 * (1.0 - 0.25 * smoothstep(0.0, 0.012, dy))
	var knob := ADAM_D * exp(-vy * vy) * exp(-pow(da / wide, 2.0))
	var pipe := ADAM_PIPE * smoothstep(ADAM_Y, ADAM_Y - 0.012, y) * smoothstep(1.9, 1.925, y) * exp(-pow(da / 0.22, 2.0))
	return knob + pipe


# ---------------------------------------------------------------- everything at once
static func add_figure(b, parts: Dictionary, col := Color.WHITE, bridge := 0.0) -> void:
	b.use(rule())
	if parts.has("torso"):
		b.group()
		b.paint(col, parts["torso"])
		torso(b, 48, bridge)
	for side: float in [-1.0, 1.0]:
		if parts.has("arm"):
			b.group()
			b.paint(col, parts["arm"])
			arm(b, side)
		if parts.has("hand"):
			b.group()
			b.paint(col, parts["hand"])
			hand(b, side)
		if parts.has("leg"):
			b.group()
			b.paint(col, parts["leg"])
			leg(b, side)
		if parts.has("foot"):
			b.group()
			b.paint(col, parts["foot"])
			foot(b, side)


# ---------------------------------------------------------------- skin weights (F's rule: see F's notes)
const SHOULDER_CONE := Vector2(-0.31, 0.87)
static var ramp := SHOULDER_CONE


# The figure's one skinning rule, by where a point is at rest (so clothes and armour a little off the skin move with
# it): the trunk by height (hips below 1.2 .. 1.33, spine to 1.5 .. 1.64, chest above), the neck as its own chest/head
# blend; the shoulder by the angle round the joint (SHOULDER_CONE); down the arm upper arm, forearm, wrist and hand,
# each a short blend across its joint; the hips handing over to the thighs below 1.19 (less behind), the knee, ankle
# and toes; left and right parting smoothly across the middle.
static func body_weights(p: Vector3) -> Dictionary:
	var w := {}
	var ax := absf(p.x)
	var sd := "l" if p.x >= 0.0 else "r"
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	var arm := 0.0
	if p.y > 1.55:
		var v := Vector3(ax - JOINT.x, p.y - JOINT.y, p.z - JOINT.z)
		var l := v.length()
		if l > 1e-5:
			arm = smoothstep(ramp.x, ramp.y, v.x / l) * smoothstep(1.55, 1.65, p.y)
	var legw := 0.0
	if p.y < 1.19:
		legw = smoothstep(1.19, 0.99, p.y)
		legw *= 1.0 - 0.45 * smoothstep(-0.04, -0.11, p.z) * smoothstep(0.96, 1.08, p.y)
	var trunk := 1.0 - arm - legw
	if hips > 0.0:
		w["hips"] = hips * trunk
	if spine > 0.0:
		w["spine"] = spine * trunk
	if chest > 0.0:
		var c := chest * trunk
		if p.y > 1.84:
			var rr := Vector2(p.x, (p.z + 0.0024) / 1.05).length()
			var near := 1.0 - smoothstep(0.095, 0.145, rr)
			if near > 0.0:
				var nw := K.auto_weights(p, ["chest", "head"])
				var hd: float = float(nw.get("head", 0.0)) * near
				if hd > 0.0:
					w["head"] = c * hd
					c *= 1.0 - hd
		w["chest"] = c
	if arm > 0.0:
		var lo := smoothstep(ELBOW_X - 0.035, ELBOW_X + 0.035, ax)
		var wr := smoothstep(WRIST_X - 0.03, WRIST_X + 0.02, ax)
		var ha := smoothstep(HAND_X - 0.01, HAND_X + 0.02, ax)
		var shares := {"upperarm": 1.0 - lo, "lowerarm": lo * (1.0 - wr), "wrist": wr * (1.0 - ha), "hand": ha}
		for k in shares:
			if shares[k] > 0.0:
				w[k + "." + sd] = arm * shares[k]
	if legw > 0.0:
		var left := smoothstep(-0.035, 0.035, p.x)
		var kn := smoothstep(KNEE.y + 0.045, KNEE.y - 0.035, p.y)
		var an := smoothstep(ANKLE.y + 0.03, ANKLE.y - 0.03, p.y)
		var to := smoothstep(0.03, 0.1, p.z) * smoothstep(0.09, 0.05, p.y)
		var shares := {"upperleg": 1.0 - kn, "lowerleg": kn * (1.0 - an), "foot": an * (1.0 - to), "toes": an * to}
		for k in shares:
			if shares[k] > 0.0:
				if left > 0.0:
					w[k + ".l"] = legw * shares[k] * left
				if left < 1.0:
					w[k + ".r"] = legw * shares[k] * (1.0 - left)
	return _top4(w)


# The four strongest, summing to 1.
static func _top4(w: Dictionary) -> Dictionary:
	if w.size() <= 4:
		var s := 0.0
		for k in w:
			s += w[k]
		var o := {}
		for k in w:
			if w[k] > 0.0005:
				o[k] = w[k] / s
		return o
	var all := []
	for k in w:
		all.append([k, w[k]])
	all.sort_custom(func(x, y): return x[1] > y[1])
	var sum := 0.0
	for i in 4:
		sum += all[i][1]
	var out := {}
	for i in 4:
		out[all[i][0]] = all[i][1] / sum
	return out


static func rule() -> Callable:
	return body_weights


static func skirt_rule() -> Callable:
	return skirt_weights


# A long coat skirt or robe: the trunk's rule at the top, easing onto the nearer thigh lower down (F's).
static func skirt_weights(p: Vector3) -> Dictionary:
	var t := maxf(smoothstep(1.2, 0.35, p.y) * 0.6, 0.33 * smoothstep(1.2, 1.08, p.y))
	var s := smoothstep(-0.12, 0.12, p.x)
	var out := {}
	if t > 0.0:
		out["upperleg.l"] = t * s
		out["upperleg.r"] = t * (1.0 - s)
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	for k in [["hips", hips], ["spine", spine], ["chest", chest]]:
		if k[1] > 0.0:
			out[k[0]] = float(k[1]) * (1.0 - t)
	return _top4(out)


# A stiff armour plate: the skin's own weights at that point, with `bone`'s share pulled up toward whole by `stiff`
# (0 = exactly the skin's, 1 = all `bone` wherever the skin has any of it). Plates over a joint (a pauldron, a
# couter, a poleyn) should stay on rule(): they must bend as the skin under them does or the skin comes through.
static func plate_weights(p: Vector3, bone: String, stiff := 0.6) -> Dictionary:
	var w := body_weights(p)
	var has := float(w.get(bone, 0.0))
	if has <= 0.0:
		return w
	var target := lerpf(has, 1.0, stiff * smoothstep(0.25, 0.75, has))
	var rest := 1.0 - has
	var out := {}
	for k in w:
		if k == bone:
			out[k] = target
		elif rest > 1e-6:
			out[k] = float(w[k]) * (1.0 - target) / rest
	return _top4(out)


static func plate_rule(bone: String, stiff := 0.6) -> Callable:
	return func(p: Vector3) -> Dictionary: return plate_weights(p, bone, stiff)
