# The fairground carousel (the map builder's note S12, Dec 10: "Make it animated, if possible (have it slowly
# rotating and the horses and other figures on it go up and down)"). All original, heaven-and-hell flavoured:
#   a stone plinth (still); a turning wooden platform with a painted skirt and gilt beading; a centre column of
#   alternating mirrors and painted panels (heaven: sky, sun rays and clouds; hell: flames over black rock) in
#   gilt frames; a striped tent roof (16 stripes) with gilt ribs, a scalloped valance with oval mirrors, rim
#   bulbs that chase round, a sunburst ceiling with sweeps, a cupola and a gilt orb with a halo on top;
#   twelve places on barley-twist brass poles: four winged horses (white and palomino), two plain horses
#   (chestnut, dapple grey), two demon goats with gilt ram's horns, two little red dragons, a swan chariot and an
#   ember chariot with bat-wing sides (the chariots stay put, as real ones do).
# rides.gd turns it (one turn in PERIOD s) and lifts each figure on its pole (BOB m either way, one rise and fall
# in BOB_PERIOD s, neighbours out of step) from the wall clock. Figures are built once per kind and colour and
# shared by every carousel (two of each: instanced meshes). Collision: a solid drum up to the canopy (nobody
# walks through the figures; the platform can't be stepped on) and the roof and cupola, which can be stood on.
# Looks: Heaven & Hell, Heavenly, Hellfire, Candy. "color" repaints the roof's coloured stripes and the valance.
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
const COL_R := 0.85        # the column's octagon (to the middle of a face)
const CEIL_Y := 4.0
const VAL_R := 4.66
const ROOF_Y := 4.38
const ROOF_R := 4.78
const PEAK_Y := 5.95
const SLOT_R := 3.45
const RIDE_Y := 1.85       # a horse's middle, at rest
const DRUM_R := 4.62

# per look: [stripe (takes the colour), stripe 2, skirt, ceiling 1, ceiling 2, column paint, bulbs]
const PALETTE := [
	[Color(0.74, 0.1, 0.13), Color(0.97, 0.93, 0.84), Color(0.13, 0.2, 0.45), Color(0.98, 0.94, 0.84), Color(0.45, 0.64, 0.9), Color(0.96, 0.92, 0.84), Color(1.0, 0.86, 0.55)],
	[Color(0.45, 0.66, 0.93), Color(0.99, 0.98, 0.95), Color(0.95, 0.91, 0.82), Color(0.99, 0.97, 0.9), Color(0.94, 0.83, 0.52), Color(0.99, 0.98, 0.96), Color(1.0, 0.95, 0.8)],
	[Color(0.85, 0.2, 0.04), Color(0.11, 0.07, 0.08), Color(0.32, 0.04, 0.04), Color(0.2, 0.06, 0.06), Color(0.55, 0.12, 0.05), Color(0.16, 0.1, 0.1), Color(1.0, 0.5, 0.16)],
	[Color(0.95, 0.5, 0.7), Color(0.66, 0.91, 0.8), Color(0.62, 0.48, 0.82), Color(0.99, 0.94, 0.96), Color(0.66, 0.91, 0.8), Color(0.99, 0.96, 0.97), Color(1.0, 0.84, 0.92)],
]
const GOLD := Color(0.93, 0.74, 0.34)

# the twelve places, round the way it turns: [figure kind, colours]
const SLOTS := [["winged", "seraph"], ["goat", "ember"], ["horse", "chestnut"], ["chariot", "swan"],
		["winged", "palomino"], ["dragon", "red"], ["winged", "seraph"], ["goat", "ember"], ["horse", "grey"],
		["chariot", "ember"], ["winged", "palomino"], ["dragon", "red"]]

# [coat, mane/tail, saddle, hooves, wings]
const COATS := {
	"seraph": [Color(0.96, 0.95, 0.92), Color(0.93, 0.76, 0.36), Color(0.32, 0.53, 0.86), GOLD, Color(0.99, 0.98, 0.95)],
	"palomino": [Color(0.9, 0.73, 0.44), Color(0.98, 0.95, 0.86), Color(0.84, 0.32, 0.44), GOLD, Color(0.99, 0.94, 0.83)],
	"chestnut": [Color(0.55, 0.27, 0.13), Color(0.2, 0.11, 0.06), Color(0.16, 0.48, 0.3), Color(0.14, 0.11, 0.1), Color.WHITE],
	"grey": [Color(0.78, 0.79, 0.81), Color(0.32, 0.32, 0.36), Color(0.45, 0.24, 0.6), Color(0.14, 0.12, 0.12), Color.WHITE],
	"ember": [Color(0.15, 0.11, 0.12), Color(0.3, 0.24, 0.24), Color(0.72, 0.08, 0.08), GOLD, Color.WHITE],
	"red": [Color(0.74, 0.14, 0.1), Color(0.45, 0.05, 0.09), Color(0.3, 0.12, 0.42), GOLD, Color(0.45, 0.05, 0.09)],
}

static var _figures := {}


static func size() -> Vector3:
	return Vector3(ROOF_R * 2.0, 7.35, ROOF_R * 2.0)


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, -sin(a))


static func build(look: int) -> Dictionary:
	var pal: Array = PALETTE[clampi(look, 0, 3)]
	# ---- the plinth (still)
	var b := G.new()
	b.paint(Color(0.7, 0.67, 0.62), G.STONE)
	b.lathe([Vector2(0.0, BASE_TOP), Vector2(BASE_R - 0.06, BASE_TOP), Vector2(BASE_R, BASE_TOP - 0.06), Vector2(BASE_R, 0.0)], 64, Vector3.ZERO, 0.0, TAU, Vector3.UP)
	var s := G.new()
	_platform(s, pal)
	_column(s, pal)
	_canopy(s, pal)
	_poles(s)
	var figs := []
	for i in SLOTS.size():
		var a := TAU * float(i) / SLOTS.size()
		var d := _dir(a)
		var fwd := Vector3(-sin(a), 0.0, -cos(a))   # (the way this place travels as rides.gd turns it)
		var bas := Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP))
		var kind: String = SLOTS[i][0]
		var mesh := _figure(kind, SLOTS[i][1])
		var y := DECK_TOP if kind == "chariot" else RIDE_Y
		figs.append([mesh, Transform3D(bas, d * SLOT_R + Vector3(0, y, 0)), PI * 0.5 * float(i), kind != "chariot"])
	var bulbs := _bulbs(pal[6])
	var tris := b.triangles() + s.triangles() + int(bulbs[3]) * (bulbs[1] as Array).size()
	for f in figs:
		tris += int((f[0] as Mesh).get_meta("tris", 0))
	return {"base": b.commit(), "spin": s.commit(), "figs": figs, "bulbs": bulbs.slice(0, 3), "tris": tris,
			"period": PERIOD, "bob_period": BOB_PERIOD, "bob": BOB, "wear": 0.0, "shapes": _shapes()}


