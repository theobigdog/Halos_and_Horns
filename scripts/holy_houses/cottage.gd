# (Ted, Dec 19: "If you can't enter it. Shut the door": both front doors are shut now, whatever is said of them below.)
# Heavenly / Hellish Cottage (solid), note #25 rebuild. The walk-in cottage (house_cottage.gd) closed up by the core:
# a 7 x 6 m lime-rendered cottage (walls x +-3.5, z +-3.0 outer faces, 3.1 high) on a fieldstone footing (faces 0.04
# proud, 0.55 high), oak corner posts, a deep thatch with half-hipped ends (top surface y = 6.344 - 0.9 |z|, 0.484
# thick measured upright; eaves z +-3.5 at y 3.194; verges x +-3.8; half-hips from y 4.844 up to x +-2.8625), a straw
# ridge roll (top 6.594, ends x +-2.98, its outer foot at |z| 0.6, y 5.98), a fieldstone stack (x 2.35..3.1,
# z -2.745..-2.1, cap 6.15..6.25) with two pots, a stable door (x -1.3, 1.7 wide, 2.65 high) whose four half-leaves
# already stand open into the house (drawn in the walk-in's Dressing at 60 / 67 degrees: no door-leaf nodes), board
# shutters folded back, a window box under the front window, a lantern by the door.
#
# Who lives here. Heaven: an old beekeeping couple, the cottage loved for fifty years. The thatch is new golden reed,
# combed smooth, with a block-cut ridge (points along its foot, hazel liggers and crossed spars) and a straw dove on
# each end of the ridge (a thin gilt halo over each); real white doves sit on the roll; the stove is lit (a soft
# curl of smoke from the flue). The render is fresh limewash (Gilded: warm cream under honey thatch), the footing
# clean, the glass clear (Gilded: the top lights leaded with soft stained diamonds). The stable door stands wide,
# white roses trained round it; a bench by the door with a jar of honey and a basket of manna loaves; a besom
# leaning by the swept step; white lilies and roses in the window box, ivy trailing; a white rose up the left wall;
# golden straw skeps on a bee bench along the right wall (a few gilt bees at their doors); an oak water butt with
# brass hoops; white hollyhocks along the back.
# Hell: the same cottage left to rot and taken by a hag-demon. The thatch is black-brown and rotten, furrowed where
# the water ran, mouldy, charred round two holes burnt through it (the rafters and charred battens showing, the dark
# roof space under them); clumps of it have slipped off the eaves and lie at the foot; spars stick out of the split
# ridge; dead weeds grow from it; a raven sits on the roll. One pot is broken off the stack (its shards below), the
# other cracked. The oxblood limewash is flaking, the render fallen away in patches to the daub and wattle, damp
# streaks from the eaves, mould at the foot, soot plumes over the openings, settlement cracks from their corners.
# The door hangs off: the upper left half dangles from its top strap, the lower left half leans against the wall
# outside, the right upper half is gone (its straps torn on the jamb); a horned skull over the door. The front window
# boarded, its left shutter hanging by one hinge; dead stalks in the box; dead brambles round the door and up the
# corners; the bee bench broken, its skeps rotted, one fallen; a hornets' nest under the right verge; the water butt
# sprung, black water; dead hollyhock stalks; fallen render, daub, stones and straw round the foot; cobwebs; the
# lantern's light sick.
# Condition is this file's own (the walk-in's materials have no `cond` dial): adjust() gives the thatch, the render
# and the glass own shaders on cached copies of the walk-in's meshes, hell an overlay (soot, grime, peeling) on the
# stone, timber and paint, and cuts the base's door leaves, one shutter and one pot out of hell's Dressing copy.
extends RefCounted

const BK = preload("res://scripts/holy_houses/bird_kit.gd")
const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const CW = preload("res://scripts/cobweb.gd")
const HH = preload("res://scripts/holy_houses.gd")
const RM = preload("res://scripts/refined_models.gd")
const B12 = preload("res://scripts/finish2_b12.gd")
const HC = preload("res://scripts/house_cottage.gd")

const HW := 3.5
const HD := 3.0
const R := 6.3443        # the slopes' top surface at the ridge line
const PITCH := 0.9
const SL := 1.34536      # sqrt(1 + PITCH^2)
const TV := 0.4843       # the thatch's thickness, measured upright
const E := 3.1943
const ZE := 3.5
const X := 3.8
const YC := 4.8443
const XR := 2.8625
const ROLL := 6.5943
const STACK := [2.35, 3.1, -2.745, -2.1, 6.15]
const POT1 := Vector3(2.875, 6.25, -2.4225)   # the taller pot's foot (broken off in hell)
const POT0 := Vector3(2.575, 6.25, -2.4225)
const DX := -1.3
# [side, u, width, bottom, top, state]
const WINDOWS := [["front", 1.6, 1.3, 1.0, 2.2, 0], ["back", 0.0, 1.4, 1.0, 2.2, 1], ["left", 0.0, 1.2, 1.0, 2.2, 1],
		["right", 0.3, 1.2, 1.0, 2.2, 2]]
# hell's holes burnt through the thatch: [x, |z|, radius, side (+1 front slope, -1 back)]
const HOLES := [[1.1, 1.75, 0.42, 1.0], [-1.5, 1.55, 0.5, -1.0]]
# soot plumes over the openings: [side id (0 front 1 back 2 right 3 left), u, half width, head, sill, weight]
const OPS := [[0, -1.3, 0.85, 2.65, 0.15, 1.5], [0, 1.6, 0.65, 2.2, 1.0, 0.8], [1, 0.0, 0.7, 2.2, 1.0, 1.0],
		[2, 0.3, 0.6, 2.2, 1.0, 0.7], [3, 0.0, 0.6, 2.2, 1.0, 1.1]]
# settlement cracks from the openings' corners: [side id, u0, y0, u1, y1]
const CRACKS := [[0, 0.8, 2.36, 0.28, 3.02], [0, 2.4, 0.95, 2.96, 0.42], [0, -0.42, 2.68, 0.06, 3.06],
		[1, -0.72, 2.25, -1.38, 3.02], [1, 0.72, 0.95, 1.3, 0.4], [2, -0.32, 2.25, -0.95, 3.08], [2, 0.2, 3.3, -0.35, 4.3],
		[3, 0.62, 2.25, 1.2, 3.05], [3, -0.62, 0.95, -1.2, 0.48]]

const GOLD := Color(0.96, 0.8, 0.42)
const WHITE := Color(0.97, 0.96, 0.93)
const LEAF := Color(0.24, 0.42, 0.2)
const IRON := Color(0.11, 0.1, 0.09)
const RUST := Color(0.3, 0.15, 0.08)
const DEAD := Color(0.24, 0.19, 0.15)
const RAVEN := Color(0.035, 0.035, 0.045)
# heaven's straw (the thatch, the ridge, the skeps) by look; hell's rotten straw by look (sRGB)
const STRAW := [Color(0.76, 0.55, 0.25), Color(0.72, 0.47, 0.2)]
const RIDGE_STRAW := [Color(0.84, 0.63, 0.33), Color(0.8, 0.54, 0.27)]
const ROT := [Color(0.27, 0.19, 0.12), Color(0.33, 0.25, 0.2)]
const LIME := [Vector3(0.97, 0.96, 0.92), Vector3(0.97, 0.89, 0.73)]


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150 + look + (0 if hv else 100)
	if hv:
		_heaven(k, look, rng)
	else:
		_hell(k, look, rng)
	# the lantern by the door (the house's own is cut away in _remat)
	LK.wall(k, LAMP + Vector3(0, 0.36, -0.285), Vector3.BACK, "holy" if hv else "hell", true, 0.0 if hv else 0.09)


# ---------------------------------------------------------------- places

static func _out(side: String) -> Vector3:
	match side:
		"front": return Vector3.BACK
		"back": return Vector3.FORWARD
		"right": return Vector3.RIGHT
	return Vector3.LEFT


# A point on a wall: u along it (x on front and back, z on the sides), y up, `out` off the render's face.
static func _p(side: String, u: float, y: float, out: float) -> Vector3:
	match side:
		"front": return Vector3(u, y, HD + out)
		"back": return Vector3(u, y, -HD - out)
		"right": return Vector3(HW + out, y, u)
	return Vector3(-HW - out, y, u)


static func _along(side: String) -> Vector3:
	return Vector3.RIGHT if side == "front" or side == "back" else Vector3.BACK


# Right-handed: x level along the face, y up, z out of it.
static func _bas(side: String) -> Basis:
	var o := _out(side)
	return Basis(Vector3.UP.cross(o), Vector3.UP, o)


# A basis whose y is `ax` (lathes turned round any axis).
static func _yb(ax: Vector3) -> Basis:
	ax = ax.normalized()
	var x := (Vector3.FORWARD if absf(ax.y) > 0.9 else Vector3.UP).cross(ax).normalized()
	return Basis(x, ax, x.cross(ax).normalized())


# The slope's normal and down-slope direction (sz +1 the front slope, -1 the back); a point on it at x, |z| = s, d
# off the top surface along the normal.
static func _sn(sz: float) -> Vector3:
	return Vector3(0, 1, sz * PITCH) / SL


static func _sd(sz: float) -> Vector3:
	return Vector3(0, -PITCH, sz) / SL


static func _sp(x: float, s: float, sz: float, d: float) -> Vector3:
	return Vector3(x, R - PITCH * s, sz * s) + _sn(sz) * d


static func _jit(c: Color, rng: RandomNumberGenerator, a := 0.08) -> Color:
	var f := 1.0 + rng.randf_range(-a, a)
	return Color(clampf(c.r * f, 0, 1), clampf(c.g * f, 0, 1), clampf(c.b * f, 0, 1), c.a)


# A hole's ragged edge (the same in the thatch shader): its radius at angle a, as a share of the mean.
static func _rag(a: float) -> float:
	return 1.0 + 0.18 * sin(3.0 * a + 1.3) + 0.1 * sin(5.0 * a + 0.4) + 0.06 * sin(9.0 * a + 2.1)


# k.tube through pts, broken into separate capped tubes at a joint so sharp that the rings there would fold (a
# segment running back against the joint's averaged ring turns its faces inside out).
static func _tube(k, st: SurfaceTool, pts: Array, r: float, col: Color, n: int) -> void:
	var run := [pts[0]]
	for i in range(1, pts.size()):
		run.append(pts[i])
		if i < pts.size() - 1:
			var t: Vector3 = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
			if ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).dot(t) < 3.0 * r or ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).dot(t) < 3.0 * r:
				k.tube(st, run, r, col, n)
				run = [pts[i]]
	k.tube(st, run, r, col, n)


# An ellipsoid at c, half-sizes r along bas's axes.
static func _ell(k, st: SurfaceTool, c: Vector3, bas: Basis, r: Vector3, col: Color, lat := 4, lon := 8) -> void:
	var pt := func(i: int, j: int) -> Vector3:
		var t := PI * i / lat
		var a := TAU * j / lon
		return c + bas * Vector3(cos(a) * sin(t) * r.x, -cos(t) * r.y, sin(a) * sin(t) * r.z)
	k.grp(st)
	for i in lat:
		for j in lon:
			var v00: Vector3 = pt.call(i, j)
			var v01: Vector3 = pt.call(i, j + 1)
			var v10: Vector3 = pt.call(i + 1, j)
			var v11: Vector3 = pt.call(i + 1, j + 1)
			var out := (v00 + v11) * 0.5 - c
			if i == 0:
				k.tri(st, v00, v10, v11, col, out)
			elif i == lat - 1:
				k.tri(st, v00, v10, v01, col, out)
			else:
				k.quad(st, v00, v10, v11, v01, col, out)


# ---------------------------------------------------------------- heaven

