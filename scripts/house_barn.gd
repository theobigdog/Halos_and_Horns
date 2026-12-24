# The barn (hollow_buildings.gd kind "barn"), its detail pass (Ted, Dec 6, note 45; roof, note 25). The same
# 11 x 10 m plan, the big front doorway, the back loft and the stair up the right wall as before. Outside: board
# walls on a fieldstone footing, white corner boards, a gambrel roof of cedar shakes with white rake boards, a louvred
# cupola with an old copper weathervane (barn_vane.gd), a hay hood and track at the front peak, the sliding doors run back, every window
# and the back hay door shut with board shutters. Two ragged holes in the back wall (one at the floor, one at the back
# loft) where boards have rotted out: a way out for anyone, angel or demon. Inside: timber bents (posts, tie beams,
# braces), knee purlins, rafters and collar ties, the hay track along the ridge, the back loft and a side loft over two
# stalls (partitions, gates swung open, hay racks and troughs).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const BarnVane = preload("res://scripts/barn_vane.gd")
const Fine = preload("res://scripts/finish2_b15.gd")

const W := 11.0
const D := 10.0
const H := 5.0
const T := 0.25
const FLOOR := 0.15
const LOFT := 3.2
const LOFT_EDGE := -0.6       # the back loft's front edge (z)
const SIDE_LOFT := [-2.7, 3.0]   # the side loft (left): its edge x, its front z
const WALL := ["#b4402f", "#8d8a82", "#6e4a30", "#4f74a0"]
const SHAKES := ["#7a6048", "#6a645a", "#86643f", "#63584c"]
const WHITE := Color("#ece6da")
const WOOD := Color("#7a5634")
const DOOR := [0.0, 4.0, 4.0]
# windows and the hay door, all shuttered shut: [side, u, w, bottom, top, state]
const WINDOWS := [["left", -2.5, 1.0, 1.4, 2.4, 0], ["left", 2.5, 1.0, 1.4, 2.4, 0], ["right", -3.0, 1.0, 1.4, 2.4, 0]]
const HAY_DOOR := ["back", 0.0, 1.8, 3.5, 4.75, 0]
const HOLES := [[-3.6, 1.0, FLOOR, 2.0], [3.0, 1.0, 3.25, 4.6]]   # back wall: u, w, bottom, top
# the gambrel: lower and upper pitches, the knee's x, the slabs' thickness, overhangs
const PL := 1.35
const PU := 0.5
const KX := 3.0
const RTH := 0.14
const OH := 0.45
const OHG := 0.35
const STAIR := [3.85, 5.25, 14, 0.28]   # x0, x1, steps, run
const BENTS := [-2.5, 0.0, 2.5]
const GATE_POST := [-2.91, -0.53, -0.31]   # the first stall gate's hinge post: x0, z0, z1 (x1 = x0 + 0.206)


static func roof() -> Dictionary:
	var hw := W * 0.5
	var tvl := RTH * sqrt(1.0 + PL * PL)
	var tvu := RTH * sqrt(1.0 + PU * PU)
	var topw := H + 0.04 + tvl
	var yk := topw + (hw - KX) * PL
	return {"tvl": tvl, "tvu": tvu, "topw": topw, "yk": yk, "ridge": yk + KX * PU, "eave": topw - OH * PL, "z": D * 0.5 + OHG}


# The roof's underside at |x| (where the inside of a slab is).
static func under(x: float) -> float:
	var r := roof()
	x = absf(x)
	if x >= KX:
		return float(r["topw"]) - float(r["tvl"]) + (W * 0.5 - x) * PL
	return float(r["yk"]) - float(r["tvu"]) + (KX - x) * PU


