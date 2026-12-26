# The walk-in Tavern's rooms (tavern.gd builds the shell): the partitions' faces, the taproom (bar counter with hand
# pumps, kegs on a stillage with little taps of the great tun's pattern, a back shelf, three tables with benches and
# stools, the hearth), the kitchen (work table, stone sink, shelves, a cellar trapdoor, a flour barrel), the stair's
# string, balusters and handrail, and upstairs a bench on the landing, a peg rail, and in each guest room a bed and a
# chest. Looks are drawn into tavern.gd's village buckets (kv: RV's materials) and house-kit buckets (kh: cloth);
# `collide(b)` gives each piece a plain box. Tables, shelves, counter and chests are bare: maps put props on them.
extends RefCounted

const TV = preload("res://scripts/tavern.gd")
const RV = preload("res://scripts/refined_village_a.gd")
const K = preload("res://scripts/house_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const DK = preload("res://scripts/door_kit.gd")

const FY := TV.FY
const F2 := TV.F2
# [centre x, centre z, along x?] tables; benches run beside the long sides
const TABLES := [[-1.7, 0.5, true], [-1.5, 2.5, false]]
const T3 := Vector3(2.2, 0.0, 1.9)            # the small square table by the hearth, a stool each side
const COUNTER := [0.6, 3.85, -0.2, 0.4, 1.1]  # x0, x1, z0, z1, height
const STILL := [0.6, 2.9, -1.54, -0.95]
const KEGS := [0.95, 1.75, 2.55]
const KEG_Y := 1.43                           # (above the floor)
const KEG_Z := -1.25
const BEDS := [[2.4, 3.5, 0.12, 2.1], [2.4, 3.5, -2.1, -0.12]]   # x0, x1, z0, z1 (the head at the partition)
const CHESTS := [[2.5, 3.4, 2.25, 2.7], [2.5, 3.4, -2.7, -2.25]]
const BLANKET := ["#7a2f2a", "#3f5a3a", "#3a4a6a", "#6a4a2a"]
const WOOD := Color(0.42, 0.31, 0.21, 0.8)


# ---------------------------------------------------------------- collision

static func collide(b) -> void:
	var c: Array = COUNTER
	b.solid(Vector3(c[0], FY, c[2]), Vector3(c[1], FY + float(c[4]), c[3]))
	b.solid(Vector3(STILL[0], FY, STILL[2]), Vector3(STILL[1], FY + KEG_Y + 0.3, STILL[3]))
	b.solid(Vector3(STILL[0], FY + 2.03, -1.54), Vector3(STILL[1], FY + 2.08, -1.29))
	for t: Array in TABLES:
		var hx := 0.8 if t[2] else 0.4
		var hz := 0.4 if t[2] else 0.8
		b.solid(Vector3(t[0] - hx, FY, t[1] - hz), Vector3(t[0] + hx, FY + 0.76, t[1] + hz))
		for sg: float in [-1.0, 1.0]:
			var bc := Vector3(t[0], 0, t[1]) + (Vector3(0, 0, sg * 0.6) if t[2] else Vector3(sg * 0.7, 0, 0))
			var bs := Vector3(1.5, 0, 0.3) if t[2] else Vector3(0.3, 0, 1.5)
			b.solid(Vector3(bc.x - bs.x * 0.5, FY, bc.z - bs.z * 0.5), Vector3(bc.x + bs.x * 0.5, FY + 0.45, bc.z + bs.z * 0.5))
	b.solid(Vector3(T3.x - 0.4, FY, T3.z - 0.4), Vector3(T3.x + 0.4, FY + 0.76, T3.z + 0.4))
	for sx: float in [-0.75, 0.75]:
		b.solid(Vector3(T3.x + sx - 0.17, FY, T3.z - 0.17), Vector3(T3.x + sx + 0.17, FY + 0.48, T3.z + 0.17))
	# the kitchen
	b.solid(Vector3(-0.55, FY, -3.05), Vector3(0.95, FY + 0.8, -2.35))
	b.solid(Vector3(1.3, FY, -3.75), Vector3(2.5, FY + 0.85, -3.2))
	for y: float in [0.5, 1.0, 1.5]:
		b.solid(Vector3(-4.75, FY + y - 0.03, -3.6), Vector3(-4.42, FY + y, -1.95))
	b.solid(Vector3(3.57, FY, -3.53), Vector3(4.23, FY + 0.8, -2.87))
	# upstairs
	for i in 2:
		var bd: Array = BEDS[i]
		b.solid(Vector3(bd[0], F2, bd[2]), Vector3(bd[1], F2 + 0.55, bd[3]))
		var ch: Array = CHESTS[i]
		b.solid(Vector3(ch[0], F2, ch[2]), Vector3(ch[1], F2 + 0.5, ch[3]))
	b.solid(Vector3(-2.9, F2, 3.3), Vector3(-1.5, F2 + 0.45, 3.72))


# ---------------------------------------------------------------- the look

static func dress(kv: Dictionary, _kh: Dictionary, _look: int) -> void:
	_partitions(kv)
	_bar(kv)
	_hearth(kv)
	_kitchen(kv)
	_stair(kv)
	_upstairs(kv)


# (The walls themselves, inner faces and partitions, their timber and trim: finish2_b14.gd, Dec 24.)
static func _partitions(kv: Dictionary) -> void:
	# over each opening of the kitchen's partition, a beam
	var x0 := TV.SX1
	var x1 := TV.HW - TV.T
	for e: Array in [[x0, -2.0], [3.15, x1]]:
		RV._beam(kv, Vector3(e[0], FY + 2.52, TV.P0_Z + 0.09), Vector3(e[1], FY + 2.52, TV.P0_Z + 0.09), 0.16, 0.06, Vector3.BACK, RV.OAK_D, 500.0 + float(e[0]))


# The bar: a boarded counter with an oak top and a foot rail, three hand pumps (for whoever stands behind it: -z), kegs lying on a stillage behind it, each
# with a little tap of the great tun's pattern (RV._tap, shrunk), a shelf over them.
static func _bar(kv: Dictionary) -> void:
	var c: Array = COUNTER
	var pl := RV._s(kv, "planks")
	var x0: float = c[0]
	var x1: float = c[1]
	var z0: float = c[2]
	var z1: float = c[3]
	var top := FY + float(c[4])
	P.hbox(pl, Vector3((x0 + x1) * 0.5, (FY + top - 0.06) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, top - 0.06 - FY, z1 - z0), Color(0.4, 0.29, 0.2, 0.2))
	# the front's panels: muntins standing proud
	var n := 6
	for i in n + 1:
		var x := lerpf(x0 + 0.05, x1 - 0.05, float(i) / n)
		RV._beam(kv, Vector3(x, FY + 0.12, z1 + 0.012), Vector3(x, top - 0.1, z1 + 0.012), 0.08, 0.03, Vector3.BACK, RV.OAK_D, 520.0 + i)
	RV._beam(kv, Vector3(x0, FY + 0.08, z1 + 0.014), Vector3(x1, FY + 0.08, z1 + 0.014), 0.14, 0.032, Vector3.BACK, RV.OAK_D, 530.0)
	for k in 3:
		var z := lerpf(z0 + 0.1, z1 - 0.1, k / 2.0)
		RV._beam(kv, Vector3(x0 - 0.06, top - 0.03, z), Vector3(x1 + 0.06, top - 0.03, z), 0.2 if k == 1 else 0.21, 0.07 - 0.004 * k, Vector3.UP, RV.OAK, 531.0 + k)
	var ir := RV._s(kv, "iron")
	var brass := Color(0.66, 0.5, 0.26)
	RV._rod(ir, Vector3(x0 + 0.1, FY + 0.2, z1 + 0.22), Vector3(x1 - 0.1, FY + 0.2, z1 + 0.22), 0.024, brass, 10)
	for x: float in [x0 + 0.15, (x0 + x1) * 0.5, x1 - 0.15]:
		RV._rod(ir, Vector3(x, FY + 0.2, z1 + 0.22), Vector3(x, FY + 0.2, z1 + 0.02), 0.016, brass, 8)
	# the hand pumps: a turned brass base, a long oak handle leaning toward the barman, a knob
	for x: float in [1.25, 2.05, 2.85]:
		var at := Vector3(x, top + 0.015, (z0 + z1) * 0.5 - 0.05)
		# (rounder, Dec 23: beads turned on the base, a collar where the handle goes in, the handle swelling to a china knob)
		P.lathe(ir, [[0.0, 0.0, brass], [0.06, 0.0], [0.0635, 0.004], [0.0635, 0.012], [0.059, 0.018], [0.048, 0.026], [0.038, 0.038], [0.033, 0.055], [0.0305, 0.085], [0.0315, 0.108], [0.0375, 0.112], [0.0395, 0.118], [0.0375, 0.124], [0.035, 0.127], [0.043, 0.136], [0.0425, 0.143], [0.032, 0.151], [0.0, 0.156]], at, 26)
		P.into(pl, Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0, 0.36, -0.1).normalized())), at + Vector3(0, 0.14, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0175, 0.0, Color(0.3, 0.2, 0.13, 0.8)], [0.0185, 0.06], [0.0235, 0.17], [0.0245, 0.24], [0.0195, 0.31], [0.0165, 0.332], [0.0215, 0.336], [0.0215, 0.343], [0.017, 0.348],
				[0.021, 0.35, Color(0.82, 0.78, 0.7, 0.8)], [0.031, 0.366], [0.0355, 0.389], [0.0325, 0.409], [0.0215, 0.424], [0.0, 0.43]], Vector3.ZERO, 20))
		# (the spout on the barman's side too: a swan neck, high enough for a tankard under it, over a little drip tray. It poured toward the
		# customers, and lower than any mug, until Dec 26)
		DK.tube(ir, [at + Vector3(0, 0.085, -0.028), at + Vector3(0, 0.1, -0.05), at + Vector3(0, 0.205, -0.078), at + Vector3(0, 0.245, -0.104),
				at + Vector3(0, 0.236, -0.133), at + Vector3(0, 0.205, -0.146), at + Vector3(0, 0.178, -0.148)], 0.0105, brass, 10)
		P.lathe(ir, [[0.0, 0.0, Color(0.05, 0.04, 0.03)], [0.009, 0.0], [0.0105, -0.002, brass], [0.0145, 0.0], [0.0145, 0.01], [0.0105, 0.018]], at + Vector3(0, 0.17, -0.148), 10)
		P.hbox(ir, Vector3(x, top + 0.01, z0 + 0.055), Vector3(0.17, 0.012, 0.13), brass.darkened(0.25))
		for i in 4:
			load("res://scripts/bakery_kitchen.gd")._box_but(ir, Vector3(x - 0.057 + i * 0.038, top + 0.0175, z0 + 0.055), Vector3(0.015, 0.003, 0.11), brass, [Vector3.DOWN])
	# the stillage: two rails on legs, the kegs lying on it heads toward the bar, each tapped
	var sy := FY + KEG_Y - 0.3
	for z: float in [STILL[2] + 0.12, STILL[3] - 0.08]:
		RV._beam(kv, Vector3(STILL[0] + 0.02, sy, z), Vector3(STILL[1] - 0.02, sy, z), 0.1, 0.12, Vector3.UP, RV.OAK_D, 540.0 + z)
		for x: float in [STILL[0] + 0.1, (STILL[0] + STILL[1]) * 0.5, STILL[1] - 0.1]:
			RV._beam(kv, Vector3(x, FY, z), Vector3(x, sy - 0.06, z), 0.08, 0.08, Vector3.BACK, RV.OAK_D, 545.0 + x + z)
	for i in KEGS.size():
		var kc := Vector3(KEGS[i], FY + KEG_Y, KEG_Z)
		TV.cask(kv, kc, Vector3.BACK, 0.55, 0.28, 0.25, 24, Color(0.5, 0.36, 0.24).darkened(0.05 * i), 560.0 + i, [0.1, 0.32, 0.68, 0.9])
		_small_tap(kv, kc + Vector3(0, -0.1, 0.27), 0.3)
	# the shelf over them on two iron brackets (bare: props go there)
	P.hbox(pl, Vector3((STILL[0] + STILL[1]) * 0.5, FY + 2.055, -1.415), Vector3(STILL[1] - STILL[0], 0.05, 0.25), Color(0.42, 0.31, 0.21, 0.8))
	for x: float in [STILL[0] + 0.25, STILL[1] - 0.25]:
		RV._rod(ir, Vector3(x, FY + 2.03, -1.52), Vector3(x, FY + 2.03, -1.32), 0.012, RV.IRON, 5)
		RV._rod(ir, Vector3(x, FY + 1.8, -1.52), Vector3(x, FY + 2.03, -1.34), 0.01, RV.IRON, 5)


