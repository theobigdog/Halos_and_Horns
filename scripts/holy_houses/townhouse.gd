# (Ted, Dec 19: "If you can't enter it. Shut the door": both front doors are shut now, whatever is said of them below.)
# Heavenly / Hellish Townhouse (solid), note #25 rebuild. The walk-in townhouse (house_townhouse.gd) closed up by
# the core: a two-storey Georgian brick house (walls x -4..4, z -3.5..3.5, faces), a stone plinth, a string course
# (3.15..3.45, out 0.08), a cornice, stone lintels with keystones, window architraves (u +-0.752, out 0.066, sill
# projecting to ~0.19), a doorcase (pilasters x 0.77..0.97 / 3.03..3.23, a hood 2.95..3.244 out to 0.56, two
# brackets), two steps (x 0.7..3.3, out 0.75), a slate hip roof (eaves 6.54, ridge x -0.5..0.5 at 9.505), two stacks.
#
# Who lives here. Heaven: a well-kept family house of the blessed. Its brick is limewashed (a soft blush cream, or
# honey on Gilded), every joint crisp; the door stands wide, its sky-blue leaves folded back into a lit hall, a
# stained sunburst in the fanlight, gilt lanterns glowing on the hood, a gilt halo on its fascia, white lilies in
# stone urns on the step and a mat at the threshold; window boxes of white roses and lilies with trailing ivy; white
# climbing roses up the side and the back; white railings with gilt spear tips; a gilt dove on the weathervane. The
# glass is clean and polished (Gilded: leaded amber margins in the top lights).
# Hell: the same house fallen to demons and gutted by fire. Raked-out joints, spalled bricks, stair-step settlement
# cracks along the mortar, soot plumes over every opening (heaviest over the door, where the fire came out), lime
# washed out under the sills, a grimy foot; the stone, trim and frames sooted and peeling, the roof blotched. The
# doorway is ruined: one leaf gone (its torn hinges and a splinter left on the jamb), the other charred and hanging
# off its top hinge, swung into the hall; the fanlight smashed; a horned skull on the hood; one lantern tilted with a
# sickly light, the other lying broken. Four windows are boarded (planks nailed on, one hanging by a nail), the rest
# smoked and cracked, quarries broken out; dead stalks in the boxes; dead brambles where the roses were; rusted,
# bent railings with bars missing and a broken chain; rubble (bricks, slates, a chimney pot) round the foot; slipped
# slates and holes in the roof showing battens; a snapped weathervane; cobwebs in the corners.
# Condition is this file's own (the walk-in's materials have no `cond` dial): adjust() gives the brick an own shader
# (painted in heaven, decayed in hell), lays a soot/peel overlay (next_pass) on the hell stone, trim, frames and roof,
# and gives the glass an own transparent shader (pane UVs from HH._pane_uv). No glowing panes, no glowing cracks.
extends RefCounted

const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const CW = preload("res://scripts/cobweb.gd")
const HH = preload("res://scripts/holy_houses.gd")
const Potting = preload("res://scripts/potting.gd")
const RM = preload("res://scripts/refined_models.gd")

const XW := 4.0
const ZF := 3.5
const SC0 := 3.15
const SC1 := 3.45
const DOOR_X := 2.0
const DOOR_W := 1.7
const RIDGE := 9.505
const PITCH := 0.75
const ARCH := 0.752        # the architrave's half width round a 1.2 window
const ARCH_OUT := 0.066
# windows: [side, u, sill, head, state (0 shut, 1 wide, 2 ajar)]
const WINS := [["front", -0.6, 1.0, 2.45, 0], ["front", -2.6, 1.0, 2.45, 2], ["front", -2.4, 4.3, 5.8, 0],
	["front", 0.0, 4.3, 5.8, 1], ["front", 2.4, 4.3, 5.8, 0], ["back", 1.5, 1.0, 2.45, 1], ["back", -1.8, 4.3, 5.8, 0],
	["back", 1.8, 4.3, 5.8, 2], ["right", 0.0, 1.0, 2.45, 0], ["right", 0.0, 4.3, 5.8, 0], ["left", 0.0, 4.3, 5.8, 1]]
# the base's own window boxes (upstairs front, u +-2.4): top 4.16, out 0.1..0.34
const BASE_BOXES := [-2.4, 2.4]
# heaven: new boxes [side, u, sill]; hell: boarded windows [side, u, sill, head]
const NEW_BOXES := [["front", -0.6, 1.0], ["right", 0.0, 1.0], ["right", 0.0, 4.3], ["back", -1.8, 4.3]]
const BOARDED := [["front", -0.6, 1.0, 2.45], ["front", 2.4, 4.3, 5.8], ["right", 0.0, 1.0, 2.45], ["back", -1.8, 4.3, 5.8]]
# the soot / runs shader's openings: [side id (0 front 1 back 2 right 3 left), u, half width, head, sill, weight]
const OPS := [[0, 2.0, 0.85, 2.75, 0.15, 1.5], [0, -0.6, 0.6, 2.45, 1.0, 0.75], [0, -2.6, 0.6, 2.45, 1.0, 1.0],
	[0, -2.4, 0.6, 5.8, 4.3, 0.7], [0, 0.0, 0.6, 5.8, 4.3, 1.15], [0, 2.4, 0.6, 5.8, 4.3, 0.6],
	[1, 1.5, 0.6, 2.45, 1.0, 1.0], [1, -1.8, 0.6, 5.8, 4.3, 0.6], [1, 1.8, 0.6, 5.8, 4.3, 0.9],
	[2, 0.0, 0.6, 2.45, 1.0, 0.7], [2, 0.0, 0.6, 5.8, 4.3, 0.6], [3, 0.0, 0.6, 5.8, 4.3, 1.1]]
# settlement cracks (stepped along the joints): [side id, u0, y0, u1, y1]
const CRACKS := [[0, -1.45, 2.62, -1.92, 3.14], [0, -1.97, 3.47, -1.66, 4.16], [2, 0.83, 0.87, 1.3, 0.47],
	[2, -0.84, 2.62, -1.32, 3.14], [1, 2.33, 2.62, 2.9, 3.14], [1, -0.98, 4.17, -0.42, 3.47]]

const GOLD := Color(0.96, 0.8, 0.42)
const IRON := Color(0.11, 0.1, 0.09)
const RUST := Color(0.3, 0.14, 0.07)
const BONE := Color(0.84, 0.79, 0.68)
const LEAF := Color(0.24, 0.42, 0.2)
const WHITE := Color(0.97, 0.96, 0.93)
const DEAD := Color(0.24, 0.19, 0.15)


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7712 + look + (0 if hv else 100)
	if hv:
		_heaven(k, look, rng)
	else:
		_hell(k, look, rng)


# ---------------------------------------------------------------- places on the walls

static func _out(side: String) -> Vector3:
	match side:
		"front": return Vector3.BACK
		"back": return Vector3.FORWARD
		"right": return Vector3.RIGHT
	return Vector3.LEFT


# A point on a wall: u along it (the base's own u: x on front and back, z on the sides), y up, `out` off its face.
static func _p(side: String, u: float, y: float, out: float) -> Vector3:
	match side:
		"front": return Vector3(u, y, ZF + out)
		"back": return Vector3(u, y, -ZF - out)
		"right": return Vector3(XW + out, y, u)
	return Vector3(-XW - out, y, u)


# Right-handed: x level along the face, y up, z out of it.
static func _bas(side: String) -> Basis:
	var o := _out(side)
	return Basis(Vector3.UP.cross(o), Vector3.UP, o)


# A basis whose y is `ax` (for lathes turned round any axis).
static func _yb(ax: Vector3) -> Basis:
	ax = ax.normalized()
	var x := (Vector3.FORWARD if absf(ax.y) > 0.9 else Vector3.UP).cross(ax).normalized()
	return Basis(x, ax, x.cross(ax).normalized())