static func _heaven(k, look: int, rng: RandomNumberGenerator) -> void:
	_block_ridge(k, look)
	for sx: float in [-1.0, 1.0]:
		_straw_dove(k, sx, look)
	_dove(k, Vector3(-1.25, ROLL - 0.02, 0.0), Vector3(0.3, 0, 1.0))
	_dove(k, Vector3(-0.85, ROLL - 0.02, 0.02), Vector3(-0.5, 0, 1.0))
	_dove(k, Vector3(1.55, ROLL - 0.02, -0.02), Vector3(0.6, 0, -1.0))
	_smoke(k)
	_door_roses(k, rng)
	# a white rose up the left wall by the front corner
	for c in 3:
		var u0 := 2.2 + (c - 1) * 0.12
		var pts := []
		for j in 7:
			var t := j / 6.0
			pts.append(_p("left", u0 + (c - 1) * 0.28 * sqrt(t) + 0.05 * sin(t * 6.0 + c), 0.03 + 2.85 * t - 0.2 * absf(c - 1) * t, 0.085))
		_cane(k, pts, Vector3.LEFT, 0.009 if c == 1 else 0.007, true, rng)
	_box_flowers(k, rng)
	_bench(k, look, rng)
	_besom(k)
	_skeps(k, look, rng, true)
	_water_butt(k, true, rng)
	_hollyhocks(k, true, rng)


# The block-cut ridge: a second coat of straw laid over the ridge's foot on each slope, its lower edge cut in points,
# held by two hazel liggers with crossed spars between them; its top tucked under the roll.
static func _block_ridge(k, look: int) -> void:
	var st: SurfaceTool = k.st("own_straw")
	var top: Color = RIDGE_STRAW[look]
	var cut := Color(top.r * 0.85, top.g * 0.82, top.b * 0.78, 0.0)
	var x0 := -2.62
	var x1 := 2.62
	var s_top := 0.46
	var s_notch := 1.02
	var s_point := 1.3
	var n := 30
	for sz: float in [-1.0, 1.0]:
		var nrm := _sn(sz)
		var dn := _sd(sz)
		var td := func(s: float) -> float: return 0.085 - 0.02 * (s - s_top) / (s_point - s_top)
		for i in n:
			var xa := lerpf(x0, x1, float(i) / n)
			var xb := lerpf(x0, x1, float(i + 1) / n)
			var sa := s_notch if i % 2 == 0 else s_point
			var sb := s_point if i % 2 == 0 else s_notch
			var tc := top.darkened(0.04 if i % 4 == 1 else 0.0)
			# the top: two rows, so the straw bulges a little over the liggers
			var sm := 0.8
			k.quad(st, _sp(xa, s_top, sz, td.call(s_top)), _sp(xb, s_top, sz, td.call(s_top)), _sp(xb, sm, sz, td.call(sm)), _sp(xa, sm, sz, td.call(sm)), tc, nrm)
			k.quad(st, _sp(xa, sm, sz, td.call(sm)), _sp(xb, sm, sz, td.call(sm)), _sp(xb, sb, sz, td.call(sb)), _sp(xa, sa, sz, td.call(sa)), tc, nrm)
			# the cut edge
			var a1 := _sp(xa, sa, sz, td.call(sa))
			var b1 := _sp(xb, sb, sz, td.call(sb))
			var a0 := _sp(xa, sa, sz, -0.03)
			var b0 := _sp(xb, sb, sz, -0.03)
			var o := (b1 - a1).cross(nrm).normalized()
			if o.dot(dn) < 0.0:
				o = -o
			k.quad(st, a1, b1, b0, a0, cut, o)
		for e: float in [x0, x1]:
			k.quad(st, _sp(e, s_top, sz, td.call(s_top)), _sp(e, s_notch, sz, td.call(s_notch)), _sp(e, s_notch, sz, -0.03), _sp(e, s_top, sz, -0.03), cut, Vector3(signf(e), 0, 0))
		# hazel: two liggers along the ridge, crossed spars between them (the "\" ones bowed over the "/")
		var hz: SurfaceTool = k.st("paint")
		var hc := Color(0.55, 0.42, 0.26) if look == 0 else Color(0.5, 0.36, 0.2)
		var sl1 := 0.66
		var sl2 := 0.96
		for s: float in [sl1, sl2]:
			k.tube(hz, [_sp(x0 + 0.06, s, sz, td.call(s) + 0.011), _sp(x1 - 0.06, s, sz, td.call(s) + 0.011)], 0.011, hc, 6)
		var nsp := 14
		for i in nsp:
			var xa := lerpf(x0 + 0.12, x1 - 0.12, float(i) / nsp)
			var xb := lerpf(x0 + 0.12, x1 - 0.12, float(i + 1) / nsp)
			var sa := sl1 + 0.012
			var sb := sl2 - 0.012
			k.tube(hz, [_sp(xa, sa, sz, td.call(sa) + 0.004), _sp(xb, sb, sz, td.call(sb) + 0.004)], 0.0075, hc.darkened(0.08), 5)
			var sm := (sa + sb) * 0.5
			k.tube(hz, [_sp(xb, sa, sz, td.call(sa) + 0.004), _sp((xa + xb) * 0.5, sm, sz, td.call(sm) + 0.024), _sp(xa, sb, sz, td.call(sb) + 0.004)], 0.0075, hc, 5)


# A straw dove on a straw boss at an end of the ridge, looking out; a thin gilt halo over its head.
static func _straw_dove(k, sx: float, look: int) -> void:
	var st: SurfaceTool = k.st("own_straw")
	var c: Color = RIDGE_STRAW[look]
	c.a = 0.5
	var base := Vector3(sx * 2.68, ROLL - 0.04, 0)
	k.lathe(st, [[0.0, 0.0, c], [0.08, 0.0], [0.085, 0.05], [0.06, 0.12], [0.0, 0.13]], 12, base)
	var feet := base + Vector3.UP * 0.09
	var head := _bird(k, st, feet, Vector3(sx, 0, 0), 1.7, c, c.darkened(0.15), c.darkened(0.3))
	k.torus(k.st("gilt"), head + Vector3.UP * 0.09, Vector3.UP, 0.055, 0.006, GOLD, 16, 4)


# A bird standing at `feet`, looking along `face`, sc times a dove's size: body, head, beak, folded wings, tail.
# Returns the head's middle.
static func _bird(k, st: SurfaceTool, feet: Vector3, face: Vector3, sc: float, col: Color, wing: Color, beak: Color) -> Vector3:
	var f := Vector3(face.x, 0, face.z).normalized()
	var s := Vector3.UP.cross(f).normalized()
	var tilt := Basis(s, -0.25)
	var bb := Basis(s, tilt * Vector3.UP, tilt * f)
	var body := feet + Vector3.UP * 0.07 * sc
	_ell(k, st, body, Basis(s, bb.y, bb.z), Vector3(0.05, 0.048, 0.085) * sc, col, 5, 10)
	var head := body + f * 0.075 * sc + Vector3.UP * 0.055 * sc
	k.blob(st, head, Vector3(0.032, 0.032, 0.034) * sc, col, 5, 10)
	k.lathe(st, [[0.009 * sc, 0.0, beak], [0.0, 0.03 * sc]], 5, head + f * 0.028 * sc - Vector3.UP * 0.004 * sc, Callable(), _yb(f - Vector3.UP * 0.25))
	for sg: float in [-1.0, 1.0]:
		var wb := Basis(s, bb.y, bb.z) * Basis(Vector3.UP, sg * 0.12)
		_ell(k, st, body + s * sg * 0.035 * sc + Vector3.UP * 0.01 * sc - f * 0.012 * sc, wb, Vector3(0.012, 0.035, 0.075) * sc, wing, 3, 8)
	_ell(k, st, body - f * 0.1 * sc + Vector3.UP * 0.012 * sc, Basis(s, bb.y, bb.z) * Basis(s, 0.3), Vector3(0.035, 0.008, 0.06) * sc, wing, 3, 8)
	return head


static func _dove(k, feet: Vector3, face: Vector3) -> void:
	BK.bird(k, feet, face, 0.85, false)


static func _raven(k, feet: Vector3, face: Vector3) -> void:
	BK.bird(k, feet, face, 1.25, true)


# A soft curl of smoke out of the taller pot: the stove is lit.
static func _smoke(k) -> void:
	var st: SurfaceTool = k.st("own_smoke")
	var top := POT1 + Vector3.UP * 0.5
	for j in 7:
		var t := j / 6.0
		var at := top + Vector3(0.28 * t * t + 0.04 * sin(t * 5.0), 0.16 + 0.95 * t, -0.18 * t * t)
		var r := 0.07 + 0.16 * t
		k.blob(st, at, Vector3(r, r * 0.8, r), Color(1, 1, 1, 0.42 - 0.3 * t), 5, 10)


# White roses trained round the stable door: a cane up each side, over the head to meet in the middle.
static func _door_roses(k, rng: RandomNumberGenerator) -> void:
	var o := 0.088
	var left := [Vector3(-2.37, 0.02, 0), Vector3(-2.33, 0.7, 0), Vector3(-2.31, 1.4, 0), Vector3(-2.33, 2.1, 0),
			Vector3(-2.3, 2.62, 0), Vector3(-2.12, 2.86, 0), Vector3(-1.75, 2.95, 0), Vector3(-1.3, 2.93, 0), Vector3(-1.05, 2.96, 0)]
	var right := [Vector3(-0.24, 0.02, 0), Vector3(-0.27, 0.7, 0), Vector3(-0.29, 1.4, 0), Vector3(-0.28, 2.1, 0),
			Vector3(-0.31, 2.66, 0), Vector3(-0.5, 2.9, 0), Vector3(-0.9, 2.99, 0), Vector3(-1.4, 2.97, 0), Vector3(-1.65, 3.0, 0)]
	for cane: Array in [left, right]:
		var pts := []
		for p: Vector3 in cane:
			pts.append(Vector3(p.x, p.y, HD + o))
		_cane(k, pts, Vector3.BACK, 0.011, true, rng)
		# a side shoot from low down
		var b: Vector3 = pts[2]
		var sx := -1.0 if cane == left else 1.0
		_cane(k, [b, b + Vector3(sx * 0.1, 0.25, 0.0), b + Vector3(sx * 0.14, 0.55, 0.004)], Vector3.BACK, 0.006, true, rng)


# A cane through pts on a wall whose out is `o`: heaven green with leaves and white roses; hell dead, thorned, now
# and then a shrivelled black leaf.
static func _cane(k, pts: Array, o: Vector3, r: float, hv: bool, rng: RandomNumberGenerator, blooms := true) -> void:
	var p: SurfaceTool = k.st("paint")
	var stem := Color(0.3, 0.38, 0.2) if hv else Color(0.15, 0.11, 0.09)
	_tube(k, p, pts, r, stem, 5)
	for j in range(1, pts.size()):
		var a: Vector3 = pts[j - 1]
		var b: Vector3 = pts[j]
		var d := b - a
		var dl := d.length()
		if dl < 0.01:
			continue
		d /= dl
		var side := d.cross(o).normalized()
		var nl := maxi(1, int(dl / 0.13))
		for m in nl:
			var at := a.lerp(b, (m + 0.5) / nl)
			var sg := 1.0 if (j + m) % 2 == 0 else -1.0
			if hv:
				var dir := (side * sg + d * 0.5).normalized()
				var lc := at + dir * 0.045 + o * 0.012
				_ell(k, p, lc, Basis(dir.cross(o).normalized(), dir, o), Vector3(0.026, 0.044, 0.007), _jit(LEAF, rng, 0.18), 3, 6)
			elif rng.randf() < 0.7:
				k.lathe(p, [[0.0, 0.0, stem], [r * 0.7, 0.0], [0.0, 0.028]], 4, at, Callable(), _yb(side * sg + d * 0.4))
				if rng.randf() < 0.2:
					_ell(k, p, at + side * sg * 0.03 + o * 0.006, Basis(side, d, o), Vector3(0.018, 0.024, 0.005), Color(0.07, 0.05, 0.04), 3, 5)
		if hv and blooms and j > 1 and rng.randf() < 0.85:
			var rp := b + side * rng.randf_range(-0.05, 0.05) + o * 0.03
			k.blob(p, rp, Vector3(0.046, 0.042, 0.046), _jit(Color(0.97, 0.74, 0.76), rng, 0.04), 4, 8, 0.2)
			k.blob(p, rp + o * 0.03, Vector3(0.02, 0.018, 0.016), Color(0.9, 0.5, 0.55), 3, 6)


