# The monastery cloister (hollow_buildings.gd kind "cloister"; Ted, Dec 13: more holy and unholy buildings for
# map-making, "Stuff that fits the existing styles of current-day or medieval"). A walk-in square cloister in the
# chapel's own stone and kit (ASHLAR walls, CARVED mouldings, DRESSED piers, ROOF slates, Bld.true_arch openings),
# 16 x 16 m, with a chapter room behind it: 22 m front to back in all (the garth's middle sits at z = CZ, so the
# footprint is centred).
#
#   the walks   four walks 2.5 m wide round the garth under lean-to slate roofs that fall to the garth and meet in
#               lapped valleys at the corners; a flat boarded ceiling painted deep blue with gilt stars, cream beams,
#               blue-and-gold bosses where they cross; stone benches along the outer walls
#   the arcade  five round arches a side on paired columns (turned shafts, gilt neck rings, cushion capitals with
#               leaves at the corners, a shared impost) standing on a low wall with a moulded coping; square piers at
#               the corners; the middle arch of each side is open to the floor: the way into the garth
#   the garth   a mown lawn, flagged paths from the four middle arches to an octagonal fountain (a basin of blessed
#               water, a turned column and bowl, a gilt orb under a halo), four raised herb beds
#   the gate    a round-arched gateway in the front wall; over it a bell-cote with the chapel's bell (chapel_bell.gd,
#               gilt, solid, swings and rings when bumped), a gable and, on its crest, the chapel's relic (the monstrance:
#               no cross, Ted, Dec 17: "replace with the appropriate relic we use for all the holy"); a gilt halo over the arch
#   the chapter room  through a round-arched door in the back walk: a marble floor, stone benches round three walls,
#               the abbot's seat under the east window, a gilt-edged lectern and two reading desks (bare: books are
#               props), bare shelving either side of the door, an open timber roof; five unglazed lancets (all in
#               open_windows())
#
# Looks: 0 pale limestone, blue slate; 1 golden sandstone, red-brown slate; 2 overgrown (mossy stone, ivy up the
# walls and piers, a wild lawn); 3 snowbound (snow on the roofs, copings and garth, the fountain frozen).
# Bld draws everything you walk on or bump into and the arcade's arches (so the flicker check sees them); dress()
# adds what is turned or organic (columns, bosses, the fountain's column and bowl, herbs, ivy, snow, the bell, lights).
# Flicker safety: nothing emissive but the chapel's WATER (well under the glow threshold), no light flickers, nothing
# moves but the water's slow ripple and the bell when pushed.
extends RefCounted

const ChapelBell = preload("res://scripts/chapel_bell.gd")
const K = preload("res://scripts/house_kit.gd")

const CZ := 2.5           # the garth's middle (z); everything else is laid out round it
const FY := 0.15          # the walks' floor
const GY := 0.08          # the lawn's top
const O := 8.0            # the outer walls' outer faces (from the garth's middle)
const TW := 0.55          # ...their thickness
const OI := 7.45          # ...their inner faces
const OW_TOP := 6.1       # ...their tops (a parapet over the roofs), under the coping
const AC := 4.7           # the arcade's middle line
const AT := 0.5           # ...its thickness (faces at 4.45, garth, and 4.95, walk)
const CP := 0.375         # the corner piers' half width
const SUP := 0.62         # a pair of columns' share of the arcade (the impost's length less a little)
const DW := 0.7           # the low wall under the arcade
const DC := 0.76          # ...its coping's top: the columns stand here
const SPR := 2.62         # the arches spring here
const AW_TOP := 4.0       # the arcade wall's top (into the roof)
const CPT := 3.95         # the corner piers' tops
const RU0 := 3.92         # the roof's underside over the arcade's garth face
const PITCH := 0.5
const RT := 0.12          # the roof's thickness
const EAVE_D := 4.0       # the roof's eave (over the garth)
const CEIL := 3.55        # the walks' ceiling (underside)
const LONG_D := 6.2       # the walks' long beam
const GATE := [2.0, 3.2]  # the gateway: width, top
const CDOOR := [1.6, 3.0] # the chapter room's door
# the chapter room (z from the garth's middle): outer half width, front (the cloister's back face), back
const RX := 4.3
const RZ0 := -8.0
const RZ1 := -13.3
const RW := 0.5
const RE := 4.6           # its eaves (on the outer faces)
const RWT := 4.84         # its side walls' tops
const RP := 0.8           # its roof's pitch
const ROH := 0.3
const RWIN := [[1, -9.3], [1, -11.5], [-1, -9.3], [-1, -11.5]]   # side lancets [side, z]
const WIN_W := 0.62
const WIN_B := 1.35
const WIN_T := 3.1
const BWIN := [0.8, 1.35, 3.4]   # the east lancet over the abbot's seat: width, sill, top
# the bell-cote over the gate
const BELL_S := 1.1
const BELL_Y := 7.33      # the bell's pivot
const COTE_IN := 0.43     # the opening's half width (the headstock's caps rest 1 cm into the piers)
const COTE_OUT := 0.75
const COTE_SPR := 7.42
const COTE_HEAD := 8.0
const COTE_APEX := 8.65
const LOOKS := ["Monastery cloister (pale limestone)", "Monastery cloister (golden sandstone)", "Monastery cloister (overgrown)", "Monastery cloister (snowbound)"]


static func looks() -> Array:
	return LOOKS


static func pal(look: int) -> Dictionary:
	match look:
		1:
			return {"wall": Color("#d9bd8c"), "roof": Color("#7a4a3c"), "floor": Color("#c4ab86"), "lawn": Color("#fff7ea", 1.0), "gold": Color("#e8c050"),
				"ceil": Color("#22346e"), "beam": Color("#eadcc0"), "soil": Color("#5a4030"), "herb": 0, "snow": false, "ivy": false}
		2:
			return {"wall": Color("#a3a896"), "roof": Color("#3f5a52"), "floor": Color("#98988a"), "lawn": Color("#d7e2c4", 0.0), "gold": Color("#c8a050"),
				"ceil": Color("#25365e"), "beam": Color("#cfc6ae"), "soil": Color("#4a3a2a"), "herb": 1, "snow": false, "ivy": true}
		3:
			return {"wall": Color("#d2cdc4"), "roof": Color("#4a5266"), "floor": Color("#b6afa4"), "lawn": Color("#eef1f6"), "gold": Color("#e8c050"),
				"ceil": Color("#1d3270"), "beam": Color("#e9dfc8"), "soil": Color("#e8ecf2"), "herb": 2, "snow": true, "ivy": false}
	return {"wall": Color("#dcd5c8"), "roof": Color("#4a5266"), "floor": Color("#bdb5a6"), "lawn": Color("#ffffff", 1.0), "gold": Color("#e8c050"),
		"ceil": Color("#1d3270"), "beam": Color("#e9dfc8"), "soil": Color("#4f3a28"), "herb": 0, "snow": false, "ivy": false}


# ---------------------------------------------------------------- layout

static func span() -> float:
	return (2.0 * (AC - CP) - 4.0 * SUP) / 5.0


static func opening_u(k: int) -> float:
	return -(AC - CP) + span() * 0.5 + k * (span() + SUP)


static func support_u(k: int) -> float:
	return -(AC - CP) + span() + SUP * 0.5 + k * (span() + SUP)