static func _shapes() -> Array:
	var drum := CylinderShape3D.new()
	drum.radius = DRUM_R
	drum.height = ROOF_Y
	var roof := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 16:
		var a := TAU * float(k) / 16.0
		pts.append(Vector3(cos(a) * ROOF_R, ROOF_Y, sin(a) * ROOF_R))
		pts.append(Vector3(cos(a) * 0.5, PEAK_Y, sin(a) * 0.5))
	roof.points = pts
	var cup := CylinderShape3D.new()
	cup.radius = 0.5
	cup.height = 0.65
	return [[drum, Transform3D(Basis(), Vector3(0, ROOF_Y * 0.5, 0))], [roof, Transform3D.IDENTITY],
			[cup, Transform3D(Basis(), Vector3(0, PEAK_Y + 0.3, 0))]]


# ---------------------------------------------------------------- the turning structure

static func _platform(s: G, pal: Array) -> void:
	# boards on top, the skirt round the edge, gilt beading top and bottom
	s.paint(Color(0.62, 0.45, 0.3), G.WOOD)
	s.lathe([Vector2(COL_R + 0.05, DECK_TOP), Vector2(DECK_R - 0.04, DECK_TOP)], 48, Vector3.ZERO, 0.0, TAU, Vector3.UP)
	s.paint(pal[2], G.PAINT)
	s.lathe([Vector2(DECK_R - 0.04, DECK_TOP), Vector2(DECK_R, DECK_TOP - 0.02), Vector2(DECK_R + 0.02, DECK_TOP - 0.06),
			Vector2(DECK_R + 0.02, BASE_TOP + 0.05), Vector2(DECK_R - 0.02, BASE_TOP + 0.02), Vector2(1.0, BASE_TOP + 0.02)], 48)
	s.paint(GOLD, G.BRASS)
	s.torus(DECK_R + 0.02, 0.018, DECK_TOP - 0.05, 56, 5)
	# gilt bosses round the skirt
	for k in 16:
		var d := _dir(TAU * (float(k) + 0.5) / 16.0)
		s.ellipsoid(d * (DECK_R + 0.025) + Vector3(0, (DECK_TOP + BASE_TOP) * 0.5 + 0.005, 0), Vector3(0.045, 0.045, 0.02), 3, 6,
				Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d))