static func ops(HB) -> Dictionary:
	var o := {"front": [HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door")], "back": [], "left": [], "right": []}
	for w: Array in WINDOWS + [HAY_DOOR]:
		o[w[0]].append(HB._op(w[1], w[2], w[3], w[4]))
	for h: Array in HOLES:
		o["back"].append(HB._op(h[0], h[1], h[2], h[3], "hole"))
	return o


# The same openings with no frames drawn round them.
static func _bare(o: Dictionary) -> Dictionary:
	var out := {}
	for side: String in o:
		out[side] = (o[side] as Array).map(func(e: Dictionary) -> Dictionary: return e.merged({"k": "hole"}, true))
	return out


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var hw := W * 0.5
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var op := ops(HB)
	b.shell(K.BARNWOOD, W, D, 0.0, H, _bare(op), wall, WHITE, null, true, T, true, HB.TRIM)   # (the frames: finish2_b15.gd)
	b.shell(K.FIELD, W + 0.12, D + 0.12, 0.0, 0.5, op, Color("#a09888"), WHITE, null, false, 0.24, false)
	for w: Array in WINDOWS + [HAY_DOOR]:
		K.shut_window(b, W, D, w, 0.04)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			HB._timber(b, Vector3(sx * hw - 0.16, 0.5, sz * hd - 0.16), Vector3(sx * hw + 0.16, H - 0.03, sz * hd + 0.16), WHITE, true)
	b.ab(HB.PLANKS, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), Color("#8a6a48"))
	_roof(b, look, HB)
	_frame(b, look, HB)
	_lofts(b, look, HB)
	_stalls(b, look, HB)
	_front(b, look, HB)


static func _roof(b, look: int, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var r := roof()
	var ye: float = r["eave"]
	var yk: float = r["yk"]
	var R: float = r["ridge"]
	var Z: float = r["z"]
	var sh := Color(SHAKES[look])
	# (where two slabs overlap, their ends are a hair apart: lower left, lower right, upper left, upper right)
	var off := {"l-1": 0.0, "l1": 0.012, "u-1": 0.012, "u1": 0.024}
	for sx: float in [-1.0, 1.0]:
		var zl: float = Z + off["l%d" % int(sx)]
		var zu: float = Z + off["u%d" % int(sx)]
		K.prism(b, K.SHAKES, [Vector3(sx * (hw + OH), ye, -zl), Vector3(sx * (hw + OH), ye, zl), Vector3(sx * KX, yk, zl), Vector3(sx * KX, yk, -zl)], RTH, sh)
		K.prism(b, K.SHAKES, [Vector3(sx * KX, yk, -zu), Vector3(sx * KX, yk, zu), Vector3(0, R, zu), Vector3(0, R, -zu)], RTH, sh.lightened(0.03))
	# the ridge cap: two boards over the top
	for sx: float in [-1.0, 1.0]:
		var bas := Basis(Vector3.BACK, sx * atan(PU))
		b.box(K.SHAKES, Vector3(sx * 0.11, R + 0.03 - 0.055 * PU + 0.01 * (sx + 1.0), 0), Vector3(0.24, 0.04, Z * 2.0 + 0.1), sh.darkened(0.15), false, bas)
	# (solid to the boards' tops, and down into the roof under them: Dec 20, a flat disguise sank into them)
	var crest := ConvexPolygonShape3D.new()
	var cp := PackedVector3Array()
	for z: float in [-Z - 0.05, Z + 0.05]:
		for sx: float in [-1.0, 1.0]:
			var out := 0.11 + 0.12 / sqrt(1.0 + PU * PU)
			var top := R + 0.05 + 0.02 * sqrt(1.0 + PU * PU)
			cp.append_array([Vector3(sx * out, top - PU * out, z), Vector3(sx * out, top - PU * out - 0.12, z)])
		cp.append(Vector3(0, R + 0.05 + 0.02 * sqrt(1.0 + PU * PU), z))
	crest.points = cp
	b.shapes.append([crest, Transform3D.IDENTITY])
	# the gable ends up under the roof (their tops buried in it), the infill over the side walls
	var tvl: float = r["tvl"]
	var tvu: float = r["tvu"]
	var wall := Color(WALL[look])
	for sz: float in [-1.0, 1.0]:
		var z: float = sz * hd
		K.prism(b, K.BARNWOOD, [Vector3(-hw, H, z), Vector3(hw, H, z), Vector3(hw, under(hw) + 0.05, z), Vector3(KX, yk - tvu + 0.03, z), Vector3(0, R - tvu + 0.05, z),
				Vector3(-KX, yk - tvu + 0.03, z), Vector3(-hw, under(hw) + 0.05, z)], T, wall, true, Vector3.BACK * sz)
	for sx: float in [-1.0, 1.0]:
		K.prism(b, K.BARNWOOD, [Vector3(sx * hw, H, -hd + T), Vector3(sx * hw, under(hw) + 0.05, -hd + T), Vector3(sx * (hw - T), under(hw - T) + 0.05, -hd + T),
				Vector3(sx * (hw - T), H, -hd + T)], D - T * 2.0, wall, true, Vector3.FORWARD)
	# white rake boards up the gables' edges, in front of the slabs' ends
	for sz: float in [-1.0, 1.0]:
		var zf: float = sz * (Z + 0.05)
		for sx: float in [-1.0, 1.0]:
			_board(b, Vector3(sx * (hw + OH), ye - 0.1, zf), Vector3(sx * KX, yk - 0.1, zf), 0.24, WHITE)
			var zu: float = zf + sz * (0.016 if sx > 0.0 else 0.008)   # (not in the other boards' planes where they cross)
			_board(b, Vector3(sx * KX, yk - 0.1, zu), Vector3(0, R - 0.1, zu), 0.24, WHITE)
	# the cupola on the ridge: a louvred box (the louvres are dress()'s), its own little hipped roof
	var cy0 := R - tvu - 0.01
	b.ab(MS.PAINT, Vector3(-0.55, cy0, -0.55), Vector3(0.55, R + 0.9, 0.55), WHITE)
	var cr := R + 0.9
	for i in 4:
		var a := Vector3(-0.72, cr - 0.04, -0.72)
		var c := Vector3(0.72, cr - 0.04, -0.72)
		var rot := Basis(Vector3.UP, PI * 0.5 * i)
		K.prism(b, K.SHAKES, [rot * a, rot * c, Vector3(0, cr + 0.62, 0)], 0.05, sh.darkened(0.08), true, rot * Vector3(0, 0.6, -1).normalized())


# A flat board between two points, its face to z, `wide` tall (a rake board).
static func _board(b, a: Vector3, c: Vector3, wide: float, col: Color) -> void:
	var dir := (c - a).normalized()
	var up := Vector3.BACK.cross(dir).normalized()
	if up.y < 0.0:
		up = -up
	b.box(MS.PAINT, (a + c) * 0.5, Vector3(a.distance_to(c) + 0.1, wide, 0.04), col, false, Basis(dir, up, dir.cross(up)))


# The timber frame: wall plates, three bents (posts at the knee lines up to the purlins, tie beams over the aisle,
# braces), rafters and collar ties, the hay track's beam under the ridge.
static func _frame(b, look: int, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var r := roof()
	var yk: float = r["yk"]
	var R: float = r["ridge"]
	var tvl: float = r["tvl"]
	var tvu: float = r["tvu"]
	var wood := WOOD
	var px := KX - 0.1
	var ptop := yk - tvl - 0.24
	for sx: float in [-1.0, 1.0]:
		HB._timber(b, Vector3(sx * px - 0.1, ptop - 0.2, -hd + T), Vector3(sx * px + 0.1, ptop, hd - T), wood.darkened(0.1), true)
		HB._timber(b, Vector3(sx * (hw - T) - (0.0 if sx > 0.0 else -0.2), H - 0.2, -hd + T), Vector3(sx * (hw - T) + (-0.2 if sx > 0.0 else 0.0), H - 0.016, hd - T), wood, true)
	for z: float in BENTS:
		var tie := 6.0
		for sx: float in [-1.0, 1.0]:
			HB._timber(b, Vector3(sx * px - 0.11, FLOOR, z - 0.11), Vector3(sx * px + 0.11, ptop - 0.2, z + 0.11), wood, true)
			# a girt out to the wall plate at the eaves, braced
			HB._timber(b, Vector3(minf(sx * (px + 0.11), sx * (hw - T - 0.01)), H - 0.4, z - 0.09), Vector3(maxf(sx * (px + 0.11), sx * (hw - T - 0.01)), H - 0.2, z + 0.09), wood.darkened(0.05), true)
			HB._beam(b, Vector3(sx * (px + 0.08), H - 1.2, z), Vector3(sx * (px + 0.8), H - 0.42, z), wood, Vector2(0.12, 0.12))
			HB._beam(b, Vector3(sx * (px - 0.08), tie - 0.8, z), Vector3(sx * (px - 0.8), tie - 0.22, z), wood, Vector2(0.12, 0.12))
		HB._timber(b, Vector3(-px + 0.11, tie - 0.22, z - 0.1), Vector3(px - 0.11, tie, z + 0.1), wood.darkened(0.08), true)
		# a collar tie high up between the upper rafters
		var cy := R - tvu - 0.9
		var cx := (R - tvu - cy) / PU - 0.06
		HB._timber(b, Vector3(-cx, cy - 0.18, z - 0.08), Vector3(cx, cy, z + 0.08), wood.darkened(0.1), true)
	# rafters: lower and upper, both sides, every 0.9 m
	var sll := sqrt(1.0 + PL * PL)
	var slu := sqrt(1.0 + PU * PU)
	for i in 11:
		var z := -4.5 + i * 0.9
		for sx: float in [-1.0, 1.0]:
			var nl := Vector3(sx * PL, 1.0, 0) / sll
			var nu := Vector3(sx * PU, 1.0, 0) / slu
			var a := Vector3(sx * (hw - T - 0.04), under(hw - T - 0.04), z) - nl * 0.075
			var c := Vector3(sx * (KX + 0.02), under(KX + 0.02), z) - nl * 0.075
			HB._beam(b, a, c, wood.lightened(0.03 * (i % 3)), Vector2(0.09, 0.14))
			var a2 := Vector3(sx * (KX - 0.02), under(KX - 0.02), z) - nu * 0.075
			var c2 := Vector3(sx * 0.05, under(0.05), z) - nu * 0.075
			HB._beam(b, a2, c2, wood.lightened(0.03 * (i % 3)), Vector2(0.09 if sx > 0.0 else 0.08, 0.14))
	# the hay track's beam along under the ridge, out through the front gable to the hood
	HB._timber(b, Vector3(-0.08, R - tvu - 0.42, -hd + T), Vector3(0.08, R - tvu - 0.22, hd + 1.3), wood.darkened(0.12), true)


static func _lofts(b, look: int, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var planks := Color("#9a7650")
	var dark := Color("#5e3e24")
	b.ab(HB.PLANKS, Vector3(-hw + T, LOFT - 0.2, -hd + T), Vector3(hw - T, LOFT, LOFT_EDGE), planks)
	b.ab(HB.PLANKS, Vector3(-hw + T, LOFT - 0.2, LOFT_EDGE), Vector3(SIDE_LOFT[0], LOFT, SIDE_LOFT[1]), planks.darkened(0.04))
	# joists under them, the edge beams, posts
	for i in 9:
		var x := -4.6 + i * 1.15
		HB._timber(b, Vector3(x - 0.07, LOFT - 0.38, -hd + T), Vector3(x + 0.07, LOFT - 0.2, LOFT_EDGE - 0.232), dark.lightened(0.1), false)
	for i in 4:
		var z := LOFT_EDGE + 0.5 + i * 0.85
		HB._timber(b, Vector3(-hw + T, LOFT - 0.38, z - 0.07), Vector3(SIDE_LOFT[0] - 0.232, LOFT - 0.2, z + 0.07), dark.lightened(0.1), false)
	HB._timber(b, Vector3(-hw + T, LOFT - 0.42, LOFT_EDGE - 0.22), Vector3(hw - T, LOFT - 0.2, LOFT_EDGE), dark, true)
	HB._timber(b, Vector3(SIDE_LOFT[0] - 0.22, LOFT - 0.41, LOFT_EDGE + 0.012), Vector3(SIDE_LOFT[0], LOFT - 0.2, SIDE_LOFT[1]), dark, true)
	for x: float in [-1.4, 1.4]:
		HB._timber(b, Vector3(x - 0.12, FLOOR, LOFT_EDGE - 0.2), Vector3(x + 0.12, LOFT - 0.42, LOFT_EDGE - 0.004), dark, true)
	for z: float in [1.25, SIDE_LOFT[1] - 0.12]:
		HB._timber(b, Vector3(SIDE_LOFT[0] - 0.21, FLOOR, z - 0.11), Vector3(SIDE_LOFT[0] - 0.004, LOFT - 0.42, z + 0.11), dark, true)
	# the stair up the right wall to the back loft, a rail up its open side
	var n: int = STAIR[2]
	var run: float = STAIR[3]
	var rise := (LOFT - FLOOR) / n
	var zs := LOFT_EDGE + run * n
	for i in n:   # (drawn in finish2_b15.gd, open between the treads over a slatted crib: here only what you walk on and bump into)
		b.solid(Vector3(STAIR[0], FLOOR, zs - run * i), Vector3(STAIR[1], FLOOR + rise * (i + 1), zs - run * (i + 1)))
	var ra := Vector3(STAIR[0] - 0.05, FLOOR + 0.5, zs)
	var rc := Vector3(STAIR[0] - 0.05, LOFT + 0.5, LOFT_EDGE)
	var rd := (rc - ra).normalized()
	var rb := Basis(Vector3.RIGHT, rd.cross(Vector3.RIGHT).normalized() * -1.0, -rd)
	b.cbox((ra + rc) * 0.5 + Vector3.UP * 0.25, Vector3(0.08, 0.9, ra.distance_to(rc)), rb)
	# rails round both lofts' edges, their posts on the floor (6 mm further back, so none is flush with a bent's post)
	b.rail(Vector3(STAIR[0] - 0.06, LOFT, LOFT_EDGE - 0.066), Vector3(SIDE_LOFT[0] - 0.06, LOFT, LOFT_EDGE - 0.066), 1.0, dark, true)
	b.rail(Vector3(SIDE_LOFT[0] - 0.06, LOFT, LOFT_EDGE - 0.066), Vector3(SIDE_LOFT[0] - 0.06, LOFT, SIDE_LOFT[1] - 0.06), 1.0, dark)
	b.rail(Vector3(-hw + T + 0.06, LOFT, SIDE_LOFT[1] - 0.06), Vector3(SIDE_LOFT[0] - 0.06, LOFT, SIDE_LOFT[1] - 0.06), 1.0, dark, true)


# Two stalls under the side loft: board partitions with a cap rail, gates swung open into the aisle, a hay rack and a
# trough on the wall in each.
static func _stalls(b, look: int, HB) -> void:
	var hw := W * 0.5
	var bw := Color("#8a6644")
	var x0 := -hw + T + 0.01
	var x1: float = SIDE_LOFT[0] - 0.25
	for z: float in [LOFT_EDGE + 0.1, 1.25, SIDE_LOFT[1] - 0.12]:
		b.ab(K.BARNWOOD, Vector3(x0, FLOOR, z - 0.03), Vector3(x1, 1.4, z + 0.03), bw)
		HB._timber(b, Vector3(x0, 1.4, z - 0.05), Vector3(x1, 1.48, z + 0.05), WOOD.darkened(0.2), true)
	# the gates (DoorKit, gates()): each hung on strap hinges and pintles from a post, swung out into the aisle; the
	# first stall's gate has a post of its own by the partition
	HB._timber(b, Vector3(GATE_POST[0], FLOOR, GATE_POST[1]), Vector3(GATE_POST[0] + 0.206, LOFT - 0.42, GATE_POST[2]), Color("#5e3e24"), true)
	for g: Dictionary in gates():
		DK.collide(b, g)
	# a trough in each stall against the left wall
	for z: float in [0.45, 2.1]:
		b.ab(HB.BOARDS, Vector3(x0 + 0.02, 0.55, z - 0.5), Vector3(x0 + 0.42, 0.85, z + 0.5), WOOD)


# The front: the sliding doors run back outside along the wall, their track and hood; the hay door on the front
# gable (shut, as a decoration), the hood over the hay track's end.
static func _front(b, look: int, HB) -> void:
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var fz := hd + 0.02
	for sx: float in [-1.0, 1.0]:
		var x0 := minf(sx * 2.12, sx * 4.15)
		var x1 := maxf(sx * 2.12, sx * 4.15)
		b.ab(K.BARNWOOD, Vector3(x0, 0.1, fz), Vector3(x1, 4.1, fz + 0.12), wall.darkened(0.1))
		for e: Array in [[x0 + 0.01, 0.11, x1 - 0.01, 0.32], [x0 + 0.01, 3.88, x1 - 0.01, 4.09]]:
			b.ab(MS.PAINT, Vector3(e[0], e[1], fz + 0.106), Vector3(e[2], e[3], fz + 0.18), WHITE, false)
		b.ab(MS.PAINT, Vector3(x0, 0.1, fz + 0.094), Vector3(x0 + 0.2, 4.1, fz + 0.195), WHITE, false)
		b.ab(MS.PAINT, Vector3(x1 - 0.2, 0.1, fz + 0.094), Vector3(x1, 4.1, fz + 0.195), WHITE, false)
		var dg := Vector2(x1 - x0 - 0.2, 3.56)
		var ang := atan2(dg.y, dg.x)
		for s2: float in [1.0, -1.0]:
			b.box(MS.PAINT, Vector3((x0 + x1) * 0.5, 2.1, fz + 0.13 + (0.01 if s2 > 0.0 else 0.0)), Vector3(dg.length(), 0.18, 0.07), WHITE, false, Basis(Vector3(0, 0, 1), ang * s2))
	b.ab(HB.IRON, Vector3(-4.4, 4.12, fz), Vector3(4.4, 4.3, fz + 0.2), Color("#3a3a3e"), false)
	b.ab(MS.PAINT, Vector3(-4.5, 4.3, hd - 0.02), Vector3(4.5, 4.42, hd + 0.34), WHITE.darkened(0.04), false)
	# the front gable's hay door (shut) and its white frame and X
	var zf := hd + 0.06
	b.ab(K.BARNWOOD, Vector3(-0.9, H + 0.5, zf - 0.1), Vector3(0.9, H + 2.0, zf + 0.06), wall.darkened(0.12), false)
	for e: Array in [[-1.04, H + 0.41, 1.04, H + 0.55, 0.12], [-1.04, H + 2.0, 1.04, H + 2.14, 0.12], [-1.05, H + 0.4, -0.9, H + 2.15, 0.135], [0.9, H + 0.4, 1.05, H + 2.15, 0.135]]:
		b.ab(MS.PAINT, Vector3(e[0], e[1], zf - (0.0 if e[4] < 0.13 else 0.006)), Vector3(e[2], e[3], zf + e[4]), WHITE, false)
	for s2: float in [1.0, -1.0]:
		b.box(MS.PAINT, Vector3(0, H + 1.27, zf + 0.07 + (0.01 if s2 > 0.0 else 0.0)), Vector3(2.15, 0.14, 0.06), WHITE, false, Basis(Vector3(0, 0, 1), s2 * atan2(1.5, 1.8)))
	# the hay hood: a little gabled roof over the track's end
	var r := roof()
	var R: float = r["ridge"]
	var ty: float = R - float(r["tvu"]) - 0.22
	var hz0: float = float(r["z"]) + 0.03
	var hz1 := hd + 1.45
	for sx: float in [-1.0, 1.0]:
		var e := 0.01 if sx > 0.0 else 0.0
		K.prism(b, K.SHAKES, [Vector3(0, ty + 0.62, hz0 + e), Vector3(0, ty + 0.62, hz1 + e), Vector3(sx * 0.55, ty + 0.25, hz1 + e), Vector3(sx * 0.55, ty + 0.25, hz0 + e)], 0.05, Color(SHAKES[look]).darkened(0.1 if sx > 0.0 else 0.06), false)


# ---------------------------------------------------------------- the fine work

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		var wood := Color(WALL[look]).darkened(0.15)
		for w: Array in WINDOWS:
			K.shutters(k, W, D, w, wood, Color(0.12, 0.11, 0.1), 0.04)
		K.shutters(k, W, D, HAY_DOOR, wood, Color(0.12, 0.11, 0.1), 0.04)
		_holes(k, look)
		_cupola(k)
		_track(k)
		_racks(k)
		_doors_hardware(k)
		for g: Dictionary in gates():
			DK.draw(k, g)
		_lanterns(k)
		_cache[look] = K.commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	Fine.barn(root, _fine())
	K.light(root, Vector3(0.0, 4.4, LANTERNS[0].z), Color(1.0, 0.82, 0.58), 0.8, 8.0)   # (just under each lantern)
	K.light(root, Vector3(0.0, 4.4, LANTERNS[1].z), Color(1.0, 0.82, 0.58), 0.6, 7.0)
	BarnVane.add(root, Vector3(0, float(roof()["ridge"]) + 1.5, 0))   # (on the cupola's peak: its own mesh and shader)


# What finish2_b15.gd draws: the stair, the joinery round every opening but the ragged one.
static func _fine() -> Dictionary:
	var n: int = STAIR[2]
	var run: float = STAIR[3]
	var list := []
	for w: Array in WINDOWS + [HAY_DOOR, ["front", DOOR[0], DOOR[1], FLOOR, DOOR[2]], ["back", HOLES[0][0], HOLES[0][1], HOLES[0][2], HOLES[0][3]]]:
		var f := K.wall_frame(w[0], W, D, w[1], 0.0)
		list.append([f[0], f[2], w[2], w[3], w[4], "win" if w.size() > 5 else ("door" if w[0] == "front" else "side")])
	return {"half": T * 0.5, "openings": list, "stair": {"x0": STAIR[0], "x1": STAIR[1], "z0": LOFT_EDGE + run * n, "rise": (LOFT - FLOOR) / n, "run": run, "n": n, "floor": FLOOR, "up": LOFT}}


# Ragged board ends round the hole in the back wall up at the loft: the boards above and below snapped off short, one
# hanging by a nail.
static func _holes(k: Dictionary, look: int) -> void:
	var paint := K.s(k, "paint")
	var hd := D * 0.5
	var wall := Color(WALL[look])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4517
	for h: Array in HOLES:
		var ragged: bool = h != HOLES[0]   # (the one at the floor is a doorway now, framed by finish2_b15.gd; the dice fall as before for the other)
		var u: float = h[0]
		var w: float = h[1]
		var bot: float = h[2]
		var top: float = h[3]
		var n := int(w / 0.15)
		for i in n:
			var x := u - w * 0.5 + (i + 0.5) * w / n
			var bw := w / n - 0.01
			# a jagged stub hanging from the top, another standing from the bottom (outer face)
			var hang := rng.randf_range(0.03, 0.22)
			var hc := wall.darkened(rng.randf_range(0.05, 0.25))
			if ragged:
				P.hbox(paint, Vector3(x, top - hang * 0.5, -hd + 0.05), Vector3(bw, hang, 0.03), hc)
			if bot > FLOOR + 0.05:
				var st := rng.randf_range(0.03, 0.18)
				P.hbox(paint, Vector3(x, bot + st * 0.5, -hd + 0.05), Vector3(bw, st, 0.03), wall.darkened(rng.randf_range(0.05, 0.25)))
		if not ragged:
			continue
		# one board hanging by a nail across the side of the hole
		P.hbox(paint, Vector3(u - w * 0.5 - 0.02, (bot + top) * 0.5 + 0.1, -hd - 0.02), Vector3(0.14, top - bot - 0.1, 0.025), wall.darkened(0.2), Basis(Vector3.BACK, 0.12))


# The cupola's louvres: slats on all four sides, corner boards.
static func _cupola(k: Dictionary) -> void:
	var r := roof()
	var R: float = r["ridge"]
	var paint := K.s(k, "paint")
	for i in 4:
		var rot := Basis(Vector3.UP, PI * 0.5 * i)
		for j in 6:
			var y := R + 0.2 + j * 0.11
			P.hbox(paint, rot * Vector3(0, y, 0.575), Vector3(0.84, 0.035, 0.09), Color(0.9, 0.88, 0.82), rot * Basis(Vector3.RIGHT, 0.5))
		P.hbox(paint, rot * Vector3(0.5, R + 0.5, 0.58), Vector3(0.12, 0.84, 0.05), Color(0.93, 0.91, 0.86), rot)
		P.hbox(paint, rot * Vector3(-0.5, R + 0.5, 0.58), Vector3(0.12, 0.84, 0.05), Color(0.93, 0.91, 0.86), rot)
		P.hbox(paint, rot * Vector3(0, R + 0.86, 0.6), Vector3(1.2, 0.08, 0.06), Color(0.9, 0.88, 0.82), rot)


# The hay track: a steel rail under the beam, a trolley with a pulley and a hanging rope and fork.
static func _track(k: Dictionary) -> void:
	var r := roof()
	var y: float = float(r["ridge"]) - float(r["tvu"]) - 0.42
	var steel := K.s(k, "steel")
	var iron := K.s(k, "iron")
	var ic := Color(0.15, 0.15, 0.16)
	P.hbox(steel, Vector3(0, y - 0.05, 0.4), Vector3(0.06, 0.1, D + 2.0), Color(0.35, 0.35, 0.37))
	var tc := Vector3(0, y - 0.18, 2.2)
	P.hbox(iron, tc, Vector3(0.12, 0.22, 0.4), ic)
	for z: float in [-0.12, 0.12]:
		P.lathe(iron, [[0.0, -0.02, ic], [0.06, -0.02], [0.06, 0.02], [0.0, 0.02]], tc + Vector3(0.07, 0.1, z), 10)
	P.lathe(iron, [[0.0, -0.03, ic], [0.14, -0.03], [0.14, 0.03], [0.0, 0.03]], tc + Vector3(0, -0.3, 0), 14)
	var rope := K.s(k, "cloth")
	DK.tube(rope, [tc + Vector3(0.0, -0.3, 0.14), tc + Vector3(0.02, -2.45, 0.16)], 0.014, Color(0.72, 0.62, 0.42), 5)
	DK.tube(rope, [tc + Vector3(0.0, -0.3, -0.14), tc + Vector3(0.0, -0.4, -1.8), Vector3(0, y - 0.6, -4.4)], 0.014, Color(0.72, 0.62, 0.42), 5)
	var f := tc + Vector3(0.02, -2.45, 0.16)   # (so the fork's tines clear the tie beam under it: at -2.6 they went 6 cm in)
	P.hbox(iron, f + Vector3(0, -0.1, 0), Vector3(0.5, 0.05, 0.05), ic)
	for x: float in [-0.22, 0.22]:
		DK.tube(iron, [f + Vector3(x, -0.1, 0), f + Vector3(x * 1.1, -0.6, 0.06), f + Vector3(x * 0.9, -0.85, 0.16)], 0.015, ic, 5)


# A slatted hay rack over each trough.
static func _racks(k: Dictionary) -> void:
	var paint := K.s(k, "paint")
	var x0 := -W * 0.5 + T + 0.02
	for z: float in [0.45, 2.1]:
		P.hbox(paint, Vector3(x0 + 0.3, 1.0, z), Vector3(0.06, 0.06, 1.0), WOOD.darkened(0.2))
		P.hbox(paint, Vector3(x0 + 0.03, 1.65, z), Vector3(0.06, 0.06, 1.0), WOOD.darkened(0.2))
		for i in 9:
			var zz := z - 0.44 + i * 0.11
			P.hbox(paint, Vector3(x0 + 0.17, 1.33, zz), Vector3(0.025, 0.72, 0.025), WOOD.darkened(0.1), Basis(Vector3.BACK, 0.42))


# The sliding doors' rollers on the track, handles; strap hinges on the stall gates' posts.
static func _doors_hardware(k: Dictionary) -> void:
	var iron := K.s(k, "iron")
	var ic := Color(0.12, 0.12, 0.13)
	var fz := D * 0.5 + 0.02
	# (each door hangs from two hangers: a strap bolted down its face, up to a wheel that runs along the track's face on
	# an axle; a stay at the foot of the wall keeps the door's bottom in line, a stop at each end of the track)
	for x: float in [-3.85, -2.45, 2.45, 3.85]:
		P.hbox(iron, Vector3(x, 3.98, fz + 0.205), Vector3(0.07, 0.36, 0.014), ic)
		for y: float in [3.86, 4.06]:
			P.hbox(iron, Vector3(x, y, fz + 0.214), Vector3(0.02, 0.02, 0.006), ic.lightened(0.1))
		P.into(iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 4.21, fz + 0.232)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, -0.02, ic], [0.07, -0.02], [0.074, -0.012], [0.074, 0.012], [0.07, 0.02], [0.0, 0.02]], Vector3.ZERO, 16))
		DK.tube(iron, [Vector3(x, 4.21, fz + 0.2), Vector3(x, 4.21, fz + 0.262)], 0.012, ic.lightened(0.15), 6)
	for sx: float in [-1.0, 1.0]:
		P.hbox(iron, Vector3(sx * 4.38, 4.21, fz + 0.23), Vector3(0.04, 0.12, 0.05), ic)
		P.hbox(iron, Vector3(sx * 2.06, 0.08, fz + 0.155), Vector3(0.06, 0.12, 0.05), ic)
	for x: float in [-2.35, 2.35]:
		DK.tube(iron, [Vector3(x, 1.2, fz + 0.2), Vector3(x, 1.2, fz + 0.27), Vector3(x, 1.5, fz + 0.27), Vector3(x, 1.5, fz + 0.2)], 0.014, ic, 5)