# A side's frame: [along, out]. 0 front (+z), 1 right (+x), 2 back, 3 left; each a quarter turn of the one before.
static func ax(s: int) -> Array:
	match s:
		1:
			return [Vector3(0, 0, -1), Vector3(1, 0, 0)]
		2:
			return [Vector3(-1, 0, 0), Vector3(0, 0, -1)]
		3:
			return [Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	return [Vector3(1, 0, 0), Vector3(0, 0, 1)]


static func pt(s: int, u: float, d: float, y: float) -> Vector3:
	var a: Array = ax(s)
	return Vector3(0.0, y, CZ) + a[0] * u + a[1] * d


static func _under(d: float) -> float:   # the lean-to roof's underside, d out from the garth's middle
	return RU0 + PITCH * (d - (AC - AT * 0.5))


# A box in a side's frame (axis-aligned: the frames are quarter turns).
static func _sb(b, m: int, s: int, u0: float, u1: float, d0: float, d1: float, y0: float, y1: float, col: Color, collide := true, grow := Vector3.ONE * 0.004) -> void:
	b.ab(m, pt(s, u0, d0, y0), pt(s, u1, d1, y1), col, collide, grow)


static func _scb(b, s: int, u0: float, u1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	b.solid(pt(s, u0, d0, y0).min(pt(s, u1, d1, y1)), pt(s, u0, d0, y0).max(pt(s, u1, d1, y1)))


# ---------------------------------------------------------------- build(): what you walk on and bump into

static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	var wall: Color = pl["wall"]
	var trim: Color = wall.lightened(0.22)
	var dressed: Color = wall.lightened(0.35)
	var plinth: Color = wall.darkened(0.2)
	var gold: Color = pl["gold"]
	b.true_arch = true
	_outer(b, HB, pl)
	for s in 4:
		_arcade(b, HB, s, wall, trim, dressed)
		_walk(b, HB, s, pl)
		_roof(b, HB, s, pl["roof"])
	for s in 4:   # the corner piers (each stands where two sides meet)
		var c := pt(s, AC, AC, 0.0)
		b.ab(HB.DRESSED, c - Vector3(CP, 0.0, CP), c + Vector3(CP, CPT, CP), dressed)
		b.ab(HB.CARVED, c - Vector3(CP + 0.05, -(SPR - 0.12), CP + 0.05), c + Vector3(CP + 0.05, SPR, CP + 0.05), trim, false)
		b.ab(HB.CARVED, c - Vector3(CP + 0.045, -FY, CP + 0.045), c + Vector3(CP + 0.045, FY + 0.22, CP + 0.045), plinth.lightened(0.15), false)
	_garth(b, HB, pl, trim, dressed)
	_gate(b, HB, pl, trim, dressed, gold)
	_room(b, HB, pl, trim, dressed, plinth, gold)


# The outer walls: a parapet over the roofs, the gateway and the chapter room's door, a plinth, pilaster strips and a
# coping outside.
static func _outer(b, HB, pl: Dictionary) -> void:
	var wall: Color = pl["wall"]
	var trim: Color = wall.lightened(0.22)
	var plinth: Color = wall.darkened(0.2)
	var dressed: Color = wall.lightened(0.35)
	var front := [{"u": 0.0, "w": GATE[0], "b": FY, "t": GATE[1], "k": "arch"}]
	var back := [{"u": 0.0, "w": CDOOR[0], "b": FY, "t": CDOOR[1], "k": "arch"}]
	b.wall(HB.ASHLAR, 0, CZ + O - TW * 0.5, -O, O, 0.0, OW_TOP, TW, front, wall)
	b.wall(HB.ASHLAR, 0, CZ - O + TW * 0.5, -O, O, 0.0, OW_TOP, TW, back, wall)
	for sx: float in [-1.0, 1.0]:
		b.wall(HB.ASHLAR, 1, sx * (O - TW * 0.5), CZ - OI, CZ + OI, 0.0, OW_TOP, TW, [], wall)
	b.frames(0, CZ + O - TW * 0.5, 1.0, TW, front, trim, null, HB.CARVED)
	b.frames(0, CZ - O + TW * 0.5, -1.0, TW, back, trim, null, HB.CARVED)
	# the coping (the front and back ones run over the side ones' ends) and the plinth outside, the same way
	for s in 4:
		var long := s % 2 == 0
		var u1 := O + 0.06 if long else OI - 0.06
		var cop_u := [[-u1, u1]]
		if s == 2:   # (round the chapter room's gable)
			cop_u = [[-u1, -2.3], [2.3, u1]]
		for cu: Array in cop_u:
			_sb(b, HB.CARVED, s, cu[0], cu[1], OI - 0.06, O + 0.06, OW_TOP, OW_TOP + 0.12, trim, false, Vector3.ZERO)
		var pu1 := O + 0.07 if long else O - 0.1
		var pl_u := [[-pu1, pu1]]
		if s == 2:
			pl_u = [[-pu1, -RX - 0.07], [RX + 0.07, pu1]]
		for pu: Array in pl_u:
			_sb(b, HB.DRESSED, s, pu[0], pu[1], O - 0.1, O + 0.07, 0.0, 0.5, plinth, false, Vector3.ZERO)
			_sb(b, HB.CARVED, s, pu[0], pu[1], O - 0.06, O + 0.04, 0.5, 0.57, plinth.lightened(0.2), false, Vector3.ZERO)
		# pilaster strips, one over each pair of columns' line, clear of the gate and the chapter room
		for k in 4:
			var u := support_u(k) * 1.55
			if (s == 0 and absf(u) < 1.9) or (s == 2 and absf(u) < RX + 0.5):
				continue
			_sb(b, HB.DRESSED, s, u - 0.3, u + 0.3, O - 0.14, O + 0.15, 0.0, OW_TOP - 0.25, dressed)
			_sb(b, HB.CARVED, s, u - 0.34, u + 0.34, O - 0.05, O + 0.2, OW_TOP - 0.25, OW_TOP - 0.13, trim, false, Vector3.ZERO)
	# a step out of the gate
	b.ab(HB.PAVED, Vector3(-1.4, 0.0, CZ + O), Vector3(1.4, 0.1, CZ + O + 0.55), plinth)


# One side of the arcade: the low wall, the paired columns (their collision; the turned parts are dress()'s), the
# imposts, the arches and the wall over them up into the roof.
static func _arcade(b, HB, s: int, wall: Color, trim: Color, dressed: Color) -> void:
	var r := span() * 0.5
	var g := AC - AT * 0.5    # the garth face
	var w := AC + AT * 0.5    # the walk face
	var ue := AC - CP
	var mid := span() * 0.5 + SUP   # (the middle arch's supports reach in to here)
	# the low wall (none under the middle arch: the way into the garth), its moulded coping, a threshold
	for sg: float in [-1.0, 1.0]:
		var a0 := minf(sg * ue, sg * (mid - SUP))
		var a1 := maxf(sg * ue, sg * (mid - SUP))
		_sb(b, HB.DRESSED, s, a0, a1, g, w, 0.0, DW, dressed.darkened(0.06))
		_sb(b, HB.CARVED, s, a0 + (0.0 if sg < 0.0 else 0.03), a1 - (0.03 if sg < 0.0 else 0.0), g - 0.04, w + 0.04, DW, DC, trim, false, Vector3(0.0, 0.0, 0.0))
	_sb(b, HB.DRESSED, s, -(mid - SUP), mid - SUP, g, w, 0.0, FY, dressed.darkened(0.1))
	# the supports: two columns under an impost, the wall over it
	for k in 4:
		var uc := support_u(k)
		for cs: float in [-1.0, 1.0]:
			var cu := uc + cs * 0.165
			_sb(b, HB.CARVED, s, cu - 0.14, cu + 0.14, AC - 0.14, AC + 0.14, DC, DC + 0.06, trim.darkened(0.04), false)   # plinth
			_sb(b, HB.CARVED, s, cu - 0.155, cu + 0.155, AC - 0.155, AC + 0.155, 2.49, 2.555, trim, false, Vector3.ZERO)   # abacus
			_scb(b, s, cu - 0.1, cu + 0.1, AC - 0.1, AC + 0.1, DC, SPR)
		_sb(b, HB.CARVED, s, uc - 0.34, uc + 0.34, AC - 0.29, AC + 0.29, 2.555, SPR + 0.002, trim.lightened(0.05), false, Vector3.ZERO)   # impost
		_sb(b, HB.ASHLAR, s, uc - SUP * 0.5, uc + SUP * 0.5, g, w, SPR, AW_TOP, wall)
	# the arches
	for k in 5:
		var uc := opening_u(k)
		arch(b, HB, pt(s, 0.0, 0.0, 0.0), ax(s)[0], ax(s)[1], uc, r, SPR, AW_TOP, g, w, wall, trim, 0.13, 0.03, 13, -1, [k != 0, k != 4])
		# what you bump into: the wall over the arch, stepped round it
		for j in 5:
			var ya := SPR + r * j / 5.0
			var yb := SPR + r * (j + 1) / 5.0
			var ext := sqrt(maxf(0.0, r * r - pow(yb - SPR, 2.0)))
			for sg: float in [-1.0, 1.0]:
				var a0 := uc + sg * ext
				var a1 := uc + sg * r
				_scb(b, s, minf(a0, a1), maxf(a0, a1), g, w, ya, yb)
		_scb(b, s, uc - r, uc + r, g, w, SPR + r, AW_TOP)
	# the cornice under the eaves, on the garth face
	_sb(b, HB.CARVED, s, -ue, ue, g - 0.06, g + 0.02, 3.6, 3.7, trim, false, Vector3.ZERO)


# An arch through a wall from d0 to d1 (out: the way d grows, along: the way u grows), springing at y_spr with radius
# r round uc: the wall over it up to y_top as upright strips, the soffit, and a ring of arch stones standing `proud`
# out of each face (n stones, the middle one a keystone a little bigger). Every face is the builder's, so the flicker
# check sees it.
static func arch(b, HB, o3: Vector3, along: Vector3, out: Vector3, uc: float, r: float, y_spr: float, y_top: float,
		d0: float, d1: float, wall: Color, ring: Color, ring_w: float, proud: float, n: int, soffit := -1, caps := [true, true]) -> void:
	var f := func(u: float, d: float, y: float) -> Vector3:
		return o3 + along * u + out * d + Vector3.UP * y
	var pts: Array = []
	for i in n + 1:
		var a := PI - PI * i / n
		pts.append(Vector2(uc + r * cos(a), y_spr + r * sin(a)))
	var sm: int = HB.CARVED if soffit < 0 else soffit
	for i in n:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		for side: Array in [[d0, -out], [d1, out]]:
			var dd: float = side[0]
			b.quad(HB.ASHLAR, f.call(p.x, dd, p.y), f.call(q.x, dd, q.y), f.call(q.x, dd, y_top), f.call(p.x, dd, y_top), side[1], wall)
		var am := PI - PI * (i + 0.5) / n
		var inn := -(along * cos(am) + Vector3.UP * sin(am))
		b.quad(sm, f.call(p.x, d0, p.y), f.call(q.x, d0, q.y), f.call(q.x, d1, q.y), f.call(p.x, d1, p.y), inn, ring.darkened(0.04))
	# the arch stones on each face
	var key := n / 2
	for side: Array in [[d0, -1.0], [d1, 1.0]]:
		var dw: float = side[0]
		var sg: float = side[1]
		var df: float = dw + sg * proud
		for i in n:
			var a0 := PI - PI * i / n
			var a1 := PI - PI * (i + 1) / n
			var big := ring_w + (0.04 if i == key else 0.0)
			var c0 := Vector2(cos(a0), sin(a0))
			var c1 := Vector2(cos(a1), sin(a1))
			var col := ring.darkened(0.05 * (i % 2)) if i != key else ring.lightened(0.06)
			var pi0 := Vector2(uc, y_spr) + c0 * r
			var pi1 := Vector2(uc, y_spr) + c1 * r
			var po0 := Vector2(uc, y_spr) + c0 * (r + big)
			var po1 := Vector2(uc, y_spr) + c1 * (r + big)
			var am := (a0 + a1) * 0.5
			var radial := along * cos(am) + Vector3.UP * sin(am)
			b.quad(HB.CARVED, f.call(pi0.x, df, pi0.y), f.call(pi1.x, df, pi1.y), f.call(po1.x, df, po1.y), f.call(po0.x, df, po0.y), out * sg, col)
			b.quad(HB.CARVED, f.call(pi0.x, dw, pi0.y), f.call(pi1.x, dw, pi1.y), f.call(pi1.x, df, pi1.y), f.call(pi0.x, df, pi0.y), -radial, col)
			b.quad(HB.CARVED, f.call(po0.x, dw, po0.y), f.call(po1.x, dw, po1.y), f.call(po1.x, df, po1.y), f.call(po0.x, df, po0.y), radial, col)
			if (i == 0 and caps[0]) or (i == n - 1 and caps[1]):   # (the ends, sitting on the impost; none inside a corner pier)
				var pa := pi0 if i == 0 else pi1
				var pb := po0 if i == 0 else po1
				b.quad(HB.CARVED, f.call(pa.x, dw, pa.y), f.call(pb.x, dw, pb.y), f.call(pb.x, df, pb.y), f.call(pa.x, df, pa.y), Vector3.DOWN, col)
		# the keystone's two sides where it stands past its neighbours
		for e in 2:
			var a := PI - PI * (key + e) / n
			var c := Vector2(cos(a), sin(a))
			var p0 := Vector2(uc, y_spr) + c * (r + ring_w)
			var p1 := Vector2(uc, y_spr) + c * (r + ring_w + 0.04)
			var tang := (along * -sin(a) + Vector3.UP * cos(a)) * (1.0 if e == 0 else -1.0)
			b.quad(HB.CARVED, f.call(p0.x, dw, p0.y), f.call(p1.x, dw, p1.y), f.call(p1.x, df, p1.y), f.call(p0.x, df, p0.y), tang, ring.lightened(0.06))


# A walk: its flagged floor, the boarded ceiling and its beams, a bench along the outer wall.
static func _walk(b, HB, s: int, pl: Dictionary) -> void:
	var w := AC + AT * 0.5
	var long := s % 2 == 0
	var ue := OI if long else w     # the front and back walks run into the corners
	var floor_col: Color = pl["floor"]
	_sb(b, HB.PAVED, s, -ue, ue, w, OI, 0.0, FY, floor_col)
	# the ceiling: boards painted deep blue (gilt stars on them: dress()), cream beams across at every pair of columns
	# and the corners, a long beam down the middle (its top a little up into the boards)
	var cu := OI + 0.02 if long else w - 0.02
	_sb(b, HB.PLANKS, s, -cu, cu, w - 0.02, OI + 0.02, CEIL, CEIL + 0.06, pl["ceil"])
	var beam: Color = pl["beam"]
	for u: float in _beam_us():
		_sb(b, HB.TIMBER, s, u - 0.08, u + 0.08, w - 0.02, OI + 0.02, CEIL - 0.2, CEIL, beam)
	var lu := OI + 0.01 if long else LONG_D - 0.08
	_sb(b, HB.TIMBER, s, -lu, lu, LONG_D - 0.07, LONG_D + 0.07, CEIL - 0.17, CEIL + 0.01, beam.darkened(0.04))
	# the bench (broken at the gate and the chapter room's door)
	var bu := [[-OI + 0.55, OI - 0.55]] if long else [[-AC + 0.4, AC - 0.4]]
	if s == 0 or s == 2:
		bu = [[-OI + 0.55, -1.5], [1.5, OI - 0.55]]
	var stone: Color = pl["wall"].lightened(0.3)
	for e: Array in bu:
		_sb(b, HB.DRESSED, s, e[0], e[1], OI - 0.42, OI, FY, FY + 0.38, stone.darkened(0.05))
		_sb(b, HB.CARVED, s, e[0] - 0.03, e[1] + 0.03, OI - 0.46, OI + 0.004, FY + 0.38, FY + 0.45, stone, false, Vector3.ZERO)


static func _beam_us() -> Array:
	return [-AC, support_u(0), support_u(1), support_u(2), support_u(3), AC]


# A walk's lean-to roof: a slab falling to the garth, cut on the diagonals where it meets its neighbours in a valley,
# slates lapped in courses on it (the courses of two roofs weave at the valley), what you bump into.
static func _roof(b, HB, s: int, col: Color) -> void:
	var a: Array = ax(s)
	var along: Vector3 = a[0]
	var out: Vector3 = a[1]
	var sl := sqrt(1.0 + PITCH * PITCH)
	var tv := RT * sl
	var d1 := OI + 0.02
	var bl := [pt(s, -EAVE_D, EAVE_D, _under(EAVE_D)), pt(s, EAVE_D, EAVE_D, _under(EAVE_D)), pt(s, d1, d1, _under(d1)), pt(s, -d1, d1, _under(d1))]
	var tl: Array = []
	for p: Vector3 in bl:
		tl.append(p + Vector3.UP * tv)
	var nrm := (Vector3.UP - out * PITCH) / sl
	var dir := (out + Vector3.UP * PITCH) / sl
	var bas := Basis(along, nrm, dir)
	b.quad(HB.ROOF, tl[0], tl[1], tl[2], tl[3], nrm, col, bas)
	b.quad(HB.ROOF, bl[0], bl[1], bl[2], bl[3], -nrm, col, bas)
	b.quad(HB.ROOF, bl[0], bl[1], tl[1], tl[0], -out, col, bas)
	b.quad(HB.ROOF, bl[2], bl[3], tl[3], tl[2], out, col, bas)
	b.quad(HB.ROOF, bl[1], bl[2], tl[2], tl[1], (along - out).normalized(), col, bas)
	b.quad(HB.ROOF, bl[3], bl[0], tl[0], tl[3], (-along - out).normalized(), col, bas)
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(bl + tl)
	b.shapes.append([sh, Transform3D()])
	# the courses (as hollow_buildings.gd `_slate_courses` lays them)
	var lip := 0.035
	var row := 0.3
	var tilt := atan(lip / row)
	var thick := 0.05
	var up := nrm * cos(tilt) + dir * sin(tilt)
	var alongs := dir * cos(tilt) - nrm * sin(tilt)
	var e: Vector3 = pt(s, 0.0, EAVE_D, _under(EAVE_D)) + Vector3.UP * tv
	var total := (d1 - EAVE_D) * sl
	var k := 0
	var sk := -0.03
	while sk < total - 0.05:
		var reach := minf(row + 0.06, total - sk + 0.01) if k > 0 else row + 0.09
		var low := e + dir * sk + nrm * lip
		var dm := EAVE_D + (sk + reach * 0.5) / sl
		var length := 2.0 * dm + 0.016 * (k % 2)
		b.box(HB.ROOF, low + alongs * reach * 0.5 - up * thick * 0.5, Vector3(length, thick, reach), Color(col, 0.5), false, Basis(along, up, alongs))
		sk += row if k > 0 else row + 0.03
		k += 1


# The garth: the lawn and the herb beds' soil (drawn by dress()), flagged paths, raised beds, the fountain's basin.
static func _garth(b, HB, pl: Dictionary, trim: Color, dressed: Color) -> void:
	var g := AC - AT * 0.5
	b.solid(Vector3(-g, 0.0, CZ - g), Vector3(g, GY, CZ + g))
	for s in 4:
		_sb(b, HB.PAVED, s, -0.55, 0.55, 1.36, g, 0.0, 0.095, pl["floor"].lightened(0.05))
	for c: Vector2 in _beds():
		var x0 := c.x - 0.9
		var x1 := c.x + 0.9
		var z0 := CZ + c.y - 0.9
		var z1 := CZ + c.y + 0.9
		# (the edging's four sides: drawn by finish2_b14.gd, with the soil and the herbs, Dec 24)
		b.solid(Vector3(x0, 0.0, z0), Vector3(x1, 0.32, z0 + 0.12))
		b.solid(Vector3(x0, 0.0, z1 - 0.12), Vector3(x1, 0.32, z1))
		b.solid(Vector3(x0, 0.0, z0 + 0.12), Vector3(x0 + 0.12, 0.32, z1 - 0.12))
		b.solid(Vector3(x1 - 0.12, 0.0, z0 + 0.12), Vector3(x1, 0.32, z1 - 0.12))
		b.solid(Vector3(x0 + 0.12, 0.0, z0 + 0.12), Vector3(x1 - 0.12, 0.26, z1 - 0.12))
	# the fountain: an octagonal plinth, a basin of blessed water (frozen in the snow), its column and bowl in dress()
	var c3 := Vector3(0.0, 0.0, CZ)
	_oct_prism(b, HB.DRESSED, c3, 1.5, 0.0, 0.12, dressed.darkened(0.05), true)
	var rim_o := 1.3
	var rim_i := 1.1
	var top := 0.62
	var wy := 0.5
	var stone: Color = trim
	var ptsa := _oct(rim_o)
	var ptsi := _oct(rim_i)
	for j in 8:
		var a0: Vector2 = ptsa[j]
		var a1: Vector2 = ptsa[(j + 1) % 8]
		var i0: Vector2 = ptsi[j]
		var i1: Vector2 = ptsi[(j + 1) % 8]
		var nm := Vector3((a0.x + a1.x) * 0.5, 0.0, (a0.y + a1.y) * 0.5).normalized()
		b.quad(HB.CARVED, c3 + Vector3(a0.x, 0.12, a0.y), c3 + Vector3(a1.x, 0.12, a1.y), c3 + Vector3(a1.x, top, a1.y), c3 + Vector3(a0.x, top, a0.y), nm, stone)
		b.quad(HB.CARVED, c3 + Vector3(i0.x, wy - 0.2, i0.y), c3 + Vector3(i1.x, wy - 0.2, i1.y), c3 + Vector3(i1.x, top, i1.y), c3 + Vector3(i0.x, top, i0.y), -nm, stone.darkened(0.06))
		b.quad(HB.CARVED, c3 + Vector3(a0.x, top, a0.y), c3 + Vector3(a1.x, top, a1.y), c3 + Vector3(i1.x, top, i1.y), c3 + Vector3(i0.x, top, i0.y), Vector3.UP, stone.lightened(0.06))
		var rim := ConvexPolygonShape3D.new()
		rim.points = PackedVector3Array([c3 + Vector3(a0.x, 0.12, a0.y), c3 + Vector3(a1.x, 0.12, a1.y), c3 + Vector3(i0.x, 0.12, i0.y), c3 + Vector3(i1.x, 0.12, i1.y),
				c3 + Vector3(a0.x, top, a0.y), c3 + Vector3(a1.x, top, a1.y), c3 + Vector3(i0.x, top, i0.y), c3 + Vector3(i1.x, top, i1.y)])
		b.shapes.append([rim, Transform3D()])
	var frozen: bool = pl["snow"]
	for j in range(1, 7):
		var p0: Vector2 = ptsi[0]
		var p1: Vector2 = ptsi[j]
		var p2: Vector2 = ptsi[j + 1]
		if frozen:
			b.tri(HB.MARBLE, c3 + Vector3(p0.x, wy, p0.y), c3 + Vector3(p1.x, wy, p1.y), c3 + Vector3(p2.x, wy, p2.y), Vector3.UP, Color("#d6e6f0"))
		else:
			b.tri(HB.WATER, c3 + Vector3(p0.x, wy, p0.y), c3 + Vector3(p1.x, wy, p1.y), c3 + Vector3(p2.x, wy, p2.y), Vector3.UP, Color("#7fd0ff"))
	var water := ConvexPolygonShape3D.new()
	var wp := PackedVector3Array()
	for p: Vector2 in ptsi:
		wp.append(c3 + Vector3(p.x, 0.12, p.y))
		wp.append(c3 + Vector3(p.x, wy, p.y))
	water.points = wp
	b.shapes.append([water, Transform3D()])
	# the column and the bowl
	b.solid(c3 + Vector3(-0.17, wy, -0.17), c3 + Vector3(0.17, 2.0, 0.17))
	var bowl := ConvexPolygonShape3D.new()
	var bp := PackedVector3Array()
	for p: Vector2 in _oct(0.56):
		bp.append(c3 + Vector3(p.x, 1.32, p.y))
		bp.append(c3 + Vector3(p.x, 1.6, p.y))
	bowl.points = bp
	b.shapes.append([bowl, Transform3D()])


static func _beds() -> Array:
	return [Vector2(-3.05, -3.05), Vector2(3.05, -3.05), Vector2(-3.05, 3.05), Vector2(3.05, 3.05)]


static func _oct(r: float) -> Array:
	var out: Array = []
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func _oct_prism(b, m: int, c3: Vector3, r: float, y0: float, y1: float, col: Color, collide: bool) -> void:
	var p := _oct(r)
	for j in 8:
		var a0: Vector2 = p[j]
		var a1: Vector2 = p[(j + 1) % 8]
		var nm := Vector3((a0.x + a1.x) * 0.5, 0.0, (a0.y + a1.y) * 0.5).normalized()
		b.quad(m, c3 + Vector3(a0.x, y0, a0.y), c3 + Vector3(a1.x, y0, a1.y), c3 + Vector3(a1.x, y1, a1.y), c3 + Vector3(a0.x, y1, a0.y), nm, col)
	for j in range(1, 7):
		var p0: Vector2 = p[0]
		var p1: Vector2 = p[j]
		var p2: Vector2 = p[j + 1]
		b.tri(m, c3 + Vector3(p0.x, y1, p0.y), c3 + Vector3(p1.x, y1, p1.y), c3 + Vector3(p2.x, y1, p2.y), Vector3.UP, col)
	if collide:
		var sh := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for q: Vector2 in p:
			pts.append(c3 + Vector3(q.x, y0, q.y))
			pts.append(c3 + Vector3(q.x, y1, q.y))
		sh.points = pts
		b.shapes.append([sh, Transform3D()])


# The bell-cote over the gate: two piers on the coping, an arched head, a gable with a coping and a stone finial for the
# relic to stand on (dress() draws it: RELIC_S, the chapel's monstrance). The bell itself is chapel_bell.gd's, hung by
# dress().
static func _gate(b, HB, pl: Dictionary, trim: Color, dressed: Color, _gold: Color) -> void:
	var z0 := CZ + OI
	var z1 := CZ + O
	var y0 := OW_TOP + 0.12
	for sx: float in [-1.0, 1.0]:
		b.ab(HB.DRESSED, Vector3(sx * COTE_IN, y0, z0), Vector3(sx * COTE_OUT, COTE_HEAD, z1), dressed)
		b.ab(HB.CARVED, Vector3(sx * (COTE_IN - 0.03), COTE_SPR - 0.1, z0 - 0.04), Vector3(sx * (COTE_OUT + 0.04), COTE_SPR, z1 + 0.04), trim, false, Vector3.ZERO)
	arch(b, HB, Vector3(0.0, 0.0, 0.0), Vector3.RIGHT, Vector3.BACK, 0.0, COTE_IN, COTE_SPR, COTE_HEAD, z0, z1, dressed, trim, 0.1, 0.025, 9)
	b.solid(Vector3(-COTE_IN, COTE_SPR + COTE_IN * 0.6, z0), Vector3(COTE_IN, COTE_HEAD, z1))
	b.gable(HB.DRESSED, true, z0, z1, COTE_OUT, COTE_HEAD, COTE_APEX, dressed)
	var sl := atan2(COTE_APEX - COTE_HEAD, COTE_OUT)
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(sx * (COTE_OUT + 0.06), COTE_HEAD - 0.06 * tan(sl), 0.0)
		var r := Vector3(0.0, COTE_APEX, 0.0)
		var nrm := Vector3(sx * sin(sl), cos(sl), 0.0)
		b.box(HB.CARVED, (e + r) * 0.5 + nrm * 0.06 + Vector3(0, 0, (z0 + z1) * 0.5), Vector3(e.distance_to(r) + 0.06, 0.12, z1 - z0 + 0.12 + 0.01 * sx), trim, false,
				Basis(Vector3(0, 0, 1), -sx * sl))
	b.ab(HB.CARVED, Vector3(-0.1, COTE_APEX + 0.02, (z0 + z1) * 0.5 - 0.1), Vector3(0.1, COTE_APEX + 0.16, (z0 + z1) * 0.5 + 0.1), trim, false, Vector3.ZERO)
	b.solid(Vector3(-COTE_OUT, COTE_HEAD, z0), Vector3(COTE_OUT, COTE_HEAD + 0.3, z1))
	b.hi.y = maxf(b.hi.y, COTE_APEX + 0.16 + RELIC_H * RELIC_S)


# The chapter room behind the back walk: walls, lancets, a gable roof on an open truss, a marble floor, benches round
# three walls and the abbot's seat, a lectern, two reading desks, bare shelving.
static func _room(b, HB, pl: Dictionary, trim: Color, dressed: Color, plinth: Color, gold: Color) -> void:
	var wall: Color = pl["wall"]
	var zf := CZ + RZ0
	var zb := CZ + RZ1
	var hx := RX - RW          # the inner faces
	var zbi := zb + RW
	for sx: float in [-1.0, 1.0]:
		var ops: Array = []
		for w: Array in RWIN:
			if float(w[0]) == sx:
				ops.append({"u": CZ + float(w[1]), "w": WIN_W, "b": WIN_B, "t": WIN_T, "k": "arch"})
		b.wall(HB.ASHLAR, 1, sx * (RX - RW * 0.5), zbi, zf, 0.0, RWT, RW, ops, wall)
		b.frames(1, sx * (RX - RW * 0.5), sx, RW, ops, trim, null, HB.CARVED)
	var bops := [{"u": 0.0, "w": BWIN[0], "b": BWIN[1], "t": BWIN[2], "k": "arch"}]
	b.wall(HB.ASHLAR, 0, zb + RW * 0.5, -RX, RX, 0.0, RE, RW, bops, wall)
	b.frames(0, zb + RW * 0.5, -1.0, RW, bops, trim, null, HB.CARVED)
	# the plinth outside (the back one runs over the sides' ends)
	b.ab(HB.DRESSED, Vector3(-RX - 0.07, 0.0, zb - 0.07), Vector3(RX + 0.07, 0.5, zb + 0.1), plinth, false, Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		var xa := sx * (RX - 0.1)
		var xb := sx * (RX + 0.07)
		b.ab(HB.DRESSED, Vector3(minf(xa, xb), 0.0, zb + 0.1), Vector3(maxf(xa, xb), 0.5, zf + 0.05), plinth, false, Vector3.ZERO)
	# the roof and its gables
	var ridge := _room_roof(b, HB, pl["roof"])
	b.gable(HB.ASHLAR, true, zbi, zb, RX, RE, ridge, wall)
	b.gable(HB.ASHLAR, true, CZ - OI - 0.02, zf + 0.02, RX, RE, ridge, wall)
	var sl := atan(RP)
	for sx: float in [-1.0, 1.0]:   # copings up both gables' slopes
		for gz: Array in [[zb - 0.08, zbi - 0.12], [CZ - OI + 0.08, CZ - OI - 0.32]]:
			var e := Vector3(sx * (RX + 0.04), RE - 0.04 * RP, 0.0)
			var r := Vector3(0.0, ridge, 0.0)
			var nrm := Vector3(sx * sin(sl), cos(sl), 0.0)
			var off := 0.2 * sqrt(1.0 + RP * RP) * cos(sl) + 0.07
			var za: float = gz[0]
			var zz: float = gz[1]
			b.box(HB.CARVED, (e + r) * 0.5 + nrm * off + Vector3(0, 0, (za + zz) * 0.5), Vector3(e.distance_to(r) + 0.1, 0.13, absf(zz - za) + 0.006 * sx), trim, false,
					Basis(Vector3(0, 0, 1), -sx * sl))
	b.hi.y = maxf(b.hi.y, COTE_APEX + 0.16 + RELIC_H * RELIC_S)
	# the floor (diagonal marble, the chapel's), the threshold through the cloister wall is the wall's own sill
	b.ab(HB.CHECKER, Vector3(-hx, 0.0, zbi), Vector3(hx, FY, zf), Color("#e6dfd0"))
	# benches round the walls, the abbot's seat in the middle of the back one
	var bench: Color = dressed.darkened(0.04)
	var btop := FY + 0.45
	for e: Array in [[-hx, -0.62], [0.62, hx]]:
		b.ab(HB.DRESSED, Vector3(e[0], FY, zbi), Vector3(e[1], btop - 0.07, zbi + 0.45), bench)
		b.ab(HB.CARVED, Vector3(e[0] + 0.004, btop - 0.07, zbi - 0.004), Vector3(e[1], btop, zbi + 0.49), bench.lightened(0.08), false, Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		var xa := sx * hx
		var xb := sx * (hx - 0.45)
		b.ab(HB.DRESSED, Vector3(minf(xa, xb), FY, zbi + 0.45), Vector3(maxf(xa, xb), btop - 0.07, zf - 0.6), bench)
		var xc := sx * (hx - 0.49)
		b.ab(HB.CARVED, Vector3(minf(xa, xc) + (0.004 if sx < 0.0 else 0.0), btop - 0.07, zbi + 0.49), Vector3(maxf(xa, xc) - (0.004 if sx > 0.0 else 0.0), btop, zf - 0.6), bench.lightened(0.08), false, Vector3.ZERO)
	# the abbot's seat, the lectern and two reading desks: what you bump into and stand on (drawn by finish2_b14.gd, Dec 24;
	# their desks slope: a book is a prop, so none lies on them)
	b.solid(Vector3(-0.62, FY, zbi), Vector3(0.62, FY + 0.12, zbi + 0.8))
	b.solid(Vector3(-0.5, FY + 0.12, zbi), Vector3(0.5, FY + 0.6, zbi + 0.58))
	b.solid(Vector3(-0.5, FY + 0.6, zbi), Vector3(0.5, WIN_B - 0.05, zbi + 0.12))
	for sx: float in [-1.0, 1.0]:
		b.solid(Vector3(sx * 0.5 - 0.06, FY + 0.13, zbi + 0.01), Vector3(sx * 0.5 + 0.06, FY + 0.88, zbi + 0.6))
	var lc := Vector3(0.0, 0.0, CZ - 10.2)
	b.solid(lc + Vector3(-0.38, FY, -0.38), lc + Vector3(0.38, FY + 0.1, 0.38))
	b.solid(lc + Vector3(-0.1, FY + 0.1, -0.1), lc + Vector3(0.1, 1.08, 0.1))
	_desk(b, lc + Vector3(0.0, 1.08, 0.0), 0.62, 0.46, 0.5)
	for sx: float in [-1.0, 1.0]:
		var dc := Vector3(sx * 2.1, FY, CZ - 10.6)
		b.solid(dc + Vector3(-0.52, 0.0, -0.24), dc + Vector3(0.52, 0.86, 0.24))
		_desk(b, dc + Vector3(0.0, 0.86, 0.0), 1.1, 0.5, 0.36)
	# bare shelving either side of the door, against the cloister wall
	var sh_oak := Color("#6e4a2e")
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * 1.25
		var x1 := sx * 3.45
		var lo := minf(x0, x1)
		var hi := maxf(x0, x1)
		for ux: float in [lo, (lo + hi) * 0.5, hi]:
			HB._timber(b, Vector3(ux - 0.035, FY, zf - 0.36), Vector3(ux + 0.035, 2.35, zf - 0.005), sh_oak.darkened(0.08), true)
		for yy: float in [0.3, 0.78, 1.26, 1.74, 2.22]:
			b.ab(HB.PLANKS, Vector3(lo + 0.035, FY + yy, zf - 0.35), Vector3((lo + hi) * 0.5 - 0.035, FY + yy + 0.035, zf - 0.036), sh_oak)
			b.ab(HB.PLANKS, Vector3((lo + hi) * 0.5 + 0.035, FY + yy, zf - 0.35), Vector3(hi - 0.035, FY + yy + 0.035, zf - 0.036), sh_oak)
		b.ab(HB.PLANKS, Vector3(lo + 0.01, FY + 0.03, zf - 0.03), Vector3(hi - 0.01, 2.31, zf - 0.014), sh_oak.darkened(0.18), false, Vector3.ZERO)
		b.ab(HB.TIMBER, Vector3(lo - 0.06, 2.35, zf - 0.4), Vector3(hi + 0.06, 2.41, zf - 0.008), sh_oak.darkened(0.04), false, Vector3.ZERO)
	# the truss and its timbers (as the chapel's)
	var wood := Color(HB.WOOD_DARK)
	var top := RWT
	for sx: float in [-1.0, 1.0]:   # wall plates on the inner top edges
		HB._timber(b, Vector3(sx * (hx + 0.02), top - 0.02, zbi + 0.01), Vector3(sx * (hx - 0.18), top + 0.2, zf - 0.01), wood.darkened(0.1), true)
	var und := func(x: float) -> float:
		return ridge - RP * absf(x)
	HB._timber(b, Vector3(-0.07, und.call(0.0) - 0.34, zbi + 0.01), Vector3(0.07, und.call(0.0) - 0.02, zf - 0.01), wood.darkened(0.05), true)
	var drop := 0.07 * sqrt(1.0 + RP * RP)
	for tz: float in [CZ - 10.4]:
		b.ab_solid(HB.TIMBER, Vector3(-hx, top - 0.26, tz - 0.12), Vector3(hx, top - 0.03, tz + 0.12), wood)
		HB._timber(b, Vector3(-0.08, top - 0.03, tz - 0.08), Vector3(0.08, und.call(0.0) - 0.33, tz + 0.08), wood, true)
		for sx: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(sx * hx, top - 0.264, tz), Vector3(-sx, 0, 0), wood, trim, 0.6, 0, HB.CARVED)
			HB._beam(b, Vector3(sx * (hx - 0.02), und.call(hx - 0.02) - drop, tz), Vector3(sx * 0.02, und.call(0.02) - drop, tz), wood, Vector2(0.14 if sx > 0.0 else 0.132, 0.14))
			HB._beam(b, Vector3(sx * 0.08, top + 0.12, tz), Vector3(sx * 1.6, und.call(1.6) - drop - 0.06, tz), wood, Vector2(0.1 if sx > 0.0 else 0.092, 0.11))


# A sloping desk top on `at` (the middle of its foot): w wide, deep, rising `rise` m towards the back: what you stand on.
static func _desk(b, at: Vector3, w: float, deep: float, rise: float) -> void:
	b.solid(at + Vector3(-w * 0.5, -0.02, -deep * 0.5), at + Vector3(w * 0.5, rise * 0.4 + 0.08, deep * 0.5))


# The chapter room's gable roof (as Bld.gable_roof, but over the room's own middle), slates lapped in courses.
static func _room_roof(b, HB, col: Color) -> float:
	var half := RX
	var th := 0.2
	var z0 := CZ - OI - 0.04
	var z1 := CZ + RZ1 - ROH
	var length := z0 - z1
	var zc := (z0 + z1) * 0.5
	var ridge := RE + half * RP
	for sg: float in [-1.0, 1.0]:
		var e := Vector3(sg * (half + ROH), RE - ROH * RP, zc)
		var r := Vector3(0.0, ridge, zc)
		var dir := (r - e).normalized()
		var nrm := Vector3.BACK.cross(dir)
		if nrm.y < 0.0:
			nrm = -nrm
		var bas := Basis(Vector3.BACK, nrm, Vector3.BACK.cross(nrm))
		var L := e.distance_to(r) + th * RP * 0.5
		var cc := (e + r) * 0.5 + nrm * th * 0.5 + dir * th * RP * 0.25
		b.box(HB.ROOF, cc, Vector3(length - (0.008 if sg < 0.0 else 0.0), th, L), col, true, bas)
	var cy := ridge + th / cos(atan(RP)) + 0.02
	b.box(HB.TRIM, Vector3(0, cy, zc), Vector3(0.36, 0.22, length + 0.04), col.darkened(0.3), false)
	b.solid(Vector3(-0.18, ridge + 0.02, zc - length * 0.5 - 0.02), Vector3(0.18, cy + 0.11, zc + length * 0.5 + 0.02))   # (solid to its top, as Bld.gable_roof's: Dec 20)
	# courses
	var sl := sqrt(1.0 + RP * RP)
	var total := (half + ROH) * sl
	var lip := 0.035
	var row := 0.3
	var tilt := atan(lip / row)
	var thick := 0.05
	for sg: float in [-1.0, 1.0]:
		var dir := Vector3(-sg, RP, 0.0) / sl
		var nrm := Vector3(sg * RP, 1.0, 0.0) / sl
		var along := dir * cos(tilt) - nrm * sin(tilt)
		var up := nrm * cos(tilt) + dir * sin(tilt)
		var e := Vector3(sg * (half + ROH), RE - ROH * RP, zc) + nrm * th
		var sk := -0.03
		var k := 0
		while sk < total - 0.08:
			var reach := minf(row + 0.06, total - sk + 0.02) if k > 0 else row + 0.09
			var low := e + dir * sk + nrm * lip
			b.box(HB.ROOF, low + along * reach * 0.5 - up * thick * 0.5, Vector3(length + 0.02 + 0.016 * (k % 2), thick, reach), Color(col, 0.5), false, Basis(Vector3.BACK, up, along))
			sk += row if k > 0 else row + 0.03
			k += 1
	return ridge


# Every lancet is unglazed: [the middle of the clear opening on its sill, out].
static func open_windows(_look: int) -> Array:
	var out: Array = []
	for w: Array in RWIN:
		var sx := float(w[0])
		out.append([Vector3(sx * (RX - RW * 0.5), WIN_B, CZ + float(w[1])), Vector3(sx, 0.0, 0.0)])
	out.append([Vector3(0.0, BWIN[1], CZ + RZ1 + RW * 0.5), Vector3(0.0, 0.0, -1.0)])
	return out


# ---------------------------------------------------------------- dress(): the turned and the growing

static var _cache := {}

const RELIC_S := 0.9      # the relic on the bell-cote's crest, times the chapel's own size (angel_school_outside.gd relic())
const RELIC_H := 0.87     # ...and how tall it stands at that size 1 (foot to the tips of its rays)
const LAWN := 1000
const SOIL := 1001
const LEAF := 1002
const SNOW := 1003


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var HB = load("res://scripts/hollow_buildings.gd")
	var low: bool = load("res://scripts/graphics.gd").quality <= 0
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		var sts := {}
		var rng := RandomNumberGenerator.new()
		rng.seed = 1213
		var pl := pal(look)
		_columns(sts, HB, pl)
		_bosses(sts, HB, pl)
		_fountain(sts, HB, pl)
		_lawn(sts, pl, rng)
		_halo(sts, HB, Vector3(0.0, 4.15, CZ + O + 0.06), 0.36, 0.035, pl["gold"])
		if pl["ivy"]:
			_ivy(sts, rng)
		var mesh := ArrayMesh.new()
		var keys: Array = sts.keys()
		keys.sort()
		for m: int in keys:
			var st: SurfaceTool = sts[m]
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _garden(m - LAWN, low) if m >= LAWN else HB._mat(m, low))
		# the relic on the bell-cote's crest (the chapel's own, as the corner shop's register and the school's pediment
		# have it: its buckets are "ch_*", drawn with the chapel's shader so its star twinkles as the chapel's does)
		var kd := {}
		var cz := CZ + (OI + O) * 0.5
		load("res://scripts/angel_school_outside.gd").relic(kd, Vector3(0.0, COTE_APEX + 0.16, cz), RELIC_S, pl["gold"], Basis())
		var names: Array = kd.keys()
		names.sort()
		for rm: String in names:
			var rs: SurfaceTool = kd[rm]
			rs.index()
			rs.generate_normals()
			rs.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, load("res://scripts/chapel_dress.gd").material(rm.substr(3), low))
		_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	load("res://scripts/finish2_b14.gd").cloister(root, look, pal(look), _beds(), _weeds, _ivies if pal(look)["ivy"] else [])   # (the herb beds, the weeds, the ivy, the abbot's seat, the desks)
	load("res://scripts/finish2_b19_weather.gd").cloister(root, look)   # (the snow with its drifts and icicles; the ivy's mass and the moss: Dec 24)
	_tufts(root, look)
	var bell := ChapelBell.new()
	bell.name = "Bell"
	bell.solid = true
	bell.segments = 16
	bell.gilt = true
	bell.position = Vector3(0.0, BELL_Y, CZ + (OI + O) * 0.5)
	bell.scale = Vector3.ONE * BELL_S
	root.add_child(bell)
	# soft warm light in the walks and the chapter room (no specular, no fog, no shadows: house_kit.gd light())
	for s in 4:
		K.light(root, pt(s, 0.0, LONG_D, 2.9), Color(1.0, 0.9, 0.72), 0.32, 6.5)
	K.light(root, Vector3(0.0, 3.2, CZ - 9.6), Color(1.0, 0.88, 0.68), 0.42, 6.0)
	K.light(root, Vector3(0.0, 3.0, CZ - 12.0), Color(1.0, 0.9, 0.72), 0.32, 4.5)


static var _tuft_cache := {}


# The grass blocks' own tufts on the lawn (Dec 14, with the lawn's new grass): as many a square metre as a grass
# block puts down at this quality (none on Low), off the paths, the fountain's plinth and the beds, the look's tint on
# them; kept short where the lawn is mown, longer and thicker overgrown. None in the snow.
static func _tufts(root: Node3D, look: int) -> void:
	var q: int = load("res://scripts/graphics.gd").quality
	var pl := pal(look)
	if q <= 0 or pl["snow"]:
		return
	var key := "%d_%d" % [look, mini(q, 2)]
	if not _tuft_cache.has(key):
		var GB = load("res://scripts/ground_block.gd")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7741 + look
		var wild: bool = pl["lawn"].a < 0.5   # (no mowing stripes: overgrown)
		var g := AC - AT * 0.5 - 0.12
		var area := (g * 2.0) * (g * 2.0)
		var per := (15.0 if q >= 2 else 5.0) * (0.72 if wild else 1.0)   # (overgrown: fewer but bigger, under its 60k)
		var tint: Color = pl["lawn"]
		var xf := []
		var cols := []
		for i in int(area * per):
			var x := rng.randf_range(-g, g)
			var z := rng.randf_range(-g, g)
			if absf(x) < 0.7 or absf(z) < 0.7 or Vector2(x, z).length() < 1.65:
				continue   # (the paths, the fountain's plinth)
			if absf(absf(x) - 3.05) < 0.98 and absf(absf(z) - 3.05) < 0.98:
				continue   # (the beds)
			var s := rng.randf_range(0.6, 1.1) * (1.2 if wild else 1.0)
			var tall := rng.randf_range(0.6, 1.0) * (1.25 if wild else 0.75)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * tall, s)), Vector3(x, GY, CZ + z)))
			var sh := rng.randf_range(0.8, 1.15)
			cols.append(Color(sh * rng.randf_range(0.95, 1.08) * tint.r, sh * tint.g, sh * rng.randf_range(0.85, 1.0) * tint.b))
		_tuft_cache[key] = GB._multi(load("res://scripts/nature_look.gd")._tuft(), xf, cols)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Tufts"
	mmi.multimesh = _tuft_cache[key]
	mmi.material_override = load("res://scripts/ground_block.gd")._tufts_mat()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("no_collide", true)
	root.add_child(mmi)