static func _jit(c: Color, rng: RandomNumberGenerator, a := 0.08) -> Color:
	var f := 1.0 + rng.randf_range(-a, a)
	return Color(clampf(c.r * f, 0, 1), clampf(c.g * f, 0, 1), clampf(c.b * f, 0, 1), c.a)


# ---------------------------------------------------------------- heaven

static func _heaven(k, look: int, rng: RandomNumberGenerator) -> void:
	var wood: Color = HH.HOLY["wood"][look]
	# window boxes: the base's two upstairs ones filled, four new ones (only under shut windows: no leaf swings over)
	for u: float in BASE_BOXES:
		_flowers(k, "front", u, 4.16, rng)
	for b: Array in NEW_BOXES:
		_box(k, b[0], b[1], b[2], _jit(wood, rng, 0.03), false)
		_flowers(k, b[0], b[1], float(b[2]) - 0.14, rng)
	# climbing roses: the left side by the front corner, the back by the left corner
	_climber(k, "left", 1.75, 0.55, rng, true)
	_climber(k, "back", -3.0, 0.45, rng, true)
	_heaven_door(k, look, rng)
	_railings(k, -3.95, 0.55, true, rng)
	_railings(k, 3.45, 3.95, true, rng)
	_dove_vane(k)


static func _heaven_door(k, look: int, rng: RandomNumberGenerator) -> void:
	var g: SurfaceTool = k.st("gilt")
	# (the door is the house's own, shut: Ted, Dec 19, "If you can't enter it. Shut the door")
	# a threshold mat on the top step, a brass strip at the sill
	k.cbox(k.st("paint"), Vector3(DOOR_X, 0.158, 3.7), Vector3(0.9, 0.016, 0.34), 0.006, Color(0.2, 0.3, 0.52) if look == 0 else Color(0.55, 0.2, 0.18))
	k.cbox(k.st("paint"), Vector3(DOOR_X, 0.168, 3.7), Vector3(0.78, 0.006, 0.24), 0.002, Color(0.86, 0.78, 0.55))
	k.cbox(g, Vector3(DOOR_X, 0.156, 3.535), Vector3(1.6, 0.012, 0.05), 0.003, GOLD)
	# the hood: a gilt bead along the fascia's foot, a gilt halo with a star on its middle
	k.bar(g, Vector3(0.66, 2.967, 4.017), Vector3(3.34, 2.967, 4.017), 0.01, GOLD, 6)
	k.torus(g, Vector3(DOOR_X, 3.055, 4.02), Vector3.BACK, 0.072, 0.011, GOLD, 24, 6)
	k.blob(g, Vector3(DOOR_X, 3.055, 4.012), Vector3(0.03, 0.03, 0.01), GOLD, 5, 10)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		k.bar(g, Vector3(DOOR_X, 3.055, 4.015) + d * 0.035, Vector3(DOOR_X, 3.055, 4.015) + d * (0.052 if i % 2 else 0.06), 0.005, GOLD, 4)
	# lanterns standing on the hood's ends, warm
	for x: float in [0.82, 3.18]:
		_lantern(k, Vector3(x, 3.25, 3.82), Basis(), true, true)
	# white lilies in stone urns on the lower step's front corners
	for x: float in [0.88, 3.12]:
		_urn(k, Vector3(x, 0.1, 4.08), Basis(), Color(0.95, 0.94, 0.9), false)
		_lilies(k, Vector3(x, 0.1 + 0.29, 4.08), rng, true)


# ---------------------------------------------------------------- hell

static func _hell(k, look: int, rng: RandomNumberGenerator) -> void:
	for b: Array in BOARDED:
		_boards(k, b[0], b[1], b[2], b[3], rng)
	for u: float in BASE_BOXES:
		_dead_stalks(k, "front", u, 4.16, rng)
	_climber(k, "left", 1.75, 0.55, rng, false)
	_climber(k, "back", -3.0, 0.45, rng, false)
	_hell_door(k, look, rng)
	_railings(k, -3.95, 0.55, false, rng)
	_railings(k, 3.45, 3.95, false, rng)
	_rubble(k, look, rng)
	_roof_damage(k, rng)
	_broken_vane(k)
	# cobwebs: in two shut windows' reveals and under the hood
	CW.web(k, _p("front", -2.4 - 0.594, 5.8 - 0.006, -0.02), Vector3.RIGHT, Vector3.DOWN, 0.2, 0.17, Vector3.BACK)
	CW.web(k, _p("right", 0.594, 5.8 - 0.006, -0.02), Vector3.FORWARD, Vector3.DOWN, 0.18, 0.15, Vector3.RIGHT)
	CW.web(k, Vector3(0.958, 2.944, 3.625), Vector3.RIGHT, Vector3.DOWN, 0.28, 0.24, Vector3.BACK)
	CW.web(k, Vector3(3.042, 2.944, 3.625), Vector3.LEFT, Vector3.DOWN, 0.22, 0.2, Vector3.BACK)


static func _hell_door(k, look: int, rng: RandomNumberGenerator) -> void:
	var ir: SurfaceTool = k.st("iron")
	# (the door is the house's own, shut. The leaf that hung here is still worked out, into a Kit nobody keeps, so the
	# random numbers after it, and all they place, stay as they were)
	_leaf(k.get_script().new(), Transform3D(), 0.82, 2.12, HH.HELL["paint"][look], 0.25, true, "own_wood", rng)
	# a horned skull nailed on the hood
	HH._door_skull(k, Vector3(DOOR_X, 3.04, 4.0), Vector3.BACK, 0.24)
	# one lantern left on the hood, tilted, a sick light in its cracked glass; the other knocked over, dark
	_lantern(k, Vector3(0.82, 3.25, 3.82), Basis(Vector3.BACK, 0.16) * Basis(Vector3.UP, 0.3), false, true)
	_lantern(k, Vector3(3.12, 3.36, 3.78), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.5), false, false)
	# the urns: the left one cracked, dead stalks; the right one knocked over on the step, its soil spilt
	_urn(k, Vector3(0.88, 0.1, 4.08), Basis(), Color(0.28, 0.25, 0.23), true)
	_lilies(k, Vector3(0.88, 0.39, 4.08), rng, false)
	_urn(k, Vector3(3.0, 0.1 + 0.135, 4.08), Basis(Vector3.BACK, PI * 0.5 + 0.12) * Basis(Vector3.UP, 0.4), Color(0.28, 0.25, 0.23), true)
	k.blob(k.st("soil"), Vector3(2.68, 0.105, 4.1), Vector3(0.18, 0.02, 0.12), Color(0.18, 0.13, 0.1), 5, 12, 0.3)
	# the broken chain off the left newel, down onto the step
	var c0 := Vector3(0.55, 0.9, 3.96)
	var pts := []
	for i in 13:
		var t := float(i) / 12.0
		pts.append(c0 + Vector3(0.16 * t, -0.84 * t + 0.1 * sin(t * PI), 0.12 * t * t))
	_chain(k, pts)
	k.blob(ir, (pts[12] as Vector3) + Vector3(0.05, 0.04, 0.0), Vector3(0.035, 0.04, 0.015), RUST, 5, 10)


# ---------------------------------------------------------------- a door leaf (six panels)

