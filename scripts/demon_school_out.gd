# Outside the demon school (demon_school.gd): the door leaves' and the belfry's boxes (build) and the fine work
# (dress): the sign over the door (horned), the doors (a demon's-head knocker, a letterbox with teeth), every window's
# sashes and bars or boards (two broken right out, and one with its boards torn off), the gutters and downpipes (one
# gutter hanging loose, one pipe gone at the foot), the ridge and hip tiles, the belfry with its cracked bell and
# pitchfork weathervane, the chimney pots, a horned lantern bracket, dead ivy.
extends RefCounted

const P = preload("res://scripts/demon_school_plan.gd")
const K = preload("res://scripts/demon_school_kit.gd")
const DK = preload("res://scripts/door_kit.gd")
const EXTRAS = preload("res://scripts/demon_school_extras.gd")

const CHIMNEY := Vector3(3.9, 7.0, -1.2)   # the chimney's foot (it stands in the attic, up through the right slope)
const BELFRY_Y := 11.75                     # the top of the belfry's base on the ridge
const LANTERN := Vector3(5.25, 1.94, P.HD + 0.42)   # the middle of the lantern's glass (it hangs from a horn; right of
# the sign and its horns and below the board, its curl's top 2.58 under the board's foot 2.62, clear of the door's stones)
const LIGHTS := [[LANTERN, Color(1.0, 0.36, 0.12), 0.9, 4.5]]

const IRON := Color(0.16, 0.15, 0.15)
const BRASS := Color(0.78, 0.58, 0.28)
const BONE := Color(0.86, 0.8, 0.66)
const GREY_WOOD := Color(0.5, 0.45, 0.4, 0.3)   # (alpha under 0.5: weathered grey boards)
const GLASS_COL := Color(0.62, 0.7, 0.6)

static var _paint := Color.BLACK


# ---------------------------------------------------------------- what you bump into

static func build(b, look: int, _HB) -> void:
	# the doors: the front propped open inside, the back shut (their frames and leaves, as drawn)
	DK.collide(b, front_door(look))
	DK.collide(b, back_door(look))
	# the two broken windows' sashes: the bottom rail is what you climb out over
	for side: String in ["front", "right"]:
		var at := wall_at(side)
		for o: Array in P.OPENINGS[side]:
			if o[4] != "broken" and o[4] != "pried":
				continue
			var u: float = o[0]
			var w: float = o[1]
			var y0: float = float(o[2]) + 0.014
			var y1: float = o[3]
			var f := 0.06
			for bx: Array in [[u, y0 + f * 0.75, w, f * 1.5], [u, y1 - f * 0.5, w, f],
					[u - w * 0.5 + f * 0.5, (y0 + y1) * 0.5, f, y1 - y0], [u + w * 0.5 - f * 0.5, (y0 + y1) * 0.5, f, y1 - y0]]:
				var c := wp(at, bx[0], bx[1], 0.03)
				var hw: float = float(bx[2]) * 0.5
				var hh: float = float(bx[3]) * 0.5
				var e := Vector3(hw, hh, 0.025) if int(at[0]) == 0 else Vector3(0.025, hh, hw)
				b.solid(c - e, c + e)
	# the belfry over its base: the stage to under its cornice, then the spire as it is drawn (Dec 13, Ted stuck up
	# here: the old 1.8 m box stood 0.6 m up inside the spire, a ledge nobody could see; the spire is too steep to
	# stand on, so whatever lands on it slides off)
	b.cbox(Vector3(0, BELFRY_Y + 0.54, 0), Vector3(1.4, 1.08, 1.4))
	var spire := ConvexPolygonShape3D.new()
	var s0 := BELFRY_Y + 1.08
	spire.points = PackedVector3Array([Vector3(-0.81, s0, -0.81), Vector3(0.81, s0, -0.81), Vector3(0.81, s0, 0.81),
			Vector3(-0.81, s0, 0.81), Vector3(0, BELFRY_Y + 2.63, 0)])
	b.shapes.append([spire, Transform3D.IDENTITY])


# ---------------------------------------------------------------- helpers

# A wall's place (as demon_school.gd's wall_at): [axis, c, a0, a1, out]
static func wall_at(side: String) -> Array:
	match side:
		"front": return [0, P.HD - P.T * 0.5, -P.HW, P.HW, 1.0]
		"back": return [0, -P.HD + P.T * 0.5, -P.HW, P.HW, -1.0]
		"right": return [1, P.HW - P.T * 0.5, -P.HD + P.T, P.HD - P.T, 1.0]
	return [1, -P.HW + P.T * 0.5, -P.HD + P.T, P.HD - P.T, -1.0]


# A point in a wall's own terms: u along it, y up, d out of its middle toward the street.
static func wp(at: Array, u: float, y: float, d: float) -> Vector3:
	var c: float = at[1] + float(at[4]) * d
	return Vector3(u, y, c) if int(at[0]) == 0 else Vector3(c, y, u)


static func wnorm(at: Array) -> Vector3:
	return Vector3(0, 0, at[4]) if int(at[0]) == 0 else Vector3(at[4], 0, 0)


# A frame on a wall: z out to the street, x along the wall (either way), y up.
static func wxf(at: Array, u: float, y: float, d: float) -> Transform3D:
	return K.facing(wp(at, u, y, d), wnorm(at))


# A box in a wall's terms: its middle (u, y, d), its size along the wall, up, and out.
static func wbox(st: SurfaceTool, at: Array, u: float, y: float, d: float, s: Vector3, col: Color, spin := 0.0) -> void:
	K.box(st, wxf(at, u, y, d) * Transform3D(Basis(Vector3.BACK, spin), Vector3.ZERO), s, col)


# ---------------------------------------------------------------- the fine work