static func _st(sts: Dictionary, m: int) -> SurfaceTool:
	if not sts.has(m):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[m] = s
	return sts[m]


# A turned part round `c` (prof: [r, y] from the bottom up), `sides` round, smooth across the sides. uv: round the
# part and up it, as the builder's stone wants. cols: one colour, or one per profile point.
# (`open`, Dec 24: ends that something else covers are left out, bits: 1 the first step, 2 the last)
static func lathe(st: SurfaceTool, c: Vector3, prof: Array, sides: int, col, phase := 0.0, open := 0) -> void:
	var n := prof.size()
	var nrm: Array = []
	for i in n:
		var a: Vector2 = prof[maxi(i - 1, 0)]
		var bb: Vector2 = prof[mini(i + 1, n - 1)]
		var t := (bb - a).normalized()
		nrm.append(Vector2(t.y, -t.x))   # (outward for a profile climbing up)
	for i in n - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		if p0.distance_to(p1) < 0.0001 or (i == 0 and open & 1 != 0) or (i == n - 2 and open & 2 != 0):
			continue
		var c0: Color = col[i] if col is Array else col
		var c1: Color = col[i + 1] if col is Array else col
		for k in sides:
			var a0 := phase + TAU * (k + 0.5) / sides   # (half a step round: no seam on the axes)
			var a1 := phase + TAU * (k + 1.5) / sides
			var q := [[p0, a0, nrm[i], c0], [p1, a0, nrm[i + 1], c1], [p1, a1, nrm[i + 1], c1], [p0, a1, nrm[i], c0]]
			for idx: int in ([0, 2, 1] if p0.x < 0.0001 else ([0, 3, 2] if p1.x < 0.0001 else [0, 2, 1, 0, 3, 2])):   # (clockwise seen from outside: Godot's front; at a point one triangle, not two)
				var e: Array = q[idx]
				var pp: Vector2 = e[0]
				var ang: float = e[1]
				var nn: Vector2 = e[2]
				var dirv := Vector3(cos(ang), 0.0, sin(ang))
				st.set_normal((dirv * nn.x + Vector3.UP * nn.y).normalized())
				st.set_color((e[3] as Color).srgb_to_linear())
				st.set_uv(Vector2(ang * maxf(pp.x, 0.05), pp.y))
				st.add_vertex(c + dirv * pp.x + Vector3.UP * pp.y)


