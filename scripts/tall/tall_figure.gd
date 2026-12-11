# The tall women's shared figure (Ted, Dec 6: "the taller models are too skinny, and the body-frames curve and bulge
# inappropriately, especially around the shoulders ... these gals need bigger bosoms and some hips, as well as adjusting
# the waist"). One body for every tall woman: a stylized hourglass, fully clothed in game (outfits paint or cover it).
# Shoulders about as wide as the hips, a natural waist clearly narrower than both, a fuller bust, real hips and
# thighs; arms, hands and legs slim but not skinny. Model space as tall_kit.gd: KayKit units (the figure is 2.35 tall,
# scaled to 1.7 m in game), feet at 0, +Z her front, +X her left, arms straight out in the rig's rest T-pose.
#
# WHY THE OLD SHOULDERS BULGED: the torso's top corners (x 0.15 .. 0.2, inside the shoulder joint at x 0.254) took
# nearest-bone weights, which gave them ~100% upper arm. Lowering the arm turns it about the joint, and a point INSIDE
# the joint swings UP as the arm swings down: the corners rose 4 cm into white wedges above the shoulders, and the arm
# tube's root (inside the torso) did the same. Here every vertex near the shoulder takes `body_weights`: the arm's share
# goes by the angle round the joint (SHOULDER_CONE), so the trapezius stays put, the cap over the joint rounds over as
# the arm comes down, and layers on one ray from the joint (skin, the arm's root, clothes) turn together. Clothes over
# the shoulder MUST use the same rule, or they part from the skin.
#
# THE JOINS (Ted, Dec 6: "tinker-toys where the shoulders and arms and neck and chest all meet up"): the arm is not a
# tube pushed into the torso any more. From ARM_X0 to ARM_JOIN it is its root (_flare): a surface that starts ON the
# torso round a foot loop (trapezius, chest, armpit, shoulder blade), tangent to it and bending as it does, and runs
# out to the arm's tube (the bare torso is drawn a hair inside under it: torso(), ROOT_DIP). The neck is the torso's
# too: the torso runs up into a sheath round her head's neck (NECK_SHEATH, a soft fillet), so the chest and the
# trapezius flow into the neck; the head's own neck slips inside it at about 1.93 (under a choker, if she wears one).
# The collarbones are shape (_collarbones), not paint. Build skin bags with F.true_normals(b, b.commit()) so the root
# and the torso shade as one surface.
#
# ---------------------------------------------------------------- HOW TO ADOPT (Sara's outfits, any new tall woman)
#   const F = preload("res://scripts/tall/tall_figure.gd")
#   0. Her bust and neckline, first thing in add() (every slot), and back after: F.use_cup(F.CUP_C or F.CUP_D) and
#        F.use_open(point_y, half_width, shape) for a neckline that shows a little cleavage (or none: -1), then build,
#        then F.use_cup(F.CUP_C); F.use_open(-1.0). Her shader paints skin above the same line: F.neckline_code() gives
#        it neck_line(|x|) and neck_d(rest position). Everything below reads the cup and the neckline in use.
#   1. Skin: build the bare parts into your Bag and skin them with the figure's rule:
#        b.use(F.rule()); b.paint(skin_col, P_SKIN)
#        F.torso(b)            the torso, crotch up into the neck's sheath (y 0.955 .. TOP_Y 1.975), capped inside the
#                              neck; paint a bodice on it in your shader, or pass bridge = 1.0 to get the fitted-cloth
#                              surface (no cleavage / underbust crease)
#        F.arm(b, side, root_part) / F.hand(b, side) / F.leg(b, side) / F.foot(b, side)   (side +1 her left, -1 right;
#                              root_part: paint the arm's root as the torso's part, so a bodice's straps and neckline
#                              carry on over the shoulder and round the armpit)
#      or everything at once: F.add_figure(b, {"torso": P_X, "arm": P_SKIN, "hand": P_SKIN, "leg": P_Y, "foot": P_Z})
#      then commit with F.true_normals(b, b.commit()) (or b.finish() for a bag that has one).
#      Her head's neck goes inside the torso's sheath (NECK is sara_head.gd's; F.neck(b) builds the same one); a choker
#      or collar round the neck fits F.neck_skin_r(y) (the neck or the sheath over it, whichever is outside).
#   2. Clothes over the body: place points with the surface helpers, never with your own copy of the tables:
#        F.torso_point(y, a, bridge)       the torso at height y, angle a round it (0 her left, PI/2 her front,
#                                          PI her right, -PI/2 her back); bridge 0 = skin, 1 = fitted cloth
#        F.torso_out(y, a, d, bridge)      `d` out from that surface along its normal (a bodice, a belt, piping)
#        F.torso_th(y, th, d, bridge)      the same by `th` from her front toward her left (the skirt's way round)
#        F.torso_front(y, x, d) / F.front_a(y, x) / F.back_a(y, x)     the front (back) at x, and its angle
#        F.torso_normal(y, a, bridge), F.torso_ring(y, n, d, bridge)
#        F.arm_point(side, x, phi, d)      the arm at x (out from her middle), `phi` from its top toward her front
#        F.arm_r(x), F.arm_center(side, x), F.arm_tube(b, side, x0, x1, d)       (sleeves, gloves, bracers)
#        F.leg_point(side, y, a, d)        the leg at height y, `a` from its front toward her outside
#        F.leg_at(side, y) -> [centre, radius], F.leg_tube(b, side, y0, y1, d)   (leggings, boots)
#      Landmarks: NECK_Y, SHOULDER_Y, ARMPIT_Y, BUST_Y, UNDERBUST_Y, WAIST_Y, HIP_Y, CROTCH_Y, JOINT, ARM_Y.
#   3. Skin weights: anything that lies on the body (bodice, sleeve, puff, pauldron, glove, belt, leggings) uses
#      b.use(F.rule()) too, so it moves exactly as the skin under it. Long skirts: F.skirt_weights (hips, easing
#      onto the thighs low down). Rigid trinkets: K.hang or a one-bone list as before.
#   4. A gown or skirt must clear HIP_W (0.243 half width at y 1.12) and the seat behind (z -0.165 at y 1.06; the fold under it at 0.975), and the
#      thighs swinging under it (leg radius 0.107 at y 1.05, the outer thigh 0.244 out). Fit it with
#      torso_th(y, th, ease) down to HIP_Y and hold that width below it (treetopper.gd's _skirt_pt does).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

# ---------------------------------------------------------------- landmarks (model space, at rest)
const NECK_Y := 1.9            # where her head's neck meets the chest (the torso's front is just inside it from here up)
const TOP_Y := 1.975           # the torso's top: up the neck in its sheath (NECK_SHEATH), capped inside the neck
const SHOULDER_Y := 1.87       # the top of the shoulder (trapezius meets the deltoid cap)
const ARMPIT_Y := 1.73
const BUST_Y := 1.645          # the bust's fullest (about: each cup sits its own a little lower or higher, CUPS)
const UNDERBUST_Y := 1.565
const WAIST_Y := 1.41          # the natural waist, narrowest
const HIP_Y := 1.12            # the hips' widest
const HIP_W := 0.243
const CROTCH_Y := 0.955        # the torso's bottom
const JOINT := Vector3(0.254409, 1.821344, 0.0)    # her left shoulder joint (upperarm.l); the right is mirrored
const ARM_Y := 1.821344
const ELBOW_X := 0.628734
const WRIST_X := 0.979294
const HAND_X := 1.075267

# Her head's neck (sara_head.gd's NECK: [y, radius], depth radius * 1.05, centre z -0.006 + 0.012 * (y - 1.84) / 0.2)
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
# The neck's sheath: the torso never falls inside this (in the neck's own ellipse, radius at height y), so the base of
# the neck is the torso's: the chest and the trapezius flow up into it in a soft fillet (SHEATH_K), a millimetre or
# two outside the head's neck (whose flare and ring edges, 1.84 .. 1.94, it covers), and slip inside it at about 1.95,
# nearly parallel to it, so no line shows where one ends and the other begins. The torso's top (TOP_Y) is inside.
const NECK_SHEATH := [[1.84, 0.06], [1.86, 0.075], [1.875, 0.0832], [1.89, 0.0818], [1.9, 0.0797], [1.91, 0.0738],
		[1.92, 0.0685], [1.927, 0.0662], [1.935, 0.0636], [1.945, 0.0618], [1.96, 0.0605], [1.975, 0.06]]
const SHEATH_K := 0.012