static func _column(s: G, pal: Array) -> void:
	var w := 2.0 * COL_R * tan(PI / 8.0)
	var h := CEIL_Y - DECK_TOP
	# the round plinth it stands on and the gilt band at its top
	s.paint(pal[2], G.PAINT)
	s.lathe([Vector2(0.0, DECK_TOP + 0.22), Vector2(COL_R + 0.12, DECK_TOP + 0.22), Vector2(COL_R + 0.16, DECK_TOP + 0.16),
			Vector2(COL_R + 0.16, DECK_TOP + 0.04), Vector2(COL_R + 0.1, DECK_TOP), Vector2(COL_R - 0.1, DECK_TOP)], 24)
	s.paint(GOLD, G.BRASS)
	s.torus(COL_R + 0.13, 0.02, DECK_TOP + 0.22, 24, 4)
	s.torus(COL_R + 0.06, 0.035, CEIL_Y - 0.12, 24, 5)
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0
		var d := _dir(a)
		var side := Vector3.UP.cross(d).normalized()
		var bas := Basis(side, Vector3.UP, d)
		s.paint(pal[5], G.PAINT)
		s.box(Transform3D(bas, d * (COL_R - 0.04) + Vector3(0, DECK_TOP + h * 0.5, 0)), Vector3(w + 0.02, h, 0.08))
		# two panels a face: mirror over picture or picture over mirror, in gilt frames
		for tier in 2:
			var y0 := DECK_TOP + (0.5 if tier == 0 else 2.0)
			var ph := 1.3 if tier == 0 else 1.15
			var pw := w - 0.16
			var mirror := (k + tier) % 2 == 0
			var o := d * (COL_R + 0.012) + Vector3(0, y0, 0)
			if mirror:
				s.paint(Color(0.78, 0.82, 0.86), G.MIRROR)
			else:
				s.paint(Color.WHITE, G.PICTURE, 0.0, float((k / 2 + tier) % 2))
			# the panel, arched at its top (a fan of points over the rectangle)
			var outline := [Vector2(-pw * 0.5, 0.0), Vector2(pw * 0.5, 0.0), Vector2(pw * 0.5, ph - pw * 0.5)]
			for q in range(1, 6):
				var t := PI * float(q) / 6.0
				outline.append(Vector2(cos(t) * pw * 0.5, ph - pw * 0.5 + sin(t) * pw * 0.5))
			outline.append(Vector2(-pw * 0.5, ph - pw * 0.5))
			_panel(s, o, side, Vector3.UP, d, outline, ph)
			# the gilt frame round it
			s.paint(GOLD, G.BRASS)
			var fp := PackedVector3Array()
			for p: Vector2 in outline:
				fp.append(o + d * 0.01 + side * p.x + Vector3.UP * p.y)
			fp.append(fp[0])
			s.tube(fp, [0.022], 4, false, true)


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
	# the ceiling: a sunburst of two colours, sloping up a little to the middle, and gilt sweeps under it
	for k in 16:
		var a0 := TAU * float(k) / 16.0
		var a1 := TAU * float(k + 1) / 16.0
		s.paint(pal[3] if k % 2 == 0 else pal[4], G.LIT)
		s.lathe([Vector2(COL_R, CEIL_Y + 0.08), Vector2(VAL_R, CEIL_Y)], 4, Vector3.ZERO, a0, a1, Vector3.DOWN)
	s.paint(GOLD, G.BRASS)
	for k in 16:
		var d := _dir(TAU * float(k) / 16.0)
		var p0 := d * (COL_R + 0.05) + Vector3(0, CEIL_Y + 0.02, 0)
		var p1 := d * (VAL_R - 0.05) + Vector3(0, CEIL_Y - 0.05, 0)
		s.box(Transform3D(Basis(d.cross(Vector3.UP).normalized(), Vector3.UP, -d).orthonormalized(), (p0 + p1) * 0.5), Vector3(0.06, 0.08, p0.distance_to(p1)))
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
		s.lathe(prof, 4, Vector3.ZERO, a0, a1, Vector3.UP)
	# the underside of the roof's overhang (between the valance and the roof edge)
	s.paint(pal[1], G.PAINT)
	s.lathe([Vector2(VAL_R - 0.02, ROOF_Y - 0.02), Vector2(ROOF_R, ROOF_Y - 0.02)], 48, Vector3.ZERO, 0.0, TAU, Vector3.DOWN)
	# gilt ribs down every seam, a gilt roll round the edge
	s.paint(GOLD, G.BRASS)
	for k in 16:
		var d := _dir(TAU * float(k) / 16.0)
		var pts := []
		for p: Vector2 in prof:
			pts.append(d * p.x + Vector3(0, p.y + 0.012, 0))
		s.tube(PackedVector3Array(pts), [0.026], 4)
	s.torus(ROOF_R, 0.035, ROOF_Y, 48, 5)
	# the valance: a scalloped band (sixteen scallops), two-sided, in the stripe colour, a gilt edge along the
	# scallops and an oval mirror in each
	var n := 16 * 6
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	var edge := PackedVector3Array()
	for j in n:
		var a := TAU * float(j) / float(n)
		var u := fposmod(float(j) / 6.0, 1.0)
		var dip := sqrt(maxf(1.0 - pow(2.0 * u - 1.0, 2.0), 0.0))
		var d := _dir(a)
		top.append(d * VAL_R + Vector3(0, ROOF_Y - 0.01, 0))
		var by := CEIL_Y - 0.06 - 0.2 * dip
		bot.append(d * VAL_R + Vector3(0, by, 0))
		edge.append(d * (VAL_R + 0.012) + Vector3(0, by, 0))
	s.two_sided = true
	s.paint(pal[0], G.PAINT, 1.0, 0.92)
	s.grid([bot, top], true, false)
	s.two_sided = false
	s.paint(GOLD, G.BRASS)
	s.tube(edge, [0.016], 4, true)
	for k in 16:
		var a := TAU * (float(k) + 0.5) / 16.0
		var d := _dir(a)
		var bas := Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d)
		s.paint(GOLD, G.BRASS)
		s.ellipsoid(d * (VAL_R + 0.012) + Vector3(0, 4.12, 0), Vector3(0.12, 0.09, 0.018), 2, 8, bas)
		s.paint(Color(0.8, 0.84, 0.88), G.MIRROR)
		s.ellipsoid(d * (VAL_R + 0.02) + Vector3(0, 4.12, 0), Vector3(0.095, 0.068, 0.014), 2, 8, bas)
	# the cupola, the orb, its halo and two little wings
	s.paint(pal[1], G.PAINT)
	s.lathe([Vector2(0.0, PEAK_Y - 0.05), Vector2(0.52, PEAK_Y - 0.05), Vector2(0.52, PEAK_Y + 0.32), Vector2(0.46, PEAK_Y + 0.36)], 24)
	s.paint(pal[0], G.PAINT, 1.0, 1.0)
	s.lathe([Vector2(0.46, PEAK_Y + 0.36), Vector2(0.4, PEAK_Y + 0.48), Vector2(0.27, PEAK_Y + 0.58), Vector2(0.1, PEAK_Y + 0.63), Vector2(0.0, PEAK_Y + 0.64)], 24)
	s.paint(GOLD, G.BRASS)
	s.torus(0.53, 0.025, PEAK_Y + 0.33, 24, 4)
	s.torus(0.53, 0.02, PEAK_Y, 24, 4)
	var fy := PEAK_Y + 0.62
	s.lathe([Vector2(0.0, fy), Vector2(0.06, fy), Vector2(0.03, fy + 0.18), Vector2(0.025, fy + 0.25), Vector2(0.0, fy + 0.27)], 10)
	s.ellipsoid(Vector3(0, fy + 0.4, 0), Vector3(0.14, 0.14, 0.14), 6, 12)
	s.lathe([Vector2(0.0, fy + 0.52), Vector2(0.025, fy + 0.52), Vector2(0.0, fy + 0.72)], 8)
	s.torus(0.2, 0.02, fy + 0.66, 20, 5)
	for side in [-1.0, 1.0]:
		_feather_wing(s, Vector3(0, fy + 0.42, side * 0.12), Vector3(0, 0, side), 0.26, 4, GOLD, G.BRASS)


static func _poles(s: G) -> void:
	for i in SLOTS.size():
		if SLOTS[i][0] == "chariot":
			continue
		var d := _dir(TAU * float(i) / SLOTS.size())
		var at := d * SLOT_R
		s.paint(GOLD, G.TWIST)
		s.tube(PackedVector3Array([at + Vector3(0, DECK_TOP, 0), at + Vector3(0, CEIL_Y, 0)]), [0.032], 8)
		s.paint(GOLD, G.BRASS)
		s.lathe([Vector2(0.0, DECK_TOP), Vector2(0.075, DECK_TOP), Vector2(0.04, DECK_TOP + 0.1), Vector2(0.0, DECK_TOP + 0.1)], 8, at)
		s.lathe([Vector2(0.0, CEIL_Y - 0.12), Vector2(0.04, CEIL_Y - 0.12), Vector2(0.075, CEIL_Y), Vector2(0.0, CEIL_Y)], 8, at)


