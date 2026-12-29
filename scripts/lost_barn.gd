# The great barn of lost_pieces.gd (read its header): heaven's lost-property warehouse from the inside, 56 x 48 m, one piece. A nave
# 24 m wide with a side aisle north and south of it, posts between them, king post trusses, a clerestory, a round skylight in the
# ridge and a roof light in every bay of the aisles; whitewashed boards over barn red, windows all round. Also the walls that stand
# free in it (4 m, seen from both sides), the ways through them, and the great doors.
#
# The barn's origin is the middle of its floor. x runs along the ridge. The sun is the map's own: roof and walls throw its shadow, the
# panes don't, so the light on the floor is where the sun would lay it.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const Room = preload("res://scripts/museum_room.gd")

const HX := 28.0
const HZ := 24.0
const NAVE := 12.0                       # the posts' line
const EAVES := 6.2                       # the roof at the outer wall
const LEAN := 7.8                        # ...where the aisle's roof meets the nave
const SPRING := 9.2                      # ...where the nave's begins
const RIDGE := 11.6
const POSTS := [-21.0, -14.0, -7.0, 7.0, 14.0, 21.0]
const BAYS := [-24.5, -17.5, -10.5, -3.0, 3.0, 10.5, 17.5, 24.5]   # the roof lights' middles
const LIGHT := Vector2(1.5, 3.2)         # a roof light
const NAVE_BAYS := [-24.5, -17.5, -10.5, 10.5, 17.5, 24.5]   # ...and those in the nave, either side of the ridge, over the racks
const NAVE_LIGHT := 6.9                  # (their middle, z)
const EYE := Vector2(0.0, -1.0)          # the round skylight's middle (x, z)
const EYE_R := 4.55
const DADO := 1.25                       # how high the red goes
const TOP := 12.75
const SUN := Vector2(0.125, 0.216)        # how far its light goes sideways a meter down, toward -x and -z (map_moods.gd "lost_noon": 76 degrees up)
const BARN := Vector3(56.8, TOP, 48.8)
const DOORS := Vector3(4.7, 4.5, 0.24)

const HONEY := Color(0.73, 0.57, 0.39, 1.0)
const HONEY_DARK := Color(0.56, 0.41, 0.265, 1.0)
const ROOFING := Color(0.66, 0.53, 0.385, 0.0)
const LIME := Color(0.915, 0.895, 0.835, 1.0)
const RED := Color(0.62, 0.155, 0.115, 1.0)
const CONCRETE := Color(0.69, 0.645, 0.575, 1.0)
const DARK := Color(0.09, 0.085, 0.085, 1.0)

const HT := 0.08                         # half a free wall's thickness
const POST := 0.035                      # ...and how far its posts stand out of the boards
const HATCH := Vector2(1.1, 1.4)         # both teams, crouching (museum_room.gd's)
const VENT := Vector2(0.55, 0.85)        # demons only
const LANE := 1.5                        # the baggage hatches: each this far from the gate's middle
const LANE_W := 2.4                      # (whoever rides out at the rail fits as well, upright: an angel is 0.7 x 1.7 m, the belt 0.6 high)
const LANE_TOP := 2.75


# (at the posts' line there are two roofs, one over the other: `aisle` asks for the lower one)
static func roof_y(z: float, aisle := false) -> float:
	z = absf(z)
	return RIDGE - z * (RIDGE - SPRING) / NAVE if z <= NAVE and not aisle else LEAN - (z - NAVE) * (LEAN - EAVES) / (HZ - NAVE)


# ---------------------------------------------------------------- small parts

# A beam from a to b, w wide and h high (up as near to +y as it can be).
static func beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col := HONEY, rub := 0.014) -> void:
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP if absf(x.y) < 0.98 else Vector3.BACK).normalized()
	F.board(st, (a + b) * 0.5, Vector3(a.distance_to(b), h, w), col, 0, 0.012, rub, Basis(x, z.cross(x), z))


# Only the three sides of a bar that one sees, on a face looking along xf's z: 6 triangles.
static func bar(st: SurfaceTool, xf: Transform3D, r: Rect2, z0: float, z1: float, col: Color, long_x: bool) -> void:
	var p := r.position
	var e := r.end
	var c := func(x: float, y: float, z: float) -> Array: return [xf * Vector3(x, y, z), col, Vector2(x, y + z) if long_x else Vector2(y, x + z)]
	FK.grp(st, fposmod(p.x * 3.1 + p.y * 1.7, 0.99))
	FK.quad(st, c.call(p.x, p.y, z1), c.call(e.x, p.y, z1), c.call(e.x, e.y, z1), c.call(p.x, e.y, z1), xf.basis.z)
	if long_x:
		for q: Array in [[p.y, -1.0], [e.y, 1.0]]:
			FK.grp(st, 0.3)
			FK.quad(st, c.call(p.x, q[0], z0), c.call(e.x, q[0], z0), c.call(e.x, q[0], z1), c.call(p.x, q[0], z1), xf.basis.y * q[1])
	else:
		for q: Array in [[p.x, -1.0], [e.x, 1.0]]:
			FK.grp(st, 0.3)
			FK.quad(st, c.call(q[0], p.y, z0), c.call(q[0], e.y, z0), c.call(q[0], e.y, z1), c.call(q[0], p.y, z1), xf.basis.x * q[1])


# Flat boards on xf's face at height z: a rectangle (x across, y up), UV in meters from `from`.
static func face(st: SurfaceTool, xf: Transform3D, r: Rect2, z: float, col: Color, from := Vector2.ZERO, seed := 0.0) -> void:
	shape(st, xf, [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], z, col, from, seed)


static func shape(st: SurfaceTool, xf: Transform3D, pts: Array, z: float, col: Color, from := Vector2.ZERO, seed := 0.0) -> void:
	FK.grp(st, seed)
	var c := pts.map(func(p: Vector2) -> Array: return [xf * Vector3(p.x, p.y, z), col, p + from])
	for i in range(1, c.size() - 1):
		FK.tri(st, c[0], c[i], c[i + 1], xf.basis.z)


# A window on a wall's face: r its opening, nx x ny panes. The frame stands proud of the boards; behind the panes is noon.
static func window(k: Dictionary, xf: Transform3D, r: Rect2, nx: int, ny: int) -> void:
	var st := FK.s(k, "lf_timber")
	var fr := 0.11
	for y: Array in [[r.position.y - fr, r.position.y], [r.end.y, r.end.y + fr + 0.02]]:
		F.board(st, xf * Vector3(r.get_center().x, (y[0] + y[1]) * 0.5, 0.05), Vector3(r.size.x + fr * 2.0 + 0.06, y[1] - y[0], 0.13), LIME.darkened(0.06), 0, 0.008, 0.0, xf.basis)
	for sg: float in [-1.0, 1.0]:
		F.board(st, xf * Vector3(r.get_center().x + sg * (r.size.x + fr) * 0.5, r.get_center().y, 0.045), Vector3(fr, r.size.y, 0.1), LIME.darkened(0.06), 1, 0.008, 0.0, xf.basis)
	F.board(st, xf * Vector3(r.get_center().x, r.position.y - fr - 0.025, 0.09), Vector3(r.size.x + fr * 2.0 + 0.2, 0.05, 0.2), HONEY, 0, 0.008, 0.012, xf.basis)   # (the sill)
	var small := FK.s(k, "lf_timber_small")
	for i in range(1, nx):
		var x := r.position.x + r.size.x * i / nx
		bar(small, xf, Rect2(x - 0.017, r.position.y, 0.034, r.size.y), 0.012, 0.05, LIME, false)
	for i in range(1, ny):
		var y := r.position.y + r.size.y * i / ny
		bar(small, xf, Rect2(r.position.x, y - 0.015, r.size.x, 0.03), 0.012, 0.044, LIME, true)
	var sky := FK.s(k, "lf_sky")
	var at := func(x: float, y: float) -> Array: return [xf * Vector3(lerpf(r.position.x, r.end.x, x), lerpf(r.position.y, r.end.y, y), 0.012), Color(1, 1, 1, 0.7), Vector2(x * nx, y * ny) + Vector2(xf.origin.x + r.position.x, xf.origin.z).floor() * 7.0]
	FK.grp(sky)
	FK.quad(sky, at.call(0.0, 0.0), at.call(1.0, 0.0), at.call(1.0, 1.0), at.call(0.0, 1.0), xf.basis.z)


