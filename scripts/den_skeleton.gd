# The Demon Den's skeleton and loose bones: what is left of whoever was put in the gibbet cage over the altar
# (caged), the arm hanging out of the iron maiden (maiden_arm), the bones at the throne's foot (floor_bones).
#
# Ted, Nov 30: "I think we should chuck all of the bones and skulls... the skeleton in the hanging cage.
# Completely redo one from scratch. Give it enough fine detail to match the other objects we've created in
# this game please." And of the maiden's arm: "the bones at the extreme bottom don't look anything like bones
# even... It needs to be smoothed, and then detailed."
# The old ones were one sausage with a ring bulge at each end, used for every bone, a spine that was one
# wobbly tube, hoops for ribs, a lump for a pelvis and four striped cones for a hand. All of that is gone.
# This file starts from anatomy, at life size:
#   _long      one long bone: a slightly bowed, not-quite-round shaft whose ends flare as a profile says.
#              _femur (ball head on an angled neck, trochanter, two condyles), _shin (tibia + fibula),
#              _arm (humerus with its round head and flat flared elbow end, then radius AND ulna) use it.
#   _vert      one vertebra: a short drum with a spinous process behind (lumbar ones have side wings too).
#   _thorax    the rib cage: an egg, narrow at the top; nine pairs of flattened ribs that leave the spine,
#              sweep round and down and come back up to the breastbone (the lowest two pairs short and
#              free); breastbone, collarbones, shoulder blades.
#   _pelvis    two flared hip blades with a thick crest, the sacrum between them, a socket lump each side
#              and the ring of bone round each big opening underneath.
#   _hand      a wrist cluster, five metacarpals fanning out, fingers of three little bones (thumb two),
#              curled a little, each bone its own piece.   _foot  the same idea, simpler.
# Everything goes in the "bone" bucket in the colours of the throne's claws (OLD_BONE at joints and thick
# ends, pale on shafts and thin ends). Budgets (tools/_skeleton_view.gd prints them): caged at most 2,400
# triangles without its skull, maiden_arm 260, floor_bones 160.
extends RefCounted

const DenSkull = preload("res://scripts/den_skull.gd")

const PALE := Color(0.9, 0.86, 0.72)

# Profiles for _long: [how far along, radius as a multiple of the shaft's], from the end nearer the body.
const P_FEMUR := [[0.0, 0.3], [0.045, 1.7], [0.2, 1.12], [0.7, 1.0], [0.92, 1.75], [1.0, 2.05]]
const P_FEMUR_FINE := [[0.0, 1.35], [0.04, 1.6], [0.1, 1.3], [0.2, 1.1], [0.35, 1.0], [0.55, 0.97], [0.72, 1.04], [0.85, 1.35], [0.94, 1.8], [1.0, 2.0]]
const P_TIBIA :=[[0.0, 1.9], [0.06, 2.15], [0.26, 1.08], [0.84, 0.95], [1.0, 1.35]]
const P_FIBULA := [[0.0, 1.1], [0.1, 1.45], [0.5, 0.9], [1.0, 1.1]]
const P_HUMERUS := [[0.0, 1.5], [0.12, 1.3], [0.4, 1.0], [0.82, 1.05], [1.0, 2.0]]
const P_ULNA := [[0.0, 1.5], [0.07, 2.0], [0.28, 1.2], [0.85, 0.85], [1.0, 0.95]]
const P_ULNA4 := [[0.0, 1.6], [0.1, 1.95], [0.4, 1.1], [1.0, 0.92]]
const P_RADIUS := [[0.0, 1.3], [0.07, 1.2], [0.3, 0.92], [0.8, 1.25], [1.0, 1.9]]

# A hand's fingers, index to little: [where it starts across the palm, how far it fans out (radians), the
# lengths of its metacarpal and its three little bones, how much more than the index it curls].
const FINGERS := [
	[0.022, 0.2, 0.064, 0.04, 0.023, 0.017, 0.8],
	[0.008, 0.05, 0.062, 0.044, 0.027, 0.018, 1.0],
	[-0.006, -0.1, 0.056, 0.041, 0.025, 0.018, 1.25],
	[-0.019, -0.24, 0.05, 0.032, 0.018, 0.016, 1.5],
]
const CURL := [0.25, 0.5, 0.35]   # how far each joint of a limp finger bends toward the palm

# The rib cage, in its own space (y up from the lowest thoracic vertebra, +z the chest, x across).
const TH := 0.28      # the height of the ten thoracic vertebrae drawn
const RIBS := 9       # pairs; the first seven reach the breastbone
const RIB_T := [0.0, 0.1, 0.26, 0.5, 0.76, 1.0]
const RIB_T_SHORT := [0.0, 0.22, 0.6, 1.0]

# One hip blade, in the pelvis's space (origin midway between the hip sockets, +z the front): its crest from
# the back (by the sacrum) over the top to the point of the hip in front, and the row under it.
const CREST := [Vector3(0.05, 0.1, -0.078), Vector3(0.078, 0.132, -0.07), Vector3(0.11, 0.147, -0.04), Vector3(0.132, 0.143, -0.002), Vector3(0.138, 0.118, 0.032), Vector3(0.122, 0.085, 0.052)]
const BLADE_FOOT := [Vector3(0.05, 0.05, -0.064), Vector3(0.058, 0.04, -0.045), Vector3(0.07, 0.035, -0.022), Vector3(0.082, 0.034, 0.002), Vector3(0.094, 0.036, 0.024), Vector3(0.105, 0.04, 0.042)]
# ...and the ring of bone round the big opening under the socket: forward to the pubis, down and back to the
# sitting bone, up again to the socket. [place, radius]
const HIP_RING := [
	[Vector3(0.078, -0.012, 0.03), 0.011], [Vector3(0.046, -0.03, 0.058), 0.009], [Vector3(0.012, -0.05, 0.068), 0.012],
	[Vector3(0.03, -0.085, 0.032), 0.008], [Vector3(0.058, -0.098, -0.022), 0.014], [Vector3(0.074, -0.045, -0.03), 0.012],
	[Vector3(0.08, -0.012, -0.012), 0.012],
]