# A keg's tap, its head at `at`, facing +z (Dec 24: the great tun's tap shrunk to a third was 1,260 triangles each): an oak
# bung, a turned brass barrel, the key through it with an oak grip, the spout bending down to a flared mouth. s: its size.
static func _small_tap(kv: Dictionary, at: Vector3, s: float) -> void:
	var br := RV._s(kv, "iron")
	var pl := RV._s(kv, "planks")
	var brass := Color(0.66, 0.5, 0.26)
	var oak := Color(0.45, 0.32, 0.21, 0.8)
	var along := Basis(Vector3.RIGHT, PI * 0.5)
	var z := func(p: Array) -> Array: return p.map(func(e: Array) -> Array: return [float(e[0]) * s, float(e[1]) * s] + e.slice(2))
	P.into(pl, Transform3D(along, at), func(t: SurfaceTool) -> void:
		P.lathe(t, z.call([[0.21, 0.0, Color(0.5, 0.37, 0.25, 0.8)], [0.2, 0.06], [0.12, 0.1], [0.0, 0.1]]), Vector3.ZERO, 12))
	P.into(br, Transform3D(along, at + Vector3(0, 0, 0.1 * s)), func(t: SurfaceTool) -> void:
		P.lathe(t, z.call([[0.1, 0.0, brass], [0.1, 0.06], [0.064, 0.09], [0.06, 0.23], [0.098, 0.28], [0.1, 0.36], [0.066, 0.42], [0.05, 0.48]]), Vector3.ZERO, 10))
	var kc := at + Vector3(0, 0, 0.42 * s)
	P.into(br, Transform3D(Basis(), kc + Vector3(0, -0.15 * s, 0)), func(t: SurfaceTool) -> void:
		P.lathe(t, z.call([[0.0, -0.02, brass], [0.045, 0.0], [0.04, 0.05], [0.04, 0.22], [0.062, 0.25], [0.036, 0.3], [0.036, 0.35]]), Vector3.ZERO, 8))
	P.into(pl, Transform3D(Basis(Vector3.RIGHT, -0.22), kc + Vector3(0, 0.19 * s, 0)), func(t: SurfaceTool) -> void:
		P.lathe(t, z.call([[0.028, 0.0, oak], [0.042, 0.24], [0.034, 0.3], [0.058, 0.36], [0.0, 0.43]]), Vector3.ZERO, 8))
	P.tube(br, [Vector3(0, 0, 0.55), Vector3(0, -0.01, 0.61), Vector3(0, -0.05, 0.66), Vector3(0, -0.12, 0.685), Vector3(0, -0.24, 0.69)].map(func(p: Vector3) -> Vector3: return at + p * s), 0.044 * s, brass, 8)
	P.into(br, Transform3D(Basis(Vector3.RIGHT, PI), at + Vector3(0, -0.2, 0.69) * s), func(t: SurfaceTool) -> void:
		P.lathe(t, z.call([[0.044, 0.0, brass], [0.062, 0.09], [0.04, 0.095, Color(0.06, 0.04, 0.02)], [0.0, 0.05]]), Vector3.ZERO, 9))