# ---------------------------------------------------------------- the barn

static func _side(sg: float) -> Transform3D:   # the long wall at z = sg * 24, seen from inside
	return Transform3D(Basis(Vector3.UP, 0.0 if sg < 0.0 else PI), Vector3(0, 0, sg * HZ))


static func _gable(sg: float) -> Transform3D:   # the end wall at x = sg * 28
	return Transform3D(Basis(Vector3.UP, PI * 0.5 if sg < 0.0 else -PI * 0.5), Vector3(sg * HX, 0, 0))


static func barn(k: Dictionary, roof: bool) -> void:
	var fl := FK.s(k, "lf_floor")
	FK.grp(fl)
	var c := func(x: float, z: float) -> Array: return [Vector3(x, 0.02, z), CONCRETE, Vector2(x, z)]
	FK.quad(fl, c.call(-HX, -HZ), c.call(HX, -HZ), c.call(HX, HZ), c.call(-HX, HZ), Vector3.UP)
	_walls(k, roof)
	_posts(k, roof)
	if roof:
		_trusses(k)
		_roof(k)
		_eye(k)
	_outside(k, roof)


static func _walls(k: Dictionary, whole: bool) -> void:
	var pt := FK.s(k, "lf_paint")
	var tb := FK.s(k, "lf_timber")
	for sg: float in [-1.0, 1.0]:
		var xf := _side(sg)
		face(pt, xf, Rect2(-HX, 0, HX * 2.0, DADO), 0.0, RED, Vector2(40.0, 0.0), 0.1)
		face(pt, xf, Rect2(-HX, DADO, HX * 2.0, EAVES - DADO), 0.0, LIME, Vector2(40.0, 0.0), 0.2)
		F.board(tb, xf * Vector3(0, DADO, 0.038), Vector3(HX * 2.0, 0.09, 0.076), HONEY, 0, 0.008, 0.012, xf.basis)   # (in no plane with the end post of a wall that comes up to it)
		F.board(tb, xf * Vector3(0, 0.1, 0.02), Vector3(HX * 2.0, 0.2, 0.04), HONEY_DARK, 0, 0.008, 0.0, xf.basis)
		F.board(tb, xf * Vector3(0, EAVES - 0.14, 0.08), Vector3(HX * 2.0, 0.2, 0.16), HONEY, 0, 0.01, 0.0, xf.basis)
		for i in 17:
			var x := -HX + 3.5 * i
			if sg > 0.0 and absf(x) < 2.6:
				continue
			var big := i % 2 == 0
			for dx: float in ([0.0] if big or (sg > 0.0 and absf(x) < 4.0) else [-0.95, 0.95]):   # (a window stands between two studs)
				F.board(tb, xf * Vector3(clampf(x, -HX + 0.1, HX - 0.1) + dx, (EAVES - 0.24) * 0.5, 0.075 if big else 0.055), Vector3(0.21 if big else 0.13, EAVES - 0.24, 0.15 if big else 0.11), HONEY, 1, 0.01, 0.0, xf.basis)   # (a hair wider than the rafter that ends on it)
	for sg: float in [-1.0, 1.0]:
		var xf := _gable(sg)
		face(pt, xf, Rect2(-HZ, 0, HZ * 2.0, DADO), 0.0, RED, Vector2(40.0, 0.0), 0.3)
		for z: Array in [[-HZ, -NAVE, EAVES, LEAN], [-NAVE, 0.0, SPRING, RIDGE], [0.0, NAVE, RIDGE, SPRING], [NAVE, HZ, LEAN, EAVES]]:
			shape(pt, xf, [Vector2(z[0], DADO), Vector2(z[1], DADO), Vector2(z[1], z[3]), Vector2(z[0], z[2])], 0.0, LIME, Vector2(40.0, 0.0), 0.4)
		F.board(tb, xf * Vector3(0, DADO, 0.038), Vector3(HZ * 2.0, 0.09, 0.076), HONEY, 0, 0.008, 0.012, xf.basis)
		F.board(tb, xf * Vector3(0, 0.1, 0.02), Vector3(HZ * 2.0, 0.2, 0.04), HONEY_DARK, 0, 0.008, 0.0, xf.basis)
		F.board(tb, xf * Vector3(0, 4.62, 0.075), Vector3(HZ * 2.0, 0.2, 0.15), HONEY, 0, 0.01, 0.0, xf.basis)
		for x: float in [-20.0, -16.0, -12.0, -8.0, -3.4, 3.4, 8.0, 12.0, 16.0, 20.0]:
			var big := absf(x) == 12.0
			var h := (SPRING if big else roof_y(x)) - 0.1
			F.board(tb, xf * Vector3(x, h * 0.5, 0.09 if big else 0.055), Vector3(0.27 if big else 0.14, h, 0.18 if big else 0.11), HONEY, 1, 0.01, 0.0, xf.basis)   # (0.27: a free wall's rail and cap, 0.26 through, run into it)
	# windows: tall ones south and east, two rows where a gallery or a deck runs across, three great lights in each gable
	for x: float in [-24.5, -17.5, -10.5, 10.5, 17.5, 24.5]:
		window(k, _side(1.0), Rect2(x - 0.75, 1.75, 1.5, 3.5), 3, 6)
	for x: float in [-24.5, -17.5, -10.5, -3.5, 3.5, 10.5, 17.5, 24.5]:
		window(k, _side(-1.0), Rect2(x - 0.75, 1.65, 1.5, 1.6), 3, 3)
		window(k, _side(-1.0), Rect2(x - 0.75, 4.55, 1.5, 1.15), 3, 2)
	for sg: float in [-1.0, 1.0]:
		var xf := _gable(sg)
		for x: float in [-18.0, -5.7, 0.0, 5.7, 18.0]:   # (on the west wall x runs north, on the east wall south)
			window(k, xf, Rect2(x - 0.75, 1.65, 1.5, 1.6), 3, 3)
		for x: float in [-18.0, 18.0]:
			window(k, xf, Rect2(x - 0.75, 4.95, 1.5, 1.0), 3, 2)
		window(k, xf, Rect2(-1.2, 5.1, 2.4, 5.0), 4, 7)
		for x: float in [-5.7, 5.7]:
			window(k, xf, Rect2(x - 0.95, 5.1, 1.9, 4.0), 3, 6)
	if not whole:
		return
	for sg: float in [-1.0, 1.0]:   # the clerestory, seen from the nave
		var xf := Transform3D(Basis(Vector3.UP, PI if sg > 0.0 else 0.0), Vector3(0, 0, sg * NAVE))
		face(pt, xf, Rect2(-HX, LEAN - 0.1, HX * 2.0, SPRING - LEAN + 0.1), 0.0, LIME, Vector2(40.0, 0.0), 0.5)
		for x: float in [-24.5, -17.5, -10.5, 0.0, 10.5, 17.5, 24.5]:
			window(k, xf, Rect2(x - 1.6, LEAN + 0.28, 3.2, 0.82), 6, 1)