# The bulbs: on the valance between the mirrors, up every roof rib, round the column's top. [mesh, transforms,
# phases (a chase round the ring), triangles one].
static func _bulbs(c: Color) -> Array:
	var g := G.new()
	g.paint(c, G.BULB)
	g.ellipsoid(Vector3.ZERO, Vector3(0.035, 0.042, 0.035), 2, 6)
	var xfs := []
	var ph := []
	for k in 32:
		var d := _dir(TAU * float(k) / 32.0)
		xfs.append(Transform3D(Basis(), d * (VAL_R + 0.03) + Vector3(0, 4.28, 0)))
		ph.append(float(k % 4) / 4.0)
	for k in 16:
		var d := _dir(TAU * float(k) / 16.0)
		for q in 3:
			var r := lerpf(4.15, 1.6, float(q) / 2.0)
			var y := lerpf(4.64, 5.6, float(q) / 2.0) + 0.05
			xfs.append(Transform3D(Basis(), d * r + Vector3(0, y, 0)))
			ph.append(float(q) / 3.0)
	for k in 16:
		var d := _dir(TAU * (float(k) + 0.5) / 16.0)
		xfs.append(Transform3D(Basis(), d * (COL_R + 0.1) + Vector3(0, CEIL_Y - 0.2, 0)))
		ph.append(float(k % 2) / 2.0)
	return [g.commit(), xfs, ph, g.triangles()]


# ---------------------------------------------------------------- the figures (each faces +x; the pole is the y axis)

static func _figure(kind: String, colours: String) -> ArrayMesh:
	var key := kind + ":" + colours
	if _figures.has(key):
		return _figures[key]
	var g := G.new()
	match kind:
		"winged": _horse(g, COATS[colours], true)
		"horse": _horse(g, COATS[colours], false)
		"goat": _goat(g, COATS[colours])
		"dragon": _dragon(g, COATS[colours])
		"chariot": _chariot(g, colours)
	var m := g.commit()
	m.set_meta("tris", g.triangles())
	_figures[key] = m
	return m


# A leg: a tapering tube through the joints, its last span a hoof of another colour.
static func _leg(g: G, pts: Array, radii: Array, coat: Color, hoof: Color, hoof_f := G.PAINT) -> void:
	g.paint(coat, G.PAINT)
	var n := pts.size()
	g.tube(G.spline(pts.slice(0, n - 1), 2), G.spline_radii(radii.slice(0, n - 1), 2), 6)
	g.paint(hoof, hoof_f)
	var a: Vector3 = pts[n - 2]
	var b: Vector3 = pts[n - 1]
	g.tube(PackedVector3Array([a.lerp(b, 0.25), b]), [radii[n - 1] * 1.05, radii[n - 1] * 1.3], 6)


# A carved wing, as on a real carousel: a scalloped board of flight feathers swept up and back, a smaller board
# of coverts laid on it, a gilt roll along the leading edge. `out` = which side; `count` = scallops.
static func _feather_wing(g: G, root: Vector3, out: Vector3, span: float, count: int, col: Color, fin := G.PAINT) -> void:
	var u := (Vector3(-0.9, 0.0, 0.0) + out * 0.38).normalized()        # back and a little out
	var v := (Vector3.UP + out * 0.32).normalized()                      # up and a little out
	var n := u.cross(v).normalized()
	if n.dot(out) < 0.0:
		n = -n
	var lead := [Vector2(0.0, 0.0), Vector2(0.06, 0.3), Vector2(0.17, 0.55), Vector2(0.34, 0.74), Vector2(0.56, 0.84), Vector2(0.82, 0.83)]
	var trail := [Vector2(0.82, 0.83), Vector2(0.74, 0.6), Vector2(0.64, 0.42), Vector2(0.51, 0.26), Vector2(0.36, 0.12), Vector2(0.2, 0.01), Vector2(0.06, -0.06)]
	for layer in 2:
		var k := 1.0 if layer == 0 else 0.62
		var outline := []
		for p: Vector2 in lead:
			outline.append(p * k)
		# the trailing edge in scallops, each feather's tip bulging out from the wing's middle
		var mid := Vector2(0.36, 0.38) * k
		var tr: Array = trail if layer == 0 else trail.slice(1, trail.size())
		for i in tr.size() - 1:
			var a: Vector2 = tr[i] * k
			var b: Vector2 = tr[i + 1] * k
			for q in 3:
				var s := float(q + 1) / 4.0
				var p := a.lerp(b, s)
				outline.append(p + (p - mid).normalized() * 0.05 * k * sin(PI * s))
			outline.append(b)
		outline.remove_at(outline.size() - 1)
		var o := root + n * (0.0 if layer == 0 else span * 0.035)
		g.paint(col if layer == 0 else col.darkened(0.06), fin)
		g.card(o, u * span, v * span, outline, span * 0.04)
	# the gilt roll along the leading edge
	g.paint(GOLD, G.BRASS)
	var edge := PackedVector3Array()
	for p: Vector2 in lead:
		edge.append(root + (u * p.x + v * p.y) * span + n * span * 0.02)
	g.tube(edge, [span * 0.035], 5)