# The hearth: a rubble breast with an opening, a dressed lintel, a fire of logs on iron dogs glowing in it, a crane
# and pot; upstairs the breast goes on up through the front guest room.
static func _hearth(kv: Dictionary) -> void:
	var st := RV._s(kv, "stone")
	var bx0: float = TV.BREAST[0]
	var bx1: float = TV.BREAST[1]
	var bz0: float = TV.BREAST[2]
	var bz1: float = TV.BREAST[3]
	var rub := Color(0.56, 0.54, 0.5, RV.RUBBLE)
	var top1 := TV.F2 - 0.06
	var oy := FY + 1.05
	var ozo := bz0 + 0.4
	var ozi := bz1 - 0.4
	RV._prism(st, [Vector2(bx0, bz0), Vector2(bx1, bz0), Vector2(bx1, ozo), Vector2(bx0, ozo)], FY, top1, rub, false, false)
	RV._prism(st, [Vector2(bx0, ozi), Vector2(bx1, ozi), Vector2(bx1, bz1), Vector2(bx0, bz1)], FY, top1, rub, false, false)
	RV._prism(st, [Vector2(bx0, ozo), Vector2(bx1, ozo), Vector2(bx1, ozi), Vector2(bx0, ozi)], oy, top1, rub, true, false)
	# the fire's back and its soot
	RV._poly(st, [Vector3(bx1 - 0.3, FY, ozo), Vector3(bx1 - 0.3, FY, ozi), Vector3(bx1 - 0.3, oy, ozi), Vector3(bx1 - 0.3, oy, ozo)], Color(0.12, 0.1, 0.09, RV.RUBBLE), Vector3.LEFT)
	# the lintel: one dressed stone, proud of the breast
	P.hbox(st, Vector3(bx0 - 0.02, oy + 0.13, (bz0 + bz1) * 0.5), Vector3(0.1, 0.26, ozi - ozo + 0.5), Color(0.66, 0.63, 0.58, RV.DRESSED))
	P.hbox(st, Vector3(bx0 - 0.06, oy + 0.3, (bz0 + bz1) * 0.5), Vector3(0.2, 0.07, bz1 - bz0 + 0.1), Color(0.62, 0.6, 0.56, RV.DRESSED))
	# (upstairs the breast carries on through the front guest room: finish2_b14.gd, Dec 24)
	# the fire: iron dogs, three logs, embers and flames
	var ir := RV._s(kv, "iron")
	var fc := Vector3(bx1 - 0.48, FY + 0.04, (bz0 + bz1) * 0.5)
	for sz: float in [-0.22, 0.22]:
		RV._rod(ir, fc + Vector3(-0.22, 0.0, sz), fc + Vector3(-0.22, 0.28, sz), 0.018, RV.IRON, 6)
		RV._rod(ir, fc + Vector3(-0.22, 0.12, sz), fc + Vector3(0.2, 0.12, sz), 0.016, RV.IRON, 6)
		P.blob(ir, fc + Vector3(-0.22, 0.28, sz), Vector3(0.03, 0.03, 0.03), RV.IRON)
	var pl := RV._s(kv, "planks")
	for e: Array in [[-0.08, 0.17, -0.3, 0.3], [0.08, 0.17, -0.28, 0.25], [0.0, 0.27, -0.2, 0.26]]:
		RV._rod(pl, fc + Vector3(e[0], e[1], e[2]), fc + Vector3(float(e[0]) + 0.02, e[1], e[3]), 0.065, Color(0.22, 0.15, 0.1, 0.2), 7)
	# (embers glowing between the logs; the flames over them are the shared flame, flame_fx.gd: Dec 14, they were
	# glowing blobs, "a flat yellow shape" in the grate)
	var gl := RV._s(kv, "glow")
	for e: Array in [[0.0, 0.12, -0.12, 0.09], [0.04, 0.13, 0.1, 0.08]]:
		P.blob(gl, fc + Vector3(e[0], e[1], e[2]), Vector3(float(e[3]) * 1.2, float(e[3]) * 0.7, float(e[3])), Color(1.0, 0.45, 0.15), 0.3, float(e[1]) * 9.0)
	load("res://scripts/flame_fx.gd").bed(RV._s(kv, "flame"), fc + Vector3(0, 0.15, 0), 0.13, 0.27, 0.58, 0.4, {"embers": 0.6})
	# a crane on the jamb with a pot hanging over the fire
	var pv := Vector3(bx0 + 0.06, FY + 0.15, ozo + 0.05)
	RV._rod(ir, pv, pv + Vector3(0, 0.8, 0), 0.018, RV.IRON, 6)
	RV._rod(ir, pv + Vector3(0, 0.78, 0), pv + Vector3(0.3, 0.78, 0.3), 0.016, RV.IRON, 6)
	RV._rod(ir, pv + Vector3(0, 0.4, 0), pv + Vector3(0.3, 0.76, 0.3), 0.012, RV.IRON, 5)
	var hook := pv + Vector3(0.28, 0.76, 0.28)
	RV._rod(ir, hook, hook - Vector3(0, 0.22, 0), 0.006, RV.IRON, 4)
	P.lathe(ir, [[0.0, -0.2, RV.IRON], [0.09, -0.19], [0.13, -0.12], [0.12, -0.03], [0.1, 0.0], [0.105, 0.012], [0.09, 0.012], [0.085, -0.005], [0.0, -0.02]], hook - Vector3(0, 0.22, 0), 14)