# The front window box (the base's: x 0.85..2.35, top 0.88, z 3.06..3.32): white lilies and roses kept to its front
# half (clear of the sill), ivy over its front.
static func _box_flowers(k, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var top := 0.88
	k.blob(k.st("soil"), Vector3(1.6, top + 0.004, 3.2), Vector3(0.72, 0.02, 0.11), Color(0.21, 0.15, 0.105), 4, 12)
	for i in 5:
		k.blob(p, Vector3(0.98 + i * 0.31, top + 0.035, 3.25), Vector3(0.15, 0.05, 0.06), _jit(LEAF, rng, 0.15), 4, 9, 0.25)
	for i in 6:
		var at := Vector3(rng.randf_range(0.95, 2.25), top + rng.randf_range(0.07, 0.12), rng.randf_range(3.24, 3.29))
		k.blob(p, at, Vector3(0.034, 0.028, 0.034), _jit(WHITE, rng, 0.02), 4, 8)
		k.blob(p, at + Vector3.UP * 0.02, Vector3(0.015, 0.011, 0.015), Color(0.99, 0.94, 0.8), 3, 6)
	for i in 4:
		var base := Vector3(1.03 + i * 0.38 + rng.randf_range(-0.04, 0.04), top + 0.03, 3.26)
		var tip := base + Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(0.26, 0.34), 0.05)
		k.tube(p, [base, tip], 0.0045, Color(0.3, 0.5, 0.24), 4)
		_lily(k, p, tip, (Vector3.UP + Vector3.BACK * 0.6).normalized())
	for i in 3:
		var x0 := 1.05 + i * 0.55 + rng.randf_range(-0.05, 0.05)
		var pts := []
		for j in 6:
			var t := j / 5.0
			pts.append(Vector3(x0 + 0.04 * sin(t * 4.0 + i), top - 0.01 - 0.32 * t, 3.345 + 0.012 * t))
		k.tube(p, pts, 0.003, Color(0.25, 0.35, 0.18), 4)
		for j in range(1, 6):
			k.blob(p, (pts[j] as Vector3) + Vector3.BACK * 0.01, Vector3(0.022, 0.019, 0.007), _jit(LEAF.darkened(0.1), rng, 0.15), 3, 6)


# A lily's trumpet at tip, opening along dir (a shallow cone faced toward dir, its throat yellow-green).
static func _lily(k, st: SurfaceTool, tip: Vector3, dir: Vector3) -> void:
	k.lathe(st, [[0.0, 0.0, Color(0.5, 0.62, 0.36)], [0.006, 0.0], [0.012, 0.03, WHITE], [0.035, 0.07], [0.042, 0.085]], 7, tip, Callable(), _yb(dir))
	k.lathe(st, [[0.04, 0.085, WHITE], [0.032, 0.07], [0.01, 0.03, Color(0.9, 0.9, 0.62)], [0.0, 0.012]], 7, tip, Callable(), _yb(dir))


# A bench by the door (x -3.2..-2.45): an oak seat on two ends, a jar of honey with a gilt lid and a basket of
# manna loaves on it.
static func _bench(k, look: int, rng: RandomNumberGenerator) -> void:
	var w: SurfaceTool = k.st("own_wood")
	var oak := Color(0.62, 0.46, 0.3) if look == 0 else Color(0.7, 0.55, 0.38)
	k.board(w, Vector3(-2.82, 0.44, 3.23), Vector3(0.78, 0.045, 0.32), oak, Basis(), 0.006)
	for x: float in [-3.12, -2.52]:
		k.board(w, Vector3(x, 0.207, 3.23), Vector3(0.045, 0.42, 0.28), oak.darkened(0.06), Basis(), 0.006)
	var seat := 0.4625
	var jar := Vector3(-3.0, seat, 3.22)
	k.lathe(k.st("own_honey"), [[0.0, 0.0, Color(0.95, 0.62, 0.15)], [0.055, 0.0], [0.065, 0.06], [0.062, 0.12], [0.045, 0.14], [0.0, 0.14]], 12, jar)
	k.lathe(k.st("gilt"), [[0.0, 0.0, GOLD], [0.05, 0.0], [0.05, 0.022], [0.0, 0.03]], 12, jar + Vector3.UP * 0.135)
	var bc := Vector3(-2.66, seat, 3.22)
	var straw: Color = STRAW[look]
	straw.a = 0.5
	k.lathe(k.st("own_straw"), [[0.0, 0.0, straw], [0.1, 0.0], [0.13, 0.07], [0.13, 0.085], [0.115, 0.085], [0.11, 0.07], [0.0, 0.03]], 14, bc)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.blob(k.st("paint"), bc + Vector3(cos(a) * 0.05, 0.08 + 0.01 * i, sin(a) * 0.05), Vector3(0.065, 0.04, 0.045), _jit(Color(0.93, 0.78, 0.5), rng, 0.05), 5, 10)


# A besom leaning by the step: a birch handle, a bound head of twigs.
static func _besom(k) -> void:
	var p: SurfaceTool = k.st("paint")
	var a := Vector3(0.02, 0.32, 3.38)
	var b := Vector3(-0.05, 1.42, 3.018)
	k.bar(p, a, b, 0.016, Color(0.82, 0.76, 0.66), 7)
	var d := (b - a).normalized()
	var foot := a - d * 0.3
	k.lathe(p, [[0.0, 0.0, Color(0.5, 0.38, 0.24)], [0.085, 0.0], [0.07, 0.15], [0.035, 0.34], [0.0, 0.35]], 10, foot, Callable(), _yb(d))
	for t: float in [0.22, 0.29]:
		k.lathe(p, [[0.05, -0.012, Color(0.6, 0.5, 0.36)], [0.052, 0.0], [0.05, 0.012]], 10, foot + d * t, Callable(), _yb(d))


# Bee skeps on a bench along the right wall (z -2.65..-1.2): heaven three golden skeps, gilt bees at their doors;
# hell the shelf broken and sagging, the skeps rotted down, one fallen and burst.
static func _skeps(k, look: int, rng: RandomNumberGenerator, hv: bool) -> void:
	var stone := Color(0.9, 0.88, 0.84) if hv else Color(0.24, 0.22, 0.21)
	var w: SurfaceTool = k.st("own_wood")
	var lh := 0.48 if hv else 0.435
	for z: float in [-2.5, -1.35]:
		k.cbox(k.st("paint"), Vector3(3.76, lh * 0.5, z), Vector3(0.2, lh, 0.16), 0.02, _jit(stone, rng, 0.06))
	var oak := Color(0.62, 0.46, 0.3) if hv else Color(0.2, 0.15, 0.12, 0.45)
	var sc: SurfaceTool = k.st("own_straw" if hv else "own_rot")
	var straw: Color = STRAW[look] if hv else ROT[look]
	straw.a = 0.5
	if hv:
		k.board(w, Vector3(3.76, 0.5, -1.925), Vector3(0.38, 0.04, 1.45), oak, Basis(), 0.006)
		for i in 3:
			var c := Vector3(3.76, 0.52, -2.4 + i * 0.47)
			_skep(k, sc, c, Basis(Vector3.UP, rng.randf_range(0, TAU)), 1.0, _jit(straw, rng, 0.05))
			# its door, facing out, and a few gilt bees
			k.cbox(k.st("paint"), c + Vector3(0.188, 0.022, 0), Vector3(0.03, 0.04, 0.07), 0.006, Color(0.08, 0.06, 0.04))
			for j in 2:
				var bp := c + Vector3(0.26 + 0.06 * j, 0.07 + 0.05 * j + rng.randf_range(0, 0.04), rng.randf_range(-0.1, 0.1))
				k.blob(k.st("gilt"), bp, Vector3(0.011, 0.008, 0.008), GOLD, 3, 6)
				for sg: float in [-1.0, 1.0]:
					k.blob(k.st("paint"), bp + Vector3(0, 0.008, sg * 0.009), Vector3(0.007, 0.002, 0.007), Color(0.95, 0.96, 0.98), 2, 5)
		return
	# hell: the shelf snapped in the middle, the halves sagging to the break
	var brk := -1.92
	for e: Array in [[-2.66, brk - 0.01, 0.505, 0.34], [brk + 0.01, -1.18, 0.34, 0.505]]:
		var za: float = e[0]
		var zb: float = e[1]
		var pa := Vector3(3.76, e[2], za)
		var pb := Vector3(3.76, e[3], zb)
		var d := (pb - pa).normalized()
		k.board(w, (pa + pb) * 0.5, Vector3(0.38, 0.04, pa.distance_to(pb)), oak, Basis(Vector3.RIGHT, -atan2(d.y, d.z)), 0.006)
	# one skep rotted down on the left half, a ring of rotten straw where another stood, one fallen on the ground
	_skep(k, sc, Vector3(3.76, 0.47, -2.36), Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, 0.08), 0.62, _jit(straw, rng, 0.08), true)
	k.torus(sc, Vector3(3.76, 0.5, -1.45), Vector3(0, 1, 0.3).normalized(), 0.15, 0.03, straw.darkened(0.2), 14, 5)
	_skep(k, sc, Vector3(3.8, 0.17, -1.05), Basis(Vector3.RIGHT, 1.35) * Basis(Vector3.UP, 0.6), 1.0, _jit(straw, rng, 0.08), true)
	for i in 6:
		var at := Vector3(rng.randf_range(3.7, 4.05), 0.01, rng.randf_range(-2.0, -1.4))
		k.blob(sc, at, Vector3(rng.randf_range(0.04, 0.09), 0.015, rng.randf_range(0.03, 0.06)), straw.darkened(0.1), 3, 7, 0.4)


# A coiled straw skep at c (its foot), turned by bas; squash < 1 sunk and slumped (rotten).
static func _skep(k, st: SurfaceTool, c: Vector3, bas: Basis, squash: float, col: Color, rotten := false) -> void:
	var prof := [[0.0, 0.0, col], [0.19, 0.0]]
	var nc := 8
	for i in nc:
		for h in 2:
			var t := (i + 0.5 * h + 0.25) / nc
			var a := t * PI * 0.5
			var r := 0.19 * cos(a) + (0.012 if h == 0 else 0.0)
			prof.append([r, 0.37 * sin(a) * squash, col.darkened(0.06 * h)])
	prof.append([0.0, 0.38 * squash, col])
	var wv := Callable()
	if rotten:
		wv = func(a: float) -> float: return sin(a * 3.0 + c.z * 7.0) * 0.5 + sin(a * 7.0) * 0.3
		for e: Array in prof:
			if e.size() < 3:
				e.append(null)
			e.append(null)
			e.append(0.14)
	k.lathe(st, prof, 14, c, wv, bas)
	if rotten:
		# holes rotted through: dark patches let into its side
		for a: float in [0.6, 2.4]:
			var at := c + bas * Vector3(cos(a) * 0.15 * 1.02, 0.17 * squash, sin(a) * 0.15 * 1.02)
			k.blob(k.st("paint"), at, Vector3(0.05, 0.04, 0.05), Color(0.03, 0.025, 0.02), 3, 7)