static func _posts(k: Dictionary, whole: bool) -> void:
	var tb := FK.s(k, "lf_timber")
	var stone := FK.s(k, "lf_floor")
	for sg: float in [-1.0, 1.0]:
		for x: float in POSTS:
			var top := SPRING if whole else 4.6
			F.board(tb, Vector3(x, 0.32 + (top - 0.32) * 0.5, sg * NAVE), Vector3(0.32, top - 0.32, 0.32), HONEY, 1, 0.02, 0.02)
			F.board(stone, Vector3(x, 0.17, sg * NAVE), Vector3(0.5, 0.3, 0.5), CONCRETE.lightened(0.08), 0, 0.03, 0.0)
			if not whole:
				continue
			for dx: float in [-1.0, 1.0]:
				beam(tb, Vector3(x + dx * 0.12, 5.95, sg * NAVE), Vector3(x + dx * 1.45, 7.35, sg * NAVE), 0.14, 0.18, HONEY, 0.0)
			beam(tb, Vector3(x, 6.0, sg * (NAVE + 0.12)), Vector3(x, 7.32, sg * (NAVE + 1.5)), 0.14, 0.18, HONEY, 0.0)   # (into the aisle)
			beam(tb, Vector3(x, 7.75, sg * (NAVE - 0.12)), Vector3(x, 8.98, sg * (NAVE - 1.5)), 0.14, 0.18, HONEY, 0.0)   # (up to the tie beam)
		if whole:
			F.board(tb, Vector3(0, LEAN - 0.25, sg * NAVE), Vector3(HX * 2.0, 0.34, 0.28), HONEY, 0, 0.016, 0.02)
			F.board(tb, Vector3(0, SPRING - 0.06, sg * (NAVE - 0.05)), Vector3(HX * 2.0, 0.18, 0.24), HONEY, 0, 0.012, 0.0)


static func _trusses(k: Dictionary) -> void:
	var tb := FK.s(k, "lf_timber")
	for x: float in POSTS:
		F.board(tb, Vector3(x, SPRING - 0.02, 0), Vector3(0.24, 0.3, NAVE * 2.0), HONEY, 2, 0.016, 0.02)
		F.board(tb, Vector3(x, (SPRING + RIDGE) * 0.5, 0), Vector3(0.22, RIDGE - SPRING - 0.2, 0.26), HONEY, 1, 0.012, 0.014)
		for sg: float in [-1.0, 1.0]:
			beam(tb, Vector3(x, RIDGE - 0.3, sg * 0.1), Vector3(x, SPRING + 0.02, sg * (NAVE - 0.35)), 0.2, 0.24, HONEY, 0.014)
			beam(tb, Vector3(x, SPRING + 0.35, sg * 0.12), Vector3(x, roof_y(5.6) - 0.36, sg * 5.6), 0.15, 0.17, HONEY, 0.0)
			beam(tb, Vector3(x, LEAN - 0.28, sg * (NAVE + 0.1)), Vector3(x, EAVES - 0.18, sg * HZ), 0.2, 0.26, HONEY, 0.014)
			# an iron strap round the foot of the king post
			F.board(FK.s(k, "lf_iron"), Vector3(x + sg * 0.128, SPRING + 0.1, 0), Vector3(0.012, 0.62, 0.09), DARK * Color(1.6, 1.6, 1.7, 0.5), 1, 0.002, 0.0)
	for sg: float in [-1.0, 1.0]:   # purlins, and the ridge beam on both sides of the skylight
		for z: float in [4.6, 9.2]:
			F.board(tb, Vector3(0, roof_y(z) - 0.09, sg * z), Vector3(HX * 2.0, 0.17, 0.14), HONEY, 0, 0.01, 0.0, Basis(Vector3.RIGHT, sg * atan2(RIDGE - SPRING, NAVE)))
		for z: float in [15.7, 20.3]:
			F.board(tb, Vector3(0, roof_y(z) - 0.09, sg * z), Vector3(HX * 2.0, 0.17, 0.14), HONEY, 0, 0.01, 0.0, Basis(Vector3.RIGHT, sg * atan2(LEAN - EAVES, HZ - NAVE)))
		F.board(tb, Vector3(sg * (HX + EYE_R + 0.1) * 0.5, RIDGE - 0.13, 0), Vector3(HX - EYE_R - 0.1, 0.24, 0.18), HONEY, 0, 0.012, 0.0)


static func _roof(k: Dictionary) -> void:
	var st := FK.s(k, "lf_roof")
	var lay := func(aisle: bool, x0: float, x1: float, a0: float, b0: float, a1: float, b1: float) -> void:   # between x0 (z a0..b0) and x1 (a1..b1), all on one slope
		if maxf(b0 - a0, b1 - a1) > 0.001:
			var c := func(x: float, z: float) -> Array: return [Vector3(x, roof_y(z, aisle), z), ROOFING, Vector2(z, x)]   # (the boards run up the slope)
			FK.quad(st, c.call(x0, a0), c.call(x1, a1), c.call(x1, b1), c.call(x0, b0), Vector3.DOWN)
	FK.grp(st, 0.2)
	# the nave, a round hole in the middle of it
	var mid := 7.0
	_round_hole(EYE_R, NAVE, func(x0: float, x1: float, a0: float, b0: float, a1: float, b1: float) -> void: lay.call(false, x0, x1, a0, b0, a1, b1), mid)
	# square lights: one in every bay of the aisles, and two in every bay of the nave but the middle one
	for sg: float in [-1.0, 1.0]:
		_lights(k, lay, true, sg, BAYS, -HX, HX, 18.0, NAVE, HZ)
		_lights(k, lay, false, sg, NAVE_BAYS.slice(0, 3), -HX, -mid, NAVE_LIGHT, 0.0, NAVE)
		_lights(k, lay, false, sg, NAVE_BAYS.slice(3), mid, HX, NAVE_LIGHT, 0.0, NAVE)