# xf: the leaf's own space: x 0..w from its hinge edge to its free edge, y 0..h up, z across its thickness (0.045).
# burn: 1 = sound paint, toward 0 burnt black (own_wood); broken: one panel kicked out and a stile split.
static func _leaf(k, xf: Transform3D, w: float, h: float, col: Color, burn: float, broken: bool, bucket: String, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st(bucket)
	var bas := xf.basis.orthonormalized()
	var th := 0.045
	var rails := [[0.0, 0.22], [0.85, 1.03], [1.66, 1.78], [h - 0.12, h]]
	var cc := func(c: Color) -> Color:
		if bucket != "own_wood":
			return c
		return Color(c.r, c.g, c.b, clampf(burn + rng.randf_range(-0.12, 0.12), 0.0, 1.0))
	var piece := func(a: Vector3, b: Vector3, c: Color) -> void:
		k.board(st, xf * ((a + b) * 0.5), (b - a).abs(), cc.call(c), bas, 0.006)
	piece.call(Vector3(0, 0, -th * 0.5), Vector3(0.11, h, th * 0.5), col)
	piece.call(Vector3(w - 0.11, 0, -th * 0.5), Vector3(w, h, th * 0.5), col.darkened(0.03))
	for r: Array in rails:
		piece.call(Vector3(0.11, r[0], -th * 0.5), Vector3(w - 0.11, r[1], th * 0.5), col.darkened(0.02))
	var mw := 0.04
	for i in 3:
		var y0: float = rails[i][1]
		var y1: float = rails[i + 1][0]
		piece.call(Vector3(w * 0.5 - mw, y0, -th * 0.5), Vector3(w * 0.5 + mw, y1, th * 0.5), col)
		for cx in 2:
			if broken and i == 0 and cx == 1:
				# kicked out: two splinters left in the groove
				var sx := w * 0.5 + mw
				piece.call(Vector3(sx, y0, -0.008), Vector3(sx + 0.07, y0 + 0.34, 0.008), col.darkened(0.2))
				piece.call(Vector3(w - 0.11 - 0.05, y1 - 0.22, -0.008), Vector3(w - 0.11, y1, 0.008), col.darkened(0.2))
				continue
			var x0 := 0.11 if cx == 0 else w * 0.5 + mw
			var x1 := w * 0.5 - mw if cx == 0 else w - 0.11
			piece.call(Vector3(x0, y0, -0.009), Vector3(x1, y1, 0.009), col.lightened(0.02))
			# the raised field, 5 cm in from the frame
			piece.call(Vector3(x0 + 0.05, y0 + 0.05, -0.016), Vector3(x1 - 0.05, y1 - 0.05, 0.016), col.lightened(0.04))


# ---------------------------------------------------------------- windows

# A new window box under a sill, as the base's own (top sill - 0.14, 16 cm deep, out 0.1..0.34), on iron brackets.
static func _box(k, side: String, u: float, sill: float, col: Color, _hell: bool) -> void:
	var top := sill - 0.14
	var bas := _bas(side)
	k.board(k.st("own_wood"), _p(side, u, top - 0.08, 0.22), Vector3(1.4, 0.16, 0.24), col, bas, 0.01)
	var ir: SurfaceTool = k.st("iron")
	for dx: float in [-0.5, 0.5]:
		k.tube(ir, [_p(side, u + dx, top - 0.35, 0.012), _p(side, u + dx, top - 0.172, 0.012), _p(side, u + dx, top - 0.172, 0.3)], 0.012, IRON, 6)


# White roses and lilies in a box (its top `top`), kept in its front 14 cm (clear of the sill above it), ivy trailing
# over the front.
static func _flowers(k, side: String, u: float, top: float, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var o := _out(side)
	for i in 4:
		var du := -0.52 + i * 0.347
		k.blob(p, _p(side, u + du, top + 0.025, 0.27), _flat(side, Vector3(0.2, 0.06, 0.06)), _jit(LEAF, rng, 0.15), 5, 10, 0.25)
	for i in 7:
		var du := rng.randf_range(-0.62, 0.62)
		var at := _p(side, u + du, top + rng.randf_range(0.07, 0.14), rng.randf_range(0.24, 0.31))
		k.blob(p, at, Vector3(0.034, 0.028, 0.034), _jit(WHITE, rng, 0.02), 5, 8)
		k.blob(p, at + Vector3.UP * 0.02, Vector3(0.016, 0.012, 0.016), Color(0.98, 0.94, 0.82), 3, 6)
	for i in 4:
		var du := -0.45 + i * 0.3 + rng.randf_range(-0.05, 0.05)
		var base := _p(side, u + du, top + 0.03, 0.27)
		var tip := base + Vector3.UP * rng.randf_range(0.22, 0.3) + o * 0.03
		k.tube(p, [base, tip], 0.004, Color(0.3, 0.5, 0.24), 4)
		k.lathe(p, [[0.0, 0.0, Color(0.9, 0.88, 0.7)], [0.006, 0.0], [0.01, 0.04, WHITE], [0.03, 0.075], [0.026, 0.08, null, true], [0.0, 0.05]], 8, tip, Callable(), _yb(Vector3.UP + o * 0.5))
	# ivy over the box's front
	for i in 2:
		var du := -0.35 + i * 0.7 + rng.randf_range(-0.08, 0.08)
		var pts := []
		for j in 6:
			var t := float(j) / 5.0
			pts.append(_p(side, u + du + 0.04 * sin(t * 4.0 + i), top + 0.02 - 0.34 * t, 0.355 + 0.015 * t))
		k.tube(p, pts, 0.003, Color(0.25, 0.35, 0.18), 4)
		for j in range(1, 6):
			k.blob(p, (pts[j] as Vector3) + o * 0.012, _flat(side, Vector3(0.024, 0.02, 0.008)), _jit(LEAF.darkened(0.1), rng, 0.15), 3, 6)


# Dead stalks and a few black leaves in a box (hell).
static func _dead_stalks(k, side: String, u: float, top: float, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var o := _out(side)
	k.blob(p, _p(side, u, top + 0.01, 0.27), _flat(side, Vector3(0.62, 0.025, 0.06)), Color(0.09, 0.07, 0.06), 5, 14, 0.2)
	for i in 11:
		var du := rng.randf_range(-0.6, 0.6)
		var base := _p(side, u + du, top + 0.02, rng.randf_range(0.23, 0.31))
		var lean := _along(side) * rng.randf_range(-0.12, 0.12) + o * rng.randf_range(0.0, 0.08)
		var hgt := rng.randf_range(0.18, 0.4)
		var droop := 1.0 if i % 3 == 0 else 0.0
		var pts := [base, base + Vector3.UP * hgt * 0.5 + lean * 0.4, base + Vector3.UP * hgt * (1.0 - 0.45 * droop) + lean + o * 0.08 * droop]
		var c := _jit(DEAD, rng, 0.2)
		k.tube(p, pts, 0.004, c, 4)
		k.blob(p, pts[2], Vector3(0.016, 0.022, 0.016), c.darkened(0.4), 4, 8)


# Planks nailed across a window's architrave (on its face, out 0.066), one hanging by a nail over the others.
static func _boards(k, side: String, u: float, sill: float, head: float, rng: RandomNumberGenerator) -> void:
	var wd: SurfaceTool = k.st("own_wood")
	var ir: SurfaceTool = k.st("iron")
	var bas := _bas(side)
	var o := _out(side)
	var th := 0.025
	var z0 := ARCH_OUT + 0.006 + th * 0.5
	var ys := [sill + 0.19, sill + 0.56, sill + 0.93, sill + 1.27]
	var hang := 2
	for i in ys.size():
		var plen := rng.randf_range(1.5, 1.62)
		var wide := rng.randf_range(0.17, 0.21)
		var ang := rng.randf_range(-0.025, 0.025) if i > 0 else 0.0
		var du := rng.randf_range(-0.04, 0.04)
		var y: float = ys[i]
		var col := Color(0.3, 0.25, 0.2).lerp(Color(0.2, 0.16, 0.13), rng.randf())
		col.a = rng.randf_range(0.6, 1.0)
		var zz := z0
		var b := bas * Basis(Vector3.BACK, ang)
		var c := _p(side, u + du, y, zz)
		var nails := [-0.68, 0.68]
		if i == hang:
			# hanging by its left nail, swung down 24 degrees, lying on the planks under it
			var pin := _p(side, u + du - 0.68, y, 0.0)
			ang = -0.42
			b = bas * Basis(Vector3.BACK, ang)
			zz = z0 + th + 0.002
			var along := b.x
			c = pin + o * zz + along * 0.68
			nails = [-0.68]
		k.board(wd, c, Vector3(plen, wide, th), col, b, 0.006)
		for nx: float in nails:
			for ny: float in [-0.05, 0.05]:
				var at := c + b.x * nx + b.y * ny + o * (th * 0.5)
				k.lathe(ir, [[0.0, 0.0, RUST], [0.007, 0.0], [0.007, 0.002], [0.0, 0.004]], 6, at, Callable(), _yb(o))


# ---------------------------------------------------------------- climbers (white roses / dead brambles)

static func _climber(k, side: String, u0: float, half: float, rng: RandomNumberGenerator, hv: bool) -> void:
	var p: SurfaceTool = k.st("paint")
	var o := _out(side)
	var stem := Color(0.32, 0.36, 0.2) if hv else Color(0.14, 0.11, 0.09)
	var top := 3.05   # under the string course
	for c in 4:
		var spread := (float(c) / 3.0 - 0.5) * 2.0
		var pts := []
		var n := 7
		for j in n:
			var t := float(j) / (n - 1)
			var uu := u0 + spread * half * sqrt(t) + 0.06 * sin(t * 7.0 + c * 1.3)
			var y := 0.04 + (top - 0.25 * absf(spread)) * t
			var out := 0.075 if y < 0.5 else 0.07 + 0.012 * sin(t * 5.0 + c)
			pts.append(_p(side, uu, y, out))
		k.tube(p, pts, 0.011 if c == 1 else 0.008, stem, 5)
		for j in range(1, n):
			var a: Vector3 = pts[j - 1]
			var b: Vector3 = pts[j]
			for m in 2:
				var at := a.lerp(b, (m + 0.5) / 2.0)
				var side_u := (1.0 if (j + m) % 2 == 0 else -1.0) * 0.04
				var lfp := at + _along(side) * side_u + o * ((0.04 if hv else 0.022) + (0.025 if at.y < 0.55 else 0.0))
				if hv:
					k.blob(p, lfp, _flat(side, Vector3(0.085, 0.065, 0.026)), _jit(LEAF, rng, 0.2), 4, 7, 0.35)
				elif rng.randf() < 0.55:
					# thorns, and now and then a shrivelled black leaf
					k.lathe(p, [[0.0, 0.0, stem], [0.006, 0.0], [0.0, 0.03]], 4, at + o * 0.005, Callable(), _yb(_along(side) * signf(side_u) + Vector3.UP * 0.3))
					if rng.randf() < 0.3:
						k.blob(p, lfp, _flat(side, Vector3(0.03, 0.02, 0.01)), Color(0.08, 0.06, 0.05), 4, 6, 0.4)
			if hv and j > 2 and rng.randf() < 0.5:
				var rp := b + _along(side) * rng.randf_range(-0.06, 0.06) + o * 0.045
				k.blob(p, rp, Vector3(0.038, 0.032, 0.038), _jit(WHITE, rng, 0.02), 4, 8)
				k.blob(p, rp + o * 0.022, Vector3(0.016, 0.016, 0.016), Color(0.99, 0.95, 0.8), 3, 6)
			elif not hv and j > 4 and rng.randf() < 0.25:
				k.blob(p, b + o * 0.03, Vector3(0.016, 0.02, 0.016), Color(0.22, 0.05, 0.04), 4, 8)


static func _along(side: String) -> Vector3:
	return Vector3.RIGHT if side == "front" or side == "back" else Vector3.BACK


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


# Half-sizes given as (along the wall, up, out of it) to world axes.
static func _flat(side: String, r: Vector3) -> Vector3:
	return r if side == "front" or side == "back" else Vector3(r.z, r.y, r.x)


# ---------------------------------------------------------------- the doorstep

# A lantern standing at `at` (its foot), turned by bas: lit = a glowing body (heaven warm, hell sick); unlit: the
# frame alone, its glass gone.
static func _lantern(k, at: Vector3, bas: Basis, hv: bool, lit: bool) -> void:
	var col := GOLD if hv else RUST
	k.lathe(k.st("gilt" if hv else "iron"), [[0.0, 0.0, col], [0.062, 0.0], [0.062, 0.016], [0.034, 0.034], [0.028, 0.052], [0.0, 0.052]], 10, at, Callable(), bas)
	LK.hang(k, at + bas * Vector3(0, 0.448, 0), bas, "holy" if hv else "hell", lit)


static func _urn(k, at: Vector3, bas: Basis, col: Color, cracked: bool) -> void:
	var st: SurfaceTool = k.st("paint")
	var prof := [[0.0, 0.0, col], [0.09, 0.0], [0.09, 0.035], [0.05, 0.06, col.darkened(0.05), true], [0.045, 0.1],
		[0.1, 0.16, col, true], [0.13, 0.24], [0.14, 0.28, col.lightened(0.05), true], [0.13, 0.3], [0.12, 0.3, Color(0.18, 0.13, 0.1)], [0.0, 0.3]]
	Potting.kit_pot(k, "clay", prof, 20, at, bas)
	if cracked:
		# a chip out of the rim, a dark crack down the bowl (a groove of dark paint 6 mm proud)
		var xf := Transform3D(bas, at)
		var pts := [xf * Vector3(0.143, 0.28, 0.0), xf * Vector3(0.136, 0.24, 0.02), xf * Vector3(0.12, 0.2, 0.01), xf * Vector3(0.106, 0.165, 0.03)]
		k.tube(st, pts, 0.004, Color(0.05, 0.04, 0.035), 4)


static func _lilies(k, soil: Vector3, rng: RandomNumberGenerator, hv: bool) -> void:
	var p: SurfaceTool = k.st("paint")
	k.blob(k.st("soil"), soil, Vector3(0.12, 0.02, 0.12), Color(0.2, 0.145, 0.105), 5, 14)
	var n := 5 if hv else 6
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var base := soil + d * 0.04
		if hv:
			var tip := base + Vector3.UP * rng.randf_range(0.42, 0.58) + d * 0.1
			k.tube(p, [base, base + Vector3.UP * 0.25 + d * 0.03, tip], 0.005, Color(0.3, 0.48, 0.22), 5)
			k.lathe(p, [[0.0, 0.0, Color(0.92, 0.88, 0.6)], [0.007, 0.0], [0.012, 0.05, WHITE], [0.038, 0.1], [0.033, 0.106, null, true], [0.0, 0.065]], 8, tip, Callable(), _yb(Vector3.UP + d * 0.9))
			k.blob(p, base + Vector3.UP * 0.12 + d * 0.06, Vector3(0.025, 0.11, 0.025), LEAF, 4, 8)
		else:
			var hgt := rng.randf_range(0.25, 0.45)
			var tip := base + Vector3.UP * hgt * 0.7 + d * 0.16
			_tube(k, p, [base, base + Vector3.UP * hgt, tip], 0.005, _jit(DEAD, rng, 0.2), 4)
			k.blob(p, tip, Vector3(0.02, 0.025, 0.02), Color(0.07, 0.05, 0.04), 4, 8)


# Area railings along the street front (on a kerb at z 3.96): heaven white with gilt spear tips and urn-topped
# newels; hell rusted, bars bent and missing, tips broken, the top rail sagging.
static func _railings(k, x0: float, x1: float, hv: bool, rng: RandomNumberGenerator) -> void:
	var z := 3.96
	var ir: SurfaceTool = k.st("paint" if hv else "iron")
	var g: SurfaceTool = k.st("gilt") if hv else ir
	var bar := Color(0.95, 0.95, 0.93) if hv else RUST
	var kerb := Color(0.92, 0.9, 0.86) if hv else Color(0.2, 0.18, 0.17)
	k.cbox(k.st("paint"), Vector3((x0 + x1) * 0.5, 0.06, z), Vector3(x1 - x0, 0.12, 0.16), 0.01, kerb)
	var sag := func(x: float) -> float:
		if hv:
			return 0.0
		var t := (x - x0) / (x1 - x0)
		return -0.07 * sin(clampf(t, 0.0, 1.0) * PI) if x1 - x0 > 1.0 else 0.0
	# newels at the ends
	for x: float in [x0 + 0.03, x1 - 0.03]:
		k.cbox(ir, Vector3(x, 0.6, z), Vector3(0.05, 0.96, 0.05), 0.006, bar)
		if hv:
			k.lathe(g, [[0.0, 0.0, GOLD], [0.03, 0.0], [0.02, 0.03], [0.035, 0.06], [0.0, 0.1]], 12, Vector3(x, 1.08, z))
		else:
			k.lathe(g, [[0.0, 0.0, RUST], [0.03, 0.0], [0.01, 0.04], [0.0, 0.16]], 6, Vector3(x, 1.08, z))
	# the rails
	for y: float in [0.22, 0.9]:
		var pts := []
		var n := 8
		for i in n + 1:
			var x := lerpf(x0 + 0.03, x1 - 0.03, float(i) / n)
			pts.append(Vector3(x, y + (sag.call(x) if y > 0.5 else 0.0), z))
		k.tube(ir, pts, 0.013, bar, 6)
	var nb := int((x1 - x0 - 0.1) / 0.12)
	for i in range(1, nb):
		var x := x0 + 0.03 + (x1 - x0 - 0.06) * float(i) / nb
		var ytop := 0.9 + float(sag.call(x)) + 0.06
		if not hv and (i % 9 == 4 or i % 13 == 7):
			continue   # missing
		if not hv and i % 7 == 2:
			# bent out toward the street between the rails
			k.tube(ir, [Vector3(x, 0.12, z), Vector3(x, 0.22, z), Vector3(x + 0.02, 0.55, z + 0.09), Vector3(x, ytop - 0.08, z), Vector3(x, ytop, z)], 0.008, _jit(bar, rng, 0.2), 6)
		else:
			k.bar(ir, Vector3(x, 0.12, z), Vector3(x, ytop, z), 0.008, _jit(bar, rng, 0.05 if hv else 0.25), 6)
		if hv or i % 3 != 0:
			var tc := GOLD if hv else _jit(RUST, rng, 0.2)
			k.lathe(g, [[0.0, 0.0, tc], [0.012, 0.0], [0.02, 0.025], [0.0, 0.08]], 6, Vector3(x, ytop, z))


static func _chain(k, pts: Array) -> void:
	var ir: SurfaceTool = k.st("iron")
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.FORWARD if i % 2 == 0 else Vector3.RIGHT).normalized()
		k.torus(ir, (a + b) * 0.5, side, 0.028, 0.006, RUST, 10, 4)


# ---------------------------------------------------------------- the roofline

static func _dove_vane(k) -> void:
	var g: SurfaceTool = k.st("gilt")
	var b := Vector3(0, RIDGE + 0.07, 0)
	k.lathe(g, [[0.0, 0.0, GOLD], [0.06, 0.0], [0.05, 0.03], [0.02, 0.06], [0.03, 0.09], [0.0, 0.11]], 14, b)
	k.bar(g, b, b + Vector3.UP * 0.72, 0.012, GOLD, 8)
	for a: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		k.bar(g, b + Vector3.UP * 0.42, b + Vector3.UP * 0.42 + a * 0.2, 0.007, GOLD, 6)
		k.blob(g, b + Vector3.UP * 0.42 + a * 0.215, Vector3.ONE * 0.018, GOLD, 5, 10)
	k.blob(g, b + Vector3.UP * 0.55, Vector3.ONE * 0.03, GOLD, 6, 12)
	# the dove, flying toward +x
	var d := b + Vector3.UP * 0.8
	k.blob(g, d, Vector3(0.1, 0.05, 0.045), GOLD, 7, 14)
	k.blob(g, d + Vector3(0.1, 0.04, 0), Vector3(0.036, 0.034, 0.03), GOLD, 6, 12)
	k.lathe(g, [[0.012, 0.0, GOLD], [0.0, 0.03]], 6, d + Vector3(0.13, 0.045, 0), Callable(), _yb(Vector3.RIGHT))
	k.cbox(g, d + Vector3(-0.15, 0.01, 0), Vector3(0.11, 0.008, 0.07), 0.003, GOLD, Basis(Vector3.BACK, 0.15))
	for s: float in [-1.0, 1.0]:
		k.cbox(g, d + Vector3(-0.01, 0.07, s * 0.09), Vector3(0.1, 0.006, 0.16), 0.003, GOLD, Basis(Vector3.RIGHT, -s * 0.75))


static func _broken_vane(k) -> void:
	var ir: SurfaceTool = k.st("iron")
	var b := Vector3(0, RIDGE + 0.07, 0)
	k.lathe(ir, [[0.0, 0.0, RUST], [0.06, 0.0], [0.05, 0.03], [0.02, 0.06], [0.0, 0.08]], 10, b)
	var top := b + Vector3(0.18, 0.5, 0.05)
	k.tube(ir, [b, b + Vector3.UP * 0.3, top], 0.012, RUST, 6)
	k.bar(ir, b + Vector3.UP * 0.22, b + Vector3(0.0, 0.22, 0.17), 0.007, RUST, 5)
	# the arrow hanging off the bent top by its point
	k.tube(ir, [top, top + Vector3(0.03, -0.12, 0.0), top + Vector3(0.05, -0.36, 0.02)], 0.007, RUST, 5)
	k.cbox(ir, top + Vector3(0.05, -0.4, 0.02), Vector3(0.006, 0.09, 0.07), 0.002, RUST, Basis(Vector3.FORWARD, 0.1))


# A point on the front (fz +1) or back (-1) roof slope at x, |z|, `off` above the slates, and its basis (x level,
# y the slope's normal, z down the slope).
static func _slope(x: float, az: float, fz: float, off: float) -> Array:
	var n := Vector3(0, 0.8, 0.6 * fz)
	var dn := Vector3(0, -0.6, 0.8 * fz)
	var bas := Basis(n.cross(dn).normalized(), n, dn)
	return [Vector3(x, RIDGE - az * PITCH, az * fz) + n * off, bas]


static func _roof_damage(k, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var slate := Color(0.16, 0.14, 0.14)
	# holes: the slates gone, the battens and the dark under them showing, broken slates round the edge
	for h: Array in [[-1.2, 1.7, 1.0], [1.3, 2.6, -1.0], [2.2, 1.4, 1.0]]:
		var s := _slope(h[0], h[1], h[2], 0.005)
		var bas: Basis = s[1]
		var c: Vector3 = s[0]
		k.cbox(p, c, Vector3(0.62, 0.006, 0.66), 0.002, Color(0.04, 0.03, 0.03), bas)
		for j in 3:
			k.cbox(p, c + bas.z * (-0.22 + j * 0.22) + bas.y * 0.01, Vector3(0.66, 0.014, 0.04), 0.003, Color(0.28, 0.2, 0.14), bas)
		for j in 3:
			var q := c + bas.x * rng.randf_range(-0.35, 0.35) + bas.z * rng.randf_range(-0.3, 0.3) + bas.y * (0.022 + j * 0.012)
			k.cbox(p, q, Vector3(0.24, 0.008, 0.3), 0.002, _jit(slate, rng, 0.2), bas * Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)))
	# slipped slates lying askew
	for s0: Array in [[1.5, 2.3, 1.0], [-2.6, 3.0, 1.0], [0.3, 3.5, 1.0], [-1.6, 2.9, -1.0], [2.8, 3.2, -1.0]]:
		var s := _slope(s0[0], s0[1], s0[2], 0.012)
		k.cbox(p, s[0], Vector3(0.24, 0.008, 0.42), 0.002, _jit(slate, rng, 0.2), (s[1] as Basis) * Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)))