static func _tri(st: SurfaceTool, a: Vector3, b2: Vector3, c: Vector3, col: Color) -> void:
	var n := (b2 - a).cross(c - a)
	if n.length() < 0.0000001:
		return
	n = n.normalized()
	# (Godot's front faces wind clockwise seen from the front)
	for p: Vector3 in [a, c, b2]:
		st.set_normal(n)
		st.set_color(col.srgb_to_linear())
		var t := Vector3.UP.cross(n)
		st.set_uv(Vector2(p.x + p.z, p.y) if t.length() < 0.1 else Vector2(p.dot(t.normalized()), p.y))
		st.add_vertex(p)


# The columns: turned bases and shafts, gilt neck rings, cushion capitals squaring up to the abacus with a carved leaf
# at each corner and in the middle of each face.
static func _columns(sts: Dictionary, HB, pl: Dictionary) -> void:
	var stone: Color = pl["wall"].lightened(0.3)
	var gold: Color = pl["gold"]
	var cv := _st(sts, HB.CARVED)
	var gd := _st(sts, HB.GOLD)
	var y0 := DC + 0.06
	var base := [Vector2(0.0, y0 - 0.01), Vector2(0.125, y0 - 0.01), Vector2(0.126, y0 + 0.02), Vector2(0.118, y0 + 0.045), Vector2(0.1, y0 + 0.06), Vector2(0.106, y0 + 0.075),
		Vector2(0.098, y0 + 0.095), Vector2(0.092, y0 + 0.11), Vector2(0.0, y0 + 0.11)]
	var shaft := [Vector2(0.0, y0 + 0.1), Vector2(0.092, y0 + 0.1), Vector2(0.09, 1.6), Vector2(0.084, 2.27), Vector2(0.0, 2.27)]
	var neck := [Vector2(0.0, 2.255), Vector2(0.083, 2.255), Vector2(0.1, 2.266), Vector2(0.1, 2.286), Vector2(0.083, 2.297), Vector2(0.0, 2.297)]
	for s in 4:
		for k in 4:
			for cs: float in [-1.0, 1.0]:
				var c := pt(s, support_u(k) + cs * 0.165, AC, 0.0)
				lathe(cv, c, base, 12, stone, 0.0, 3)
				lathe(cv, c, shaft, 12, stone.lightened(0.04), 0.0, 3)
				lathe(gd, c, neck, 12, gold, 0.0, 3)
				_capital(cv, c, stone)