# ---------------------------------------------------------------- the torso
# [y, half width, half depth, centre z] on a smooth curve (K.curve). Bust, upper chest, seat and spine are shaped on
# top (_bust, _upper_chest, _seat). Above the shoulders the trapezius slopes up the sides of the neck (staying inside the neck at the front and
# just outside it behind) to a small cap inside the neck at TOP_Y; the bottom closes between the legs.
const TORSO := [
	[0.955, 0.04, 0.04, -0.012], [0.975, 0.085, 0.065, -0.013], [1.0, 0.13, 0.088, -0.014], [1.04, 0.19, 0.104, -0.015],
	[1.08, 0.228, 0.116, -0.016], [1.12, 0.243, 0.122, -0.015], [1.17, 0.24, 0.12, -0.012], [1.23, 0.222, 0.114, -0.006],
	[1.3, 0.19, 0.108, 0.0], [1.36, 0.166, 0.105, 0.004], [1.41, 0.158, 0.104, 0.006], [1.47, 0.161, 0.106, 0.008],
	[1.54, 0.172, 0.108, 0.01], [1.6, 0.184, 0.108, 0.01], [1.66, 0.185, 0.106, 0.008], [1.72, 0.176, 0.1, 0.004],
	[1.78, 0.17, 0.095, -0.001], [1.82, 0.17, 0.093, -0.004], [1.85, 0.1705, 0.0915, -0.005], [1.868, 0.1665, 0.0893, -0.006],
	[1.877, 0.1615, 0.0872, -0.007], [1.886, 0.1495, 0.0838, -0.008], [1.894, 0.1335, 0.079, -0.009], [1.901, 0.1165, 0.0735, -0.01],
	[1.908, 0.0985, 0.0668, -0.011], [1.916, 0.078, 0.058, -0.012], [1.924, 0.059, 0.049, -0.012], [1.932, 0.042, 0.038, -0.012],
	[1.942, 0.025, 0.025, -0.011], [1.958, 0.012, 0.012, -0.01],
]
# the cross-section's squareness (2 = an ellipse): round at the neck and shoulders, softly fuller at the ribs and hips
const EXP := [[0.955, 2.0], [1.02, 2.15], [1.12, 2.25], [1.41, 2.2], [1.6, 2.25], [1.72, 2.3], [1.8, 2.35], [1.86, 2.3],
		[1.9, 2.1], [1.958, 2.0]]

# The bust, per woman (Sara: "larger breasts ... maybe some C cup size and some D cup size ... enough cleavage so that it
# is obvious which are female"): each outfit picks its size with use_cup(CUP_C or CUP_D) at the top of its add() (and
# goes back to CUP_C after, so a skin that never asks gets C). All the shape below reads these, so every surface helper
# (torso_point, torso_out, the arm's root, clothes) follows whichever is set.
const CUP_C := 1.0
const CUP_D := 2.0
# [size, projection, each side's middle x, its radius across, above, below (skin), below (fitted cloth), centre y]
const CUPS := [
	[1.0, 0.104, 0.083, 0.099, 0.118, 0.086, 0.152, 1.642],
	[2.0, 0.124, 0.087, 0.106, 0.124, 0.094, 0.162, 1.634],
]
const BUST_X := 0.077         # each side's middle (the C cup's; _bx is the one in use)
static var cup := CUP_C
static var _bp := 0.104       # projection: how far the bust stands out from the chest, at each side's middle
static var _bx := 0.077
static var _brx := 0.093
static var _bru := 0.118
static var _brd := 0.086
static var _brdc := 0.152
static var _by := 1.642


# Pick the bust for what is built next (see CUPS); size between CUP_C and CUP_D blends them.
static func use_cup(size: float) -> void:
	cup = size
	var t := clampf(size - 1.0, 0.0, 1.0)
	var c0: Array = CUPS[0]
	var c1: Array = CUPS[1]
	_bp = lerpf(c0[1], c1[1], t)
	_bx = lerpf(c0[2], c1[2], t)
	_brx = lerpf(c0[3], c1[3], t)
	_bru = lerpf(c0[4], c1[4], t)
	_brd = lerpf(c0[5], c1[5], t)
	_brdc = lerpf(c0[6], c1[6], t)
	_by = lerpf(c0[7], c1[7], t)


# A neckline that shows a little cleavage (on a surface built with bridge 1, the fitted cloth, the outfit's shader
# painting skin above the same line: neckline_y). Below the line the cloth bridges between her breasts; above it the
# surface eases, over OPEN_EASE, to OPEN_BRIDGE: the skin, gathered by the garment into a soft cleavage line. y0 the
# line's lowest (at her middle), w how far out it reaches its top (NECK_Y) and p its shape (1 a V, 2 a scoop, less
# than 1 a wide plunge). use_open(-1.0) for none (a high neckline: the cloth bridges right up).
const OPEN_BRIDGE := 0.3
static var _oy := -1.0
static var _ow := 0.1
static var _op := 1.0


static func use_open(y0: float, w := 0.1, p := 1.0, line := Callable(), span := -1.0) -> void:
	_oy = y0
	_ow = w
	_op = p
	_oline = line
	_ospan = span


# (how far out from her middle the cloth spans straight across from, each side: -1 from the fullest of each, a plain
# fitted top; less for a bodice whose cups each hold their own round and only bridge her cleavage, as a sweetheart's)
static var _ospan := -1.0


# (a neckline of another shape: line.call(|x|) its height, y0 still its lowest: Deep Lure's sweetheart. Shaders get
# neckline_code()'s own V / scoop, so such a skin paints its line itself.)
static var _oline := Callable()


# The neckline's height at x (use_open's line; 9 when there is none).
static func neckline_y(x: float) -> float:
	if _oy < 0.0:
		return 9.0
	if _oline.is_valid():
		return _oline.call(absf(x))
	return _oy + (NECK_Y - _oy) * pow(minf(absf(x) / _ow, 1.0), _op)


# The same line for a shader (paste it in; built from use_open's numbers): neck_line(|x|) its height, and neck_d(rp)
# the distance from it across her front (rest position, model units), plus below it (on the cloth), minus above.
static func neckline_code() -> String:
	return """
const float NL_Y0 = %.4f;
const float NL_W = %.4f;
const float NL_P = %.4f;
float neck_line(float ax) { return NL_Y0 < 0.0 ? 9.0 : NL_Y0 + (%.4f - NL_Y0) * pow(min(ax / NL_W, 1.0), NL_P); }
float neck_d(vec3 p) {
	float ax = abs(p.x);
	float a0 = max(ax - 0.002, 0.0);
	float k = (neck_line(ax + 0.002) - neck_line(a0)) / (ax + 0.002 - a0);
	return (neck_line(ax) - p.y) / sqrt(1.0 + k * k);
}
""" % [_oy, _ow, _op, NECK_Y] + cleave_code()


# The shade in her cleavage, for a shader (Ted, Dec 7: "the cleavage part is lighter skin than the rest, but shouldn't it
# be darker?"): the crease's bottom faces straight out, so with no occlusion it caught the most light of anything on her
# chest. cleave_ao(rp) (rest position) is 1 everywhere except down the line between her breasts, from where they part
# to under their fullest: darkest on the line itself, a softer shade on the inner slopes either side, deeper lower down.
# Multiply the skin's colour (and its specular) by it; it is 1 on the head, arms and back, so any skin may take it.
static func cleave_code() -> String:
	return """
float cleave_ao(vec3 p) {
	float ax = abs(p.x);
	if (ax > 0.06 || p.z < 0.02) { return 1.0; }
	float top = %.4f;
	float fullest = %.4f;
	float bot = %.4f;
	float v = smoothstep(top, mix(top, fullest, 0.45), p.y) * smoothstep(bot, mix(bot, fullest, 0.5), p.y);
	float deep = mix(0.55, 1.0, smoothstep(top, fullest, p.y));
	float line = exp(-pow(ax / 0.0055, 2.0));
	float slope = exp(-pow(ax / 0.024, 2.0));
	return 1.0 - v * deep * (0.42 * line + 0.2 * slope);
}
// the fold where a neckline's cloth spans across her cleavage (tall_figure.gd _bridge_at): the cloth drops to the skin
// there, a narrow face looking up into the shadow between her breasts, so on the cloth just under the line it is dark
// over the middle and fades out to the sides, where the cloth and the skin meet level. Multiply the cloth by it.
float fold_ao(vec3 p) {
	float ax = abs(p.x);
	if (ax > 0.07 || p.z < 0.02 || NL_Y0 < 0.0) { return 1.0; }
	float nd = neck_d(p);
	float f = step(0.0, nd) * (1.0 - smoothstep(0.0015, 0.0055, nd)) * exp(-pow(ax / 0.034, 2.0));
	return 1.0 - 0.6 * f * smoothstep(%.4f, %.4f, NL_Y0);
}
""" % [_by + 0.85 * _bru, _by, _by - 0.55 * _brd, _by + 1.0 * _bru, _by + 0.4 * _bru]