static var K   # demon_den.gd, the kit (loaded while one of the three builders runs: it preloads this file)


static func _tone(t: float) -> Color:
	return K.OLD_BONE.lerp(PALE, clampf(t, 0.0, 1.0))


# ---------------------------------------------------------------- the three things DemonDen asks for

# The skeleton in the gibbet cage. c = the cage's axis on the floor plan (x, 0, z); the cage is a round iron
# basket of radius `rr` about that axis from y_bot (its floor: three iron straps) up to y_top, eight upright
# bars round it (one bowed out), a hoop half way up, hung on a chain from the beam above. The Den's door is
# toward +z. The pose is made for the cage DemonDen._gibbet draws (0.34 m radius, bars at TAU * i / 8 + 0.2,
# straps at PI * i / 3 + 0.2): slumped sitting on the straps with its back to the door's far side, the skull
# bowed; one thigh out over the floor hoop between the front bars, its shin and foot hanging; the other knee
# pushed out between two bars and its foot dropped through the floor; one arm hooked over the middle hoop,
# the other hand draped over the floor hoop.
static func caged(k: Dictionary, c: Vector3, rr: float, y_top: float, y_bot: float) -> void:
	K = load("res://scripts/demon_den.gd")
	var st: SurfaceTool = K._st(k, "bone")
	var g := rr / 0.34
	var o := c + Vector3(0, y_bot + 0.007, 0)   # the top of the floor straps, on the cage's axis
	var at := func(x: float, y: float, z: float) -> Vector3: return o + Vector3(x * g, y, z * g)
	# the pelvis: rocked back onto the sitting bones and the tail
	var pf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-35.0)), at.call(-0.06, 0.108, -0.06))
	_pelvis(st, pf)
	# the rib cage, leaning a little, its back near the bars
	var lt: Vector3 = at.call(-0.06, 0.325, -0.24)
	var rb := Basis(Vector3.BACK, 0.05) * Basis(Vector3.RIGHT, deg_to_rad(5.0))
	var rf := Transform3D(rb, lt - rb * Vector3(0, 0, _zs(0.0)))
	_thorax(st, rf)
	# the spine: lumbar, thoracic, neck
	_run(st, pf * Vector3(0, 0.118, -0.048), Vector3(0, 1, -0.35).normalized(), lt, rb.y, rb.x, 5, 0.0215, 0.0195, 0.026, 0.006, 0.016)
	for j in 10:
		var y := TH * (1.0 - (j + 0.5) / 10.0)
		var up := (rb * Vector3(0, 1, -0.018 * PI / TH * cos(PI * y / TH))).normalized()
		_vert(st, rf * Vector3(0, y, _zs(y)), up, up.cross(rb.x), lerpf(0.0125, 0.018, j / 9.0), TH / 10.0 * 0.8, 0.03, 0.02, 0.0, false)
	var neck: Vector3 = at.call(-0.05, 0.715, -0.15)
	var nod := Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, -0.12) * Basis(Vector3.RIGHT, deg_to_rad(42.0))
	_run(st, rf * Vector3(0, TH + 0.004, _zs(TH)), rb.y, neck, (nod.y + nod.z * 0.3).normalized(), rb.x, 5, 0.0115, 0.0105, 0.014, 0.004, 0.0)
	var variant := 1 % DenSkull.VARIANTS
	var seat: Vector3 = DenSkull.on_surface(Vector3(0, -1, -0.3), variant)
	DenSkull.skull(k, Transform3D(nod, neck - nod * seat * 0.94), 1.0, variant)
	# legs
	_leg(st, pf * Vector3(0.1, 0, 0.004), at.call(0.097, 0.03, 0.385), at.call(0.1, -0.355, 0.375), 1.0, 0.95)
	_leg(st, pf * Vector3(-0.1, 0, 0.004), at.call(-0.25, 0.36, 0.27), at.call(-0.24, 0.0, 0.11), -1.0, 0.9)
	# arms: the +x one out over the middle hoop, its forearm and hand hanging outside the bars
	var sh := rf * Vector3(0.168, 0.235, -0.04)
	var el: Vector3 = at.call(0.379, 0.465, -0.067)
	var wr: Vector3 = at.call(0.39, 0.212, -0.04)
	var out := Vector3(wr.x - c.x, 0, wr.z - c.z).normalized()
	var hb := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	_arm(st, sh, el, wr, hb.x)
	_hand(st, Transform3D(hb, wr), 1.0, 1.0)
	# ...the -x one down its side, the wrist on the floor hoop and the hand over it
	sh = rf * Vector3(-0.168, 0.235, -0.04)
	el = at.call(-0.28, 0.25, -0.11)
	wr = at.call(-0.345, 0.03, -0.005)
	hb = Basis(Vector3(0, 0, 1), Vector3(0.75, 0.66, 0).normalized(), Vector3(-0.66, 0.75, 0).normalized())
	_arm(st, sh, el, wr, hb.x)
	_hand(st, Transform3D(hb, wr), 1.7, -1.0)
	K = null


# What hangs out of the iron maiden: an arm. `body` = the maiden's own space (its floor at y = 0, its open
# front toward +z, its hollow about 0.3 m in radius and 1.6 m tall). Nothing in an open casket holds up a
# loose arm, so it hangs where something does: on the +x door, which stands open with its spikes pointing
# back across the opening. One of them (DemonDen._maiden's third row up, outer one: it runs from
# (0.647, 0.96, 0.283) to its point at (0.359, 0.93, 0.367) in this space) goes through the ball of the
# shoulder; the upper arm hangs against the point of the spike below it, the forearm and hand under that.
static func maiden_arm(k: Dictionary, body: Transform3D) -> void:
	K = load("res://scripts/demon_den.gd")
	var st: SurfaceTool = K._st(k, "bone")
	var tip := Vector3(0.3585, 0.93, 0.3665)
	var sh := tip + (Vector3(0.647, 0.96, 0.283) - tip).normalized() * 0.035
	var wr := body * Vector3(0.372, 0.335, 0.4)
	_arm(st, body * sh, body * Vector3(0.383, 0.607, 0.402), wr, body.basis.x, true, true)
	_hand(st, Transform3D(body.basis.orthonormalized() * Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.12), wr), 1.15, 1.0)
	K = null


