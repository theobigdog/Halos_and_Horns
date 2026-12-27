# The playground merry-go-round (the map builder's note S11, Dec 10: "a merry-go-round structure that just slowly
# spins"). A classic roundabout: a low round steel deck of painted chequer-plate wedges with a rolled rim, a
# centre post with a hand wheel on top, and six curved grab bars from the post out and down to the deck.
# rides.gd turns the "spin" mesh by the round's clock (one turn in PERIOD seconds); the "base" (a rubber safety
# pad and the bearing housing) stays put. What you bump into turns with it, a disc to stand on and the post: it takes along whoever
# and whatever stands on it (Dec 26: round_deck.gd. It used to turn under everybody's feet).
# Looks: Playground, Heavenly, Hellish, Rusty. "color" repaints the main wedges (the others stay as the look has them).
extends RefCounted

const G = preload("res://scripts/ride_geo.gd")

const LOOKS := ["Playground", "Heavenly", "Hellish", "Rusty"]
const PERIOD := 10.0      # s a turn (a first guess: 8-12 asked for)
const R := 1.6            # deck radius
const TOP := 0.3          # deck top
const PAD_R := 1.95
const POST_TOP := 0.98
const SECTORS := 6

# per look: [wedge A, wedge B, bars, rim/post steel, wear, pad]
const PALETTE := [
	[Color(0.86, 0.16, 0.12), Color(0.98, 0.78, 0.12), Color(0.12, 0.42, 0.78), Color(0.72, 0.74, 0.76), 0.0, Color(0.2, 0.42, 0.24)],
	[Color(0.97, 0.96, 0.92), Color(0.93, 0.78, 0.38), Color(0.62, 0.8, 0.96), Color(0.94, 0.86, 0.6), 0.0, Color(0.78, 0.82, 0.88)],
	[Color(0.11, 0.09, 0.1), Color(0.72, 0.08, 0.05), Color(0.95, 0.36, 0.06), Color(0.3, 0.27, 0.27), 0.0, Color(0.24, 0.11, 0.09)],
	[Color(0.34, 0.52, 0.36), Color(0.86, 0.74, 0.32), Color(0.62, 0.3, 0.2), Color(0.56, 0.55, 0.52), 0.75, Color(0.27, 0.27, 0.27)],
]


static func size() -> Vector3:
	return Vector3(PAD_R * 2.0, POST_TOP + 0.08, PAD_R * 2.0)