# A water butt by the left wall's back end: heaven oak with brass hoops, clear water; hell rotten, a hoop sprung off
# onto the ground, a stave gone, black water with a scum.
static func _water_butt(k, hv: bool, rng: RandomNumberGenerator) -> void:
	var c := Vector3(-3.82, 0.0, -2.2)
	var p: SurfaceTool = k.st("paint")
	var oak := Color(0.58, 0.42, 0.27) if hv else Color(0.17, 0.13, 0.1)
	# a stand of two stone blocks
	for dz: float in [-0.16, 0.16]:
		k.cbox(p, c + Vector3(0, 0.07, dz), Vector3(0.4, 0.14, 0.12), 0.015, Color(0.88, 0.86, 0.82) if hv else Color(0.25, 0.23, 0.22))
	var b := c + Vector3.UP * 0.14
	var prof := [[0.0, 0.0, oak], [0.21, 0.0], [0.245, 0.2], [0.255, 0.38], [0.245, 0.56], [0.22, 0.76], [0.2, 0.76], [0.2, 0.6, oak.darkened(0.4)], [0.0, 0.6]]
	k.lathe(p, prof, 18, b)
	var ring: SurfaceTool = k.st("gilt") if hv else k.st("iron")
	var rc := GOLD if hv else RUST
	for e: Vector2 in [Vector2(0.08, 0.232), Vector2(0.3, 0.256), Vector2(0.66, 0.233)]:
		if not hv and e.x > 0.5:
			continue
		k.torus(ring, b + Vector3.UP * e.x, Vector3.UP, e.y, 0.009, rc, 24, 4)
	if hv:
		k.lathe(k.st("own_water"), [[0.199, 0.0, Color(0.6, 0.74, 0.86)], [0.0, 0.0]], 18, b + Vector3.UP * 0.7)
		return
	k.lathe(k.st("own_water"), [[0.199, 0.0, Color(0.03, 0.03, 0.02)], [0.0, 0.0]], 18, b + Vector3.UP * 0.66)
	for i in 5:
		k.blob(p, b + Vector3(rng.randf_range(-0.12, 0.12), 0.668, rng.randf_range(-0.12, 0.12)), Vector3(rng.randf_range(0.03, 0.06), 0.004, rng.randf_range(0.03, 0.06)), Color(0.13, 0.15, 0.08), 3, 7)
	# a stave gone: the dark gap, on its outer side
	k.cbox(p, b + Vector3(-0.252, 0.4, 0.0), Vector3(0.012, 0.6, 0.06), 0.003, Color(0.02, 0.02, 0.015), Basis())
	# the top hoop sprung off and lying in the grass
	k.torus(ring, Vector3(-4.05, 0.014, -2.75), Vector3(0.1, 1, 0.05).normalized(), 0.23, 0.009, rc, 24, 4)
	_raven(k, b + Vector3(0.0, 0.76, 0.205), Vector3(-0.4, 0, 1.0))


# Hollyhocks along the back wall: heaven tall white, hell dead stalks bent and broken.
static func _hollyhocks(k, hv: bool, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var xs := [-3.0, -2.62, -2.2, 1.85, 2.3, 2.85]
	for i in xs.size():
		var x: float = xs[i]
		var z := -HD - 0.16 - rng.randf_range(0.0, 0.06)
		var hgt := rng.randf_range(1.75, 2.35)
		var base := Vector3(x, 0.0, z)
		var lean := Vector3(rng.randf_range(-0.08, 0.08), 0, -rng.randf_range(0.02, 0.08))
		if hv:
			var top := base + Vector3.UP * hgt + lean
			k.tube(p, [base, base.lerp(top, 0.5) + lean * 0.2, top], 0.011, Color(0.3, 0.45, 0.22), 5)
			for j in 4:
				var a := TAU * j / 4.0 + i
				k.blob(p, base + Vector3(cos(a) * 0.12, 0.12 + 0.05 * j, sin(a) * 0.08 - 0.04), Vector3(0.12, 0.025, 0.09), _jit(LEAF, rng, 0.15), 3, 8, 0.2)
			var nf := 8
			for j in nf:
				var t := 0.45 + 0.5 * j / nf
				var at := base.lerp(top, t)
				var a := j * 2.4 + i
				var dir := (Vector3(cos(a) * 0.7, 0.25, -0.9 + 0.3 * sin(a))).normalized()
				var col := WHITE if (i + j) % 5 != 2 else Color(0.99, 0.93, 0.9)
				# one closed flower traced from the back's point round the rim to the eye (traced eye first it was
				# inside out); the rim stays a sharp edge
				k.lathe(p, [[0.0, -0.02, col], [0.056, -0.014, col, true], [0.05, -0.004, Color(0.86, 0.88, 0.55)], [0.016, 0.004], [0.0, 0.0]], 8, at + dir * 0.03, Callable(), _yb(-dir))
			for j in 3:
				k.blob(p, base.lerp(top, 0.97 + 0.02 * j) + Vector3(0.01 * j, 0, -0.01), Vector3(0.018, 0.026, 0.018), Color(0.6, 0.72, 0.45), 3, 6)
		else:
			var broken := i % 3 == 1
			var top := base + Vector3.UP * hgt * (0.55 if broken else 1.0) + lean * 1.5
			var pts := [base, base.lerp(top, 0.5) + lean * 0.4, top]
			if broken:
				pts.append(top + Vector3(0.15, -0.35, -0.12))
			var c := _jit(DEAD, rng, 0.2)
			_tube(k, p, pts, 0.01, c, 5)
			for j in 5:
				var at: Vector3 = (pts[1] as Vector3).lerp(pts[2], j / 5.0)
				k.blob(p, at + Vector3(0.02 * sin(j * 2.0), 0, -0.02), Vector3(0.022, 0.016, 0.022), Color(0.07, 0.05, 0.04), 3, 6)
			for j in 2:
				var a := TAU * j / 2.0 + i
				k.blob(p, base + Vector3(cos(a) * 0.08, 0.03, sin(a) * 0.06 - 0.03), Vector3(0.08, 0.012, 0.06), Color(0.09, 0.07, 0.05), 3, 7, 0.4)


# ---------------------------------------------------------------- hell

static func _hell(k, look: int, rng: RandomNumberGenerator) -> void:
	_holes(k, look, rng)
	_thatch_rot(k, look, rng)
	_pots(k)
	for i in 12:   # (the stable door was kicked in; it is shut now, Ted, Dec 19: its random numbers are still drawn, so nothing else moves)
		rng.randf()
	_boarded(k, rng)
	_hanging_shutter(k, look)
	_dead_box(k, rng)
	_brambles(k, rng)
	_skeps(k, look, rng, false)
	_hornets(k)
	_water_butt(k, false, rng)
	_hollyhocks(k, false, rng)
	_raven(k, Vector3(-1.3, ROLL - 0.004, 0.0), Vector3(0.2, 0, 1.0))
	_rubble(k, look, rng)
	# cobwebs where the walls meet the corner posts under the eaves, and in the doorway's top corner
	CW.web(k, Vector3(-3.325, 3.13, HD + 0.03), Vector3.RIGHT, Vector3.DOWN, 0.34, 0.32)
	CW.web(k, Vector3(3.325, 3.13, HD + 0.03), Vector3.LEFT, Vector3.DOWN, 0.34, 0.32)
	CW.web(k, Vector3(-3.325, 3.127, -HD - 0.03), Vector3.RIGHT, Vector3.DOWN, 0.3, 0.33)
	CW.web(k, Vector3(DX + 0.755, 2.553, HD - 0.04), Vector3.LEFT, Vector3.DOWN, 0.24, 0.2)
	# a horned skull nailed over the door
	HH._door_skull(k, Vector3(DX, 2.93, HD), Vector3.BACK, 0.22)


# The two holes burnt through the thatch: the cut wall of rotten straw round each (charred, ragged, tufts drooping
# in), charred battens across it under the thatch (one snapped), a dark board over the room below.
static func _holes(k, look: int, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_rot")
	var char_c := Color(0.05, 0.04, 0.035, 0.0)
	var w: SurfaceTool = k.st("own_wood")
	for h: Array in HOLES:
		var cx: float = h[0]
		var cs: float = h[1]
		var r0: float = h[2]
		var sz: float = h[3]
		var n := 22
		var rim := []
		for j in n + 1:
			var a := TAU * j / n
			var rr := r0 * _rag(a)
			var x := cx + rr * cos(a)
			var s := cs + rr * sin(a) / SL
			rim.append(Vector3(x, R - PITCH * s, sz * s))
		var cc := Vector3(cx, R - PITCH * cs, sz * cs)
		for j in n:
			var a: Vector3 = rim[j]
			var b: Vector3 = rim[j + 1]
			var a0 := a - Vector3.UP * TV
			var b0 := b - Vector3.UP * TV
			var o := cc - (a + b) * 0.5
			o.y = 0.0
			k.quad(st, a, b, b0, a0, char_c, o)
			# charred tufts drooping in over the edge
			for m in 2:
				var at := a.lerp(b, 0.25 + 0.5 * m) + _sn(sz) * 0.004
				var inw := cc - at
				inw = (inw - _sn(sz) * inw.dot(_sn(sz))).normalized()
				var ln := rng.randf_range(0.06, 0.13)
				k.tube(k.st("paint"), [at - inw * 0.03, at + inw * ln * 0.5 + _sn(sz) * 0.01, at + inw * ln - Vector3.UP * ln * 0.6], 0.004, Color(0.04, 0.03, 0.025), 3)
		# battens across, just under the thatch (charred, one snapped and its ends hanging)
		var bd := -TV / SL - 0.016
		var x0 := cx - r0 * 1.35
		var x1 := cx + r0 * 1.35
		for i in 4:
			var s := cs + (-0.42 + i * 0.28) * r0 / 0.5 / SL
			var col := Color(0.12, 0.08, 0.06, rng.randf_range(0.05, 0.3))
			if i == 2:
				_beam(k, w, _sp(x0, s, sz, bd), _sp(cx - 0.05, s, sz, bd) - Vector3.UP * 0.16, _sn(sz), col)
				_beam(k, w, _sp(x1, s, sz, bd), _sp(cx + 0.04, s, sz, bd) - Vector3.UP * 0.2, _sn(sz), col)
				continue
			_beam(k, w, _sp(x0, s, sz, bd), _sp(x1, s, sz, bd), _sn(sz), col)
		# the dark under it (over the liner's top)
		k.cbox(k.st("paint"), Vector3(cx, 3.14, sz * cs), Vector3(1.6, 0.02, 1.6), 0.004, Color(0.02, 0.018, 0.016))


# A batten (5 x 2.5 cm) from a to b, its broad face toward up.
static func _beam(k, st: SurfaceTool, a: Vector3, b: Vector3, up: Vector3, col: Color) -> void:
	var x := (b - a).normalized()
	var y := (up - x * up.dot(x)).normalized()
	k.board(st, (a + b) * 0.5, Vector3(a.distance_to(b), 0.025, 0.05), col, Basis(x, y, x.cross(y)), 0.004)


# Rotten thatch's wreck: clumps slipped off the eaves (hanging over the edge, lying at the foot), spars sticking out of
# the split ridge, dead weeds growing from the slopes.
static func _thatch_rot(k, look: int, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_rot")
	var col: Color = ROT[look]
	var p: SurfaceTool = k.st("paint")
	for e: Array in [[-2.85, 1.0], [2.5, 1.0], [1.55, -1.0], [-0.6, -1.0]]:
		var x: float = e[0]
		var sz: float = e[1]
		# a clump slid down over the eave's edge
		var c := Vector3(x, E - 0.05, sz * (ZE - 0.02))
		_ell(k, st, c, Basis(Vector3.RIGHT, Vector3(0, 1, sz * 0.5).normalized(), Vector3(0, -0.5, sz).normalized()), Vector3(0.32, 0.12, 0.2), _jit(col, rng, 0.1), 4, 9)
		for i in 9:
			var at := c + Vector3(rng.randf_range(-0.26, 0.26), -0.06, sz * rng.randf_range(0.05, 0.15))
			var ln := rng.randf_range(0.2, 0.42)
			k.tube(p, [at, at + Vector3(rng.randf_range(-0.04, 0.04), -ln * 0.6, sz * 0.05), at + Vector3(rng.randf_range(-0.06, 0.06), -ln, sz * 0.03)], 0.004, _jit(col.darkened(0.2), rng, 0.15), 3)
		# and what fell, at the foot
		var g := Vector3(x + rng.randf_range(-0.3, 0.3), 0.04, sz * rng.randf_range(3.55, 3.75))
		_ell(k, st, g, Basis(Vector3.UP, rng.randf_range(0, TAU)), Vector3(0.36, 0.06, 0.22), _jit(col.darkened(0.1), rng, 0.1), 4, 9)
		for i in 7:
			var at := g + Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.15, 0.15))
			var d := Vector3(rng.randf_range(-1, 1), 0.08, rng.randf_range(-1, 1)).normalized()
			k.tube(p, [at, at + d * rng.randf_range(0.15, 0.3)], 0.004, col.darkened(0.15), 3)
	# spars sticking out of the split ridge roll
	for e: Array in [[-2.1, 0.45, 0.8], [-0.35, -0.5, 1.1], [0.85, 0.52, -0.6], [1.95, -0.45, 0.4], [0.2, 0.4, 0.2]]:
		var x: float = e[0]
		var z: float = e[1]
		var a := Vector3(x, ROLL - 0.1 - absf(z) * 0.5, z * 0.6)
		var d := Vector3(sin(float(e[2])) * 0.5, 0.6, z).normalized()
		k.tube(p, [a - d * 0.1, a + d * 0.45], 0.011, Color(0.2, 0.15, 0.1), 5)
	# a spar fallen on the front slope
	k.tube(p, [_sp(-0.9, 1.9, 1.0, 0.012), _sp(-0.35, 2.15, 1.0, 0.012)], 0.011, Color(0.2, 0.15, 0.1), 5)
	# dead weeds rooted in the rot
	for e: Array in [[-1.75, 2.35, 1.0], [0.4, 2.6, 1.0], [1.25, 2.0, -1.0], [-2.3, 1.2, -1.0]]:
		var sz: float = e[2]
		var root := _sp(e[0], e[1], sz, -0.01)
		for i in 7:
			var dir := (Vector3.UP + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.3, 0.3)) + _sn(sz) * 0.3).normalized()
			var ln := rng.randf_range(0.18, 0.42)
			var pts := [root + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.03, 0.03)), root + dir * ln * 0.55, root + dir * ln + Vector3(0.05, -0.04 * (i % 2), 0)]
			k.tube(p, pts, 0.0035, _jit(DEAD, rng, 0.25), 3)