# Loose bones lying at the foot of the throne, on the dais whose top is at height `y` (skulls are placed by
# DemonDen itself). The throne stands at x = 0, z = -4.1; its foot reaches x = +-1.05, z = -3.5. A thigh bone
# on one side, two ribs on the other, all clear of the way up the middle.
static func floor_bones(k: Dictionary, y: float) -> void:
	K = load("res://scripts/demon_den.gd")
	var st: SurfaceTool = K._st(k, "bone")
	var hip := Vector3(-1.93, y + 0.024, -3.72)
	var knee := Vector3(-1.56, y + 0.039, -3.48)
	var d := (knee - hip).normalized()
	var lat := d.cross(Vector3.UP).normalized()
	_femur_fine(st, hip, knee, lat, lat.cross(d))
	_loose_rib(st, Vector3(1.62, y, -3.52), 0.4, 0.125, 0.085, 8)
	_loose_rib(st, Vector3(1.86, y, -3.74), 2.3, 0.105, 0.075, 7)
	K = null


# ---------------------------------------------------------------- long bones

# One long bone from a (the end nearer the body) to b. r = the shaft's radius; prof = its ends (see P_...).
# o: "sides"; "side" which way the section's wide axis faces; "bow" how far the middle of the shaft stands
# off the straight line; "shaft", "flat0", "flat1" the section (wide, deep) along the shaft and at each end;
# "caps" which ends are closed (1 the first, 2 the last, 3 both: leave off what a head or condyles cover).
static func _long(st: SurfaceTool, a: Vector3, b: Vector3, r: float, prof: Array, o := {}) -> void:
	var n := prof.size()
	var bow: Vector3 = o.get("bow", Vector3.ZERO)
	var shaft: Vector2 = o.get("shaft", Vector2(1.0, 0.88))
	var f0: Vector2 = o.get("flat0", shaft)
	var f1: Vector2 = o.get("flat1", shaft)
	var pts := []
	var radii := []
	var secs := []
	var cols := []
	var vs := []
	for q: Array in prof:
		var u: float = q[0]
		pts.append(a.lerp(b, u) + bow * sin(PI * u))
		radii.append(r * float(q[1]))
		secs.append(shaft.lerp(f0, clampf(1.0 - u / 0.3, 0.0, 1.0)).lerp(f1, clampf(1.0 - (1.0 - u) / 0.3, 0.0, 1.0)))
		cols.append(_tone(minf(u, 1.0 - u) / 0.22))
		vs.append(0.24 + 0.36 * sin(PI * u))   # (stained at both joints, clean along the shaft)
	_tube(st, pts, radii, int(o.get("sides", 5)), {"side": o.get("side", Vector3.RIGHT), "caps": int(o.get("caps", 3)), "secs": secs, "cols": cols, "vs": vs})


# A tube along pts with a radius at each (the kit's _sweep, but: the section at each point is a true oval
# ("secs", or one "squash" for all), the bone shader's stain and growth lines are placed by "vs" (UV.y at each
# point: under 0.45 is stained, and every 0.09 is one growth line, so a short bone must not run 0 to 1 or it
# comes out striped like a sock), and the ends are capped only where asked ("caps": 1 the first end, 2 the
# last, 3 both), each cap a fan of sides - 2 triangles. Colours: "cols" at each point, or tones "c0" to "c1".
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides: int, o := {}) -> void:
	var n := pts.size()
	var side: Vector3 = o.get("side", Vector3.RIGHT)
	var secs: Array = o.get("secs", [])
	var squash: Vector2 = o.get("squash", Vector2.ONE)
	var cols: Array = o.get("cols", [])
	var vs: Array = o.get("vs", [])
	var caps: int = o.get("caps", 0)
	for i in n:
		var u := float(i) / (n - 1)
		if cols.size() <= i:
			cols.append(_tone(lerpf(float(o.get("c0", 0.3)), float(o.get("c1", 1.0)), u)))
		if vs.size() <= i:
			vs.append(lerpf(float(o.get("v0", 0.4)), float(o.get("v1", 0.55)), u))
	var rings := []
	for i in n:
		var tg: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = side - tg * side.dot(tg)
		if side.length() < 0.01:
			side = tg.cross(Vector3.FORWARD) if absf(tg.z) < 0.9 else tg.cross(Vector3.UP)
		side = side.normalized()
		var up := tg.cross(side)
		var s: Vector2 = secs[i] if secs.size() > i else squash
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(pts[i] + (side * cos(a) * s.x + up * sin(a) * s.y) * float(radii[i]))
		rings.append(ring)
	K._grp(st)
	for j in sides:
		var j1 := (j + 1) % sides
		for i in n - 1:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i][j1]
			var out: Vector3 = (a + c) * 0.5 - (pts[i] + pts[i + 1]) * 0.5
			var ua := Vector2(float(j) / sides, vs[i])
			var ub := Vector2(float(j) / sides, vs[i + 1])
			var uc := Vector2(float(j + 1) / sides, vs[i + 1])
			var ud := Vector2(float(j + 1) / sides, vs[i])
			K._t(st, a, b, c, cols[i], out, ua, ub, uc, cols[i + 1], cols[i + 1])
			K._t(st, a, c, d, cols[i], out, ua, uc, ud, cols[i + 1], cols[i])
	if caps != 0:
		K._flat(st)
		for e: int in [0, n - 1]:
			if caps & (1 if e == 0 else 2) == 0:
				continue
			var away: Vector3 = (pts[0] - pts[1]) if e == 0 else (pts[n - 1] - pts[n - 2])
			var uv := Vector2(0.5, vs[e])
			for j in range(1, sides - 1):
				K._t(st, rings[e][0], rings[e][j], rings[e][j + 1], cols[e], away, uv, uv, uv)


