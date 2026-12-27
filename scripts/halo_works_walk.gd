# The catwalk of the map Halo Works and its stair (halo_works_pieces.gd, read its header): chequered plate on riveted beams, railings that
# a shot passes and a body doesn't. Surfaces and small parts: halo_works_room.gd.
#
# The deck's origin is the middle of its underside, its top is at DECK.y. Any length and width. With a rail in front only, its back is
# at a wall, and brackets hold it there. The stair goes up along x with the catwalk behind it (-z): its landing is open to that side.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const R = preload("res://scripts/museum_room.gd")
const Room = preload("res://scripts/halo_works_room.gd")

const DECK := Vector3(3.0, 0.3, 2.2)
const DECKS := ["Rail on both sides", "Rail in front", "No rail"]
const STAIR := Vector3(7.2, 5.05, 1.2)
const STAIRS := ["Up to the right", "Up to the left"]
const IN := 0.05                # a rail stands this far in from the edge
const RISE := 0.2
const RUN := 0.3
const STEPS := 19               # treads; the landing is the twentieth
const TOP_X := 2.1              # where the landing begins
const HIGH := 4.0

const PLATE := Color(0.43, 0.46, 0.49, 1.0)


static func owns(b: String) -> bool:
	return b.begins_with("hk_")


static func material(b: String) -> Material:
	return Room.material(b)


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


# ---------------------------------------------------------------- the deck

static func deck(k: Dictionary, w: float, d: float, look: int) -> void:
	var st := FK.s(k, "hr_frame")
	var hw := w * 0.5
	var hd := d * 0.5
	var y := DECK.y
	R._flat(FK.s(k, "hr_plate"), [Vector3(-hw, y, -hd), Vector3(hw, y, -hd), Vector3(hw, y, hd), Vector3(-hw, y, hd)], PLATE, Vector3.UP)
	R._flat(st, [Vector3(-hw, y - 0.04, -hd), Vector3(hw, y - 0.04, -hd), Vector3(hw, y - 0.04, hd), Vector3(-hw, y - 0.04, hd)], Room.STEEL_DARK, Vector3.DOWN, 0.0)
	# the beams along its two edges, riveted; a gold line on the outside of the front one
	for sg: float in [-1.0, 1.0]:
		var z := sg * hd
		Room.strip(st, Vector3(-hw, 0.0, z), Vector3.RIGHT, w, Vector3.UP, y, Vector3(0, 0, sg), Room.STEEL)
		R._flat(st, [Vector3(-hw, 0.0, z), Vector3(hw, 0.0, z), Vector3(hw, 0.0, z - sg * 0.12), Vector3(-hw, 0.0, z - sg * 0.12)], Room.STEEL, Vector3.DOWN, 0.0)
		R._flat(st, [Vector3(-hw, 0.0, z - sg * 0.12), Vector3(hw, 0.0, z - sg * 0.12), Vector3(hw, y - 0.04, z - sg * 0.12), Vector3(-hw, y - 0.04, z - sg * 0.12)], Room.STEEL_DARK, Vector3(0, 0, -sg), 0.0)
		R._flat(st, [Vector3(sg * hw, 0.0, -hd), Vector3(sg * hw, 0.0, hd), Vector3(sg * hw, y, hd), Vector3(sg * hw, y, -hd)], Room.STEEL, Vector3(sg, 0, 0), 0.0)
	# ribs across, every 1.6 m or so
	var n := maxi(roundi(w / 1.625), 1)
	for i in range(1, n):
		var x := -hw + w * i / n
		R._bar(st, Vector3(x, 0.15, 0.0), Vector3.DOWN, Vector3.RIGHT, Vector3(0.08, d - 0.24, 0.22), Room.STEEL_DARK)
	if look == 1:   # brackets, back to the wall
		var m := maxi(roundi(w / Room.BAY), 1)
		for i in m + 1:
			var x := clampf(-hw + w * i / m, -hw + 0.086, hw - 0.086)   # (not in one plane with the half column at a doorway's side)
			var a := Vector3(x, -0.62, -hd + 0.09)
			var b := Vector3(x, 0.0, hd - 0.4)
			var dir := (b - a).normalized()
			R._bar(st, (a + b) * 0.5, Vector3.RIGHT, dir.cross(Vector3.RIGHT), Vector3(0.09, a.distance_to(b), 0.08), Room.STEEL, true)
			F.board(st, Vector3(x, -0.38, -hd + 0.05), Vector3(0.12, 0.76, 0.04), Room.STEEL_DARK, 1, 0.004, 0.0)
	for z: float in _rails(d, look):
		Room.rail(k, Vector3(-hw, y, z), Vector3(hw, y, z))


