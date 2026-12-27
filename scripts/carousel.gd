# The fairground carousel (the map builder's note S12, Dec 10: "Make it animated, if possible (have it slowly
# rotating and the horses and other figures on it go up and down)"). All original.
# Rebuilt Dec 14 (her third note: "the same level of detail as the existing structures... a shiny look") and again
# Dec 15 (her fourth, with photos of real carousels as reference only: the figures "look more like cheap pool
# inflatables than carousel animals... a little more substantial/beefy/muscular", glossier, glazed; an elephant like
# her photo's, a zebra, a sea horse; the sleighs more ornate; "the center pillar a lot larger"):
#   a stone plinth (still); a turning platform with a carved, gilt-lined skirt; a big twelve-sided centre drum (it
#   takes up the middle of the deck, as on the real ones): every face an arched mirror in a beaded gilt frame ringed
#   with bulbs, a shell crest over it, a painted panel under it, carved dado and rails, gilt barley-twist pilasters at
#   the corners; a coffered ceiling; the rounding board: sixteen facets, each a cream cartouche, a bevelled mirror
#   shield on every corner, four carved crests, a bulb band; a striped tent roof with gilt ribs; a cupola and orb.
#   The carving and gilding on the flat panels is drawn by ride_geo.gd's shader (ORNATE), the rest is geometry.
#   Twelve places: five horses (a winged white one, chestnut, palomino, a black one with gilt horns and a flame-red
#   mane, a dapple grey), two zebras, two sea horses (a fish's tail coiled under them, fins), an elephant (trunk
#   raised high and curled back, mouth open, a quilted blanket hung with tassels, a jewelled strap and neck band)
#   and two sleighs (scrolled sides carved and gilded, a painted medallion, quilted seats, curling gilt runners).
#   The animals are SCULPTED (`_sculpt`): each body, neck, head and leg is one loft pushed out by muscles (haunch,
#   shoulder, forearm, gaskin, jowl...), the glaze pooling darker in the hollows between them and under the belly
#   (a shade per vertex), under ride_geo's lacquer (ENAMEL: a thick clear coat mirroring a crisp window of sky).
#   Each form gets as many sides as keep it round (SIDE_TOL) and its shading eases into what it grows out of
#   (`_blend_into`: leg into body, neck into body, head into neck), so the glaze reads as one wet carved surface;
#   hard edges only where carving has them (hooves, saddle, blanket hems, fins, tusks, the sleighs' boards).
#   Ted, Dec 15: "60k for the carousel" (a SHOWPIECE in test_models).
# rides.gd turns it (one turn in PERIOD s) and lifts each animal on its pole (BOB m either way, one rise and fall
# in BOB_PERIOD s, neighbours out of step) from the wall clock; the sleighs stay put, as real ones do. Figures are
# built once per kind, colour and look and shared by every carousel. Collision (Dec 15, over `_shapes` below): you step
# up onto the deck and walk round it, between the figures and the drum; every figure is solid on its own and moves
# with its place and its rise and fall; stand on a horse's back, sit in a sleigh, stand on the roof. rides.gd carries
# whoever stands on any of it round with it.
# Looks: Heaven & Hell, Heavenly, Hellfire, Candy. "color" repaints the roof's coloured stripes and the board.
extends RefCounted

const G = preload("res://scripts/ride_geo.gd")

const LOOKS := ["Heaven & Hell", "Heavenly", "Hellfire", "Candy"]
const PERIOD := 24.0       # s a turn (first guess: 20-25 asked for)
const BOB_PERIOD := 3.0    # s a rise and fall (8 to a turn)
const BOB := 0.2           # m either way
const BASE_R := 4.75
const BASE_TOP := 0.3
const DECK_R := 4.5
const DECK_TOP := 0.5
const COL_R := 2.0         # the centre drum: twelve faces, 2 m out to the middle of each (a 4.1 m drum)
const COL_N := 12
const CEIL_Y := 4.0
const ROOF_Y := 4.38
const ROOF_R := 4.78
const PEAK_Y := 5.95
const SLOT_R := 3.45
const RIDE_Y := 1.85       # an animal's middle, at rest
const DRUM_R := 4.62
const RB := 4.72           # the rounding board's corners (16 flat facets, corners on the roof's ribs)
const BOARD_TOP := ROOF_Y - 0.01
const BOARD_LOW := 3.62
const BAND := 0.115        # the bulb band under the top moulding
const CEIL_IN := 0.7       # the ceiling's inner edge (inside the drum, which stands up into it)
# a drum face (from the deck): the painted panel's middle and half size, the mirror's foot and height (ride_geo's
# ORN_COLUMN draws round these: keep them in step)
const MIRROR_Y0 := 1.25
const MIRROR_H := 1.6
const COFFER_IN := 2.3
# the sculpted figures' detail (first guesses, set to land under the budget): a facet stands at most SIDE_TOL off
# the true round, a sample along a part is at most ALONG long; JOIN_SOFT how far out a part's shading eases into
# the part it grows from
const SIDE_TOL := 0.007
const ALONG := 0.08
const MAX_SIDES := 16
const MAX_PER := 5
const JOIN_SOFT := 0.07     # the ceiling coffers run from here out 1.75 m (ride_geo's ORN_COFFER)

# per look: [stripe (takes the colour), stripe 2, skirt and bands, ceiling, coffers, column paint, bulbs, cartouches,
# ceiling lamps]
const PALETTE := [
	[Color(0.74, 0.1, 0.13), Color(0.97, 0.93, 0.84), Color(0.13, 0.2, 0.45), Color(0.98, 0.94, 0.84), Color(0.45, 0.64, 0.9), Color(0.96, 0.92, 0.84), Color(1.0, 0.86, 0.55), Color(0.97, 0.93, 0.82), Color(0.92, 0.2, 0.14)],
	[Color(0.45, 0.66, 0.93), Color(0.99, 0.98, 0.95), Color(0.95, 0.91, 0.82), Color(0.99, 0.97, 0.9), Color(0.94, 0.83, 0.52), Color(0.99, 0.98, 0.96), Color(1.0, 0.95, 0.8), Color(0.99, 0.97, 0.92), Color(1.0, 0.78, 0.4)],
	[Color(0.85, 0.2, 0.04), Color(0.11, 0.07, 0.08), Color(0.32, 0.04, 0.04), Color(0.2, 0.06, 0.06), Color(0.55, 0.12, 0.05), Color(0.16, 0.1, 0.1), Color(1.0, 0.5, 0.16), Color(0.22, 0.08, 0.07), Color(1.0, 0.36, 0.08)],
	[Color(0.95, 0.5, 0.7), Color(0.66, 0.91, 0.8), Color(0.62, 0.48, 0.82), Color(0.99, 0.94, 0.96), Color(0.66, 0.91, 0.8), Color(0.99, 0.96, 0.97), Color(1.0, 0.84, 0.92), Color(0.99, 0.95, 0.97), Color(0.96, 0.42, 0.72)],
]
const GOLD := Color(0.93, 0.74, 0.34)
const IVORY := Color(0.96, 0.93, 0.84)
const EYE := Color(0.1, 0.06, 0.05)

# the twelve places, round the way it turns: [figure kind, colours]
const SLOTS := [["horse", "pegasus"], ["zebra", "zebra"], ["seahorse", "sea_blue"], ["sleigh", "sleigh_cream"],
		["horse", "chestnut"], ["elephant", "jumbo"], ["horse", "palomino"], ["zebra", "zebra_b"],
		["horse", "nightmare"], ["sleigh", "sleigh_red"], ["seahorse", "sea_coral"], ["horse", "dapple"]]

# coat, mane (fins), saddle, hooves, accent (wings, the elephant's saddle cloth, a sleigh's trim), blanket, stones
const FIGS := {
	"pegasus": [Color(0.97, 0.95, 0.91), Color(0.93, 0.76, 0.36), Color(0.2, 0.4, 0.84), GOLD, Color(0.99, 0.98, 0.95), Color(0.56, 0.75, 0.97), Color(0.85, 0.1, 0.2)],
	"chestnut": [Color(0.46, 0.19, 0.08), Color(0.2, 0.11, 0.06), Color(0.12, 0.45, 0.28), Color(0.14, 0.11, 0.1), Color.WHITE, Color(0.96, 0.8, 0.3), Color(0.9, 0.12, 0.2)],
	"palomino": [Color(0.92, 0.74, 0.43), Color(0.99, 0.96, 0.88), Color(0.84, 0.25, 0.4), GOLD, Color.WHITE, Color(0.97, 0.56, 0.72), Color(0.2, 0.45, 0.95)],
	"nightmare": [Color(0.1, 0.085, 0.1), Color(0.92, 0.26, 0.06), Color(0.72, 0.08, 0.08), GOLD, Color.WHITE, Color(0.36, 0.05, 0.07), Color(1.0, 0.5, 0.1)],
	"dapple": [Color(0.88, 0.89, 0.92), Color(0.34, 0.34, 0.38), Color(0.45, 0.22, 0.6), Color(0.16, 0.14, 0.14), Color.WHITE, Color(0.25, 0.6, 0.75), Color(0.96, 0.72, 0.15)],
	"zebra": [Color(0.97, 0.96, 0.93), Color(0.08, 0.07, 0.08), Color(0.8, 0.12, 0.14), Color(0.1, 0.09, 0.09), Color.WHITE, Color(0.2, 0.42, 0.9), Color(0.98, 0.78, 0.2)],
	"zebra_b": [Color(0.97, 0.96, 0.93), Color(0.08, 0.07, 0.08), Color(0.1, 0.55, 0.5), Color(0.1, 0.09, 0.09), Color.WHITE, Color(0.96, 0.5, 0.2), Color(0.6, 0.2, 0.8)],
	"sea_blue": [Color(0.13, 0.52, 0.8), Color(0.9, 0.45, 0.7), Color(0.62, 0.36, 0.2), Color(0.13, 0.52, 0.8), Color(0.82, 0.5, 0.86), Color(0.15, 0.6, 0.35), Color(0.2, 0.75, 0.8)],
	"sea_coral": [Color(0.95, 0.47, 0.38), Color(0.98, 0.8, 0.35), Color(0.2, 0.35, 0.7), Color(0.95, 0.47, 0.38), Color(0.4, 0.85, 0.8), Color(0.3, 0.3, 0.75), Color(0.95, 0.2, 0.3)],
	"jumbo": [Color(0.5, 0.5, 0.53), Color(0.36, 0.36, 0.38), Color(0.5, 0.2, 0.12), IVORY, Color(0.6, 0.9, 0.8), Color(0.96, 0.52, 0.76), Color(0.62, 0.35, 0.85)],
	"sleigh_cream": [Color(0.97, 0.95, 0.9), Color(0.25, 0.45, 0.9), Color(0.56, 0.74, 0.97), GOLD, GOLD, Color(0.25, 0.45, 0.9), Color(0.85, 0.1, 0.2)],
	"sleigh_red": [Color(0.55, 0.06, 0.08), Color(0.1, 0.06, 0.07), Color(0.1, 0.42, 0.36), GOLD, GOLD, Color(0.36, 0.05, 0.07), Color(0.2, 0.75, 0.45)],
}
const FIG_ORDER := ["pegasus", "chestnut", "palomino", "nightmare", "dapple", "zebra", "zebra_b", "sea_blue", "sea_coral", "jumbo", "sleigh_cream", "sleigh_red"]
# the other looks' saddles, blankets and stones (dealt round the figures in turn): [saddle, blanket, stones]
const LOOK_TACK := [
	[],
	[[Color(0.97, 0.92, 0.76), Color(0.6, 0.78, 0.98), Color(0.2, 0.42, 0.95)], [Color(0.58, 0.74, 0.96), Color(0.99, 0.95, 0.86), Color(0.96, 0.72, 0.15)],
		[Color(0.76, 0.66, 0.92), Color(0.99, 0.95, 0.86), Color(0.2, 0.42, 0.95)]],
	[[Color(0.12, 0.08, 0.09), Color(0.6, 0.06, 0.05), Color(1.0, 0.45, 0.08)], [Color(0.6, 0.06, 0.05), Color(0.14, 0.08, 0.09), Color(1.0, 0.75, 0.15)],
		[Color(0.3, 0.05, 0.06), Color(0.42, 0.05, 0.05), Color(1.0, 0.45, 0.08)]],
	[[Color(0.97, 0.56, 0.76), Color(0.64, 0.92, 0.8), Color(0.74, 0.5, 0.95)], [Color(0.64, 0.92, 0.8), Color(0.97, 0.62, 0.8), Color(0.3, 0.75, 0.95)],
		[Color(0.74, 0.6, 0.94), Color(0.99, 0.88, 0.5), Color(0.97, 0.4, 0.7)]],
]
# the sleighs' own colours in the other looks: [body, cushions]
const SLEIGH_LOOK := [[], [[Color(0.97, 0.95, 0.9), Color(0.56, 0.74, 0.97)], [Color(0.97, 0.95, 0.9), Color(0.96, 0.8, 0.55)]],
		[[Color(0.12, 0.07, 0.08), Color(0.6, 0.06, 0.05)], [Color(0.45, 0.04, 0.05), Color(0.12, 0.08, 0.09)]],
		[[Color(0.97, 0.7, 0.84), Color(0.64, 0.92, 0.8)], [Color(0.64, 0.9, 0.8), Color(0.97, 0.62, 0.8)]]]
const TASSELS := [Color(0.2, 0.42, 0.9), Color(0.25, 0.7, 0.3), Color(0.98, 0.78, 0.2), Color(0.85, 0.12, 0.15)]

static var _figures := {}


static func size() -> Vector3:
	return Vector3(ROOF_R * 2.0, 7.35, ROOF_R * 2.0)


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, -sin(a))


static func build(look: int) -> Dictionary:
	look = clampi(look, 0, 3)
	var pal: Array = PALETTE[look]
	# ---- the plinth (still)
	var b := G.new()
	b.paint(Color(0.7, 0.67, 0.62), G.STONE)
	b.lathe([Vector2(0.0, BASE_TOP), Vector2(BASE_R - 0.06, BASE_TOP), Vector2(BASE_R, BASE_TOP - 0.06), Vector2(BASE_R, 0.0)], 64, Vector3.ZERO, 0.0, TAU, Vector3.UP)
	var s := G.new()
	_platform(s, pal)
	_column(s, pal)
	_canopy(s, pal)
	_poles(s, pal)
	var figs := []
	for i in SLOTS.size():
		var a := TAU * float(i) / SLOTS.size()
		var d := _dir(a)
		var fwd := Vector3(-sin(a), 0.0, -cos(a))   # (the way this place travels as rides.gd turns it)
		var bas := Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP))
		var kind: String = SLOTS[i][0]
		var mesh := _figure(kind, SLOTS[i][1], look)
		var y := DECK_TOP if kind == "sleigh" else RIDE_Y
		figs.append([mesh, Transform3D(bas, d * SLOT_R + Vector3(0, y, 0)), PI * 0.5 * float(i), kind != "sleigh", fig_shapes(kind)])
	var bulbs := _bulbs(pal[6])
	var tris := b.triangles() + s.triangles() + int(bulbs[3]) * (bulbs[1] as Array).size()
	for f in figs:
		tris += int((f[0] as Mesh).get_meta("tris", 0))
	return {"base": b.commit(), "spin": s.commit(), "figs": figs, "bulbs": bulbs.slice(0, 3), "tris": tris,
			"period": PERIOD, "bob_period": BOB_PERIOD, "bob": BOB, "wear": 0.0, "shapes": _shapes(),
			"spin_shapes": _spin_shapes(), "deck": [DRUM_HIT, DECK_R, DECK_TOP]}