# ---------------------------------------------------------------- the foot of the walls (hell)

static func _rubble(k, look: int, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var brick: Color = Color(0.32, 0.12, 0.09) if look == 0 else Color(0.24, 0.19, 0.17)
	var slate := Color(0.16, 0.14, 0.14)
	var spots := []
	for i in 26:   # front, left of the steps, between the plinth and the kerb
		spots.append(Vector3(rng.randf_range(-3.85, 0.5), 0, rng.randf_range(3.6, 3.84)))
	for i in 6:    # the step's ends
		spots.append(Vector3(rng.randf_range(3.35, 3.9), 0, rng.randf_range(3.6, 3.84)))
	for i in 16:   # the sides
		var sx := -1.0 if i % 2 == 0 else 1.0
		spots.append(Vector3(sx * rng.randf_range(4.1, 4.32), 0, rng.randf_range(-3.2, 3.2)))
	for i in 12:   # the back
		spots.append(Vector3(rng.randf_range(-3.8, 3.8), 0, -rng.randf_range(3.6, 3.85)))
	for i in spots.size():
		var at: Vector3 = spots[i]
		var yaw := Basis(Vector3.UP, rng.randf_range(0, TAU))
		var r := rng.randf()
		if r < 0.45:
			var half := rng.randf() < 0.4
			var sz := Vector3(0.11 if half else 0.215, 0.065, 0.102)
			var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.15, 0.15))
			k.cbox(p, at + Vector3.UP * 0.03, sz, 0.012, _jit(brick, rng, 0.25), yaw * tilt)
		elif r < 0.85:
			k.cbox(p, at + Vector3.UP * 0.006, Vector3(rng.randf_range(0.1, 0.24), 0.008, rng.randf_range(0.08, 0.18)), 0.002, _jit(slate, rng, 0.2), yaw * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)))
		else:
			k.blob(p, at + Vector3.UP * 0.02, Vector3(rng.randf_range(0.08, 0.16), 0.035, rng.randf_range(0.06, 0.12)), Color(0.18, 0.16, 0.15), 4, 10, 0.4)
	# bricks and a slate on the steps
	for at: Vector3 in [Vector3(1.0, 0.13, 3.72), Vector3(2.9, 0.183, 3.62), Vector3(1.6, 0.11, 4.15)]:
		k.cbox(p, at, Vector3(0.215, 0.065, 0.102), 0.012, _jit(brick, rng, 0.2), Basis(Vector3.UP, rng.randf_range(0, TAU)))
	# a chimney pot fallen off the right stack, broken, by the right wall
	var pot := Color(0.38, 0.27, 0.22)
	k.lathe(p, [[0.0, 0.0, Color(0.06, 0.05, 0.05)], [0.13, 0.0, pot.darkened(0.12)], [0.12, 0.05, pot], [0.1, 0.3], [0.12, 0.34], [0.12, 0.36, pot.darkened(0.3)], [0.08, 0.36, Color(0.06, 0.05, 0.05)], [0.07, 0.2], [0.0, 0.2]], 12, Vector3(4.28, 0.13, 2.6), Callable(), _yb(Vector3(0.1, 0.02, -1.0)))
	for i in 3:
		k.cbox(p, Vector3(4.22 + i * 0.05, 0.01, 2.15 - i * 0.12), Vector3(0.09, 0.012, 0.06), 0.003, pot, Basis(Vector3.UP, i * 1.1))