static func _horse(g: G, c: Array, winged: bool) -> void:
	var coat: Color = c[0]
	var mane: Color = c[1]
	var saddle: Color = c[2]
	var hoof: Color = c[3]
	g.paint(coat, G.PAINT)
	# body: rump to chest
	g.loft([[Vector3(-0.54, 0.04, 0), 0.06, 0.07], [Vector3(-0.49, 0.03, 0), 0.13, 0.16], [Vector3(-0.38, 0.01, 0), 0.18, 0.2],
			[Vector3(-0.2, -0.01, 0), 0.19, 0.205], [Vector3(0.0, -0.02, 0), 0.18, 0.195], [Vector3(0.2, 0.0, 0), 0.185, 0.21],
			[Vector3(0.36, 0.05, 0), 0.17, 0.2], [Vector3(0.46, 0.1, 0), 0.12, 0.16], [Vector3(0.51, 0.14, 0), 0.05, 0.07]], 12, 2.2)
	# neck, arched, deep front to back
	g.loft([[Vector3(0.3, 0.12, 0), 0.13, 0.17], [Vector3(0.43, 0.28, 0), 0.11, 0.15], [Vector3(0.52, 0.45, 0), 0.09, 0.12],
			[Vector3(0.57, 0.6, 0), 0.078, 0.1], [Vector3(0.6, 0.68, 0), 0.06, 0.07]], 10, 2.0)
	# head: poll to muzzle
	g.loft([[Vector3(0.56, 0.7, 0), 0.05, 0.05], [Vector3(0.62, 0.67, 0), 0.08, 0.09], [Vector3(0.72, 0.59, 0), 0.072, 0.085],
			[Vector3(0.82, 0.5, 0), 0.06, 0.068], [Vector3(0.88, 0.44, 0), 0.056, 0.06], [Vector3(0.91, 0.4, 0), 0.035, 0.04]], 10, 2.2)
	for sd in [-1.0, 1.0]:
		g.paint(coat, G.PAINT)
		g.tube(PackedVector3Array([Vector3(0.6, 0.72, sd * 0.04), Vector3(0.585, 0.79, sd * 0.05), Vector3(0.57, 0.85, sd * 0.052)]), [0.026, 0.018, 0.003], 6)
		g.paint(Color(0.06, 0.05, 0.06), G.PAINT)
		g.ellipsoid(Vector3(0.72, 0.62, sd * 0.066), Vector3(0.022, 0.018, 0.012), 3, 6)
	# mane: a fin down the neck's crest and a forelock; tail flowing back and down
	g.paint(mane, G.PAINT)
	g.loft([[Vector3(0.6, 0.76, 0), 0.015, 0.02], [Vector3(0.55, 0.66, 0), 0.03, 0.06], [Vector3(0.48, 0.52, 0), 0.032, 0.07],
			[Vector3(0.4, 0.39, 0), 0.03, 0.07], [Vector3(0.3, 0.27, 0), 0.025, 0.05], [Vector3(0.22, 0.2, 0), 0.01, 0.02]], 8, 2.0)
	g.ellipsoid(Vector3(0.64, 0.71, 0), Vector3(0.05, 0.025, 0.035), 3, 6, Basis(Vector3.BACK, -0.6))
	g.tube(G.spline([Vector3(-0.52, 0.06, 0), Vector3(-0.66, 0.02, 0), Vector3(-0.76, -0.14, 0), Vector3(-0.78, -0.34, 0), Vector3(-0.72, -0.48, 0)], 2),
			G.spline_radii([0.045, 0.06, 0.055, 0.035, 0.008], 2), 6)
	# legs: a jumper's pose (front legs tucked, one higher; hind legs reaching back)
	_leg(g, [Vector3(0.34, -0.05, 0.1), Vector3(0.38, -0.27, 0.105), Vector3(0.52, -0.35, 0.11), Vector3(0.45, -0.52, 0.11), Vector3(0.48, -0.6, 0.11)],
			[0.075, 0.05, 0.04, 0.034, 0.04], coat, hoof, G.BRASS if hoof == GOLD else G.PAINT)
	_leg(g, [Vector3(0.32, -0.05, -0.1), Vector3(0.35, -0.3, -0.105), Vector3(0.44, -0.45, -0.11), Vector3(0.37, -0.63, -0.11), Vector3(0.39, -0.71, -0.11)],
			[0.075, 0.05, 0.04, 0.034, 0.04], coat, hoof, G.BRASS if hoof == GOLD else G.PAINT)
	for sd in [-1.0, 1.0]:
		var z: float = sd * 0.1
		var reach: float = 0.04 if sd > 0.0 else 0.0
		_leg(g, [Vector3(-0.36, -0.02, z), Vector3(-0.33, -0.27, z * 1.05), Vector3(-0.56 - reach, -0.4, z * 1.1), Vector3(-0.62 - reach, -0.63, z * 1.1), Vector3(-0.66 - reach, -0.7, z * 1.1)],
				[0.09, 0.06, 0.04, 0.034, 0.04], coat, hoof, G.BRASS if hoof == GOLD else G.PAINT)
	# saddle on a gilt-edged cloth, pommel and cantle; a jewelled breast collar; bridle and reins
	g.paint(GOLD, G.BRASS)
	g.ellipsoid(Vector3(-0.02, 0.165, 0), Vector3(0.25, 0.045, 0.215), 3, 12)
	g.paint(saddle, G.PAINT)
	g.ellipsoid(Vector3(-0.02, 0.18, 0), Vector3(0.235, 0.045, 0.207), 3, 12)
	g.ellipsoid(Vector3(-0.17, 0.225, 0), Vector3(0.05, 0.05, 0.12), 3, 8)
	g.ellipsoid(Vector3(0.14, 0.23, 0), Vector3(0.04, 0.065, 0.075), 3, 8)
	g.paint(GOLD, G.BRASS)
	var collar := PackedVector3Array()
	for k in 10:
		var t := PI * (0.12 + 0.76 * float(k) / 9.0)
		collar.append(Vector3(0.43 + 0.05 * sin(t), 0.1 - 0.2 * sin(t) + 0.03, 0.15 * cos(t) * 1.08))
	g.tube(collar, [0.018], 5)
	g.paint(Color(0.78, 0.08, 0.14), G.BRASS)
	g.ellipsoid(Vector3(0.505, -0.06, 0), Vector3(0.025, 0.03, 0.03), 3, 6)
	g.paint(GOLD, G.BRASS)
	var hd := Vector3(0.1, -0.09, 0).normalized()
	var hb := Basis(hd, Vector3.BACK.cross(hd).normalized(), Vector3.BACK)
	var bridle := PackedVector3Array()
	for k in 12:
		var t := TAU * float(k) / 12.0
		bridle.append(Vector3(0.84, 0.48, 0) + hb * Vector3(0, sin(t) * 0.07, cos(t) * 0.064))
	g.tube(bridle, [0.012], 5, true)
	for sd in [-1.0, 1.0]:
		g.tube(PackedVector3Array([Vector3(0.84, 0.48, sd * 0.064), Vector3(0.6, 0.3, sd * 0.13), Vector3(0.3, 0.22, sd * 0.14), Vector3(0.15, 0.27, sd * 0.08)]), [0.01], 4)
	if winged:
		for sd in [-1.0, 1.0]:
			_feather_wing(g, Vector3(0.22, 0.17, sd * 0.15), Vector3(0, 0, sd), 0.6, 5, c[4])