# The two slopes of the nave from x -`far` to `far` and z -`deep` to `deep`, round a hole r across the skylight: lay(x0, x1, z from, to at x0, z from, to at x1),
# each on one slope only.
static func _round_hole(r: float, deep: float, lay: Callable, far: float) -> void:
	var cut := sqrt(r * r - EYE.y * EYE.y)   # (where the hole's rim crosses the ridge)
	var xs := [-far, -r]
	for i in range(1, 24):
		xs.append(-r * cos(PI * i / 24.0))
	xs.append_array([r, far, -cut, cut])
	xs.sort()
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 0.0005:
			continue
		var r0 := sqrt(maxf(r * r - x0 * x0, 0.0))
		var r1 := sqrt(maxf(r * r - x1 * x1, 0.0))
		if absf(x0 + x1) * 0.5 > r:
			lay.call(x0, x1, -deep, 0.0, -deep, 0.0)
			lay.call(x0, x1, 0.0, deep, 0.0, deep)
			continue
		lay.call(x0, x1, -deep, EYE.y - r0, -deep, EYE.y - r1)
		if absf(x0 + x1) * 0.5 > cut:
			lay.call(x0, x1, minf(EYE.y + r0, 0.0), 0.0, minf(EYE.y + r1, 0.0), 0.0)
			lay.call(x0, x1, 0.0, deep, 0.0, deep)
		else:
			lay.call(x0, x1, maxf(EYE.y + r0, 0.0), deep, maxf(EYE.y + r1, 0.0), deep)


# One slope's boards from x a to b and z near..far (on the side sg), with a light in the middle of each bay. Only its curb and the bar down its
# middle throw a shadow: the thin ones come out as rows of dots on Low.
static func _lights(k: Dictionary, lay: Callable, aisle: bool, sg: float, bays: Array, a: float, b: float, zm: float, near: float, far: float) -> void:
	var tb := FK.s(k, "lf_timber")
	var thin := FK.s(k, "lf_timber_small")
	var sky := FK.s(k, "lf_sky")
	var z0 := zm - LIGHT.y * 0.5
	var z1 := zm + LIGHT.y * 0.5
	var tilt := Basis(Vector3.RIGHT, sg * (atan2(LEAN - EAVES, HZ - NAVE) if aisle else atan2(RIDGE - SPRING, NAVE)))
	var at := a
	for x: float in bays:
		var l := x - LIGHT.x * 0.5
		var r := x + LIGHT.x * 0.5
		for q: Array in [[at, l, near, far], [l, r, near, z0], [l, r, z1, far]]:
			lay.call(aisle, q[0], q[1], minf(sg * q[2], sg * q[3]), maxf(sg * q[2], sg * q[3]), minf(sg * q[2], sg * q[3]), maxf(sg * q[2], sg * q[3]))
		at = r
		var mid := Vector3(x, roof_y(zm, aisle), sg * zm)
		for s: float in [-1.0, 1.0]:
			F.board(tb, mid + tilt * Vector3(s * (LIGHT.x * 0.5 + 0.02), 0.06, 0), Vector3(0.07, 0.34, LIGHT.y + 0.1), LIME, 2, 0.008, 0.0, tilt)
			F.board(tb, mid + tilt * Vector3(0, 0.06, s * (LIGHT.y * 0.5 + 0.02)), Vector3(LIGHT.x - 0.02, 0.34, 0.07), LIME, 0, 0.008, 0.0, tilt)
		F.board(tb, mid + tilt * Vector3(0, 0.12, 0), Vector3(0.09, 0.07, LIGHT.y), LIME, 2, 0.006, 0.0, tilt)
		var under := Transform3D(Basis(tilt.x, tilt.z, -tilt.y), mid)   # (looking down: nobody sees their tops)
		for i in 3:
			bar(thin, under, Rect2(-LIGHT.x * 0.5, LIGHT.y * ((i + 1) / 4.0 - 0.5) - 0.02, LIGHT.x, 0.04), -0.15, -0.1, LIME, true)
		FK.grp(sky)
		var p := func(u: float, v: float) -> Array: return [mid + tilt * Vector3(LIGHT.x * (u - 0.5), 0.17, LIGHT.y * (v - 0.5)), Color(1, 1, 1, 0.6), Vector2(u * 2.0 + x * 2.0, v * 4.0 + sg * 9.0 + (0.0 if aisle else 40.0))]
		FK.quad(sky, p.call(0.0, 0.0), p.call(1.0, 0.0), p.call(1.0, 1.0), p.call(0.0, 1.0), Vector3.DOWN)
	lay.call(aisle, at, b, minf(sg * near, sg * far), maxf(sg * near, sg * far), minf(sg * near, sg * far), maxf(sg * near, sg * far))


# The round skylight over the mountain: a deep hoop through the ridge, sixteen ribs up to a hub, two rings of panes.
static func _eye(k: Dictionary) -> void:
	var tb := FK.s(k, "lf_timber")
	var mid := Vector3(EYE.x, 0, EYE.y)
	var hoop := func(r0: float, r1: float, y0: float, y1: float, col: Color, seed: float) -> void:
		var pr := [[r1, y1, col], [r1, y0 + 0.02, col], [r1 - 0.02, y0, col, true], [r0 + 0.02, y0, col], [r0, y0 + 0.02, col, true], [r0, y1, col]]
		for i in 48:
			var a := TAU * i / 48.0
			var b := TAU * (i + 1) / 48.0
			for j in pr.size() - 1:
				var p: Array = pr[j]
				var q: Array = pr[j + 1]
				var pt := func(e: Array, t: float) -> Array: return [mid + Vector3(cos(t) * e[0], e[1], sin(t) * e[0]), Color(col, 1.0), Vector2(t * r1, e[1] + e[0])]
				var n := Vector2(q[1] - p[1], p[0] - q[0]) * -1.0   # (away from the section's middle)
				var c0 := Vector2((r0 + r1) * 0.5, y1)
				if n.dot(Vector2(p[0] + q[0], p[1] + q[1]) * 0.5 - c0) < 0.0:
					n = -n
				var m := (a + b) * 0.5
				tb.set_smooth_group(900 + j + int(seed * 100.0) * 10)
				tb.set_uv2(Vector2(900 + j, seed))
				FK.quad(tb, pt.call(p, a), pt.call(p, b), pt.call(q, b), pt.call(q, a), Vector3(cos(m) * n.x, n.y, sin(m) * n.x))
	hoop.call(EYE_R - 0.17, EYE_R + 0.13, 10.28, 12.2, HONEY, 0.21)
	hoop.call(EYE_R - 0.27, EYE_R - 0.17, 11.55, 11.8, LIME, 0.32)
	hoop.call(0.42, 0.62, 12.36, 12.7, HONEY, 0.43)
	hoop.call(2.42, 2.52, 12.02, 12.3, LIME, 0.54)
	var up := func(r: float) -> float: return lerpf(12.66, 12.0, r / EYE_R)
	for i in 16:
		var t := TAU * (i + 0.5) / 16.0
		var d := Vector3(cos(t), 0, sin(t))
		beam(tb, mid + d * 0.55 + Vector3.UP * (float(up.call(0.55)) - 0.07), mid + d * (EYE_R - 0.12) + Vector3.UP * (float(up.call(EYE_R)) - 0.07), 0.07, 0.14, LIME, 0.0)
	_beam(k)
	var sky := FK.s(k, "lf_sky")
	FK.grp(sky)
	for i in 32:
		for j in 3:
			var rs := [0.0, 0.55, 2.47, EYE_R]
			var pt := func(r: float, a: int) -> Array: return [mid + Vector3(cos(TAU * a / 32.0) * r, up.call(r), sin(TAU * a / 32.0) * r), Color(1, 1, 1, 0.5), Vector2((a - 1) * 0.5 + 0.001 + (0.0 if a == i else -0.002), j + (0.999 if r == rs[j + 1] else 0.001))]
			if j == 0:
				FK.tri(sky, pt.call(0.0, i), pt.call(rs[1], i), pt.call(rs[1], i + 1), Vector3.DOWN)
			else:
				FK.quad(sky, pt.call(rs[j], i), pt.call(rs[j + 1], i), pt.call(rs[j + 1], i + 1), pt.call(rs[j], i + 1), Vector3.DOWN)