# ---------------------------------------------------------------- collision (Dec 15, the map builder's note: "Is it
# possible to make it so players can get on the carousel? Right now the game treats it like it is a big solid cylinder")
# Still (`shapes`): the stone plinth (a 0.3 m step). Turning (`spin_shapes`, on a body that turns with the deck): the deck
# (0.2 m more: both under player.gd's STEP_HEIGHT, so you walk straight on), the centre drum, the poles from the deck up
# to under their figures, the ceiling (CEIL_HIT, a little above the painted one so an angel standing on a figure at the
# top of its rise still fits), the rounding board's sixteen facets, the roof and cupola (stand on them). Every figure
# has its own boxes (FIG_SHAPES), on a body that rides with the figure, so they follow its current place and height.
# The pole above a figure is not solid: you stand on the saddle where a rider would sit, holding it.
const CEIL_HIT := 4.1      # the ceiling's underside to bump into (first guess: the painted one is 4.0-4.07)
const DRUM_HIT := 2.13     # the drum's radius to bump into (faces 2.0 out, corners 2.07, the pilasters a little more)
const LEG_FOOT := DECK_TOP - RIDE_Y - BOB - 0.05   # a figure's lowest box reaches into the deck even at the top of its rise
# per figure kind, boxes in the figure's own space (it faces +x, +y up, +z out): [x0, x1, y0, y1, half depth in z].
# The first is the back you stand on (a little wider than the animal, so a jump at its flank finds the top: player.gd's
# ledge grab feels 0.45 m past the face); the last runs from under the body down into the deck, so nothing can get
# under a figure and be pressed into the deck as it comes down. First guesses from the meshes' own extents.
const FIG_SHAPES := {
	"horse": [[-0.66, 0.5, -0.28, 0.31, 0.3], [0.3, 0.93, 0.31, 0.86, 0.14], [-0.75, 0.57, LEG_FOOT, -0.28, 0.15]],
	"zebra": [[-0.66, 0.5, -0.28, 0.31, 0.3], [0.3, 0.93, 0.31, 0.9, 0.14], [-0.75, 0.57, LEG_FOOT, -0.28, 0.15]],
	"seahorse": [[-0.62, 0.3, -0.3, 0.33, 0.3], [0.3, 0.85, -0.4, 1.05, 0.18], [-1.0, 0.3, LEG_FOOT, -0.3, 0.14]],
	# (its back is drawn up to 0.49; standing at 0.33 keeps an angel under the ceiling at the top of the rise)
	"elephant": [[-0.62, 0.45, -0.35, 0.33, 0.34], [0.4, 0.81, -0.55, 0.97, 0.26], [-0.55, 0.4, LEG_FOOT, -0.35, 0.3]],
	# a sleigh stands on the deck (its y 0 is the deck): the seat (0.44 up: walk onto it), the back, the dashboard
	"sleigh": [[-0.55, 0.47, -0.03, 0.44, 0.44], [-0.74, -0.5, -0.03, 1.25, 0.44], [0.47, 0.86, -0.03, 1.12, 0.42]],
}


# An upright prism, `n` sides, `r` out to the middle of each (corners at k / n of a turn, as the drum's are). Not a
# CylinderShape3D: Godot Physics' cylinder snagged a capsule against the drum's side, hanging in the air (the walk test).
static func _cyl(r: float, y0: float, y1: float, at := Vector3.ZERO, n := 32) -> Array:
	var c := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	var rc := r / cos(PI / n)
	for k in n:
		var d := _dir(TAU * float(k) / n) * rc
		pts.append(Vector3(d.x, y0, d.z))
		pts.append(Vector3(d.x, y1, d.z))
	c.points = pts
	c.set_meta("planes", _prism(r, y1, n))   # (round_deck.gd: what of it can be stood on)
	return [c, Transform3D(Basis(), at)]


# The planes such a prism lies inside of, less its underside.
static func _prism(r: float, y1: float, n: int) -> Array:
	var out := [Plane(Vector3.UP, y1)]
	for k in n:
		out.append(Plane(_dir(TAU * (k + 0.5) / n), r))
	return out


# A flat disc to stand on, as boxes (Dec 17): crossed slabs, eight of them, which together cover the whole disc. A convex
# polygon's top face is a fan of triangles and GodotPhysics3D lets a ROUND or BOX-shaped body (a disguised demon: an apple,
# a crate, a bench) drop through it where its middle meets a seam, so Sara's Theo "fell into the carousel as a prop". Boxes
# don't. Each slab's corners reach 2% past the rim, no more.
static func _disc(r: float, y0: float, y1: float) -> Array:
	var out := []
	var n := 8
	for k in n:
		var bx := BoxShape3D.new()
		bx.size = Vector3(r * 2.0, y1 - y0, r * 2.0 * sin(PI / (2.0 * n)) * 1.02)
		out.append([bx, Transform3D(Basis(Vector3.UP, PI * float(k) / n), Vector3(0.0, (y0 + y1) * 0.5, 0.0))])
	return out


static func _box_shape(b: Array) -> Array:
	var bx := BoxShape3D.new()
	bx.size = Vector3(float(b[1]) - float(b[0]), float(b[3]) - float(b[2]), float(b[4]) * 2.0)
	return [bx, Transform3D(Basis(), Vector3((float(b[0]) + float(b[1])) * 0.5, (float(b[2]) + float(b[3])) * 0.5, 0.0))]


static func fig_shapes(kind: String) -> Array:
	var out := []
	for b: Array in FIG_SHAPES.get(kind, []):
		out.append(_box_shape(b))
	return out


static func _shapes() -> Array:
	return _disc(BASE_R, 0.0, BASE_TOP)


static func _spin_shapes() -> Array:
	var out := _disc(DECK_R + 0.02, 0.0, DECK_TOP)
	out.append(_cyl(DRUM_HIT, DECK_TOP - 0.05, CEIL_HIT + 0.05, Vector3.ZERO, COL_N))
	out.append(_cyl(ROOF_R, CEIL_HIT, ROOF_Y, Vector3.ZERO, 16))
	for i in SLOTS.size():
		if SLOTS[i][0] != "sleigh":
			out.append(_cyl(0.055, DECK_TOP - 0.05, RIDE_Y - 0.3, _dir(TAU * float(i) / SLOTS.size()) * SLOT_R, 8))
	for k in 16:
		var f := _facet(k)
		var bx := BoxShape3D.new()
		bx.size = Vector3(float(f[3]) * 2.0, BOARD_TOP - BOARD_LOW, 0.06)
		out.append([bx, Transform3D(Basis(f[1], Vector3.UP, f[2]), (f[0] as Vector3) - (f[2] as Vector3) * 0.016 + Vector3.UP * (BOARD_LOW + BOARD_TOP) * 0.5)])
	var roof := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 16:
		var a := TAU * float(k) / 16.0
		pts.append(Vector3(cos(a) * ROOF_R, ROOF_Y, sin(a) * ROOF_R))
		pts.append(Vector3(cos(a) * 0.5, PEAK_Y, sin(a) * 0.5))
	roof.points = pts
	var in_by := cos(PI / 16.0)
	var slopes := [Plane(Vector3.UP, PEAK_Y)]
	for k in 16:
		var d := _dir(TAU * (k + 0.5) / 16.0)
		slopes.append(Plane((d * (PEAK_Y - ROOF_Y) + Vector3.UP * (ROOF_R - 0.5) * in_by).normalized(), d * ROOF_R * in_by + Vector3.UP * ROOF_Y))
	roof.set_meta("planes", slopes)
	out.append([roof, Transform3D.IDENTITY])
	out.append(_cyl(0.5, PEAK_Y - 0.025, PEAK_Y + 0.625, Vector3.ZERO, 12))
	return out


# A basis whose y is `n` (for parts built round their own y axis: stones, bezels).
static func _bn(n: Vector3) -> Basis:
	var y := n.normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	return Basis(x, y, x.cross(y))


# ---------------------------------------------------------------- the turning structure

static func _platform(s: G, pal: Array) -> void:
	# boards on top; the skirt: a painted lip, a carved face (gilt-lined panels with a boss and acanthus, drawn by
	# the shader), a lip back in underneath; a gilt rope along the top edge
	s.paint(Color(0.62, 0.45, 0.3), G.WOOD)
	s.lathe([Vector2(COL_R + 0.05, DECK_TOP), Vector2(DECK_R - 0.04, DECK_TOP)], 48, Vector3.ZERO, 0.0, TAU, Vector3.UP)
	s.paint(pal[2], G.PAINT)
	s.lathe([Vector2(DECK_R - 0.04, DECK_TOP), Vector2(DECK_R, DECK_TOP - 0.012), Vector2(DECK_R + 0.02, DECK_TOP - 0.035)], 48)
	s.paint(pal[2], G.ORNATE, 0.0, G.ORN_SKIRT)
	s.lathe([Vector2(DECK_R + 0.02, DECK_TOP - 0.035), Vector2(DECK_R + 0.02, BASE_TOP + 0.035)], 48)
	s.paint(pal[2], G.PAINT)
	s.lathe([Vector2(DECK_R + 0.02, BASE_TOP + 0.035), Vector2(DECK_R - 0.03, BASE_TOP + 0.015), Vector2(1.0, BASE_TOP + 0.015)], 48)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	s.torus(DECK_R + 0.022, 0.016, DECK_TOP - 0.035, 48, 3)


# The face width of the twelve-sided drum.
static func _col_w() -> float:
	return 2.0 * COL_R * tan(PI / COL_N)


# The big centre drum (the map builder, Dec 15: "a lot larger like the one in the images... It should take up quite a
# bit of the rotating platform"): twelve faces 1.07 m wide, 2 m out (it was an octagon 0.85 m out). Each face: carved
# and gilded by the shader (ORN_COLUMN: dado, rails, frames, spandrels), a painted panel low down, an arched mirror in
# a beaded gilt frame with a shell crest over it (bulbs round the arch: _bulbs), a gilt barley-twist pilaster on every
# corner; a moulded plinth at its foot and a cornice under the ceiling, gilt ropes on both.
static func _column(s: G, pal: Array) -> void:
	var w := _col_w()
	var corner := 1.0 / cos(PI / COL_N)     # (a lathe's radius at the corners, for a face this far out)
	var a0 := 0.0                           # (corners at k / 12 of a turn: the faces sit between the poles' places)
	s.paint(pal[2], G.PAINT)
	s.lathe([Vector2(0.0, DECK_TOP + 0.22), Vector2((COL_R + 0.1) * corner, DECK_TOP + 0.22), Vector2((COL_R + 0.14) * corner, DECK_TOP + 0.17),
			Vector2((COL_R + 0.14) * corner, DECK_TOP + 0.04), Vector2((COL_R + 0.08) * corner, DECK_TOP), Vector2((COL_R - 0.1) * corner, DECK_TOP)], COL_N, Vector3.ZERO, a0, a0 + TAU)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	s.torus((COL_R + 0.115) * corner, 0.022, DECK_TOP + 0.215, COL_N, 3)
	s.paint(pal[2], G.PAINT)
	s.lathe([Vector2((COL_R - 0.02) * corner, CEIL_Y - 0.36), Vector2((COL_R + 0.08) * corner, CEIL_Y - 0.3), Vector2((COL_R + 0.12) * corner, CEIL_Y - 0.18),
			Vector2((COL_R + 0.02) * corner, CEIL_Y - 0.06)], COL_N, Vector3.ZERO, a0, a0 + TAU)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	s.torus((COL_R + 0.09) * corner, 0.026, CEIL_Y - 0.3, COL_N, 3)
	var y0 := DECK_TOP + 0.22
	var y1 := CEIL_Y - 0.36
	var pw := w - 0.3
	var shell := [Vector2(0.0, -0.01), Vector2(0.1, 0.0), Vector2(0.115, 0.06), Vector2(0.09, 0.12), Vector2(0.05, 0.16), Vector2(0.0, 0.175),
			Vector2(-0.05, 0.16), Vector2(-0.09, 0.12), Vector2(-0.115, 0.06), Vector2(-0.1, 0.0)]
	for k in COL_N:
		var d := _dir(TAU * (float(k) + 0.5) / COL_N)
		var side := Vector3.UP.cross(d).normalized()
		var o := d * COL_R
		# the face itself (the drum's wall), carved and gilded by the shader
		s.paint(pal[5], G.ORNATE, 0.0, G.ORN_COLUMN)
		s.quad_uv(o - side * w * 0.5 + Vector3(0, y0, 0), o + side * w * 0.5 + Vector3(0, y0, 0), o + side * w * 0.5 + Vector3(0, y1, 0),
				o - side * w * 0.5 + Vector3(0, y1, 0), d, Vector2(-w * 0.5, y0 - DECK_TOP), Vector2(w * 0.5, y0 - DECK_TOP),
				Vector2(w * 0.5, y1 - DECK_TOP), Vector2(-w * 0.5, y1 - DECK_TOP))
		# the painted panel (heaven and hell by turns) and the mirror, arched at the top
		s.paint(Color.WHITE, G.PICTURE, 0.0, float(k % 2))
		_panel(s, d * (COL_R + 0.006) + Vector3(0, DECK_TOP + 0.5, 0), side, Vector3.UP, d,
				[Vector2(-0.31, 0.0), Vector2(0.31, 0.0), Vector2(0.31, 0.55), Vector2(-0.31, 0.55)], 0.55)
		var pf := d * (COL_R + 0.016) + Vector3(0, DECK_TOP + 0.5, 0)
		s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		s.tube(PackedVector3Array([pf - side * 0.325 - Vector3.UP * 0.015, pf + side * 0.325 - Vector3.UP * 0.015,
				pf + side * 0.325 + Vector3.UP * 0.565, pf - side * 0.325 + Vector3.UP * 0.565]), [0.014], 3, true)
		var outline := [Vector2(-pw * 0.5, 0.0), Vector2(pw * 0.5, 0.0), Vector2(pw * 0.5, MIRROR_H - pw * 0.5)]
		for q in range(1, 8):
			var t := PI * float(q) / 8.0
			outline.append(Vector2(cos(t) * pw * 0.5, MIRROR_H - pw * 0.5 + sin(t) * pw * 0.5))
		outline.append(Vector2(-pw * 0.5, MIRROR_H - pw * 0.5))
		var mo := d * (COL_R + 0.008) + Vector3(0, DECK_TOP + MIRROR_Y0, 0)
		s.paint(Color(0.8, 0.84, 0.88), G.MIRROR)
		_panel(s, mo, side, Vector3.UP, d, outline, MIRROR_H)
		# its gilt frame: a beaded roll round the arch and down the sides, a rail under it
		var frame := PackedVector3Array()
		frame.append(mo + d * 0.018 + side * (pw * 0.5 + 0.02) + Vector3(0, -0.02, 0))
		for q in 7:
			var t := PI * float(q) / 6.0
			frame.append(mo + d * 0.018 + side * cos(t) * (pw * 0.5 + 0.02) + Vector3.UP * (MIRROR_H - pw * 0.5 + sin(t) * (pw * 0.5 + 0.02)))
		frame.append(mo + d * 0.018 - side * (pw * 0.5 + 0.02) + Vector3(0, -0.02, 0))
		s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		s.tube(frame, [0.026], 3, false)
		# a gilt shell cresting the arch
		s.paint(GOLD, G.BRASS)
		s.card(mo + d * 0.03 + Vector3.UP * (MIRROR_H + 0.04), side, Vector3.UP, shell, 0.03)
		# the pilaster on the face's left corner: a gilt barley twist on a block, a capital over it
		var cp := _dir(TAU * float(k) / COL_N) * (COL_R * corner) + d.lerp(_dir(TAU * float(k) / COL_N), 0.5).normalized() * 0.02
		s.paint(GOLD, G.TWIST)
		s.tube(PackedVector3Array([cp + Vector3(0, y0 + 0.12, 0), cp + Vector3(0, y1 - 0.08, 0)]), [0.045], 10, false, false)
		s.paint(GOLD, G.BRASS)
		var pb := Basis(side, Vector3.UP, d)
		s.box(Transform3D(pb, cp + Vector3(0, y0 + 0.06, 0)), Vector3(0.13, 0.12, 0.13))
		s.box(Transform3D(pb, cp + Vector3(0, y1 - 0.04, 0)), Vector3(0.14, 0.08, 0.14))