static func build(look: int) -> Dictionary:
	var pal: Array = PALETTE[clampi(look, 0, 3)]
	# ---- the base: a rubber safety pad, a bevelled kerb round it, the bearing housing
	var b := G.new()
	b.paint(pal[5], G.MATTE)
	b.lathe([Vector2(0.0, 0.035), Vector2(PAD_R - 0.06, 0.035), Vector2(PAD_R, 0.012), Vector2(PAD_R, 0.0)], 48, Vector3.ZERO, 0.0, TAU, Vector3.UP)
	b.paint(Color(0.3, 0.3, 0.31), G.STEEL)
	b.lathe([Vector2(0.0, 0.035), Vector2(0.26, 0.035), Vector2(0.24, 0.1), Vector2(0.2, 0.12), Vector2(0.0, 0.12)], 24)
	# ---- the turning part
	var s := G.new()
	# underside frame: a shallow dish under the plate
	s.paint(pal[3], G.STEEL)
	s.lathe([Vector2(0.0, 0.12), Vector2(0.2, 0.12), Vector2(1.3, 0.2), Vector2(R - 0.05, TOP - 0.05), Vector2(R - 0.05, TOP - 0.03)], 40)
	# the top plate: wedges of chequer plate, two colours, a seam strip between each
	for k in SECTORS:
		var a0 := TAU * float(k) / SECTORS + 0.012
		var a1 := TAU * float(k + 1) / SECTORS - 0.012
		if k % 2 == 0:
			s.paint(pal[0], G.TREAD, 1.0, 1.0)
		else:
			s.paint(pal[1], G.TREAD)
		s.lathe([Vector2(0.14, TOP), Vector2(R - 0.07, TOP)], 9, Vector3.ZERO, a0, a1, Vector3.UP)
	# seams (flat steel strips, a hair above the plate), the hub plate
	s.paint(pal[3], G.STEEL)
	for k in SECTORS:
		var a := TAU * float(k) / SECTORS
		var d := Vector3(cos(a), 0.0, -sin(a))
		var mid := d * (R * 0.5 + 0.03) + Vector3(0, TOP + 0.004, 0)
		s.box(Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d).orthonormalized(), mid), Vector3(0.05, 0.008, R - 0.2))
	s.lathe([Vector2(0.0, TOP + 0.012), Vector2(0.17, TOP + 0.012), Vector2(0.18, TOP), Vector2(0.18, TOP - 0.01)], 24)
	# the rolled rim: a steel tube round the edge (the plate's edge tucks under it)
	s.torus(R - 0.035, 0.045, TOP - 0.02, 48, 8)
	# the centre post and its hand wheel
	s.paint(pal[3], G.STEEL)
	s.lathe([Vector2(0.0, TOP), Vector2(0.09, TOP), Vector2(0.075, TOP + 0.08), Vector2(0.065, TOP + 0.12),
			Vector2(0.065, POST_TOP - 0.06), Vector2(0.075, POST_TOP - 0.03), Vector2(0.06, POST_TOP), Vector2(0.0, POST_TOP + 0.02)], 20)
	s.paint(pal[2], G.PAINT)
	s.torus(0.24, 0.022, POST_TOP - 0.035, 24, 6)
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		var d := Vector3(cos(a), 0.0, -sin(a))
		s.tube(PackedVector3Array([d * 0.06 + Vector3(0, POST_TOP - 0.035, 0), d * 0.225 + Vector3(0, POST_TOP - 0.035, 0)]), [0.014], 6)
	# the six grab bars: out from a collar on the post, a round bend, down to a foot plate near the rim
	var collar_y := 0.74
	s.paint(pal[3], G.STEEL)
	s.lathe([Vector2(0.0, collar_y - 0.05), Vector2(0.1, collar_y - 0.05), Vector2(0.105, collar_y), Vector2(0.1, collar_y + 0.05), Vector2(0.0, collar_y + 0.05)], 20)
	for k in SECTORS:
		var a := TAU * (float(k) + 0.5) / SECTORS
		var d := Vector3(cos(a), 0.0, -sin(a))
		var pts := []
		pts.append(d * 0.08 + Vector3(0, collar_y, 0))
		pts.append(d * 0.5 + Vector3(0, collar_y + 0.06, 0))
		pts.append(d * 0.95 + Vector3(0, collar_y + 0.1, 0))
		var bend_c := d * 1.1 + Vector3(0, collar_y - 0.06, 0)   # a round bend of 0.16 m
		for q in range(1, 6):
			var t := PI / 2.0 * float(q) / 5.0
			pts.append(bend_c + d * sin(t) * 0.16 + Vector3(0, cos(t) * 0.16, 0) + Vector3(0, 0.0, 0))
		pts.append(d * 1.29 + Vector3(0, 0.45, 0))
		pts.append(d * 1.3 + Vector3(0, TOP + 0.02, 0))
		var path := G.spline(pts, 2)
		s.paint(pal[2], G.PAINT)
		s.tube(path, [0.026], 8)
		# its foot: a small round plate bolted to the deck
		s.paint(pal[3], G.STEEL)
		s.lathe([Vector2(0.0, TOP + 0.016), Vector2(0.05, TOP + 0.016), Vector2(0.055, TOP)], 12, d * 1.3)
		# a ring rail joining the bars just inside the bend (the bit small hands hold)
	s.paint(pal[2], G.PAINT)
	s.torus(1.0, 0.02, collar_y + 0.1, 40, 6)
	return {
		"base": b.commit(), "spin": s.commit(), "tris": b.triangles() + s.triangles(),
		"wear": float(pal[4]), "period": PERIOD,
		# collision: the deck as a disc (top at TOP) and the post
		"shapes": [], "spin_shapes": _shapes(), "deck": [0.09, R, TOP],
		"figs": [], "bulbs": null,
	}


static func _shapes() -> Array:
	var disc := CylinderShape3D.new()
	disc.radius = R
	disc.height = TOP
	var post := CylinderShape3D.new()
	post.radius = 0.09
	post.height = POST_TOP - TOP
	return [[disc, Transform3D(Basis(), Vector3(0, TOP * 0.5, 0))], [post, Transform3D(Basis(), Vector3(0, (POST_TOP + TOP) * 0.5, 0))]]