# The noon that comes down through it, as haze shows it: a leaning column round the mountain's top, gone before it touches anything one walks on.
# On every setting (the haze itself is only there on High). UV.y: 1 at the glass, 0 at its foot.
static func _beam(k: Dictionary) -> void:
	var st := FK.s(k, "lf_beam")
	FK.grp(st)
	var at := func(i: int, t: float) -> Array:
		var a := TAU * i / 40.0
		var down := lerpf(9.6, 0.0, t)
		return [Vector3(EYE.x + cos(a) * (EYE_R - 0.35) - down * SUN.x, 11.9 - down, EYE.y + sin(a) * (EYE_R - 0.35) - down * SUN.y), Color(1, 1, 1, 1), Vector2(i / 40.0, t)]
	for i in 40:
		for j in 4:
			var m := TAU * (i + 0.5) / 40.0
			FK.quad(st, at.call(i, j / 4.0), at.call(i + 1, j / 4.0), at.call(i + 1, (j + 1) / 4.0), at.call(i, (j + 1) / 4.0), Vector3(cos(m), 0, sin(m)))


# ---------------------------------------------------------------- the same barn from outside

# Red boards, a slate roof, painted-on windows with noon in them: few large faces, for whoever puts the barn on a map and walks round it. It
# throws no shadow (bucket lf_shell): the light inside comes past it, through the roof lights of the inside's own boards.
const OUT := 0.4                         # how thick the walls are, their solids too
const LIFT := 0.35                       # ...and the roof
const JUT := 0.45                        # how far the roof stands out over them
const SLATE := Color(0.33, 0.32, 0.335, 1.0)
const TRIM := Color(0.9, 0.88, 0.82, 1.0)


# The outside's section, from the ridge down one side to the ground: [z, y, color of the face from here to the next].
static func _section() -> Array:
	var a := NAVE + JUT
	var ya := RIDGE - a * (RIDGE - SPRING) / NAVE + LIFT
	var c := NAVE + 0.14
	var line := func(z: float) -> float: return LEAN - (z - NAVE) * (LEAN - EAVES) / (HZ - NAVE) + LIFT
	var e := HZ + OUT
	return [[0.0, RIDGE + LIFT, SLATE], [a, ya, TRIM], [a, ya - 0.22, TRIM], [c, ya - 0.22, RED], [c, line.call(c), SLATE], [e + JUT, line.call(e + JUT), TRIM], [e + JUT, float(line.call(e + JUT)) - 0.22, TRIM],
			[e, float(line.call(e + JUT)) - 0.22, RED], [e, -0.02, RED]]


static func _outside(k: Dictionary, whole: bool) -> void:
	var st := FK.s(k, "lf_shell")
	var ex := HX + OUT
	var ez := HZ + OUT
	if not whole:   # walls only, their tops closed
		for sg: float in [-1.0, 1.0]:
			var xf := Transform3D(Basis(Vector3.UP, 0.0 if sg > 0.0 else PI), Vector3(0, 0, sg * ez))
			face(st, xf, Rect2(-ex, -0.02, ex * 2.0, EAVES + 0.02), 0.0, RED, Vector2(40.0, 0.0), 0.1)
			var gx := Transform3D(Basis(Vector3.UP, PI * 0.5 * sg), Vector3(sg * ex, 0, 0))
			for z: Array in [[-ez, -NAVE, EAVES, LEAN], [-NAVE, 0.0, SPRING, RIDGE], [0.0, NAVE, RIDGE, SPRING], [NAVE, ez, LEAN, EAVES]]:
				shape(st, gx, [Vector2(z[0], -0.02), Vector2(z[1], -0.02), Vector2(z[1], z[3]), Vector2(z[0], z[2])], 0.0, RED, Vector2(40.0, 0.0), 0.2)
				var c := func(q: float, y: float, x: float) -> Array: return [Vector3(sg * x, y, q), TRIM, Vector2(q, x)]
				FK.grp(st, 0.4)
				FK.quad(st, c.call(z[0], z[2], HX), c.call(z[1], z[3], HX), c.call(z[1], z[3], ex), c.call(z[0], z[2], ex), Vector3.UP)
			for q: float in [-NAVE, NAVE]:   # (the step where the nave begins)
				var c2 := func(y: float, x: float) -> Array: return [Vector3(sg * x, y, q), TRIM, Vector2(x, y)]
				FK.quad(st, c2.call(LEAN, HX), c2.call(SPRING, HX), c2.call(SPRING, ex), c2.call(LEAN, ex), Vector3(0, 0, signf(q)))
			var t := func(x: float, z: float) -> Array: return [Vector3(x, EAVES, sg * z), TRIM, Vector2(x, z)]
			FK.quad(st, t.call(-HX, HZ), t.call(HX, HZ), t.call(HX, ez), t.call(-HX, ez), Vector3.UP)
		return
	var sec := _section()
	for sg: float in [-1.0, 1.0]:
		var run := 0.0
		for i in sec.size() - 1:
			var p := Vector2(sec[i][0], sec[i][1])
			var q := Vector2(sec[i + 1][0], sec[i + 1][1])
			var n := Vector3(0, q.x - p.x, sg * (p.y - q.y)).normalized()
			var len := p.distance_to(q)
			var c := func(x: float, e: Vector2, at: float) -> Array: return [Vector3(x, e.y, sg * e.x), sec[i][2], Vector2(x + 40.0, at)]
			FK.grp(st, 0.11 * i)
			if i > 0:
				FK.quad(st, c.call(-ex, p, run), c.call(ex, p, run), c.call(ex, q, run + len), c.call(-ex, q, run + len), n)
			run += len
		# the gable: under the aisle's roof, and under the nave's
		var gx := Transform3D(Basis(Vector3.UP, PI * 0.5 * sg), Vector3(sg * ex, 0, 0))
		for h: float in [-1.0, 1.0]:
			var low := [Vector2(0, -0.02), Vector2(h * ez, -0.02), Vector2(h * ez, sec[7][1]), Vector2(h * sec[6][0], sec[6][1]), Vector2(h * sec[5][0], sec[5][1]), Vector2(h * sec[4][0], sec[4][1]), Vector2(0, sec[4][1])]
			var high := [Vector2(0, sec[4][1]), Vector2(h * sec[4][0], sec[4][1]), Vector2(h * sec[3][0], sec[3][1]), Vector2(h * sec[2][0], sec[2][1]), Vector2(h * sec[1][0], sec[1][1]), Vector2(0, sec[0][1])]
			shape(st, gx, [low[0], low[1], low[2], Vector2(0, low[2].y)], 0.0, RED, Vector2(40.0, 0.0), 0.2)
			shape(st, gx, [Vector2(0, low[2].y), low[2], low[3], low[4], low[5], low[6]], 0.0, RED, Vector2(40.0, 0.0), 0.2)
			shape(st, gx, high, 0.0, RED, Vector2(40.0, 0.0), 0.2)
	# the nave's roof, round the skylight's hoop
	_round_hole(EYE_R + 0.06, NAVE + JUT, func(x0: float, x1: float, a0: float, b0: float, a1: float, b1: float) -> void:
		if maxf(b0 - a0, b1 - a1) > 0.001:
			var c := func(x: float, z: float) -> Array: return [Vector3(x, RIDGE - absf(z) * (RIDGE - SPRING) / NAVE + LIFT, z), SLATE, Vector2(x + 40.0, absf(z))]
			FK.grp(st, 0.05)
			FK.quad(st, c.call(x0, a0), c.call(x1, a1), c.call(x1, b1), c.call(x0, b0), Vector3.UP), ex)
	# the skylight's glass
	var sky := FK.s(k, "lf_sky")
	FK.grp(sky)
	var pt := func(rr: float, i: int) -> Array: return [Vector3(EYE.x + cos(TAU * i / 48.0) * rr, lerpf(12.82, 12.2, rr / (EYE_R + 0.13)), EYE.y + sin(TAU * i / 48.0) * rr), Color(1, 1, 1, 0.6), Vector2(i / 3.0, rr * 0.6)]
	for i in 48:
		FK.tri(sky, pt.call(0.0, i), pt.call(EYE_R + 0.13, i), pt.call(EYE_R + 0.13, i + 1), Vector3.UP)
	# windows and roof lights: a white frame painted on, noon in it
	for sg: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3.UP, 0.0 if sg > 0.0 else PI), Vector3(0, 0, sg * ez))
		for x: float in [-24.5, -17.5, -10.5, 10.5, 17.5, 24.5]:
			_pane(k, side, Rect2(x - 0.75, 1.75, 1.5, 3.4), Vector2(3, 6))
		var clere := Transform3D(side.basis, Vector3(0, 0, sg * (NAVE + 0.14)))
		for x: float in [-24.5, -17.5, -10.5, 0.0, 10.5, 17.5, 24.5]:
			_pane(k, clere, Rect2(x - 1.6, 8.38, 3.2, 0.6), Vector2(6, 1))
		var gable := Transform3D(Basis(Vector3.UP, PI * 0.5 * sg), Vector3(sg * ex, 0, 0))
		for r: Rect2 in [Rect2(-18.75, 1.65, 1.5, 3.4), Rect2(17.25, 1.65, 1.5, 3.4), Rect2(-1.2, 5.1, 2.4, 5.0), Rect2(-6.65, 5.1, 1.9, 4.0), Rect2(4.75, 5.1, 1.9, 4.0)]:
			_pane(k, gable, r, Vector2(4, 7))
		var slope := atan2(LEAN - EAVES, HZ - NAVE)
		var on := Transform3D(side.basis * Basis(Vector3.RIGHT, slope - PI * 0.5), Vector3(0, roof_y(18.0) + LIFT, sg * 18.0))
		for x: float in BAYS:
			_pane(k, on, Rect2(x - 0.75, -1.6, 1.5, 3.2), Vector2(2, 4))
		on = Transform3D(side.basis * Basis(Vector3.RIGHT, atan2(RIDGE - SPRING, NAVE) - PI * 0.5), Vector3(0, roof_y(NAVE_LIGHT) + LIFT, sg * NAVE_LIGHT))
		for x: float in NAVE_BAYS:
			_pane(k, on, Rect2(x - 0.75, -1.6, 1.5, 3.2), Vector2(2, 4))
	# the great doors, shut
	var south := Transform3D(Basis.IDENTITY, Vector3(0, 0, ez))
	F.board(st, south * Vector3(0, 2.2, 0.04), Vector3(5.0, 4.44, 0.08), TRIM, 1, 0.0, 0.0)
	for sg: float in [-1.0, 1.0]:
		face(st, south, Rect2(-2.36 if sg < 0.0 else 0.06, 0.16, 2.3, 4.1), 0.1, RED.darkened(0.15), Vector2(40.0, 0.0), 0.6)
		for y: float in [0.16, 2.05, 4.06]:
			F.board(st, south * Vector3(sg * 1.21, y + 0.1, 0.12), Vector3(2.3, 0.2, 0.06), TRIM, 0, 0.0, 0.0)
		for y: float in [0.36, 2.25]:
			beam(st, south * Vector3(sg * 0.1, y, 0.12), south * Vector3(sg * 2.32, y + 1.76, 0.12), 0.05, 0.16, TRIM, 0.0)