# The kitchen: a scrubbed work table, a stone sink under the open back window, shelves on the left wall, a flour barrel,
# the cellar's trapdoor.
static func _kitchen(kv: Dictionary) -> void:
	var pl := RV._s(kv, "planks")
	var st := RV._s(kv, "stone")
	var tc := Vector3(0.2, FY, -2.7)
	for k in 3:
		RV._beam(kv, tc + Vector3(-0.75, 0.775, (k - 1) * 0.23), tc + Vector3(0.75, 0.775, (k - 1) * 0.23), 0.225, 0.05, Vector3.UP, RV.OAK.lightened(0.12 + 0.03 * k), 700.0 + k)
	for sx: float in [-0.66, 0.66]:
		for sz: float in [-0.27, 0.27]:
			RV._beam(kv, tc + Vector3(sx, 0.0, sz), tc + Vector3(sx, 0.75, sz), 0.07, 0.07, Vector3.BACK, RV.OAK_D, 705.0 + sx + sz * 3.0)
	RV._beam(kv, tc + Vector3(-0.66, 0.18, 0), tc + Vector3(0.66, 0.18, 0), 0.1, 0.03, Vector3.UP, RV.OAK_D, 709.0)
	# the sink: a stone trough on two piers, a dark basin
	var dr := Color(0.64, 0.62, 0.58, RV.DRESSED)
	for x: float in [1.4, 2.4]:
		P.hbox(st, Vector3(x, FY + 0.3, -3.48), Vector3(0.16, 0.6, 0.5), dr.darkened(0.05))
	var sy0 := FY + 0.6
	var sy1 := FY + 0.85
	P.hbox(st, Vector3(1.9, sy0 + 0.03, -3.475), Vector3(1.2, 0.06, 0.55), dr)
	for e: Array in [[1.9, -3.235, 1.2, 0.06], [1.9, -3.715, 1.2, 0.06]]:
		P.hbox(st, Vector3(e[0], (sy0 + sy1) * 0.5, e[1]), Vector3(e[2], sy1 - sy0, e[3]), dr)
	for x: float in [1.33, 2.47]:
		P.hbox(st, Vector3(x, (sy0 + sy1) * 0.5, -3.475), Vector3(0.06, sy1 - sy0, 0.42), dr)
	RV._poly(st, [Vector3(1.36, sy0 + 0.061, -3.265), Vector3(2.44, sy0 + 0.061, -3.265), Vector3(2.44, sy0 + 0.061, -3.685), Vector3(1.36, sy0 + 0.061, -3.685)], Color(0.3, 0.29, 0.27, RV.DRESSED), Vector3.UP)
	# (the shelves on the left wall, bare: finish2_b14.gd)
	# the flour barrel
	TV.cask(kv, Vector3(3.9, FY + 0.4, -3.2), Vector3.UP, 0.8, 0.33, 0.29, 24, Color(0.5, 0.37, 0.25), 720.0, [0.12, 0.3, 0.7, 0.88])
	# the cellar's trapdoor: boards in a frame, iron straps, a ring
	var tz := Vector3(-2.85, FY, -2.9)
	P.hbox(pl, tz + Vector3(0, 0.008, 0), Vector3(1.0, 0.016, 0.9), Color(0.3, 0.22, 0.15, 0.8))
	for k in 4:
		P.hbox(pl, tz + Vector3(-0.33 + k * 0.22, 0.02, 0), Vector3(0.205, 0.02, 0.8), Color(0.4, 0.3, 0.2, 0.2).darkened(0.04 * (k % 2)))
	var ir := RV._s(kv, "iron")
	for x: float in [-0.25, 0.25]:
		P.hbox(ir, tz + Vector3(x, 0.034, -0.15), Vector3(0.05, 0.008, 0.55), RV.IRON)
	var ring := []
	for q in 11:
		var a := TAU * q / 10.0
		ring.append(tz + Vector3(sin(a) * 0.05, 0.04, 0.28 + cos(a) * 0.05))
	P.tube(ir, ring, 0.007, RV.IRON, 5)