# The bridge in use at (y, x). Fitted cloth goes straight across between her breasts (Ted, Dec 7: "the fabric should
# have gone straight across and not curve with the boob"); the skin above a neckline is the skin the garment holds
# (OPEN_BRIDGE: pressed together into the cleavage line). The two differ only over the valley between them, and the
# cloth's edge rolls down to the skin over OPEN_EASE measured across the line, on the cloth's side, so the edge is one
# clean fold wherever the columns fall (a narrow step along a slanting V came out as a staircase of dark facets with
# the shader's line painted across them: Ted's "merged texture and miscoloration").
# (Where the line runs level, along the rings, the fold can be tight: OPEN_EASE_LEVEL; where it slants across the
# columns it needs OPEN_EASE.)
const OPEN_EASE := 0.02
const OPEN_EASE_LEVEL := 0.0035
static func _bridge_at(y: float, x: float, bridge: float) -> float:
	if _oy < 0.0 or bridge <= OPEN_BRIDGE:
		return bridge
	var k := _neck_slope(x)
	var ease := lerpf(OPEN_EASE_LEVEL, OPEN_EASE, smoothstep(0.3, 1.5, absf(k)))
	return lerpf(OPEN_BRIDGE, bridge, smoothstep(0.0, ease, neck_dist(y, x)))


static func _neck_slope(x: float) -> float:
	var ax := absf(x)
	var a0 := maxf(ax - 0.002, 0.0)
	return (neckline_y(ax + 0.002) - neckline_y(a0)) / (ax + 0.002 - a0)


# How far (y, x) is below the neckline, measured across it (negative above it, in the opening). Near the line, the
# nearest of its points either side (so under a V's or a sweetheart's point it is the way to the point itself: the
# slope there said a long way down was hardly any distance, and the cloth followed her cleavage down below the point).
static func neck_dist(y: float, x: float) -> float:
	var ax := absf(x)
	var nl := neckline_y(ax)
	var k := _neck_slope(ax)
	var d := (nl - y) / sqrt(1.0 + k * k)
	if absf(nl - y) > 0.05:
		return d
	var best := absf(nl - y)
	for i in 17:
		var xi := ax + (i - 8) * 0.004
		best = minf(best, Vector2(ax - xi, y - neckline_y(absf(xi))).length())
	return best * signf(nl - y)


static var _cache := {}


static var _cols := {}


# One column of a table as [x, value] rows (for K.curve), made once per table and column.
static func _col(table: Array, k: int) -> Array:
	var key := Vector2i(table.size() * 1000 + int(table[0][0] * 1000.0), k)
	var c = _cols.get(key)
	if c == null:
		c = table.map(func(r): return [r[0], r[k]])
		_cols[key] = c
	return c


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ---------------------------------------------------------------- the bust (rebuilt Dec 7)
# Ted, Dec 7, looking down a neckline: "it merges all weirdly. It should look more like" a halter and a camisole top,
# where each breast is its own round and the two press together into a real crease. The old bust was one wide pad (two
# overlapping domes drawn in toward her middle, then the cloth and the upper chest filled the gap), so from above it read
# as one shelf with a painted V on it.
# Now: each breast is its own round (_breast), centred _bx out from her middle, and the two meet in a crease straight
# down her middle (the larger of the two, rounded by CREASE). Over the crease:
#   bridge 0      bare skin: each round as it is, a soft wide valley between;
#   OPEN_BRIDGE   skin a garment holds (above a neckline): both rounds lifted a little and pressed toward her middle
#                 (HOLD_IN), so their inner sides meet in a deep narrow crease, the cleavage line;
#   CUP_BRIDGE    cloth that cups each breast (under a low neckline): it follows each round and dips part way between;
#   1             fitted cloth: level between their fullest points, then falling and draping under.
const HOLD_IN := 0.011        # how far a garment presses each round toward her middle
const HOLD_LIFT := 0.011      # and lifts it (fuller above: HOLD_ROUND)
const CREASE_BARE := 0.22     # the crease's rounding (a share of the projection): bare skin, a soft valley
const CREASE_HELD := 0.035    # pressed together: a fine line
static func _bust(y: float, x: float, bridge: float) -> float:
	var held := smoothstep(0.0, OPEN_BRIDGE, bridge)
	var span := smoothstep(OPEN_BRIDGE, 1.0, bridge)
	var dy := y - _by - HOLD_LIFT * held
	var ru := _bru * (1.0 + 0.12 * held)
	var rd := lerpf(_brd, _brdc, span)
	var c := _bx - HOLD_IN * held
	var ax := absf(x)
	var near := _breast(ax - c, dy, ru, rd, _brx, held, span)
	var far := _breast(ax + c, dy, ru, rd, _brx, held, span)
	var f := _smax(near, far, lerpf(CREASE_BARE, CREASE_HELD, held))
	if span > 0.0:
		# cloth spans from one fullest point to the other (each column's own fullest across the middle)
		var sx := c if _ospan < 0.0 else minf(_ospan, c)
		var hull := _breast(sx - c, dy, ru, rd, _brx, held, span) if ax < sx else near
		f = lerpf(f, maxf(f, hull), span)
	return _bp * f


# One breast's fullness, 0..1, at (dx across from its middle, dy up from it): a round that falls gently above (the
# upper slope off the chest) and full and round below, ending in a soft fold underneath; across, round at both sides.
# Fitted cloth (span) does not follow the fold: it drapes off the fullest point to her ribs.
const HOLD_ROUND := 0.28     # how much rounder a held breast's upper slope is (lifted, it bulges over a neckline)
static func _breast(dx: float, dy: float, ru: float, rd: float, rx: float, held := 0.0, span := 0.0) -> float:
	var u := dx / rx
	var v := dy / (ru if dy > 0.0 else rd)
	var q := u * u + v * v
	if q >= 1.0:
		return 0.0
	var below := smoothstep(0.0, -0.7, v) * (1.0 - smoothstep(0.35, 0.95, absf(u)))
	return pow(1.0 - q, lerpf(1.2 - HOLD_ROUND * held, lerpf(0.78, 1.3, span), below))   # (cloth drapes off underneath)


# The bust with its crease smoothed right over (what the upper chest rounds into: the slope off the collarbones lands
# on both rounds and across the breastbone between, leaving only a soft valley above the cleavage line).
static func _bust_top(y: float, ax: float, bridge: float) -> float:
	var held := smoothstep(0.0, OPEN_BRIDGE, bridge)
	var c := _bx - HOLD_IN * held
	var ru := _bru * (1.0 + 0.12 * held)
	var near := _breast(ax - c, 0.0, ru, ru, _brx, held)
	var far := _breast(ax + c, 0.0, ru, ru, _brx, held)
	return _bp * _smax(near, far, 0.5)


# The upper chest's fullness at (y, |x|) (Ted, Dec 6 night: "The have some boobs now, but the upper chests are
# completely flat and unnatural. Fill out the upper chest a tad"). Without it the chest fell straight down from the
# collarbones and the bust's round top stood out of that flat plane on a shelf. This leaves the collarbones' ridge
# level, then runs forward and down at about CHEST per unit of height (the pectorals, a little less over the breastbone,
# their round sitting high and wide toward the shoulder) and rounds over into the bust's own fullest; _front takes
# whichever of it and the bust stands out more, rounded where they meet, so the slope fills into the top of the bust (a
# soft ski slope seen from the side). Across her it eases off toward the armpit, where the arm's root (which starts on
# this surface: _foot) carries the round on into the front of the shoulder. (Dec 6 night, second pass: about 1.7 times
# the first one's fill, and started on the ridge itself: a second hollow just under it, then the pectorals' round, read
# as ribs across the Treetopper's bare chest.)
const CHEST := 0.5             # how fast the upper chest comes forward going down (z per unit of y)
const PEC := 0.009             # and the pectorals' own round on that slope (so it isn't a tilted plane)
const CHEST_TOP := 1.874       # where it starts (on the collarbones' ridge, so no second hollow under them)
const CHEST_R := 0.32          # the dome it rounds over into the bust by: its height above the bust's fullest
const CHEST_K := 0.012         # how softly the slope hands over to that dome
static func _upper_chest(y: float, ax: float, bridge: float) -> float:
	if y >= CHEST_TOP or y <= 1.57:
		return 0.0
	var u := CHEST_TOP - y
	var ramp := sqrt(u * u + 0.012 * 0.012) - 0.012             # (no crease where it starts: it leaves level)
	var round := PEC * g(y - 1.805, 0.055) * smoothstep(0.0, 0.035, u)
	var across := lerpf(0.62, 1.0, smoothstep(0.0, 0.065, ax)) * smoothstep(0.195, 0.095, ax)
	var line := (CHEST * ramp + round) * across
	# Toward the bust it rounds over into the bust's own fullest (a dome through its peak, CHEST_R tall), so the slope
	# lands on the bust instead of running into its round top (the hollow there read as a second shelf).
	var dy := (y - _by) / CHEST_R
	var cap := 0.97 * _bust_top(y, ax, bridge) * maxf(1.0 - dy * dy, 0.0)
	return _smin(line, cap, CHEST_K) * smoothstep(1.57, _by, y)