static func dress(k: Dictionary, look: int) -> void:
	_paint = Color(load("res://scripts/demon_school.gd").PAINT[clampi(look, 0, 3)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4113 + look * 7
	_sign(k)
	_front_door(k, look)
	_back_door(k, look, rng)
	for side: String in ["front", "back", "right", "left"]:
		var at := wall_at(side)
		for o: Array in P.OPENINGS[side]:
			match o[4]:
				"glass": _glazed(k, at, o, rng)
				"boards": _boarded(k, at, o, rng)
				"broken": _broken(k, at, o, rng)
				"pried": _pried(k, at, o, rng)
	_roof_tiles(k)
	_gutters(k)
	_belfry(k, rng)
	_chimney_pots(k)
	_lantern(k)
	_ivy(k, rng)


# ---- the sign over the front door: "Pandemonium Prep" (the picture), on iron brackets, a ram's horn curling out of
# each top corner (Ted, Dec 9, note 16646: the old horns stood up into the stone band and didn't sit on the board).
# The board hangs 2.96 m up (its top 3.30), the band's underside is 3.45: every horn stays under 3.42 and in front of
# nothing but brick, its root a bone burr clamped over the board's corner.

const SIGN_Y := 2.96
const SIGN_HALF := Vector2(1.25, 0.34)


static func _sign(k: Dictionary) -> void:
	var at := wall_at("front")
	var u: float = P.OPENINGS["front"][0][0]
	var y := SIGN_Y
	var xf := wxf(at, u, y, P.T * 0.5 + 0.1)
	K.bevel_box(K.s(k, "wood"), xf, Vector3(SIGN_HALF.x * 2.0, SIGN_HALF.y * 2.0, 0.05), 0.012, Color(0.16, 0.1, 0.08))
	K.card(K.s(k, "sign"), xf * Transform3D(Basis(), Vector3(0, 0, 0.0262)), 2.44, 0.61, Color.WHITE)
	var bone := K.s(k, "bone")
	for sx: float in [-1.0, 1.0]:
		wbox(K.s(k, "iron"), at, u + sx * 0.95, y + 0.2, P.T * 0.5 + 0.035, Vector3(0.04, 0.03, 0.09), IRON)
		wbox(K.s(k, "iron"), at, u + sx * 0.95, y - 0.2, P.T * 0.5 + 0.035, Vector3(0.04, 0.03, 0.09), IRON)
		# the horn: out of the board's top edge near the corner, up and outward, over and down round a ram's curl
		# beside the board's end, the tip turned back toward the sign (x along the board, y up, z out of its face)
		var path := [Vector2(1.12, 0.315), Vector2(1.17, 0.36), Vector2(1.235, 0.392), Vector2(1.31, 0.41), Vector2(1.38, 0.405),
				Vector2(1.435, 0.38), Vector2(1.475, 0.338), Vector2(1.49, 0.287), Vector2(1.478, 0.24), Vector2(1.448, 0.208),
				Vector2(1.41, 0.198), Vector2(1.378, 0.212), Vector2(1.362, 0.24)]
		var pts := []
		var radii := []
		for j in path.size():
			var t := float(j) / (path.size() - 1)
			var p2: Vector2 = path[j]
			pts.append(xf * Vector3(sx * p2.x, p2.y, 0.004 + t * 0.03))
			# a horn's growth rings: a little fatter every other step, all of it tapering to the point
			radii.append(lerpf(0.048, 0.003, pow(t, 1.2)) * (1.0 if j % 2 == 0 else 0.94))
		K.tube(bone, pts, radii, BONE, 9)
		# its root: a rough burr gripping the board's corner from both faces
		K.ball(bone, xf * Transform3D(Basis(Vector3.BACK, sx * -0.5), Vector3(sx * 1.125, 0.322, 0.0)), Vector3(0.062, 0.04, 0.05), BONE * 0.9, 5, 10)


# ---- the doors (DoorKit: the same spec in build() and dress(); Ted, Dec 7, note 2)
# The front door: a six-panel leaf hung on three brass butts on the right-hand jamb, propped right back against the
# wall inside; its lining frame sits in the brick opening, set back from the street face in a reveal, with a casing
# on the plaster inside. The back door: ledged and braced boards on a heavy frame, strap hinges on pintles, a
# Suffolk latch; shut, chained to its frame and nailed over outside.

const LINING := 0.006     # the plaster's face stands this far in front of the brick inside
const REVEAL := 0.06      # the frames stand this far back from the street face

const FRONT_MATS := {"leaf": "dk_paint", "frame": "dk_paint", "iron": "dk_iron", "brass": "dk_brass", "glass": "glass"}
const BACK_MATS := {"leaf": "dk_wood", "frame": "dk_wood", "iron": "dk_iron", "brass": "dk_brass", "glass": "glass"}


static func front_door(look: int) -> Dictionary:
	var o: Array = P.OPENINGS["front"][0]
	var paint := Color(load("res://scripts/demon_school.gd").PAINT[clampi(look, 0, 3)])
	return DK.make({"at": Vector3(o[0], P.FLOOR, P.HD - P.T * 0.5), "along": Vector3.RIGHT, "out": Vector3.BACK,
			"w": o[1], "h": P.DOOR_TOP - P.FLOOR, "wall": P.T, "z_in": -P.T * 0.5 - LINING, "z_out": P.T * 0.5 - REVEAL,
			"style": "panel", "panels": 6, "exterior": true, "hinge": 1.0, "swing": -1.0, "open": -1.0, "casing_out": [],
			"col": paint, "frame_col": paint.darkened(0.12), "metal": DK.BRASS, "mats": FRONT_MATS})


static func back_door(_look: int) -> Dictionary:
	var o: Array = P.OPENINGS["back"][0]
	return DK.make({"at": Vector3(o[0], P.FLOOR, -P.HD + P.T * 0.5), "along": Vector3.RIGHT, "out": Vector3.FORWARD,
			"w": o[1], "h": P.DOOR_TOP - P.FLOOR, "wall": P.T, "z_in": -P.T * 0.5 - LINING, "z_out": P.T * 0.5 - REVEAL,
			"style": "plank", "hinge": -1.0, "swing": -1.0, "open": 0.0,
			"col": GREY_WOOD, "frame_col": Color(0.36, 0.3, 0.25, 0.3), "metal": IRON, "mats": BACK_MATS})


# The doors' frames in the wall's terms for the bands that end in them: [u, half width, top] on the inside face.
static func door_cuts(look: int) -> Dictionary:
	var res := {}
	for pr: Array in [["front", front_door(look)], ["back", back_door(look)]]:
		var d: Dictionary = pr[1]
		var c: Array = DK.cut(d, -1)
		res[pr[0]] = [(d["at"] as Vector3).x, c[0], P.FLOOR + float(c[1])]
	return res


# A frame on a leaf's street face (the face away from its swing): x across, y up from the leaf's foot, z out of it.
static func _street_face(d: Dictionary, lf: Dictionary, a: float) -> Transform3D:
	var n := -(lf["rd"] as Vector3)
	return Transform3D(Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n), DK._lp(lf, a, 0.0, d["RB"]))


static func _front_door(k: Dictionary, look: int) -> void:
	var d := front_door(look)
	DK.draw(k, d)
	var lf: Dictionary = (d["L"] as Array)[0]
	var mid := (float(d["A0"]) + float(d["A1"])) * 0.5
	var face := _street_face(d, lf, mid)
	var brass := K.s(k, "brass")
	# the knocker on the frieze rail and the muntin, the letterbox in the lock rail (DoorKit's six-panel layout)
	var yl := float(d["knob_h"]) - float(d["bottom"])
	var fy := lerpf(yl + 0.09, float(d["lh"]) - 0.115, 0.62)
	_knocker(k, face * Transform3D(Basis(), Vector3(0, fy, 0)))
	_letterbox(k, face * Transform3D(Basis(), Vector3(0, yl, 0)))
	# ...and its hood on the inside face
	var inner := Transform3D(face.basis.rotated(Vector3.UP, PI), DK._lp(lf, mid, 0.0, d["RS"]))
	K.box(brass, inner * Transform3D(Basis(), Vector3(0, yl, 0.012)), Vector3(0.27, 0.07, 0.024), BRASS * 0.85)


# The knocker (Ted, Dec 9, note 16005: "the demon/horns knocker needs another look... refine that whole setup"):
# a pointed back plate of black iron screwed over the frieze rail and the muntin; on it a brass demon's head (brow
# knitted over two ember eyes, a muzzle, pointed ears, horns sweeping out and curling in); the ring hangs from its
# jaw, passing behind its fangs, and rests on a brass stud near the plate's point, which is what it strikes.
# xf: the leaf's street face at the frieze rail's middle (x across, y up, z out of the face; the muntin is 1 mm in).
static func _knocker(k: Dictionary, xf: Transform3D) -> void:
	var brass := K.s(k, "brass")
	var iron := K.s(k, "iron")
	var bone := K.s(k, "bone")
	var plate := PackedVector2Array([Vector2(0, 0.088), Vector2(0.018, 0.078), Vector2(0.034, 0.058), Vector2(0.044, 0.03),
			Vector2(0.044, -0.12), Vector2(0.03, -0.16), Vector2(0, -0.195), Vector2(-0.03, -0.16), Vector2(-0.044, -0.12),
			Vector2(-0.044, 0.03), Vector2(-0.034, 0.058), Vector2(-0.018, 0.078)])
	K.prism(iron, plate, 0.007, xf * Transform3D(Basis(), Vector3(0, 0, 0.0025)), IRON * 1.2)
	for sp: Vector2 in [Vector2(0, 0.068), Vector2(0, -0.178)]:
		K.ball(brass, xf * Transform3D(Basis(), Vector3(sp.x, sp.y, 0.006)), Vector3(0.006, 0.006, 0.003), BRASS, 3, 6)
	# the head: a skull-like egg pressed flat, the muzzle and jaw below it
	K.ball(brass, xf * Transform3D(Basis(), Vector3(0, 0.006, 0.02)), Vector3(0.034, 0.04, 0.021), BRASS, 6, 12)
	K.ball(brass, xf * Transform3D(Basis(), Vector3(0, -0.016, 0.034)), Vector3(0.021, 0.017, 0.013), BRASS, 5, 10)
	K.ball(brass, xf * Transform3D(Basis(), Vector3(0, -0.034, 0.027)), Vector3(0.019, 0.011, 0.013), BRASS * 0.95, 4, 10)
	# the brow, knitted down to a point between the eyes, and the eyes under it (embers)
	K.tube(brass, [xf * Vector3(-0.031, 0.024, 0.03), xf * Vector3(-0.014, 0.016, 0.039), xf * Vector3(0, 0.009, 0.042),
			xf * Vector3(0.014, 0.016, 0.039), xf * Vector3(0.031, 0.024, 0.03)], [0.004, 0.0065, 0.006, 0.0065, 0.004], BRASS, 6)
	for sx: float in [-1.0, 1.0]:
		K.ball(K.s(k, "glow"), xf * Transform3D(Basis(), Vector3(sx * 0.0135, 0.004, 0.0385)), Vector3(0.0065, 0.0048, 0.004), Color(1.0, 0.25, 0.05, 0.55), 3, 8)
		# pointed ears, laid back
		K.tube(brass, [xf * Vector3(sx * 0.026, 0.006, 0.022), xf * Vector3(sx * 0.045, 0.014, 0.018), xf * Vector3(sx * 0.058, 0.024, 0.014)], [0.008, 0.005, 0.0008], BRASS, 6)
		# horns: rooted in the crown, out and up, the points curling in over the head
		var hp := [Vector3(sx * 0.016, 0.03, 0.024), Vector3(sx * 0.03, 0.046, 0.026), Vector3(sx * 0.046, 0.066, 0.028),
				Vector3(sx * 0.054, 0.09, 0.029), Vector3(sx * 0.05, 0.112, 0.03), Vector3(sx * 0.038, 0.126, 0.03), Vector3(sx * 0.025, 0.13, 0.03)]
		var hpts := []
		for p: Vector3 in hp:
			hpts.append(xf * p)
		K.tube(brass, hpts, [0.0105, 0.0095, 0.0085, 0.0068, 0.005, 0.003, 0.0006], BRASS * 0.92, 8)
		# fangs over the lower jaw
		K.tube(bone, [xf * Vector3(sx * 0.009, -0.022, 0.042), xf * Vector3(sx * 0.0085, -0.034, 0.043), xf * Vector3(sx * 0.0075, -0.046, 0.041)], [0.0035, 0.0025, 0.0004], BONE, 6)
	# the ring: from inside the jaw (behind the fangs) down to the stud, tilted so its foot lies on it
	var top := Vector3(0, -0.032, 0.036)
	var foot := Vector3(0, -0.156, 0.013)
	var c := (top + foot) * 0.5
	var r := top.distance_to(foot) * 0.5
	var v := (top - foot).normalized()
	var ring := []
	var radii := []
	for j in 17:
		var a := TAU * j / 16.0
		ring.append(xf * (c + Vector3.RIGHT * sin(a) * r * 0.92 + v * cos(a) * r))
		radii.append(0.0062 + 0.0018 * (1.0 - cos(a)) * 0.5)   # (heavier at the foot)
	K.tube(brass, ring, radii, BRASS, 6, false)
	K.ball(brass, xf * Transform3D(Basis(), Vector3(0, -0.158, 0.0)), Vector3(0.013, 0.013, 0.009), BRASS, 4, 10)


# The letterbox (note 16005: "the mailslot needs something adjusted to make it evil"): a mouth. A black iron plate
# cut to a pair of lips, the lips themselves raised in brass, the slot a dark gape with fangs down from the top and
# teeth up from the bottom, and a snake's forked tongue that flickers out of it now and then. xf: the street face at
# the lock rail's middle.
static func _letterbox(k: Dictionary, xf: Transform3D) -> void:
	var brass := K.s(k, "brass")
	var bone := K.s(k, "bone")
	var hw := 0.15
	var n := 14
	var up_y := func(x: float) -> float:
		var t := clampf(x / hw, -1.0, 1.0)
		return 0.042 * pow(1.0 - t * t, 0.6) - 0.009 * exp(-pow(x / 0.022, 2.0))
	var lo_y := func(x: float) -> float:
		var t := clampf(x / hw, -1.0, 1.0)
		return -0.046 * pow(1.0 - t * t, 0.7)
	var outer := PackedVector2Array()
	var upper := []
	var lower := []
	var mouth := PackedVector2Array()
	for j in n + 1:
		var x := lerpf(-hw, hw, float(j) / n)
		outer.append(Vector2(x, up_y.call(x) + (0.012 if absf(x) < hw - 0.001 else 0.0)))
		upper.append(xf * Vector3(x, up_y.call(x), 0.0085))
		mouth.append(Vector2(x * 0.86, up_y.call(x) * 0.5))
	for j in range(n, -1, -1):
		var x := lerpf(-hw, hw, float(j) / n)
		lower.append(xf * Vector3(x, lo_y.call(x), 0.0085))
		if j > 0 and j < n:
			outer.append(Vector2(x, lo_y.call(x) - 0.012))
			mouth.append(Vector2(x * 0.86, lo_y.call(x) * 0.5))
	K.prism(K.s(k, "iron"), outer, 0.008, xf * Transform3D(Basis(), Vector3(0, 0, 0.003)), IRON * 1.2)
	# (the gape a thin closed plate, its back sunk in the iron: a flat one's edge was open to see behind)
	K.prism(K.s(k, "paint"), mouth, 0.0008, xf * Transform3D(Basis(), Vector3(0, 0, 0.0071)), Color(0.03, 0.01, 0.01))
	var lr := []
	for j in n + 1:
		var t := absf(float(j) / n * 2.0 - 1.0)
		lr.append(lerpf(0.0072, 0.0025, t * t))
	K.tube(brass, upper, lr, BRASS, 6)
	K.tube(brass, lower, lr, BRASS * 0.95, 6)
	# teeth: two fangs and four small down from the top, five up from the bottom
	for tx: float in [-0.075, -0.045, -0.018, 0.018, 0.045, 0.075]:
		var big := absf(tx) > 0.04 and absf(tx) < 0.05
		var y0: float = up_y.call(tx / 0.86) * 0.5 + 0.004
		var y1: float = y0 - (0.028 if big else 0.013)
		K.tube(bone, [xf * Vector3(tx, y0, 0.0088), xf * Vector3(tx * 0.99, (y0 + y1) * 0.5, 0.0095), xf * Vector3(tx * 0.98, y1, 0.009)], [0.0048 if big else 0.0036, 0.0032 if big else 0.0024, 0.0004], BONE, 6)
	for tx: float in [-0.09, -0.06, -0.03, 0.06, 0.09]:
		var y0: float = lo_y.call(tx / 0.86) * 0.5 - 0.004
		var y1: float = y0 + 0.011
		K.tube(bone, [xf * Vector3(tx, y0, 0.0088), xf * Vector3(tx, y1, 0.009)], [0.0034, 0.0004], BONE * 0.94, 6)
	# the tongue (Ted, Dec 10, T8): no longer lolling over the lip for good; a snake's forked tongue that darts out of
	# the gape now and then, flickers and slips back in (demon_school_extras.gd: built straight out, moved by its shader)
	EXTRAS.tongue(K.s(k, "xs_tongue"), xf, Vector3(0.0, -0.004, 0.006))


static func _back_door(k: Dictionary, look: int, rng: RandomNumberGenerator) -> void:
	var d := back_door(look)
	DK.draw(k, d)
	var at := wall_at("back")
	var o: Array = P.OPENINGS["back"][0]
	var u: float = o[0]
	var w: float = o[1]
	var lf: Dictionary = (d["L"] as Array)[0]
	var iron := K.s(k, "iron")
	# a chain from the latch's grip to a staple in the latch post's face, padlocked
	var yy := clampf(float(d["knob_h"]) - float(d["bottom"]), 0.3, float(d["lh"]) - 0.15)
	var grip := DK._lp(lf, float(d["A1"]) - 0.09, yy, float(d["RB"]) - 0.03)
	var xl := -float(lf["hs"]) * (w * 0.5 - float(d["jamb"]) * 0.45)
	var zf: float = d["zfo"]
	var by := float(d["bottom"]) + yy
	var staple := DK._dp(d, Vector3(xl, by - 0.05, zf + 0.022))
	K.box(iron, Transform3D(Basis(), DK._dp(d, Vector3(xl, by - 0.05, zf + 0.002))) * Transform3D(Basis(), Vector3.ZERO), Vector3(0.05, 0.08, 0.004), IRON)
	K.tube(iron, [DK._dp(d, Vector3(xl - 0.014, by - 0.05, zf)), DK._dp(d, Vector3(xl - 0.014, by - 0.05, zf + 0.026)), DK._dp(d, Vector3(xl + 0.014, by - 0.05, zf + 0.026)), DK._dp(d, Vector3(xl + 0.014, by - 0.05, zf))], 0.005, IRON * 1.3, 5)
	var chain := []
	for j in 8:
		var t := j / 7.0
		chain.append(grip.lerp(staple, t) - Vector3(0, sin(t * PI) * 0.07, 0))
	for j in chain.size() - 1:
		var a: Vector3 = chain[j]
		var b: Vector3 = chain[j + 1]
		var dd := b - a
		var xf := K.along((a + b) * 0.5, dd) * Transform3D(Basis(Vector3.UP, PI * 0.5 * (j % 2)), Vector3.ZERO)
		K.box(iron, xf, Vector3(0.026, dd.length() * 1.05, 0.007), IRON * 1.3)
	var lock := Transform3D(Basis(Vector3.UP, PI), staple + Vector3(0, -0.075, 0.0))
	K.bevel_box(K.s(k, "brass"), lock, Vector3(0.08, 0.09, 0.03), 0.007, BRASS * 0.8)
	var shackle := []
	for j in 9:
		var a := PI * j / 8.0
		shackle.append(lock * Vector3(cos(a) * 0.026, 0.045 + sin(a) * 0.035, 0))
	K.tube(iron, shackle, 0.006, IRON * 1.4, 6)
	# two planks nailed across the whole doorway, over the jamb stones
	for j in 2:
		var dz := 0.185 + j * 0.026
		var tilt := 0.1 if j == 0 else -0.08
		var c := GREY_WOOD * rng.randf_range(0.8, 0.95)
		c.a = GREY_WOOD.a
		var y := P.FLOOR + 1.45 + j * 0.28
		var len := w + 0.75
		wbox(K.s(k, "wood"), at, u, y, dz, Vector3(len, 0.16, 0.024), c, tilt)
		for sx: float in [-1.0, 1.0]:
			var nx := wxf(at, u, y, dz) * Transform3D(Basis(Vector3.BACK, tilt), Vector3(sx * (len * 0.5 - 0.07), 0, 0.013))
			for ny: float in [-0.045, 0.045]:
				K.disc(iron, nx * Transform3D(Basis(), Vector3(0, ny, 0.0008)), 0.008, 5, IRON)


# ---- windows

static func _sash(k: Dictionary, at: Array, o: Array, d: float, broken := false) -> void:
	# a painted frame round the opening at depth d (glass plane), with glazing bars unless it's broken out
	var u: float = o[0]
	var w: float = o[1]
	var y0: float = float(o[2]) + 0.014
	var y1: float = o[3]
	var st := K.s(k, "paint")
	var c := _paint * 0.9
	c.a = 1.0
	var f := 0.06
	wbox(st, at, u, y0 + f * 0.75, d, Vector3(w - 0.004, f * 1.5, 0.05), c)
	wbox(st, at, u, y1 - f * 0.5, d, Vector3(w - 0.004, f, 0.05), c)
	for sx: float in [-1.0, 1.0]:
		wbox(st, at, u + sx * (w * 0.5 - f * 0.5), (y0 + y1) * 0.5, d + 0.002, Vector3(f, y1 - y0 - 0.004, 0.046), c)
	if broken:
		# the glazing bars snapped off: stubs left at the top rail
		wbox(st, at, u - 0.02, y1 - f - 0.04, d, Vector3(0.025, 0.08, 0.03), c, 0.25)
		wbox(st, at, u - w * 0.5 + f + 0.035, (y0 + y1) * 0.5, d, Vector3(0.07, 0.025, 0.03), c, -0.15)
		return
	var ym := (y0 + y1) * 0.5
	wbox(st, at, u, ym, d + 0.012, Vector3(w - f * 2.0 - 0.004, 0.045, 0.03), c)
	for yy: float in [(y0 + ym) * 0.5, (ym + y1) * 0.5]:
		wbox(st, at, u, yy, d, Vector3(w - f * 2.0 - 0.006, 0.022, 0.028), c)
	wbox(st, at, u, (y0 + ym) * 0.5, d - 0.001, Vector3(0.022, ym - y0 - 0.01, 0.026), c)
	wbox(st, at, u, (ym + y1) * 0.5, d - 0.001, Vector3(0.022, y1 - ym - 0.01, 0.026), c)


static func _glazed(k: Dictionary, at: Array, o: Array, rng: RandomNumberGenerator) -> void:
	_sash(k, at, o, 0.03)
	var u: float = o[0]
	var w: float = o[1]
	var y0: float = float(o[2]) + 0.012
	var y1: float = o[3]
	var iron := K.s(k, "iron")
	var n := maxi(5, roundi(w / 0.17))
	var bent := rng.randi_range(1, n - 2)
	for j in n:
		var x := u - w * 0.5 + w * (j + 0.5) / n
		var pts := [wp(at, x, y0 - 0.02, 0.095), wp(at, x, y1 + 0.02, 0.095)]
		if j == bent:
			var mid := y0 + (y1 - y0) * rng.randf_range(0.35, 0.6)
			pts = [wp(at, x, y0 - 0.02, 0.095), wp(at, x, mid - 0.2, 0.1), wp(at, x + 0.03, mid, 0.13), wp(at, x, mid + 0.2, 0.1), wp(at, x, y1 + 0.02, 0.095)]
		K.tube(iron, pts, 0.013, IRON, 5, false)
	for t: float in [0.3, 0.72]:
		wbox(iron, at, u, y0 + (y1 - y0) * t, 0.095, Vector3(w + 0.02, 0.045, 0.014), IRON * 1.2)


static func _boarded(k: Dictionary, at: Array, o: Array, rng: RandomNumberGenerator) -> void:
	var u: float = o[0]
	var w: float = o[1]
	var y0: float = o[2]
	var y1: float = o[3]
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var y := y0 + 0.02
	var j := 0
	while y < y1 - 0.08:
		var bh := rng.randf_range(0.17, 0.25)
		var tilt := rng.randf_range(-0.07, 0.07)
		var d := P.T * 0.5 + 0.014 + (j % 2) * 0.026
		var c := GREY_WOOD * rng.randf_range(0.8, 1.1)
		c.a = GREY_WOOD.a
		var len := w + rng.randf_range(0.18, 0.35)
		var cu := u + rng.randf_range(-0.06, 0.06)
		wbox(wood, at, cu, y + bh * 0.5, d, Vector3(len, bh, 0.024), c, tilt)
		for sx: float in [-1.0, 1.0]:
			var nx := wxf(at, cu, y + bh * 0.5, d) * Transform3D(Basis(Vector3.BACK, tilt), Vector3(sx * (len * 0.5 - 0.06), 0, 0.013))
			for ny: float in [-0.05, 0.05]:
				K.disc(iron, nx * Transform3D(Basis(), Vector3(0, ny, 0.0008)), 0.008, 5, IRON)
		y += bh + rng.randf_range(0.03, 0.09)
		j += 1
	# and one across the lot, in front
	var dy := y1 - y0
	var ang := atan2(dy, w) * (1.0 if rng.randf() < 0.5 else -1.0)
	wbox(wood, at, u, (y0 + y1) * 0.5, P.T * 0.5 + 0.075, Vector3(Vector2(w, dy).length() + 0.1, 0.2, 0.024), GREY_WOOD * 0.75, ang)


static func _broken(k: Dictionary, at: Array, o: Array, rng: RandomNumberGenerator) -> void:
	_sash(k, at, o, 0.03, true)
	var u: float = o[0]
	var w: float = o[1]
	var y0: float = float(o[2]) + 0.014 + 0.09
	var y1: float = float(o[3]) - 0.06
	var f := 0.06
	var ua := u - w * 0.5 + f
	var ub := u + w * 0.5 - f
	var glass := K.s(k, "glass")
	var c := GLASS_COL.srgb_to_linear()
	var nrm := wnorm(at)
	# jagged teeth left round the frame: deepest at the top, the foot nearly cleared (someone climbed out over it)
	var edges := [[Vector2(ua, y1), Vector2(ub, y1), 0.09], [Vector2(ub, y0), Vector2(ua, y0), 0.035], [Vector2(ua, y0), Vector2(ua, y1), 0.06], [Vector2(ub, y1), Vector2(ub, y0), 0.06]]
	for e: Array in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var deep: float = e[2]
		var along := (b - a)
		var inward := Vector2(-along.y, along.x).normalized()
		var mid := Vector2((ua + ub) * 0.5, (y0 + y1) * 0.5)
		if inward.dot(mid - a) < 0.0:
			inward = -inward
		var pts := PackedVector2Array([a])
		var t := 0.0
		while t < 1.0:
			t = minf(1.0, t + rng.randf_range(0.04, 0.12) / along.length())
			var p := a + along * t
			if t < 1.0:
				var depth := deep * pow(rng.randf(), 1.6)
				pts.append(p + inward * depth + along.normalized() * rng.randf_range(-0.01, 0.01))
				pts.append(a + along * minf(1.0, t + 0.015 / along.length()) + inward * 0.004)
		pts.append(b)
		var w3 := PackedVector3Array()
		for p in pts:
			w3.append(wp(at, p.x, p.y, 0.03))
		var idx := Geometry2D.triangulate_polygon(pts)
		for q in range(0, idx.size(), 3):
			var p0 := w3[idx[q]]
			var p1 := w3[idx[q + 1]]
			var p2 := w3[idx[q + 2]]
			K.tri(glass, p0, p1, p2, nrm, c, Vector2(p0.x + p0.z, p0.y), Vector2(p1.x + p1.z, p1.y), Vector2(p2.x + p2.z, p2.y))
			K.tri(glass, p0, p1, p2, -nrm, c, Vector2(p0.x + p0.z, p0.y), Vector2(p1.x + p1.z, p1.y), Vector2(p2.x + p2.z, p2.y))
	# what fell: shards on the sill and on the floor inside
	var floor_y := P.FLOOR if float(o[2]) < P.F2 else P.F2
	for j in 9:
		var p: Vector3
		if j < 3:
			p = wp(at, rng.randf_range(ua, ub), float(o[2]) + 0.017, rng.randf_range(-0.08, 0.15))
		else:
			p = wp(at, rng.randf_range(ua - 0.3, ub + 0.3), floor_y + 0.002, -P.T * 0.5 - rng.randf_range(0.08, 0.9))
		var r := rng.randf_range(0.02, 0.06)
		var a := rng.randf() * TAU
		var p0 := p + Vector3(cos(a), 0, sin(a)) * r
		var p1 := p + Vector3(cos(a + 2.3), 0, sin(a + 2.3)) * r * rng.randf_range(0.5, 1.0)
		var p2 := p + Vector3(cos(a + 4.1), 0, sin(a + 4.1)) * r * rng.randf_range(0.4, 0.9)
		K.tri(glass, p0, p1, p2, Vector3.UP, c, Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), Vector2(p2.x, p2.z))