# ---------------------------------------------------------------- materials

static var _own := {}
static func material(bucket: String) -> Material:
	if _own.has(bucket):
		return _own[bucket]
	var m: Material
	match bucket:
		"own_wood":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(_code(WOOD_SHADER))
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"own_gloss":
			m = RM._paint(Color.WHITE, 0.22, 0.0)
		"own_lamp":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(1.0, 0.95, 0.84)
			l.roughness = 0.2
			l.emission_enabled = true
			l.emission = Color(1.0, 0.8, 0.52)
			l.emission_energy_multiplier = 1.5
			m = l
		"own_sick":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(0.2, 0.2, 0.1)
			l.roughness = 0.5
			l.emission_enabled = true
			l.emission = Color(0.62, 0.66, 0.2)
			l.emission_energy_multiplier = 0.32
			m = l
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

# Soot over the openings (heaviest over the door), streaks from the eaves, the stacks' tops, a grimy foot; lime runs
# under the sills. Object space (the walk-in's own: front +z), side from the normal.
const SOOT_LIB := """
int side_of(vec3 n) {
	if (n.z > 0.7) return 0;
	if (n.z < -0.7) return 1;
	if (n.x > 0.7) return 2;
	if (n.x < -0.7) return 3;
	return -1;
}
float face_u(vec3 p, int sd) { return sd < 2 ? p.x : p.z; }
// one opening's plume (a: side, u, half width, head; b: sill, weight)
float plume(int sd, float u, float y, float nz, vec4 a, vec2 b) {
	if (int(a.x + 0.5) != sd) return 0.0;
	float dx = abs(u - a.y);
	float dy = y - a.w;
	float spread = a.z * 0.95 + max(dy, 0.0) * 0.5 + (nz - 0.5) * 0.45;
	float pl = (1.0 - smoothstep(spread * 0.45, spread, dx)) * smoothstep(-0.3, 0.02, dy) * exp(-max(dy, 0.0) / (0.9 * b.y + 0.35));
	float jb = (1.0 - smoothstep(a.z, a.z + 0.18 + 0.14 * nz, dx)) * step(b.x - 0.05, y) * step(y, a.w + 0.05) * 0.5;
	return (pl + jb) * min(b.y, 1.0) * (0.75 + 0.45 * nz);
}
float run1(int sd, float u, float y, vec4 a, vec2 b, float k) {
	if (int(a.x + 0.5) != sd || b.x < 0.5) return 0.0;
	float dy = b.x - 0.13 - y;
	if (dy < 0.0 || dy > 1.3) return 0.0;
	float st = smoothstep(0.5, 0.8, vn(vec2(u * 11.0, y * 0.8 + k * 3.0)));
	return st * (1.0 - smoothstep(a.z * 0.7, a.z + 0.05, abs(u - a.y))) * (1.0 - dy / 1.3);
}
%GENS%
float soot(vec3 p, vec3 n) {
	int sd = side_of(n);
	float y = p.y;
	float u = face_u(p, sd);
	float nz = vn(vec2(u + p.z * 0.37, y) * 2.3) * 0.6 + vn(vec2(u, y) * 7.0) * 0.4;
	float s = sd >= 0 ? soot_ops(sd, u, y, nz) : 0.0;
	s = max(s, smoothstep(5.5, 6.4, y) * step(y, 6.9) * (0.35 + 0.5 * smoothstep(0.3, 0.7, vn(vec2(u * 3.0, y * 0.25)))));
	s = max(s, smoothstep(7.4, 8.7, y) * (0.6 + 0.4 * nz));
	s = max(s, (1.0 - smoothstep(0.0, 0.8, y + (nz - 0.5) * 0.4)) * 0.65);
	return clamp(s, 0.0, 1.0);
}
float runs(vec3 p, vec3 n) {
	int sd = side_of(n);
	if (sd < 0) return 0.0;
	return runs_ops(sd, face_u(p, sd), p.y);
}
"""