static func _pane(k: Dictionary, xf: Transform3D, r: Rect2, n: Vector2) -> void:
	face(FK.s(k, "lf_shell"), xf, r.grow(0.14), 0.02, TRIM, Vector2(40.0, 0.0), 0.7)
	var c := func(x: float, y: float) -> Array: return [xf * Vector3(lerpf(r.position.x, r.end.x, x), lerpf(r.position.y, r.end.y, y), 0.045), Color(1, 1, 1, 0.6), Vector2(x, y) * n + Vector2(r.position.x + 60.0, 9.0).floor() * 7.0]
	var sky := FK.s(k, "lf_sky")
	FK.grp(sky)
	FK.quad(sky, c.call(0.0, 0.0), c.call(1.0, 0.0), c.call(1.0, 1.0), c.call(0.0, 1.0), xf.basis.z)


static func barn_solids(whole: bool) -> Array:
	var out := [_box(-HX, HX, -0.4, 0.02, -HZ, HZ)]
	var under := EAVES if not whole else EAVES + 0.2
	for sg: float in [-1.0, 1.0]:
		out.append(_box(-HX - OUT, HX + OUT, -0.4, under, sg * HZ, sg * (HZ + OUT)))
		out.append(_box(sg * HX, sg * (HX + OUT), -0.4, under, -HZ, HZ))
		for h: float in [-1.0, 1.0]:   # (the gable over that: under the aisle's roof, under the nave's)
			var pts := []
			for x: float in [sg * HX, sg * (HX + OUT)]:
				pts.append_array([Vector3(x, under, 0), Vector3(x, under, h * HZ), Vector3(x, LEAN, h * NAVE), Vector3(x, LEAN, 0)])
			out.append(_hull(pts))
			pts = []
			for x: float in [sg * HX, sg * (HX + OUT)]:
				pts.append_array([Vector3(x, LEAN, 0), Vector3(x, LEAN, h * NAVE), Vector3(x, SPRING, h * NAVE), Vector3(x, RIDGE, 0)])
			out.append(_hull(pts))
		for x: float in POSTS:
			out.append(_box(x - 0.16, x + 0.16, 0.32, SPRING if whole else 4.6, sg * NAVE - 0.16, sg * NAVE + 0.16))
			out.append(_box(x - 0.25, x + 0.25, 0.0, 0.32, sg * NAVE - 0.25, sg * NAVE + 0.25))
		if whole:
			out.append(_box(-HX, HX, LEAN - 0.42, SPRING, sg * NAVE - 0.14, sg * NAVE + 0.14))
			for q: Array in [[0.0, RIDGE, NAVE + JUT, RIDGE - (NAVE + JUT) * (RIDGE - SPRING) / NAVE], [NAVE, LEAN, HZ + OUT + JUT, LEAN - (HZ + OUT + JUT - NAVE) * (LEAN - EAVES) / (HZ - NAVE)]]:
				var pts := []
				for x: float in [-HX - OUT, HX + OUT]:
					pts.append_array([Vector3(x, q[1], sg * q[0]), Vector3(x, q[1] + LIFT, sg * q[0]), Vector3(x, q[3], sg * q[2]), Vector3(x, q[3] + LIFT, sg * q[2])])
				out.append(_hull(pts))
	if whole:
		var dome := [Vector3(EYE.x, 12.82, EYE.y)]
		for i in 16:
			for y: float in [11.4, 12.2]:
				dome.append(Vector3(EYE.x + cos(TAU * i / 16.0) * (EYE_R + 0.13), y, EYE.y + sin(TAU * i / 16.0) * (EYE_R + 0.13)))
		out.append(_hull(dome))
		for x: float in POSTS:
			out.append(_box(x - 0.12, x + 0.12, SPRING - 0.17, SPRING + 0.13, -NAVE, NAVE))
			out.append(_box(x - 0.11, x + 0.11, SPRING + 0.13, RIDGE, -0.13, 0.13))
	return out