# A thigh bone. hip = the middle of its ball head, knee = the middle of the knee; lat = the outer side of
# the leg, fwd = its front (unit vectors square to the bone). lean: coarser knobs (the floor's budget).
static func _femur(st: SurfaceTool, hip: Vector3, knee: Vector3, lat: Vector3, fwd: Vector3, lean := false) -> void:
	var d := (knee - hip).normalized()
	var bas := Basis(lat, d, fwd)
	var lon := 4 if lean else 5
	_long(st, hip + lat * 0.05 - d * 0.006, knee - d * 0.012, 0.0135, P_FEMUR, {"side": lat, "bow": fwd * 0.012, "flat1": Vector2(1.2, 0.72), "caps": 3})
	_tube(st, [hip + lat * 0.008, hip + lat * 0.042 + d * 0.034], [0.0135, 0.016], 4, {"side": fwd, "c0": 0.1, "c1": 0.35, "v0": 0.36, "v1": 0.44})
	K._blob(st, hip, Vector3(0.023, 0.023, 0.023), K.OLD_BONE, {"lat": 3, "lon": lon}, bas)
	for s: float in [-1.0, 1.0]:
		K._blob(st, knee + lat * s * 0.021 - fwd * 0.008, Vector3(0.019, 0.021, 0.03), _tone(0.12), {"lat": 3, "lon": lon}, bas)


# The loose thigh bone on the dais, seen close (Ted, Dec 2: "The femur in the Demon Den could actually use a little
# work"; the lean one's head and knobs were lumps of 3 x 4 faces and its neck a square stick). An eight-sided shaft
# bowed forward, a round head on a waisted neck, the great trochanter's knob over the neck and the small one under
# it, a ridge down the back, two rounded condyles with the notch between them and the kneecap's groove in front.
static func _femur_fine(st: SurfaceTool, hip: Vector3, knee: Vector3, lat: Vector3, fwd: Vector3) -> void:
	var d := (knee - hip).normalized()
	var bas := Basis(lat, d, fwd)
	var top := hip + lat * 0.048 + d * 0.012   # (the top of the shaft, under the great trochanter)
	var bot := knee - d * 0.014
	_long(st, top, bot, 0.0135, P_FEMUR_FINE, {"sides": 8, "side": lat, "bow": fwd * 0.012, "flat1": Vector2(1.25, 0.72), "caps": 3})
	# the neck, waisted, from the shaft up and in to the head
	var n0 := top + d * 0.03 + lat * 0.002
	var n1 := hip + lat * 0.012 + d * 0.004
	_tube(st, [n0, n0.lerp(n1, 0.45), n1], [0.016, 0.0125, 0.0145], 8, {"side": fwd, "secs": [Vector2(1.0, 1.25), Vector2(0.95, 1.2), Vector2(1.0, 1.0)], "c0": 0.25, "c1": 0.05, "v0": 0.36, "v1": 0.42})
	K._blob(st, hip, Vector3(0.0235, 0.0235, 0.0235), K.OLD_BONE.lerp(PALE, 0.15), {"lat": 6, "lon": 10}, bas)
	K._blob(st, hip - lat * 0.019, Vector3(0.006, 0.006, 0.006), K.OLD_BONE.darkened(0.25), {"lat": 3, "lon": 5}, bas)   # (the pit in the head)
	K._blob(st, top + d * 0.004 + lat * 0.006, Vector3(0.017, 0.024, 0.019), _tone(0.1), {"lat": 4, "lon": 8, "lump": 0.15, "seed": 1.3}, bas)   # great trochanter
	K._blob(st, top + d * 0.058 - lat * 0.012 - fwd * 0.012, Vector3(0.008, 0.011, 0.008), _tone(0.15), {"lat": 3, "lon": 6}, bas)   # lesser trochanter
	# the linea aspera: a low ridge down the back of the shaft
	var ridge := []
	var rr := []
	for i in 5:
		var u := lerpf(0.22, 0.78, i / 4.0)
		ridge.append(top.lerp(bot, u) + fwd * (0.012 * sin(PI * u)) - fwd * 0.0128)
		rr.append(0.0032 * sin(PI * (i / 4.0 * 0.8 + 0.1)))
	_tube(st, ridge, rr, 4, {"side": lat, "c0": 0.9, "c1": 0.9, "v0": 0.5, "v1": 0.55})
	# the knee end: two condyles, a notch between them behind, the kneecap's groove between them in front
	for s: float in [-1.0, 1.0]:
		K._blob(st, knee + lat * s * 0.019 - fwd * 0.006, Vector3(0.018, 0.022, 0.029), _tone(0.12), {"lat": 5, "lon": 9}, bas)
	K._blob(st, knee - d * 0.012 + fwd * 0.012, Vector3(0.024, 0.016, 0.012), _tone(0.2), {"lat": 3, "lon": 7}, bas)
	K._blob(st, knee - fwd * 0.024 - d * 0.004, Vector3(0.008, 0.012, 0.006), K.OLD_BONE.darkened(0.3), {"lat": 3, "lon": 5}, bas)   # (the dark notch)


# Shin: the tibia, broad under the knee, and the thin fibula down its outer side.
static func _shin(st: SurfaceTool, knee: Vector3, ankle: Vector3, lat: Vector3, fwd: Vector3) -> void:
	var d := (ankle - knee).normalized()
	_long(st, knee + d * 0.027, ankle - d * 0.004, 0.0125, P_TIBIA, {"side": lat, "bow": fwd * 0.006, "flat0": Vector2(1.25, 0.95), "shaft": Vector2(0.9, 1.0)})
	_long(st, knee + d * 0.05 + lat * 0.034 - fwd * 0.012, ankle + lat * 0.03 + d * 0.012, 0.0052, P_FIBULA, {"sides": 3, "side": lat, "bow": lat * 0.004, "caps": 3})