# The stack's pots: the taller one broken off (cut from the Dressing: a jagged stub left, its shards down the back
# slope and on the ground), the other cracked.
static func _pots(k) -> void:
	var p: SurfaceTool = k.st("paint")
	var pot := Color(0.34, 0.18, 0.12)
	k.lathe(p, [[0.0, 0.0, pot], [0.12, 0.0], [0.116, 0.12], [0.098, 0.12, pot.darkened(0.3)], [0.094, 0.02, Color(0.04, 0.03, 0.03)], [0.0, 0.02]], 14, POT1)
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var at := POT1 + d * 0.107 + Vector3.UP * (0.15 + 0.02 * (i % 2))
		k.cbox(p, at, Vector3(0.07, 0.07 + 0.03 * (i % 2), 0.016), 0.003, pot, Basis(d.cross(Vector3.UP).normalized(), Vector3.UP, d) * Basis(Vector3.BACK, 0.3 * (1 - 2 * (i % 2))))
	for e: Array in [[Vector3(2.6, 0.0, -3.62), 0.4], [Vector3(2.95, 0.0, -3.55), 2.0], [Vector3(2.3, 0.0, -3.4), 1.0]]:
		var at: Vector3 = e[0]
		k.cbox(p, at + Vector3.UP * 0.02, Vector3(0.13, 0.03, 0.09), 0.006, pot, Basis(Vector3.UP, e[1]) * Basis(Vector3.RIGHT, 0.25))
	# a shard lodged on the back slope
	var s := _sp(2.4, 2.2, -1.0, 0.03)
	k.cbox(p, s, Vector3(0.12, 0.03, 0.1), 0.006, pot, Basis(Vector3.RIGHT, _sn(-1.0), Vector3.RIGHT.cross(_sn(-1.0))) * Basis(Vector3.UP, 0.7))
	# the crack down the other pot, toward the back
	var pts := []
	for e: Vector2 in [Vector2(0.39, 0.112), Vector2(0.36, 0.13), Vector2(0.3, 0.101), Vector2(0.2, 0.1075), Vector2(0.12, 0.1125)]:
		var a := -1.9 + 0.08 * sin(e.x * 30.0)
		pts.append(POT0 + Vector3(cos(a) * (e.y + 0.002), e.x, sin(a) * (e.y + 0.002)))
	k.tube(p, pts, 0.004, Color(0.03, 0.025, 0.02), 4)


# Planks nailed across the front window's trim (jamb faces 0.05 out, the lintel's 0.062): the top one over the
# lintel, one split with its right half gone.
static func _boarded(k, rng: RandomNumberGenerator) -> void:
	var wd: SurfaceTool = k.st("own_wood")
	var ir: SurfaceTool = k.st("iron")
	var u := 1.6
	var th := 0.025
	for e: Array in [[1.2, 0.05, 1.0], [1.55, 0.05, 0.5], [1.9, 0.05, 1.0], [2.27, 0.062, 1.0]]:
		var y: float = e[0]
		var out: float = e[1] + 0.004 + th * 0.5
		var part: float = e[2]
		var plen := rng.randf_range(1.5, 1.56) * part
		var wide := rng.randf_range(0.17, 0.2)
		var du := rng.randf_range(-0.03, 0.03) - (1.0 - part) * 0.38
		var ang := rng.randf_range(-0.03, 0.03)
		var col := Color(0.28, 0.23, 0.19).lerp(Color(0.18, 0.15, 0.12), rng.randf())
		col.a = rng.randf_range(0.55, 0.95)
		var b := Basis(Vector3.BACK, ang)
		var c := Vector3(u + du, y, HD + out)
		k.board(wd, c, Vector3(plen, wide, th), col, b, 0.005)
		for nx: float in ([-plen * 0.5 + 0.06, plen * 0.5 - 0.06] if part > 0.9 else [-plen * 0.5 + 0.06]):
			for ny: float in [-0.05, 0.05]:
				var at := c + b.x * nx + b.y * ny + Vector3.BACK * (th * 0.5)
				k.lathe(ir, [[0.0, 0.0, RUST], [0.007, 0.0], [0.007, 0.002], [0.0, 0.004]], 6, at, Callable(), _yb(Vector3.BACK))
		if part < 0.9:
			# the split end: a long splinter still on it, angled out of the break
			var sp := c + b.x * (plen * 0.5 - 0.02) - b.y * wide * 0.25
			k.board(wd, sp + (b * Basis(Vector3.BACK, -0.35)).x * 0.09, Vector3(0.2, 0.05, th * 0.8), Color(0.42, 0.34, 0.25, 0.9), b * Basis(Vector3.BACK, -0.35), 0.003)


# The front window's left shutter (cut from the Dressing) hanging by its top hinge: turned down in its own plane,
# swung out from the wall, the bottom strap torn.
static func _hanging_shutter(k, look: int) -> void:
	var st: SurfaceTool = k.st("own_wood")
	var paint: Color = HH.HELL["paint"][look]
	var col := Color(paint.r * 0.8, paint.g * 0.8, paint.b * 0.8, 0.55)
	var sw := 0.65
	var hh := 1.16
	var pivot := Vector3(0.79, 2.16, HD + 0.125)
	var tilt := Basis(Vector3.RIGHT, -0.22)     # its foot swung out from the wall
	var drop := Basis(Vector3.BACK, 0.3)        # turned down about the top hinge
	var bas := tilt * drop
	var at := func(u: float, v: float, z: float) -> Vector3: return pivot + bas * Vector3(-u, -v, z)
	for j in 4:
		var u := sw * (j + 0.5) / 4.0
		k.board(st, at.call(u, hh * 0.5, 0.0), Vector3(sw / 4.0 - 0.006, hh, 0.03), col.darkened(0.05 * (j % 2)), bas, 0.004)
	for v: float in [0.2, hh - 0.2]:
		k.board(st, at.call(sw * 0.5, v, -0.027), Vector3(sw - 0.06, 0.09, 0.025), col.darkened(0.15), bas, 0.004)
	var ir: SurfaceTool = k.st("iron")
	k.cbox(ir, at.call(0.12, 0.2, 0.019), Vector3(0.26, 0.03, 0.008), 0.002, RUST, bas)
	k.tube(ir, [Vector3(0.83, 2.16, HD + 0.06), Vector3(0.81, 2.17, HD + 0.09), at.call(0.02, 0.2, 0.0)], 0.007, RUST, 5)
	k.tube(ir, [Vector3(0.84, 1.24, HD + 0.055), Vector3(0.78, 1.21, HD + 0.08), Vector3(0.74, 1.16, HD + 0.075)], 0.007, RUST, 5)


# Dead stalks and black leaves in the front window box.
static func _dead_box(k, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var top := 0.88
	k.blob(p, Vector3(1.6, top + 0.004, 3.2), Vector3(0.72, 0.02, 0.11), Color(0.08, 0.06, 0.05), 4, 12)
	for i in 13:
		var base := Vector3(rng.randf_range(0.95, 2.25), top + 0.015, rng.randf_range(3.22, 3.29))
		var hgt := rng.randf_range(0.14, 0.36)
		var droop := 1.0 if i % 3 == 0 else 0.0
		var lean := Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(0.0, 0.06))
		var pts := [base, base + Vector3.UP * hgt * 0.5 + lean * 0.4, base + Vector3.UP * hgt * (1.0 - 0.5 * droop) + lean + Vector3.BACK * 0.08 * droop]
		var c := _jit(DEAD, rng, 0.2)
		k.tube(p, pts, 0.0038, c, 4)
		k.blob(p, pts[2], Vector3(0.015, 0.02, 0.015), c.darkened(0.4), 3, 6)


# Dead brambles: arching thorned canes up the door's left side and over its head, up the front left corner, by the
# front window, along the right wall's front end.
static func _brambles(k, rng: RandomNumberGenerator) -> void:
	var o := 0.075
	var sets := [
		["front", [Vector2(-2.38, 0.02), Vector2(-2.4, 0.8), Vector2(-2.34, 1.6), Vector2(-2.3, 2.35), Vector2(-2.1, 2.84), Vector2(-1.75, 2.92), Vector2(-1.55, 2.78)]],
		["front", [Vector2(-2.45, 0.02), Vector2(-2.43, 0.55), Vector2(-2.38, 1.05), Vector2(-2.33, 1.3), Vector2(-2.28, 1.12)]],
		["front", [Vector2(-0.22, 0.02), Vector2(-0.25, 0.6), Vector2(-0.18, 1.1), Vector2(-0.05, 1.35), Vector2(0.05, 1.2)]],
		["left", [Vector2(2.6, 0.02), Vector2(2.55, 0.9), Vector2(2.45, 1.8), Vector2(2.2, 2.4), Vector2(2.0, 2.3)]],
		["left", [Vector2(2.45, 0.02), Vector2(2.3, 0.6), Vector2(2.0, 1.0), Vector2(1.85, 0.85)]],
		["right", [Vector2(2.55, 0.02), Vector2(2.5, 0.8), Vector2(2.35, 1.5), Vector2(2.1, 1.8), Vector2(1.95, 1.6)]],
		["back", [Vector2(-1.95, 0.02), Vector2(-2.0, 0.7), Vector2(-1.85, 1.3), Vector2(-1.7, 1.2)]],
	]
	for e: Array in sets:
		var side: String = e[0]
		var pts := []
		for v: Vector2 in e[1]:
			pts.append(_p(side, v.x, v.y, o + 0.015 * sin(v.y * 4.0)))
		_cane(k, pts, _out(side), 0.009, false, rng)


