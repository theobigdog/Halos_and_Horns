# Heavenly / Hellish Windmill (base medieval/building_windmill_blue: refined_village_b.gd `_windmill_body`: an
# octagonal stone base (r 1.9 -> 1.8, to 1.92) with a round-headed door on face 0 (front right) and small windows on
# faces 3 and 6, a stage round it at 2.0 (deck to r 2.3, a rail at r 2.17), a white weatherboarded smock (r 1.6 -> 1.28,
# to 4.62) with windows on faces 2 and 6, the cap storey (r 1.55, windows on faces 0, 3, 5), an eight-sided slate cap
# (eave r 1.96 at 6.56, apex 8.2), a tail pole down the back, four sails on a canister at HUB in front (+z); barrels,
# sacks, a crate and a barrow about its foot). Octagon face i faces 45 (i + 1) degrees round from +x toward +z.
# Third pass (note #25, Dec 18), rebuilt from an empty file. One mill, two trades:
#   heaven: the manna mill. Its sails are whole and clean, real sails: cream canvas spread on lattices painted blue,
#     a small brass boss with a star on the canister. Manna lies about its foot like hoar frost (Exodus 16): an open
#     sack of it by the door, a basket of manna wafers, a dove picking at the seed. A mill somebody keeps: a brass
#     lantern by the door, a mat on the swept step, white lilies in stone pots either side of it, a white rose climbing
#     the stone beside it, window boxes of lilies and roses hung all round the stage's rail, blue shutters at the smock's
#     windows, a lily bed behind; doves on the rail.
#   hell: the brimstone mill. Its sails are wrecked: the canvas hangs from the bars in burnt rags, bars broken off,
#     the right-hand sail snapped half way (its outer half lies against the base) and the lower one chained to the stage
#     so the mill can't turn; a skull nailed on the canister. It grinds brimstone now: an open sack spilling yellow
#     sulphur by the door, yellow lumps in the barrow, yellow drifts in the grass. The mill is falling apart: the door
#     barred with a beam in iron brackets, weatherboards hanging off the smock by a nail or fallen on the stage, one
#     smock window boarded and the other's shutter hanging, soot over the windows, slates slipped on the cap, slates and
#     rubble at the foot, dead brambles, cobwebs under the stage, a sickly lantern, ravens.
# Everything is placed in the builder's (raw) coordinates and lifted onto the fitted model by F(). The shared parts
# (birds, lanterns, shutters, planters, rags...) are the mills' kit in lumbermill.gd.
extends RefCounted

const CW = preload("res://scripts/cobweb.gd")
const HH = preload("res://scripts/holy_houses.gd")
const LM = preload("res://scripts/holy_houses/lumbermill.gd")
const CC = preload("res://scripts/crooked_crypt.gd")

const GOLD := Color(0.96, 0.8, 0.42)
const Y0 := 0.0202                       # the fitted model's lift
const MZ := -0.25                        # the tower's middle (z)
const OCT0 := PI / 8.0
const HUB := Vector3(0, 5.367, 2.22)     # the sails' hub (raw)
const SAIL_R := 3.38
const BARS := [0.85, 1.2, 1.55, 1.9, 2.25, 2.6, 2.95, 3.3]   # the sail bars (radii)
const LEAD := -0.2                       # the hemlaths (across the sail: leading, trailing)
const TRAIL := 0.66
# hell: the bars knocked out of each sail (indices into BARS), and the sails whose trailing hemlath is gone
const BROKEN := {1: [3, 5], 2: [2, 4, 6], 3: [4]}
const NO_TRAIL := [2]
const SNAP := 1.4                        # hell: sail 0 snapped off here (its outer part lies against the stage)


static func F(p: Vector3) -> Vector3:
	return p + Vector3(0, Y0, 0)


static func material(bucket: String) -> Material:
	return LM.mat(bucket)


static func _oc(r: float, i: int, y: float) -> Vector3:
	var a := OCT0 + TAU * i / 8.0
	return Vector3(cos(a) * r, y, MZ + sin(a) * r)


# Octagon face i between radii r0 (at y0) and r1 (at y1): {o: corner i+1 at the foot, u: along to corner i, v: up the
# face, n: out, w: its width at the foot, at: Callable(s, y, d) a point s along from the middle, at height y, d out}.
static func _face(i: int, r0: float, y0: float, r1: float, y1: float) -> Dictionary:
	var a0 := _oc(r0, i, y0)
	var a1 := _oc(r0, i + 1, y0)
	var b0 := _oc(r1, i, y1)
	var b1 := _oc(r1, i + 1, y1)
	var u := (a0 - a1).normalized()
	var mb := (a0 + a1) * 0.5
	var mt := (b0 + b1) * 0.5
	var v := (mt - mb).normalized()
	var n := u.cross(v).normalized()
	if n.dot(mb - Vector3(0, mb.y, MZ)) < 0.0:
		n = -n
	var at := func(s: float, y: float, d: float) -> Vector3: return mb + v * ((y - y0) / v.y) + u * s + n * d
	return {"o": a1, "u": u, "v": v, "n": n, "w": a0.distance_to(a1), "mb": mb, "at": at}