static func _goat(g: G, c: Array) -> void:
	var coat: Color = c[0]
	g.paint(coat, G.PAINT)
	g.loft([[Vector3(-0.46, 0.06, 0), 0.05, 0.06], [Vector3(-0.42, 0.04, 0), 0.13, 0.15], [Vector3(-0.3, 0.01, 0), 0.17, 0.18],
			[Vector3(-0.1, -0.01, 0), 0.175, 0.18], [Vector3(0.1, 0.0, 0), 0.17, 0.19], [Vector3(0.28, 0.05, 0), 0.15, 0.18],
			[Vector3(0.37, 0.1, 0), 0.1, 0.13], [Vector3(0.41, 0.14, 0), 0.04, 0.05]], 14, 2.2)
	g.loft([[Vector3(0.24, 0.12, 0), 0.12, 0.15], [Vector3(0.35, 0.27, 0), 0.095, 0.12], [Vector3(0.43, 0.42, 0), 0.075, 0.09], [Vector3(0.46, 0.5, 0), 0.05, 0.06]], 10)
	# a long narrow head
	g.loft([[Vector3(0.43, 0.54, 0), 0.05, 0.05], [Vector3(0.49, 0.51, 0), 0.075, 0.08], [Vector3(0.58, 0.43, 0), 0.058, 0.07],
			[Vector3(0.67, 0.34, 0), 0.045, 0.055], [Vector3(0.7, 0.3, 0), 0.03, 0.035]], 10, 2.2)
	# beard, ears out sideways, glowing eyes, gilt ram's horns curling back round the ears
	g.paint(c[1], G.PAINT)
	g.tube(G.spline([Vector3(0.64, 0.3, 0), Vector3(0.63, 0.22, 0), Vector3(0.6, 0.14, 0)], 3), [0.03, 0.022, 0.004], 6)
	for sd in [-1.0, 1.0]:
		g.paint(coat, G.PAINT)
		g.tube(PackedVector3Array([Vector3(0.5, 0.53, sd * 0.05), Vector3(0.49, 0.5, sd * 0.13), Vector3(0.5, 0.47, sd * 0.17)]), [0.03, 0.025, 0.006], 6)
		g.paint(Color(1.0, 0.45, 0.08), G.BULB)
		g.ellipsoid(Vector3(0.56, 0.5, sd * 0.052), Vector3(0.018, 0.014, 0.01), 3, 6)
		g.paint(GOLD, G.BRASS)
		var horn := []
		var rad := []
		for k in 10:
			var t := float(k) / 9.0
			var th := PI * 0.4 + t * PI * 1.6   # (up over the top, back, down and round to the front: a ram's curl)
			var rr := 0.11 * (1.0 - 0.45 * t)
			horn.append(Vector3(0.45 + cos(th) * rr, 0.48 + sin(th) * rr, sd * (0.05 + 0.11 * t)))
			rad.append(lerpf(0.042, 0.01, t))
		g.tube(PackedVector3Array(horn), rad, 6)
	# legs (a prancing goat's thinner legs, gilt hooves) and a short tail flicked up
	_leg(g, [Vector3(0.28, -0.05, 0.09), Vector3(0.3, -0.25, 0.095), Vector3(0.43, -0.32, 0.1), Vector3(0.37, -0.48, 0.1), Vector3(0.4, -0.56, 0.1)],
			[0.06, 0.04, 0.03, 0.026, 0.032], coat, GOLD, G.BRASS)
	_leg(g, [Vector3(0.26, -0.05, -0.09), Vector3(0.28, -0.28, -0.095), Vector3(0.35, -0.42, -0.1), Vector3(0.3, -0.6, -0.1), Vector3(0.32, -0.67, -0.1)],
			[0.06, 0.04, 0.03, 0.026, 0.032], coat, GOLD, G.BRASS)
	for sd in [-1.0, 1.0]:
		_leg(g, [Vector3(-0.3, -0.02, sd * 0.09), Vector3(-0.27, -0.25, sd * 0.095), Vector3(-0.47, -0.36, sd * 0.1), Vector3(-0.52, -0.58, sd * 0.1), Vector3(-0.55, -0.65, sd * 0.1)],
				[0.075, 0.05, 0.032, 0.026, 0.032], coat, GOLD, G.BRASS)
	g.paint(c[1], G.PAINT)
	g.tube(G.spline([Vector3(-0.43, 0.08, 0), Vector3(-0.5, 0.16, 0), Vector3(-0.52, 0.24, 0)], 3), [0.035, 0.03, 0.005], 6)
	# saddle with a flame-cut gilt cloth
	g.paint(GOLD, G.BRASS)
	var flame := []
	for k in 16:
		var t := TAU * float(k) / 16.0
		var r := 1.0 if k % 2 == 0 else 0.8
		flame.append(Vector2(cos(t) * 0.24 * r, sin(t) * 0.2 * r))
	for sd in [-1.0, 1.0]:
		g.card(Vector3(-0.02, 0.02, sd * 0.178), Vector3.RIGHT, Vector3.UP, flame.map(func(p: Vector2) -> Vector2: return Vector2(p.x, minf(p.y, 0.08))), 0.008)
	g.paint(c[2], G.PAINT)
	g.ellipsoid(Vector3(-0.02, 0.17, 0), Vector3(0.21, 0.045, 0.19), 4, 12)
	g.ellipsoid(Vector3(-0.15, 0.21, 0), Vector3(0.045, 0.045, 0.11), 3, 8)
	g.ellipsoid(Vector3(0.11, 0.22, 0), Vector3(0.035, 0.06, 0.07), 3, 8)