# A window someone got out of (Ted, Dec 9, note 19662: "Please open this window for ingress/egress"): it was boarded,
# the boards are torn off. The glass is broken out as in _broken (whose sill rail is what you climb over); one board
# still hangs by a single nail beside the opening, another lies on the ground under it, and bent nails stick out of
# the brick down both sides where the rest were.
static func _pried(k: Dictionary, at: Array, o: Array, rng: RandomNumberGenerator) -> void:
	_broken(k, at, o, rng)
	var u: float = o[0]
	var w: float = o[1]
	var y0: float = o[2]
	var y1: float = o[3]
	var wood := K.s(k, "wood")
	var iron := K.s(k, "iron")
	var nrm := wnorm(at)
	var uv := Vector3.RIGHT if int(at[0]) == 0 else Vector3.BACK
	var board := func(c: Vector3, dir: Vector3) -> Transform3D:
		var bx := dir.normalized()
		var bz := nrm if absf(bx.dot(nrm)) < 0.5 else Vector3.UP
		var by := bz.cross(bx).normalized()
		return Transform3D(Basis(bx, by, bx.cross(by)), c)
	var c := GREY_WOOD * 0.9
	c.a = GREY_WOOD.a
	# the hanging one: nailed through its top end beside the opening, swung down past upright, away from the opening
	var nail := wp(at, u - w * 0.5 - 0.24, y1 - 0.15, P.T * 0.5 + 0.014)
	var tilt := 0.14
	var dir := uv * -sin(tilt) + Vector3.DOWN * cos(tilt)
	var len := 1.45
	var bxf: Transform3D = board.call(nail + dir * (len * 0.5 - 0.07), dir)
	K.box(wood, bxf, Vector3(len, 0.19, 0.024), c)
	K.disc(iron, Transform3D(bxf.basis, nail + nrm * 0.0125), 0.009, 6, IRON)
	# the one on the ground below, a nail standing up out of it
	var gp := wp(at, u + 0.35, 0.012, P.T * 0.5 + 0.62)
	var gd := (uv * cos(0.35) + nrm * sin(0.35))
	var gxf := Transform3D(Basis(gd, Vector3.UP, gd.cross(Vector3.UP)), gp)
	K.box(wood, gxf, Vector3(1.55, 0.024, 0.2), c * 0.95)
	for gx: float in [-0.7, 0.71]:
		var p := gxf * Vector3(gx, 0.012, 0.03)
		K.tube(iron, [p - Vector3(0, 0.004, 0), p + Vector3(0, 0.03, 0), p + Vector3(0, 0.042, 0) + gd * 0.012], [0.0035, 0.003, 0.002], IRON * 1.3, 4)
	# bent nails left in the brick down both sides of the opening
	for side: float in [-1.0, 1.0]:
		for j in 4:
			var yy := lerpf(y0 + 0.25, y1 - 0.25, j / 3.0) + rng.randf_range(-0.06, 0.06)
			if side < 0.0 and yy > y1 - 0.5:
				continue   # (the hanging board covers that one)
			var p := wp(at, u + side * (w * 0.5 + rng.randf_range(0.07, 0.11)), yy, P.T * 0.5)
			var bend := Vector3.DOWN * 0.01 + uv * rng.randf_range(-0.01, 0.01)
			K.tube(iron, [p - nrm * 0.004, p + nrm * 0.022, p + nrm * 0.03 + bend], [0.0035, 0.003, 0.002], IRON * 1.3, 4)