# ---------------------------------------------------------------- walls that stand free in the hall

# The hole in a wall w x h: what = "wall" (none), "opening", "hatch", "vent".
static func hole(w: float, h: float, what: String) -> Rect2:
	match what:
		"hatch": return Rect2(-HATCH.x * 0.5, 0.0, HATCH.x, HATCH.y)
		"vent": return Rect2(-VENT.x * 0.5, 0.0, VENT.x, VENT.y)
		"opening":
			var o := maxf(w - 1.2, 1.2)
			return Rect2(-o * 0.5, 0.0, o, minf(2.75, h - 0.5))
	return Rect2()


static func wall(k: Dictionary, w: float, h: float, what: String) -> void:
	var o := hole(w, h, what)
	_boards(k, w, h, [o] if o.size.x > 0.0 else [], what in ["opening", "hatch", "vent"])
	match what:
		"hatch", "vent":
			for turn_: float in [0.0, PI]:
				# (both sides' linings go all the way through: the one at the back is a hair smaller, so that they lie in no plane together)
				FK.place(k, Transform3D(Basis(), Vector3(0, 0, HT - Room.HT)) if turn_ == 0.0 else Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(0.9975, 0.9975, 1.0)), Vector3(0, -0.002, Room.HT - HT)), func(kk: Dictionary) -> void:
					if what == "hatch":
						Room._hatch(kk, w)
					else:
						Room._vent(kk))
		"opening":
			_doorway(k, o)


# The wall itself: red below, whitewash above, on both sides; posts, a rail, a cap. `holes`: what is left out of it.
static func _boards(k: Dictionary, w: float, h: float, holes: Array, framed := false) -> void:
	var pt := FK.s(k, "lf_paint")
	var tb := FK.s(k, "lf_timber")
	var hw := w * 0.5
	for sd: float in [0.0, PI]:
		var xf := Transform3D(Basis(Vector3.UP, sd), Vector3.ZERO)
		for part: Array in [[Rect2(-hw, 0, w, DADO), RED], [Rect2(-hw, DADO, w, h - DADO), LIME]]:
			var rest := [part[0]]
			for o: Rect2 in holes:
				var turned := o if sd == 0.0 else Rect2(-o.end.x, o.position.y, o.size.x, o.size.y)
				var left := []
				for r: Rect2 in rest:
					left.append_array(W._less(r, turned))
				rest = left
			for r: Rect2 in rest:
				if r.size.x > 0.002 and r.size.y > 0.002:
					face(pt, xf, r, HT, part[1], Vector2(20.0 + hw, 0.0), 0.15)
		var n := maxi(1, roundi(w / 2.2))
		for i in n + 1:   # posts (half ones at the ends: the next wall has the other half)
			var x := -hw + w * i / n
			var half := i == 0 or i == n
			var x0 := clampf(x - 0.07, -hw, hw)
			var x1 := clampf(x + 0.07, -hw, hw)
			if holes.any(func(o: Rect2) -> bool: return x1 > (o.position.x if sd == 0.0 else -o.end.x) - 0.12 and x0 < (o.end.x if sd == 0.0 else -o.position.x) + 0.12) and not half:
				continue
			bar(tb, xf, Rect2(x0, 0, x1 - x0, h - 0.09), HT, HT + POST, HONEY, false)   # (up into the cap)
		for y: Array in [[DADO - 0.04, 0.08, 0.05], [0.0, 0.16, 0.02]]:   # the rail and the skirting
			var spans := [Vector2(-hw, hw)]
			for o: Rect2 in holes:
				var a: float = (o.position.x if sd == 0.0 else -o.end.x) - 0.11
				var b: float = (o.end.x if sd == 0.0 else -o.position.x) + 0.11
				var cut := []
				for s: Vector2 in spans:
					if b <= s.x or a >= s.y or o.end.y < y[0]:
						cut.append(s)
						continue
					if a > s.x:
						cut.append(Vector2(s.x, a))
					if b < s.y:
						cut.append(Vector2(b, s.y))
				spans = cut
			for s: Vector2 in spans:
				bar(tb, xf, Rect2(s.x, y[0], s.y - s.x, y[1]), HT, HT + float(y[2]), HONEY if y[0] > 0.0 else HONEY_DARK, true)
				for sg: float in [-1.0, 1.0]:   # (closed where the wall ends, as far as it stands out of the end post)
					var out := float(y[2]) - POST
					if out > 0.0 and absf((s.y if sg > 0.0 else s.x) - sg * hw) < 0.001:
						face(tb, xf * Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * hw, 0, 0)), Rect2(-HT - POST - out if sg > 0.0 else HT + POST, y[0], out, y[1]), 0.0, HONEY)
	F.board(tb, Vector3(0, h - 0.05, 0), Vector3(w, 0.1, HT * 2.0 + 0.1), HONEY, 0, 0.01, 0.014)
	for sg: float in [-1.0, 1.0]:   # its ends
		var e := Transform3D(Basis(Vector3.UP, sg * PI * 0.5), Vector3(sg * hw, 0, 0))
		face(tb, e, Rect2(-HT, 0, HT * 2.0, h - 0.1), 0.0, HONEY)
	for o: Rect2 in holes:   # and the inside of the holes
		if framed:
			continue
		for sg: float in [-1.0, 1.0]:
			face(tb, Transform3D(Basis(Vector3.UP, -sg * PI * 0.5), Vector3(sg * o.size.x * 0.5 + o.get_center().x, 0, 0)), Rect2(-HT, 0, HT * 2.0, o.end.y), 0.0, HONEY_DARK)
		face(tb, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(o.get_center().x, o.end.y, 0)), Rect2(-o.size.x * 0.5, -HT, o.size.x, HT * 2.0), 0.0, HONEY_DARK)


static func _doorway(k: Dictionary, o: Rect2) -> void:
	var tb := FK.s(k, "lf_timber")
	for sg: float in [-1.0, 1.0]:
		F.board(tb, Vector3(sg * (o.size.x * 0.5 + 0.07), o.end.y * 0.5, 0), Vector3(0.2, o.end.y, HT * 2.0 + 0.12), HONEY, 1, 0.014, 0.016)
		beam(tb, Vector3(sg * o.size.x * 0.5, o.end.y - 0.42, 0), Vector3(sg * (o.size.x * 0.5 - 0.44), o.end.y + 0.02, 0), 0.11, 0.12, HONEY, 0.0)
	F.board(tb, Vector3(0, o.end.y + 0.11, 0), Vector3(o.size.x + 0.62, 0.24, HT * 2.0 + 0.14), HONEY, 0, 0.014, 0.016)