# A whole leg from hip to knee to ankle, and the foot hanging limp off the ankle (droop: how far its toes
# point down the line of the shin, radians). sx = +1 the +x leg, -1 the other.
# (shin and foot: where those go instead, for a leg in three parts that can move: coffin_dance.gd, Dec 26)
static func _leg(st: SurfaceTool, hip: Vector3, knee: Vector3, ankle: Vector3, sx: float, droop: float, shin: SurfaceTool = null, foot: SurfaceTool = null) -> void:
	var d1 := (knee - hip).normalized()
	var d2 := (ankle - knee).normalized()
	var f1 := -(d2 - d1 * d2.dot(d1)).normalized()   # (the knee only folds one way: the shin goes behind the thigh)
	var f2 := (d1 - d2 * d1.dot(d2)).normalized()
	_femur(st, hip, knee, d1.cross(f1) * -sx, f1)
	_shin(shin if shin != null else st, knee, ankle, d2.cross(f2) * -sx, f2)
	var z := f2 * cos(droop) + d2 * sin(droop)
	var y := f2 * sin(droop) - d2 * cos(droop)
	_foot(foot if foot != null else st, Transform3D(Basis(y.cross(z), y, z), ankle + d2 * 0.012), -sx)


# An arm: the humerus from the shoulder to the elbow, then the two bones of the forearm to the wrist.
# across = the way the thumb side of the wrist faces. head: draw the ball at the shoulder; lean: one point
# fewer on the ulna, a coarser ball, no caps at the wrist (the maiden's budget).
# (fore: where the forearm goes instead, as _leg's shin)
static func _arm(st: SurfaceTool, sh: Vector3, el: Vector3, wr: Vector3, across: Vector3, head := true, lean := false, fore: SurfaceTool = null) -> void:
	var d1 := (el - sh).normalized()
	var d2 := (wr - el).normalized()
	var f := d2 - d1 * d2.dot(d1)   # (the elbow folds the forearm toward the arm's front)
	if f.length() < 0.05:
		f = across.cross(d1)
	f = f.normalized()
	var hinge := d1.cross(f)
	if head:
		K._blob(st, sh, Vector3(0.021, 0.021, 0.021), K.OLD_BONE, {"lat": 3, "lon": 4 if lean else 5}, Basis(hinge, d1, f))
	_long(st, sh + d1 * 0.006, el - d1 * 0.006, 0.0105, P_HUMERUS, {"side": hinge, "bow": -f * 0.005, "flat1": Vector2(1.45, 0.6), "caps": 3})
	if fore != null:
		st = fore
	var ac := (across - d2 * across.dot(d2)).normalized()
	# the ulna (little-finger side: its thick hooked end is the point of the elbow) and the radius (thumb
	# side: a small round head at the elbow, broad at the wrist)
	_long(st, el - d2 * 0.012 - ac * 0.008, wr - ac * 0.014 - d2 * 0.004, 0.0062, P_ULNA4 if lean else P_ULNA, {"sides": 4, "side": ac, "bow": -ac * 0.003, "caps": 3})
	_long(st, el + d2 * 0.016 + ac * 0.013, wr + ac * 0.01 - d2 * 0.004, 0.006, P_RADIUS, {"sides": 4, "side": ac, "bow": ac * 0.005, "flat1": Vector2(1.35, 0.7), "caps": 3})


# One of the little bones of a hand or foot, from its base (p) to its head (q).
static func _bit(st: SurfaceTool, p: Vector3, q: Vector3, r0: float, r1: float, side: Vector3) -> void:
	_tube(st, [p, q], [r0, r1], 3, {"side": side, "c0": 0.15, "c1": 1.0, "v0": 0.4, "v1": 0.52, "caps": 3})   # (capped: from below the finger bones were open, Dec 9 sweep)


# A hand hanging off a wrist. xf: its origin = the middle of the wrist, -y = toward the fingertips, -z = the
# palm, x across it; hs = +1 thumb on the +x side, -1 on the other. curl: 1 = limp.
static func _hand(st: SurfaceTool, xf: Transform3D, curl: float, hs: float) -> void:
	var bas := xf.basis
	# the wrist: a knobbly pad of little bones
	var boxy := func(d: Vector3) -> float: return pow(pow(absf(d.x), 4.0) + pow(absf(d.y), 4.0) + pow(absf(d.z), 4.0), -0.25)
	K._blob(st, xf * Vector3(hs * 0.002, -0.014, 0), Vector3(0.024, 0.0125, 0.0095), _tone(0.15), {"lat": 3, "lon": 6, "lump": 0.1, "seed": 1.3, "def": boxy}, bas)
	for f in 4:
		var fg: Array = FINGERS[f]
		var fan: float = float(fg[1]) * hs
		# its metacarpal, fanning out from the wrist (the palm is a shallow arch), thick at the knuckle
		var p := Vector3(float(fg[0]) * hs, -0.025, 0)
		var q := p + Vector3(sin(fan), -cos(fan), 0) * float(fg[2]) + Vector3(0, 0, -0.0035 * (f - 1.2) * (f - 1.2))
		_bit(st, xf * p, xf * q, 0.0044, 0.0056, bas.z)
		var dir := Vector3(sin(fan * 0.35), -cos(fan * 0.35), 0)
		var bend := 0.0
		for j in 3:
			bend += float(CURL[j]) * curl * float(fg[6])
			var dj := Basis(Vector3.RIGHT, bend) * dir
			p = q + dj * 0.0035
			q = p + dj * float(fg[3 + j])
			_bit(st, xf * p, xf * q, 0.005 - 0.0006 * j, 0.0037 - 0.0004 * j, bas.z)
	# the thumb: its metacarpal stands out of the side of the wrist, then two bones
	var tp := Vector3(hs * 0.022, -0.012, -0.007)
	var dirs := [Vector3(hs * 0.78, -0.56, -0.3), Vector3(hs * 0.5, -0.8, -0.35), Vector3(hs * 0.22, -0.86, -0.46)]
	var lens := [0.04, 0.028, 0.02]
	for j in 3:
		var dj: Vector3 = (dirs[j] as Vector3).normalized()
		var tq := tp + dj * float(lens[j])
		_bit(st, xf * tp, xf * tq, 0.0048 if j == 0 else 0.0052 - 0.0004 * j, 0.0056 if j == 0 else 0.0042 - 0.0004 * j, bas.z)
		tp = tq + dj * 0.0035