static func _smin(a: float, b: float, k: float) -> float:
	return -_smax(-a, -b, k)


# The front's fullness: the bust and the upper chest, whichever stands out more, rounded where they cross (a soft max,
# a few per cent fuller there: it fills the corner that a plain max leaves; nothing where the bust is much fuller).
static func _front(y: float, x: float, bridge: float) -> float:
	bridge = _bridge_at(y, x, bridge)
	var bu := _bust(y, x, bridge)
	var ax := absf(x)
	var vl := _valley(y, ax, bridge)
	var up := _upper_chest(y, ax, bridge)
	if vl > 0.0:
		# (the breastbone carries on down between them, level, as the floor the cleavage line rises out of: without it
		# the valley cut the chest's slope away above the crease and left a dent across her, a T over the line)
		var top := _by + VALLEY_TOP * _bru
		var floor_z := _upper_chest(top, ax, bridge) * lerpf(1.0, 0.8, smoothstep(top, _by, y))
		up = lerpf(up, minf(up, floor_z), vl)
	return bu if up <= 0.0 else _smax(bu, up, 0.014 * smoothstep(0.0, 0.012, maxf(bu, up)))


# Between the breasts the upper chest's slope gives way (a share of it, 0..1), from VALLEY_TOP of the way up their
# upper round down to their fullest: there the bust's own crease is the surface (without this the slope filled the
# space between them and a neckline showed one flat field of skin). Narrow where a garment presses them together, wide
# on bare skin.
const VALLEY := 1.0
const VALLEY_TOP := 1.0
static func _valley(y: float, ax: float, bridge: float) -> float:
	var held := smoothstep(0.0, OPEN_BRIDGE, bridge)
	var top := _by + VALLEY_TOP * _bru
	var w := lerpf(0.05, 0.024, held)
	return VALLEY * g(ax, w) * smoothstep(top, lerpf(top, _by, 0.55), y)


# The collarbones at (y, |x|): a soft ridge from the notch at the base of her neck out and a little up toward each
# shoulder (where the arm's root takes it over), a shallow hollow under it. A hint, not bones.
const CLAVICLE := 0.0018
static func _collarbones(y: float, ax: float) -> float:
	var along := smoothstep(0.012, 0.045, ax) * smoothstep(0.175, 0.125, ax)
	if along <= 0.0:
		return 0.0
	var yc := 1.866 + 0.017 * smoothstep(0.02, 0.17, ax)
	return along * (CLAVICLE * g(y - yc, 0.012) - 0.001 * g(y - yc + 0.026, 0.017))


# ---------------------------------------------------------------- the seat and the thighs' tops (rebuilt Dec 11)
# Ted, Dec 11: "a barbie doll wearing depends": the old seat was a soft pad on a torso that tapered to the crotch, and
# the thighs (plain tubes; trousers fatter still) came out of it along a slanting "leg hole" from the hip down to the
# crotch, front and back. Now (shape_lower, on the torso's lower part, by rays from its middle at each height):
#  - each buttock is its own round (an egg, GLUTE), joined to the torso (GLUTE_K) and to the other (a soft cleft,
#    shallower in fitted cloth: CLEFT_K by bridge), its underside tucking in to the back of the thigh along a level
#    gluteal fold at about y 0.975;
#  - at her sides and behind, the torso wraps the thighs' tops (their outer surface + HUG_EPS), fading out just above
#    the fold (hug_w) and toward her front (hug_dir), so the hip runs on into the outer thigh with no line; the thighs'
#    tops are drawn HUG_PULL inside there (leg_point), so leggings and trousers up to ~1.5 cm thick stay under it;
#  - her front is as it was (the groin's own line).
# tall_figure_m.gd uses the same helpers with his own numbers.
# [x, y, z, radius across, up, down, depth]
const GLUTE := [0.07, 1.07, -0.046, 0.116, 0.17, 0.106, 0.12]
const GLUTE_K := 0.02
const CLEFT_K := [0.045, 0.1]     # the cleft's rounding: skin, fitted cloth
const HUG_EPS := 0.004
const HUG_PULL := 0.016
const HUG_K := 0.012


# How much the torso wraps the thighs' tops at height y, and by direction (u.y: the ray's z, +1 her front).
# (Behind, it lets go over the gluteal fold; toward her sides over a longer, gentler run, so no line goes round the leg.)
static func hug_w(y: float, uz := -1.0) -> float:
	return smoothstep(0.958, lerpf(0.99, 1.07, smoothstep(-0.9, -0.6, uz)), y) * smoothstep(1.215, 1.17, y)


static func hug_dir(uz: float) -> float:
	return smoothstep(0.55, 0.15, uz)


# Where the ray from the origin along u (unit) leaves the ellipse round c (radii rx, rz); past a miss it falls away
# smoothly instead (so a surface built from it never jumps).
static func ray_out(u: Vector2, c: Vector2, rx: float, rz: float) -> float:
	var a := Vector2(u.x / rx, u.y / rz)
	var cc := Vector2(c.x / rx, c.y / rz)
	var aa := a.dot(a)
	var bb := a.dot(cc)
	var dd := bb * bb - aa * (cc.dot(cc) - 1.0)
	if dd >= 0.0:
		return (bb + sqrt(dd)) / aa
	return (bb - 2.0 * sqrt(-dd)) / aa


# The torso's lower part reshaped (see above): p on the plain torso, zc its middle's z at p.y, thighs = _thighs(p.y).
static func shape_lower(p: Vector3, zc: float, bridge: float, glute: Array, cleft: Array, thighs: Array) -> Vector3:
	var v := Vector2(p.x, p.z - zc)
	var r := v.length()
	if r < 1e-6:
		return p
	var u := v / r
	var y := p.y
	var dy := y - float(glute[1])
	var ry: float = glute[4] if dy > 0.0 else glute[5]
	var q := 1.0 - (dy / ry) * (dy / ry)
	if q > 0.0004:
		var s := sqrt(q)
		# below its middle each round draws in toward her middle (a peach, not a ball): the fold is lowest on the inside
		# and rises toward her side, and the cleft deepens down to a notch between the folds
		var lo := clampf(-dy / ry, 0.0, 1.0)
		var bx := float(glute[0]) * (1.0 - 0.45 * lo)
		var rx := float(glute[3]) * s * (1.0 - 0.12 * lo)
		var rz := float(glute[6]) * s
		var cz := float(glute[2]) - zc
		var ck := lerpf(cleft[0], cleft[1], clampf(bridge, 0.0, 1.0)) * lerpf(0.45, 1.0, smoothstep(1.0, 1.12, y))
		var both := _smax(ray_out(u, Vector2(bx, cz), rx, rz), ray_out(u, Vector2(-bx, cz), rx, rz), ck)
		r = _smax(r, both, GLUTE_K)
	if not thighs.is_empty():
		var wy := hug_w(y, u.y)
		var wd := hug_dir(u.y)
		if wy * wd > 0.0:
			for t: Array in thighs:
				var th := ray_out(u, Vector2(t[0], float(t[1]) - zc), t[2], t[3] if u.y > 0.0 else t[4])
				r = _smax(r, th + HUG_EPS - (1.0 - wy) * 0.012 - (1.0 - wd) * 0.1, HUG_K)
	return Vector3(u.x * r, y, zc + u.y * r)


# Both thighs at height y as [centre x, centre z, radius out, front, back] (the leg's own shape, before its pull), or
# [] where the torso doesn't wrap them.
static func _thighs(y: float) -> Array:
	if hug_w(y) <= 0.0:
		return []
	var out := []
	var r := leg_r(y)
	for side: float in [-1.0, 1.0]:
		var c := leg_center(side, y)
		out.append([c.x, c.z, r * (1.0 + 0.07 * g(y - 1.04, 0.12)), r * (1.0 + 0.06 * g(y - 0.6, 0.03)), r])
	return out


# The neck's centre z at height y, and its sheath's radius (NECK_SHEATH).
static func neck_zc(y: float) -> float:
	return -0.006 + 0.012 * (y - 1.84) / 0.2


static func neck_base_r(y: float) -> float:
	return K.curve(NECK_SHEATH, y)