# A hornets' nest under the right verge: papery grey and brown bands, its door at the foot, hung by a stalk into the
# thatch's underside.
static func _hornets(k) -> void:
	var p: SurfaceTool = k.st("paint")
	var c := Vector3(3.68, 3.38, 2.0)
	var prof := []
	var rr := [[0.0, 0.0], [0.05, 0.04], [0.105, 0.12], [0.14, 0.22], [0.15, 0.31], [0.14, 0.4], [0.11, 0.47], [0.06, 0.53], [0.0, 0.56]]
	for i in rr.size():
		var col := Color(0.42, 0.39, 0.34) if i % 2 == 0 else Color(0.3, 0.25, 0.2)
		prof.append([rr[i][0], rr[i][1], col, false, 0.08])
	var wv := func(a: float) -> float: return sin(a * 4.0 + 0.7) * 0.6 + sin(a * 9.0) * 0.4
	k.lathe(p, prof, 14, c, wv)
	k.bar(p, c + Vector3.UP * 0.54, c + Vector3(0.0, 0.75, -0.02), 0.022, Color(0.3, 0.27, 0.23), 6)
	k.blob(p, c + Vector3(0.03, 0.05, 0.0), Vector3(0.03, 0.02, 0.03), Color(0.03, 0.025, 0.02), 3, 7)


# Fallen render (oxblood or ash limewash on one face), lumps of daub, stones out of the footing, round the foot.
static func _rubble(k, look: int, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var wash: Color = HH.HELL["plaster"][look]
	var render := Color(0.44, 0.41, 0.37)
	var daub := Color(0.33, 0.25, 0.17)
	var stone := Color(0.3, 0.28, 0.26)
	var spots := []
	for i in 22:
		var x := rng.randf_range(-3.6, 3.6)
		var z := rng.randf_range(3.1, 3.42)
		if x > -2.4 and x < -0.2:
			continue          # the step
		if x < -2.45 and z < 3.42:
			z = rng.randf_range(3.42, 3.6)   # in front of the leaning half-door
		spots.append(Vector3(x, 0, z))
	for i in 16:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(-3.2, 3.2)
		if sx > 0.0 and z > -2.75 and z < -1.15:
			continue          # the bee bench
		if sx < 0.0 and z > -2.6 and z < -1.8:
			continue          # the water butt
		spots.append(Vector3(sx * rng.randf_range(3.58, 3.85), 0, z))
	for i in 12:
		spots.append(Vector3(rng.randf_range(-3.6, 3.6), 0, -rng.randf_range(3.1, 3.4)))
	for at: Vector3 in spots:
		var yaw := Basis(Vector3.UP, rng.randf_range(0, TAU))
		var r := rng.randf()
		if r < 0.45:
			var sz := Vector3(rng.randf_range(0.1, 0.22), 0.025, rng.randf_range(0.07, 0.15))
			var tilt := yaw * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			k.cbox(p, at + Vector3.UP * 0.014, sz, 0.006, _jit(render, rng, 0.15), tilt)
			k.cbox(p, at + Vector3.UP * 0.014 + tilt.y * 0.0145, Vector3(sz.x - 0.012, 0.004, sz.z - 0.012), 0.001, _jit(wash, rng, 0.15), tilt)
		elif r < 0.75:
			k.blob(p, at + Vector3.UP * 0.02, Vector3(rng.randf_range(0.05, 0.1), 0.035, rng.randf_range(0.04, 0.08)), _jit(daub, rng, 0.2), 4, 8, 0.35)
		else:
			k.blob(p, at + Vector3.UP * 0.035, Vector3(rng.randf_range(0.06, 0.1), 0.05, rng.randf_range(0.05, 0.08)), _jit(stone, rng, 0.2), 4, 8, 0.3)


# ---------------------------------------------------------------- materials

static var _own := {}
static func material(bucket: String) -> Material:
	if _own.has(bucket):
		return _own[bucket]
	var m: Material
	match bucket:
		"own_straw":
			m = _sm("straw", STRAW_SHADER, {"walkin": false, "hell": false})
		"own_rot":
			m = _sm("straw", STRAW_SHADER, {"walkin": false, "hell": true})
		"own_wood", "own_brace":
			m = _sm("wood", WOOD_SHADER, {})
		"own_lamp":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(1.0, 0.95, 0.84)
			l.emission_enabled = true
			l.emission = Color(1.0, 0.8, 0.52)
			l.emission_energy_multiplier = 1.4
			m = l
		"own_sick":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(0.2, 0.2, 0.1)
			l.roughness = 0.5
			l.emission_enabled = true
			l.emission = Color(0.62, 0.66, 0.2)
			l.emission_energy_multiplier = 0.35
			m = l
		"own_smoke":
			var l := StandardMaterial3D.new()
			l.vertex_color_use_as_albedo = true
			l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			l.albedo_color = Color(0.96, 0.96, 0.98)
			l.roughness = 1.0
			l.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			l.disable_receive_shadows = true
			m = l
		"own_water":
			var l := StandardMaterial3D.new()
			l.vertex_color_use_as_albedo = true
			l.roughness = 0.04
			l.metallic = 0.3
			l.metallic_specular = 0.9
			m = l
		"own_honey":
			var l := StandardMaterial3D.new()
			l.vertex_color_use_as_albedo = true
			l.roughness = 0.12
			l.metallic_specular = 0.8
			l.emission_enabled = true
			l.emission = Color(0.6, 0.32, 0.05)
			l.emission_energy_multiplier = 0.25
			m = l
		"own_raven":
			m = RM._paint(Color.WHITE, 0.35, 0.25)
		_:
			m = HH._mat("paint")
	_own[bucket] = m
	return m


const LIB := """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

# Soot over the openings, under the eaves, on the stack's top and at the foot (object space: front +z).
const SOOT_LIB := """
int side_of(vec3 n) {
	if (n.z > 0.7) return 0;
	if (n.z < -0.7) return 1;
	if (n.x > 0.7) return 2;
	if (n.x < -0.7) return 3;
	return -1;
}
float face_u(vec3 p, int sd) { return sd < 2 ? p.x : p.z; }
float plume(int sd, float u, float y, float nz, vec4 a, vec2 b) {
	if (int(a.x + 0.5) != sd) return 0.0;
	float dx = abs(u - a.y);
	float dy = y - a.w;
	float spread = a.z * 0.9 + max(dy, 0.0) * 0.45 + (nz - 0.5) * 0.4;
	float pl = (1.0 - smoothstep(spread * 0.4, spread, dx)) * smoothstep(-0.25, 0.02, dy) * exp(-max(dy, 0.0) / (0.8 * b.y + 0.3));
	float jb = (1.0 - smoothstep(a.z, a.z + 0.16 + 0.12 * nz, dx)) * step(b.x - 0.05, y) * step(y, a.w + 0.05) * 0.45;
	return (pl + jb) * min(b.y, 1.0) * (0.75 + 0.45 * nz);
}
%GENS%
float soot(vec3 p, vec3 n) {
	int sd = side_of(n);
	float u = face_u(p, sd);
	float nz = vn(vec2(u + p.z * 0.37, p.y) * 2.3) * 0.6 + vn(vec2(u, p.y) * 7.0) * 0.4;
	float s = sd >= 0 ? soot_ops(sd, u, p.y, nz) : 0.0;
	s = max(s, smoothstep(2.55, 3.15, p.y) * (0.22 + 0.4 * smoothstep(0.3, 0.7, vn(vec2(u * 3.0, p.y * 0.3)))));
	s = max(s, smoothstep(5.5, 6.3, p.y) * step(2.0, p.x) * step(p.z, -1.9) * (0.6 + 0.4 * nz));
	s = max(s, (1.0 - smoothstep(0.0, 0.7, p.y + (nz - 0.5) * 0.4)) * 0.6);
	return clamp(s, 0.0, 1.0);
}
"""

# The thatch (the walk-in's, walkin = true) and Kit-built straw (the alpha: over 0.75 stems running up the face, over
# 0.25 running across it, under that cut ends). Heaven: new reed combed straight, crisp courses, a soft sheen, no
# weathering. Hell: rotten: dark, furrowed where water ran, mould, char; the two holes cut out of the walk-in's slopes.
const STRAW_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform bool walkin = false;
uniform bool hell = false;
uniform vec3 tint = vec3(0.92, 0.75, 0.42);
%HOLES%
varying vec3 lp;
varying vec3 ln;
%LIB%
%REED%
float rag(float a) { return 1.0 + 0.18 * sin(3.0 * a + 1.3) + 0.1 * sin(5.0 * a + 0.4) + 0.06 * sin(9.0 * a + 2.1); }
float hole_d(vec4 h) {
	if (lp.z * h.w < 0.05) return 9.0;
	vec2 d = vec2(lp.x - h.x, (abs(lp.z) - h.y) * 1.34536);
	return length(d) / (h.z * rag(atan(d.y, d.x)));
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 n0 = normalize(ln);
	vec3 t = abs(n0.y) > 0.995 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t), dot(lp, cross(n0, t)));
	float px = max(fwidth(q.x), fwidth(q.y));
	float hd = 9.0;
	if (walkin && hell) {
		hd = min(hole_d(HOLE0), hole_d(HOLE1));
		if (hd < 1.0) discard;
	}
	int mode;
	vec3 base;
	if (walkin) {
		mode = COLOR.a < 0.7 ? 3 : (COLOR.a < 0.85 ? 2 : (COLOR.a < 0.95 ? 1 : 0));   // (finish2_b12.gd: UNDER, ENDS, COMBED, SLOPE)
		base = tint;
	} else {
		mode = COLOR.a > 0.75 ? 0 : (COLOR.a > 0.25 ? 1 : 2);
		base = COLOR.rgb;
	}
	vec2 sq = mode == 1 && !walkin ? vec2(q.y, q.x) : q;
	float fadef = smoothstep(0.003, 0.012, px);
	float stem = vn(vec2(sq.x * 140.0, sq.y * 5.0)) * 0.55 + vn(vec2(sq.x * 380.0, sq.y * 12.0)) * 0.45;
	stem = mix(stem, 0.5, fadef);
	float fine = vn(q * 60.0);
	vec3 col;
	float height = 0.0;
	float rough = 0.9;
	float spec = 0.3;
	if (mode == 3) {
		float bat = fract(q.y / 0.3);
		float lath = smoothstep(0.0, 0.02, bat) * (1.0 - smoothstep(0.16, 0.18, bat));
		col = mix(base * (0.42 + 0.2 * stem), vec3(0.3, 0.21, 0.12), lath);
		if (hell) col *= 0.35;
		height = lath * 0.006;
	} else if (mode == 2) {
		vec2 e = ends12(q, px);
		col = base * e.x * (hell ? 0.8 : 1.12);
		height = e.y;
	} else {
		float clump = vn(vec2(sq.x * 9.0, 1.7));
		// bundles: long streaks down the slope a hand wide, each its own shade (seen from afar as the straw's grain)
		float bund = vn(vec2(sq.x * 7.0, sq.y * 0.45)) * 0.6 + vn(vec2(sq.x * 22.0, sq.y * 1.2)) * 0.4;
		float butt = 1.0;
		vec4 reed = vec4(1.0, 0.0, 0.5, 0.0);
		if (walkin && mode == 0) {
			reed = reed12(q, px, hell ? 0.0 : 0.6);
			stem = 0.5;   // (the bundles have stems of their own)
		}
		if (!hell) {
			// combed: fine straight stems, soft even courses, bundles a breath apart in shade
			col = base * (0.84 + 0.22 * stem) * (0.86 + 0.26 * bund) * (0.97 + 0.04 * clump) * (0.9 + 0.1 * butt);
			col = mix(col, col * vec3(1.06, 1.02, 0.9), smoothstep(0.55, 0.85, bund) * 0.5);
			height = stem * 0.005 + bund * 0.006 + butt * 0.01 - (1.0 - butt) * 0.008;
			col *= reed.x;
			height += reed.y;
			rough = 0.6;
			spec = 0.42;
		} else {
			col = base * (0.6 + 0.5 * stem) * (0.7 + 0.55 * bund) * (0.85 + 0.25 * clump) * (0.82 + 0.18 * butt);
			height = stem * 0.01 + bund * 0.015 + butt * 0.012 + reed.y;
			col *= reed.x;
			// rotted furrows where the water ran down
			float fur = smoothstep(0.62, 0.86, vn(vec2(sq.x * 2.4, sq.y * 0.22 + 3.0)) * 0.75 + vn(vec2(sq.x * 9.0, sq.y * 0.6)) * 0.25);
			col *= 1.0 - 0.6 * fur;
			height -= fur * 0.03;
			// mould, greenish black, in the wet hollows
			float mo = smoothstep(0.58, 0.82, vn(q * 1.3 + 17.0) * 0.7 + vn(q * 6.0) * 0.3);
			col = mix(col, vec3(0.07, 0.09, 0.05) * (0.7 + 0.6 * stem), mo * 0.65);
			// a grey bloom of rot on the tops of the bundles
			col = mix(col, vec3(0.3, 0.29, 0.26) * (0.7 + 0.5 * stem), smoothstep(0.7, 0.9, bund) * 0.35 * (1.0 - mo));
			// char round the holes (ragged), and where sparks from the stack caught
			float ch = walkin ? (1.0 - smoothstep(1.0, 1.7 + 0.6 * vn(q * 3.0), hd)) : 0.0;
			if (walkin) {
				float sp = length(vec2(lp.x - 2.2, (lp.z + 1.0) * 1.3));
				ch = max(ch, (1.0 - smoothstep(0.35, 0.8 + 0.3 * vn(q * 4.0), sp)) * step(lp.z, 0.0));
			}
			col = mix(col, vec3(0.02, 0.018, 0.016) * (0.6 + 1.2 * vn(q * vec2(28.0, 55.0))), ch * 0.92);
			rough = 0.97;
			spec = 0.2;
		}
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)));
}
"""

# The lime render. Heaven: fresh limewash (tint), soft undulations and brush marks, nothing else. Hell: the oxblood
# (or ash) wash faded and flaking to bare render, the render fallen away in patches to the daub and the wattle
# behind it, damp streaks from the eaves, mould at the foot, soot over the openings, settlement cracks.
const WALL_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool hell = false;
uniform vec3 tint = vec3(0.97, 0.96, 0.92);
varying vec3 lp;
varying vec3 ln;
%LIB%
%SOOT%
float crk(vec2 p, vec4 c, float px) {
	vec2 a = c.xy;
	vec2 ab = c.zw - a;
	float L = length(ab);
	vec2 d = ab / L;
	vec2 nn = vec2(-d.y, d.x);
	float t = dot(p - a, d);
	if (t < 0.0 || t > L) return 0.0;
	float off = (vn(vec2(t * 6.0, a.x * 3.1)) - 0.5) * 0.12 + (vn(vec2(t * 25.0, a.y * 7.0)) - 0.5) * 0.03;
	float w = 0.002 + 0.004 * sin(3.14159 * t / L);
	return 1.0 - smoothstep(w, w + max(px, 0.0015), abs(dot(p - a, nn) - off));
}
%GENC%
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 n0 = normalize(ln);
	vec3 t = abs(n0.y) > 0.995 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 q = vec2(dot(lp, t), lp.y);
	float px = max(fwidth(q.x), fwidth(q.y));
	float und = vn(q * vec2(1.6, 2.2)) * 0.6 + vn(q * 6.0) * 0.4;
	float brush = vn(vec2(q.x * 3.0 + q.y * 1.5, q.y * 40.0 - q.x * 9.0));
	float fine = vn(q * 60.0) * 0.6 + vn(q * 150.0) * 0.4;
	vec3 col;
	float height;
	float rough;
	if (!hell) {
		col = tint * (0.95 + 0.05 * und + 0.025 * brush + 0.015 * fine);
		height = und * 0.003 + brush * 0.0008;
		rough = 0.88;
	} else {
		int sd = side_of(n0);
		float u = sd >= 0 ? face_u(lp, sd) : q.x;
		vec3 wash = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
		wash = mix(wash, vec3(dot(wash, vec3(0.3, 0.59, 0.11))), 0.5) * vec3(0.62, 0.58, 0.55) * (0.78 + 0.3 * und);
		// the wash only ever darkens: damp blooms and grime, never pale spots
		float damp = smoothstep(0.45, 0.8, vn(q * 0.9 + 5.0) * 0.7 + vn(q * 3.5) * 0.3);
		col = wash * (1.0 - 0.3 * damp);
		height = und * 0.003;
		// render falls away where the wet gets in: at the foot, the corners and under the eaves, in a few big
		// ragged patches rather than spots
		float dc = abs(n0.z) + 0.002 > abs(n0.x) ? 3.5 - abs(lp.x) : 3.0 - abs(lp.z);
		float zone = max(1.0 - smoothstep(0.6, 1.5, lp.y), 1.0 - smoothstep(0.3, 1.1, dc));
		zone = max(zone, smoothstep(2.2, 2.8, lp.y) * (1.0 - smoothstep(3.25, 3.6, lp.y)));
		float fm = vn(q * 0.55 + 11.0) * 0.6 + vn(q * 1.8) * 0.28 + vn(q * 7.0) * 0.12;
		fm = fm * 0.6 + zone * 0.48;
		float fall = smoothstep(0.645, 0.66, fm);
		float rim = smoothstep(0.62, 0.645, fm) * (1.0 - fall);
		float deep = smoothstep(0.74, 0.755, fm);
		float stake = 1.0 - smoothstep(0.016, 0.022, abs(fract(u / 0.3) - 0.5) * 0.3);
		float row = floor(lp.y / 0.07);
		float wy = fract(lp.y / 0.07);
		float weave = sin((u / 0.3 + row) * 3.14159);
		float withy = 1.0 - smoothstep(0.32, 0.42, abs(wy - 0.5 - 0.1 * weave));
		vec3 daub = vec3(0.22, 0.17, 0.12) * (0.75 + 0.35 * vn(q * 14.0) + 0.1 * fine);
		vec3 wood = vec3(0.17, 0.12, 0.08) * (0.75 + 0.35 * vn(vec2(u * 40.0, lp.y * 3.0)));
		vec3 wat = mix(vec3(0.03, 0.024, 0.02), wood, max(stake, withy));
		col = mix(col, col * 0.55 + vec3(0.05, 0.045, 0.04), rim);
		col = mix(col, mix(daub, wat, deep), fall);
		height = mix(height, -0.02 + 0.01 * max(stake, withy) * deep, fall) + rim * 0.004;
		rough = 0.95;
		float streak = smoothstep(0.55, 0.8, vn(vec2(u * 5.0, lp.y * 0.35))) * smoothstep(1.2, 3.0, lp.y);
		col = mix(col, col * vec3(0.5, 0.5, 0.46), streak * 0.65);
		float foot = 1.0 - smoothstep(0.0, 0.95, lp.y + (und - 0.5) * 0.4);
		col = mix(col, vec3(0.07, 0.08, 0.05) * (0.7 + 0.5 * fine), foot * 0.55);
		float s = soot(lp, n0);
		col = mix(col, vec3(0.015, 0.013, 0.012), min(s * 1.2, 1.0) * 0.94);
		float c = sd >= 0 ? cracks_ops(sd, vec2(u, lp.y), px) : 0.0;
		col = mix(col, vec3(0.012, 0.01, 0.01), c);
		height -= c * 0.01;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.03, px)));
}
"""

# Hell's overlay (next_pass): stone and the step (mode 0: soot, grime), timber and paint (1: soot, peeling, burnt
# blotches).
const OVERLAY_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, cull_back;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
%LIB%
%SOOT%
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 pq = vec2(lp.x + lp.z * 0.7, lp.y + lp.z * 0.3);
	float s = soot(lp, normalize(ln));
	vec3 c = vec3(0.005, 0.0045, 0.004);
	float a = s * 0.9;
	if (mode == 1) {
		float pe = smoothstep(0.68, 0.72, vn(pq * 6.0) * 0.7 + vn(pq * 25.0) * 0.3);
		c = mix(c, vec3(0.03, 0.022, 0.016) * (0.8 + 0.4 * vn(pq * 60.0)), pe);
		a = max(max(a, pe * 0.85), 0.28 + 0.22 * vn(pq * 3.0));
	} else {
		// a sooty grey film over the stone (kills any red), blacker in patches, green-black at the foot
		vec3 g = vec3(0.075, 0.07, 0.066) * (0.75 + 0.5 * vn(pq * 9.0));
		g = mix(g, vec3(0.012, 0.015, 0.008), smoothstep(0.6, 0.8, vn(pq * 2.0 + 5.0)) * 0.7);
		c = mix(g, c, clamp(s, 0.0, 1.0));
		a = max(a, 0.87 + 0.06 * vn(pq * 1.5) + 0.04 * (1.0 - smoothstep(0.0, 0.45, lp.y)));
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 0.95);
	ROUGHNESS = 1.0;
}
"""