# ---- the roof's ridge and hip tiles, the gutters, the downpipes

static func _corners() -> Array:
	var xo := P.HW + P.OH
	var zo := P.HD + P.OH
	var ye := P.H - P.OH * P.PITCH
	return [Vector3(-xo, ye, zo), Vector3(xo, ye, zo), Vector3(xo, ye, -zo), Vector3(-xo, ye, -zo)]


static func _roof_tiles(k: Dictionary) -> void:
	var e := _corners()
	var yr := P.H + P.HD * P.PITCH + P.RT + 0.035
	var rx := P.HW - P.HD
	var up := Vector3.UP * (P.RT + 0.035)
	var r0 := Vector3(-rx, yr, 0)
	var r1 := Vector3(rx, yr, 0)
	var st := K.s(k, "paint")
	var tile := Color(0.24, 0.13, 0.11)
	K.tube(st, [r0 + Vector3(-0.08, 0, 0), r1 + Vector3(0.08, 0, 0)], 0.075, tile, 8)
	for pr: Array in [[e[0] + up, r0], [e[3] + up, r0], [e[1] + up, r1], [e[2] + up, r1]]:
		var a: Vector3 = pr[0]
		var b: Vector3 = pr[1]
		# the hip tiles a course at a time, each lapping the one below
		var n := 7
		for j in n:
			var p0 := a.lerp(b, float(j) / n)
			var p1 := a.lerp(b, float(j + 1) / n + 0.02)
			K.tube(st, [p0, p1], [0.08, 0.07], tile * (0.85 + 0.15 * ((j * 7) % 3) / 2.0), 6, 1 if j < n - 1 else true)   # (its narrow end is inside the next one)
	# the hip irons at the eaves (little curled horns)
	for c: Vector3 in e:
		var out := Vector3(signf(c.x), 0, signf(c.z)).normalized()
		var p := c + up + Vector3(0, 0.02, 0)
		K.tube(K.s(k, "iron"), [p, p + out * 0.12 + Vector3(0, 0.05, 0), p + out * 0.16 + Vector3(0, 0.14, 0), p + out * 0.12 + Vector3(0, 0.2, 0)], [0.02, 0.016, 0.01, 0.002], IRON, 6)