# A foot. xf: origin = the ankle, -y = the sole, +z = the toes; big = which side (x) the big toe is on.
static func _foot(st: SurfaceTool, xf: Transform3D, big: float) -> void:
	var bas := xf.basis
	var lay := bas * Basis(Vector3.RIGHT, PI * 0.5)   # (a blob's long axis along the foot)
	K._blob(st, xf * Vector3(0, -0.04, -0.03), Vector3(0.02, 0.04, 0.022), K.OLD_BONE, {"lat": 4, "lon": 5}, lay)                     # the heel bone
	K._blob(st, xf * Vector3(0, -0.016, 0.016), Vector3(0.027, 0.046, 0.023), _tone(0.2), {"lat": 4, "lon": 5, "lump": 0.1, "seed": 2.0}, lay)   # the ankle and instep
	var toe := Vector3(0, -0.2, 1).normalized()
	for i in 5:
		var x := big * lerpf(0.026, -0.03, i / 4.0)
		var p := Vector3(x * 0.75, -0.028 - 0.004 * i, 0.06)
		var q := Vector3(x * 1.2, -0.052, 0.122 if i == 0 else 0.134 - 0.007 * i)
		_bit(st, xf * p, xf * q, 0.0062 if i == 0 else 0.0044, 0.0068 if i == 0 else 0.0052, bas.y)
		p = q + toe * 0.004
		q = p + toe * (0.028 if i == 0 else 0.024 - 0.002 * i)
		_bit(st, xf * p, xf * q, 0.0064 if i == 0 else 0.0044, 0.005 if i == 0 else 0.0032, bas.y)
		if i == 0:
			p = q + toe * 0.004
			_bit(st, xf * p, xf * (p + toe * 0.022), 0.0054, 0.004, bas.y)


# ---------------------------------------------------------------- the spine

# One vertebra at c: a drum r in radius and h tall along `up`, waisted a little, a spinous process `proc` long
# out of its back (drooping by `droop`), and with `wings` a transverse process out of each side. (Ted, Dec 1:
# "the 'spikes' along the spine are not quite right - what's there should be trimmed, and smoothed". Each
# process was a sharp three-sided spike as long as the vertebra is wide, on a five-sided drum.) The drum is
# round now (eight sides, drawn in at its waist), and each process a short blunt blade of bone, rounded off,
# a little over half as long. Its top face is left off: the cage hangs overhead and nobody ever looks down
# on it. under = draw its underside (not where the ribs and the next vertebra hide it).
static func _vert(st: SurfaceTool, c: Vector3, up: Vector3, back: Vector3, r: float, h: float, proc: float, droop: float, wings := 0.0, under := true) -> void:
	back = (back - up * back.dot(up)).normalized()
	var side := up.cross(back)
	var n := 8
	var rings := []
	var dirs := []
	for j in n:
		var a := -PI * 0.5 + TAU * j / n
		dirs.append(side * cos(a) + back * sin(a))
	for q: Array in [[-0.5, 1.0], [0.0, 0.86], [0.5, 1.0]]:
		var ring := []
		for j in n:
			ring.append(c + up * h * float(q[0]) + dirs[j] * r * float(q[1]))
		rings.append(ring)
	var body := _tone(0.5)
	K._grp(st)
	for i in 2:
		for j in n:
			var j1 := (j + 1) % n
			K._q(st, rings[i][j], rings[i][j1], rings[i + 1][j1], rings[i + 1][j], body, dirs[j] + dirs[j1])
	# both ends closed (`under` no longer leaves the foot open: in the stack the gaps between them showed their
	# hollow insides, Dec 9 sweep)
	K._flat(st)
	for j in range(1, n - 1):
		K._t(st, rings[0][0], rings[0][j], rings[0][j + 1], K.OLD_BONE, -up)
		K._t(st, rings[2][0], rings[2][j], rings[2][j + 1], K.OLD_BONE, up)
	if proc > 0.0:
		_process(st, c + back * r * 0.75, back, (back * proc * 0.58 - up * droop * 0.6), side * r * 0.3, up * h * 0.42)
	if wings > 0.0:
		for s: float in [-1.0, 1.0]:
			_process(st, c + side * s * r * 0.75 + back * r * 0.35, side * s, side * s * wings * 0.6 + back * r * 0.25, back * r * 0.3, up * h * 0.3)


# A process of a vertebra: a short blade of bone from `foot` reaching `reach`, half as wide as `ax` and as tall
# as `az` at its foot, narrowing a little and rounded off at the end (one smooth surface: no edges, no point).
static func _process(st: SurfaceTool, foot: Vector3, out: Vector3, reach: Vector3, ax: Vector3, az: Vector3) -> void:
	var rings := []
	var mids := []
	for q: Array in [[-0.25, 1.0], [0.45, 0.85], [0.85, 0.66], [1.0, 0.34]]:
		var m := foot + reach * float(q[0])
		var ring := []
		for j in 4:
			var a := PI * 0.25 + TAU * j / 4.0
			ring.append(m + (ax * cos(a) + az * sin(a)) * 1.41 * float(q[1]))
		rings.append(ring)
		mids.append(m)
	var tone := _tone(0.4)
	K._grp(st)
	for i in 3:
		for j in 4:
			var j1 := (j + 1) % 4
			K._q(st, rings[i][j], rings[i][j1], rings[i + 1][j1], rings[i + 1][j], tone, (rings[i][j] + rings[i][j1]) * 0.5 - mids[i])
	var end: Vector3 = mids[3] + reach * 0.08
	for j in 4:
		K._t(st, rings[3][j], rings[3][(j + 1) % 4], end, tone, out)