const WALL_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool hell = false;
uniform vec3 tint = vec3(0.94, 0.89, 0.83);
varying vec3 lp;
varying vec3 ln;
%LIB%
%SOOT%
vec2 cj(vec4 c, float row, float oy, float ou, float sg) {
	float ly = (row + 0.5) * 0.1 - oy;
	float t = (ly - c.y) / (c.w - c.y);
	float ok = step(0.0, t) * step(t, 1.0);
	float X = (sg * mix(c.x, c.z, t) + ou) / 0.3;
	float m = 0.5 * mod(row, 2.0);
	return vec2(round(X + m) - m, ok * (0.3 + 0.7 * sqrt(sin(3.14159 * clamp(t, 0.0, 1.0)))));
}
// one crack stepped along the joints (c: u0, y0, u1, y1 on its face)
float crk1(vec4 c, float X, float Y, float oy, float ou, float sg, float px) {
	vec2 j = cj(c, floor(Y), oy, ou, sg);
	float w = 0.002 + 0.005 * j.y;
	float v = j.y > 0.0 ? 1.0 - smoothstep(w - px * 0.5, w + px * 0.5, abs(X - j.x) * 0.3) : 0.0;
	float rb = floor(Y + 0.5);
	vec2 j0 = cj(c, rb - 1.0, oy, ou, sg);
	vec2 j1 = cj(c, rb, oy, ou, sg);
	float wh = 0.002 + 0.005 * min(j0.y, j1.y);
	float inx = step(min(j0.x, j1.x) - 0.02, X) * step(X, max(j0.x, j1.x) + 0.02);
	float hz = (j0.y > 0.0 && j1.y > 0.0) ? inx * (1.0 - smoothstep(wh - px * 0.5, wh + px * 0.5, abs(Y - rb) * 0.1)) : 0.0;
	return max(v, hz);
}
%GENC%
float crack(vec2 q, vec3 p, int sd, float px) {
	if (sd < 0) return 0.0;
	float sg = (sd == 1 || sd == 2) ? -1.0 : 1.0;
	return crack_ops(sd, q.x / 0.3, q.y / 0.1, q.y - p.y, q.x - sg * face_u(p, sd), sg, px);
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 q = UV;
	float px = max(fwidth(q.x), fwidth(q.y));
	vec3 base = hell ? pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2)) : tint;
	vec2 b = q / vec2(0.3, 0.1);
	float row = floor(b.y);
	b.x += 0.5 * mod(row, 2.0);
	vec2 id = vec2(floor(b.x), row);
	vec2 fr = fract(b);
	float fine = vn(q * 60.0) * 0.6 + vn(q * 140.0) * 0.4;
	float d = min(min(fr.x, 1.0 - fr.x) * 0.3, min(fr.y, 1.0 - fr.y) * 0.1);
	float jt = hell ? 0.008 + (fine - 0.5) * 0.004 : 0.005;
	float jw = max(px, 0.003);
	float face = smoothstep(jt - jw * 0.5, jt + jw * 0.5, d);
	face = mix(face, hell ? 0.78 : 0.86, smoothstep(0.03, 0.08, px));
	float h = h21(id);
	float g = h21(id + 41.0);
	float kk = h21(id + 87.0);
	vec3 col;
	float height;
	float rough;
	if (!hell) {
		// limewashed brick, kept: an even coat, each brick a breath off its neighbours, crisp joints
		vec3 br = base * (0.975 + 0.04 * h) * (0.985 + 0.03 * fine);
		vec3 mortar = base * vec3(0.84, 0.83, 0.82);
		col = mix(mortar, br, face);
		height = face * 0.003 + fine * 0.0004;
		rough = 0.62;
	} else {
		// fire-dulled: darker, greyer than the fresh brick, some burnt near black
		vec3 dull = mix(base, vec3(dot(base, vec3(0.3, 0.55, 0.15))), 0.4) * 0.9;
		vec3 br = dull * (0.55 + 0.5 * h);
		br = mix(br, br * 0.4, step(0.74, g));
		br *= 0.85 + 0.2 * vn(q * vec2(26.0, 40.0)) + 0.12 * fine;
		// spalled: the fired skin blown off, the soft core showing (lighter, crumbly, sunk)
		float sp = step(0.94, kk) * smoothstep(0.3, 0.55, vn(q * 18.0 + id * 1.7));
		sp = max(sp, step(0.985, h));
		sp *= face;
		vec3 core = mix(dull, vec3(0.42, 0.36, 0.32), 0.55);
		br = mix(br, core * (0.7 + 0.45 * fine), sp);
		vec3 mortar = vec3(0.17, 0.16, 0.15) * (0.7 + 0.5 * fine);
		col = mix(mortar, br, face);
		height = face * 0.006 - sp * 0.008 + fine * 0.0015;
		rough = 0.95;
		col = mix(col, vec3(0.58, 0.56, 0.51) * (0.8 + 0.3 * fine), runs(lp, ln) * 0.5);
		float s = soot(lp, ln) * (1.0 - 0.45 * sp);
		col = mix(col, vec3(0.022, 0.02, 0.018), s * 0.9);
		float c = crack(q, lp, side_of(ln), px);
		col = mix(col, vec3(0.008), c);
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

# Hell's overlay (next_pass) on stone (mode 0), paint and trim (1: peeling too) and the roof (2: blotched).
const OVERLAY_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, cull_back;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;
%LIB%
%OPS%
%SOOT%
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 pq = vec2(lp.x + lp.z * 0.7, lp.y + lp.z * 0.3);
	float s;
	vec3 c = vec3(0.005, 0.0045, 0.004);   // (linear)
	float a;
	if (mode == 2) {
		float b = smoothstep(0.5, 0.8, vn(lp.xz * 1.3) * 0.7 + vn(lp.xz * 5.0) * 0.3);
		float streak = smoothstep(0.6, 0.85, vn(vec2(lp.x * 6.0, lp.y * 0.6)));
		s = max(b * 0.75, streak * 0.4);
		s = max(s, smoothstep(7.4, 8.7, lp.y) * 0.5);
		a = s;
	} else {
		s = soot(lp, ln);
		a = s * 0.9;
		if (mode == 1) {
			float pe = smoothstep(0.7, 0.74, vn(pq * 6.0) * 0.7 + vn(pq * 25.0) * 0.3);
			c = mix(c, vec3(0.022, 0.017, 0.013) * (0.8 + 0.4 * vn(pq * 60.0)), pe);
			a = max(max(a, pe * 0.85), 0.3 + 0.2 * vn(pq * 3.0));
		} else {
			float gr = smoothstep(0.55, 0.8, vn(pq * 4.0)) * 0.35;
			a = max(a, gr);
		}
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 0.95);
	ROUGHNESS = 1.0;
}
"""

# The windows' glass, transparent over the lit liner. Heaven: clean and polished; the door's fanlight a stained
# sunburst; Gilded: the top lights' margins leaded in amber. Hell: smoked and grimy, quarries cracked (pale lines)
# or broken out (jagged shards left in the beads), the fanlight smashed.
const GLASS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform bool hell = false;
uniform bool gilded = false;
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
	bool fan = sz.x > 1.0;
	vec2 cg = fan ? vec2(1.0) : vec2(2.0, 3.0);
	vec2 cuv = UV * cg;
	vec2 cell = floor(cuv);
	vec2 loc = fract(cuv);
	vec2 csz = sz / cg;
	float cid = h21(vec2(id * 97.0 + cell.x * 7.0, cell.y * 13.0 + id * 31.0));
	vec2 e2 = min(loc, 1.0 - loc) * csz;
	float edge = min(e2.x, e2.y);
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	if (!hell) {
		vec3 c = vec3(0.86, 0.94, 1.0);
		float a = 0.07 + 0.4 * fres;
		vec3 em = vec3(0.0);
		if (fan) {
			vec2 pm = vec2((UV.x - 0.5) * sz.x, lp.y - 2.37);
			float ang = atan(max(pm.y, 0.0), pm.x);
			float sec = floor(ang / (3.14159 / 8.0));
			float m = mod(sec, 3.0);
			vec3 sc = m < 0.5 ? vec3(1.0, 0.84, 0.45) : (m < 1.5 ? vec3(0.98, 0.74, 0.76) : vec3(0.64, 0.8, 0.98));
			if (length(pm / vec2(0.13, 0.1)) < 1.0) sc = vec3(1.0, 0.8, 0.36);
			c = sc;
			a = 0.72;
			em = sc * 0.3;
		} else if (gilded && cell.y > 1.5) {
			float band = 1.0 - smoothstep(0.034, 0.04, edge);
			float corner = (1.0 - step(0.04, e2.x)) * (1.0 - step(0.04, e2.y));
			float lead = 1.0 - smoothstep(0.003, 0.006, abs(edge - 0.04));
			vec3 sc = mix(vec3(1.0, 0.8, 0.42), vec3(0.95, 0.66, 0.7), corner);
			c = mix(c, sc, band);
			a = mix(a, 0.68, band);
			em = sc * band * 0.18;
			c = mix(c, vec3(0.3, 0.3, 0.32), lead);
			a = max(a, lead * 0.95);
		}
		ALBEDO = c;
		ALPHA = a;
		EMISSION = em;
		ROUGHNESS = 0.03;
		SPECULAR = 0.9;
	} else {
		float gr = vn(lp.xy * 9.0 + lp.zy * 7.0) * 0.6 + vn(lp.xy * 31.0 + lp.zy * 23.0) * 0.4;
		vec3 c = mix(vec3(0.045, 0.032, 0.022), vec3(0.01, 0.008, 0.007), gr);
		float a = 0.45 + 0.3 * gr + 0.3 * (1.0 - smoothstep(0.0, 0.05, edge)) + 0.2 * loc.y;
		float brk = fan ? 0.85 : 0.22;
		if (cid < brk) {
			float an = atan(loc.y - 0.5, loc.x - 0.5);
			float sh = 0.01 + 0.09 * pow(vn(vec2(an * 2.2 + cid * 40.0, cid * 9.0)), 2.0) + 0.04 * step(0.8, h21(vec2(floor(an * 3.0), cid * 3.0)));
			if (edge > sh) discard;
			a = 0.85;
		} else if (cid < 0.55) {
			vec2 cp = vec2(0.25 + 0.5 * h21(vec2(cid, 3.1)), 0.25 + 0.5 * h21(vec2(cid, 7.7))) * csz;
			vec2 dv = loc * csz - cp;
			float rr = length(dv);
			float an = atan(dv.y, dv.x);
			float seg = (an + 3.14159) / 6.28318 * 7.0;
			float jit = (h21(vec2(floor(seg), cid * 5.0)) - 0.5) * 0.7;
			float ak = (floor(seg) + 0.5 + jit) / 7.0 * 6.28318 - 3.14159;
			float wl = max(0.0015, fwidth(rr) * 0.8);
			float line = 1.0 - smoothstep(wl, wl * 2.0, rr * abs(sin(an - ak)));
			float ring = 1.0 - smoothstep(wl, wl * 2.0, abs(rr - 0.05 - 0.02 * vn(vec2(an * 3.0, cid))));
			line = max(line, ring * step(0.5, vn(vec2(an * 5.0, cid * 2.0))));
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
	c *= 0.75 + 0.25 * grain * (0.7 + 0.6 * fib);
	float cell = vn(q * vec2(28.0, 55.0));
	vec3 burnt = vec3(0.018, 0.016, 0.014) * (0.6 + 1.0 * smoothstep(0.35, 0.75, cell));
	c = mix(c, burnt, smoothstep(0.0, 1.0, ch + (vn(q * 3.0) - 0.5) * 0.5 * ch));
	ALBEDO = c;
	ROUGHNESS = mix(0.8, 0.95, ch);
}
"""