static func _dragon(g: G, c: Array) -> void:
	var body: Color = c[0]
	g.paint(body, G.PAINT)
	# one long loft from the tail's tip to the head's back, coiling a little
	var spine := [[Vector3(-0.98, -0.32, 0.06), 0.008, 0.01], [Vector3(-0.92, -0.18, 0.05), 0.03, 0.035], [Vector3(-0.78, -0.06, 0.02), 0.06, 0.06],
			[Vector3(-0.58, 0.0, 0), 0.1, 0.1], [Vector3(-0.36, 0.0, 0), 0.16, 0.16], [Vector3(-0.12, -0.02, 0), 0.18, 0.19],
			[Vector3(0.12, 0.0, 0), 0.17, 0.19], [Vector3(0.3, 0.1, 0), 0.13, 0.15], [Vector3(0.42, 0.27, 0), 0.095, 0.11],
			[Vector3(0.5, 0.44, 0), 0.08, 0.09], [Vector3(0.55, 0.58, 0), 0.075, 0.08], [Vector3(0.57, 0.64, 0), 0.05, 0.05]]
	g.loft(spine, 12, 2.0)
	# head: a broad skull to a blunt snout, a jaw line, horns back, spines down the back
	g.loft([[Vector3(0.52, 0.66, 0), 0.05, 0.05], [Vector3(0.58, 0.66, 0), 0.085, 0.075], [Vector3(0.68, 0.62, 0), 0.08, 0.07],
			[Vector3(0.8, 0.57, 0), 0.06, 0.05], [Vector3(0.88, 0.54, 0), 0.05, 0.04], [Vector3(0.91, 0.53, 0), 0.03, 0.025]], 10, 2.3)
	for sd in [-1.0, 1.0]:
		g.paint(Color(1.0, 0.85, 0.2), G.BULB)
		g.ellipsoid(Vector3(0.68, 0.66, sd * 0.065), Vector3(0.022, 0.016, 0.012), 3, 6)
		g.paint(GOLD, G.BRASS)
		g.tube(G.spline([Vector3(0.6, 0.7, sd * 0.05), Vector3(0.54, 0.78, sd * 0.07), Vector3(0.44, 0.83, sd * 0.08)], 3), [0.026, 0.016, 0.003], 6)
		g.paint(Color(0.12, 0.04, 0.04), G.PAINT)
		g.ellipsoid(Vector3(0.9, 0.55, sd * 0.025), Vector3(0.01, 0.008, 0.007), 2, 5)
	g.paint(GOLD, G.BRASS)
	for k in 7:
		var e: Array = spine[k + 2]
		var at: Vector3 = e[0]
		var hh: float = e[2]
		g.tube(PackedVector3Array([at + Vector3(0, hh * 0.8, 0), at + Vector3(-0.04, hh + 0.06, 0)]), [0.03 * (0.5 + hh * 3.0), 0.002], 5)
	# stubby legs with claws
	for sd in [-1.0, 1.0]:
		_leg(g, [Vector3(0.18, -0.06, sd * 0.11), Vector3(0.24, -0.24, sd * 0.13), Vector3(0.34, -0.3, sd * 0.13), Vector3(0.38, -0.4, sd * 0.13), Vector3(0.42, -0.44, sd * 0.13)],
				[0.07, 0.05, 0.04, 0.032, 0.03], body, GOLD, G.BRASS)
		_leg(g, [Vector3(-0.3, -0.06, sd * 0.12), Vector3(-0.28, -0.26, sd * 0.13), Vector3(-0.45, -0.34, sd * 0.13), Vector3(-0.5, -0.46, sd * 0.13), Vector3(-0.54, -0.5, sd * 0.13)],
				[0.08, 0.055, 0.04, 0.032, 0.03], body, GOLD, G.BRASS)
	# bat wings: a gilt arm and three fingers, the membrane two-sided between them
	for sd in [-1.0, 1.0]:
		var sh := Vector3(0.12, 0.16, sd * 0.14)
		var el := Vector3(0.02, 0.44, sd * 0.36)
		var wr := Vector3(-0.14, 0.62, sd * 0.44)
		var tips := [Vector3(-0.62, 0.58, sd * 0.5), Vector3(-0.56, 0.36, sd * 0.47), Vector3(-0.44, 0.18, sd * 0.38)]
		var hip := Vector3(-0.3, 0.12, sd * 0.14)
		g.paint(body, G.PAINT)
		g.tube(G.spline([sh, el, wr], 3), [0.04, 0.03, 0.022], 6)
		for t: Vector3 in tips:
			g.tube(PackedVector3Array([wr, wr.lerp(t, 0.5) + Vector3(0, 0.03, 0), t]), [0.016, 0.011, 0.003], 5)
		g.paint(c[1], G.PAINT)
		g.two_sided = true
		var ring := [sh, el, wr] + tips + [hip]
		var mid := Vector3(-0.2, 0.36, sd * 0.33)
		var nn := (el - sh).cross(tips[1] - sh).normalized()
		for k in ring.size() - 1:
			var p0: Vector3 = ring[k]
			var p1: Vector3 = ring[k + 1]
			if k >= 3 and k < 5:   # (the scallops between the fingers: the membrane sags in from each tip)
				var sag := p0.lerp(p1, 0.5).lerp(wr, 0.18)
				g.tri(mid, p0, sag, nn, nn, nn)
				g.tri(mid, sag, p1, nn, nn, nn)
			else:
				g.tri(mid, p0, p1, nn, nn, nn)
		g.tri(mid, hip, sh, nn, nn, nn)
		g.two_sided = false
	# a black saddle on a gilt cloth
	g.paint(GOLD, G.BRASS)
	g.ellipsoid(Vector3(-0.08, 0.165, 0), Vector3(0.24, 0.04, 0.2), 4, 12)
	g.paint(c[2], G.PAINT)
	g.ellipsoid(Vector3(-0.08, 0.18, 0), Vector3(0.22, 0.045, 0.19), 4, 12)
	g.ellipsoid(Vector3(-0.22, 0.22, 0), Vector3(0.045, 0.045, 0.11), 3, 8)
	g.ellipsoid(Vector3(0.06, 0.205, 0), Vector3(0.035, 0.04, 0.07), 3, 8)