static func _rails(d: float, look: int) -> Array:
	return [[-d * 0.5 + IN, d * 0.5 - IN], [d * 0.5 - IN], []][look]


static func deck_solids(w: float, d: float, look: int) -> Array:
	var out := [R._solid(-w * 0.5, w * 0.5, 0.0, DECK.y, -d * 0.5, d * 0.5)]
	for z: float in _rails(d, look):
		out.append_array(Room.rail_solids(Vector3(-w * 0.5, DECK.y, z), Vector3(w * 0.5, DECK.y, z)))
	return out


# ---------------------------------------------------------------- the stair

# Everything below is made as if it went up to the right (+x); look 1 is its mirror image.
static func stair(k: Dictionary, look: int) -> void:
	var sg := 1.0 if look == 0 else -1.0
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * sg, y, z)
	var st := FK.s(k, "hr_frame")
	var pl := FK.s(k, "hr_plate")
	var hx := STAIR.x * 0.5
	var hz := STAIR.z * 0.5
	var inner := hz - 0.05
	# treads and thin risers
	for i in STEPS:
		var x0 := -hx + RUN * i
		var y := RISE * (i + 1)
		R._flat(pl, [v.call(x0, y, -inner), v.call(x0 + RUN, y, -inner), v.call(x0 + RUN, y, inner), v.call(x0, y, inner)], PLATE, Vector3.UP)
		R._flat(st, [v.call(x0, y - RISE, -inner), v.call(x0, y - RISE, inner), v.call(x0, y, inner), v.call(x0, y, -inner)], Room.STEEL_DARK, Vector3(-sg, 0, 0), 0.0)
		R._bar(FK.s(k, "hr_gilt"), v.call(x0 + 0.005, y + 0.001, 0.0), Vector3.UP, Vector3.RIGHT, Vector3(0.03, inner * 2.0, 0.012), Room.GILT)
	R._flat(st, [v.call(TOP_X, HIGH - RISE, -inner), v.call(TOP_X, HIGH - RISE, inner), v.call(TOP_X, HIGH, inner), v.call(TOP_X, HIGH, -inner)], Room.STEEL_DARK, Vector3(-sg, 0, 0), 0.0)
	# underneath: one plate, level with the stringers' lower edges
	var slope := HIGH / (TOP_X + hx + RUN)
	var low := func(x: float) -> float: return maxf((x + hx) * slope - 0.16, 0.0)
	var foot := -hx + 0.16 / slope
	R._flat(st, [v.call(foot, 0.0, -inner), v.call(TOP_X, low.call(TOP_X), -inner), v.call(TOP_X, low.call(TOP_X), inner), v.call(foot, 0.0, inner)], Room.STEEL_DARK, Vector3(sg * 0.5, -1, 0), 0.0)
	# the stringers: riveted plates, a little higher than the treads
	var high := func(x: float) -> float: return minf((x + hx + RUN) * slope + 0.06, HIGH)
	var knee: float = (HIGH - 0.06) / slope - hx - RUN
	for z: float in [-1.0, 1.0]:
		for face: float in [1.0, -1.0]:   # its outer and its inner side
			var zz := z * (hz if face > 0.0 else inner)
			R._flat(st, [v.call(-hx - 0.04, 0.0, zz), v.call(foot, 0.0, zz), v.call(TOP_X, low.call(TOP_X), zz), v.call(TOP_X, HIGH, zz), v.call(knee, HIGH, zz), v.call(-hx - 0.04, high.call(-hx - 0.04), zz)], Room.STEEL if face > 0.0 else Room.STEEL_DARK, Vector3(0, 0, z * face), 0.0)
		R._flat(st, [v.call(-hx - 0.04, high.call(-hx - 0.04), z * inner), v.call(knee, HIGH, z * inner), v.call(knee, HIGH, z * hz), v.call(-hx - 0.04, high.call(-hx - 0.04), z * hz)], Room.STEEL, Vector3(-sg * 0.5, 1, 0), 0.0)
		R._flat(st, [v.call(-hx - 0.04, 0.0, z * inner), v.call(-hx - 0.04, 0.0, z * hz), v.call(-hx - 0.04, high.call(-hx - 0.04), z * hz), v.call(-hx - 0.04, high.call(-hx - 0.04), z * inner)], Room.STEEL, Vector3(-sg, 0, 0), 0.0)
		R._flat(st, [v.call(foot, 0.0, z * inner), v.call(TOP_X, low.call(TOP_X), z * inner), v.call(TOP_X, low.call(TOP_X), z * hz), v.call(foot, 0.0, z * hz)], Room.STEEL_DARK, Vector3(sg * 0.5, -1, 0), 0.0)
	# the landing on its two legs
	var th := DECK.y
	R._flat(pl, [v.call(TOP_X, HIGH, -hz), v.call(hx, HIGH, -hz), v.call(hx, HIGH, hz), v.call(TOP_X, HIGH, hz)], PLATE, Vector3.UP)
	R._flat(st, [v.call(TOP_X, HIGH - th, -hz), v.call(hx, HIGH - th, -hz), v.call(hx, HIGH - th, hz), v.call(TOP_X, HIGH - th, hz)], Room.STEEL_DARK, Vector3.DOWN, 0.0)
	for z: float in [-1.0, 1.0]:
		Room.strip(st, v.call(TOP_X if sg > 0.0 else hx, HIGH - th, z * hz), Vector3.RIGHT, hx - TOP_X, Vector3.UP, th, Vector3(0, 0, z), Room.STEEL)
		R._bar(st, v.call(hx - 0.1, (HIGH - th) * 0.5, z * (hz - 0.1)), Vector3.BACK, Vector3.RIGHT, Vector3(0.14, HIGH - th, 0.14), Room.STEEL, true)
		F.board(st, v.call(hx - 0.1, 0.02, z * (hz - 0.1)), Vector3(0.26, 0.04, 0.26), Room.STEEL_DARK, 1, 0.004, 0.0)
		R._bar(st, v.call(TOP_X - 0.02, (HIGH - th) * 0.5, z * (hz - 0.1)), Vector3.BACK, Vector3.RIGHT, Vector3(0.1, HIGH - th - 0.02, 0.1), Room.STEEL, true)
	for x: float in [TOP_X, hx]:
		R._flat(st, [v.call(x, HIGH - th, -hz), v.call(x, HIGH - th, hz), v.call(x, HIGH, hz), v.call(x, HIGH, -hz)] if x > TOP_X else [v.call(x, HIGH - th, -hz), v.call(x, HIGH - th, hz), v.call(x, HIGH - RISE, hz), v.call(x, HIGH - RISE, -hz)], Room.STEEL, Vector3(sg if x > TOP_X else -sg, 0, 0), 0.0)
	for r: Array in _stair_rails():
		Room.rail(k, v.call(r[0].x, r[0].y, r[0].z), v.call(r[1].x, r[1].y, r[1].z), r[2], 1.2)