# The stair's open side: a closed string along the nosings, boards under it down to the floor, balusters on the treads,
# a handrail, a turned newel on the first tread, a post at the head. (Ted, Dec 19: the string and the boards lay in the
# treads' own side plane, x = SX1, and fought it: the string now stands 2.4 cm proud of it and the boards 1.2 cm, behind
# the string where they meet.)
static func _stair(kv: Dictionary) -> void:
	var x := TV.SX1
	var a := Vector3(x + 0.004, TV.nose(TV.ST_Z) - 0.06, TV.ST_Z)
	var c := Vector3(x + 0.004, TV.nose(TV.ST_TOP) - 0.06, TV.ST_TOP)
	RV._beam(kv, a, c, 0.3, 0.04, Vector3.RIGHT, RV.OAK_D, 800.0)
	# under it, upright boards to the floor
	var pts := [Vector3(x + 0.012, FY, TV.ST_Z), Vector3(x + 0.012, FY, TV.ST_TOP), Vector3(x + 0.012, TV.nose(TV.ST_TOP) - 0.19, TV.ST_TOP),
			Vector3(x + 0.012, TV.nose(TV.ST_Z) - 0.19, TV.ST_Z)]
	RV._poly(RV._s(kv, "planks"), pts, Color(0.42, 0.31, 0.21, 0.2), Vector3.RIGHT)
	# (balusters, handrail and newel: finish2_b14.gd, Dec 24)


# Upstairs: the iron on the chests at the beds' feet. (The beds, the chests' boards, the landing's bench and the peg rail:
# finish2_b14.gd, Dec 24.)
static func _upstairs(kv: Dictionary) -> void:
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		var ch: Array = CHESTS[i]
		var cc := Vector3((float(ch[0]) + float(ch[1])) * 0.5, F2, (float(ch[2]) + float(ch[3])) * 0.5)
		var cs := Vector3(float(ch[1]) - float(ch[0]), 0.5, float(ch[3]) - float(ch[2]))
		var ir := RV._s(kv, "iron")
		for x: float in [-cs.x * 0.3, cs.x * 0.3]:
			P.hbox(ir, cc + Vector3(x, 0.25, 0), Vector3(0.05, 0.5 + 0.012, cs.z + 0.03), RV.IRON)
		P.hbox(ir, cc + Vector3(0, 0.38, sg * (cs.z * 0.5 + 0.012)), Vector3(0.06, 0.12, 0.01), RV.IRON)