# A flat panel (its own UVs 0..1 across and up, for the picture shader), facing `n`.
static func _panel(s: G, o: Vector3, u: Vector3, v: Vector3, n: Vector3, outline: Array, ph: float) -> void:
	var mid := Vector2(0.0, ph * 0.45)
	var pw := 0.0
	for p: Vector2 in outline:
		pw = maxf(pw, absf(p.x) * 2.0)
	var uvof := func(p: Vector2) -> Vector2: return Vector2(p.x / pw + 0.5, p.y / ph)
	for i in outline.size():
		var p0: Vector2 = outline[i]
		var p1: Vector2 = outline[(i + 1) % outline.size()]
		s.tri(o + u * mid.x + v * mid.y, o + u * p0.x + v * p0.y, o + u * p1.x + v * p1.y, n, n, n,
				uvof.call(mid), uvof.call(p0), uvof.call(p1))


static func _canopy(s: G, pal: Array) -> void:
	# the ceiling: sixteen sectors from inside the drum out to the rounding board; in each a coffer (carved and
	# gilded by the shader: a beaded frame, a gilt line, a rosette, the lamp's glow), a red lamp; cream beams under
	# the joins edged with gilt pearls; gilt ropes round the inner and outer edges
	for k in 16:
		var a0 := TAU * float(k) / 16.0
		var a1 := TAU * float(k + 1) / 16.0
		s.paint(pal[3], G.LIT)
		s.quad(_dir(a0) * CEIL_IN + Vector3(0, _ceil_y(CEIL_IN), 0), _dir(a1) * CEIL_IN + Vector3(0, _ceil_y(CEIL_IN), 0),
				_dir(a1) * (RB - 0.01) + Vector3(0, CEIL_Y, 0), _dir(a0) * (RB - 0.01) + Vector3(0, CEIL_Y, 0), Vector3.DOWN)
		# the coffer: a trapezoid along the sector's middle line from COFFER_IN out 1.75 m, half width 0.34 m to 0.66 m
		# (as the shader's coffer wants; its UVs in metres so the carving stays true across both triangles)
		var dm := _dir((a0 + a1) * 0.5)
		var sd := Vector3.UP.cross(dm).normalized()
		var on := func(r: float, x: float) -> Vector3:
			var p := dm * r + sd * x
			return p + Vector3(0, _ceil_y(r / cos(PI / 16.0)) - 0.017, 0)
		s.paint(pal[4], G.ORNATE, 0.0, G.ORN_COFFER)
		s.quad_uv(on.call(COFFER_IN, -0.34), on.call(COFFER_IN, 0.34), on.call(COFFER_IN + 1.75, 0.66), on.call(COFFER_IN + 1.75, -0.66), Vector3.DOWN,
				Vector2(-0.34, 0), Vector2(0.34, 0), Vector2(0.66, 1.75), Vector2(-0.66, 1.75))
		var lamp: Vector3 = on.call(COFFER_IN + 1.05, 0.0)
		s.paint(pal[8], G.BULB)
		s.ellipsoid(lamp + Vector3(0, -0.012, 0), Vector3(0.07, 0.045, 0.07), 2, 6)
	for k in 16:
		var d := _dir(TAU * float(k) / 16.0)
		var r0 := COL_R + 0.12
		var r1 := RB - 0.07
		var p0 := d * r0 + Vector3(0, _ceil_y(r0) - 0.04, 0)
		var p1 := d * r1 + Vector3(0, _ceil_y(r1) - 0.04, 0)
		var bas := Basis(d.cross(Vector3.UP).normalized(), Vector3.UP, -d).orthonormalized()
		s.paint(pal[3], G.LIT)
		s.box(Transform3D(bas, (p0 + p1) * 0.5), Vector3(0.09, 0.07, p0.distance_to(p1)))
		var sd := d.cross(Vector3.UP).normalized()
		s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		for e in [-1.0, 1.0]:
			s.tube(PackedVector3Array([p0 + sd * e * 0.045 + Vector3(0, -0.035, 0), p1 + sd * e * 0.045 + Vector3(0, -0.035, 0)]), [0.011], 3, false, false)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	for k in 16:
		var d := _dir(TAU * (float(k) + 0.5) / 16.0)
		inner.append(d * (COL_R + 0.24) + Vector3(0, _ceil_y(COL_R + 0.24) - 0.02, 0))
		outer.append(d * 4.6 + Vector3(0, _ceil_y(4.6) - 0.025, 0))
	s.tube(inner, [0.02], 3, true)
	s.tube(outer, [0.025], 3, true)
	# the roof: sixteen stripes, a tent that bellies a little
	var prof := [Vector2(ROOF_R, ROOF_Y), Vector2(4.15, 4.64), Vector2(3.35, 4.96), Vector2(2.45, 5.3), Vector2(1.6, 5.6),
			Vector2(0.9, 5.83), Vector2(0.5, PEAK_Y)]
	for k in 16:
		var a0 := TAU * float(k) / 16.0
		var a1 := TAU * float(k + 1) / 16.0
		if k % 2 == 0:
			s.paint(pal[0], G.PAINT, 1.0, 1.0)
		else:
			s.paint(pal[1], G.PAINT)
		s.lathe(prof, 3, Vector3.ZERO, a0, a1, Vector3.UP)
	# the underside of the roof's overhang (over the rounding board, out to the roof's edge)
	s.paint(pal[1], G.PAINT)
	s.lathe([Vector2(4.5, ROOF_Y - 0.02), Vector2(ROOF_R, ROOF_Y - 0.02)], 48, Vector3.ZERO, 0.0, TAU, Vector3.DOWN)
	# gilt ribs down every seam, a gilt rope round the edge
	s.paint(GOLD, G.BRASS)
	for k in 16:
		var d := _dir(TAU * float(k) / 16.0)
		var pts := []
		for p: Vector2 in prof:
			pts.append(d * p.x + Vector3(0, p.y + 0.014, 0))
		s.tube(PackedVector3Array(pts), [0.026], 3, false, false)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	s.torus(ROOF_R, 0.035, ROOF_Y, 32, 4)
	_board(s, pal)
	# the cupola, the orb, its halo and two little gilt wings
	s.paint(pal[1], G.PAINT)
	s.lathe([Vector2(0.0, PEAK_Y - 0.05), Vector2(0.52, PEAK_Y - 0.05), Vector2(0.52, PEAK_Y + 0.32), Vector2(0.46, PEAK_Y + 0.36)], 24)
	s.paint(pal[0], G.PAINT, 1.0, 1.0)
	s.lathe([Vector2(0.46, PEAK_Y + 0.36), Vector2(0.4, PEAK_Y + 0.48), Vector2(0.27, PEAK_Y + 0.58), Vector2(0.1, PEAK_Y + 0.63), Vector2(0.0, PEAK_Y + 0.64)], 24)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	s.torus(0.53, 0.025, PEAK_Y + 0.33, 24, 3)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	s.torus(0.53, 0.02, PEAK_Y, 24, 3)
	s.paint(GOLD, G.BRASS)
	var fy := PEAK_Y + 0.62
	s.lathe([Vector2(0.0, fy), Vector2(0.06, fy), Vector2(0.03, fy + 0.18), Vector2(0.025, fy + 0.25), Vector2(0.0, fy + 0.27)], 10)
	s.ellipsoid(Vector3(0, fy + 0.4, 0), Vector3(0.14, 0.14, 0.14), 5, 10)
	s.lathe([Vector2(0.0, fy + 0.52), Vector2(0.025, fy + 0.52), Vector2(0.0, fy + 0.72)], 8)
	s.torus(0.2, 0.02, fy + 0.66, 20, 4)
	for side in [-1.0, 1.0]:
		_feather_wing(s, Vector3(0, fy + 0.42, side * 0.12), Vector3(0, 0, side), 0.26, GOLD, G.BRASS, false)


# The ceiling's height at a distance from the middle (it rises a little toward the drum).
static func _ceil_y(r: float) -> float:
	return lerpf(CEIL_Y + 0.07, CEIL_Y, (r - CEIL_IN) / (RB - CEIL_IN))


# Facet k of the rounding board (between corners k and k + 1): [middle of its foot line at y 0, along it, out, half width].
static func _facet(k: int) -> Array:
	var v0 := _dir(TAU * float(k) / 16.0) * RB
	var v1 := _dir(TAU * float(k + 1) / 16.0) * RB
	var o := (v0 + v1) * 0.5
	return [o, (v1 - v0).normalized(), o.normalized(), v0.distance_to(v1) * 0.5]