static func _base(i: int) -> Dictionary:
	return _face(i, 1.9, 0.0, 1.8, 1.92)


static func _smock(i: int) -> Dictionary:
	return _face(i, 1.6, 2.0, 1.28, 4.62)


# A point in sail `arm`'s plane: r out along the stock, e across toward its trailing side, z out in front of the hub.
static func _sp(arm: int, r: float, e: float, z: float) -> Vector3:
	var a := PI * 0.5 * arm
	return HUB + Vector3(cos(a), sin(a), 0) * r + Vector3(-sin(a), cos(a), 0) * e + Vector3(0, 0, z)


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311 + (0 if hv else 40) + look * 5
	var C := LM.pal(hv, look)
	if hv:
		_heaven(k, C, rng)
	else:
		_hell(k, C, rng, look)


# ================================================================ the base model, changed

# Heaven: the sails' canvas a clean warm cream, their stocks and lattices painted blue (the plain retheme made both
# pale: they read as loose white cards). Hell: the canvas gone from the sails (rags are built instead), sail 0 cut off,
# the broken bars and hemlaths taken out.
static var _adj := {}
static func adjust(root: Node3D, hv: bool, look: int) -> void:
	for mi in root.find_children("m_*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var nm := String(m.name)
		if not (m.mesh is ArrayMesh) or not (nm == "m_cloth" or nm == "m_lumber"):
			continue
		var key := "%d:%s:%s:%d" % [m.mesh.get_instance_id(), nm, hv, look]
		if not _adj.has(key):
			var C := LM.pal(hv, look)
			if hv:
				var paint: Color = C["paint"].darkened(0.12)
				var cream := Color(0.95, 0.91, 0.8) if look == 0 else Color(0.97, 0.94, 0.86)
				if nm == "m_cloth":
					_adj[key] = LM.recut(m.mesh, func(_p: Vector3) -> bool: return false, func(p: Vector3, c: Color) -> Color:
						if _arm_of(p) < 0:
							return c
						var f := 0.93 + 0.1 * c.get_luminance()
						return Color(cream.r * f, cream.g * f, cream.b * f, c.a))
				else:
					_adj[key] = LM.recut(m.mesh, func(_p: Vector3) -> bool: return false, func(p: Vector3, c: Color) -> Color:
						if _arm_of(p) < 0:
							return c
						var f := clampf(0.85 + (c.get_luminance() - 0.45) * 0.5, 0.75, 1.1)
						return Color(paint.r * f, paint.g * f, paint.b * f, c.a))
			else:
				if nm == "m_cloth":
					_adj[key] = LM.recut(m.mesh, func(p: Vector3) -> bool: return _arm_of(p) >= 0)
				else:
					_adj[key] = LM.recut(m.mesh, func(p: Vector3) -> bool: return _hell_drop(p))
		m.mesh = _adj[key]


# Which sail a point (mesh space = raw) belongs to: -1 none. The lattices lie on each stock's trailing side.
static func _arm_of(p: Vector3) -> int:
	if p.z < 2.12 or p.y < 1.5:
		return -1
	var rel := p - HUB
	for arm in 4:
		var a := PI * 0.5 * arm
		var r := rel.dot(Vector3(cos(a), sin(a), 0))
		var e := rel.dot(Vector3(-sin(a), cos(a), 0))
		if r > 0.1 and e > -0.3 and e < 0.75:
			return arm
	return -1


static func _hell_drop(p: Vector3) -> bool:
	var arm := _arm_of(p)
	if arm < 0:
		return false
	if arm == 0:
		return true
	var rel := p - HUB
	var a := PI * 0.5 * arm
	var r := rel.dot(Vector3(cos(a), sin(a), 0))
	var e := rel.dot(Vector3(-sin(a), cos(a), 0))
	var z := p.z - HUB.z
	if BROKEN.has(arm) and z > 0.08:
		for bi: int in BROKEN[arm]:
			if absf(r - float(BARS[bi])) < 0.025:
				return true
	if arm in NO_TRAIL and absf(e - TRAIL) < 0.03 and z > 0.06 and z < 0.107:
		return true
	return false


# ================================================================ heaven: the manna mill

static func _heaven(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var g: SurfaceTool = k.st("gilt")
	# the canister: a brass boss with an eight-pointed star, a brass band
	var fc := F(HUB + Vector3(0, 0, 0.2))
	k.lathe(g, [[0.13, 0.0, GOLD], [0.13, 0.006, null, true], [0.1, 0.014, null, true], [0.06, 0.031], [0.0, 0.036]], 20, fc + Vector3(0, 0, 0.004), Callable(), LM.axis(Vector3.BACK))
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0)
		var ln := 0.175 if i % 2 == 0 else 0.15
		k.tri(g, fc + d * 0.11 + s * 0.022 + Vector3(0, 0, 0.006), fc + d * 0.11 - s * 0.022 + Vector3(0, 0, 0.006), fc + d * ln + Vector3(0, 0, 0.006), GOLD, Vector3.BACK)
	k.torus(g, F(HUB + Vector3(0, 0, 0.12)), Vector3.BACK, 0.214, 0.012, GOLD, 28, 4)
	# the door: brass lantern, mat on the swept step, lilies in stone pots either side, a white rose on the stone
	var df := _base(0)
	var at: Callable = df["at"]
	var u: Vector3 = df["u"]
	var v: Vector3 = df["v"]
	var n: Vector3 = df["n"]
	LM.lantern(k, Transform3D(Basis(u, v, n), F(at.call(-0.63, 1.62, 0.006))), true, C)
	var nh := Vector3(n.x, 0, n.z).normalized()
	var step := (df["mb"] as Vector3) + nh * 0.15
	k.cbox(k.st("paint"), F(step + Vector3.UP * 0.108), Vector3(0.24, 0.012, 0.72), 0.004, Color(0.56, 0.42, 0.26), Basis(nh, Vector3.UP, u))
	for sg: float in [-1.0, 1.0]:
		_lily_pot(k, F((df["mb"] as Vector3) + nh * 0.36 + u * sg * 0.78), C, rng)
	var f1 := _base(1)
	var a1: Callable = f1["at"]
	for e: Array in [[0.0, 1.0], [0.3, -1.0]]:
		var path := []
		for i in 9:
			var t := float(i) / 8.0
			path.append(F(a1.call(0.45 + float(e[1]) * 0.14 * sin(t * 6.0 + float(e[0])) - float(e[0]) * t, 0.02 + t * (1.7 - float(e[0])), 0.06)))
		LM.cane(k, path, rng, f1["n"], true, C, 0.75)
	# manna: an open sack of it, a basket of wafers, the seed lying about like hoar frost, a dove at it
	sack(k, F(Vector3(0.5, 0, 2.35)), 0.27, 0.55, Color(0.84, 0.77, 0.62), Color(0.99, 0.98, 0.94), rng, 0.6)
	k.torus(k.st("gilt"), F(Vector3(0.5, 0.55 * 0.85, 2.35)), Vector3.UP, 0.27 * 0.95 * 1.065 + 0.012, 0.01, GOLD, 20, 4)
	_wafer_basket(k, F(Vector3(-0.35, 0, 2.2)), C, rng)
	for i in 46:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf())
		var c := Vector3(0.45, 0, 2.1) + Vector3(cos(a) * 1.0, 0, sin(a) * 0.5) * rr
		if Vector2(c.x, c.z - MZ).length() < 2.0 or Vector2(c.x - 0.945, c.z - 1.797).length() < 0.24:
			continue
		k.blob(k.st("paint"), F(c + Vector3.UP * 0.006), Vector3(0.012, 0.007, 0.012), Color(0.99, 0.98, 0.94), 3, 5)
	LM.bird(k, F(Vector3(0.15, 0.0, 1.95)), Vector3(0.5, 0, 1.0), 1.15, false, C)
	# window boxes hung on the stage's rail (the four corners: the sails are in front, the tail pole behind)
	for i: int in [0, 2, 4, 6]:
		var a := deg_to_rad(45.0 * (i + 1))
		var out := Vector3(cos(a), 0, sin(a))
		var T := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), F(Vector3(0, 2.27, MZ) + out * (2.17 * cos(PI / 8.0) + 0.045 + 0.02)))
		LM.planter(k, T, 0.9, C, true, rng)
		LM.rail_hooks(k, T, 0.9, 0.335, -0.12, C["metal"], k.st("gilt"))
	# the smock's windows: blue shutters folded back on the boards
	for i: int in [2, 6]:
		for sd: float in [-1.0, 1.0]:
			k_shutter(k, i, sd, 0.0, C, true)
	# doves on the rail, a lily bed behind
	for e: Array in [[1, 0.5, Vector3(0.6, 0, 0.8)], [3, -0.3, Vector3(-0.8, 0, 0.6)]]:
		var a := deg_to_rad(45.0 * (int(e[0]) + 1))
		var out := Vector3(cos(a), 0, sin(a))
		var p := Vector3(0, 2.0 + 0.605, MZ) + out * 2.17 * cos(PI / 8.0) + Vector3.UP.cross(out) * float(e[1])
		LM.bird(k, F(p + Vector3.UP * 0.004), e[2], 1.1, false, C)
	LM.lily_bed(k, F(Vector3(0, 0, MZ - 2.02)), Vector3(0.55, 0, 0.06), Vector3.FORWARD, 4, C, rng)