static func _gutters(k: Dictionary) -> void:
	var e := _corners()
	var iron := K.s(k, "iron")
	var gc := Color(0.2, 0.19, 0.18)
	var y: float = (e[0] as Vector3).y - 0.02
	var off := 0.075
	# along the front, sagging and loose at its right end; whole along the others
	var xo := P.HW + P.OH
	var zo := P.HD + P.OH
	K.tube(iron, [Vector3(-xo - 0.02, y, zo + off), Vector3(2.4, y - 0.02, zo + off), Vector3(4.2, y - 0.08, zo + off + 0.01), Vector3(5.6, y - 0.25, zo + off + 0.05), Vector3(6.35, y - 0.55, zo + off + 0.1)], 0.06, gc, 7)
	K.tube(iron, [Vector3(-xo - off, y, zo + 0.02), Vector3(-xo - off, y, -zo - 0.02)], 0.06, gc, 7)
	K.tube(iron, [Vector3(xo + off, y, -zo - 0.02), Vector3(xo + off, y, zo - 0.3)], 0.06, gc, 7)
	K.tube(iron, [Vector3(xo + 0.02, y, -zo - off), Vector3(-xo - 0.02, y, -zo - off)], 0.06, gc, 7)
	# brackets every metre or so (the loose run has lost its last two)
	for x in range(-6, 6, 2):
		if x >= 4:
			continue
		K.box(iron, Transform3D(Basis(), Vector3(x + 0.3, y - 0.035 - (0.02 if x > 2 else 0.0), zo + off * 0.5)), Vector3(0.025, 0.015, off + 0.04), IRON)
		K.box(iron, Transform3D(Basis(), Vector3(x + 0.3, y - 0.035, -zo - off * 0.5)), Vector3(0.025, 0.015, off + 0.04), IRON)
	for z in range(-5, 5, 2):
		K.box(iron, Transform3D(Basis(), Vector3(-xo - off * 0.5, y - 0.035, z + 0.4)), Vector3(off + 0.04, 0.015, 0.025), IRON)
		K.box(iron, Transform3D(Basis(), Vector3(xo + off * 0.5, y - 0.035, z + 0.4)), Vector3(off + 0.04, 0.015, 0.025), IRON)
	# the downpipes: the back one whole, the front one broken off a storey up (its lower length on the ground)
	for zs: float in [-1.0, 1.0]:
		var z := zs * (P.HD - 0.12)
		var x := -P.HW - 0.075
		var foot := 0.75 if zs < 0.0 else 2.2
		K.tube(iron, [Vector3(-xo - off, y - 0.03, z), Vector3(-xo - off, y - 0.2, z), Vector3(x, y - 0.5, z), Vector3(x, foot, z)], 0.045, gc, 8)
		for cy: float in [foot + 0.3, 3.0, 4.8]:
			if cy > foot:
				K.box(iron, Transform3D(Basis(), Vector3(x + 0.03, cy, z)), Vector3(0.07, 0.04, 0.11), IRON)
		if zs < 0.0:
			K.tube(iron, [Vector3(x, foot, z), Vector3(x, 0.66, z), Vector3(x - 0.18, 0.62, z)], [0.045, 0.05, 0.055], gc, 8)
		else:
			# the broken end, and the length that came down lying at the wall's foot
			K.tube(iron, [Vector3(-P.HW - 0.55, 0.05, z - 1.4), Vector3(-P.HW - 0.3, 0.05, z - 0.1)], 0.045, gc, 8)
			K.tube(iron, [Vector3(-P.HW - 0.3, 0.05, z - 0.1), Vector3(-P.HW - 0.45, 0.06, z + 0.12)], [0.045, 0.055], gc, 8)


