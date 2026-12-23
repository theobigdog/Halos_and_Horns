# The log cabin's rooms (log_lodge.gd builds the shell). One room: the stone hearth on the left end with a fire, a pot on a
# crane, a half-log mantel, and over it a pair of horns with a halo hung on one; a stair along the back up to the loft; a
# heavy table with two benches and a cooking corner under the loft; a rug, a peg rail by the door; two log beds upstairs
# under the slope with the open window between them. Table, benches, counter, shelves, mantel and floors are bare: maps put
# props on them. build() makes the squared wood and everything solid, dress() the logs, cloth, iron and horns.
extends RefCounted

const LL = preload("res://scripts/log_lodge.gd")
const K = preload("res://scripts/house_kit.gd")
const DK = preload("res://scripts/door_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

const FY := LL.FY
const F2 := LL.F2
const LX := LL.LOFT_X
const IX := LL.CX - LL.R      # the logs' inner faces
const IZ := LL.CZ - LL.R
# the stair: its foot, a step's run, steps, its sides (it climbs toward +x, the last rise onto the loft)
const RUN := 0.235
const STEPS := 11
const SX0 := LX - RUN * STEPS
const SZ := [-2.1, -1.1]
const TABLE := [Vector2(2.28, 0.82), 1.8, 0.86, 0.78]     # middle, length, width, height
const BENCH_Z := [0.05, 1.59]
const COUNTER := [3.44, -2.42, -0.75, 0.82]                  # its front x, back z (the corner), end z, height
const SHELVES := [1.42, 1.82]                               # heights over the floor
const BEDS := [[2.0, 3.98, 1.5, 2.5], [2.0, 3.98, -2.5, -1.5]]
const PORCH_BENCH := [-3.2, -1.5, 3.44, 3.82]
const PEGS := [1.36, 2.12, 2.2]                             # x from, x to, y
# the rug's two colors, the quilts', the scarf
const CLOTH := [["#a63a2c", "#e6dabd", "#3d6a45"], ["#8e2f2a", "#d9ccb0", "#3b5670"], ["#3f6488", "#dcd6c6", "#a04a34"], ["#6e1712", "#2a2020", "#b0481c"]]


static func rise() -> float:
	return (F2 - FY) / (STEPS + 1)


# The round poles inside, drawn and solid alike: [from, to, radius].
static func poles() -> Array:
	var out := [[Vector3(LX + 0.13, F2 - 0.2, -LL.CZ), Vector3(LX + 0.13, F2 - 0.2, LL.CZ), 0.14]]
	# the post at the stair's corner holds the loft's edge up and carries on as the rail's newel
	out.append([Vector3(LX + 0.13, FY, SZ[1] + 0.13), Vector3(LX + 0.13, F2 + 1.08, SZ[1] + 0.13), 0.1])
	for z: float in [0.42, 1.76, IZ - 0.06]:
		out.append([Vector3(LX + 0.13, F2, z), Vector3(LX + 0.13, F2 + 1.02, z), 0.06])
	out.append([Vector3(LX + 0.13, F2, SZ[0] - 0.08), Vector3(LX + 0.13, F2 + 1.02, SZ[0] - 0.08), 0.06])
	for y: float in [0.5, 0.94]:
		out.append([Vector3(LX + 0.13, F2 + y, SZ[1] + 0.13), Vector3(LX + 0.13, F2 + y, IZ), 0.045])
		out.append([Vector3(LX + 0.13, F2 + y, -IZ), Vector3(LX + 0.13, F2 + y, SZ[0] - 0.08), 0.045])
	return out


# Looks only: the stair's two stringers and its handrail, table and bench legs.
static func fine_poles() -> Array:
	var out := []
	var r := rise()
	for z: float in [SZ[0] + 0.12, SZ[1] - 0.12]:
		out.append([Vector3(SX0 - 0.05, FY + 0.02, z), Vector3(LX + 0.02, F2 - r - 0.03, z), 0.085])
	var z := float(SZ[1]) - 0.03
	out.append([Vector3(SX0 + 0.05, FY + r + 0.86, z), Vector3(LX + 0.1, F2 + 0.9, z), 0.04])
	for i in 4:
		var n := 1 + i * 3
		var x := SX0 + RUN * (n - 0.45)
		out.append([Vector3(x, FY + r * n - 0.02, z), Vector3(x, FY + r * n + 0.9, z), 0.032])
	var t: Vector2 = TABLE[0]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			out.append([Vector3(t.x + sx * 0.72, FY, t.y + sz * 0.31), Vector3(t.x + sx * 0.68, FY + 0.7, t.y + sz * 0.25), 0.06])
			for bz: float in BENCH_Z:
				out.append([Vector3(t.x + sx * 0.70, FY, bz + sz * 0.12), Vector3(t.x + sx * 0.66, FY + 0.39, bz + sz * 0.08), 0.034])
		out.append([Vector3(t.x + sx * 0.70, FY + 0.22, t.y - 0.29), Vector3(t.x + sx * 0.70, FY + 0.22, t.y + 0.29), 0.035])
	out.append([Vector3(t.x - 0.70, FY + 0.225, t.y), Vector3(t.x + 0.70, FY + 0.225, t.y), 0.03])
	for x: float in [PORCH_BENCH[0] + 0.2, PORCH_BENCH[1] - 0.2]:
		for zz: float in [PORCH_BENCH[2] + 0.08, PORCH_BENCH[3] - 0.08]:
			out.append([Vector3(x, FY, zz), Vector3(x, FY + 0.38, zz), 0.04])
	return out


static func build(b, look: int, HB) -> void:
	var tim := Color(LL.TIMBER[look])
	var brd := Color(LL.BOARDS[look])
	for p: Array in poles():
		LL.solid_pole(b, p[0], p[1], p[2])
	# the loft: boards on joists
	b.ab(HB.PLANKS, Vector3(LX, F2 - 0.055, -LL.CZ), Vector3(LL.CX, F2, LL.CZ), brd)
	for i in 8:
		var z := -2.8 + 0.8 * i
		HB._timber(b, Vector3(LX + 0.02, F2 - 0.2, z - 0.06), Vector3(LL.CX, F2 - 0.052, z + 0.06), tim.darkened(0.08 + 0.05 * (i % 2)), true)
	_stair(b, look, HB)
	# the mantel: a thick slab on two corbels, its ends lying back over the hearth's shoulders to the wall
	var mx: float = LL.CHIMNEY[0][1]
	HB._timber(b, Vector3(-IX - 0.004, FY + 1.36, -1.22), Vector3(mx + 0.27, FY + 1.525, 1.22), tim.darkened(0.12), true)
	for z: float in [-0.95, 0.95]:
		HB._timber(b, Vector3(mx - 0.05, FY + 1.18, z - 0.07), Vector3(mx + 0.17, FY + 1.362, z + 0.07), tim.darkened(0.2))
	# the table and its benches
	var t: Vector2 = TABLE[0]
	var hl := float(TABLE[1]) * 0.5
	var hw := float(TABLE[2]) * 0.5
	for i in 3:
		var z0 := t.y - hw + hw * 2.0 / 3.0 * i
		HB._timber(b, Vector3(t.x - hl + 0.01 * (i % 2), FY + 0.70 + 0.0015 * i, z0 + 0.007), Vector3(t.x + hl - 0.012 * (i % 2), FY + 0.774 + 0.0015 * (i % 2), z0 + hw * 2.0 / 3.0 - 0.007), tim.lightened(0.05 * (i % 2)))
	b.solid(Vector3(t.x - hl, FY + 0.69, t.y - hw), Vector3(t.x + hl, FY + 0.78, t.y + hw))
	for sx: float in [-1.0, 1.0]:
		HB._timber(b, Vector3(t.x + sx * 0.66 - 0.05, FY + 0.6, t.y - 0.36), Vector3(t.x + sx * 0.66 + 0.05, FY + 0.7, t.y + 0.36), tim.darkened(0.1))
		b.solid(Vector3(t.x + sx * 0.70 - 0.07, FY, t.y - 0.36), Vector3(t.x + sx * 0.70 + 0.07, FY + 0.7, t.y + 0.36))
		for bz: float in BENCH_Z:
			b.solid(Vector3(t.x + sx * 0.68 - 0.05, FY, bz - 0.14), Vector3(t.x + sx * 0.68 + 0.05, FY + 0.4, bz + 0.14))
	for bz: float in BENCH_Z:
		HB._timber(b, Vector3(t.x - 0.86, FY + 0.385, bz - 0.15), Vector3(t.x + 0.86, FY + 0.44, bz + 0.15), tim.lightened(0.03), true)
	# the bench on the porch
	var pb: Array = PORCH_BENCH
	HB._timber(b, Vector3(pb[0], FY + 0.375, pb[2]), Vector3(pb[1], FY + 0.435, pb[3]), tim.lightened(0.04), true)
	for x: float in [pb[0] + 0.2, pb[1] - 0.2]:
		b.solid(Vector3(x - 0.05, FY, pb[2] + 0.03), Vector3(x + 0.05, FY + 0.38, pb[3] - 0.03))
	_kitchen(b, look, HB)
	_beds(b, look, HB)
	# the peg rail, the logs in the fire (a low lump to bump into), the firewood stacks
	HB._timber(b, Vector3(PEGS[0], float(PEGS[2]) - 0.05, IZ - 0.02), Vector3(PEGS[1], float(PEGS[2]) + 0.05, IZ + 0.06), tim.darkened(0.15))
	b.solid(Vector3(-4.4, FY, -0.36), Vector3(-3.95, FY + 0.22, 0.36))
	for s: Array in LL.STACKS:
		var o: Vector3 = s[0]
		b.solid(o, o + (s[1] as Vector3) * float(s[3]) + (s[2] as Vector3) * (float(s[4]) + 0.03) + Vector3.UP * (LL.STICK * (0.88 * int(s[5]) + 0.12)))
	# the horns' plaque is flat on the breast; the rug is flat on the floor


static func _stair(b, look: int, HB) -> void:
	var r := rise()
	var tim := Color(LL.TIMBER[look])
	for i in range(1, STEPS + 1):
		var x := SX0 + RUN * (i - 1)
		var y := FY + r * i
		HB._timber(b, Vector3(x - 0.035, y - 0.062, float(SZ[0]) + 0.004 * (i % 2)), Vector3(x + RUN + 0.015, y - 0.004, float(SZ[1]) - 0.004 * (i % 2)), tim.lightened(0.04 * (i % 2)))
	# (a body walks up a smooth ramp along the steps' edges, 44 degrees; it is open underneath)
	var pts := PackedVector3Array()
	for z: float in SZ:
		pts.append_array([Vector3(SX0 - RUN, FY, z), Vector3(LX, F2, z), Vector3(LX, F2 - 0.24, z), Vector3(SX0 + 0.02, FY, z)])
	var ramp := ConvexPolygonShape3D.new()
	ramp.points = pts
	b.shapes.append([ramp, Transform3D()])
	# the guard under the handrail, on the room's side
	var g := PackedVector3Array()
	for z: float in [float(SZ[1]) - 0.06, float(SZ[1]) - 0.005]:
		for e: Array in [[SX0, FY + r], [LX + 0.05, F2]]:
			g.append_array([Vector3(e[0], e[1], z), Vector3(e[0], float(e[1]) + 0.9, z)])
	var gs := ConvexPolygonShape3D.new()
	gs.points = g
	b.shapes.append([gs, Transform3D()])


# The cooking corner: a counter along the right wall and round the back corner, two open shelves over it, a rail for pans.
static func _kitchen(b, look: int, HB) -> void:
	var tim := Color(LL.TIMBER[look])
	var brd := Color(LL.BOARDS[look])
	var fx: float = COUNTER[0]
	var bz: float = COUNTER[1]
	var ez: float = COUNTER[2]
	var h: float = COUNTER[3]
	var x0 := 2.66
	b.ab(HB.BOARDS, Vector3(fx + 0.05, FY, bz + 0.05), Vector3(IX + 0.06, FY + h - 0.06, ez - 0.03), brd.lightened(0.06))
	b.ab(HB.BOARDS, Vector3(x0 + 0.03, FY, -IZ - 0.035), Vector3(IX + 0.06, FY + h - 0.06, bz - 0.05), brd.lightened(0.06))
	b.ab(HB.TIMBER, Vector3(fx, FY + h - 0.06, bz), Vector3(IX + 0.05, FY + h, ez), tim.lightened(0.06))
	b.ab(HB.TIMBER, Vector3(x0, FY + h - 0.06, -IZ - 0.045), Vector3(IX + 0.05, FY + h - 0.0006, bz), tim.lightened(0.03))
	b.solid(Vector3(fx + 0.045, FY, bz - 0.06), Vector3(IX, FY + h - 0.06, bz + 0.06))
	# door fronts and pulls are in dress(); the shelves over it
	for y: float in SHELVES:
		HB._timber(b, Vector3(IX - 0.27, FY + y - 0.035, -2.4), Vector3(IX + 0.04, FY + y, -0.72), tim, true)
		for z: float in [-2.2, -0.92]:
			HB._timber(b, Vector3(IX - 0.21, FY + y - 0.11, z - 0.02), Vector3(IX + 0.05, FY + y - 0.032, z + 0.02), tim.darkened(0.12))


# Two beds of poles and boards, solid down to the floor (their drawers are painted on in dress()).
static func _beds(b, look: int, HB) -> void:
	var brd := Color(LL.BOARDS[look])
	for e: Array in BEDS:
		b.ab(HB.BOARDS, Vector3(e[0] + 0.06, F2, e[2] + 0.05), Vector3(e[1] - 0.06, F2 + 0.3, e[3] - 0.05), brd.lightened(0.04))
		b.solid(Vector3(e[0] + 0.05, F2 + 0.3, e[2] + 0.03), Vector3(e[1] - 0.05, F2 + 0.5, e[3] - 0.03))
		b.ab(HB.BOARDS, Vector3(e[1] - 0.075, F2 + 0.3, e[2] + 0.06), Vector3(e[1] - 0.03, F2 + 0.86, e[3] - 0.06), brd.darkened(0.03))
		b.solid(Vector3(e[1] - 0.12, F2, e[2]), Vector3(e[1], F2 + 0.95, e[3]))
		b.solid(Vector3(e[0], F2, e[2]), Vector3(e[0] + 0.1, F2 + 0.66, e[3]))


# ---------------------------------------------------------------- dress(): the look

static func dress(k: Dictionary, logs: SurfaceTool, _stones: SurfaceTool, cloth: SurfaceTool, flames: SurfaceTool, embers: SurfaceTool, look: int) -> void:
	var id := 700
	for p: Array in poles():
		id += 1
		LL.round_log(logs, p[0], p[1], p[2], id, 12 if float(p[2]) > 0.09 else 8)
	for p: Array in fine_poles():
		id += 1
		LL.round_log(logs, p[0], p[1], p[2], id, 8)
	_fire(k, logs, flames, embers)
	_trophy(k, look)
	_rug(cloth, look)
	_pegs(k, cloth, look)
	_counter_fine(k, look)
	_bed_fine(logs, cloth, look)


# The hearth: three burning logs on iron dogs over embers, the shared flame, a pot on a crane.
static func _fire(k: Dictionary, logs: SurfaceTool, flames: SurfaceTool, embers: SurfaceTool) -> void:
	var iron := K.s(k, "iron")
	var ic := Color(0.12, 0.11, 0.1)
	var c := Vector3(-4.17, FY + 0.05, 0.0)
	for z: float in [-0.24, 0.24]:
		DK.tube(iron, [c + Vector3(0.24, 0.0, z), c + Vector3(0.24, 0.3, z)], 0.016, ic, 6)
		DK.tube(iron, [c + Vector3(0.24, 0.1, z), c + Vector3(-0.2, 0.1, z)], 0.014, ic, 6)
		P.blob(iron, c + Vector3(0.24, 0.28, z), Vector3.ONE * 0.028, ic, 0.0, 0.0, Color(-1, 0, 0), 5)
	var n := 880
	for e: Array in [[Vector3(0.11, 0.17, -0.33), Vector3(0.09, 0.17, 0.35), 0.062], [Vector3(-0.07, 0.17, -0.31), Vector3(-0.05, 0.17, 0.32), 0.058], [Vector3(0.03, 0.27, -0.26), Vector3(-0.01, 0.275, 0.3), 0.055]]:
		n += 1
		LL.round_log(logs, c + (e[0] as Vector3), c + (e[1] as Vector3), e[2], n, 8)
	for i in 11:   # (coals: a low heap of small ones)
		var a := i * 2.4
		var d := 0.03 + 0.017 * i
		P.blob(embers, c + Vector3(0.01 + 0.62 * d * cos(a), 0.012 + 0.03 * (1.0 - i / 11.0), d * sin(a) * 1.25), Vector3(0.042, 0.026, 0.05) * (0.8 + 0.4 * fposmod(i * 0.618, 1.0)), Color(1.0, 0.36, 0.1), 0.35, i * 1.7, Color(-1, 0, 0), 4)
	FlameFX.bed(flames, c + Vector3(0.01, 0.14, 0), 0.13, 0.27, 0.6, 0.37, {"embers": 0.6})
	# the crane, its arm swung out over the hearthstone's edge
	var pv := Vector3(-3.79, FY + 0.05, -0.46)
	DK.tube(iron, [pv, pv + Vector3(0, 0.84, 0)], 0.016, ic, 6)
	var tip := pv + Vector3(0.12, 0.8, 0.36)
	DK.tube(iron, [pv + Vector3(0, 0.8, 0), tip], 0.014, ic, 6)
	DK.tube(iron, [pv + Vector3(0, 0.42, 0), pv.lerp(tip, 0.8) + Vector3(0, 0.15, 0)], 0.01, ic, 5)
	var hook := tip - Vector3(0.01, 0.0, 0.03)
	DK.tube(iron, [hook, hook - Vector3(0, 0.2, 0)], 0.006, ic, 5)
	var bail := []
	for i in 9:
		var a := PI * i / 8.0
		bail.append(hook + Vector3(0, -0.33 + 0.14 * sin(a), 0.115 * cos(a)))
	DK.tube(iron, bail, 0.006, ic, 5)
	P.lathe(iron, [[0.0, -0.22, ic.lightened(0.04)], [0.07, -0.215], [0.115, -0.17], [0.125, -0.1], [0.11, -0.02], [0.125, 0.0], [0.115, 0.004], [0.1, -0.02], [0.0, -0.035, Color(0.42, 0.24, 0.12)]], hook - Vector3(0, 0.33, 0), 16)


# Over the mantel: a pair of ridged horns on an oak plaque, a halo hung on the right one.
static func _trophy(k: Dictionary, look: int) -> void:
	var fx: float = float(LL.CHIMNEY[1][1]) + 0.045
	var c := Vector3(fx, FY + 2.3, 0.0)
	var oak := Color(LL.TIMBER[look]).darkened(0.3)
	# the plaque: a shield, its long axis upright
	var gloss := K.s(k, "gloss")
	var out := [Vector2(-0.2, 0.2), Vector2(-0.1, 0.235), Vector2(0.0, 0.215), Vector2(0.1, 0.235), Vector2(0.2, 0.2), Vector2(0.19, -0.03), Vector2(0.12, -0.18), Vector2(0.0, -0.28), Vector2(-0.12, -0.18), Vector2(-0.19, -0.03)]
	for ly: Array in [[1.0, 0.0, 0.026, oak], [0.84, 0.026, 0.042, oak.lightened(0.09)]]:
		var a := []
		var b := []
		for p: Vector2 in out:
			a.append(c + Vector3(float(ly[1]) - 0.004, p.y * float(ly[0]), -p.x * float(ly[0])))
			b.append(c + Vector3(ly[2], p.y * float(ly[0]) * 0.97, -p.x * float(ly[0]) * 0.97))
		P.grp(gloss)
		for i in out.size():
			var j := (i + 1) % out.size()
			CP._quad(gloss, a[i], a[j], b[j], b[i], (ly[3] as Color).darkened(0.1), ((a[i] as Vector3) + a[j]) * 0.5 - c)
		P.grp(gloss)
		for i in out.size():
			CP._tri(gloss, c + Vector3(ly[2], 0, 0), b[i], b[(i + 1) % out.size()], ly[3], Vector3.RIGHT)
	P.grp0(gloss)
	# the horns: out, up and in again, thick at the root, ringed
	var horn := K.s(k, "gloss")
	var dark := Color("#3a2620") if look != 3 else Color("#7a1c12")
	var pale := Color("#d8c39a") if look != 3 else Color("#ff9a4a")
	var hung := Vector3.ZERO
	for s: float in [-1.0, 1.0]:
		var pts := []
		var N := 15
		for i in N + 1:
			var t := float(i) / N
			var a := lerpf(-0.25, 2.25, t)
			pts.append(c + Vector3(0.05 + 0.13 * sin(t * PI * 0.9), 0.02 + 0.44 * t + 0.05 * sin(a), -s * (0.07 + 0.27 * sin(minf(a + 0.25, PI)) )))
		var side := Vector3.RIGHT
		var last := []
		P.grp(horn)
		for i in N + 1:
			var t := float(i) / N
			var dir: Vector3 = ((pts[mini(i + 1, N)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
			var u := (side - dir * side.dot(dir)).normalized()
			var v := dir.cross(u)
			var r := 0.052 * pow(1.0 - t, 0.75) * (1.0 + (0.09 if i % 2 == 1 and i < 11 else 0.0)) + 0.0015
			var ring := []
			for j in 9:
				var a := TAU * (j % 9) / 9.0
				ring.append((pts[i] as Vector3) + (u * cos(a) + v * sin(a)) * r)
			if i > 0:
				var mid: Vector3 = ((pts[i] as Vector3) + pts[i - 1]) * 0.5
				var col := dark.lerp(pale, smoothstep(0.35, 1.0, t))
				for j in 9:
					var q := (j + 1) % 9
					CP._quad(horn, last[j], ring[j], ring[q], last[q], col, ((last[j] as Vector3) + ring[q]) * 0.5 - mid)
			last = ring
		P.grp0(horn)
		# a brass collar where it leaves the oak
		P.blob(K.s(k, "brass"), (pts[0] as Vector3) + Vector3(-0.004, -0.05, s * 0.008), Vector3(0.066, 0.058, 0.068), Color(0.8, 0.62, 0.3), 0.0, 0.0, Color(-1, 0, 0), 6)
		if s > 0.0:
			hung = pts[7]
	# the halo, tipped, resting in the crook of a horn
	var hc := hung + Vector3(0.03, -0.115, -0.03)
	var ax := Vector3(0.93, 0.16, -0.32).normalized()
	var hu := (Vector3.UP - ax * ax.y).normalized()
	var hv := ax.cross(hu)
	var gold := K.s(k, "gilt")
	var M := 30
	P.grp(gold)
	for i in M:
		for j in 7:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * (int(e[0]) % M) / M
				var t := TAU * (int(e[1]) % 7) / 7.0
				var d := hu * cos(a) + hv * sin(a)
				q.append(hc + d * (0.15 + 0.0155 * cos(t)) + ax * 0.0155 * sin(t))
			var am := TAU * (i + 0.5) / M
			CP._quad(gold, q[0], q[1], q[2], q[3], Color("#f3c552"), ((q[0] as Vector3) + q[2]) * 0.5 - (hc + (hu * cos(am) + hv * sin(am)) * 0.15))
	P.grp0(gold)


# A braided oval rug by the fire: rings of cord, two colors and a dark one.
static func _rug(st: SurfaceTool, look: int) -> void:
	var cols: Array = CLOTH[look]
	var c := Vector3(-1.75, FY, 0.55)
	var rings := 9
	var seg := 32
	for i in rings:
		var t0 := float(i) / rings
		var t1 := float(i + 1) / rings
		var col := Color(cols[[1, 0, 0, 1, 2, 1, 0, 0, 2][i]]).darkened(0.05 * (i % 2))
		FK.grp(st, 0.1 * i)
		for j in seg:
			var row := []
			for e: Array in [[t0, 0.008], [lerpf(t0, t1, 0.5), 0.022], [t1, 0.008]]:
				for q: int in [j, j + 1]:
					var a := TAU * (q % seg) / seg
					row.append([c + Vector3(cos(a) * (0.16 + 0.94 * float(e[0])) * (1.0 if e[0] > 0.0 else 0.0), e[1], sin(a) * (0.78 * float(e[0]))), Vector2(float(q) * 0.16, float(e[0]) * 0.9)])
			for h in 2:
				if i == 0 and h == 0:
					_ct(st, row[0], row[2], row[3], col, Vector3.UP)
					continue
				_ct(st, row[h * 2], row[h * 2 + 1], row[h * 2 + 3], col, Vector3.UP)
				_ct(st, row[h * 2], row[h * 2 + 3], row[h * 2 + 2], col, Vector3.UP)


# A cloth triangle: corners [place, uv].
static func _ct(st: SurfaceTool, a: Array, b: Array, c: Array, col: Color, out: Vector3) -> void:
	var cr: Vector3 = ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0])
	if cr.length_squared() < 1e-14:
		return
	if cr.dot(out) > 0.0:
		var t := b
		b = c
		c = t
	for v: Array in [a, b, c]:
		st.set_color(Color(col, 0.35))
		st.set_uv(v[1])
		st.add_vertex(v[0])


# A piece of cloth over a grid: at(i, j) -> place, facing away from `mid`; plaid: every few squares another color.
static func _cloth(st: SurfaceTool, ni: int, nj: int, at: Callable, col: Callable, mid: Vector3, step := 0.1) -> void:
	FK.grp(st, fposmod(mid.x * 3.7 + mid.z, 1.0))
	for i in ni:
		for j in nj:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				q.append([at.call(e[0], e[1]), Vector2(int(e[0]) * step, int(e[1]) * step)])
			var out: Vector3 = ((q[0][0] as Vector3) + q[2][0]) * 0.5 - mid
			var c: Color = col.call(i, j)
			_ct(st, q[0], q[1], q[2], c, out)
			_ct(st, q[0], q[2], q[3], c, out)


static func _pegs(k: Dictionary, cloth: SurfaceTool, look: int) -> void:
	var paint := K.s(k, "paint")
	var y: float = PEGS[2]
	for i in 4:
		var x := lerpf(float(PEGS[0]) + 0.09, float(PEGS[1]) - 0.09, i / 3.0)
		DK.tube(paint, [Vector3(x, y, IZ - 0.01), Vector3(x, y + 0.03, IZ - 0.11)], 0.012, Color(LL.TIMBER[look]).darkened(0.35), 7)
		P.blob(paint, Vector3(x, y + 0.012, IZ - 0.118), Vector3.ONE * 0.019, Color(LL.TIMBER[look]).darkened(0.3), 0.0, 0.0, Color(-1, 0, 0), 5)
	# a striped scarf over the second peg, both ends hanging
	var px := lerpf(float(PEGS[0]) + 0.09, float(PEGS[1]) - 0.09, 1.0 / 3.0)
	var cols: Array = CLOTH[look]
	for s: float in [-1.0, 1.0]:
		var long := 0.78 if s < 0.0 else 0.62
		var N := 14
		var place := func(i: int, j: int) -> Vector3:
			var t := float(i) / N
			var a := TAU * float(j % 8) / 8.0
			var half := lerpf(0.035, 0.085, smoothstep(0.0, 0.45, t))
			return Vector3(px + s * lerpf(0.01, 0.075, smoothstep(0.0, 0.5, t)) + cos(a) * half, y + 0.045 - t * long, IZ - 0.075 + (0.02 * s) * (1.0 - t) + sin(a) * 0.02 + 0.006 * sin(t * 9.0 + s))
		_cloth(cloth, N, 8, place, func(i: int, _j: int) -> Color: return Color(cols[0]) if i < 9 or i % 2 == 0 else Color(cols[1]), Vector3(px + s * 0.05, y - 0.3, IZ - 0.075), 0.055)
		FK.grp(cloth, 0.2)   # (its end, closed)
		for j in range(1, 7):
			_ct(cloth, [place.call(N, 0), Vector2.ZERO], [place.call(N, j), Vector2(0.05, 0)], [place.call(N, j + 1), Vector2(0, 0.05)], Color(cols[1]), Vector3.DOWN)


# Cupboard doors and pulls on the counter, pans and a ladle on a rail under the lower shelf.
static func _counter_fine(k: Dictionary, look: int) -> void:
	var paint := K.s(k, "paint")
	var iron := K.s(k, "iron")
	var fx: float = COUNTER[0] + 0.05
	var col := Color(LL.DOORS[look]).lerp(Color(LL.BOARDS[look]), 0.25)
	for i in 3:
		var z := lerpf(float(COUNTER[1]) + 0.08, float(COUNTER[2]) - 0.05, (i + 0.5) / 3.0)
		var w := (float(COUNTER[2]) - float(COUNTER[1]) - 0.13) / 3.0 - 0.03
		P.hbox(paint, Vector3(fx - 0.004, FY + 0.39, z), Vector3(0.03, 0.62, w), col)
		P.hbox(paint, Vector3(fx - 0.018, FY + 0.39, z), Vector3(0.02, 0.45, w - 0.16), col.darkened(0.1))
		P.blob(K.s(k, "brass"), Vector3(fx - 0.035, FY + 0.6, z + w * 0.5 - 0.05), Vector3.ONE * 0.016, Color(0.78, 0.6, 0.3), 0.0, 0.0, Color(-1, 0, 0), 5)
	var ry := FY + float(SHELVES[0]) - 0.12
	var rx := IX - 0.17
	var ic := Color(0.12, 0.11, 0.11)
	DK.tube(iron, [Vector3(rx, ry, -2.24), Vector3(rx, ry, -0.88)], 0.009, ic, 6)
	var i := 0
	for e: Array in [[-2.02, 0.1], [-1.72, 0.085], [-1.1, 0.075]]:
		var top := Vector3(rx - 0.012, ry, e[0])
		var r: float = e[1]
		DK.tube(iron, [top + Vector3(0, 0.012, 0), top + Vector3(-0.012, 0.0, 0), top + Vector3(-0.012, -0.12, 0)], 0.007, ic, 5)
		var pb := Transform3D(Basis(Vector3.BACK, PI * 0.5), top + Vector3(-0.012, -0.11 - r, 0))
		P.into(K.s(k, "iron"), pb, func(t: SurfaceTool) -> void: P.lathe(t, [[0.0, 0.0, Color(0.55, 0.3, 0.18) if i == 1 else ic.lightened(0.03)], [r * 0.86, 0.0], [r, 0.035], [r * 0.95, 0.035], [r * 0.82, 0.008], [0.0, 0.008]], Vector3.ZERO, 18))
		i += 1
	var lt := Vector3(rx - 0.01, ry, -1.42)   # (a ladle)
	DK.tube(iron, [lt + Vector3(0, 0.012, 0), lt + Vector3(-0.01, 0, 0), lt + Vector3(-0.01, -0.24, 0)], 0.006, ic.lightened(0.2), 5)
	P.blob(iron, lt + Vector3(-0.012, -0.3, 0), Vector3(0.032, 0.03, 0.04), ic.lightened(0.2), 0.0, 0.0, Color(-1, 0, 0), 6)


# The beds' poles, mattress, quilt and pillow (the head at the right wall).
static func _bed_fine(logs: SurfaceTool, st: SurfaceTool, look: int) -> void:
	var cols: Array = CLOTH[look]
	var id := 840
	for n in 2:
		var e: Array = BEDS[n]
		for x: float in [e[0] + 0.05, e[1] - 0.055]:
			var high := 0.66 if x < 3.0 else 0.95
			for z: float in [e[2] + 0.05, e[3] - 0.05]:
				id += 1
				LL.round_log(logs, Vector3(x, F2, z), Vector3(x, F2 + high, z), 0.05, id, 10)
			id += 1
			LL.round_log(logs, Vector3(x, F2 + high - 0.1, e[2] - 0.01), Vector3(x, F2 + high - 0.1, e[3] + 0.01), 0.038, id, 8)
		for z: float in [e[2] + 0.05, e[3] - 0.05]:
			id += 1
			LL.round_log(logs, Vector3(e[0] + 0.02, F2 + 0.3, z), Vector3(e[1] - 0.02, F2 + 0.3, z), 0.042, id, 8)
		var z0: float = e[2] + 0.07
		var z1: float = e[3] - 0.07
		var x0: float = e[0] + 0.11
		var x1: float = e[1] - 0.09
		var mid := Vector3((x0 + x1) * 0.5, F2 + 0.3, (z0 + z1) * 0.5)
		# mattress and pillow
		FK.chunk(st, Vector3(mid.x, F2 + 0.37, mid.z), Vector3(x1 - x0, 0.15, z1 - z0), 0.05, Color(Color("#ddd2b8"), 0.5), Basis(), 0.3, 3)
		FK.chunk(st, Vector3(x1 - 0.2, F2 + 0.485, mid.z), Vector3(0.34, 0.13, z1 - z0 - 0.22), 0.062, Color(Color("#ece5d6"), 0.0), Basis(), 0.6, 3)
		# the quilt: patches, tucked over the sides
		var a := cols[0 if n == 0 else 2] as String
		var ni := 10
		var nj := 10
		var qx1 := x1 - 0.44
		var place := func(i: int, j: int) -> Vector3:
			var u := float(i) / ni
			var v := float(j) / nj * 2.0 - 1.0
			var edge := clampf((absf(v) - 0.78) / 0.22, 0.0, 1.0)
			var hz := (z1 - z0) * 0.5 + 0.014
			return Vector3(x0 - 0.016 if i < 2 else lerpf(x0, qx1, (i - 1.0) / (ni - 1.0)), (F2 + 0.468 - 0.15 * edge - 0.012 * (0.5 + 0.5 * sin(i * 2.1 + j))) if i > 0 else F2 + 0.3, mid.z + signf(v) * hz * minf(absf(v) / 0.84, 1.0))
		_cloth(st, ni, nj, place, func(i: int, j: int) -> Color:
			var w := int(i / 2.0) + int(j / 2.0)
			return (Color(cols[1]) if w % 3 == 0 else Color(a).lightened(0.14) if w % 3 == 1 else Color(a)), mid, 0.13)