# A shutter on smock face i beside its window (side sd), folded back (ang 0) or hanging off its top hinge.
static func k_shutter(k, i: int, sd: float, ang: float, C: Dictionary, hv: bool) -> void:
	var f := _smock(i)
	var at: Callable = f["at"]
	var y0 := 2.0 + (4.62 - 2.0) * 0.55
	var hinge: Vector3 = at.call(sd * 0.25, y0, 0.034)
	var T := Transform3D(Basis((f["u"] as Vector3) * sd, f["v"], f["n"]), F(hinge))
	if absf(ang) > 0.001:
		T = T * Transform3D(Basis(), Vector3(0, 0.42, 0)) * Transform3D(Basis(Vector3.BACK, ang), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -0.4, 0))
	LM.shutter(k, T, 0.17, 0.5, C, hv)


# A stone pot of white lilies.
static func _lily_pot(k, c: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	k.lathe(k.st("own_stone_holy"), [[0.0, 0.0, Color(0.93, 0.91, 0.87, 0.2)], [0.13, 0.0], [0.15, 0.03, null, true], [0.17, 0.3], [0.2, 0.33, null, true], [0.2, 0.36], [0.16, 0.36, null, true], [0.155, 0.325], [0.0, 0.325]], 20, c)
	k.lathe(k.st("soil"), [[0.0, 0.0, C["soil"]], [0.161, 0.0], [0.0, 0.035]], 16, c + Vector3.UP * 0.33)   # (Dec 20: closed underneath)
	for i in 3:
		var a := TAU * i / 3.0 + rng.randf() * 0.5
		LM.lily(k, c + Vector3(cos(a) * 0.07, 0.335, sin(a) * 0.07), rng.randf_range(0.35, 0.5), Vector3(cos(a), 0, sin(a)), C, rng)


# A round wicker basket heaped with manna wafers (thin round cakes, honey-pale).
static func _wafer_basket(k, c: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var wick := Color(0.74, 0.58, 0.36)
	k.lathe(st, [[0.0, 0.01, wick], [0.17, 0.01], [0.2, 0.04, null, true], [0.24, 0.2], [0.255, 0.22, null, true], [0.22, 0.225], [0.205, 0.21, null, true], [0.17, 0.04], [0.0, 0.04]], 20, c, func(a: float) -> float: return 1.0 + 0.015 * sin(a * 20.0))
	k.blob(st, c + Vector3.UP * 0.19, Vector3(0.2, 0.04, 0.2), Color(0.96, 0.92, 0.8), 4, 12, 0.1)
	for i in 9:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.0, 0.13)
		var tilt := Vector3(rng.randf_range(-0.35, 0.35), 1.0, rng.randf_range(-0.35, 0.35)).normalized()
		var p := c + Vector3(cos(a) * rr, 0.225 + 0.012 * i * (1.0 - rr / 0.2), sin(a) * rr)
		k.lathe(st, [[0.0, 0.0, Color(0.97, 0.9, 0.7)], [0.055, 0.0], [0.06, 0.007, null, true], [0.055, 0.014], [0.0, 0.014]], 14, p, Callable(), LM.axis(tilt))


# An open sack: a lumpy body, its neck rolled down, heaped with what it holds (fill), some of it spilt (spill 0..1).
static func sack(k, c: Vector3, r: float, h: float, col: Color, fill: Color, rng: RandomNumberGenerator, spill: float) -> void:
	var st: SurfaceTool = k.st("own_cloth")
	var lump := func(a: float) -> float: return sin(a * 3.0 + 0.7) * 0.6 + sin(a * 5.0) * 0.4
	k.lathe(st, [[0.0, 0.0, col], [r * 0.85, 0.0], [r, h * 0.12, null, false, 0.05], [r * 1.02, h * 0.5, null, false, 0.08], [r * 0.95, h * 0.85, null, false, 0.06], [r * 1.05, h * 0.92, col.darkened(0.08), true, 0.06], [r * 1.12, h * 0.98, null, false, 0.06], [r * 0.98, h, col.darkened(0.15)]], 18, c, lump)
	k.blob(k.st("paint"), c + Vector3.UP * h * 0.94, Vector3(r * 0.92, r * 0.42, r * 0.92), fill, 5, 14, 0.12)
	if spill > 0.0:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		k.blob(k.st("paint"), c + d * r * 1.35, Vector3(r * 0.75, r * 0.12 * spill, r * 0.55), fill, 4, 12, 0.2)


# ================================================================ hell: the brimstone mill

static func _hell(k, C: Dictionary, rng: RandomNumberGenerator, look: int) -> void:
	var ob: SurfaceTool = k.st("own_oak_hell")
	var wood: Color = C["board"].darkened(0.35)
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	# sail 0: snapped at SNAP (a splintered end), its hemlaths' and bars' stubs; its outer part against the stage
	_beam_ab(k, F(_sp(0, 0.15, 0.0, 0.0)), F(_sp(0, SNAP, 0.0, 0.0)), Y, 0.15, 0.13, wood)
	_splinters(k, F(_sp(0, SNAP, 0.0, 0.0)), X, Y, 0.15, 0.13, wood, rng)
	_beam_ab(k, F(_sp(0, 0.85, LEAD, 0.085)), F(_sp(0, SNAP - 0.07, LEAD, 0.085)), Y, 0.045, 0.04, wood)
	_splinters(k, F(_sp(0, SNAP - 0.07, LEAD, 0.085)), X, Y, 0.045, 0.04, wood, rng)
	_beam_ab(k, F(_sp(0, 0.85, TRAIL, 0.085)), F(_sp(0, 1.27, TRAIL, 0.085)), Y, 0.045, 0.04, wood)
	_splinters(k, F(_sp(0, 1.27, TRAIL, 0.085)), X, Y, 0.045, 0.04, wood, rng)
	for e: Array in [[0.85, TRAIL + 0.0225], [1.2, TRAIL + 0.0225]]:
		_beam_ab(k, F(_sp(0, e[0], LEAD - 0.0225, 0.1)), F(_sp(0, e[0], e[1], 0.1)), X, 0.035, 0.03, wood)
	_fallen_sail(k, C, rng, wood)
	# the stubs of the knocked-out bars on the other sails
	for arm: int in BROKEN:
		var ad := Vector3(cos(PI * 0.5 * arm), sin(PI * 0.5 * arm), 0)
		for bi: int in BROKEN[arm]:
			var r: float = BARS[bi]
			var top := rng.randf_range(-0.02, 0.22)
			_beam_ab(k, F(_sp(arm, r, LEAD - 0.0225, 0.1)), F(_sp(arm, r, top, 0.1)), ad, 0.035, 0.03, wood)
			var d := (_sp(arm, r, 1.0, 0.1) - _sp(arm, r, 0.0, 0.1)).normalized()
			_splinters(k, F(_sp(arm, r, top, 0.1)), d, ad, 0.035, 0.03, wood, rng)
	# the canvas in burnt rags off the bars (on the level sails, off the upper hemlath)
	var rag_col: Color = C["rag"]
	for arm in 4:
		for bi in BARS.size():
			if arm == 0 and bi != 1:
				continue
			if BROKEN.has(arm) and bi in BROKEN[arm]:
				continue
			if arm != 0 and rng.randf() > 0.55:
				continue
			var r: float = BARS[bi]
			var a: Vector3
			var b: Vector3
			if arm % 2 == 1:
				var e0 := rng.randf_range(-0.1, 0.25)
				a = _sp(arm, r, e0, 0.135)
				b = _sp(arm, r, minf(e0 + rng.randf_range(0.22, 0.4), TRAIL - 0.04), 0.135)
			else:
				var e := LEAD if arm == 2 else TRAIL
				a = _sp(arm, r - 0.14, e, 0.135)
				b = _sp(arm, r + 0.14, e, 0.135)
			LM.rag(k, F(a), F(b), rng.randf_range(0.35, 0.95), Vector3.BACK, rag_col, rng)
	# the lower sail chained to the stage so it can't turn: a ring round its stock, a staple in the fascia, a padlock
	var tip := F(_sp(3, 3.12, 0.0, 0.0))
	var ir: SurfaceTool = k.st("iron")
	k.torus(ir, tip, Vector3.UP, 0.12, 0.014, C["metal"], 16, 5)
	var staple := F(Vector3(0.0, 1.91, MZ + 2.14 + 0.03))
	k.torus(ir, staple, Vector3.RIGHT, 0.035, 0.009, C["metal"], 10, 4)
	var pts := []
	var a0 := tip + Vector3(0, 0, 0.134)
	var a1 := staple + Vector3(0, 0, 0.03)
	for i in 7:
		var t := i / 6.0
		pts.append(a0.lerp(a1, t) + Vector3.DOWN * 0.1 * 4.0 * t * (1.0 - t))
	LM.chain(k, pts, 0.045, C["metal"])
	var lk: Vector3 = pts[3]
	k.torus(ir, lk + Vector3.DOWN * 0.04, Vector3.BACK, 0.025, 0.006, C["metal"], 10, 4)
	k.cbox(ir, lk + Vector3.DOWN * 0.1, Vector3(0.08, 0.075, 0.035), 0.008, C["metal"].lightened(0.06))
	# the skull on the canister
	CC._skull(k.st("own_skull"), F(HUB + Vector3(0, 0, 0.2)), Vector3.BACK, 0.75, C["bone"], 0)
	# brimstone: an open sack spilling yellow sulphur, a heap of lumps, yellow drifts in the grass
	var sul := Color(0.62, 0.55, 0.2) if look == 0 else Color(0.66, 0.6, 0.26)
	sack(k, F(Vector3(0.5, 0, 2.35)), 0.27, 0.55, Color(0.38, 0.32, 0.25), sul, rng, 1.0)
	var hc := Vector3(-0.4, 0, 2.25)
	k.blob(k.st("paint"), F(hc + Vector3.UP * 0.02), Vector3(0.3, 0.06, 0.24), sul.darkened(0.1), 4, 12, 0.3)
	for i in 11:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.0, 0.22)
		var s := rng.randf_range(0.05, 0.09)
		k.blob(k.st("paint"), F(hc + Vector3(cos(a) * rr, 0.05 + s * 0.5 + 0.08 * (1.0 - rr / 0.22), sin(a) * rr * 0.8)), Vector3(s * 1.1, s * 0.75, s), sul.darkened(rng.randf_range(0.0, 0.25)), 4, 8, 0.35)
	for e: Array in [[Vector3(1.0, 0, 2.6), Vector3(0.4, 0.025, 0.25)], [Vector3(-1.1, 0, 2.1), Vector3(0.3, 0.018, 0.2)]]:
		k.blob(k.st("paint"), F(e[0]), e[1], sul.darkened(0.12), 4, 12, 0.3)
	# the door: barred with a beam dropped in iron brackets; the sickly lantern
	var df := _base(0)
	var at: Callable = df["at"]
	var u: Vector3 = df["u"]
	var v: Vector3 = df["v"]
	var n: Vector3 = df["n"]
	var B := Basis(u, v, n)
	for sg: float in [-1.0, 1.0]:
		var bp: Vector3 = at.call(sg * 0.56, 0.98, 0.0)
		k.cbox(ir, F(bp + n * 0.006), Vector3(0.05, 0.22, 0.008), 0.002, C["metal"], B)
		k.cbox(ir, F(bp + n * 0.075 - v * 0.092), Vector3(0.05, 0.012, 0.14), 0.002, C["metal"], B)
		k.cbox(ir, F(bp + n * 0.146 - v * 0.02), Vector3(0.05, 0.15, 0.008), 0.002, C["metal"], B)
		LM.nail(k, ir, F(bp + v * 0.08 + n * 0.01), n, C["metal"])
	k.board(ob, F(at.call(0.0, 0.98, 0.075) - v * 0.012), Vector3(1.32, 0.14, 0.12), wood.lightened(0.06), B, 0.01)
	LM.lantern(k, Transform3D(B, F(at.call(-0.63, 1.62, 0.006))), false, C)
	# the smock: window 2 boarded, window 6's shutter hanging off; soot up from both; boards hanging off by a nail,
	# two fallen on the stage
	var y2 := 2.0 + 2.62 * 0.55
	var f2 := _smock(2)
	var n2: Vector3 = f2["n"]
	var nh2 := Vector3(n2.x, 0, n2.z).normalized()
	var wo: Vector3 = (f2["at"] as Callable).call(0.0, y2, 0.03)
	LM.boarded(k, Transform3D(Basis(f2["u"], Vector3.UP, nh2), F(wo + nh2 * 0.012)), 0.38, 0.5, C, rng)
	k_shutter(k, 6, 1.0, -0.3, C, false)
	for i: int in [2, 6]:
		var f := _smock(i)
		LM.soot(k, F((f["at"] as Callable).call(0.0, y2 + 0.56, 0.036)), f["u"], f["n"], 0.55, 0.6, rng, f["v"])
	for e: Array in [[1, -0.3, 3.3, -0.5, 1.0], [4, 0.3, 3.0, 0.6, -1.0], [7, -0.25, 3.95, -0.45, 1.0]]:
		var f := _smock(e[0])
		var fat: Callable = f["at"]
		var nail_at: Vector3 = fat.call(e[1], e[2], 0.036)
		var T := Transform3D(Basis(f["u"], f["v"], f["n"]) * Basis(Vector3.BACK, e[3]), F(nail_at))
		k.board(ob, T * Vector3(0.37 * float(e[4]), 0.0, 0.0), Vector3(0.8, 0.19, 0.018), Color(0.32, 0.29, 0.26), T.basis, 0.004)
		LM.nail(k, ir, T * Vector3(0.04 * float(e[4]), 0.0, 0.009), f["n"], C["metal"])
	for e: Array in [[3, -0.2, 0.15], [5, 0.3, -0.12]]:
		var a := deg_to_rad(45.0 * (int(e[0]) + 1))
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3.UP.cross(out)
		var c := Vector3(0, 2.0 + 0.0095, MZ) + out * 1.85 + side * float(e[1])
		k.board(ob, F(c), Vector3(0.8, 0.018, 0.19), Color(0.3, 0.27, 0.24), Basis(Vector3.UP, atan2(-side.z, side.x) + float(e[2])), 0.004)
	# soot over the cap's windows (faces 0, 3, 5)
	for i: int in [0, 3, 5]:
		var a := deg_to_rad(45.0 * (i + 1))
		var out := Vector3(cos(a), 0, sin(a))
		LM.soot(k, F(Vector3(0, 6.0, MZ) + out * (1.55 * cos(PI / 8.0) + 0.036)), Vector3.UP.cross(out), out, 0.5, 0.42, rng)
	# the cap: slates slipped on it and a hole burnt through; slates and rubble at the foot; brambles; cobwebs
	for e: Array in [[1, 0.3, 0.2], [2, 0.55, -0.15], [4, 0.62, 0.1], [6, 0.4, -0.2], [7, 0.2, 0.25], [3, 0.5, 0.0]]:
		_cap_slate(k, e[0], e[1], e[2], C, rng)
	_cap_hole(k, 4, C, rng)
	LM.scatter_slates(k, F(Vector3(-0.6, 0, -2.3)), Vector2(0.7, 0.12), 6, C, rng)
	LM.scatter_slates(k, F(Vector3(1.7, 0, 1.9)), Vector2(0.25, 0.2), 3, C, rng)
	LM.rubble(k, F(Vector3(-1.2, 0, -2.4)), 0.26, C, rng, 10)
	LM.rubble(k, F(Vector3(1.6, 0, -1.8)), 0.2, C, rng, 7)
	for e: Array in [[Vector3(0.7, 0, -2.2), Vector3(0.2, 0, -1)], [Vector3(-1.7, 0, -1.6), Vector3(-0.3, 0, -1)]]:
		LM.bramble(k, F(e[0]), e[1], 4, C, rng)
	for i: int in [3, 5, 7]:
		var a := deg_to_rad(45.0 * (i + 1))
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3.UP.cross(out)
		var corner := Vector3(0, 1.938, MZ) + out * (1.8 * cos(PI / 8.0) + 0.008) + side * 0.13
		LM.web(k, F(corner), out, Vector3.DOWN + out * 0.055, 0.36, rng)
	# ravens: on the left sail's stock, the rail at the back, the crate
	LM.bird(k, F(_sp(2, 2.7, 0.0, 0.0) + Vector3.UP * 0.079), Vector3(-1.0, 0, 0.0), 1.3, true, C)
	var a6 := deg_to_rad(45.0 * 7)
	var o6 := Vector3(cos(a6), 0, sin(a6))
	LM.bird(k, F(Vector3(0, 2.609, MZ) + o6 * 2.17 * cos(PI / 8.0) + Vector3.UP.cross(o6) * 0.2), Vector3(0.7, 0, -0.7), 1.3, true, C)
	LM.bird(k, F(Vector3(2.75, 0.924, -0.9)), Vector3(0.8, 0, 0.6), 1.25, true, C)