static func _capital(st: SurfaceTool, c: Vector3, col: Color) -> void:
	var y0 := 2.285
	var y1 := 2.40
	var y2 := 2.494
	var sides := 16
	var rings: Array = []
	for j in 3:
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			var d := Vector2(cos(a), sin(a))
			var sq := d / maxf(absf(d.x), absf(d.y))
			var p: Vector2
			match j:
				0: p = d * 0.088
				1: p = d.lerp(sq, 0.55) * 0.118
				_: p = sq * 0.146
			ring.append(c + Vector3(p.x, [y0, y1, y2][j], p.y))
		rings.append(ring)
	for j in 2:
		for k in sides:
			var a: Vector3 = rings[j][k]
			var b2: Vector3 = rings[j][(k + 1) % sides]
			var a2: Vector3 = rings[j + 1][k]
			var b3: Vector3 = rings[j + 1][(k + 1) % sides]
			_tri(st, a, a2, b2, col)
			_tri(st, b2, a2, b3, col)
	# the leaves: a pointed tongue of stone curling out from the bell to each corner of the abacus, a smaller one on
	# each face (closed wedges, nothing hollow to see into)
	for k in 8:
		var a := TAU * k / 8.0 + PI * 0.25
		var corner := k % 2 == 0
		var d := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-d.z, 0.0, d.x)
		var reach := 0.215 if corner else 0.16
		var tip := c + d * reach + Vector3.UP * (2.47 if corner else 2.44)
		var bl := c + d * 0.08 - side * 0.05 + Vector3.UP * 2.30
		var br := c + d * 0.08 + side * 0.05 + Vector3.UP * 2.30
		var mid := c + d * (0.135 if corner else 0.125) + Vector3.UP * 2.39
		var inn := c + d * 0.05 + Vector3.UP * 2.42
		_tri(st, bl, mid, br, col.darkened(0.04))
		_tri(st, bl, tip, mid, col)
		_tri(st, mid, tip, br, col)
		_tri(st, bl, inn, tip, col.darkened(0.1))
		_tri(st, br, tip, inn, col.darkened(0.1))
		_tri(st, bl, br, inn, col.darkened(0.1))