# The casements' glass (and the lantern's), transparent over the lit liner. Heaven: clean, polished; Gilded: the top
# lights leaded with soft stained diamonds. Hell: smoked and grimy, lights cracked or broken out (shards left).
const GLASS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform bool hell = false;
uniform bool stained = false;
varying vec3 lp;
%LIB%
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 sz = max(UV2, vec2(0.02));
	vec3 dpx = dFdx(lp);
	vec3 dpy = dFdy(lp);
	vec2 dux = dFdx(UV);
	vec2 duy = dFdy(UV);
	float dd = dux.x * duy.y - duy.x * dux.y;
	dd = abs(dd) > 1e-12 ? dd : 1e-12;
	vec3 pu = (dpx * duy.y - dpy * dux.y) / dd;
	vec3 pv = (dpy * dux.x - dpx * duy.x) / dd;
	vec3 cen = floor((lp - pu * (UV.x - 0.5) - pv * (UV.y - 0.5)) * 4.0 + 0.5);
	float id = h21(cen.xz * 1.31 + cen.y * 0.77);
	vec2 cg = sz.y > 0.5 ? vec2(2.0, 3.0) : vec2(1.0);
	vec2 cuv = UV * cg;
	vec2 cell = floor(cuv);
	vec2 loc = fract(cuv);
	vec2 csz = sz / cg;
	float cid = h21(vec2(id * 97.0 + cell.x * 7.0, cell.y * 13.0 + id * 31.0));
	vec2 e2 = min(loc, 1.0 - loc) * csz;
	float edge = min(e2.x, e2.y);
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	if (!hell) {
		vec3 c = vec3(0.86, 0.93, 1.0);
		float a = 0.08 + 0.4 * fres;
		vec3 em = vec3(0.0);
		if (stained && cg.y > 1.5 && cell.y > 1.5) {
			vec2 dq = loc * csz / 0.075;
			vec2 r = vec2(dq.x + dq.y, dq.x - dq.y);
			vec2 fr = fract(r);
			float lead = min(min(fr.x, 1.0 - fr.x), min(fr.y, 1.0 - fr.y));
			float lw = 1.0 - smoothstep(0.05, 0.09, lead);
			float qid = h21(floor(r) + id * 13.0);
			vec3 sc = qid < 0.45 ? vec3(1.0, 0.86, 0.5) : (qid < 0.75 ? vec3(0.98, 0.8, 0.82) : vec3(0.76, 0.86, 1.0));
			c = mix(sc, vec3(0.28, 0.27, 0.27), lw);
			a = mix(0.6, 0.95, lw);
			em = sc * 0.2 * (1.0 - lw);
		}
		ALBEDO = c;
		ALPHA = a;
		EMISSION = em;
		ROUGHNESS = 0.03;
		SPECULAR = 0.9;
	} else {
		float gr = vn(lp.xy * 9.0 + lp.zy * 7.0) * 0.6 + vn(lp.xy * 31.0 + lp.zy * 23.0) * 0.4;
		vec3 c = mix(vec3(0.045, 0.034, 0.024), vec3(0.01, 0.008, 0.007), gr);
		float a = 0.45 + 0.3 * gr + 0.3 * (1.0 - smoothstep(0.0, 0.05, edge)) + 0.2 * loc.y;
		if (cid < 0.24) {
			float an = atan(loc.y - 0.5, loc.x - 0.5);
			float sh = 0.01 + 0.09 * pow(vn(vec2(an * 2.2 + cid * 40.0, cid * 9.0)), 2.0) + 0.04 * step(0.8, h21(vec2(floor(an * 3.0), cid * 3.0)));
			if (edge > sh) discard;
			a = 0.85;
		} else if (cid < 0.56) {
			vec2 cp = vec2(0.25 + 0.5 * h21(vec2(cid, 3.1)), 0.25 + 0.5 * h21(vec2(cid, 7.7))) * csz;
			vec2 dv = loc * csz - cp;
			float rr = length(dv);
			float an = atan(dv.y, dv.x);
			float seg = (an + 3.14159) / 6.28318 * 7.0;
			float jit = (h21(vec2(floor(seg), cid * 5.0)) - 0.5) * 0.7;
			float ak = (floor(seg) + 0.5 + jit) / 7.0 * 6.28318 - 3.14159;
			float wl = max(0.0015, fwidth(rr) * 0.8);
			float line = 1.0 - smoothstep(wl, wl * 2.0, rr * abs(sin(an - ak)));
			c = mix(c, vec3(0.16, 0.15, 0.14), line * 0.8);
			a = max(a, line * 0.9);
		}
		ALBEDO = c;
		ALPHA = clamp(a, 0.0, 0.95);
		ROUGHNESS = 0.45;
		SPECULAR = 0.4;
	}
}
"""

# Kit boards (UV along the grain): the vertex colour, a grain, the alpha how sound it is (0 burnt black).
const WOOD_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
%LIB%
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float ch = 1.0 - COLOR.a;
	vec2 q = UV;
	float wav = vn(vec2(q.x * 1.5, q.y * 4.0));
	float grain = 0.5 + 0.5 * sin((q.y + wav * 0.05) * 240.0);
	float fib = vn(vec2(q.x * 40.0, q.y * 300.0));
	c *= 0.78 + 0.22 * grain * (0.7 + 0.6 * fib);
	float cell = vn(q * vec2(28.0, 55.0));
	vec3 burnt = vec3(0.018, 0.016, 0.014) * (0.6 + 1.0 * smoothstep(0.35, 0.75, cell));
	c = mix(c, burnt, smoothstep(0.0, 1.0, ch + (vn(q * 3.0) - 0.5) * 0.5 * ch));
	ALBEDO = c;
	ROUGHNESS = mix(0.75, 0.95, ch);
}
"""