# A beam from a to b, wid across it along wdir (squared to it), dep the third way.
static func _beam_ab(k, a: Vector3, b: Vector3, wdir: Vector3, wid: float, dep: float, col: Color) -> void:
	var d := b - a
	var L := d.length()
	d /= L
	var y := (wdir - d * wdir.dot(d)).normalized()
	k.board(k.st("own_oak_hell"), (a + b) * 0.5, Vector3(L, wid, dep), col, Basis(d, y, d.cross(y)), 0.004)


# Splinters out of a broken end at c (the timber running along d, its width along w): a few thin tapering slivers.
static func _splinters(k, c: Vector3, d: Vector3, w: Vector3, wid: float, dep: float, col: Color, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_oak_hell")
	var z := d.cross(w).normalized()
	for i in 4:
		# (Dec 22: each in its own fifth of the width, no wider than it: two that chanced to lie across each other flickered)
		var o := c + w * (-0.3 + 0.2 * i + rng.randf_range(-0.35, 0.35) * 0.02) * wid + z * rng.randf_range(-0.3, 0.3) * dep - d * 0.01
		var tip := o + d * rng.randf_range(0.05, 0.14) + w * rng.randf_range(-0.02, 0.02) * minf(1.0, wid / 0.15)
		var s := minf(rng.randf_range(0.008, 0.016), wid * 0.085)
		# (Dec 20: the faces at z 0 and z s turned outward: they were drawn facing into the sliver)
		k.tri(st, o + w * s, o - w * s, tip, col.lightened(0.15), -z)
		k.tri(st, o + w * s + z * s, o - w * s + z * s, tip, col.lightened(0.1), z)
		k.tri(st, o + w * s, o + w * s + z * s, tip, col, w)
		k.tri(st, o - w * s, o - w * s + z * s, tip, col, -w)


# Sail 0's outer part, fallen and leant on the stage's fascia at the back left: its stock (both ends splintered), the
# leading hemlath, three bars, a rag still on it.
static func _fallen_sail(k, C: Dictionary, rng: RandomNumberGenerator, wood: Color) -> void:
	var a := deg_to_rad(225.0)
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3.UP.cross(out)
	var foot := Vector3(0, 0.075, MZ) + out * 3.1 + side * 0.5
	var top := Vector3(0, 1.88, MZ) + out * (2.14 + 0.07) + side * 0.5
	var d := (top - foot).normalized()
	var w := side
	var nrm := d.cross(w).normalized()
	if nrm.dot(out) < 0.0:
		nrm = -nrm
	_beam_ab(k, F(foot), F(top), w, 0.15, 0.13, wood)
	_splinters(k, F(foot), -d, w, 0.15, 0.13, wood, rng)
	_splinters(k, F(top), d, w, 0.15, 0.13, wood, rng)
	for i in 3:
		var c := foot.lerp(top, 0.2 + 0.3 * i) + nrm * 0.1
		var ln: float = [0.75, 0.5, 0.86][i]
		_beam_ab(k, F(c - w * 0.2), F(c + w * (ln - 0.2)), d, 0.035, 0.03, wood)
	_beam_ab(k, F(foot + nrm * 0.085 - w * 0.2 + d * 0.1), F(top + nrm * 0.085 - w * 0.2 - d * 0.15), w, 0.045, 0.04, wood)
	var rc := foot.lerp(top, 0.8) + nrm * 0.125
	LM.rag(k, F(rc + w * 0.05), F(rc + w * 0.45), 0.5, nrm, C["rag"], rng)


# A point on the cap's face i: t up from the eave toward the apex, s across (-0.5..0.5), h off it. [point, normal, up]
static func _cap_pt(i: int, t: float, s: float, h: float) -> Array:
	var c0 := _oc(1.96, i, 6.56)
	var c1 := _oc(1.96, i + 1, 6.56)
	var ap := Vector3(0, 8.2, MZ)
	var e := c0.lerp(c1, 0.5 + s)
	var p := e.lerp(ap, t)
	var nrm := (c1 - c0).cross(ap - c0).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	return [p + nrm * h, nrm, (ap - e).normalized()]


static func _cap_slate(k, i: int, t: float, s: float, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var q := _cap_pt(i, t, s * (1.0 - t), 0.016)
	var nrm: Vector3 = q[1]
	var up: Vector3 = q[2]
	var x := up.cross(nrm).normalized()
	var bas := Basis(x, nrm, x.cross(nrm)).rotated(nrm, rng.randf_range(-0.5, 0.5))
	LM.slate(k, F(q[0]), bas, C["slate"].darkened(rng.randf_range(0.15, 0.35)), 0.8)


# A hole burnt through the cap: a black ragged hole, charred edges, two broken rafters across it.
static func _cap_hole(k, i: int, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var q := _cap_pt(i, 0.3, 0.05, 0.004)
	var c: Vector3 = q[0]
	var nrm: Vector3 = q[1]
	var up: Vector3 = q[2]
	var x := up.cross(nrm).normalized()
	var rim := []
	for j in 10:
		var a := TAU * j / 10.0
		rim.append(c + (x * cos(a) * 0.38 + up * sin(a) * 0.28) * rng.randf_range(0.7, 1.0))
	k.grp(st)
	for j in 10:
		var p: Vector3 = rim[j]
		var r: Vector3 = rim[(j + 1) % 10]
		k.tri(st, F(c), F(c.lerp(p, 0.55)), F(c.lerp(r, 0.55)), Color(0.02, 0.015, 0.015), nrm)
		k.quad(st, F(c.lerp(p, 0.55)), F(p), F(r), F(c.lerp(r, 0.55)), Color(0.07, 0.05, 0.04), nrm)
	# (Dec 20: its back, a shallow cone on the same rim (its point 4 mm under) facing the cap, its own smoothing group: closed)
	k.grp(st)
	for j in 10:
		k.tri(st, F(c - nrm * 0.004), F(rim[j]), F(rim[(j + 1) % 10]), Color(0.02, 0.015, 0.015), -nrm)
	for dd: float in [-0.08, 0.1]:
		k.board(k.st("own_oak_hell"), F(c + up * dd + nrm * 0.024), Vector3(0.6, 0.04, 0.02), Color(0.2, 0.15, 0.11), Basis(x, nrm, x.cross(nrm)).rotated(nrm, rng.randf_range(-0.06, 0.06)), 0.004)