# A run of n vertebrae along a curve from a (leaving along ta) to b (arriving along tb); x = across the body.
static func _run(st: SurfaceTool, a: Vector3, ta: Vector3, b: Vector3, tb: Vector3, x: Vector3, n: int, r0: float, r1: float, proc: float, droop: float, wings: float, each := []) -> void:
	var ln := a.distance_to(b)
	var c1 := a + ta * ln * 0.36
	var c2 := b - tb * ln * 0.36
	var arc := 0.0
	var last := a
	for i in 8:
		var p := a.bezier_interpolate(c1, c2, b, (i + 1) / 8.0)
		arc += p.distance_to(last)
		last = p
	for i in n:
		var t := (i + 0.5) / n
		var up := a.bezier_derivative(c1, c2, b, t).normalized()
		_vert(each[i] if each.size() == n else st, a.bezier_interpolate(c1, c2, b, t), up, up.cross(x), lerpf(r0, r1, float(i) / maxi(n - 1, 1)), arc / n * 0.8, proc, droop, wings)


# ---------------------------------------------------------------- the rib cage

# How far back the thoracic spine stands at height y (it bows backward in the middle).
static func _zs(y: float) -> float:
	return -0.075 - 0.018 * sin(PI * y / TH)


# The chest's half width v of the way down it (0 the top, 1 the bottom): an egg, narrow at the top.
static func _egg(v: float) -> float:
	return 0.137 * pow(sin(PI * (0.12 + 0.62 * v)), 0.8)


# Rib i (0 the top) on side sx: its points, from the spine round to its front end.
static func _rib_path(i: int, sx: float) -> Array:
	var y0 := TH * (1.0 - (i + 0.5) / 10.0)
	var a := _egg((i + 0.5) / 10.0)
	var b := 0.6 * a + 0.012
	var th0 := asin(0.02 / a)
	var cz := _zs(y0) + b * cos(th0) - 0.004
	var th1 := PI - asin(0.022 / a)
	var y1 := lerpf(0.225, 0.1, i / 6.0)
	var sag := 0.012 + 0.008 * i
	var ts: Array = RIB_T
	if i == 7:
		th1 = 2.2
		y1 = y0 - 0.07
		sag = 0.015
		ts = RIB_T_SHORT
	elif i == 8:
		th1 = 1.45
		y1 = y0 - 0.05
		sag = 0.008
		ts = RIB_T_SHORT
	var pts := []
	for t: float in ts:
		var th := lerpf(th0, th1, t)
		pts.append(Vector3(sx * a * sin(th), lerpf(y0, y1, t) - sag * sin(PI * pow(t, 1.3)), cz - b * cos(th)))
	return pts


# One rib along pts: a flattened three-sided strip, its broad face outward (`out` at its first point).
static func _rib(st: SurfaceTool, pts: Array, out: Vector3) -> void:
	var radii := []
	for j in pts.size():
		radii.append(0.0058 if j == 0 or j == pts.size() - 1 else 0.009)
	_tube(st, pts, radii, 3, {"side": out, "squash": Vector2(0.55, 1.0), "c0": 0.0, "c1": 1.8, "v0": 0.22, "v1": 0.72, "caps": 3})   # (capped: a rib's end stood open, Dec 9 sweep)


# The rib cage in rf's space, with breastbone, collarbones and shoulder blades (the spine is drawn by caged).
static func _thorax(st: SurfaceTool, rf: Transform3D) -> void:
	var rb := rf.basis
	for i in RIBS:
		for sx: float in [-1.0, 1.0]:
			var local := _rib_path(i, sx)
			var pts := []
			for p: Vector3 in local:
				pts.append(rf * p)
			_rib(st, pts, rb * Vector3((local[0] as Vector3).x, 0, -0.06))
	# the breastbone: the broad manubrium, the long body, the little point under it
	var e0: Vector3 = _rib_path(0, 1.0)[-1]
	var e2: Vector3 = _rib_path(2, 1.0)[-1]
	var e6: Vector3 = _rib_path(6, 1.0)[-1]
	var fwd := Vector3(0, 0, 0.004)
	var s0 := Vector3(0, e0.y + 0.03, e0.z - 0.012)
	var s1 := Vector3(0, e0.y - 0.018, e0.z) + fwd
	var s2 := Vector3(0, e2.y, e2.z) + fwd
	var s3 := Vector3(0, e6.y - 0.004, e6.z) + fwd
	K._block(st, rf * s0, Vector2(0.03, 0.006), rf * s1, Vector2(0.021, 0.006), _tone(0.3), rb)
	K._block(st, rf * s1, Vector2(0.016, 0.005), rf * s2, Vector2(0.02, 0.005), _tone(0.7), rb, false)
	K._block(st, rf * s2, Vector2(0.02, 0.005), rf * s3, Vector2(0.017, 0.005), _tone(0.8), rb, false)
	K._point(st, rf * s3, rb.x * 0.01, rb.z * 0.004, rf * (s3 + Vector3(0, -0.035, 0.004)), _tone(0.6), 4, PALE)
	for sx: float in [-1.0, 1.0]:
		# a collarbone: an S from the top of the breastbone out to the point of the shoulder
		var c0 := s0 + Vector3(sx * 0.024, -0.008, 0.002)
		var c3 := Vector3(sx * 0.165, 0.262, -0.035)
		_tube(st, [rf * c0, rf * (c0.lerp(c3, 0.35) + Vector3(0, 0, 0.014)), rf * (c0.lerp(c3, 0.72) + Vector3(0, 0, -0.006)), rf * c3], [0.0066, 0.006, 0.0054, 0.0064], 4,
				{"side": rb.y, "squash": Vector2(0.85, 1.0), "cols": [_tone(0.2), _tone(1.0), _tone(1.0), _tone(0.25)], "v0": 0.36, "v1": 0.6, "caps": 3})
		# a shoulder blade: a flat triangle on the back of the ribs, the ridge across it running out to the
		# point of the shoulder
		var zb := -0.088
		var top := rf * Vector3(sx * 0.068, 0.262, zb - 0.004)
		var mid := rf * Vector3(sx * 0.058, 0.2, zb - 0.012)
		var foot := rf * Vector3(sx * 0.085, 0.112, zb - 0.014)
		var socket := rf * Vector3(sx * 0.15, 0.235, -0.052)
		var back := rb * Vector3(sx * 0.3, 0, -1)
		K._flat(st)
		for face: float in [1.0, -1.0]:
			K._t(st, top, mid, socket, _tone(0.3), back * face)
			K._t(st, mid, foot, socket, _tone(0.45), back * face)
		_tube(st, [rf * Vector3(sx * 0.062, 0.226, zb - 0.014), rf * Vector3(sx * 0.118, 0.246, zb - 0.004), rf * Vector3(sx * 0.17, 0.258, -0.047)], [0.004, 0.0058, 0.0056], 3, {"side": back, "c0": 0.7, "c1": 0.25})