# ---- the belfry: a louvred stage on the base, a cracked bell, a slated spire, a pitchfork for a weathervane

static func _belfry(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var paint := K.s(k, "paint")
	var c := _paint * 0.75
	c.a = 1.0
	var y := BELFRY_Y
	K.box(paint, Transform3D(Basis(), Vector3(0, y + 0.04, 0)), Vector3(1.56, 0.08, 1.56), c * 0.8)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.box(paint, Transform3D(Basis(), Vector3(sx * 0.62, y + 0.58, sz * 0.62)), Vector3(0.14, 1.0, 0.14), c)
	# louvres, the lower half of each side
	for side in 4:
		var bas := Basis(Vector3.UP, PI * 0.5 * side)
		for j in 5:
			var ly := y + 0.18 + j * 0.085
			K.box(paint, Transform3D(bas * Basis(Vector3.RIGHT, 0.7), bas * Vector3(0, ly, 0.6)), Vector3(1.1, 0.012, 0.13), c * 0.9)
		K.box(paint, Transform3D(bas, bas * Vector3(0, y + 0.64, 0.62)), Vector3(1.1, 0.05, 0.09), c * 0.85)
	# the bell on its yoke, cracked, and something hot inside it
	var yoke := y + 0.95
	K.box(K.s(k, "wood"), Transform3D(Basis(), Vector3(0, yoke, 0)), Vector3(1.12, 0.1, 0.12), Color(0.28, 0.2, 0.14))
	var bell := Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, yoke - 0.52, 0))
	K.lathe(K.s(k, "iron"), [Vector2(0.0, 0.002), Vector2(0.27, 0.0), Vector2(0.28, 0.04), Vector2(0.21, 0.12), Vector2(0.17, 0.3), Vector2(0.16, 0.4), Vector2(0.12, 0.46), Vector2(0.0, 0.48)],
			bell, 16, Color(0.28, 0.22, 0.14), [Color(0.6, 0.2, 0.05), Color(0.28, 0.22, 0.14)])
	K.cyl(K.s(k, "iron"), bell * Transform3D(Basis(), Vector3.ZERO), 0.03, 0.46, 0.53, 6, IRON)
	var crack := []
	for j in 7:
		var t := j / 6.0
		var r := lerpf(0.272, 0.165, t)
		var a := 0.5 + sin(t * 9.0) * 0.06
		crack.append(bell * Vector3(cos(a) * (r + 0.004), t * 0.34 + 0.01, sin(a) * (r + 0.004)))
	K.tube(K.s(k, "glow"), crack, 0.006, Color(1.0, 0.45, 0.1, 0.7), 4)
	K.lathe(K.s(k, "glow"), [Vector2(0.24, 0.008), Vector2(0.0, 0.008)], bell, 16, Color(1.0, 0.35, 0.08, 0.5))
	# the top: a cornice, a slated spire, an iron rod, a pitchfork weathervane
	K.box(paint, Transform3D(Basis(), Vector3(0, y + 1.13, 0)), Vector3(1.62, 0.1, 1.62), c * 0.8)
	var s0 := y + 1.18
	var apex := Vector3(0, s0 + 1.45, 0)
	var hw := 0.78
	var corners := [Vector3(-hw, s0, -hw), Vector3(hw, s0, -hw), Vector3(hw, s0, hw), Vector3(-hw, s0, hw)]
	var slate := Color(0.2, 0.2, 0.24)
	for j in 4:
		var a: Vector3 = corners[j]
		var b: Vector3 = corners[(j + 1) % 4]
		var n := (b - a).cross(apex - a).normalized()
		if n.y < 0.0:
			n = -n
		K.tri(K.s(k, "paint"), a, b, apex, n, slate * (0.9 + 0.1 * j / 3.0))
	K.quad(K.s(k, "paint"), corners[0], corners[1], corners[2], corners[3], Vector3.DOWN, slate * 0.6)
	var iron := K.s(k, "iron")
	K.ball(iron, Transform3D(Basis(), apex + Vector3(0, 0.06, 0)), Vector3.ONE * 0.07, IRON, 4, 8)
	K.tube(iron, [apex, apex + Vector3(0, 0.95, 0)], 0.016, IRON, 6)
	for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		K.tube(iron, [apex + Vector3(0, 0.38, 0) - d * 0.32, apex + Vector3(0, 0.38, 0) + d * 0.32], 0.01, IRON, 5)
		for sg: float in [-1.0, 1.0]:
			K.ball(iron, Transform3D(Basis(), apex + Vector3(0, 0.38, 0) + d * 0.33 * sg), Vector3.ONE * 0.025, IRON, 3, 6)
	var vy := apex.y + 0.72
	var vane := Transform3D(Basis(Vector3.UP, 0.6), Vector3(0, vy, 0))
	K.tube(iron, [vane * Vector3(-0.55, 0, 0), vane * Vector3(0.35, 0, 0)], 0.012, IRON, 6)
	K.tube(iron, [vane * Vector3(0.35, -0.09, 0), vane * Vector3(0.36, 0.0, 0), vane * Vector3(0.35, 0.09, 0)], 0.011, IRON, 6)
	for j in 3:
		var t := -0.08 + j * 0.08
		K.tube(iron, [vane * Vector3(0.355, t, 0), vane * Vector3(0.48, t * 1.1, 0), vane * Vector3(0.6, t * 1.15, 0)], [0.01, 0.007, 0.001], IRON, 5)
	var tail := PackedVector2Array([Vector2(-0.45, 0), Vector2(-0.6, 0.13), Vector2(-0.68, 0.12), Vector2(-0.6, 0.0), Vector2(-0.68, -0.12), Vector2(-0.6, -0.13)])
	K.prism(iron, tail, 0.006, vane, IRON)
	var _r := rng