static func _gen_soot() -> String:
	var s := "float soot_ops(int sd, float u, float y, float nz) {\n\tfloat s = 0.0;\n"
	for o: Array in OPS:
		s += "\ts = max(s, plume(sd, u, y, nz, vec4(%.1f, %.3f, %.3f, %.3f), vec2(%.3f, %.3f)));\n" % [o[0], o[1], o[2], o[3], o[4], o[5]]
	return s + "\treturn s;\n}\n"


static func _gen_crack() -> String:
	var c := "float cracks_ops(int sd, vec2 p, float px) {\n\tfloat r = 0.0;\n"
	for q: Array in CRACKS:
		c += "\tif (sd == %d) r = max(r, crk(p, vec4(%.3f, %.3f, %.3f, %.3f), px));\n" % [q[0], q[1], q[2], q[3], q[4]]
	return c + "\treturn r;\n}\n"


static func _code(src: String) -> String:
	var holes := ""
	for i in HOLES.size():
		var h: Array = HOLES[i]
		holes += "const vec4 HOLE%d = vec4(%.3f, %.3f, %.3f, %.1f);\n" % [i, h[0], h[1], h[2], h[3]]
	return src.replace("%LIB%", LIB).replace("%REED%", B12.REED).replace("%SOOT%", SOOT_LIB).replace("%GENS%", _gen_soot()).replace("%GENC%", _gen_crack()).replace("%HOLES%", holes)


static var _shaders := {}
static var recipes := {}   # a material of our own -> [the function here that gives it, what it was given]: map_cache.gd asks for it again so
static func _sm(key: String, src: String, params: Dictionary) -> ShaderMaterial:
	var ck := key + str(params)
	if _shaders.has(ck):
		return _shaders[ck]
	if not _shaders.has("sh:" + key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(_code(src))
		_shaders["sh:" + key] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders["sh:" + key]
	for p: String in params:
		m.set_shader_parameter(p, params[p])
	_shaders[ck] = m
	recipes[m] = ["_sm", [key, src, params]]
	return m


# ---------------------------------------------------------------- adjust: the built cottage

# the walk-in's surfaces (material ids): thatch 400, render 406, fieldstone 407, timber 9, painted frames 303,
# window box 7, step 23, plaster 0
const OVERLAID := {"m407": 0, "m23": 0, "m0": 0, "m9": 1, "m303": 1, "m7": 1}
static var _meshes := {}


static func adjust(root: Node3D, hv: bool, look: int) -> void:
	for n in root.find_children("*", "", true, false):
		var nm := String(n.name)
		if n is MultiMeshInstance3D and nm.begins_with("WindowBox"):
			(n as MultiMeshInstance3D).visible = false    # (the base's flowers: ours are drawn per theme)
		elif n is MeshInstance3D:
			var mi: MeshInstance3D = n
			if nm.begins_with("Loose_"):   # (stray straws, of this roof's own straw)
				var own: Color = STRAW[look] if hv else ROT[look]
				mi.mesh = HC.straws(own.lightened(0.12) if hv else own.lightened(0.05), false)
				continue
			if nm.begins_with("Ornament"):
				if "Smoke" in nm:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			if not (mi.mesh is ArrayMesh):
				continue
			if nm == "Mesh" or nm == "Dressing":
				mi.mesh = _remat(mi.mesh, nm, hv, look)


static func _pick(tag: String, sn: String, m: Material, hv: bool, look: int) -> Material:
	var K: GDScript = load("res://scripts/house_kit.gd")
	if tag == "Mesh":
		if sn == "m400":
			var st: Color = STRAW[look] if hv else ROT[look]
			return _sm("thatch", STRAW_SHADER, {"walkin": true, "hell": not hv, "tint": Vector3(st.r, st.g, st.b)})
		if sn == "m406":
			return _sm("wall", WALL_SHADER, {"hell": not hv, "tint": LIME[look]})
		if hv:
			return _clean(m) if sn == "m407" else m
		return _over(m, OVERLAID[sn]) if OVERLAID.has(sn) else m
	if m == K.dmat("glass"):
		return _sm("glass", GLASS_SHADER, {"hell": not hv, "stained": hv and look == 1})
	if m == K.dmat("bulb"):
		return material("own_lamp" if hv else "own_sick")
	if not hv and m == K.dmat("paint"):
		return _over(m, 1)
	return m


static func _over(m: Material, mode: int) -> Material:
	var key := "over:%d:%d" % [m.get_instance_id(), mode]
	if not _shaders.has(key):
		var c := m.duplicate() as Material
		c.next_pass = _sm("over", OVERLAY_SHADER, {"mode": mode})
		_shaders[key] = c
		recipes[c] = ["_over", [m, mode]]
	return _shaders[key]


# Heaven's fieldstone without the moss in its joints (a copy of the kit's material, the moss line left out).
static func _clean(m: Material) -> Material:
	if not (m is ShaderMaterial) or (m as ShaderMaterial).shader == null:
		return m
	var key := "clean:%d" % m.get_instance_id()
	if not _shaders.has(key):
		var lines := []
		for l: String in (m as ShaderMaterial).shader.code.split("\n"):
			if not ("vec3(0.28, 0.34, 0.16)" in l or "vec3(0.32, 0.36, 0.22)" in l):
				lines.append(l)
		var sh: Shader = load("res://scripts/shader_ahead.gd").of("\n".join(lines))
		var c := m.duplicate() as ShaderMaterial
		c.shader = sh
		_shaders[key] = c
		recipes[c] = ["_clean", [m]]
	return _shaders[key]


# What hell cuts out of the Dressing: the front window's left shutter, the taller
# pot. [box transform (unit axes), half extents].
static func _cuts() -> Array:
	var out := []
	out.append([Transform3D(Basis(), Vector3(0.465, 1.62, 3.08)), Vector3(0.36, 0.62, 0.06)])
	out.append([Transform3D(Basis(), POT1 + Vector3.UP * 0.25), Vector3(0.15, 0.26, 0.15)])
	return out


static func _cut(arrays: Array, boxes: Array) -> Array:
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var inv := []
	for b: Array in boxes:
		inv.append([(b[0] as Transform3D).affine_inverse(), b[1]])
	var inside := PackedByteArray()
	inside.resize(vs.size())
	for i in vs.size():
		var f := 0
		for b: Array in inv:
			var l: Vector3 = (b[0] as Transform3D) * vs[i]
			var h: Vector3 = b[1]
			if absf(l.x) <= h.x and absf(l.y) <= h.y and absf(l.z) <= h.z:
				f = 1
				break
		inside[i] = f
	var tri := PackedInt32Array()
	var idx = arrays[Mesh.ARRAY_INDEX]
	if idx == null or (idx as PackedInt32Array).is_empty():
		for i in vs.size():
			tri.append(i)
	else:
		tri = idx
	var keep := PackedInt32Array()
	for t in range(0, tri.size() - 2, 3):
		if inside[tri[t]] == 1 and inside[tri[t + 1]] == 1 and inside[tri[t + 2]] == 1:
			continue
		keep.append(tri[t])
		keep.append(tri[t + 1])
		keep.append(tri[t + 2])
	arrays[Mesh.ARRAY_INDEX] = keep
	return arrays


# A cached copy of the walk-in's Mesh or Dressing with its surfaces' materials swapped (_pick); the Dressing's glass
# gets the core's pane UVs; hell's Dressing loses what _cuts() names.
# The walk-in's own door lantern (house_cottage.gd `lc`): everything of the dressing round it goes, ours hangs there.
static var LAMP := Vector3(float(load("res://scripts/house_cottage.gd").DOOR[0]) - 1.25, 2.15, 3.3)
static func _remat(src: ArrayMesh, tag: String, hv: bool, look: int) -> ArrayMesh:
	var key := "%s:%d:%s:%d" % [tag, src.get_instance_id(), hv, look]
	if _meshes.has(key):
		return _meshes[key]
	var K: GDScript = load("res://scripts/house_kit.gd")
	var cuts := _cuts() if tag == "Dressing" and not hv else []
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var mat := src.surface_get_material(si)
		var fmt := src.surface_get_format(si)
		var flags := 0
		for ch in 4:
			var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
		if tag == "Dressing" and mat == K.dmat("glass"):
			var tmp := ArrayMesh.new()
			tmp.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays)
			arrays = HH._with_panes(tmp).surface_get_arrays(0)
			flags = 0
		elif not cuts.is_empty() and (mat == K.dmat("paint") or mat == K.dmat("iron")):
			arrays = _cut(arrays, cuts)
		if tag == "Dressing":
			arrays = _cut(arrays, [[Transform3D(Basis(), LAMP + Vector3(0, 0.16, -0.06)), Vector3(0.17, 0.32, 0.24)]])
			if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				continue
		var so := out.get_surface_count()
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays, [], {}, flags)
		out.surface_set_material(so, _pick(tag, src.surface_get_name(si), mat, hv, look))
		out.surface_set_name(so, src.surface_get_name(si))
	_meshes[key] = out
	return out