# Two hanging lanterns, each from the middle of a tie beam's underside (Ted, Dec 13: "not connected to the support rod,
# and one entire fixture is just floating": the front one hung from nothing between two bents, and each rod stopped
# short of its lantern). Now: an iron eye plate screwed under the beam, a rod from it down into a ring on the
# lantern's cap, the ring sitting on the cap's peak.
const LANTERNS := [Vector3(0.0, 5.78, 2.5), Vector3(0.0, 5.78, -2.5)]   # (under the tie beams of BENTS[2], BENTS[0])

static func _lanterns(k: Dictionary) -> void:
	var iron := K.s(k, "iron")
	var ic := Color(0.1, 0.1, 0.1)
	for at: Vector3 in LANTERNS:
		var lc := at + Vector3(0, -1.2, 0)
		# the eye plate under the beam (its top inside the beam) and the eye hanging from it
		P.hbox(iron, at + Vector3(0, -0.006, 0), Vector3(0.07, 0.02, 0.07), ic)
		DK.tube(iron, [at + Vector3(0, -0.014, -0.018), at + Vector3(0, -0.04, -0.018), at + Vector3(0, -0.052, 0), at + Vector3(0, -0.04, 0.018), at + Vector3(0, -0.014, 0.018)], 0.006, ic, 5)
		# the rod, from inside the eye down into the ring on the cap
		var ring_y := lc.y + 0.3
		DK.tube(iron, [at + Vector3(0, -0.04, 0), Vector3(at.x, ring_y + 0.012, at.z)], 0.008, ic, 5)
		DK.tube(iron, [Vector3(at.x - 0.02, ring_y - 0.03, at.z), Vector3(at.x - 0.02, ring_y + 0.01, at.z), Vector3(at.x, ring_y + 0.022, at.z), Vector3(at.x + 0.02, ring_y + 0.01, at.z), Vector3(at.x + 0.02, ring_y - 0.03, at.z)], 0.006, ic, 5)   # (its feet in the cap)
		P.hbox(iron, lc + Vector3(0, 0.2, 0), Vector3(0.2, 0.03, 0.2), ic)
		P.lathe(iron, [[0.0, 0.215, ic], [0.13, 0.215], [0.0, 0.29]], lc, 4)
		P.hbox(iron, lc + Vector3(0, -0.06, 0), Vector3(0.16, 0.03, 0.16), ic)
		for cx: float in [-0.075, 0.075]:
			for cz: float in [-0.075, 0.075]:
				P.hbox(iron, lc + Vector3(cx, 0.07, cz), Vector3(0.015, 0.25, 0.015), ic)
		P.hbox(K.s(k, "glass"), lc + Vector3(0, 0.07, 0), Vector3(0.14, 0.24, 0.14), Color.WHITE)
		P.blob(K.s(k, "bulb"), lc + Vector3(0, 0.04, 0), Vector3(0.025, 0.045, 0.025), Color(1, 0.85, 0.55))

# The stall gates: ledged-and-braced board gates between the posts (no frame: the posts are the frame), each hung on
# two strap hinges whose pintles are driven into its post's aisle face, swung 75 degrees out into the aisle.
static func gates() -> Array:
	var res := []
	var px := -2.807   # (the posts' middle, x -2.91 to -2.704)
	for g: Array in [[float(GATE_POST[2]), 1.14], [1.36, float(SIDE_LOFT[1]) - 0.23]]:
		var w: float = g[1] - g[0]
		res.append(DK.make({"at": Vector3(px, FLOOR, (g[0] + g[1]) * 0.5), "along": Vector3.BACK, "out": Vector3.RIGHT,
			"w": w, "h": 1.3, "wall": 0.206, "frame": "none", "style": "plank", "hinge": -1.0, "swing": 1.0, "open": 75.0,
			"hardware": "ring", "col": Color("#8a6644").lightened(0.05), "thick": 0.05}))
	return res


# The barn's windows and hay door are shuttered: nothing to climb out of.
static func open_windows(_look: int) -> Array:
	return []