# Where the baggage loop goes through a wall: two hatches with rubber strips in them, a board over each.
static func beltgate(k: Dictionary, w: float, h: float) -> void:
	var holes := []
	for sg: float in [-1.0, 1.0]:
		holes.append(Rect2(sg * LANE - LANE_W * 0.5, 0.0, LANE_W, LANE_TOP))
	_boards(k, w, h, holes)
	var br := FK.s(k, "lf_brass")
	for o: Rect2 in holes:
		var x := o.get_center().x
		for face_: float in [0.0, PI]:
			var xf := Transform3D(Basis(Vector3.UP, face_), Vector3(x, 0, 0))
			for sg: float in [-1.0, 1.0]:
				F.board(br, xf * Vector3(sg * (LANE_W * 0.5 + 0.03), LANE_TOP * 0.5, HT + 0.012), Vector3(0.1, LANE_TOP, 0.03), W.al(Room.BRASS, 0.2), 1, 0.006, 0.0, xf.basis)
			F.board(br, xf * Vector3(0, LANE_TOP + 0.045, HT + 0.012), Vector3(LANE_W + 0.16, 0.1, 0.034), W.al(Room.BRASS, 0.2), 0, 0.006, 0.0, xf.basis)
			var at := xf * Vector3(0, LANE_TOP + 0.36, HT)
			F.board(FK.s(k, "lf_lacquer"), at + xf.basis.z * 0.02, Vector3(1.34, 0.34, 0.036), Color(0.12, 0.3, 0.27, 1.0), 0, 0.008, 0.0, xf.basis)
			W.word(FK.s(k, "lf_lacquer"), "BAGGAGE", Transform3D(xf.basis, at), Vector3(0, 0, 0.0395), 0.17, LIME, 1.12)
		for i in 11:   # the strips hang a little askew
			var sx := x + (i - 5) * (LANE_W - 0.06) / 11.0
			var lean := 0.05 * sin(i * 2.7 + x)
			F.board(FK.s(k, "lf_lacquer"), Vector3(sx, LANE_TOP - 0.21 + 0.02 * sin(i * 4.1), lean * 0.21), Vector3(0.2, 0.4, 0.012), Color(0.1, 0.1, 0.105, 1.0), 1, 0.003, 0.0, Basis(Vector3.RIGHT, -lean))


static func wall_solids(w: float, h: float, what: String) -> Array:
	var hw := w * 0.5
	if what == "beltgate":
		var a := LANE - LANE_W * 0.5
		var b := LANE + LANE_W * 0.5
		return [_box(-hw, -b, 0, h, -HT, HT), _box(-a, a, 0, h, -HT, HT), _box(b, hw, 0, h, -HT, HT), _box(-b, -a, LANE_TOP, h, -HT, HT), _box(a, b, LANE_TOP, h, -HT, HT)]
	var o := hole(w, h, what)
	if o.size.x <= 0.0:
		return [_box(-hw, hw, 0, h, -HT, HT)]
	return [_box(-hw, o.position.x, 0, h, -HT, HT), _box(o.end.x, hw, 0, h, -HT, HT), _box(o.position.x, o.end.x, o.end.y, h, -HT, HT)]


# ---------------------------------------------------------------- the great doors, shut

static func doors(k: Dictionary) -> void:
	var pt := FK.s(k, "lf_paint")
	var tb := FK.s(k, "lf_timber")
	var ir := FK.s(k, "lf_iron")
	var w := DOORS.x
	var h := DOORS.y
	var z := -DOORS.z * 0.5
	for sg: float in [-1.0, 1.0]:
		F.board(tb, Vector3(sg * (w * 0.5 - 0.11), h * 0.5 - 0.01, 0), Vector3(0.22, h - 0.02, 0.22), HONEY, 1, 0.012, 0.016)   # (up into the beam over them)
		var x0 := 0.012
		var x1 := w * 0.5 - 0.23
		var leaf := Transform3D(Basis(), Vector3((x0 + x1) * 0.5 * sg, 0, 0))
		var lw := x1 - x0
		var lh := h - 0.32
		face(pt, leaf, Rect2(-lw * 0.5, 0.05, lw, lh), z + 0.1, RED, Vector2(9.0 + sg, 0.0), 0.6)
		face(pt, leaf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Rect2(-lw * 0.5, 0.05, lw, lh), -z - 0.0997, RED, Vector2(9.0 + sg, 0.0), 0.6)
		for y: float in [0.16, lh * 0.5, lh - 0.06]:   # white ledges, and a brace in each half
			F.board(tb, leaf * Vector3(0, y, z + 0.125), Vector3(lw - 0.006, 0.19, 0.05), LIME, 0, 0.006, 0.0)
		for s2: float in [-1.0, 1.0]:
			F.board(tb, leaf * Vector3(s2 * (lw * 0.5 - 0.08), 0.05 + lh * 0.5, z + 0.12), Vector3(0.16, lh, 0.04), LIME, 1, 0.006, 0.0)
		for y: Array in [[0.26, lh * 0.5 - 0.1], [lh * 0.5 + 0.1, lh - 0.16]]:
			var a := Vector3(-sg * (lw * 0.5 - 0.18), y[0], z + 0.115)
			var b := Vector3(sg * (lw * 0.5 - 0.18), y[1], z + 0.115)
			beam(tb, leaf * a, leaf * b, 0.03, 0.17, LIME, 0.0)
		for y: float in [0.7, lh - 0.7]:   # strap hinges
			F.board(ir, Vector3(sg * (x1 - 0.42), y, z + 0.15), Vector3(0.95, 0.075, 0.012), Color(0.13, 0.13, 0.14, 0.4), 0, 0.003, 0.0)
			FK.sweep(ir, [Vector3(sg * (x1 + 0.03), y - 0.09, z + 0.16), Vector3(sg * (x1 + 0.03), y + 0.09, z + 0.16)], [0.026, 0.026], Color(0.13, 0.13, 0.14, 0.4), 10)
			for i in 3:
				F.screw(ir, Vector3(sg * (x1 - 0.1 - 0.3 * i), y, z + 0.156), Vector3.BACK, 0.014, Color(0.2, 0.2, 0.21, 0.3), i * 0.7)
		for y: float in [1.26]:   # what the bar lies in
			F.board(ir, Vector3(sg * 0.95, y, z + 0.2), Vector3(0.07, 0.26, 0.1), Color(0.13, 0.13, 0.14, 0.4), 1, 0.006, 0.0)
	F.board(tb, Vector3(0, h - 0.13, 0), Vector3(w + 0.2, 0.26, 0.24), HONEY, 0, 0.012, 0.016)
	F.board(tb, Vector3(0.04, 1.27, z + 0.225), Vector3(3.3, 0.17, 0.09), HONEY_DARK, 0, 0.012, 0.016, Basis(Vector3.BACK, 0.006))


static func doors_solids() -> Array:
	return [_box(-DOORS.x * 0.5, DOORS.x * 0.5, 0, DOORS.y, -DOORS.z * 0.5, DOORS.z * 0.5 - 0.02)]


static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5]


static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO]