# The bosses where the ceiling's beams cross: a gilt rim, a blue painted ring, a gilt knop.
static func _bosses(sts: Dictionary, HB, pl: Dictionary) -> void:
	var gold: Color = pl["gold"]
	var blue: Color = pl["ceil"].lightened(0.12)
	var gd := _st(sts, HB.GOLD)
	var pa := _st(sts, HB.PLASTER)
	var yb := CEIL - 0.2
	var gold_rim := [Vector2(0.0, yb - 0.004), Vector2(0.15, yb - 0.004), Vector2(0.15, yb - 0.022), Vector2(0.135, yb - 0.03), Vector2(0.0, yb - 0.03)]
	var blue_ring := [Vector2(0.0, yb - 0.026), Vector2(0.136, yb - 0.026), Vector2(0.11, yb - 0.05), Vector2(0.065, yb - 0.062), Vector2(0.0, yb - 0.062)]
	var knop := [Vector2(0.0, yb - 0.058), Vector2(0.07, yb - 0.058), Vector2(0.055, yb - 0.085), Vector2(0.025, yb - 0.1), Vector2(0.0, yb - 0.104)]
	var spots: Array = []
	for s in 4:
		for u: float in _beam_us():
			spots.append(pt(s, u, LONG_D, 0.0))
		spots.append(pt(s, LONG_D, LONG_D, 0.0))
	for p: Vector3 in spots:
		lathe(gd, p, _rev(gold_rim), 12, gold, 0.0, 3)
		lathe(pa, p, _rev(blue_ring), 12, blue, 0.0, 3)
		lathe(gd, p, _rev(knop), 12, gold.lightened(0.08), 0.0, 2)
	# gilt stars on the boards, four in each bay either side of the long beam
	for s in 4:
		var long := s % 2 == 0
		var us: Array = _beam_us()
		var bays: Array = []
		for i in us.size() - 1:
			bays.append([us[i], us[i + 1]])
		if long:
			bays.append([-OI, -AC])
			bays.append([AC, OI])
		for bay: Array in bays:
			var um := (float(bay[0]) + float(bay[1])) * 0.5
			var half := (float(bay[1]) - float(bay[0])) * 0.5
			for du: float in [-0.45, 0.45]:
				if absf(du) > half - 0.25:
					continue
				for dd: float in [5.58, 6.84]:
					_star(gd, pt(s, um + du, dd, CEIL - 0.007), 0.085, gold)


static func _rev(p: Array) -> Array:   # (a profile written top-down, turned to climb so its faces look out)
	var out := p.duplicate()
	out.reverse()
	return out


static func _star(st: SurfaceTool, c: Vector3, r: float, col: Color) -> void:
	var pts: Array = []
	for k in 8:
		var a := TAU * k / 8.0
		var rr := r if k % 2 == 0 else r * 0.32
		pts.append(c + Vector3(cos(a) * rr, 0.0, sin(a) * rr))
	for k in 8:
		_tri(st, c, pts[k], pts[(k + 1) % 8], col)   # (facing down)