# One rib lying on a floor, at c (the middle of its curve, on the floor), turned by `turn`; a and b its half
# width and depth, n points along it. It lies in its own plane, so on its edge: only the two faces that
# slope up to its top edge are drawn (nothing looks at a floor from underneath), which buys more points
# along its curve.
static func _loose_rib(st: SurfaceTool, c: Vector3, turn: float, a: float, b: float, n: int) -> void:
	var bas := Basis(Vector3.UP, turn)
	var pts := []
	for j in n:
		var t := j / float(n - 1)
		var th := lerpf(0.3, 2.75, pow(t, 0.9))
		pts.append(c + bas * Vector3(a * sin(th), 0, -b * cos(th) * (1.0 + 0.25 * t)))
	var rows := []
	for j in n:
		var tg: Vector3 = (pts[mini(j + 1, n - 1)] - pts[maxi(j - 1, 0)]).normalized()
		var out := tg.cross(Vector3.UP)
		var k := 0.6 if j == 0 or j == n - 1 else 1.0
		rows.append([pts[j] - out * 0.0038 * k, pts[j] + Vector3(0, 0.014 * k, 0), pts[j] + out * 0.0038 * k, out])
	K._grp(st)
	for j in n - 1:
		var u0 := j / float(n - 1)
		var u1 := (j + 1) / float(n - 1)
		var c0 := _tone(u0 * 1.8)
		var c1 := _tone(u1 * 1.8)
		var v0 := Vector2(0, lerpf(0.22, 0.72, u0))
		var v1 := Vector2(0, lerpf(0.22, 0.72, u1))
		for e in 2:
			var p0: Vector3 = rows[j][e]
			var p1: Vector3 = rows[j][e + 1]
			var q0: Vector3 = rows[j + 1][e]
			var q1: Vector3 = rows[j + 1][e + 1]
			var face: Vector3 = (rows[j][3] as Vector3) * (-1.0 if e == 0 else 1.0) + Vector3(0, 0.3, 0)
			K._t(st, p0, p1, q1, c0, face, v0, v0, v1, c0, c1)
			K._t(st, p0, q1, q0, c0, face, v0, v1, v1, c1, c1)


# ---------------------------------------------------------------- the pelvis

# pf: origin midway between the hip sockets (they are at x = +-0.085), y up, +z the front.
static func _pelvis(st: SurfaceTool, pf: Transform3D) -> void:
	var pb := pf.basis
	# the sacrum: a broad wedge between the blades, curling under to the tail
	_tube(st, [pf * Vector3(0, 0.108, -0.05), pf * Vector3(0, 0.06, -0.082), pf * Vector3(0, 0.005, -0.096), pf * Vector3(0, -0.04, -0.07)], [0.058, 0.048, 0.024, 0.005], 4,
			{"side": pb.x, "squash": Vector2(1.0, 0.42), "c0": 0.55, "c1": 0.1, "v0": 0.56, "v1": 0.36, "caps": 3})
	var axis := pf * Vector3(0, 0.09, -0.01)
	for sx: float in [-1.0, 1.0]:
		var m := Vector3(sx, 1, 1)
		var crest := []
		var foot := []
		var mid := []
		for j in CREST.size():
			crest.append(pf * ((CREST[j] as Vector3) * m))
			foot.append(pf * ((BLADE_FOOT[j] as Vector3) * m))
			var h: Vector3 = (crest[j] + foot[j]) * 0.5
			var away := h - axis
			away = (away - pb.y * away.dot(pb.y)).normalized()
			mid.append(h - away * 0.014)   # (the blade is dished: hollow on its inner face)
		# the blade: its outer face, then its inner one
		for face: float in [1.0, -1.0]:
			K._grp(st)
			for j in CREST.size() - 1:
				var out: Vector3 = ((crest[j] + foot[j + 1]) * 0.5 - axis) * face
				_patch(st, foot[j], foot[j + 1], mid[j + 1], mid[j], K.OLD_BONE, PALE, out)
				_patch(st, mid[j], mid[j + 1], crest[j + 1], crest[j], PALE, _tone(0.5), out)
		_tube(st, crest, [0.006, 0.0075, 0.008, 0.008, 0.0075, 0.0065], 3, {"side": pb.y, "c0": 0.35, "c1": 0.35, "v0": 0.5, "v1": 0.56, "caps": 3})
		# the socket, and the ring of bone under it
		K._blob(st, pf * Vector3(sx * 0.08, 0, 0), Vector3(0.033, 0.022, 0.033), K.OLD_BONE, {"lat": 3, "lon": 5}, pb * Basis(Vector3.BACK, PI * 0.5))
		var pts := []
		var radii := []
		var cols := []
		for j in HIP_RING.size():
			pts.append(pf * ((HIP_RING[j][0] as Vector3) * m))
			radii.append(HIP_RING[j][1])
			cols.append(_tone(0.2 + 0.5 * sin(PI * j / 6.0)))
		_tube(st, pts, radii, 4, {"side": pb.x * sx, "cols": cols, "v0": 0.4, "v1": 0.58, "caps": 3})   # (both capped: open ends showed, Dec 9 sweep)


# A four-cornered patch of a thin plate, facing `out`: colour c0 along its first edge (a, b), c1 along the other.
static func _patch(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, c0: Color, c1: Color, out: Vector3) -> void:
	var uv := Vector2(0, 0.6)
	K._t(st, a, b, c, c0, out, uv, uv, uv, c0, c1)
	K._t(st, a, c, d, c0, out, uv, uv, uv, c1, c1)