# The skin round her neck at height y (radius of the neck's ellipse, depth * 1.05, centre neck_zc): the head's neck or
# the torso's sheath over it, whichever is outside (for chokers and collars; the trapezius still rises past it at the
# sides lower down).
static func neck_skin_r(y: float) -> float:
	return maxf(K.curve(NECK, y), neck_base_r(y) if y < 1.95 else 0.0)


# A smooth max (the fillet's): max(a, b) once they differ by k or more, rounded between.
static func _smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


# The torso's surface at height y, angle a (0 her left, PI / 2 her front). bridge: see _bust. Round the neck it never
# falls inside the neck's sheath (see NECK_SHEATH): the chest and the trapezius run up into the neck in a soft fillet.
static func torso_point(y: float, a: float, bridge := 0.0) -> Vector3:
	var p := _torso_raw(y, a, bridge)
	if y < 1.26:
		p = shape_lower(p, K.curve(_col(TORSO, 3), y), bridge, GLUTE, CLEFT_K, _thighs(y))
	if y > 1.835:
		var zc := neck_zc(y)
		var v := Vector2(p.x, p.z - zc)
		var l := v.length()
		if l > 1e-6:
			var u := v / l
			var rho := 1.0 / sqrt(u.x * u.x + (u.y / 1.05) * (u.y / 1.05))     # the neck's ellipse that way, per unit radius
			var d := _smax(l / rho, neck_base_r(y), SHEATH_K) * rho
			p = Vector3(u.x * d, y, zc + u.y * d)
	return p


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
		z += 0.006 * g(y - 1.2, 0.06) * g(x, 0.09) * s              # a soft lower belly
		z += _collarbones(y, absf(x)) * smoothstep(0.2, 0.7, s)
	else:
		z += 0.006 * g(x, 0.025) * smoothstep(1.2, 1.35, y) * smoothstep(1.85, 1.7, y) * (-s)   # the spine's groove
		z -= 0.008 * g(y - 1.69, 0.07) * g(absf(x) - 0.075, 0.04) * (-s)                        # shoulder blades
	return Vector3(x, y, z + zc)


# The torso's outward normal there.
static func torso_normal(y: float, a: float, bridge := 0.0) -> Vector3:
	var e := 0.002
	var da := torso_point(y, a + e, bridge) - torso_point(y, a - e, bridge)
	var dy := torso_point(minf(y + e, TOP_Y), a, bridge) - torso_point(maxf(y - e, CROTCH_Y), a, bridge)
	var n := da.cross(dy).normalized()
	var p := torso_point(y, a, bridge)
	if n.dot(Vector3(p.x, 0.0, p.z - K.curve(_col(TORSO, 3), y))) < 0.0:
		n = -n
	return n


# `d` out from the torso's surface along its normal: where clothes go.
static func torso_out(y: float, a: float, d: float, bridge := 1.0) -> Vector3:
	if d == 0.0:
		return torso_point(y, a, bridge)
	return torso_point(y, a, bridge) + torso_normal(y, a, bridge) * d


# The same by `th`, measured from her front toward her left (0 front, PI / 2 her left, PI her back).
static func torso_th(y: float, th: float, d := 0.0, bridge := 1.0) -> Vector3:
	return torso_out(y, PI * 0.5 - th, d, bridge)


# The angle (for torso_point) of the point on her front / back at this x.
static func front_a(y: float, x: float) -> float:
	var hw := K.curve(_col(TORSO, 1), y)
	var e := K.curve(EXP, y)
	return acos(clampf(signf(x) * pow(minf(absf(x) / hw, 1.0), e * 0.5), -1.0, 1.0))


static func back_a(y: float, x: float) -> float:
	return -front_a(y, x)


static func torso_front(y: float, x: float, d := 0.0, bridge := 0.0) -> Vector3:
	return torso_out(y, front_a(y, x), d, bridge)


# A ring of n points round the torso at y (starting at her back, going round through her left), `d` out.
static func torso_ring(y: float, n: int, d := 0.0, bridge := 0.0) -> Array:
	var ring := []
	for s in n:
		ring.append(torso_out(y, TAU * s / n - PI * 0.5, d, bridge))
	return ring


# The heights the torso's rings sit at: closer together where it curves most (shoulders, bust, waist, hips).
static func torso_ys(y0 := CROTCH_Y, y1 := TOP_Y) -> Array:
	var key := "ys_%.3f_%.3f_%.3f" % [y0, y1, _oy]
	if _cache.has(key):
		return _cache[key]
	var out := [y0]
	var y := y0
	while y < y1 - 0.004:
		var step := 0.022
		step = minf(step, lerpf(0.022, 0.0075, g(y - 1.9, 0.06)))      # collarbones, the shoulders' top, the neck
		step = minf(step, lerpf(0.022, 0.0078, g(y - BUST_Y, 0.085)))  # the bust
		if _oy > 0.0:
			step = minf(step, lerpf(0.022, 0.006, g(y - _oy - 0.01, 0.02)))   # where a neckline's cleavage opens
			step = minf(step, lerpf(0.022, 0.0028, g(y - _oy - 0.002, 0.006)))  # and its edge's fold across the middle
		step = minf(step, lerpf(0.022, 0.009, g(y - 0.97, 0.03)))      # the bottom closing
		step = minf(step, lerpf(0.022, 0.0065, g(y - 0.99, 0.028)))    # the buttocks' round under, the gluteal fold
		y = minf(y + step, y1)
		out.append(y)
	if out[-1] < y1:
		out.append(y1)
	_cache[key] = out
	return out


# The torso as a tube (capped top and bottom), skinned by whatever rule the bag is using. The skin (d = 0) is drawn a
# hair (ROOT_DIP) inside its true surface under each arm's root, so the root, which starts exactly on the true surface
# at its foot loop and only rises from there, always lies over it: the join is the foot loop itself, one clean line
# where the two surfaces meet at the same place and slope (no torso showing through the root in patches).
static func torso(b, segs := 48, bridge := 0.0, d := 0.0, y0 := CROTCH_Y, y1 := TOP_Y, caps := true) -> void:
	var rings := []
	var angs := torso_as(segs)
	_mark(b, ["t", b.v.size(), torso_ys(y0, y1), angs.size(), bridge, angs])
	for y: float in torso_ys(y0, y1):
		var ring := []
		for a: float in angs:
			if d != 0.0:
				ring.append(torso_out(y, a, d, bridge))
				continue
			var p := torso_point(y, a, bridge)
			var k := _root_dip(y, a)
			if k > 0.0:
				p -= torso_normal(y, a, bridge) * k
			ring.append(p)
		rings.append(ring)
	b.tube(rings, caps)


# The angles round the torso its columns sit at (torso_point's): `segs` evenly, from her back round through her left,
# with more down her front middle (each of the two spans either side of it in quarters, the next in halves), where a
# cleavage line or a neckline's point needs them.
static func torso_as(segs: int) -> Array:
	var key := "as_%d" % segs
	if _cache.has(key):
		return _cache[key]
	var out := []
	var mid := segs / 2
	for s in segs:
		var a := TAU * s / segs - PI * 0.5
		out.append(a)
		var k := s - mid
		var sub := 4 if (k == -1 or k == 0) else (3 if (k == -2 or k == 1) else (2 if (k == -3 or k == 2 or k == -4 or k == 3) else 1))
		for q in range(1, sub):
			out.append(a + TAU / segs * float(q) / sub)
	_cache[key] = out
	return out


# How far the bare torso is drawn inside its surface at (y, a): 0 outside the arms' foot loops (_foot), easing in to
# ROOT_DIP a little way inside them (where the arm's root covers it).
const ROOT_DIP := 0.0015
const ROOT_DIP_IN := 0.008
static func _root_dip(y: float, a: float) -> float:
	var aa := wrapf(a, -PI, PI)
	if absf(aa) > PI * 0.5:
		aa = signf(aa) * PI - aa        # (her right: the mirror of her left)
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
# [x out from her middle, centre drop, height radius, depth radius]. At the root the arm is the shoulder itself: a
# broad oval "armhole" (armpit to the top of the shoulder, front to back) rooted inside her at 0.13, that narrows over
# the joint (x 0.254) to a slim upper arm; then the narrowest at the elbow, the forearm fuller just below it, tapering
# to a flat fine wrist (wider than deep). Its centre sits a little below the joint near the root, so the shoulder's top
# runs level (y ~1.875) out to the arm. The muscles' own shapes go on top of this (_arm_shape): the table alone, round
# and evenly tapered, read as one tube from shoulder to hand.
const ARM := [
	[0.13, -0.024, 0.071, 0.06], [0.18, -0.02, 0.07, 0.062], [0.23, -0.012, 0.064, 0.062], [0.28, -0.005, 0.058, 0.06],
	[0.34, -0.002, 0.0545, 0.0565], [0.4, 0.0, 0.0475, 0.0495], [0.46, 0.0, 0.0445, 0.0465], [0.52, 0.0, 0.0425, 0.0448],
	[0.58, 0.0, 0.0375, 0.0405], [0.635, 0.0, 0.0332, 0.0372], [0.69, 0.0, 0.0365, 0.042], [0.75, 0.0, 0.036, 0.0415],
	[0.82, 0.0, 0.0335, 0.0405], [0.88, 0.0, 0.029, 0.0375], [0.94, 0.0, 0.0265, 0.0355], [0.985, 0.0, 0.025, 0.0345],
]
const ARM_X0 := 0.13
# the arm's centre in z (the bones': the elbow a touch back)
const ARM_ZS := [[0.12, 0.0], [0.254, 0.0], [0.629, -0.0215], [0.979, -0.0028], [1.1, -0.0028]]