# The fountain's column and bowl, a gilt orb on top under a halo.
static func _fountain(sts: Dictionary, HB, pl: Dictionary) -> void:
	var c := Vector3(0.0, 0.0, CZ)
	var mb := _st(sts, HB.MARBLE)
	var gd := _st(sts, HB.GOLD)
	var marble := Color("#f1ede4")
	var gold: Color = pl["gold"]
	lathe(mb, c, [Vector2(0.0, 0.47), Vector2(0.24, 0.47), Vector2(0.24, 0.6), Vector2(0.17, 0.68), Vector2(0.15, 0.8), Vector2(0.14, 1.12), Vector2(0.18, 1.2), Vector2(0.15, 1.27), Vector2(0.0, 1.27)], 16, marble.darkened(0.05))
	lathe(mb, c, [Vector2(0.0, 1.24), Vector2(0.13, 1.24), Vector2(0.3, 1.31), Vector2(0.48, 1.43), Vector2(0.56, 1.56), Vector2(0.56, 1.6), Vector2(0.5, 1.6), Vector2(0.48, 1.53), Vector2(0.44, 1.5), Vector2(0.0, 1.5)], 20, marble)
	if pl["snow"]:
		_disc(_st(sts, HB.MARBLE), c + Vector3.UP * 1.55, 0.485, 20, Color("#d6e6f0"))
	else:
		_disc(_st(sts, HB.WATER), c + Vector3.UP * 1.55, 0.485, 20, Color("#7fd0ff"))
	lathe(mb, c, [Vector2(0.0, 1.49), Vector2(0.075, 1.49), Vector2(0.075, 1.86), Vector2(0.1, 1.9), Vector2(0.06, 1.95), Vector2(0.0, 1.95)], 12, marble.darkened(0.03))
	var orb: Array = []
	for i in 9:
		var a := -PI * 0.5 + PI * i / 8.0
		orb.append(Vector2(cos(a) * 0.1, 2.04 + sin(a) * 0.1))
	orb[0] = Vector2(0.0, 1.94)
	lathe(gd, c, orb, 16, gold)
	_halo(sts, HB, c + Vector3.UP * 2.3, 0.16, 0.02, gold, true)


static func _disc(st: SurfaceTool, c: Vector3, r: float, sides: int, col: Color) -> void:
	for k in sides:
		var a0 := TAU * (k + 0.5) / sides
		var a1 := TAU * (k + 1.5) / sides
		var p0 := c + Vector3(cos(a0), 0.0, sin(a0)) * r
		var p1 := c + Vector3(cos(a1), 0.0, sin(a1)) * r
		for p: Vector3 in [c, p0, p1]:
			st.set_normal(Vector3.UP)
			st.set_color(col.srgb_to_linear())
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)


# A gilt ring (a torus): flat (lying level) or upright facing +z.
static func _halo(sts: Dictionary, HB, c: Vector3, r: float, tube: float, col: Color, flat := false) -> void:
	var st := _st(sts, HB.GOLD)
	var seg := 28 if r > 0.2 else 24
	var sides := 8 if r > 0.2 else 6
	for i in seg:
		for j in sides:
			var q: Array = []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(e[0]) / seg
				var bb := TAU * float(e[1]) / sides
				var rd := Vector3(cos(a), sin(a), 0.0) if not flat else Vector3(cos(a), 0.0, sin(a))
				var ax3 := Vector3(0.0, 0.0, 1.0) if not flat else Vector3.UP
				var n := rd * cos(bb) + ax3 * sin(bb)
				q.append([c + rd * r + n * tube, n])
			for idx: int in ([0, 1, 2, 0, 2, 3] if flat else [0, 2, 1, 0, 3, 2]):
				st.set_normal(q[idx][1])
				st.set_color(col.srgb_to_linear())
				st.set_uv(Vector2(float(i) / seg, float(j) / sides))
				st.add_vertex(q[idx][0])


static var _weeds := []   # [place, radius, height, color] each, of the lawn drawn last
static var _ivies := []   # [place, along the wall, out of it, radius, how far it stands out, color, the plant's foot] each, of the ivy drawn last


# The lawn, the beds' soil, the herbs in them. (Ted, Dec 14: the lawn "looks flat and bright green": it is drawn as the
# game's own grass blocks draw grass now (GARDEN_SHADER mode 0), the look's "lawn" colour a tint over it and its alpha
# how plainly the mowing stripes show, with the grass blocks' own tufts on it (_tufts). Snowbound: snow.)
static func _lawn(sts: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var g := AC - AT * 0.5
	var lawn := _st(sts, SNOW if pl["snow"] else LAWN)
	_box(lawn, Vector3(-g + 0.003, 0.0, CZ - g + 0.003), Vector3(g - 0.003, GY, CZ + g - 0.003), pl["lawn"])
	var gone := _st({}, LEAF)   # (the beds' old tufts: finish2_b14.gd grows them now; they still draw their lots, so ivy and weeds stay where they were)
	var herbs: Array = [[Color("#8a9a7a"), Color("#7a6a9a")], [Color("#4e6e3a"), Color("#5a7a3a")], [Color("#c8d2d8"), Color("#b8c4cc")]][int(pl["herb"])]
	for c: Vector2 in _beds():
		var x0 := c.x - 0.78
		var z0 := CZ + c.y - 0.78
		for i in 3:
			for j in 3:
				var hc: Color = herbs[(i + j) % 2]
				hc = hc.darkened(rng.randf_range(-0.08, 0.12))
				var p := Vector3(x0 + 0.27 + i * 0.51 + rng.randf_range(-0.05, 0.05), 0.25, z0 + 0.27 + j * 0.51 + rng.randf_range(-0.05, 0.05))
				_tuft(gone, p, rng.randf_range(0.16, 0.22), rng.randf_range(0.26, 0.4), hc, herbs[(i + j + 1) % 2], rng)
	_weeds = []
	if int(pl["herb"]) == 1:   # (overgrown: weeds along the low walls' feet; finish2_b14.gd grows them, this draws the lots)
		for s in 4:
			for k in 9:
				var u := -3.9 + k * 0.97 + rng.randf_range(-0.2, 0.2)
				if absf(u) < 0.75:
					continue
				var w := [pt(s, u, g - 0.08, GY - 0.01), rng.randf_range(0.1, 0.18), rng.randf_range(0.15, 0.35), Color("#4f6e2e").darkened(rng.randf_range(0.0, 0.2))]
				_clump(gone, w[0], Vector3.UP, w[1], w[2], w[3], rng)
				_weeds.append(w)


# A herb: a low leafy cushion with a sheaf of narrow pointed leaves and flower spikes (tipped in `tip`) rising out of it.
static func _tuft(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color, tip: Color, rng: RandomNumberGenerator) -> void:
	_clump(st, base, Vector3.UP, r, h * 0.35, col.darkened(0.1), rng)
	var n := 11
	for k in n:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / n
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x)
		var foot := base + out * r * rng.randf_range(0.1, 0.55) + Vector3.UP * h * 0.15
		var lean := rng.randf_range(0.25, 0.6)
		var top := foot + (out * lean + Vector3.UP).normalized() * h * rng.randf_range(0.7, 1.0)
		var w := r * rng.randf_range(0.14, 0.2)
		var mid := foot.lerp(top, 0.45)
		var c := col.lightened(rng.randf_range(0.0, 0.12))
		var c2: Color = c.lerp(tip, 0.85) if k % 3 == 0 else c.lightened(0.08)
		var tri_pairs := [[foot - side * w * 0.4, foot + side * w * 0.4, mid + side * w], [foot - side * w * 0.4, mid + side * w, mid - side * w]]
		for q: Array in tri_pairs:   # (one face: the leaf material draws both sides)
			_tri(st, q[0], q[1], q[2], c)
		_tri(st, mid - side * w, mid + side * w, top, c2)