# The openings and cracks written out as one call each (unrolled: no constant arrays in the shader).
static func _gen_soot() -> String:
	var s := "float soot_ops(int sd, float u, float y, float nz) {\n\tfloat s = 0.0;\n"
	var r := "float runs_ops(int sd, float u, float y) {\n\tfloat r = 0.0;\n"
	for i in OPS.size():
		var o: Array = OPS[i]
		var a := "vec4(%.1f, %.3f, %.3f, %.3f), vec2(%.3f, %.3f)" % [o[0], o[1], o[2], o[3], o[4], o[5]]
		s += "\ts = max(s, plume(sd, u, y, nz, %s));\n" % a
		r += "\tr = max(r, run1(sd, u, y, %s, %.1f));\n" % [a, float(i)]
	return s + "\treturn s;\n}\n" + r + "\treturn r;\n}\n"


static func _gen_crack() -> String:
	var c := "float crack_ops(int sd, float X, float Y, float oy, float ou, float sg, float px) {\n\tfloat r = 0.0;\n"
	for k in CRACKS.size():
		var q: Array = CRACKS[k]
		c += "\tif (sd == %d) r = max(r, crk1(vec4(%.3f, %.3f, %.3f, %.3f), X, Y, oy, ou, sg, px));\n" % [q[0], q[1], q[2], q[3], q[4]]
	return c + "\treturn r;\n}\n"