static func _chimney_pots(k: Dictionary) -> void:
	var lean := Basis(Vector3.BACK, 0.035) * Basis(Vector3.RIGHT, -0.02)
	var mid := CHIMNEY + Vector3(0, 1.72, 0)
	for j in 2:
		var xf := Transform3D(lean, mid + lean * Vector3(-0.2 + j * 0.4, 1.84, 0.05 - j * 0.1))
		var h := 0.42 if j == 0 else 0.3
		K.lathe(K.s(k, "paint"), [Vector2(0.13, 0.0), Vector2(0.15, 0.06), Vector2(0.1, h - 0.06), Vector2(0.12, h - 0.03), Vector2(0.12, h), Vector2(0.085, h)], xf, 12,
				Color(0.55, 0.28, 0.18), [Color(0.55, 0.28, 0.18), Color(0.5, 0.25, 0.16), Color(0.45, 0.22, 0.15), Color(0.2, 0.12, 0.1), Color(0.03, 0.03, 0.03)])
	# soot round the cap
	K.box(K.s(k, "paint"), Transform3D(lean, mid + lean * Vector3(0, 1.842, 0)), Vector3(0.7, 0.004, 0.86), Color(0.06, 0.05, 0.05))


# The lantern by the front door (Ted, Dec 9, note 16421: "Floating lamp and structural pieces, and the lamp isn't
# rendering properly on top... It flashes on top when you move... I don't think the lantern fits the 'evil' vibe").
# What was wrong: the old cap was lathed top-down, so it faced inward (from above you saw through it), and its lid
# lay in the glass's own top plane facing the same way (the flashing); the scroll and the bracket floated free.
# Now: a pointed iron plate on the brick, a forged horn for the arm (ribbed, tapering, curling up and back at its
# end) with a second horn under it as the brace, both rooted in the plate; a collar round the arm, a rod and two
# linked eyes down to the lantern's finial; the lantern a caged box of ember glass widening upward under a spiked,
# horned roof, a spike under its tray. Every lathe runs bottom to top, every lid has its own plane.
static func _lantern(k: Dictionary) -> void:
	var iron := K.s(k, "iron")
	var bone := K.s(k, "bone")
	var x := LANTERN.x
	var zc := LANTERN.z
	var w := P.HD                     # the brick's street face
	var yb := LANTERN.y - 0.13        # the tray's top
	var yr := yb + 0.263              # the roof's foot
	var ya := yr + 0.33               # the arm's middle where the lantern hangs
	var y0 := ya - 0.02               # the arm's root
	var at := func(y: float, dz: float) -> Vector3: return Vector3(x, y, w + dz)
	# the plate: pointed top and foot, four rivets
	var plate := PackedVector2Array([Vector2(0, 0.105), Vector2(0.03, 0.07), Vector2(0.065, 0.055), Vector2(0.065, -0.24),
			Vector2(0.035, -0.27), Vector2(0, -0.32), Vector2(-0.035, -0.27), Vector2(-0.065, -0.24), Vector2(-0.065, 0.055), Vector2(-0.03, 0.07)])
	K.prism(iron, plate, 0.014, Transform3D(Basis(), at.call(y0, 0.0075)), IRON * 1.15)
	for rv: Vector2 in [Vector2(-0.045, 0.035), Vector2(0.045, 0.035), Vector2(-0.045, -0.225), Vector2(0.045, -0.225)]:
		K.ball(iron, Transform3D(Basis(), Vector3(x + rv.x, y0 + rv.y, w + 0.0145)), Vector3(0.009, 0.009, 0.005), IRON * 1.3, 3, 6)
	# the arm: a horn out of the plate, the lantern hung two thirds out, its point curled up and back
	var arm := [[0.0, 0.004], [0.012, 0.1], [0.02, 0.22], [0.022, 0.33], [0.02, 0.42], [0.016, 0.5], [0.03, 0.57], [0.07, 0.615],
			[0.125, 0.625], [0.17, 0.595], [0.188, 0.548], [0.172, 0.508], [0.14, 0.5], [0.118, 0.522]]
	var apts := []
	var arad := []
	for j in arm.size():
		var t := float(j) / (arm.size() - 1)
		apts.append(at.call(y0 + float(arm[j][0]), float(arm[j][1])))
		arad.append(lerpf(0.03, 0.0025, pow(t, 0.8)) * (1.0 if j % 2 == 0 else 0.9))
	K.tube(iron, apts, arad, IRON, 8)
	# the brace: a smaller horn from the plate's foot up into the arm's underside
	K.tube(iron, [at.call(y0 - 0.25, 0.006), at.call(y0 - 0.235, 0.07), at.call(y0 - 0.17, 0.15), at.call(y0 - 0.08, 0.215), at.call(y0 + 0.018, 0.26)],
			[0.017, 0.0145, 0.013, 0.0115, 0.011], IRON, 7, false)
	# a collar round the arm, a rod down from it, two linked eyes
	var ra := 0.024
	var col := []
	for j in 11:
		var a := TAU * j / 10.0
		col.append(Vector3(x + sin(a) * ra, ya + cos(a) * ra, zc))
	K.tube(iron, col, 0.0055, IRON * 1.2, 6, false)
	var e1 := ya - 0.09
	var e2 := e1 - 0.03
	K.tube(iron, [Vector3(x, ya - ra, zc), Vector3(x, e1 + 0.018, zc)], 0.0055, IRON, 6, false)
	var eye1 := []
	var eye2 := []
	for j in 11:
		var a := TAU * j / 10.0
		eye1.append(Vector3(x + sin(a) * 0.02, e1 + cos(a) * 0.02, zc))
		eye2.append(Vector3(x, e2 + cos(a) * 0.02, zc + sin(a) * 0.02))
	K.tube(iron, eye1, 0.0045, IRON * 1.2, 5, false)
	K.tube(iron, eye2, 0.0045, IRON * 1.2, 5, false)
	# the lantern (square, its faces to the street and the wall: the lathe's corners on the diagonals)
	var xf := Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(x, 0, zc))
	K.lathe(iron, [Vector2(0.0, yb - 0.11), Vector2(0.025, yb - 0.07), Vector2(0.06, yb - 0.032), Vector2(0.11, yb - 0.008), Vector2(0.11, yb)], xf, 4, IRON)
	var gr := func(y: float) -> float: return lerpf(0.075, 0.092, (y - yb) / 0.26)
	K.lathe(K.s(k, "glow"), [Vector2(0.075, yb + 0.003), Vector2(0.092, yb + 0.26)], xf, 4, Color(1.0, 0.22, 0.04, 0.3))
	K.lathe(iron, [Vector2(0.125, yr), Vector2(0.135, yr + 0.025), Vector2(0.035, yr + 0.135), Vector2(0.0, yr + 0.175)], xf, 4, IRON)
	var ym := yb + 0.13
	K.lathe(iron, [Vector2(gr.call(ym) + 0.006, ym - 0.008), Vector2(gr.call(ym) + 0.006, ym + 0.008)], xf, 4, IRON * 1.1)
	for j in 4:
		# the corner posts (tray to roof) and a bar down the middle of each pane
		var a := TAU * j / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		K.tube(iron, [xf * (d * (gr.call(yb) + 0.007) + Vector3.UP * (yb - 0.004)), xf * (d * (gr.call(yr) + 0.007) + Vector3.UP * (yr + 0.01))], 0.008, IRON, 5, false)
		var fd := Basis(Vector3.UP, PI * 0.25) * Vector3(cos(a + PI * 0.25), 0, sin(a + PI * 0.25))
		var ap := 0.7071
		K.tube(iron, [Vector3(x, yb - 0.002, zc) + fd * (gr.call(yb) * ap + 0.004), Vector3(x, yr + 0.004, zc) + fd * (gr.call(yr) * ap + 0.004)], 0.0045, IRON, 4, false)
		# a spike turned up off each corner of the eaves
		K.tube(iron, [xf * (d * 0.115 + Vector3.UP * (yr + 0.02)), xf * (d * 0.165 + Vector3.UP * (yr + 0.045)), xf * (d * 0.19 + Vector3.UP * (yr + 0.08))], [0.008, 0.005, 0.0005], IRON, 5, false)
	# the finial up into the lower eye
	K.tube(iron, [Vector3(x, yr + 0.15, zc), Vector3(x, e2 - 0.018, zc)], 0.0065, IRON, 6, false)
	# a pair of bone horns out of the roof's sides (along the wall, so the street sees them)
	for sx: float in [-1.0, 1.0]:
		var hp := [Vector2(0.04, 0.075), Vector2(0.085, 0.095), Vector2(0.128, 0.13), Vector2(0.152, 0.18), Vector2(0.148, 0.232), Vector2(0.126, 0.262), Vector2(0.104, 0.27)]
		var pts := []
		for p: Vector2 in hp:
			pts.append(Vector3(x + sx * p.x, yr + p.y, zc))
		K.tube(bone, pts, [0.02, 0.018, 0.015, 0.011, 0.007, 0.004, 0.0006], BONE * 0.9, 8)