# A bench chariot (origin on the deck, facing +x): floor, seat, back, side panels shaped as wings, a figurehead.
static func _chariot(g: G, which: String) -> void:
	var swan := which == "swan"
	var body := Color(0.97, 0.96, 0.92) if swan else Color(0.45, 0.05, 0.06)
	var trim := GOLD
	g.paint(body, G.PAINT)
	g.box(Transform3D(Basis(), Vector3(0.0, 0.08, 0)), Vector3(1.2, 0.1, 0.74))
	g.box(Transform3D(Basis(), Vector3(-0.3, 0.32, 0)), Vector3(0.42, 0.06, 0.7))
	g.box(Transform3D(Basis(), Vector3(-0.3, 0.2, 0)), Vector3(0.38, 0.2, 0.66))
	g.box(Transform3D(Basis(), Vector3(-0.56, 0.5, 0)), Vector3(0.08, 0.82, 0.74))
	g.box(Transform3D(Basis(), Vector3(0.56, 0.3, 0)), Vector3(0.08, 0.42, 0.74))
	g.paint(Color(0.2, 0.32, 0.6) if swan else Color(0.08, 0.06, 0.06), G.MATTE)
	g.box(Transform3D(Basis(), Vector3(-0.3, 0.365, 0)), Vector3(0.38, 0.03, 0.64))
	# the sides: wings (feathered scallops for the swan, a bat wing's points for the ember chariot)
	var outline := []
	if swan:
		# a swan's wing: the top edge rises to the back in five feather scallops
		outline = [Vector2(-0.6, 0.02), Vector2(0.62, 0.02), Vector2(0.62, 0.36)]
		var crest := [Vector2(0.62, 0.36), Vector2(0.36, 0.5), Vector2(0.1, 0.64), Vector2(-0.16, 0.8), Vector2(-0.42, 0.96), Vector2(-0.66, 1.06)]
		for i in crest.size() - 1:
			var a: Vector2 = crest[i]
			var b: Vector2 = crest[i + 1]
			var nrm := Vector2(-(b - a).y, (b - a).x).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			for q in 3:
				var s := float(q + 1) / 4.0
				outline.append(a.lerp(b, s) + nrm * 0.06 * sin(PI * s))
			outline.append(b)
		outline.append(Vector2(-0.7, 0.7))
	else:
		outline = [Vector2(-0.6, 0.02), Vector2(0.62, 0.02), Vector2(0.62, 0.36), Vector2(0.4, 0.5), Vector2(0.3, 0.62),
				Vector2(0.18, 0.55), Vector2(0.02, 0.78), Vector2(-0.1, 0.68), Vector2(-0.28, 0.96), Vector2(-0.38, 0.84),
				Vector2(-0.62, 1.08), Vector2(-0.66, 0.6)]
	for sd in [-1.0, 1.0]:
		g.paint(body, G.PAINT)
		g.card(Vector3(0, 0, sd * 0.39), Vector3.RIGHT, Vector3.UP, outline, 0.04)
		g.paint(trim, G.BRASS)
		var rim := PackedVector3Array()
		for k in range(2, outline.size()):
			var p: Vector2 = outline[k]
			rim.append(Vector3(p.x, p.y, sd * 0.415))
		g.tube(rim, [0.014], 4, false, true)
		# an oval painting on each side in a gilt ring: heaven's sky for the swan, hell's fire for the ember chariot
		var oval := []
		var ring := PackedVector3Array()
		var o := Vector3(-0.02, 0.15, sd * 0.413)
		for k in 16:
			var t := TAU * float(k) / 16.0
			var p := Vector2(cos(t) * 0.3, 0.17 + sin(t) * 0.16)
			oval.append(p)
			ring.append(o + Vector3(p.x, p.y, sd * 0.003))
		g.paint(Color.WHITE, G.PICTURE, 0.0, 0.0 if swan else 1.0)
		_panel(g, o, Vector3.RIGHT, Vector3.UP, Vector3(0, 0, sd), oval, 0.34)
		g.paint(trim, G.BRASS)
		g.tube(ring, [0.016], 4, true)
	g.paint(trim, G.BRASS)
	g.tube(PackedVector3Array([Vector3(0.6, 0.52, -0.37), Vector3(0.6, 0.52, 0.37)]), [0.022], 6)
	g.tube(PackedVector3Array([Vector3(-0.56, 0.92, -0.37), Vector3(-0.56, 0.92, 0.37)]), [0.022], 6)
	if swan:
		# the swan at the front: breast, an S-curved neck, head and an orange beak with a black knob
		g.paint(body, G.PAINT)
		g.ellipsoid(Vector3(0.66, 0.36, 0), Vector3(0.14, 0.2, 0.2), 5, 12)
		g.tube(G.spline([Vector3(0.7, 0.45, 0), Vector3(0.82, 0.62, 0), Vector3(0.78, 0.86, 0), Vector3(0.68, 1.02, 0), Vector3(0.72, 1.14, 0)], 4),
				G.spline_radii([0.08, 0.055, 0.045, 0.042, 0.045], 4), 10)
		g.ellipsoid(Vector3(0.76, 1.16, 0), Vector3(0.075, 0.055, 0.05), 4, 10)
		g.paint(Color(0.96, 0.5, 0.12), G.PAINT)
		g.tube(PackedVector3Array([Vector3(0.8, 1.15, 0), Vector3(0.88, 1.12, 0), Vector3(0.93, 1.09, 0)]), [0.028, 0.02, 0.006], 8)
		g.paint(Color(0.06, 0.05, 0.05), G.PAINT)
		g.ellipsoid(Vector3(0.815, 1.165, 0), Vector3(0.02, 0.025, 0.03), 3, 6)
		for sd in [-1.0, 1.0]:
			g.ellipsoid(Vector3(0.775, 1.18, sd * 0.042), Vector3(0.01, 0.01, 0.006), 2, 5)
		g.paint(GOLD, G.BRASS)
		g.torus(0.06, 0.012, 0.0, 16, 4, Vector3(0.7, 0.98, 0))
	else:
		# an ember crest at the front: a little horned imp's face over a gilt flame
		g.paint(GOLD, G.BRASS)
		var fl := []
		for k in 13:
			var t := PI * float(k) / 12.0
			var r := 0.34 if k % 2 == 0 else 0.22
			fl.append(Vector2(-cos(t) * r * 0.9, sin(t) * r))
		fl.append(Vector2(0.0, -0.02))
		g.card(Vector3(0.62, 0.5, 0), Vector3.FORWARD, Vector3.UP, fl, 0.03)
		g.paint(Color(0.7, 0.08, 0.06), G.PAINT)
		g.ellipsoid(Vector3(0.68, 0.62, 0), Vector3(0.09, 0.11, 0.12), 5, 10)
		g.paint(Color(1.0, 0.55, 0.1), G.BULB)
		for sd in [-1.0, 1.0]:
			g.ellipsoid(Vector3(0.76, 0.65, sd * 0.045), Vector3(0.012, 0.016, 0.02), 3, 6)
		g.paint(GOLD, G.BRASS)
		for sd in [-1.0, 1.0]:
			g.tube(G.spline([Vector3(0.68, 0.7, sd * 0.07), Vector3(0.7, 0.8, sd * 0.11), Vector3(0.66, 0.88, sd * 0.1)], 3), [0.022, 0.014, 0.002], 6)