# A closed box (for the garden's own material).
static func _box(st: SurfaceTool, a: Vector3, b2: Vector3, col: Color, bottom := true) -> void:
	var p := [Vector3(a.x, a.y, a.z), Vector3(b2.x, a.y, a.z), Vector3(b2.x, a.y, b2.z), Vector3(a.x, a.y, b2.z),
		Vector3(a.x, b2.y, a.z), Vector3(b2.x, b2.y, a.z), Vector3(b2.x, b2.y, b2.z), Vector3(a.x, b2.y, b2.z)]
	var faces := [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	if bottom:
		faces.append([3, 2, 1, 0])
	for f: Array in faces:
		var q0: Vector3 = p[f[0]]
		var q1: Vector3 = p[f[1]]
		var q2: Vector3 = p[f[2]]
		var q3: Vector3 = p[f[3]]
		var ctr := (a + b2) * 0.5
		var n := (q1 - q0).cross(q2 - q0).normalized()
		if n.dot((q0 + q2) * 0.5 - ctr) < 0.0:
			_tri(st, q0, q2, q1, col)
			_tri(st, q0, q3, q2, col)
		else:
			_tri(st, q0, q1, q2, col)
			_tri(st, q0, q2, q3, col)


# A rounded clump of leaves (a herb, a weed, a tuft of ivy): a lumpy dome on `axis`, its foot a little sunk in.
static func _clump(st: SurfaceTool, base: Vector3, axis: Vector3, r: float, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	var sides := 7
	var rings := [[1.0, -0.02], [0.95, 0.35], [0.7, 0.75], [0.0, 1.0]]
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := axis.cross(side)
	var wob: Array = []
	for k in sides:
		wob.append(rng.randf_range(0.82, 1.12))
	var pts: Array = []
	for ri in rings.size():
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			var rr: float = rings[ri][0] * r * float(wob[k])
			ring.append(base + (side * cos(a) + fwd * sin(a)) * rr + axis * (float(rings[ri][1]) * h))
		pts.append(ring)
	for ri in rings.size() - 1:
		for k in sides:
			var a: Vector3 = pts[ri][k]
			var b2: Vector3 = pts[ri][(k + 1) % sides]
			var c: Vector3 = pts[ri + 1][k]
			var d: Vector3 = pts[ri + 1][(k + 1) % sides]
			var shade := col.lightened(0.06 * ri)
			if ri == rings.size() - 2:
				_tri_out(st, a, b2, c, base, shade)
			else:
				_tri_out(st, a, b2, d, base, shade)
				_tri_out(st, a, d, c, base, shade)


static func _tri_out(st: SurfaceTool, a: Vector3, b2: Vector3, c: Vector3, centre: Vector3, col: Color) -> void:
	var n := (b2 - a).cross(c - a)
	if n.dot((a + b2 + c) / 3.0 - centre) < 0.0:
		_tri(st, a, c, b2, col)
	else:
		_tri(st, a, b2, c, col)


# Overgrown: ivy climbing the outer walls, the corner piers and a few of the arcade's supports.
static func _ivy(sts: Dictionary, rng: RandomNumberGenerator) -> void:
	var gone := _st({}, LEAF)   # (its old clumps: finish2_b14.gd hangs leaves there now)
	_ivies = []
	var spots: Array = []   # [foot, along, out, height, width]
	for s in 4:
		var a: Array = ax(s)
		for u: float in [-5.6, -1.2, 3.4, 6.6]:
			if (s == 0 and absf(u) < 1.6) or (s == 2 and absf(u) < RX + 0.3):
				continue
			spots.append([pt(s, u + rng.randf_range(-0.4, 0.4), O, 0.0), a[0], a[1], rng.randf_range(2.0, 4.6), rng.randf_range(0.9, 1.8)])
		spots.append([pt(s, AC - CP, AC + 0.2, 0.0), a[1], -a[0], rng.randf_range(1.6, 3.2), 0.5])
		spots.append([pt(s, support_u(rng.randi_range(0, 3)), AC - AT * 0.5, DW), a[0], -a[1], rng.randf_range(0.8, 1.6), 0.45])
	for sp: Array in spots:
		var foot: Vector3 = sp[0]
		var along: Vector3 = sp[1]
		var out: Vector3 = sp[2]
		var tall: float = sp[3]
		var wide: float = sp[4]
		var n := int(tall * wide * 2.6) + 4
		for i in n:
			var t := rng.randf()
			var y := pow(t, 0.8) * tall
			var spread := wide * (0.35 + 0.65 * (1.0 - t)) * 0.5
			var p := foot + along * rng.randf_range(-spread, spread) + Vector3.UP * (y + 0.05) - out * 0.03
			var col := Color("#3c5e28").lerp(Color("#5a7a30"), rng.randf()).darkened(rng.randf_range(0.0, 0.2))
			var w := [p, along, out, rng.randf_range(0.1, 0.17), rng.randf_range(0.07, 0.12), col, foot]
			_clump(gone, p, out, w[3], w[4], col, rng)
			_ivies.append(w)


# Snowbound: snow on the roofs, the copings, the low walls' copings, the cote and the room's roof.
static func _snow(sts: Dictionary, HB) -> void:
	var st := _st(sts, SNOW)
	var white := Color("#f2f4f8")
	var sl := sqrt(1.0 + PITCH * PITCH)
	var tv := RT * sl
	for s in 4:
		# on a walk's roof: over the courses, stopping a little short of the eave
		var lift := tv + 0.085
		var ds := [EAVE_D + 0.06, OI]
		var bot: Array = []
		for d: float in [ds[0], ds[0], ds[1], ds[1]]:
			bot.append(d)
		var q := [pt(s, -ds[0], ds[0], _under(ds[0]) + lift), pt(s, ds[0], ds[0], _under(ds[0]) + lift), pt(s, ds[1], ds[1], _under(ds[1]) + lift), pt(s, -ds[1], ds[1], _under(ds[1]) + lift)]
		_slab(st, q, 0.07, white)
		# the parapet's coping and the low wall's
		var long := s % 2 == 0
		var u1 := O + 0.04 if long else OI + 0.08
		var cop := [[-u1, u1]]
		if s == 2:
			cop = [[-u1, -2.4], [2.4, u1]]
		for cu: Array in cop:
			_box(st, pt(s, cu[0], OI - 0.04, OW_TOP + 0.12).min(pt(s, cu[1], O + 0.04, OW_TOP + 0.19)), pt(s, cu[0], OI - 0.04, OW_TOP + 0.12).max(pt(s, cu[1], O + 0.04, OW_TOP + 0.19)), white)
		var ue := AC - CP
		var mid := span() * 0.5
		for sg: float in [-1.0, 1.0]:
			var a0 := pt(s, sg * (ue - 0.0), AC - AT * 0.5 - 0.02, DC)
			var a1 := pt(s, sg * (mid + 0.02), AC + AT * 0.5 + 0.02, DC + 0.05)
			_box(st, a0.min(a1), a0.max(a1), white)
	# the chapter room's roof slopes
	var half := RX
	var zf := CZ - OI - 0.04
	var zb := CZ + RZ1 - ROH + 0.08
	for sg: float in [-1.0, 1.0]:
		var nrm := Vector3(sg * RP, 1.0, 0.0).normalized()
		var lift := 0.2 / nrm.y + 0.08
		var e := Vector3(sg * (half + ROH - 0.08), RE - (ROH - 0.08) * RP + lift, 0.0)
		var r := Vector3(sg * 0.12, RE + (half - 0.12) * RP + lift, 0.0)
		_slab(st, [Vector3(e.x, e.y, zb), Vector3(r.x, r.y, zb), Vector3(r.x, r.y, zf), Vector3(e.x, e.y, zf)], 0.08, white)


# A slab of snow on four corners (a flat quad), `th` thick, straight up.
static func _slab(st: SurfaceTool, q: Array, th: float, col: Color) -> void:
	var top: Array = []
	for p: Vector3 in q:
		top.append(p + Vector3.UP * th)
	var ctr := Vector3.ZERO
	for p: Vector3 in q + top:
		ctr += p / 8.0
	var faces := [[top[0], top[1], top[2], top[3]], [q[3], q[2], q[1], q[0]]]
	for i in 4:
		faces.append([q[i], q[(i + 1) % 4], top[(i + 1) % 4], top[i]])
	for f: Array in faces:
		_tri_out(st, f[0], f[1], f[2], ctr, col)
		_tri_out(st, f[0], f[2], f[3], ctr, col)


# ---------------------------------------------------------------- the garden's own surfaces

static var _gshader: Shader
static var _gshader2: Shader
static var _gmats := {}


static func _garden(mode: int, low: bool) -> ShaderMaterial:
	var key := mode * 2 + int(low)
	if _gmats.has(key):
		return _gmats[key]
	if _gshader == null:
		_gshader = Shader.new()
		_gshader.code = GARDEN_SHADER
		_gshader2 = Shader.new()   # (leaves: both sides drawn)
		_gshader2.code = GARDEN_SHADER.replace("cull_back", "cull_disabled")
	var m := ShaderMaterial.new()
	m.shader = _gshader2 if mode == LEAF - LAWN else _gshader
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("detail", not low)
	_gmats[key] = m
	return m


static func material(m: String) -> Material:   # (for fx_warmup.gd)
	return _garden(["lawn", "soil", "leaf", "snow"].find(m), false)


# Lawn (the grass blocks' grass under the look's tint, faint mowing stripes by vertex alpha), soil, leaves, snow. Vertex colours
# arrive linear (written with srgb_to_linear). Lattice noise from an integer hash.
const GARDEN_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

uint ih(uvec2 p) {
	p = p * uvec2(1664525u, 1013904223u);
	p.x += p.y * 1664525u;
	p.y += p.x * 1013904223u;
	p = p ^ (p >> 16u);
	p.x += p.y * 1664525u;
	p.y += p.x * 1013904223u;
	p = p ^ (p >> 16u);
	return p.x;
}
float hh(vec2 c) {
	return float(ih(uvec2(ivec2(floor(c)) + 32768))) * (1.0 / 4294967295.0);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return (vn(p) * 0.5 + vn(p * 2.03 + vec2(5.2, 1.3)) * 0.25 + vn(p * 4.1 + vec2(1.7, 9.2)) * 0.125) / 0.875;
}
// x: distance to the nearest point, z: that cell's own random value
vec3 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 c = i + g;
		vec2 o = vec2(hh(c), hh(c + vec2(19.0, 7.0))) * 0.8 + 0.1;
		float d = length(g + o - f);
		if (d < d1) { d1 = d; id = hh(c + vec2(3.0, 11.0)); }
	}
	return vec3(d1, 0.0, id);
}
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }

void fragment() {
	vec3 base = COLOR.rgb;
	float rough = 0.95;
	float gh = 0.0;   // (the lawn: painted height, for bump and AO)
	vec2 p = lp.xz;
	if (abs(NORMAL.y) < 0.5) {
		p = vec2(lp.x + lp.z, lp.y);
	}
	float px = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.012, 0.035, px);
	if (mode == 0) {
		base *= lin(vec3(0.3, 0.5, 0.17));   // (Low: the grass's own middle green under the look's tint)
	}
	if (detail) {
		float n = vn(p * 1.3) * 0.55 + vn(p * 4.3) * 0.3 + vn(p * 11.0) * 0.15 * fine + 0.075 * (1.0 - fine);
		if (mode == 0) {
			// grass as the ground blocks draw it (ground_block.gd grass_top): patches of deeper and lighter green,
			// yellower drifts, a stipple of blade tips (faded out before it can shimmer), clover clumps and a few
			// tiny flowers; then the look's tint (COLOR) and, by COLOR.a, faint mowing stripes
			float pat = fbm(p * 0.45);
			vec3 g = mix(lin(vec3(0.22, 0.42, 0.13)), lin(vec3(0.36, 0.58, 0.19)), smoothstep(0.3, 0.72, pat));
			g = mix(g, lin(vec3(0.52, 0.6, 0.25)), smoothstep(0.6, 0.85, fbm(p * 0.2 + 7.0)) * 0.5);
			float bl = hh(p * 55.0) * 0.5 + hh(p * 23.0 + 0.5) * 0.3 + vn(p * 9.0) * 0.2;
			bl = mix(0.5, bl, fine);
			g *= 0.8 + 0.38 * bl;
			vec3 k = cells(p * 2.6 + 11.0);
			float clump = smoothstep(0.42, 0.2, k.x) * step(0.72, k.z) * step(k.z, 0.9);
			g = mix(g, lin(vec3(0.30, 0.55, 0.20)) * (0.85 + 0.3 * bl), clump * 0.55);
			if (k.z > 0.94) {
				float r = smoothstep(0.075, 0.045, k.x) * fine;
				g = mix(g, k.z > 0.975 ? lin(vec3(1.0, 0.88, 0.35)) : lin(vec3(0.97, 0.96, 1.0)), r);
			}
			float st = smoothstep(0.42, 0.58, fract(lp.x / 1.6));
			base = g * COLOR.rgb * (1.0 + (st - 0.5) * 0.07 * COLOR.a);
			gh = bl * 0.004 + (k.z > 0.94 ? smoothstep(0.075, 0.045, k.x) * fine * 0.004 : 0.0);
		} else if (mode == 1) {
			base *= 0.7 + 0.55 * n;
		} else if (mode == 2) {
			float n3 = vn(vec2(lp.x * 6.0 + lp.z * 2.0, lp.y * 6.0 - lp.z * 3.0));
			base *= 0.72 + 0.45 * n3 * (0.6 + 0.4 * n);
			rough = 0.8;
		} else {
			base = mix(base, base * vec3(0.86, 0.9, 1.0), (1.0 - n) * 0.45);
			rough = 0.65;
		}
	}
	ALBEDO = base;
	if (mode == 0 && detail) {
		// as the grass blocks shade grass: blade tips bumped by screen-space gradient, the blades' own shade in AO
		// (derivatives taken outside any per-pixel branch; only the lawn's top, facing up in the world, takes them)
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec2 dh = vec2(dFdx(gh), dFdy(gh));
		float top = step(0.5, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		vec3 grad = sign(det) * (dh.x * r1 + dh.y * r2);
		NORMAL = normalize(mix(NORMAL, normalize(abs(det) * NORMAL - grad), top));
		AO = mix(1.0, clamp(0.55 + gh * 30.0, 0.0, 1.0), top);
		AO_LIGHT_AFFECT = 0.3;
	}
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
"""