# The arm's muscles at x, phi (Ted, after round 3: "I think part of the problem is that the arms are the same
# diameter, from shoulder to hand. Can they be contoured more naturally?"): how far each stands out of the table's
# oval, along the ray at phi. Straight out in the rest pose, palm down: phi 0 (her arm's top) is its outside, PI/2 its
# front, PI the inside under it, -PI/2 the back.
#  - the deltoid: a cap over the shoulder, half grown where the root hands over (ARM_JOIN) and fullest just past it,
#    then running down the outside to a V about a third of the way to the elbow, ending sooner at the front and back
#    than on top. (Full already at ARM_JOIN, it pushed the root's end out and deepened the hollow along the root:
#    tools/_joins_probe2.gd went from 10 to 11; like this it stays at 10.)
#  The table under them is slimmer than it was (the upper arm about 5 mm, the elbow 9 mm), so the muscles read as
#  shape rather than as a thicker arm; the wrist and the hand's join (hand()) are as they were. Sleeves, gloves and
#  bracers built on arm_point / arm_tube follow all of it by themselves.
#  - the biceps a gentle swell in front, the triceps a fuller one behind and a little under, higher up the arm; both
#    gone above the elbow, which is the narrowest;
#  - the elbow's point behind (the olecranon), small;
#  - the forearm: fullest just below the elbow on its top, toward the thumb (the brachioradialis), and a smaller
#    swell under and behind it (the flexors), both tapering away over its length to the slim wrist.
const DELTOID := 0.011
const BICEPS := 0.0065
const TRICEPS := 0.009
const OLECRANON := 0.004
const FOREARM := 0.012
const FLEXORS := 0.0055
static func _arm_shape(x: float, phi: float) -> float:
	var c := cos(phi)
	var top := maxf(c, 0.0)
	var v_end := 0.385 + 0.06 * top * sqrt(top)              # the V: lowest on top
	var delt := DELTOID * smoothstep(-0.5, 0.5, c) * (lerpf(0.5, 1.0, smoothstep(0.27, 0.33, x)) if x <= 0.33 else smoothstep(v_end, 0.33, x))
	var bi := BICEPS * g(_ang(phi, PI * 0.5), 0.75) * g(x - 0.48, 0.065)
	var tri := TRICEPS * g(_ang(phi, -2.05), 0.85) * g(x - 0.44, 0.08)
	var ole := OLECRANON * g(_ang(phi, -PI * 0.5), 0.55) * g(x - 0.628, 0.02)
	var fore := smoothstep(0.62, 0.69, x) * smoothstep(0.95, 0.7, x)
	var brach := FOREARM * g(_ang(phi, 0.45), 0.95) * fore
	var flex := FLEXORS * g(_ang(phi, -2.4), 0.9) * smoothstep(0.63, 0.69, x) * smoothstep(0.88, 0.7, x)
	return delt + bi + tri + ole + brach + flex