static func _code(src: String) -> String:
	return src.replace("%LIB%", LIB).replace("%SOOT%", SOOT_LIB).replace("%GENS%", _gen_soot()).replace("%GENC%", _gen_crack()).replace("%OPS%", "")


static var _shaders := {}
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
	return m


# ---------------------------------------------------------------- adjust: the built house

const GOLD_ROOF := Color(0.97, 0.74, 0.3)
const HEAVEN_BRICK := [Vector3(0.94, 0.88, 0.82), Vector3(0.91, 0.78, 0.57)]   # limewash: Morning blush cream, Gilded honey
# the walk-in's surfaces (material ids): brick 300, dressed stone 15, trim 5, window boxes 7, steps 23, slate 403
const OVERLAID := {"m15": 0, "m23": 0, "m5": 1, "m7": 1, "m403": 2}
static var _meshes := {}


static func adjust(root: Node3D, hv: bool, look: int) -> void:
	var K: GDScript = load("res://scripts/house_kit.gd")
	var glass: Material = K.dmat("glass")
	var paint: Material = K.dmat("paint")
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var nm := String(mi.name)
		if not (mi.mesh is ArrayMesh) or nm.begins_with("Ornament"):
			continue
		if nm == "Mesh" or nm == "Dressing":
			mi.mesh = _remat(mi.mesh, nm, hv, look, glass, paint)


# The material a surface gets: the brick the own wall shader, hell's stone / trim / roof / painted frames an overlay,
# the glass the own glass shader.
static func _pick(tag: String, sn: String, m: Material, hv: bool, look: int, glass: Material, paint: Material) -> Material:
	if tag == "Mesh":
		if sn == "m300":
			return _sm("wall", WALL_SHADER, {"hell": not hv, "tint": HEAVEN_BRICK[look]})
		if not hv and OVERLAID.has(sn):
			return _over(m, OVERLAID[sn])
		return m
	if m == glass:
		return _sm("glass", GLASS_SHADER, {"hell": not hv, "gilded": hv and look == 1})
	if not hv and m == paint:
		return _over(m, 1)
	return m


static func _over(m: Material, mode: int) -> Material:
	var key := "over:%d:%d" % [m.get_instance_id(), mode]
	if not _shaders.has(key):
		var c := m.duplicate() as Material
		c.next_pass = _sm("over", OVERLAY_SHADER, {"mode": mode})
		_shaders[key] = c
	return _shaders[key]


# A cached copy of a themed mesh with its surfaces' materials swapped (_pick); the Dressing's glass gets the core's
# pane UVs.
static func _remat(src: ArrayMesh, tag: String, hv: bool, look: int, glass: Material, paint: Material) -> ArrayMesh:
	var key := "%s:%d:%s:%d" % [tag, src.get_instance_id(), hv, look]
	if _meshes.has(key):
		return _meshes[key]
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var mat := src.surface_get_material(si)
		var fmt := src.surface_get_format(si)
		var flags := 0
		for ch in 4:
			var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
		if tag == "Dressing" and mat == glass:
			var tmp := ArrayMesh.new()
			tmp.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays)
			arrays = HH._with_panes(tmp).surface_get_arrays(0)
			flags = 0
		if tag == "Mesh" and hv and look == 1 and src.surface_get_name(si) == "m403" and arrays[Mesh.ARRAY_COLOR] != null:
			# Gilded's slates: the core's gold reads olive on them; a warm gold, each slate keeping its own lightness
			var was: Color = (HH.HOLY["roof"][1] as Color).srgb_to_linear()
			var gold := GOLD_ROOF.srgb_to_linear()
			var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in cols.size():
				var f := clampf((cols[i].r + cols[i].g + cols[i].b) / maxf(was.r + was.g + was.b, 0.001), 0.6, 1.4)
				cols[i] = Color(gold.r * f, gold.g * f, gold.b * f, cols[i].a)
			arrays[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays, [], {}, flags)
		out.surface_set_material(si, _pick(tag, src.surface_get_name(si), mat, hv, look, glass, paint))
		out.surface_set_name(si, src.surface_get_name(si))
	_meshes[key] = out
	return out