# ---- dead ivy up the front left corner and along the left wall

static func _ivy(k: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := K.s(k, "wood")
	var col := Color(0.32, 0.27, 0.22, 0.3)
	for v in 3:
		var front := v < 2
		var p := Vector3(-P.HW + 0.3 + v * 0.5, 0.62, P.HD + 0.085) if front else Vector3(-P.HW - 0.085, 0.62, P.HD - 0.4 - (v - 2) * 0.9)
		var pts := [p - Vector3(0, 0.15, 0)]
		var r := [0.03]
		var h := rng.randf_range(2.6, 4.6)
		var steps := 10
		for j in steps:
			var t := float(j + 1) / steps
			var drift := rng.randf_range(-0.15, 0.15)
			if front:
				p = Vector3(clampf(p.x + drift, -P.HW + 0.05, -3.0), 0.62 + h * t, P.HD + 0.085 - t * 0.04)
			else:
				p = Vector3(-P.HW - 0.085 + t * 0.04, 0.62 + h * t, clampf(p.z + drift, -3.0, P.HD - 0.05))
			pts.append(p)
			r.append(0.03 * (1.0 - t * 0.85))
			if j % 3 == 1:
				var tw := p + (Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.25), 0.03) if front else Vector3(0.03, rng.randf_range(0.0, 0.25), rng.randf_range(-0.3, 0.3)))
				K.tube(st, [p, (p + tw) * 0.5 + Vector3(0, 0.03, 0), tw], [0.012, 0.007, 0.001], col * 0.95, 4)
		K.tube(st, pts, r, col, 4)