# The rounding board under the roof's edge, as on a real carousel: sixteen facets (in the stripe colour: they take
# the piece's "color"), each a cream cartouche (ORNATE: carved and gilded by the shader, heaven's and hell's emblems
# by turns) under a band of bulbs; a bevelled mirror shield in a gilt frame on every corner with a fan cresting
# over it; on four facets a carved crest rising over the board (heaven's winged halo in a sunburst, hell's horned
# medallion between bat wings); gilt rope along the top, pearls under the band and along the foot.
static func _board(s: G, pal: Array) -> void:
	var top := PackedVector3Array()
	var band := PackedVector3Array()
	var foot := PackedVector3Array()
	for k in 16:
		var f := _facet(k)
		var o: Vector3 = f[0]
		var u: Vector3 = f[1]
		var d: Vector3 = f[2]
		var hw: float = f[3]
		var bas := Basis(u, Vector3.UP, d)
		s.paint(pal[0], G.PAINT, 1.0, 0.92)
		s.box(Transform3D(bas, o - d * 0.016 + Vector3.UP * (BOARD_LOW + BOARD_TOP) * 0.5), Vector3(hw * 2.0, BOARD_TOP - BOARD_LOW, 0.03))
		s.paint(pal[2], G.PAINT)
		var bc := o + d * 0.004 + Vector3.UP * (BOARD_TOP - 0.01 - BAND * 0.5)
		var bh := (BAND - 0.02) * 0.5
		s.quad(bc - u * (hw - 0.005) - Vector3.UP * bh, bc + u * (hw - 0.005) - Vector3.UP * bh, bc + u * (hw - 0.005) + Vector3.UP * bh, bc - u * (hw - 0.005) + Vector3.UP * bh, d)
		var c := o + d * 0.007 + Vector3.UP * ((BOARD_LOW + BOARD_TOP - BAND) * 0.5)
		s.paint(pal[7], G.ORNATE, 0.0, G.ORN_BOARD_HEAVEN if k % 2 == 0 else G.ORN_BOARD_HELL)
		s.quad_uv(c - u * 0.78 - Vector3.UP * 0.28, c + u * 0.78 - Vector3.UP * 0.28, c + u * 0.78 + Vector3.UP * 0.28, c - u * 0.78 + Vector3.UP * 0.28, d,
				Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		if k % 4 == 0:
			_crest(s, o + d * (ROOF_R + 0.05 - o.length()) + Vector3.UP * (ROOF_Y - 0.11), u, d, k % 8 == 4, pal)
		var v0 := o - u * hw
		top.append(v0 + d * 0.012 + Vector3(0, BOARD_TOP, 0))
		band.append(v0 + d * 0.012 + Vector3(0, BOARD_TOP - BAND, 0))
		foot.append(v0 + d * 0.006 + Vector3(0, BOARD_LOW, 0))
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	s.tube(top, [0.028], 4, true)
	s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	s.tube(band, [0.012], 3, true)
	s.tube(foot, [0.018], 3, true)
	# the corners: a bevelled mirror in a gilt shield, a fan cresting over it
	var shield := [Vector2(0.0, 0.32), Vector2(0.065, 0.26), Vector2(0.115, 0.19), Vector2(0.125, 0.04), Vector2(0.1, -0.12),
			Vector2(0.06, -0.24), Vector2(0.0, -0.3), Vector2(-0.06, -0.24), Vector2(-0.1, -0.12), Vector2(-0.125, 0.04),
			Vector2(-0.115, 0.19), Vector2(-0.065, 0.26)]
	var fan := [Vector2(0.0, -0.02), Vector2(0.11, 0.02), Vector2(0.1, 0.08), Vector2(0.06, 0.13), Vector2(0.0, 0.16),
			Vector2(-0.06, 0.13), Vector2(-0.1, 0.08), Vector2(-0.11, 0.02)]
	for k in 16:
		var dv := _dir(TAU * float(k) / 16.0)
		var side := Vector3.UP.cross(dv).normalized()
		var c := dv * (RB + 0.03) + Vector3.UP * 3.93
		s.paint(GOLD, G.BRASS)
		s.card(c, side, Vector3.UP, shield, 0.0)
		s.card(c + Vector3.UP * 0.34 + dv * 0.02, side, Vector3.UP, fan, 0.0)
		s.paint(Color(0.8, 0.84, 0.88), G.MIRROR)
		_panel(s, c + dv * 0.021 - Vector3.UP * 0.21, side, Vector3.UP, dv, shield.map(func(p: Vector2) -> Vector2: return p * 0.7 + Vector2(0, 0.21)), 0.434)


# A carved crest rising over a facet from `c` (its foot, on the board's face): `u` along the board, `d` out.
# Heaven: a sunburst, a gilt medallion with a painted sky, a halo over it, a feathered wing either side.
# Hell: a gilt medallion with a painted fire, ram's horns curling from it, a bat wing either side, a flame on top.
static func _crest(s: G, c: Vector3, u: Vector3, d: Vector3, hell: bool, _pal: Array) -> void:
	var m := c + Vector3.UP * 0.16
	var circle := func(r: float, n: int, cy: float) -> Array:
		var out := []
		for i in n:
			var t := TAU * float(i) / float(n)
			out.append(Vector2(cos(t) * r, cy + sin(t) * r))
		return out
	s.paint(GOLD, G.BRASS)
	if not hell:
		var star := []
		for i in 20:
			var t := PI * 0.5 + TAU * float(i) / 20.0
			var r := 0.3 if i % 2 == 0 else 0.17
			star.append(Vector2(cos(t) * r, sin(t) * r))
		s.card(m - d * 0.006, u, Vector3.UP, star, 0.014)
	s.card(m + d * 0.01, u, Vector3.UP, circle.call(0.16, 16, 0.0), 0.028)
	s.paint(Color.WHITE, G.PICTURE, 0.0, 1.0 if hell else 0.0)
	_panel(s, m + d * 0.031 - Vector3.UP * 0.125, u, Vector3.UP, d, circle.call(0.125, 14, 0.125), 0.25)
	for sd: float in [-1.0, 1.0]:
		if not hell:
			var wing_root := m + u * sd * 0.14 + d * 0.004
			_flat_wing(s, wing_root, u * sd, d, 0.42)
		else:
			# a bat's wing: the arm along the top, three finger tips, the membrane sagging in scallops between them
			var w := [Vector2(0.1, 0.05), Vector2(0.24, 0.17), Vector2(0.42, 0.25), Vector2(0.58, 0.3)]
			var tips := [Vector2(0.58, 0.3), Vector2(0.52, 0.02), Vector2(0.38, -0.1), Vector2(0.18, -0.12)]
			for i in tips.size() - 1:
				var a: Vector2 = tips[i]
				var bb: Vector2 = tips[i + 1]
				var sag := a.lerp(bb, 0.5).lerp(Vector2(0.3, 0.12), 0.35)
				w.append(sag)
				w.append(bb)
			s.paint(GOLD, G.BRASS)
			s.card(m + d * 0.002, u, Vector3.UP, w.map(func(p: Vector2) -> Vector2: return Vector2(p.x * sd, p.y)), 0.02)
			# its fingers, standing proud
			for t: Vector2 in tips.slice(1):
				s.tube(PackedVector3Array([m + u * sd * 0.12 + Vector3.UP * 0.07 + d * 0.014, m + u * sd * t.x + Vector3.UP * t.y + d * 0.014]), [0.012, 0.004], 3, false, false)
			# a ram's horn curling out of the medallion's top
			var horn := []
			var rad := []
			for i in 7:
				var t := float(i) / 6.0
				var th := PI * 0.55 - t * PI * 1.5
				var rr := 0.13 * (1.0 - 0.5 * t)
				horn.append(m + u * sd * (0.1 + 0.06 * t + cos(th) * rr * 0.6) + Vector3.UP * (0.14 + sin(th) * rr) + d * (0.03 + 0.03 * t))
				rad.append(lerpf(0.035, 0.008, t))
			s.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
			s.tube(G.spline(horn, 2), G.spline_radii(rad, 2), 5)
	if not hell:
		# the halo over the medallion, seen from the front as a ring tipped back
		var ring := PackedVector3Array()
		for i in 12:
			var t := TAU * float(i) / 12.0
			ring.append(m + Vector3.UP * (0.24 + sin(t) * 0.03) + u * cos(t) * 0.12 + d * (0.03 - sin(t) * 0.02))
		s.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		s.tube(ring, [0.014], 3, true)
	else:
		var fl := []
		for i in 9:
			var t := PI * float(i) / 8.0
			var r := 0.12 if i % 2 == 0 else 0.065
			fl.append(Vector2(-cos(t) * r * 0.8, 0.14 + sin(t) * r))
		fl.append(Vector2(0.0, 0.12))
		s.paint(Color(0.9, 0.24, 0.05), G.ENAMEL)
		s.card(m + d * 0.03, u, Vector3.UP, fl, 0.016)


# A flat carved wing on the board's crests: rows of feathers (thick gilt card, scalloped), `along` = outward.
static func _flat_wing(s: G, root: Vector3, along: Vector3, _d: Vector3, span: float) -> void:
	var lead := [Vector2(0.0, 0.0), Vector2(0.15, 0.16), Vector2(0.38, 0.3), Vector2(0.66, 0.38), Vector2(1.0, 0.42)]
	var trail := [Vector2(1.0, 0.42), Vector2(0.86, 0.22), Vector2(0.68, 0.07), Vector2(0.46, -0.05), Vector2(0.22, -0.12), Vector2(0.04, -0.12)]
	var mid := Vector2(0.4, 0.15)
	var out := lead.duplicate()
	for i in trail.size() - 1:
		var a: Vector2 = trail[i]
		var b: Vector2 = trail[i + 1]
		var p := a.lerp(b, 0.5)
		out.append(p + (p - mid).normalized() * 0.05)
		out.append(b)
	out.remove_at(out.size() - 1)
	s.paint(GOLD, G.BRASS, 0.0, G.PAT_PLAIN)
	s.card(root, along * span, Vector3.UP * span, out, 0.04)


static func _poles(s: G, pal: Array) -> void:
	var top := _ceil_y(SLOT_R) + 0.01
	for i in SLOTS.size():
		if SLOTS[i][0] == "sleigh":
			continue
		var d := _dir(TAU * float(i) / SLOTS.size())
		var at := d * SLOT_R
		s.paint(GOLD, G.TWIST)
		s.tube(PackedVector3Array([at + Vector3(0, DECK_TOP, 0), at + Vector3(0, top, 0)]), [0.032], 8, false, false)
		s.paint(GOLD, G.BRASS)
		s.lathe([Vector2(0.075, DECK_TOP), Vector2(0.045, DECK_TOP + 0.1), Vector2(0.034, DECK_TOP + 0.11)], 6, at)
		s.lathe([Vector2(0.034, top - 0.16), Vector2(0.045, top - 0.14), Vector2(0.06, top - 0.06), Vector2(0.085, top - 0.005)], 6, at)
		# a painted sleeve over the pole's foot (the skirt's colour), lipped in to the pole at its top
		s.paint(pal[2], G.PAINT)
		s.lathe([Vector2(0.045, DECK_TOP + 0.1), Vector2(0.052, DECK_TOP + 0.14), Vector2(0.052, DECK_TOP + 0.72), Vector2(0.034, DECK_TOP + 0.76)], 6, at)


# The bulbs, every one chasing round from the same clock: along the rounding board's band and foot, beside and under
# every mirror shield, along the ceiling's beams, round every mirror's arch on the drum, up the roof ribs.
# [mesh, transforms, phases (a chase round the ring), triangles one].
static func _bulbs(c: Color) -> Array:
	var g := G.new()
	g.paint(c, G.BULB)
	g.ellipsoid(Vector3.ZERO, Vector3(0.033, 0.04, 0.033), 2, 4)
	var xfs := []
	var ph := []
	var put := func(p: Vector3, phase: float) -> void:
		xfs.append(Transform3D(Basis(), p))
		ph.append(phase)
	for k in 16:
		var d := _dir(TAU * float(k) / 16.0)
		put.call(d * 3.35 + Vector3(0, 4.96 + 0.05, 0), 0.0)
		put.call(d * 1.6 + Vector3(0, 5.6 + 0.05, 0), 0.5)
		var f := _facet(k)
		var o: Vector3 = f[0]
		var u: Vector3 = f[1]
		var fd: Vector3 = f[2]
		for q in 4:
			put.call(o + fd * 0.04 + u * (-0.63 + 0.42 * float(q)) + Vector3.UP * (BOARD_TOP - 0.01 - BAND * 0.5), float(q) / 4.0)
		for q in 3:
			put.call(o + fd * 0.02 + u * (-0.5 + 0.5 * float(q)) + Vector3.UP * (BOARD_LOW - 0.045), float(q) / 3.0)
		var side := Vector3.UP.cross(d).normalized()
		var sc := d * (RB + 0.05) + Vector3.UP * 3.93
		for e in [-1.0, 1.0]:
			put.call(sc + side * e * 0.165 + Vector3.UP * 0.04, 0.25 + e * 0.25)
		put.call(sc + Vector3.UP * -0.36, 0.75)
		for q in 2:
			var r := 2.7 + 1.1 * float(q)
			put.call(d * r + Vector3(0, _ceil_y(r) - 0.04 - 0.08, 0), float(q) / 2.0)
	var pw := _col_w() - 0.3
	for k in COL_N:
		var d := _dir(TAU * (float(k) + 0.5) / COL_N)
		var side := Vector3.UP.cross(d).normalized()
		var ac := d * (COL_R + 0.05) + Vector3(0, DECK_TOP + MIRROR_Y0 + MIRROR_H - pw * 0.5, 0)
		for q in 7:
			var t := PI * float(q) / 6.0
			put.call(ac + side * cos(t) * (pw * 0.5 + 0.1) + Vector3.UP * sin(t) * (pw * 0.5 + 0.1), float(q) / 7.0)
	return [g.commit(), xfs, ph, g.triangles()]


# ---------------------------------------------------------------- the figures (each faces +x; the pole is the y axis;
# +z is the outer side, the one riders see from outside)

# A figure's colours: FIGS' own, the other looks' tack dealt round in turn.
static func _colours(name: String, look: int) -> Array:
	var c: Array = (FIGS[name] as Array).duplicate()
	var i := FIG_ORDER.find(name)
	if name.begins_with("sleigh"):
		if look > 0:
			var sl: Array = SLEIGH_LOOK[look][i % 2]
			c[0] = sl[0]
			c[2] = sl[1]
			c[5] = sl[1]
		return c
	if look > 0:
		var tk: Array = LOOK_TACK[look]
		var o: Array = tk[i % tk.size()]
		c[2] = o[0]
		c[5] = o[1]
		c[6] = o[2]
	return c


static func _figure(kind: String, colours: String, look := 0) -> ArrayMesh:
	var key := "%s:%s:%d" % [kind, colours, look]
	if _figures.has(key):
		return _figures[key]
	var g := G.new()
	var c := _colours(colours, look)
	match kind:
		"horse": _horse(g, c, {"winged": colours == "pegasus", "horns": colours == "nightmare",
				"pat": G.PAT_DAPPLE if colours == "dapple" else G.PAT_PLAIN})
		"zebra": _horse(g, c, {"zebra": true, "pat": G.PAT_ZEBRA})
		"seahorse": _seahorse(g, c)
		"elephant": _elephant(g, c)
		"sleigh": _sleigh(g, c, colours == "sleigh_cream")
	var m := g.commit()
	m.set_meta("tris", g.triangles())
	_figures[key] = m
	return m


# ---- sculpting

# How far the muscles push a point out (or in): each [centre, radius, amount] a soft round swell, mirrored across
# the middle (z) unless a fourth element says false.
static func _push(p: Vector3, bumps: Array) -> float:
	var k := 0.0
	for b: Array in bumps:
		var c: Vector3 = b[0]
		var r2: float = float(b[1]) * float(b[1])
		k += float(b[2]) * exp(-p.distance_squared_to(c) / r2)
		if absf(c.z) > 0.001 and (b.size() < 4 or b[3]):
			k += float(b[2]) * exp(-p.distance_squared_to(Vector3(c.x, c.y, -c.z)) / r2)
	return k


# A sculpted part: a loft along `pts` (a smooth curve through them, `per` samples a span), section i a superellipse
# (`squ`) of half sizes hw (across: toward t x up) and hh (toward the `up_hint` at the start, carried along), its middle
# moved `off` along that up; every point then pushed out along its own radius by the muscles in `bumps` (_push).
# The glaze pools in the hollows: each point's shade drops where it sits lower than its neighbours (between two
# muscles) and toward the underside. `caps`: 1 closes the first end, 2 the last, 3 both (to a point).
# Returns [centres, ups, sides, half widths, half heights] along the smoothed path.
static func _sculpt(g: G, pts: Array, hw: Array, hh: Array, segs: int, bumps: Array, squ := 2.0, up_hint := Vector3.UP,
		per := 2, caps := 3, off: Array = [], host: Array = []) -> Array:
	# as many sides as keep every facet within SIDE_TOL of the true round (`segs` the least), and samples along so
	# none is longer than ALONG (`per` the least): round forms read round, their glaze one wet surface
	# (a negative `segs` is kept as it is: carved slabs, locks and tufts)
	var rmax := 0.0
	for i in hw.size():
		rmax += maxf(float(hw[i]), float(hh[i])) / float(hw.size())
	if segs < 0:
		segs = -segs
	else:
		if rmax > SIDE_TOL:
			segs = clampi(ceili(PI / acos(1.0 - SIDE_TOL / rmax)), segs, maxi(segs, MAX_SIDES))
		for i in pts.size() - 1:
			per = clampi(ceili((pts[i] as Vector3).distance_to(pts[i + 1]) / ALONG), per, MAX_PER)
	var path := G.spline(pts, per)
	var W: Array = G.spline_radii(hw, per)
	var H: Array = G.spline_radii(hh, per)
	var O: Array = G.spline_radii(off, per) if not off.is_empty() else []
	var n := path.size()
	var e := 2.0 / squ
	var rows := []
	var disp := []
	var cens := []
	var ups := []
	var sides := []
	var prev := Vector3.ZERO
	for i in n:
		var t := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		# (the first from the hint, each next one carried along from the last, so a coil never twists)
		var from := up_hint if prev == Vector3.ZERO else prev
		var up := from - t * from.dot(t)
		if up.length_squared() < 0.0001:
			up = up_hint - t * up_hint.dot(t)
		up = up.normalized()
		prev = up
		var side := t.cross(up).normalized()
		var c := path[i] + (up * float(O[i]) if not O.is_empty() else Vector3.ZERO)
		var row := PackedVector3Array()
		var dr := PackedFloat32Array()
		for j in segs:
			var a := TAU * float(j) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			var p := c + side * signf(ca) * pow(absf(ca), e) * float(W[i]) + up * signf(sa) * pow(absf(sa), e) * float(H[i])
			var k := _push(p, bumps) if not bumps.is_empty() else 0.0
			row.append(p + (p - c).normalized() * k)
			dr.append(k)
		rows.append(row)
		disp.append(dr)
		cens.append(c)
		ups.append(up)
		sides.append(side)
	var shades := []
	for i in n:
		var sr := PackedFloat32Array()
		var dr: PackedFloat32Array = disp[i]
		var row: PackedVector3Array = rows[i]
		for j in segs:
			var nb := (dr[(j + 1) % segs] + dr[(j - 1 + segs) % segs]) * 0.5
			if i > 0 and i < n - 1:
				nb = (nb + ((disp[i - 1] as PackedFloat32Array)[j] + (disp[i + 1] as PackedFloat32Array)[j]) * 0.5) * 0.5
			var hollow := nb - dr[j]
			var rd: Vector3 = (row[j] - (cens[i] as Vector3)).normalized()
			var sh := 1.0 - hollow * 16.0 + dr[j] * 1.5
			sh *= lerpf(0.78, 1.0, smoothstep(-0.85, 0.25, rd.y))
			sr.append(clampf(sh, 0.62, 1.12))
		shades.append(sr)
	if caps & 1:
		var r0 := PackedVector3Array()
		var s0 := PackedFloat32Array()
		for j in segs:
			r0.append(path[0])
			s0.append((shades[0] as PackedFloat32Array)[j])
		rows.push_front(r0)
		shades.push_front(s0)
	if caps & 2:
		var r1 := PackedVector3Array()
		var s1 := PackedFloat32Array()
		for j in segs:
			r1.append(path[n - 1])
			s1.append((shades[shades.size() - 1] as PackedFloat32Array)[j])
		rows.append(r1)
		shades.append(s1)
	var fix := Callable()
	if not host.is_empty():
		fix = func(p: Vector3, nrm: Vector3) -> Vector3: return _blend_into(host, p, nrm)
	g.grid(rows, true, true, false, Vector3.ZERO, shades, fix)
	return [cens, ups, sides, W, H]


# Where a part grows out of another (`host`, what _sculpt returned for it), its normals turn to the host's surface
# over JOIN_SOFT outside it, so leg and body (neck and body, head and neck) read as one carved piece, not a tube
# stuck into a log.
static func _blend_into(host: Array, p: Vector3, nrm: Vector3) -> Vector3:
	var cens: Array = host[0]
	var best := 0
	var bd := INF
	for i in cens.size():
		var d := p.distance_squared_to(cens[i])
		if d < bd:
			bd = d
			best = i
	var c: Vector3 = cens[best]
	var up: Vector3 = host[1][best]
	var side: Vector3 = host[2][best]
	var w: float = host[3][best]
	var h: float = host[4][best]
	var v := p - c
	var a := v.dot(side) / w
	var b := v.dot(up) / h
	var f := sqrt(a * a + b * b)
	var hn := (side * (a / w) + up * (b / h)).normalized()
	var out := (f - 1.0) * minf(w, h)
	var k := 1.0 - smoothstep(0.0, JOIN_SOFT, out)
	if k <= 0.0 or hn.dot(nrm) < -0.2:
		return nrm
	return nrm.lerp(hn, k * 0.85).normalized()


# A leg through its joints (hw across, hh front to back, so a cannon is flat as a real one is), its joints swollen,
# a hoof (or a fin, a foot) on the end in another colour.
static func _leg(g: G, pts: Array, hw: Array, hh: Array, coat: Color, pat: float, hoof: Color, joints: Array = [], hoof_len := 0.075,
		host: Array = []) -> void:
	g.paint(coat, G.ENAMEL, 0.0, pat)
	var bumps := []
	for j: int in joints:
		bumps.append([pts[j], float(hh[j]) * 1.1, float(hh[j]) * 0.18, false])
	_sculpt(g, pts, hw, hh, 11, bumps, 2.0, Vector3(1, 0, 0), 2, 0, [], host)
	if hoof_len <= 0.0:
		return
	var n := pts.size()
	var a: Vector3 = pts[n - 2]
	var b: Vector3 = pts[n - 1]
	var dv := (b - a).normalized()
	var rw: float = hw[n - 1]
	var rh: float = hh[n - 1]
	g.paint(hoof, G.BRASS if hoof == GOLD else G.ENAMEL)
	_sculpt(g, [b - dv * 0.012, b + dv * hoof_len], [rw * 1.06, rw * 1.28], [rh * 1.06, rh * 1.32],
			7, [], 2.2, Vector3(1, 0, 0), 1, 2)


# Gilt collars where the pole comes out of the saddle and out of the belly.
static func _pole_collars(g: G, top: float, belly: float) -> void:
	g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	g.lathe([Vector2(0.034, top - 0.03), Vector2(0.056, top + 0.004), Vector2(0.034, top + 0.03)], 6)
	g.lathe([Vector2(0.034, belly + 0.03), Vector2(0.056, belly - 0.004), Vector2(0.034, belly - 0.035)], 6)


# A cut stone in a gilt bezel, its face looking along n.
static func _gem(g: G, p: Vector3, n: Vector3, r: float, col: Color) -> void:
	var keep := g.xf
	g.xf = keep * Transform3D(_bn(n), p)
	g.paint(GOLD, G.BRASS)
	g.lathe([Vector2(r * 1.4, -r * 0.1), Vector2(r * 1.05, r * 0.4)], 6)
	g.paint(col, G.JEWEL)
	g.ellipsoid(Vector3(0, r * 0.32, 0), Vector3(r, r * 0.6, r), 2, 6)
	g.xf = keep


# A tassel hanging from `top`: a gilt cap and a carved fringe.
static func _tassel(g: G, top: Vector3, col: Color, len := 0.085) -> void:
	var at := Vector3(top.x, 0.0, top.z)
	g.paint(GOLD, G.BRASS)
	g.lathe([Vector2(0.008, top.y + 0.004), Vector2(0.019, top.y - 0.02)], 6, at)
	g.paint(col, G.ENAMEL, 0.0, G.PAT_HAIR)
	var y0 := top.y - 0.02
	g.lathe([Vector2(0.019, y0), Vector2(0.027, y0 - len * 0.55), Vector2(0.0, y0 - len)], 6, at)


# The cross-section of a body loft at x: [middle y, half width, half height] (sections as [centre, hw, hh]).
static func _sec_at(secs: Array, x: float) -> Array:
	var n := secs.size()
	for i in n - 1:
		var a: Vector3 = secs[i][0]
		var b: Vector3 = secs[i + 1][0]
		if x <= b.x or i == n - 2:
			var t := clampf((x - a.x) / maxf(b.x - a.x, 0.0001), 0.0, 1.0)
			return [lerpf(a.y, b.y, t), lerpf(secs[i][1], secs[i + 1][1], t), lerpf(secs[i][2], secs[i + 1][2], t)]
	return [0.0, 0.1, 0.1]


# A quilted blanket draped over a body (sections [centre, hw, hh], squareness squ) from x0 to x1, `off` clear of it,
# hanging `drop` radians down from the top each way (a Callable of 0..1 along it: pi/2 reaches the widest). A gilt
# beaded hem and edges; tassels on the hems, `per_side` each side. Returns the top of the blanket at x = `seat_x`.
static func _blanket(g: G, secs: Array, squ: float, x0: float, x1: float, drop: Callable, off: float, col: Color,
		seat_x: float, per_side := 0, tassels := TASSELS, cols := 6, rows := 8, pat := G.PAT_QUILT) -> float:
	var e := 2.0 / squ
	var grid := []
	var hem_l := []
	var hem_r := []
	for i in cols:
		var x := lerpf(x0, x1, float(i) / float(cols - 1))
		var sec := _sec_at(secs, x)
		var ph: float = drop.call(float(i) / float(cols - 1))
		var row := PackedVector3Array()
		for j in rows:
			var a := lerpf(-ph, ph, float(j) / float(rows - 1))
			var ca := cos(a)
			var sa := sin(a)
			row.append(Vector3(x, float(sec[0]) + signf(ca) * pow(absf(ca), e) * (float(sec[2]) + off),
					signf(sa) * pow(absf(sa), e) * (float(sec[1]) + off)))
		grid.append(row)
		hem_l.append(row[0])
		hem_r.append(row[rows - 1])
	g.paint(col, G.ENAMEL, 0.0, pat)
	g.grid(grid, false, false, false, Vector3.UP)
	g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	g.tube(PackedVector3Array(hem_l), [0.013], 3, false, false)
	g.tube(PackedVector3Array(hem_r), [0.013], 3, false, false)
	for i in per_side:
		var t := (float(i) + 0.5) / float(per_side) * float(cols - 1)
		var k := clampi(int(round(t)), 0, cols - 1)
		var hl: Vector3 = hem_l[k]
		var hr: Vector3 = hem_r[k]
		_tassel(g, hl + Vector3(0, -0.006, 0), tassels[(i * 2) % tassels.size()])
		_tassel(g, hr + Vector3(0, -0.006, 0), tassels[(i * 2 + 1) % tassels.size()])
	var s := _sec_at(secs, seat_x)
	return float(s[0]) + float(s[2]) + off


# A carved saddle at (x, y = the blanket's top), `w` its half width: a dished seat, a rolled cantle behind with gilt
# scroll ends, a pommel in front (the pole comes up through the seat's front), a gilt rim of pearls; stirrups
# hanging `hang` out either side.
static func _saddle(g: G, x: float, y: float, w: float, col: Color, hang: float) -> void:
	g.paint(col, G.ENAMEL)
	g.ellipsoid(Vector3(x, y + 0.012, 0), Vector3(0.2, 0.032, w), 3, 10)
	g.ellipsoid(Vector3(x - 0.175, y + 0.04, 0), Vector3(0.045, 0.05, w * 0.86), 3, 8)
	g.paint(col, G.ENAMEL)
	g.ellipsoid(Vector3(x + 0.175, y + 0.04, 0), Vector3(0.05, 0.05, 0.065), 3, 6)
	g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	var rim := PackedVector3Array()
	for i in 10:
		var t := TAU * float(i) / 10.0
		rim.append(Vector3(x + cos(t) * 0.2, y + 0.014, sin(t) * w))
	g.tube(rim, [0.011], 3, true)
	if hang > 0.0:
		for sd: float in [-1.0, 1.0]:
			var p0 := Vector3(x + 0.02, y + 0.005, sd * w * 0.95)
			var p1 := Vector3(x + 0.03, y - 0.3, sd * hang)
			g.paint(col.darkened(0.2), G.ENAMEL)
			g.tube(PackedVector3Array([p0, p1]), [0.009], 3, false, false)
			g.paint(GOLD, G.BRASS)
			g.tube(PackedVector3Array([p1, p1 + Vector3(0.045, -0.035, 0), p1 + Vector3(0.0, -0.085, 0), p1 + Vector3(-0.045, -0.035, 0)]), [0.008], 3, true)


# A row of points round a section (for straps, collars and bands): the section at centre c, half sizes hw, hh,
# `n` points from angle a0 to a1 (0 = top, pi/2 = +z side), pushed `out` clear; `up` the section's up, `side` its side.
static func _round(c: Vector3, side: Vector3, up: Vector3, hw: float, hh: float, a0: float, a1: float, n: int, out: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var a := lerpf(a0, a1, float(i) / float(n - 1)) if n > 1 else a0
		pts.append(c + up * cos(a) * (hh + out) + side * sin(a) * (hw + out))
	return pts


# A glass eye: dark and glossy (the sculpted brow over it is the lid).
static func _eye(g: G, p: Vector3, n: Vector3, r: float) -> void:
	g.paint(EYE, G.JEWEL)
	g.ellipsoid(p, Vector3(r, r * 0.6, r * 0.85), 2, 6, _bn(n))


# A carved wing, as on a real carousel: a scalloped board of flight feathers swept up and back, a smaller board of
# coverts laid on it (carved feathers in the shader), a gilt roll along the leading edge. `out` = which side.
static func _feather_wing(g: G, root: Vector3, out: Vector3, span: float, col: Color, fin := G.ENAMEL, roll := true) -> void:
	var u := (Vector3(-0.9, 0.0, 0.0) + out * 0.38).normalized()        # back and a little out
	var v := (Vector3.UP + out * 0.32).normalized()                      # up and a little out
	var n := u.cross(v).normalized()
	if n.dot(out) < 0.0:
		n = -n
	var lead := [Vector2(0.0, 0.0), Vector2(0.06, 0.3), Vector2(0.17, 0.55), Vector2(0.34, 0.74), Vector2(0.56, 0.84), Vector2(0.82, 0.83)]
	var trail := [Vector2(0.82, 0.83), Vector2(0.74, 0.6), Vector2(0.64, 0.42), Vector2(0.51, 0.26), Vector2(0.36, 0.12), Vector2(0.2, 0.01), Vector2(0.06, -0.06)]
	for layer in 2:
		var k := 1.0 if layer == 0 else 0.6
		var outline := []
		for p: Vector2 in lead:
			outline.append(p * k)
		var mid := Vector2(0.36, 0.38) * k
		var tr: Array = trail if layer == 0 else trail.slice(1, trail.size())
		for i in tr.size() - 1:
			var a: Vector2 = tr[i] * k
			var b: Vector2 = tr[i + 1] * k
			var p := a.lerp(b, 0.5)
			outline.append(p + (p - mid).normalized() * 0.055 * k)
			outline.append(b)
		outline.remove_at(outline.size() - 1)
		var o := root + n * (0.0 if layer == 0 else span * 0.03)
		if fin == G.ENAMEL:
			g.paint(col if layer == 0 else col.darkened(0.05), G.ENAMEL, 0.0, G.PAT_FEATHER)
		else:
			g.paint(col, fin, 0.0, G.PAT_PLAIN)
		g.card(o, u * span, v * span, outline, span * 0.04 if layer == 0 else 0.0)
	if roll:
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		var edge := PackedVector3Array()
		for p: Vector2 in lead:
			edge.append(root + (u * p.x + v * p.y) * span + n * span * 0.02)
		g.tube(edge, [span * 0.032], 4)


# ---- the animals

# A carousel horse (and the zebra on the same frame), carved as a jumper: a deep chest and a big round haunch, an
# arched crested neck, a refined head with a full jowl, flared nostrils and a glass eye; muscled forearms and gaskins
# over flat, slim cannons, swollen knees, hocks and fetlocks; front legs tucked, hind legs reaching back; a carved
# mane falling down the outer side (a zebra's stands up), a flowing tail (a zebra's is a tufted switch). Tack: a
# quilted blanket under a carved saddle with stirrups, a jewelled breast collar, a bridle with jewelled rosettes and
# gilt reins. opt: winged (feathered wings), horns (small gilt horns), zebra, pat (the coat's pattern).
static func _horse(g: G, c: Array, opt: Dictionary) -> void:
	var coat: Color = c[0]
	var mane: Color = c[1]
	var saddle: Color = c[2]
	var hoof: Color = c[3]
	var pat: float = opt.get("pat", G.PAT_PLAIN)
	var zebra: bool = opt.get("zebra", false)
	g.paint(coat, G.ENAMEL, 0.0, pat)
	# ---- the body, rump to chest
	var bx := [-0.62, -0.56, -0.43, -0.2, 0.05, 0.27, 0.43, 0.52]
	var by := [0.06, 0.055, 0.03, -0.01, -0.03, -0.01, 0.02, 0.05]
	var bw := [0.06, 0.16, 0.205, 0.185, 0.19, 0.2, 0.16, 0.06]
	var bh := [0.08, 0.19, 0.235, 0.228, 0.255, 0.262, 0.215, 0.09]
	var body := []
	var secs := []
	for i in bx.size():
		body.append(Vector3(bx[i], by[i], 0))
		secs.append([Vector3(bx[i], by[i], 0), bw[i] + 0.012, bh[i] + 0.01])
	# (first guesses, tuned by eye on renders: a carved horse's muscles are bold, not lifelike)
	var muscles := [
		[Vector3(-0.43, 0.06, 0.2), 0.13, 0.04],     # the haunch
		[Vector3(-0.32, -0.14, 0.19), 0.08, 0.03],   # the stifle
		[Vector3(-0.22, -0.04, 0.2), 0.07, -0.025],  # the flank's hollow
		[Vector3(0.12, 0.0, 0.2), 0.06, -0.02],      # behind the shoulder
		[Vector3(0.28, 0.06, 0.2), 0.1, 0.035],      # the shoulder
		[Vector3(0.25, -0.18, 0.18), 0.06, 0.02],    # the elbow
		[Vector3(0.45, -0.08, 0.08), 0.07, 0.035],   # the chest
		[Vector3(0.0, -0.27, 0.0), 0.14, 0.015],     # the belly
		[Vector3(0.3, 0.26, 0.0), 0.07, 0.02],       # the withers
		[Vector3(-0.55, 0.24, 0.0), 0.05, -0.012],   # the croup's cleft
	]
	var torso := _sculpt(g, body, bw, bh, 12, muscles, 2.2, Vector3.UP, 2, 3)
	# ---- the neck, arched and crested, out of the top of the chest
	var neck_pts := [Vector3(0.28, 0.02, 0), Vector3(0.4, 0.22, 0), Vector3(0.49, 0.42, 0), Vector3(0.56, 0.57, 0), Vector3(0.61, 0.71, 0)]
	var nw := [0.15, 0.115, 0.09, 0.074, 0.062]
	var nh := [0.22, 0.17, 0.13, 0.1, 0.082]
	var neck := _sculpt(g, neck_pts, nw, nh, 10, [
			[Vector3(0.43, 0.22, 0.09), 0.08, 0.012],      # the muscle down the neck's side
			[Vector3(0.49, 0.4, 0.07), 0.04, -0.008],      # the groove along the throat
			[Vector3(0.44, 0.42, 0.0), 0.1, 0.012]], 2.1, Vector3.UP, 2, 0, [0.0, 0.012, 0.018, 0.012, 0.0], torso)
	# ---- the head: poll to muzzle, a deep round jowl, a flat brow, flared nostrils
	var hp := [Vector3(0.585, 0.75, 0), Vector3(0.655, 0.69, 0), Vector3(0.74, 0.6, 0), Vector3(0.82, 0.52, 0), Vector3(0.885, 0.455, 0), Vector3(0.912, 0.425, 0)]
	var brow := Vector3(0.7, 0.7, 0).normalized()
	g.paint(coat, G.ENAMEL, 0.0, pat)
	_sculpt(g, hp, [0.052, 0.074, 0.066, 0.054, 0.05, 0.03], [0.06, 0.1, 0.084, 0.064, 0.058, 0.034], 10, [
			[Vector3(0.665, 0.6, 0.066), 0.055, 0.014],    # the jowl
			[Vector3(0.7, 0.69, 0.056), 0.03, 0.008],      # the brow over the eye
			[Vector3(0.745, 0.62, 0.06), 0.03, 0.006],     # the cheekbone
			[Vector3(0.875, 0.48, 0.042), 0.026, 0.012],   # a nostril
			[Vector3(0.87, 0.428, 0.046), 0.022, -0.008]], # the corner of the mouth
			2.3, brow, 1, 2, [0.0, -0.03, -0.02, -0.006, 0.0, 0.0], neck)
	for sd: float in [-1.0, 1.0]:
		_eye(g, Vector3(0.705, 0.665, sd * 0.066), Vector3(0.1, 0.2, sd), 0.019)
		g.paint(Color(0.14, 0.07, 0.07), G.ENAMEL)
		g.ellipsoid(Vector3(0.896, 0.472, sd * 0.03), Vector3(0.014, 0.01, 0.009), 2, 5, Basis(Vector3.BACK, -0.8))
		# a pricked ear (a zebra's bigger and rounder)
		g.paint(coat, G.ENAMEL, 0.0, pat)
		var ez := sd * 0.036
		var ek := 1.35 if zebra else 1.0
		_sculpt(g, [Vector3(0.605, 0.765, ez), Vector3(0.59, 0.81, ez * 1.15), Vector3(0.575, 0.76 + 0.105 * ek, ez * 1.25)],
				[0.022 * ek, 0.021 * ek, 0.004], [0.014, 0.012, 0.003], 6, [], 2.0, Vector3(1, 0, 0), 1, 2)
	# ---- the mane
	var nc: Array = neck[0]
	var nu: Array = neck[1]
	var nW: Array = neck[3]
	var nH: Array = neck[4]
	if zebra:
		# a short upright mane standing along the crest, striped as the coat is
		var crest := []
		var mw := []
		var mh := []
		for i in nc.size():
			if i == 0:
				continue
			crest.append((nc[i] as Vector3) + (nu[i] as Vector3) * (float(nH[i]) + 0.018))
			mw.append(0.016)
			mh.append(0.045 if i < nc.size() - 1 else 0.03)
		g.paint(coat, G.ENAMEL, 0.0, G.PAT_ZEBRA)
		_sculpt(g, crest, mw, mh, -6, [], 2.6, Vector3(-0.7, 0.7, 0), 1, 3)
	else:
		# a carved mane: a rounded roll along the crest and overlapping locks under it. Each lock rises from under
		# the roll, lies on the outer side of the neck in an S (back, forward, back again) and rolls over at its tip;
		# round in section, thick at the root and tapering, half sunk into the neck and into its neighbours, so where
		# two meet there is a groove, not a gap. Longer at the withers, every other one a little shorter.
		g.paint(mane, G.ENAMEL)
		var cum := [0.0]
		for i in range(1, nc.size()):
			cum.append(float(cum[i - 1]) + (nc[i] as Vector3).distance_to(nc[i - 1]))
		var nl: float = cum[cum.size() - 1]
		var roll := []
		for j in 6:
			var fr := _neck_at(neck, cum, nl * lerpf(0.2, 0.97, float(j) / 5.0))
			roll.append((fr[0] as Vector3) + (fr[1] as Vector3) * (float(fr[3]) + 0.006) + Vector3.BACK * 0.012)
		_sculpt(g, roll, [0.026, 0.041, 0.041, 0.038, 0.034, 0.02], [0.022, 0.033, 0.033, 0.03, 0.026, 0.016], -8, [], 2.0,
				Vector3.UP, 1, 3)
		var nlock := 6
		for q in nlock:
			var f := float(q) / float(nlock - 1)
			var ln := (1.0 if q % 2 == 0 else 0.86) * (1.0 - 0.25 * f)
			_mane_lock(g, neck, cum, nl * lerpf(0.26, 0.93, f), ln)
		# a forelock over the brow
		_sculpt(g, [Vector3(0.6, 0.79, 0.0), Vector3(0.645, 0.765, 0.012), Vector3(0.69, 0.72, 0.022)], [0.032, 0.028, 0.006], [0.016, 0.014, 0.004],
				6, [], 2.0, brow, 1, 3)
	# ---- the tail
	if zebra:
		g.paint(coat, G.ENAMEL, 0.0, G.PAT_ZEBRA)
		_sculpt(g, [Vector3(-0.62, 0.1, 0), Vector3(-0.7, 0.04, 0.01), Vector3(-0.74, -0.08, 0.02), Vector3(-0.75, -0.2, 0.02)], [0.018, 0.016, 0.014, 0.012],
				[0.022, 0.018, 0.016, 0.014], 6, [], 2.0, Vector3(-1, 0.3, 0), 1, 1)
		g.paint(mane, G.ENAMEL, 0.0, G.PAT_HAIR)
		_sculpt(g, [Vector3(-0.75, -0.18, 0.02), Vector3(-0.76, -0.27, 0.025), Vector3(-0.74, -0.37, 0.02), Vector3(-0.71, -0.43, 0.015)],
				[0.024, 0.032, 0.026, 0.004], [0.03, 0.04, 0.032, 0.005], 6, [], 2.0, Vector3(-1, 0.3, 0), 1, 3)
	else:
		g.paint(mane, G.ENAMEL, 0.0, G.PAT_HAIR)
		_sculpt(g, [Vector3(-0.6, 0.1, 0), Vector3(-0.72, 0.07, 0.02), Vector3(-0.8, -0.07, 0.04), Vector3(-0.83, -0.27, 0.04), Vector3(-0.78, -0.44, 0.02), Vector3(-0.71, -0.53, 0.0)],
				[0.04, 0.05, 0.055, 0.05, 0.034, 0.008], [0.05, 0.07, 0.072, 0.062, 0.042, 0.008], 6, [], 2.0, Vector3(-1, 0.3, 0), 1, 3)
	# ---- the legs (a jumper's: front legs tucked, one higher; hind legs reaching back)
	var lf := [0.105, 0.078, 0.056, 0.042, 0.035, 0.03]
	var lfd := [0.14, 0.105, 0.072, 0.05, 0.044, 0.035]
	_leg(g, [Vector3(0.32, -0.05, 0.1), Vector3(0.35, -0.16, 0.106), Vector3(0.42, -0.25, 0.11), Vector3(0.5, -0.3, 0.11), Vector3(0.47, -0.47, 0.11), Vector3(0.5, -0.53, 0.11)],
			lf, lfd, coat, pat, hoof, [3, 4], 0.075, torso)
	_leg(g, [Vector3(0.3, -0.05, -0.1), Vector3(0.32, -0.18, -0.106), Vector3(0.36, -0.28, -0.11), Vector3(0.42, -0.36, -0.11), Vector3(0.39, -0.55, -0.11), Vector3(0.42, -0.61, -0.11)],
			lf, lfd, coat, pat, hoof, [3, 4], 0.075, torso)
	var lh := [0.13, 0.095, 0.062, 0.042, 0.035, 0.03]
	var lhd := [0.18, 0.13, 0.085, 0.06, 0.045, 0.035]
	_leg(g, [Vector3(-0.4, -0.04, 0.1), Vector3(-0.31, -0.19, 0.104), Vector3(-0.38, -0.27, 0.108), Vector3(-0.49, -0.34, 0.11), Vector3(-0.59, -0.52, 0.11), Vector3(-0.63, -0.58, 0.11)],
			lh, lhd, coat, pat, hoof, [3, 4], 0.075, torso)
	_leg(g, [Vector3(-0.4, -0.04, -0.1), Vector3(-0.3, -0.21, -0.104), Vector3(-0.36, -0.3, -0.108), Vector3(-0.45, -0.38, -0.11), Vector3(-0.51, -0.58, -0.11), Vector3(-0.54, -0.645, -0.11)],
			lh, lhd, coat, pat, hoof, [3, 4], 0.075, torso)
	# ---- tack: a quilted blanket under a carved saddle, a jewelled breast collar, a bridle and gilt reins
	var top := _blanket(g, secs, 2.2, -0.28, 0.17, func(t: float) -> float: return lerpf(1.45, 1.95, sin(PI * t)), 0.022, c[5], -0.06)
	_saddle(g, -0.06, top, 0.16, saddle, 0.22)
	var bc := _round(Vector3(0.31, 0.0, 0), Vector3.BACK, Vector3(1.0, 0.15, 0).normalized(), 0.2, 0.21, -1.45, 1.45, 9, 0.012)
	var strap := PackedVector3Array()
	strap.append(Vector3(0.16, 0.15, -0.17))
	strap.append_array(bc)
	strap.append(Vector3(0.16, 0.15, 0.17))
	g.paint(saddle, G.ENAMEL)
	g.tube(strap, [0.015], 3)
	for k in [4]:
		var q: Vector3 = bc[k]
		_gem(g, q + (q - Vector3(0.31, 0.0, 0)).normalized() * 0.014, q - Vector3(0.31, 0.0, 0), 0.02, c[6])
	var nose := Vector3(0.85, 0.48, 0)
	var ring := _round(nose, Vector3.BACK, brow, 0.056, 0.064, 0.0, TAU * 6.0 / 7.0, 7, 0.006)
	g.paint(saddle, G.ENAMEL)
	g.tube(ring, [0.009], 3, true)
	for sd: float in [-1.0, 1.0]:
		var cheek := nose + Vector3.BACK * sd * 0.062
		var behind := Vector3(0.6, 0.76, sd * 0.05)
		g.paint(saddle, G.ENAMEL)
		g.tube(PackedVector3Array([cheek, cheek.lerp(behind, 0.5) + Vector3.BACK * sd * 0.022, behind]), [0.008], 3, false, false)
		_gem(g, cheek.lerp(behind, 0.5) + Vector3.BACK * sd * 0.03, Vector3.BACK * sd, 0.015, c[6])
		g.paint(GOLD, G.BRASS)
		g.tube(G.spline([cheek - Vector3(0.01, 0.01, 0), Vector3(0.62, 0.33, sd * 0.15), Vector3(0.13, top + 0.06, sd * 0.07)], 2), [0.007], 3, false, false)
	if opt.get("horns", false):
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
		for sd: float in [-1.0, 1.0]:
			g.tube(G.spline([Vector3(0.63, 0.77, sd * 0.04), Vector3(0.62, 0.83, sd * 0.06), Vector3(0.57, 0.87, sd * 0.07), Vector3(0.53, 0.86, sd * 0.07)], 2),
					G.spline_radii([0.017, 0.013, 0.008, 0.002], 2), 5)
	_pole_collars(g, top + 0.045, -0.26)
	if opt.get("winged", false):
		for sd: float in [-1.0, 1.0]:
			_feather_wing(g, Vector3(0.18, top - 0.03, sd * 0.17), Vector3(0, 0, sd), 0.62, c[4])


# A sea horse, as the carousels carve them (the map builder's photo, as a reference for its spirit only): a horse's
# head and chest with a dragonish open mouth and fins for ears, a fin crest down the neck, front legs ending in
# webbed fins; behind the saddle the body runs into a scaled fish's tail that coils down and round under itself to a
# forked tail fin, a great ribbed fin rising behind the saddle and little fins along the coil. Pearly scales and fins.
# The neck's section at `d` metres along its middle (`cum`: the running length at each centre):
# [centre, up, half width (z), half height (up), along (toward the head)].
static func _neck_at(neck: Array, cum: Array, d: float) -> Array:
	var nc: Array = neck[0]
	var n := nc.size()
	var i := 0
	while i < n - 2 and float(cum[i + 1]) < d:
		i += 1
	var k := clampf((d - float(cum[i])) / maxf(float(cum[i + 1]) - float(cum[i]), 0.0001), 0.0, 1.0)
	var c := (nc[i] as Vector3).lerp(nc[i + 1], k)
	var u := (neck[1][i] as Vector3).lerp(neck[1][i + 1], k).normalized()
	var w := lerpf(float(neck[3][i]), float(neck[3][i + 1]), k)
	var h := lerpf(float(neck[4][i]), float(neck[4][i + 1]), k)
	var t := ((nc[i + 1] as Vector3) - (nc[i] as Vector3)).normalized()
	return [c, u, w, h, t]


# One carved lock of the mane (see _horse): rooted `d0` along the neck, `ln` its length (1 the longest).
static func _mane_lock(g: G, neck: Array, cum: Array, d0: float, ln: float) -> void:
	# (first guesses, tuned by eye on renders: about 20 cm of lock, rolling over in a 4 cm curl)
	var len_l := 0.14 * ln
	var hw := [0.05, 0.08, 0.08, 0.068, 0.052, 0.04, 0.031, 0.022, 0.011]
	var hh := [0.026, 0.038, 0.037, 0.031, 0.025, 0.02, 0.017, 0.014, 0.008]
	var pts := []
	var nrm := Vector3.BACK
	var up0 := Vector3.UP
	var ph1 := -0.15 - 0.4 * ln
	for j in 5:
		var s := float(j) / 4.0
		var ph := lerpf(1.3, ph1, pow(s, 0.85))
		var back := len_l * (0.5 * s + 0.15 * sin(TAU * s))
		var fr := _neck_at(neck, cum, d0 - back)
		var c: Vector3 = fr[0]
		var u: Vector3 = fr[1]
		var w: float = fr[2]
		var h: float = fr[3]
		nrm = (u * sin(ph) / h + Vector3.BACK * cos(ph) / w).normalized()
		if j == 0:
			up0 = nrm
		# half sunk: the neck and its neighbours swallow the lock's inner half
		pts.append(c + u * h * sin(ph) + Vector3.BACK * w * cos(ph) + nrm * float(hh[j]) * (0.25 if j == 0 else 0.55))
	# the tip rolls over: on down, out from the neck and back up over itself, round a curl r across
	var e: Vector3 = pts[4]
	var td := (e - (pts[3] as Vector3)).normalized()
	var r := 0.021 * lerpf(0.85, 1.0, ln)
	for deg: float in [70.0, 140.0, 210.0, 280.0]:
		var th := deg_to_rad(deg)
		pts.append(e + nrm * r + (-nrm * cos(th) + td * sin(th)) * r)
	# (its root is under the crest's roll: only the tip is closed)
	_sculpt(g, pts, hw, hh, -8, [], 2.0, up0, 1, 2)


static func _seahorse(g: G, c: Array) -> void:
	var coat: Color = c[0]
	var fin: Color = c[1]
	var pat := G.PAT_PEARL
	g.paint(coat, G.ENAMEL, 0.0, pat)
	# the body: chest to the saddle, then on into the tail: back, down and forward in a big coil under itself (one loft;
	# the coil stays behind the pole)
	var path := [Vector3(0.54, 0.08, 0), Vector3(0.44, 0.05, 0), Vector3(0.28, 0.01, 0), Vector3(0.1, -0.01, 0), Vector3(-0.1, 0.0, 0),
			Vector3(-0.32, 0.0, 0), Vector3(-0.55, -0.04, 0.0), Vector3(-0.74, -0.12, 0.005), Vector3(-0.86, -0.28, 0.01), Vector3(-0.86, -0.48, 0.02),
			Vector3(-0.76, -0.64, 0.03), Vector3(-0.58, -0.72, 0.04), Vector3(-0.4, -0.68, 0.05), Vector3(-0.29, -0.55, 0.06), Vector3(-0.29, -0.42, 0.065),
			Vector3(-0.37, -0.35, 0.07), Vector3(-0.46, -0.37, 0.075), Vector3(-0.5, -0.44, 0.08)]
	var w := [0.06, 0.15, 0.19, 0.19, 0.182, 0.168, 0.15, 0.135, 0.12, 0.11, 0.1, 0.09, 0.078, 0.065, 0.052, 0.04, 0.027, 0.01]
	var h := [0.08, 0.18, 0.228, 0.234, 0.226, 0.205, 0.18, 0.16, 0.14, 0.125, 0.112, 0.1, 0.085, 0.07, 0.056, 0.043, 0.03, 0.01]
	var body := _sculpt(g, path, w, h, 12, [
			[Vector3(0.27, 0.06, 0.19), 0.1, 0.03],     # the shoulder
			[Vector3(0.42, -0.09, 0.09), 0.07, 0.03],   # the chest
			[Vector3(0.12, 0.0, 0.19), 0.06, -0.018],   # behind the shoulder
			[Vector3(0.3, 0.24, 0.0), 0.07, 0.018]],    # the withers
			2.1, Vector3(0, 1, 0.0), 1, 3)
	var secs := []
	for i in 7:
		secs.append([path[6 - i], float(w[6 - i]) + 0.012, float(h[6 - i]) + 0.01])
	# the neck rising straight up, the head held level, looking ahead
	var neck := _sculpt(g, [Vector3(0.3, 0.05, 0), Vector3(0.42, 0.26, 0), Vector3(0.5, 0.46, 0), Vector3(0.535, 0.63, 0), Vector3(0.545, 0.76, 0)],
			[0.13, 0.105, 0.088, 0.074, 0.064], [0.18, 0.15, 0.12, 0.1, 0.088], 10, [[Vector3(0.44, 0.26, 0.09), 0.08, 0.016]], 2.1,
			Vector3(-0.6, 0.8, 0), 2, 0, [0.0, 0.012, 0.018, 0.012, 0.0], body)
	var brow := Vector3(0.25, 1.0, 0).normalized()
	_sculpt(g, [Vector3(0.5, 0.82, 0), Vector3(0.58, 0.83, 0), Vector3(0.67, 0.8, 0), Vector3(0.76, 0.765, 0), Vector3(0.82, 0.745, 0), Vector3(0.845, 0.735, 0)],
			[0.05, 0.075, 0.066, 0.054, 0.045, 0.025], [0.06, 0.085, 0.07, 0.05, 0.04, 0.025], 10, [
			[Vector3(0.6, 0.77, 0.07), 0.05, 0.014],     # the jowl
			[Vector3(0.62, 0.86, 0.055), 0.03, 0.012],   # the brow
			[Vector3(0.81, 0.77, 0.03), 0.022, 0.01]],   # a nostril
			2.3, brow, 1, 3, [], neck)
	# the lower jaw dropped open, a red mouth, little teeth
	_sculpt(g, [Vector3(0.6, 0.76, 0), Vector3(0.68, 0.71, 0), Vector3(0.76, 0.68, 0), Vector3(0.8, 0.67, 0)], [0.05, 0.045, 0.034, 0.016],
			[0.026, 0.022, 0.018, 0.01], 10, [], 2.2, Vector3(0.3, 0.95, 0), 1, 2)
	g.paint(Color(0.62, 0.08, 0.14), G.ENAMEL)
	g.ellipsoid(Vector3(0.72, 0.725, 0), Vector3(0.08, 0.016, 0.036), 2, 8, Basis(Vector3.BACK, -0.35))
	g.paint(IVORY, G.ENAMEL)
	for sd: float in [-1.0, 1.0]:
		for k in 2:
			var tp := Vector3(0.8 - 0.06 * k, 0.74 + 0.015 * k, sd * (0.028 + 0.008 * k))
			g.tube(PackedVector3Array([tp, tp + Vector3(0.004, -0.028, 0)]), [0.007, 0.001], 4)
	for sd: float in [-1.0, 1.0]:
		_eye(g, Vector3(0.63, 0.85, sd * 0.058), Vector3(0.1, 0.3, sd), 0.02)
		g.paint(Color(0.08, 0.05, 0.06), G.ENAMEL)
		g.ellipsoid(Vector3(0.835, 0.765, sd * 0.02), Vector3(0.01, 0.008, 0.007), 2, 5)
		# a fin for an ear, swept back
		g.paint(fin, G.ENAMEL, 0.0, G.PAT_FIN)
		g.card(Vector3(0.53, 0.88, sd * 0.045), Vector3(-0.8, 0.45, sd * 0.3).normalized(), Vector3(0.2, 0.95, sd * 0.25).normalized(),
				[Vector2(0.0, 0.0), Vector2(0.06, -0.02), Vector2(0.13, 0.02), Vector2(0.1, 0.05), Vector2(0.15, 0.08), Vector2(0.08, 0.09), Vector2(0.09, 0.13), Vector2(0.0, 0.05)], 0.012)
	# the fin crest down the neck: jagged fins laid along the outer side of the crest, pink to violet
	var nc: Array = neck[0]
	var nu: Array = neck[1]
	var nH: Array = neck[4]
	var nW: Array = neck[3]
	var spike := [Vector2(0.0, 0.0), Vector2(0.05, -0.01), Vector2(0.11, 0.03), Vector2(0.08, 0.06), Vector2(0.15, 0.1), Vector2(0.06, 0.1), Vector2(0.05, 0.13), Vector2(-0.01, 0.06)]
	g.paint(fin, G.ENAMEL, 0.0, G.PAT_FIN)
	for i in range(1, nc.size() - 1, 1):
		var at: Vector3 = (nc[i] as Vector3) + (nu[i] as Vector3) * (float(nH[i]) * 0.7) + Vector3(0, 0, float(nW[i]) * 0.55)
		var tdir := ((nc[mini(i + 1, nc.size() - 1)] as Vector3) - (nc[i - 1] as Vector3)).normalized()
		var outv: Vector3 = ((nu[i] as Vector3) * 0.8 + Vector3(0, 0, 0.6)).normalized()
		var k := 0.75 + 0.35 * sin(float(i) * 1.3)
		g.card(at, (-tdir * 0.9 + outv * 0.2).normalized() * k * 1.4, outv * k * 1.4, spike, 0.016)
	# the front legs, prancing, each ending in a webbed fin
	var lf := [0.1, 0.075, 0.055, 0.042, 0.036]
	var lfd := [0.13, 0.095, 0.068, 0.05, 0.042]
	var legs := [[Vector3(0.33, -0.06, 0.1), Vector3(0.42, -0.2, 0.11), Vector3(0.56, -0.22, 0.115), Vector3(0.7, -0.2, 0.115), Vector3(0.76, -0.19, 0.115)],
			[Vector3(0.3, -0.06, -0.1), Vector3(0.38, -0.24, -0.11), Vector3(0.52, -0.3, -0.115), Vector3(0.64, -0.34, -0.115), Vector3(0.69, -0.35, -0.115)]]
	for lg: Array in legs:
		_leg(g, lg, lf, lfd, coat, pat, coat, [2], 0.0, body)
		var e: Vector3 = lg[4]
		var dv := (e - (lg[3] as Vector3)).normalized()
		g.paint(fin, G.ENAMEL, 0.0, G.PAT_FIN)
		var side := Vector3.BACK
		var fu := dv.cross(side).normalized() * -1.0
		g.card(e - dv * 0.03, dv, fu, [Vector2(0.0, 0.0), Vector2(0.06, -0.07), Vector2(0.1, -0.05), Vector2(0.11, 0.0), Vector2(0.1, 0.05), Vector2(0.06, 0.07)], 0.014)
	# the great fin behind the saddle (both sides), the forked tail fin, little fins along the coil
	var bf := [Vector2(0.0, 0.0), Vector2(0.08, 0.16), Vector2(0.16, 0.36), Vector2(0.3, 0.52), Vector2(0.5, 0.62), Vector2(0.46, 0.48),
			Vector2(0.56, 0.44), Vector2(0.44, 0.32), Vector2(0.52, 0.24), Vector2(0.38, 0.16), Vector2(0.42, 0.06), Vector2(0.26, 0.04), Vector2(0.18, -0.06)]
	for sd: float in [-1.0, 1.0]:
		var root := Vector3(-0.3, 0.13, sd * 0.15)
		var u := Vector3(-0.85, 0.0, sd * 0.38).normalized()
		var v := Vector3(0.0, 1.0, sd * 0.25).normalized()
		g.card(root, u * 0.62, v * 0.62, bf, 0.02)
	var bc: Array = body[0]
	var tail_end: Vector3 = bc[bc.size() - 1]
	var tail_dir := (tail_end - (bc[bc.size() - 3] as Vector3)).normalized()
	var tu := tail_dir
	var tv := tail_dir.cross(Vector3.BACK).normalized()
	var tf := [Vector2(-0.02, 0.0), Vector2(0.06, 0.08), Vector2(0.17, 0.17), Vector2(0.13, 0.06), Vector2(0.2, 0.0), Vector2(0.13, -0.06),
			Vector2(0.17, -0.17), Vector2(0.06, -0.08)]
	g.card(tail_end - tail_dir * 0.02, tu, tv, tf, 0.02)
	for i in [8, 10, 12]:
		var p: Vector3 = bc[i]
		var p2: Vector3 = bc[i + 1]
		var td := (p2 - p).normalized()
		var outv := td.cross(Vector3.BACK).normalized()
		if outv.dot(p - Vector3(-0.57, -0.45, p.z)) < 0.0:
			outv = -outv
		g.card(p + outv * float(h[i]) * 0.8, -td * 0.7, outv * 0.7, [Vector2(0.0, 0.0), Vector2(0.06, 0.05), Vector2(0.14, 0.09), Vector2(0.1, 0.04), Vector2(0.14, 0.0), Vector2(0.04, -0.02)], 0.012)
	# tack: a blanket, a carved saddle, a jewelled breast collar and bridle
	var top := _blanket(g, secs, 2.1, -0.26, 0.15, func(t: float) -> float: return lerpf(1.45, 1.9, sin(PI * t)), 0.022, c[5], -0.06)
	_saddle(g, -0.06, top, 0.15, c[2], 0.0)
	var cr := _round(Vector3(0.36, 0.12, 0), Vector3.BACK, Vector3(-0.6, 0.8, 0).normalized(), 0.155, 0.17, PI - 2.0, PI + 2.0, 9, 0.012)
	g.paint(c[2], G.ENAMEL)
	g.tube(cr, [0.016], 4)
	for k in [4]:
		var q: Vector3 = cr[k]
		_gem(g, q, q - Vector3(0.36, 0.12, 0), 0.02, c[6])
	g.paint(c[2], G.ENAMEL)
	g.tube(_round(Vector3(0.76, 0.765, 0), Vector3.BACK, brow, 0.055, 0.05, -1.4, 1.4, 6, 0.006), [0.008], 3, false, false)
	_pole_collars(g, top + 0.045, -0.255)


# The elephant, after the map builder's photo of a real carousel's (its spirit only: built our own): grey and
# glossy, rearing a little, head high, the trunk raised straight up and curling back over the brow, mouth open under
# it, short ivory tusks, ears laid back flat against the head; a front leg lifted and bent; a pink quilted blanket
# edged in gilt hung with coloured tassels, a mint saddle cloth on it, a carved saddle, a jewelled girth strap down
# its side and a jewelled band round its neck.
static func _elephant(g: G, c: Array) -> void:
	var coat: Color = c[0]
	g.paint(coat, G.ENAMEL, 0.0, G.PAT_PLAIN)
	var bx := [-0.56, -0.52, -0.44, -0.3, -0.12, 0.06, 0.22, 0.34, 0.42, 0.47]
	var by := [-0.05, -0.05, -0.04, -0.03, -0.0, 0.03, 0.07, 0.11, 0.14, 0.16]
	var bw := [0.05, 0.17, 0.235, 0.265, 0.27, 0.27, 0.262, 0.235, 0.18, 0.08]
	var bh := [0.07, 0.22, 0.29, 0.325, 0.335, 0.335, 0.325, 0.295, 0.235, 0.1]
	var body := []
	var secs := []
	for i in bx.size():
		body.append(Vector3(bx[i], by[i], 0))
		secs.append([Vector3(bx[i], by[i], 0), bw[i] + 0.012, bh[i] + 0.01])
	var torso := _sculpt(g, body, bw, bh, 16, [
			[Vector3(-0.38, 0.0, 0.25), 0.16, 0.02],      # the haunch
			[Vector3(0.25, 0.04, 0.25), 0.14, 0.022],     # the shoulder
			[Vector3(-0.1, -0.02, 0.27), 0.08, -0.01],    # the flank
			[Vector3(0.0, -0.3, 0.0), 0.2, 0.02],         # the belly
			[Vector3(-0.2, 0.31, 0.0), 0.12, 0.012],      # the back's rise
			[Vector3(0.36, 0.38, 0.0), 0.1, 0.02]],       # the shoulders' hump
			2.15, Vector3.UP, 1, 3)
	# the head: a great dome raised high on a short neck, the brow's two bosses, the trunk's root low in front
	g.paint(coat, G.ENAMEL, 0.0, G.PAT_PLAIN)
	var head := _sculpt(g, [Vector3(0.3, 0.2, 0), Vector3(0.42, 0.3, 0), Vector3(0.53, 0.4, 0), Vector3(0.61, 0.45, 0), Vector3(0.66, 0.44, 0)],
			[0.17, 0.18, 0.17, 0.13, 0.07], [0.2, 0.22, 0.2, 0.15, 0.08], 18, [
			[Vector3(0.57, 0.56, 0.06), 0.07, 0.018],      # the brow's bosses
			[Vector3(0.5, 0.38, 0.17), 0.06, -0.012],      # the temple's hollow
			[Vector3(0.58, 0.32, 0.11), 0.06, 0.012]],     # the cheek
			2.2, Vector3(-0.5, 1, 0), 2, 3, [0.0, 0.02, 0.03, 0.01, -0.02], torso)
	g.paint(coat, G.ENAMEL, 0.0, G.PAT_WRINKLE)
	# the trunk: out of the face, straight up, curling back over the brow at its tip
	var trunk := [Vector3(0.64, 0.36, 0), Vector3(0.71, 0.45, 0), Vector3(0.75, 0.6, 0), Vector3(0.75, 0.76, 0), Vector3(0.71, 0.88, 0),
			Vector3(0.64, 0.93, 0), Vector3(0.58, 0.9, 0), Vector3(0.57, 0.84, 0), Vector3(0.6, 0.81, 0)]
	_sculpt(g, trunk, [0.085, 0.07, 0.058, 0.05, 0.043, 0.037, 0.031, 0.026, 0.02], [0.09, 0.072, 0.06, 0.052, 0.045, 0.038, 0.032, 0.027, 0.02],
			8, [], 2.0, Vector3.BACK, 2, 2, [], head)
	g.paint(coat.darkened(0.4), G.ENAMEL)
	g.ellipsoid(Vector3(0.6, 0.808, 0), Vector3(0.016, 0.018, 0.016), 2, 6)
	# the mouth open under it (pink, a lower lip), the tusks either side
	g.paint(Color(0.86, 0.48, 0.55), G.ENAMEL)
	g.ellipsoid(Vector3(0.63, 0.26, 0), Vector3(0.06, 0.04, 0.06), 3, 8, Basis(Vector3.BACK, 0.3))
	g.paint(coat, G.ENAMEL, 0.0, G.PAT_PLAIN)
	_sculpt(g, [Vector3(0.56, 0.22, 0), Vector3(0.63, 0.2, 0), Vector3(0.67, 0.22, 0)], [0.07, 0.06, 0.03], [0.03, 0.026, 0.015], 8, [], 2.0, Vector3.UP, 1, 2)
	for sd: float in [-1.0, 1.0]:
		g.paint(IVORY, G.ENAMEL)
		_sculpt(g, [Vector3(0.62, 0.31, sd * 0.08), Vector3(0.7, 0.32, sd * 0.1), Vector3(0.77, 0.37, sd * 0.1), Vector3(0.8, 0.42, sd * 0.09)],
				[0.026, 0.022, 0.016, 0.004], [0.026, 0.022, 0.016, 0.004], 7, [], 2.0, Vector3.UP, 1, 2)
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		var keep := g.xf
		g.xf = keep * Transform3D(_bn(Vector3(0.9, 0.2, 0.0)), Vector3(0.7, 0.322, sd * 0.1))
		g.torus(0.026, 0.009, 0.0, 8, 3)
		g.xf = keep
		_eye(g, Vector3(0.585, 0.46, sd * 0.148), Vector3(0.35, 0.15, sd), 0.02)
		# an ear laid back flat on the side of the head, its edge rolled
		var ear := []
		for i in 12:
			var a := deg_to_rad(110.0) - deg_to_rad(250.0) * float(i) / 11.0
			ear.append(Vector2(-0.02 + cos(a) * 0.15, 0.02 + sin(a) * 0.16 - 0.03 * maxf(0.0, -sin(a))))
		ear.append(Vector2(0.06, 0.0))
		g.paint(coat, G.ENAMEL, 0.0, G.PAT_PLAIN)
		var eo := Vector3(0.43, 0.36, sd * 0.235)
		var eu := Vector3(-0.97, 0.0, sd * 0.25).normalized()
		g.card(eo, eu, Vector3.UP, ear, 0.03)
		# its edge rolled over, a shade darker
		var rim := PackedVector3Array()
		for i in range(0, 12, 1):
			var q: Vector2 = ear[i]
			rim.append(eo + eu * q.x + Vector3.UP * q.y + Vector3.BACK * sd * 0.012)
		g.paint(coat.darkened(0.12), G.ENAMEL)
		g.tube(rim, [0.016], 3, false, false)
	# the legs: thick columns, knees and ankles swollen; the outer front leg lifted and bent; ivory toenails
	var lw := [0.15, 0.14, 0.125, 0.118, 0.128]
	var legs := [
		[Vector3(0.24, -0.05, 0.16), Vector3(0.3, -0.24, 0.165), Vector3(0.43, -0.32, 0.17), Vector3(0.44, -0.44, 0.17), Vector3(0.43, -0.5, 0.17)],
		[Vector3(0.2, -0.05, -0.16), Vector3(0.21, -0.27, -0.165), Vector3(0.22, -0.45, -0.17), Vector3(0.22, -0.6, -0.17), Vector3(0.22, -0.67, -0.17)],
		[Vector3(-0.32, -0.05, 0.165), Vector3(-0.34, -0.27, 0.17), Vector3(-0.37, -0.45, 0.17), Vector3(-0.38, -0.59, 0.17), Vector3(-0.38, -0.66, 0.17)],
		[Vector3(-0.32, -0.05, -0.165), Vector3(-0.33, -0.27, -0.17), Vector3(-0.35, -0.45, -0.17), Vector3(-0.35, -0.59, -0.17), Vector3(-0.35, -0.66, -0.17)],
	]
	for lg: Array in legs:
		_leg(g, lg, lw, [0.165, 0.15, 0.132, 0.124, 0.134], coat, G.PAT_PLAIN, coat.darkened(0.1), [2], 0.0, torso)
		var foot: Vector3 = lg[4]
		var fwd := (foot - (lg[3] as Vector3)).normalized()
		var fx := (Vector3(1, 0, 0) - fwd * fwd.x).normalized()
		g.paint(IVORY, G.ENAMEL)
		for q in 3:
			var a := (float(q) - 1.0) * 0.55
			g.ellipsoid(foot + fwd * 0.015 + fx * cos(a) * 0.1 + Vector3.BACK * sin(a) * 0.1, Vector3(0.026, 0.022, 0.024), 2, 4)
	# a little tail with a carved tuft
	g.paint(coat, G.ENAMEL)
	g.tube(PackedVector3Array([Vector3(-0.55, -0.02, 0), Vector3(-0.62, -0.1, 0.01), Vector3(-0.64, -0.22, 0.02)]), [0.022, 0.016, 0.012], 5, false, false)
	g.paint(c[1], G.ENAMEL, 0.0, G.PAT_HAIR)
	g.tube(PackedVector3Array([Vector3(-0.64, -0.21, 0.02), Vector3(-0.645, -0.28, 0.025), Vector3(-0.64, -0.33, 0.02)]), [0.02, 0.027, 0.003], 5)
	# the pink quilted blanket with coloured tassels, the mint saddle cloth over it, the saddle
	var drop := func(t: float) -> float: return lerpf(1.5, 1.75, sin(PI * t))
	_blanket(g, secs, 2.15, -0.32, 0.25, drop, 0.024, c[5], -0.05, 4, TASSELS, 7, 9)
	var top := _blanket(g, secs, 2.15, -0.22, 0.12, func(t: float) -> float: return lerpf(0.75, 0.9, sin(PI * t)), 0.04, c[4], -0.05, 0, TASSELS, 5, 7, G.PAT_PLAIN)
	_saddle(g, -0.05, top, 0.17, c[2], 0.0)
	# the jewelled girth strap down the outer side, the band round the neck
	var gs := []
	for i in 6:
		var a := float(i) / 5.0 * 1.55
		var sec := _sec_at(secs, 0.06)
		gs.append(Vector3(0.06, float(sec[0]) + cos(a) * (float(sec[2]) + 0.03), sin(a) * (float(sec[1]) + 0.03)))
	g.paint(Color(0.62, 0.12, 0.1), G.ENAMEL)
	g.tube(PackedVector3Array(gs), [0.026], 4, false, true)
	for i in [1, 3]:
		var q: Vector3 = gs[i]
		_gem(g, q + (q - Vector3(0.06, 0.03, 0)).normalized() * 0.022, q - Vector3(0.06, 0.03, 0), 0.016, c[6])
	var band := _round(Vector3(0.38, 0.17, 0), Vector3.BACK, Vector3(-0.5, 0.87, 0).normalized(), 0.2, 0.25, 0.0, TAU * 11.0 / 12.0, 12, 0.012)
	g.paint(Color(0.28, 0.52, 0.95), G.ENAMEL)
	g.tube(band, [0.03], 4, true)
	g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
	for e: float in [0.028]:
		var edge := PackedVector3Array()
		for q: Vector3 in band:
			edge.append(q + Vector3(0.87, 0.5, 0) * e)
		g.tube(edge, [0.008], 3, true)
	for k in [1, 3, 5]:
		var q: Vector3 = band[k]
		_gem(g, q + (q - Vector3(0.38, 0.17, 0)).normalized() * 0.028, q - Vector3(0.38, 0.17, 0), 0.017, TASSELS[k % 4])
	_pole_collars(g, top + 0.045, -0.31)


# A sleigh (origin on the deck, facing +x; the riders sit facing forward): two carved side boards shaped as a
# sleigh's (low in front, rising to a high scrolled back, the front sweeping up into a big gilt volute), each painted
# with a carved and gilded flourish round a painted medallion (ORN_SLEIGH), gilt-roped along every edge; gilt runners
# curling up at the front; a quilted seat and a padded back, a shell crest over the back with a stone in it; a swan's
# neck rising from the front of the cream one, a gilt flame from the red one's.
static func _sleigh(g: G, c: Array, swan: bool) -> void:
	var body: Color = c[0]
	var cushion: Color = c[2]
	var half := 0.4
	g.paint(body, G.ENAMEL)
	g.box(Transform3D(Basis(), Vector3(-0.02, 0.13, 0)), Vector3(1.22, 0.08, half * 2.0 - 0.06))
	g.box(Transform3D(Basis(), Vector3(-0.27, 0.27, 0)), Vector3(0.42, 0.2, half * 2.0 - 0.06))
	g.box(Transform3D(Basis(Vector3.BACK, 0.16), Vector3(-0.56, 0.62, 0)), Vector3(0.07, 0.8, half * 2.0 - 0.06))
	g.box(Transform3D(Basis(), Vector3(0.48, 0.32, 0)), Vector3(0.07, 0.36, half * 2.0 - 0.06))
	g.paint(cushion, G.ENAMEL)
	g.ellipsoid(Vector3(-0.27, 0.39, 0), Vector3(0.22, 0.05, half - 0.05), 3, 10)
	var back := Basis(Vector3.BACK, 0.16)
	g.box(Transform3D(back, Vector3(-0.505, 0.66, 0)), Vector3(0.05, 0.5, half * 2.0 - 0.14))
	# gilt buttons tufting the padded back
	g.paint(GOLD, G.BRASS)
	for bi in 6:
		var bp := Vector3(0.027, -0.12 + 0.22 * floorf(float(bi) / 3.0), (float(bi % 3) - 1.0) * 0.2)
		g.ellipsoid(Vector3(-0.505, 0.66, 0) + back * bp, Vector3(0.012, 0.016, 0.016), 2, 4)
	# the side boards: a sleigh's outline (x forward, y up), thick, painted; the carving laid on them
	var outline := [Vector2(-0.64, 0.08), Vector2(0.5, 0.08), Vector2(0.62, 0.14), Vector2(0.66, 0.26), Vector2(0.62, 0.4), Vector2(0.52, 0.46),
			Vector2(0.4, 0.44), Vector2(0.2, 0.5), Vector2(0.0, 0.58), Vector2(-0.2, 0.7), Vector2(-0.38, 0.86), Vector2(-0.5, 1.02),
			Vector2(-0.58, 1.12), Vector2(-0.7, 1.12), Vector2(-0.72, 0.98), Vector2(-0.68, 0.7), Vector2(-0.7, 0.4), Vector2(-0.68, 0.2)]
	for sd: float in [-1.0, 1.0]:
		var z := sd * half
		g.paint(body, G.ENAMEL)
		g.card(Vector3(0, 0, z), Vector3.RIGHT, Vector3.UP, outline, 0.045)
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
		var rim := PackedVector3Array()
		for p: Vector2 in outline:
			rim.append(Vector3(p.x, p.y, z + sd * 0.026))
		g.tube(rim, [0.016], 4, true)
		# a beaded gilt line carved round inside it, 5 cm in
		var inner := PackedVector3Array()
		var no := outline.size()
		for k in no:
			var p0: Vector2 = outline[(k - 1 + no) % no]
			var p1: Vector2 = outline[k]
			var p2: Vector2 = outline[(k + 1) % no]
			var e0 := (p1 - p0).normalized()
			var e1 := (p2 - p1).normalized()
			var mn := (Vector2(-e0.y, e0.x) + Vector2(-e1.y, e1.x)).normalized()
			var q := p1 + mn * 0.05 / maxf(0.5, mn.dot(Vector2(-e1.y, e1.x)))
			inner.append(Vector3(q.x, q.y, z + sd * 0.026))
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		g.tube(inner, [0.009], 3, true)
		# the carved flourish and medallion (ORN_SLEIGH), in the board's colour, just proud of it
		g.paint(body, G.ORNATE, 0.0, G.ORN_SLEIGH)
		var mc := Vector3(-0.08, 0.36, z + sd * 0.025)
		var hx := 0.62
		var hy := 0.25
		g.quad_uv(mc + Vector3(-hx, -hy, 0), mc + Vector3(hx, -hy, 0), mc + Vector3(hx, hy, 0), mc + Vector3(-hx, hy, 0), Vector3(0, 0, sd),
				Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy))
		# the volute at the front: a gilt scroll rolling in on itself
		var vol := []
		var vr := []
		for i in 13:
			var t := float(i) / 12.0
			var a := PI * 0.1 + t * PI * 2.1
			var r := 0.13 * (1.0 - 0.72 * t)
			vol.append(Vector3(0.55 + cos(a) * r, 0.33 + sin(a) * r, z + sd * 0.04))
			vr.append(lerpf(0.032, 0.012, t))
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
		g.tube(PackedVector3Array(vol), vr, 5)
		# a C-scroll at the back's top
		var cs := []
		for i in 9:
			var t := float(i) / 8.0
			var a := -PI * 0.4 + t * PI * 1.6
			var r := 0.085 * (1.0 - 0.55 * t)
			cs.append(Vector3(-0.62 + cos(a) * r, 1.02 + sin(a) * r, z + sd * 0.04))
		g.tube(PackedVector3Array(cs), [0.022, 0.012], 4)
		# a gilt acanthus leaf climbing the high back
		g.paint(GOLD, G.BRASS)
		var leaf := [Vector2(-0.62, 0.55), Vector2(-0.55, 0.6), Vector2(-0.5, 0.68), Vector2(-0.47, 0.76), Vector2(-0.5, 0.78), Vector2(-0.46, 0.86),
				Vector2(-0.5, 0.88), Vector2(-0.48, 0.95), Vector2(-0.55, 0.92), Vector2(-0.58, 0.84), Vector2(-0.6, 0.86), Vector2(-0.63, 0.76),
				Vector2(-0.66, 0.72), Vector2(-0.65, 0.62)]
		g.card(Vector3(0, 0, z + sd * 0.028), Vector3.RIGHT, Vector3.UP, leaf, 0.012)
		# the runner: along under the board, curling up and over at the front
		var run := [Vector3(-0.66, 0.0, z), Vector3(-0.3, -0.01, z), Vector3(0.3, -0.01, z), Vector3(0.62, 0.03, z), Vector3(0.8, 0.14, z),
				Vector3(0.84, 0.28, z), Vector3(0.78, 0.36, z), Vector3(0.7, 0.32, z), Vector3(0.71, 0.25, z)]
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		g.tube(G.spline(run, 2), [0.02], 4)
		for x: float in [-0.45, 0.35]:
			g.paint(GOLD, G.BRASS)
			g.tube(PackedVector3Array([Vector3(x, 0.0, z), Vector3(x + 0.04, 0.1, z)]), [0.014], 4, false, false)
		_gem(g, Vector3(-0.08, 0.66, z + sd * 0.03), Vector3(0, 0.2, sd), 0.026, c[6])
	# gilt rails along the back's top and the front's, the shell crest over the back
	g.paint(GOLD, G.BRASS, 0.0, G.GILT_ROPE)
	g.tube(PackedVector3Array([Vector3(-0.64, 1.12, -half), Vector3(-0.64, 1.12, half)]), [0.024], 6)
	g.tube(PackedVector3Array([Vector3(0.53, 0.47, -half), Vector3(0.53, 0.47, half)]), [0.02], 6)
	var shell := []
	for i in 13:
		var t := PI * float(i) / 12.0
		var r := 0.22 if i % 2 == 0 else 0.18
		shell.append(Vector2(cos(t) * r, sin(t) * r * 0.9))
	g.paint(GOLD, G.BRASS)
	g.card(Vector3(-0.64, 1.12, 0), Vector3.BACK, Vector3(0.12, 1.0, 0).normalized(), shell, 0.03)
	_gem(g, Vector3(-0.62, 1.2, 0), Vector3(1, 0.3, 0), 0.03, c[6])
	if swan:
		# a swan's neck rising from the front board, its head bowed forward, an orange bill with a black knob
		g.paint(body, G.ENAMEL, 0.0, G.PAT_FEATHER)
		_sculpt(g, [Vector3(0.5, 0.4, 0), Vector3(0.62, 0.55, 0), Vector3(0.62, 0.78, 0), Vector3(0.55, 0.96, 0), Vector3(0.6, 1.08, 0), Vector3(0.68, 1.1, 0)],
				[0.1, 0.06, 0.047, 0.042, 0.048, 0.04], [0.12, 0.065, 0.05, 0.044, 0.052, 0.04], 10, [], 2.0, Vector3.BACK, 2, 3)
		g.paint(Color(0.96, 0.5, 0.12), G.ENAMEL)
		_sculpt(g, [Vector3(0.7, 1.1, 0), Vector3(0.76, 1.08, 0), Vector3(0.8, 1.05, 0)], [0.024, 0.016, 0.004], [0.022, 0.012, 0.003], 7, [], 2.0, Vector3.UP, 1, 2)
		g.paint(Color(0.06, 0.05, 0.05), G.ENAMEL)
		g.ellipsoid(Vector3(0.705, 1.115, 0), Vector3(0.018, 0.024, 0.026), 2, 6)
		for sd: float in [-1.0, 1.0]:
			_eye(g, Vector3(0.665, 1.12, sd * 0.036), Vector3(0, 0.1, sd), 0.01)
		g.paint(GOLD, G.BRASS, 0.0, G.GILT_BEADS)
		g.torus(0.055, 0.012, 0.0, 12, 3, Vector3(0.6, 0.72, 0))
	else:
		# a gilt flame rising from the front, a stone at its heart
		var fl := []
		for k in 13:
			var t := PI * float(k) / 12.0
			var r := 0.3 if k % 2 == 0 else 0.19
			fl.append(Vector2(-cos(t) * r * 0.8, sin(t) * r))
		fl.append(Vector2(0.0, -0.02))
		g.paint(GOLD, G.BRASS)
		g.card(Vector3(0.53, 0.47, 0), Vector3.FORWARD, Vector3.UP, fl, 0.03)
		_gem(g, Vector3(0.55, 0.6, 0), Vector3(1, 0.1, 0), 0.03, c[6])
