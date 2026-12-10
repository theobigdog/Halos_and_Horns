# The chapel's buttresses (called from HollowBuildings._chapel with its builder `b`, a HollowBuildings.Bld).
# Its own file so it can be worked on apart from the rest of the chapel.
extends RefCounted

# (HollowBuildings' builder materials: this file can't preload it, it preloads us)
const TRIM := 22   # (HollowBuildings.CARVED: the chapel's moulded stone, with a surface to it)
const ASHLAR := 13
const DRESSED := 15

# Where they stand along each side wall (z), clear of the windows at z = -3.5, 0 and 3.5 (0.9 m wide, plus
# a 0.14 m stone frame each side).
const SPOTS := [-5.2, -1.75, 1.75, 5.2]

# The pier's three stages, foot to top: [how far it stands out from the wall, the height its set-off starts at
# (the underside of the weathering stone's drip edge), half its width along the wall]. The first two set-offs
# are at the windows' sill line (1.4 m) and springing line (2.95 m), so the pier's steps belong to the wall's
# own levels. Each stage is 1 cm narrower a side than the one below: their sides must not lie in one plane.
const STAGES := [[0.62, 1.33, 0.34], [0.41, 2.88, 0.33], [0.23, 3.68, 0.32]]
const BASE_TOP := 0.51     # the building's base course is 0.5 m of dark stone...
const MOULD_TOP := 0.586   # ...with a moulded top to here
const DRIP := 0.03         # how far a weathering stone's low edge overhangs the stage under it
const BAND := 0.07         # the upright face of a weathering stone, under its slope
const SLOPE := 1.5         # rise per metre of a weathering (56 degrees)
const CAP_SLOPE := 1.7     # the top one, dying into the wall under the eave (60 degrees)


# w = the chapel's width (7 m: the side walls' outer faces are at x = +-w/2, 0.25 m thick), h = its eaves (4.4).
# plinth = the dark stone of the building's base course, dressed = the pale squared stone, trim = pale mouldings.
static func build(b, w: float, h: float, plinth: Color, dressed: Color, trim: Color) -> void:
	# Ted, Nov 29: "The outside buttresses are just looking kinda bizarre. There are uneven 'ladders' of bricks
	# on each side and the diagonal tile for each height change does not look attached/sturdy. Please rework all
	# of these buttresses and integrate them better with the structure, if possible."
	# So: no bond stones up the wall and no loose tiles. Each buttress is one pier of dressed stone:
	#  - a foot that is the building's own dark base course and its moulding carried round the pier;
	#  - three stages stepping back to the wall, each set-off one solid weathering stone (an upright drip edge
	#    all round the pier, a steep sloped top between two triangular cheeks, its high edge inside the stage above);
	#  - a longer sloped cap that dies into the wall under the eave;
	#  - a shallow pilaster strip of the same stone up the wall behind it, a little wider than the pier, so the
	#    pier stands on a thickening of the wall and not against bare coursing.
	# All of it the same either side of the pier's middle.
	var hw := w * 0.5
	var stone: Color = trim   # (the window frames' and sills' stone)
	for sx in [-1.0, 1.0]:
		for z in SPOTS:
			var x0: float = sx * (hw - 0.2)   # (inside the wall's thickness: at 0.3 it came 5 cm through into the room)
			# the foot: the base course and its moulded top, wrapped round
			b.ab(DRESSED, Vector3(x0, 0.0, z - 0.44), Vector3(sx * (hw + 0.74), BASE_TOP, z + 0.44), plinth)
			b.ab(TRIM, Vector3(sx * (hw - 0.02), BASE_TOP + 0.006, z - 0.415), Vector3(sx * (hw + 0.705), MOULD_TOP, z + 0.415), plinth.lightened(0.2), false)
			# the pilaster strip on the wall, from the moulding to just under the eave
			b.ab(DRESSED, Vector3(sx * (hw - 0.1), BASE_TOP + 0.02, z - 0.4), Vector3(sx * (hw + 0.045), h - 0.09, z + 0.4), dressed, false)
			var y0 := BASE_TOP - 0.02   # (its foot is inside the base course, clear of the moulding's underside)
			for i in STAGES.size():
				var out: float = STAGES[i][0]
				var top: float = STAGES[i][1]
				var half: float = STAGES[i][2]
				var last: bool = i == STAGES.size() - 1
				# (the stage runs up behind its weathering stone, to where the next one begins; each ends a
				# centimetre less deep in the wall than the piece under it, so no two inner faces share a plane)
				b.ab(DRESSED, Vector3(x0 + sx * 0.01 * (i + 1), y0, z - half), Vector3(sx * (hw + out), top + 0.05, z + half), dressed)
				y0 = top + 0.05
				var back: float = -0.012 if last else STAGES[i + 1][0] - 0.012
				_weathering(b, sx, hw, z, out + DRIP, half + 0.022, top, back, CAP_SLOPE if last else SLOPE, stone)


# One weathering stone: an upright band standing `DRIP` proud of the stage all round, and on it a wedge whose
# sloped top climbs from the band's outer edge back to `back` (a distance out from the wall, just inside the
# next stage or the wall itself).
static func _weathering(b, sx: float, hw: float, z: float, out: float, half: float, y: float, back: float, slope: float, col: Color) -> void:
	var e := 0.004   # (a looks-only box grows this much: the wedge starts from the band's real edges)
	b.ab(TRIM, Vector3(sx * (hw - 0.03), y, z - half), Vector3(sx * (hw + out), y + BAND, z + half), col, false)
	var ya := y + BAND + e
	var xa := sx * (hw + out + e)
	var xb := sx * (hw + back)
	var yb := ya + (out + e - back) * slope
	var za := z - half - e
	var zb := z + half + e
	var n := Vector3(sx * slope, 1.0, 0.0).normalized()
	b.quad(TRIM, Vector3(xa, ya, za), Vector3(xa, ya, zb), Vector3(xb, yb, zb), Vector3(xb, yb, za), n, col)
	for zz in [za, zb]:
		b.tri(TRIM, Vector3(xa, ya, zz), Vector3(xb, ya, zz), Vector3(xb, yb, zz), Vector3(0, 0, signf(zz - z)), col.darkened(0.04))
	# its back and underside, closed (it is wider than the stage above, and past that stage's sides the wedge's
	# open back showed from along the wall: Dec 9 sweep)
	b.quad(TRIM, Vector3(xb, ya, za), Vector3(xb, yb, za), Vector3(xb, yb, zb), Vector3(xb, ya, zb), Vector3(-sx, 0, 0), col.darkened(0.06))
	b.quad(TRIM, Vector3(xa, ya, za), Vector3(xb, ya, za), Vector3(xb, ya, zb), Vector3(xa, ya, zb), Vector3.DOWN, col.darkened(0.06))