# The angle from b to a, -PI .. PI.
static func _ang(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


# The arm's radius at x: its fullest way round (what a sleeve or a coat must clear); in the root, the table's mean.
static func arm_r(x: float) -> float:
	if x < ARM_JOIN:
		return 0.5 * (K.curve(_col(ARM, 2), x) + K.curve(_col(ARM, 3), x))
	var c := arm_center(1.0, x)
	var r := 0.0
	for j in 16:
		r = maxf(r, (_arm_tube_point(1.0, x, TAU * j / 16.0) - c).length())
	return r


# The arm's centre at x (side +1 her left).
static func arm_center(side: float, x: float) -> Vector3:
	return Vector3(x * side, ARM_Y + K.curve(_col(ARM, 1), x), K.curve(ARM_ZS, x))


# A point on (or `d` off) her arm at x, `phi` round it from the top toward her front. From ARM_JOIN in to ARM_X0 the
# arm is its root (_flare): it grows out of the torso's surface, tangent to it, so the shoulder, the armpit and the
# side of the chest are one surface with no crease where the arm meets her.
static func arm_point(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	if x < ARM_JOIN:
		var s := clampf((x - ARM_X0) / (ARM_JOIN - ARM_X0), 0.0, 1.0)
		var p := _flare(s, phi)
		if d != 0.0:
			p += _flare_normal(s, phi) * d
		p.x *= side
		return p
	return _arm_tube_point(side, x, phi, d)


# The arm's tube (what the root grows into at ARM_JOIN): the table's oval with the muscles on it (_arm_shape).
static func _arm_tube_point(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	var c := arm_center(side, x)
	var m := _arm_shape(x, phi) + d
	return c + Vector3(0, cos(phi) * (K.curve(_col(ARM, 2), x) + m), sin(phi) * (K.curve(_col(ARM, 3), x) + m))


# ---------------------------------------------------------------- the arm's root (her left; the right mirrors it)
# The root runs from a loop on the torso (the foot: over the trapezius at the top, down her side to the armpit at the
# bottom, round onto the chest in front and the shoulder blade behind) out to the arm's tube at ARM_JOIN, on a quintic
# that leaves the torso along its surface with the torso's own bend and arrives along the arm: the shoulder's cap, the
# deltoid's front and back and the armpit's hollow, all one surface that starts ON the torso, tangent to it and curving
# as it does (so the light runs on over the join with no line). Under it the bare torso is drawn a hair inside its
# surface (torso(), ROOT_DIP), so the root always covers it. Weighted by position like every point on her
# (body_weights), it bends with the skin under it, so it stays tangent as she moves.
const ARM_JOIN := 0.3          # the root ends here (x out from her middle); the plain tube from here on
const FOOT_Y := 1.795          # the foot loop: its middle height,
const FOOT_TOP := 1.9          #   its top (on the trapezius),
const FOOT_BOT := 1.72         #   its bottom (the armpit),
const FOOT_A := 1.1            #   how far round toward her front / back it reaches (torso_point's angle)
const FOOT_LEAVE := 0.8        # how long the root runs along the torso before lifting off (share of the chord)
const FOOT_ARRIVE := 0.8       # how long it runs along the arm's line coming in
# (FOOT_A and FOOT_LEAVE chosen by the bend along the root, tools/_joins_probe2.gd: from the torso's own bend at the
# foot into the hollow before the deltoid at no more than about 10 per metre, the armpit's real hollow apart. Nearer the
# side or with a shorter lead the hollow gathered just past the foot and read as a line round the shoulder.)
static var _feet := {}


# The foot at phi: [point, the torso's normal there, the direction the root leaves in, the chord to the arm's tube,
# its (y, a) on the torso, the step in (y, a) that walks the torso along the leaving direction, per metre, and the
# torso's second derivative along that walk (per metre squared)].
static func _foot(phi: float) -> Array:
	var key := Vector2(snappedf(fposmod(phi, TAU), 0.00001), cup)
	var f = _feet.get(key)
	if f != null:
		return f
	var c := cos(phi)
	var y := FOOT_Y + c * (FOOT_TOP - FOOT_BOT) * 0.5 + c * c * ((FOOT_TOP + FOOT_BOT) * 0.5 - FOOT_Y)
	var a := FOOT_A * sin(phi)
	var p := torso_point(y, a, 0.0)
	var n := torso_normal(y, a, 0.0)
	var d := _arm_tube_point(1.0, ARM_JOIN, phi) - p
	var t := (d - n * n.dot(d)).normalized()
	# the step in (y, a) whose surface tangent is t (least squares on the torso's two tangents there)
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
	# the torso's bend walking that way (second derivative per metre walked): the root starts with it
	var e2 := 0.003
	var wp := torso_point(y + step.x * e2, a + step.y * e2, 0.0)
	var wm := torso_point(y - step.x * e2, a - step.y * e2, 0.0)
	var bend := (wp - 2.0 * p + wm) / (e2 * e2)
	f = [p, n, t, d.length(), Vector2(y, a), step, bend]
	_feet[key] = f
	return f


# The root's surface at s (0 the foot, 1 the arm's tube at ARM_JOIN), phi round (her left). (An earlier version eased
# a walk along the torso into a cubic: the easing itself bent the surface sharply just past the foot, a line in the
# light. The quintic matches the torso's bend at the foot instead and spreads the hollow toward the arm over the whole
# root.)
static func _flare(s: float, phi: float) -> Vector3:
	var f := _foot(phi)
	var p1 := _arm_tube_point(1.0, ARM_JOIN, phi)
	if s >= 1.0:
		return p1
	var chord: float = f[3]
	var l0 := chord * FOOT_LEAVE
	var t0: Vector3 = (f[2] as Vector3) * l0
	var t1 := (_arm_tube_point(1.0, ARM_JOIN + 0.004, phi) - _arm_tube_point(1.0, ARM_JOIN - 0.004, phi)).normalized() * chord * FOOT_ARRIVE
	# a quintic: the foot's place, direction and bend (the torso's own, walking it along t0: a0), the arm's place and
	# direction with no bend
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


# The root's outward normal (her left).
static func _flare_normal(s: float, phi: float) -> Vector3:
	var e := 0.002
	var s0 := clampf(s - e, 0.0, 1.0)
	var s1 := clampf(s + e, 0.0, 1.0)
	var ds := _flare(s1, phi) - _flare(s0, phi)
	var dp := _flare(s, phi + e) - _flare(s, phi - e)
	var n := dp.cross(ds).normalized()
	var ref: Vector3 = ((_foot(phi)[1] as Vector3) * (1.0 - s) + Vector3(0.0, cos(phi), sin(phi)) * s)
	return n if n.dot(ref) >= 0.0 else -n


# The x positions of the arm's rings: close together round the shoulder joint and the elbow (and every 3 cm
# elsewhere, for the muscles' rises and falls: _arm_shape).
static func arm_xs(x0 := ARM_X0, x1 := 0.985) -> Array:
	var out := [x0]
	var x := x0
	while x < x1 - 0.004:
		var step := 0.03
		step = minf(step, lerpf(0.03, 0.0045, g(x - ARM_X0, 0.025)))  # the root's foot, where it leaves the torso
		step = minf(step, lerpf(0.03, 0.012, g(x - 0.24, 0.09)))    # the shoulder
		step = minf(step, lerpf(0.03, 0.016, g(x - ELBOW_X, 0.05)))  # the elbow
		step = minf(step, lerpf(0.03, 0.02, g(x - WRIST_X, 0.04)))   # the wrist
		x = minf(x + step, x1)
		out.append(x)
	if out[-1] < x1:
		out.append(x1)     # (always ending on x1: a tube from there on shares its ring)
	return out


# A tube round the arm from x0 to x1, `d` out (the skin with d = 0; sleeves, gloves, bracers further out).
static func arm_tube(b, side: float, x0 := ARM_X0, x1 := 0.985, d := 0.0, sides := 20, caps := false) -> void:
	var rings := []
	_mark(b, ["r", b.v.size(), arm_xs(x0, x1), sides, side])
	for x: float in arm_xs(x0, x1):
		var ring := []
		for j in sides:
			ring.append(arm_point(side, x, TAU * j / sides, d))
		rings.append(ring)
	b.tube(rings, caps)


# The bare arm (22 round). root_part >= 0: its root (ARM_X0 .. ARM_JOIN) painted as that part instead (the torso's,
# so a bodice painted on the torso carries on over the shoulder and round the armpit, the arm's own paint starting
# at ARM_JOIN); the two meet on one ring and share its normals.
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


# ---------------------------------------------------------------- true normals
# The bag's own normals are averaged from its facets, and two meshes faceted differently disagree by a few degrees
# where they meet: enough, in a low sun, to draw a line where the arm's root leaves the torso. torso() and arm_tube()
# note which vertices they made (bag meta "f_true"), and true_normals() gives those the surface's own normals: the
# torso's (torso_normal) and the root's (_flare_normal, which at the foot is the torso's). Use it on the committed mesh
# of a bag holding the figure's skin: `F.true_normals(b, b.commit())` (custom channels must be RGBA_FLOAT, as the
# kit's are). The plain arm beyond the root keeps its own (a simple tube: they are right already).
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


# The bare skin above a neckline as its own mesh, to be drawn with the same shader taking no shadows (as the head's neck
# is; glass_saint.gd and season_autumn.gd do this their own way). Returns [the rest, the bare skin]. With the head's neck
# shadowless and the body's skin under it not, the two met in a scalloped line round the base of her neck whenever the
# body's own shadow fell on her front (sun behind her), and a head's shadow on the chest filtered into a dither under the
# fill (Dec 9). Bare: `part` (the torso's part number) above 1.897 all round, or in front above the neckline of
# neck_v ([point, half width, shape], as use_open) less `below`, so the two meshes part just under the neckline's band.
static func split_bare(m: ArrayMesh, part: float, neck_v: Array, below := 0.005) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var nl: float = neck_v[0] + (NECK_Y - neck_v[0]) * pow(minf(absf(p.x) / neck_v[1], 1.0), neck_v[2])
		var ok := absf(custom[i * 4 + 3] - part) < 0.5 and (p.y > 1.897 or (p.z > 0.0 and nl - p.y < below))
		bare[i] = 1 if ok else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if bare[a] + bare[b] + bare[c] > 0:
			skin.append_array([a, b, c])
		else:
			keep.append_array([a, b, c])
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


# soft_collar (the women's skins pass true; Ted, Dec 9: "a blurry dark horizontal smudge across the collarbones"): round
# the top of her chest the shading normals are averaged up and down over ~5 cm. The shape is unchanged, but the shading
# no longer shows the ledge where the chest's slope leaves level under the collarbones (1.86 .. 1.9, front facing straight
# out between two up-facing slopes). In sun that ledge read as a dirty band a few cm below the neck. What is left is a
# soft hint of collarbones.
static func _soft_collar_normal(y: float, a: float, bridge: float, n: Vector3) -> Vector3:
	var w := g(y - 1.877, 0.03) * smoothstep(0.0, 0.5, sin(a))
	if w < 0.02:
		return n
	var avg := Vector3.ZERO
	for k in range(-3, 4):
		avg += torso_normal(y + k * 0.008, a, bridge) * g(k, 2.2)
	return n.lerp(avg.normalized(), w).normalized()


static func true_normals(b, m: ArrayMesh, soft_collar := false) -> ArrayMesh:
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
			var angs: Array = e[5]
			for i in list.size():
				for j in n_round:
					var a: float = angs[j]
					var n := torso_normal(list[i], a, bridge)
					if soft_collar:
						n = _soft_collar_normal(list[i], a, bridge, n)
					# just under where the sheath dives into the head's neck (~1.933) the torso takes the neck's own
					# normal, so the two shade alike across the crossing (no ring line round the base of the neck)
					var to_neck := smoothstep(1.905, 1.932, float(list[i]))
					if to_neck > 0.0:
						var p := torso_point(list[i], a, bridge)
						var an := atan2((p.z - neck_zc(list[i])) / 1.05, p.x)
						n = n.lerp(_neck_normal(list[i], an), to_neck).normalized()
					nrm[base + i * n_round + j] = n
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


# A slim hand, palm down (the rest pose), fingers a little curled, the thumb forward.
static func hand(b, side: float) -> void:
	var z0 := K.curve(ARM_ZS, 1.0) + 0.004
	var rings := []
	for i in 7:
		var t := float(i) / 6.0
		var x := lerpf(0.972, 1.082, t)
		var hw := lerpf(0.033, 0.037, smoothstep(0.0, 0.5, t))
		var hh := lerpf(0.0245, 0.0135, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x * side, ARM_Y + sin(a) * hh - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.tube(rings, false)
	for f in 4:
		var z := z0 + lerpf(0.026, -0.025, f / 3.0)
		var len: float = [0.08, 0.09, 0.085, 0.068][f]
		var x0 := 1.072
		var path := K.spline([Vector3(x0 * side, ARM_Y - 0.001, z), Vector3((x0 + len * 0.55) * side, ARM_Y - 0.006, z),
				Vector3((x0 + len) * side, ARM_Y - 0.02, z)], 6)
		var r := 0.0088 if f < 3 else 0.0078
		b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return r * (1.0 - 0.3 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.8, 1.0, t), 2.0) * 0.85, 0.0)))
	var thumb := K.spline([Vector3(0.99 * side, ARM_Y - 0.006, z0 + 0.03), Vector3(1.03 * side, ARM_Y - 0.012, z0 + 0.052),
			Vector3(1.062 * side, ARM_Y - 0.02, z0 + 0.06)], 6)
	b.round_tube(thumb, Vector3.UP, 8, func(t: float) -> float: return 0.0108 * (1.0 - 0.3 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.8, 1.0, t), 2.0) * 0.85, 0.0)))