# Its railings, as if up to the right: [from, to, which end has no post].
static func _stair_rails() -> Array:
	var hx := STAIR.x * 0.5
	var z := STAIR.z * 0.5 - IN * 0.5
	var out := []
	var at := func(x: float, zz: float) -> Vector3: return Vector3(x, minf((x + hx + RUN) * HIGH / (TOP_X + hx + RUN), HIGH), zz)
	out.append([at.call(-hx + 0.02, z), at.call(TOP_X, z), 0])
	out.append([at.call(TOP_X, z), at.call(hx - IN, z), 1])
	out.append([at.call(hx - IN, z), at.call(hx - IN, -z), 1])
	out.append([at.call(-hx + 0.02, -z), at.call(TOP_X - 0.05, -z), 0])
	return out


static func stair_solids(look: int) -> Array:
	var sg := 1.0 if look == 0 else -1.0
	var hx := STAIR.x * 0.5
	var hz := STAIR.z * 0.5
	var c := ConvexPolygonShape3D.new()   # one smooth slope over the steps, from the floor a step before the first; open underneath
	var pts := PackedVector3Array()
	for z: float in [-hz, hz]:
		for p: Vector2 in [Vector2(-hx - RUN, 0.0), Vector2(TOP_X, HIGH), Vector2(TOP_X, HIGH - 0.36), Vector2(-hx + 0.24, 0.0)]:
			pts.append(Vector3(p.x * sg, p.y, z))
	c.points = pts
	var out := [[c, Vector3.ZERO, false]]
	out.append(R._solid(minf(TOP_X * sg, hx * sg), maxf(TOP_X * sg, hx * sg), HIGH - DECK.y, HIGH, -hz, hz))
	for z: float in [-1.0, 1.0]:
		for e: Array in [[hx - 0.1, 0.07], [TOP_X - 0.02, 0.05]]:
			out.append(R._solid(e[0] * sg - e[1], e[0] * sg + e[1], 0.0, HIGH - DECK.y, z * (hz - 0.1) - e[1], z * (hz - 0.1) + e[1]))
	for r: Array in _stair_rails():
		out.append_array(Room.rail_solids(Vector3(r[0].x * sg, r[0].y, r[0].z), Vector3(r[1].x * sg, r[1].y, r[1].z)))
	return out