# ---------------------------------------------------------------- the legs
# [y, radius] (from the floor up): into the foot, a fine ankle, a curved calf, a slim knee, full thighs, inside the hips.
const LEG := [[0.09, 0.033], [0.16, 0.032], [0.21, 0.034], [0.28, 0.041], [0.38, 0.051], [0.47, 0.058], [0.56, 0.055],
		[0.62, 0.057], [0.67, 0.062], [0.75, 0.075], [0.85, 0.089], [0.95, 0.1], [1.05, 0.107], [1.13, 0.103], [1.2, 0.088]]
const LEG_TOP := 1.2
const LEG_BOT := 0.09
const HIP_X := 0.145303
const KNEE := Vector3(0.145303, 0.613806, 0.019722)
const ANKLE := Vector3(0.145303, 0.150525, -0.063673)


static func leg_r(y: float) -> float:
	return K.curve(LEG, y)


# The leg's centre at height y: the bones' line, the thigh's top drawn in toward her middle (so the thighs nearly meet).
static func leg_center(side: float, y: float) -> Vector3:
	var z: float
	if y > KNEE.y:
		z = lerpf(KNEE.z, 0.0, clampf((y - KNEE.y) / (1.181 - KNEE.y), 0.0, 1.0))
	else:
		z = lerpf(ANKLE.z, KNEE.z, clampf((y - ANKLE.y) / (KNEE.y - ANKLE.y), 0.0, 1.0))
	var x := HIP_X - 0.016 * smoothstep(0.72, 1.08, y)
	return Vector3(x * side, y, z)


# A point on (or `d` off) the leg at height y, `a` round it from her front toward her outside.
static func leg_point(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var r := leg_r(y)
	var c := leg_center(side, y)
	var sx := sin(a)
	var cz := cos(a)
	var calf := g(y - 0.47, 0.1)
	var kf := 1.0 - 0.14 * calf + 0.06 * g(y - 0.6, 0.03)          # the kneecap
	var kb := 1.0 + 0.22 * calf - 0.06 * g(y - 0.64, 0.04)           # the calf behind, the back of the knee
	var ko := 1.0 + 0.07 * g(y - 1.04, 0.12)                         # the outer thigh, flowing on from the hip
	var ki := 1.0 - 0.06 * smoothstep(0.85, 0.5, y)                  # the shin's inside flatter
	var rx := r * (ko if sx > 0.0 else ki) + d
	var rz := r * (kf if cz > 0.0 else kb) + d
	var p := c + Vector3(sx * rx * side, 0.0, cz * rz)
	# its top drawn a little inside where the torso wraps it (see shape_lower), on its outer side and behind
	if hug_w(y) > 0.0:
		var u := Vector2(p.x, p.z - K.curve(_col(TORSO, 3), y)).normalized()
		var pw := HUG_PULL * hug_w(y, u.y) * hug_dir(u.y) * maxf(smoothstep(0.0, 0.5, sx), smoothstep(0.0, 0.5, -cz))
		p -= Vector3(sx * side, 0.0, cz) * pw
	return p


# [centre, radius] at height y (what the outfits' old _leg_at gave).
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
	b.tube(rings, caps)


static func leg(b, side: float) -> void:
	leg_tube(b, side, LEG_TOP, LEG_BOT, 0.0, 20, true)


# A foot (or a soft shoe over it), heel to toe, flat on the floor. `d` makes it fuller (a shoe over a stocking).
static func foot(b, side: float, d := 0.0) -> void:
	var x := HIP_X * side
	var path := K.spline([Vector3(x, 0.05, -0.1), Vector3(x, 0.058, -0.04), Vector3(x, 0.046, 0.06), Vector3(x, 0.033, 0.14),
			Vector3(x, 0.026, 0.19)], 14)
	var n := path.size()
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.033 + 0.007 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.02 * smoothstep(0.8, 1.0, t) + d
		var h := lerpf(0.05, 0.022, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t))) + d
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.003))
		var round_end := (1.0 - 0.35 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
		return Vector2(cos(a) * w * round_end, yy), true)


# ---------------------------------------------------------------- the neck (for heads: sara_head.gd builds the same)
static func neck(b, top := 2.04, rings_n := 17, segs := 20) -> void:
	var rings := []
	var ys := []
	for i in rings_n:
		var t := float(i) / (rings_n - 1)
		ys.append(lerpf(1.84, top, t))
	_mark(b, ["n", b.v.size(), ys, segs, 0.0])
	for y: float in ys:
		var ring := []
		for j in segs:
			ring.append(neck_point(y, TAU * j / segs))
		rings.append(ring)
	b.tube(rings, false)


# A point on her head's neck (NECK) at height y, angle a (0 her left, PI / 2 her front).
static func neck_point(y: float, a: float) -> Vector3:
	var r := K.curve(NECK, y)
	return Vector3(cos(a) * r, y, sin(a) * r * 1.05 + neck_zc(y))


# ---------------------------------------------------------------- everything at once
# The bare figure into a bag, skinned by the figure's rule. parts: which to build and each one's part id
# ({"torso": 0.0, "arm": 0.0, "hand": 0.0, "leg": 0.0, "foot": 0.0}; leave a key out to skip that part).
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


# ---------------------------------------------------------------- skin weights
# The shoulder's hand-over, by the angle at the joint between a point and the arm's line: the arm's share is 0 out to
# SHOULDER_CONE.x (the cosine: about 108 degrees, just inside the joint), whole by .y (about 30 degrees). Every point
# on one ray from the joint takes the same share, so the skin, the arm's root over it and clothes over that all turn
# together as the arm moves (a pure turn about the joint keeps each ray straight): layers that lie a few millimetres
# apart at rest never pass through each other. (By x, as before, a point a few millimetres higher took a few per
# cent more arm and the torso under the root came out through it when the arm came down.)
const SHOULDER_CONE := Vector2(-0.31, 0.87)
static var ramp := SHOULDER_CONE      # (a preview tool may try others)


# The figure's one skinning rule, by where a point is at rest (so clothes a little off the skin move with it):
#  - the trunk by height: hips below 1.2 .. 1.33, spine to 1.5 .. 1.64, chest above (the bust rides the chest);
#    the neck (inside r 0.12 of its axis above 1.86) as the neck's own chest/head blend, fading out to the shoulders;
#  - the shoulder: the arm's share by the angle round the joint (SHOULDER_CONE), so the top of the shoulder stays
#    with the chest, the cap over the joint rounds over as the arm comes down, and the root grown out of the torso
#    moves exactly as the torso under it;
#  - down the arm: upper arm, forearm from the elbow, wrist and hand, each a short blend across its joint;
#  - the hips hand over to the thighs below 1.19 (less behind, so the seat stays round as a thigh swings), the knee,
#    ankle and toes likewise; left and right part smoothly across the middle.
static func body_weights(p: Vector3) -> Dictionary:
	var w := {}
	var ax := absf(p.x)
	var sd := "l" if p.x >= 0.0 else "r"
	# the trunk
	var hips := smoothstep(1.33, 1.2, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	# the arm's share
	var arm := 0.0
	if p.y > 1.55:
		var v := Vector3(ax - JOINT.x, p.y - JOINT.y, p.z - JOINT.z)
		var l := v.length()
		if l > 1e-5:
			# (and none at all far down her side: the hips stand about level with the joint's plane)
			arm = smoothstep(ramp.x, ramp.y, v.x / l) * smoothstep(1.55, 1.65, p.y)
	# the legs' share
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
		# the neck: the head's share as the neck's own rule, fading out toward the shoulders
		if p.y > 1.84:
			var rr := Vector2(p.x, (p.z + 0.0024) / 1.05).length()
			var near := 1.0 - smoothstep(0.085, 0.13, rr)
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


# body_weights as a Callable for Bag.use.
static func rule() -> Callable:
	return body_weights


# skirt_weights as a Callable for Bag.use.
static func skirt_rule() -> Callable:
	return skirt_weights


# A long skirt or gown: the trunk's rule at the top, easing onto the nearer thigh lower down (a share of it, so the
# hem swings with the stride without the cloth tearing between the legs). Around the tops of the thighs (1.18-0.95)
# the cloth takes a third of the thigh at once, or a thigh lifted by a stride or the Throw pokes through it.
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
