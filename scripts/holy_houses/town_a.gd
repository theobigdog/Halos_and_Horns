# Heavenly / Hellish Town building A, note #25 rebuild: the florist's (town_buildings.gd "A": two storeys of painted
# brick, x -2.7..2.7, front face z 2.362, back -3.038; a shopfront across the ground floor (-2.62..2.62 up to the band
# at 3.38) with the door in a lobby at x -1.8 (-2.32..-1.28, the door's face 0.262 back), a pier -1.2..-0.44 and the
# display window -0.44..2.40 (stallriser to 0.56, glass 0.635..2.02, transom lights to 2.30), the fascia 2.36..2.72,
# a canvas awning from under the band out 0.9 m; upstairs three sash windows at x -1.8 / 0 / 1.8 (4.09..5.39, stone
# heads with keystones); a cornice and coped parapet round a felted flat roof (coping top 6.975, deck 6.78); a back
# door at x 1.1..2.1).
#
# Heaven: the florist of Heaven, open early. Her door stands open into a lit shop; tiered white staging in front of the
# window, crowded with zinc buckets of white lilies, white roses, blue delphiniums and pale peonies; a brass watering
# can; two baskets of trailing white flowers hung from the awning's arms; brass carriage lamps either side of the door;
# a single gilt lily on the fascia; window boxes of white roses and lilies with trailing ivy under every upstairs
# window; white roses up the right side and the left, wisteria-like over the back door with lilies in pots and crates
# of fresh stock; a dovecote and potted bay trees on the roof, doves on the coping and pecking on the pavement.
# Painted brick a soft cream (Gilded: honey), glazed brick round the shop sage (Gilded: cream), the shopfront sky blue
# (Gilded: white), the awning sky blue (Gilded: gold); everything clean and polished, the glass clear with a lit room.
# Hell: the same shop looted and burnt out. The awning's canvas burnt away, rags hanging off its roller and rail; the
# display window boarded with planks (one hanging by a nail), the door torn off and propped charred across the
# doorway, its glass smashed, the gutted shop dim behind; the staging collapsed, buckets kicked over, dead black stalks
# and shed petals, broken pots; one basket fallen and spilled, the other hanging by a chain; a window box hanging off
# one bracket, one window boarded, cobwebs; dead brambles up the side; a sickly lamp, the other smashed; a ram's skull
# nailed where the shop's sign was; soot plumes over every opening, spalled brick, a settlement crack down the side,
# rubble and fallen coping at the foot; a burnt hole in the roof, ravens on the parapet.
#
# This file also holds the helpers town_c.gd and town_e.gd use (faces, boards, panes, flowers, climbers, lamps, birds,
# rubble, the surface shader and the repaint): see "shared" below.
extends RefCounted

const BK = preload("res://scripts/holy_houses/bird_kit.gd")
const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const CW = preload("res://scripts/cobweb.gd")
const HH = preload("res://scripts/holy_houses.gd")
const Potting = preload("res://scripts/potting.gd")
# hell: the town walls are long quads cut round the windows; cut them where they sag too (holy_houses.gd _sliced)
const SLUMP_SLICED := true
const TBP := "res://scripts/town_buildings.gd"

const ZF := 2.362
const ZB := -3.038
const XW := 2.7
const TOP := 6.975
const DECK := 6.78
const WIN_X := [-1.8, 0.0, 1.8]
const L0 := -2.32          # the lobby (door) -2.32..-1.28
const L1 := -1.28
const LZ := -0.262         # the door's face, back from the front face
const BAY0 := -0.44
const BAY1 := 2.40

const GOLD := Color(0.96, 0.8, 0.42)
const IRON := Color(0.11, 0.1, 0.09)
const RUST := Color(0.3, 0.14, 0.07)
const BONE := Color(0.84, 0.79, 0.68)
const LEAF := Color(0.24, 0.42, 0.2)
const WHITE := Color(0.97, 0.96, 0.93)
const DEAD := Color(0.24, 0.19, 0.15)
const SOIL := Color(0.21, 0.15, 0.105)
const ZINC := Color(0.66, 0.68, 0.68)
const CHAR := Color(0.06, 0.05, 0.045)


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2511 + look
	if hv:
		_heaven(k, look, rng)
	else:
		_hell(k, look, rng)


# ---------------------------------------------------------------- heaven

static func _heaven(k, look: int, rng: RandomNumberGenerator) -> void:
	var F := front(ZF)
	# the door, shut (Ted, Dec 19): the lit shop through its glass, a mat on its tiles
	pane(k, F, L0, 0.142, L1, 2.247, LZ - 0.02, 1, true)
	shut_leaf(k, F, (L0 + L1) * 0.5, 1.03, 2.1, LZ, true, HOLY_DOOR[look])
	k.cbox(k.st("paint"), P(F, -1.8, 0.15, -0.13), Vector3(0.8, 0.012, 0.2), 0.004, Color(0.62, 0.5, 0.32))
	# brass carriage lamps on the left pilaster and the pier
	wall_lantern(k, F, -2.51, 1.9, 0.06, true, true, 0.0)
	wall_lantern(k, F, -0.82, 1.9, 0.03, true, true, 0.0)
	# a gilt lily on the fascia over the window
	_gilt_lily(k, P(F, 0.98, 2.54, 0.026), 0.3)
	_staging(k, F, true, rng)
	# baskets of trailing white flowers from the awning's arms
	for s: float in [-1.0, 1.0]:
		_basket(k, Vector3(s * 2.58, 2.985, ZF + 0.55), true, rng, 0.0)
	# a brass watering can by the right pilaster
	_can(k, P(F, 2.46, 0.0, 0.42), Basis(Vector3.UP, 0.5), GOLD.darkened(0.05))
	# window boxes upstairs, on the band's top
	var paint: Color = [Color(0.5, 0.7, 0.9), Color(0.96, 0.95, 0.91)][look]
	for x: float in WIN_X:
		window_box(k, F, x, 3.836, 1.0, paint, true, rng)
	# white roses up the right side and the left; over the back door
	climber(k, right(XW), -1.7, 0.6, 5.6, true, rng)
	climber(k, left(XW), 1.2, 0.5, 3.2, true, rng)
	var Bk := back(ZB)
	climber(k, Bk, -0.6, 0.45, 3.1, true, rng)
	for u: float in [-2.42, -0.78]:
		_lily_pot(k, P(Bk, u, 0.0, 0.28), true, rng)
	_crates(k, Bk, 0.9, rng)
	# doves on the coping, two pecking on the pavement
	for e: Array in [[-0.7, 0.3], [1.25, -0.4], [-2.2, 2.6]]:
		bird(k, Vector3(e[0], TOP, ZF - 0.02), Vector3(cos(e[1]), 0, sin(e[1])), true)
	bird(k, P(F, 0.4, 0.0, 0.8), Vector3(-0.8, 0, 0.6), true, true)
	bird(k, P(F, 1.6, 0.0, 0.95), Vector3(0.9, 0, 0.3), true, true)
	_roof_garden(k, rng)


# A gilt lily (three petals curling out of a collar, two leaves) standing on a face at c, `h` tall.
static func _gilt_lily(k, c: Vector3, h: float) -> void:
	var g: SurfaceTool = k.st("gilt")
	var bas := Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	var mid := c + Vector3.UP * 0.0
	k.blob(g, mid + Vector3(0, h * 0.18, 0.012), Vector3(h * 0.09, h * 0.26, 0.012), GOLD, 4, 10)
	for s: float in [-1.0, 1.0]:
		var pts := [mid + Vector3(s * 0.02, h * 0.0, 0.01), mid + Vector3(s * h * 0.22, h * 0.12, 0.012), mid + Vector3(s * h * 0.34, h * 0.36, 0.012), mid + Vector3(s * h * 0.26, h * 0.46, 0.012)]
		k.tube(g, pts, h * 0.035, GOLD, 6)
	k.cbox(g, mid + Vector3(0, -h * 0.02, 0.014), Vector3(h * 0.36, h * 0.07, 0.022), 0.006, GOLD, bas)
	k.tube(g, [mid + Vector3(0, -h * 0.05, 0.01), mid + Vector3(0, -h * 0.3, 0.01), mid + Vector3(h * 0.04, -h * 0.45, 0.01)], h * 0.03, GOLD, 6)
	for s: float in [-1.0, 1.0]:
		k.blob(g, mid + Vector3(s * h * 0.12, -h * 0.3, 0.01), Vector3(h * 0.11, h * 0.035, 0.008), GOLD, 3, 8)


# The staging in front of the display window: three white-painted tiers stepping back to the window (heaven) full of
# buckets of flowers; in hell collapsed, one tier down on the pavement, buckets kicked over, dead stalks.
static func _staging(k, F: Dictionary, hv: bool, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var wcol := Color(0.95, 0.95, 0.92) if hv else Color(0.16, 0.12, 0.1)
	var u0 := -0.32
	var u1 := 2.26
	var um := (u0 + u1) * 0.5
	var tiers := [[0.3, 0.51], [0.55, 0.33], [0.8, 0.165]]   # [top, depth centre]
	var kinds_h := [["lily"], ["rose"], ["spike"], ["peony"], ["lily", "rose"]]
	for ti in tiers.size():
		var top: float = tiers[ti][0]
		var dc: float = tiers[ti][1]
		var broken := not hv and ti == 0
		if broken:
			# the front tier's board down on the pavement, one end propped on its fallen leg
			var b := B(F) * Basis(Vector3.BACK, 0.07) * Basis(Vector3.RIGHT, 0.12)
			k.board(k.st("own_wood"), P(F, um + 0.2, 0.08, dc + 0.06), Vector3(u1 - u0, 0.03, 0.17), Color(0.2, 0.15, 0.12, 0.55), b, 0.006)
			k.board(k.st("own_wood"), P(F, um - 0.9, 0.025, dc + 0.02), Vector3(0.04, 0.04, 0.5), Color(0.2, 0.15, 0.12, 0.5), B(F) * Basis(Vector3.UP, 0.6), 0.004)
		else:
			var tilt := 0.0 if hv or ti != 1 else 0.05
			var b := B(F) * Basis(Vector3.BACK, tilt)
			if hv:
				k.cbox(p, P(F, um, top - 0.015, dc), Vector3(u1 - u0, 0.03, 0.17), 0.006, wcol, b)
			else:
				k.board(k.st("own_wood"), P(F, um, top - 0.015 + tilt * (0.0), dc), Vector3(u1 - u0, 0.03, 0.17), Color(0.22, 0.16, 0.12, 0.5), b, 0.006)
			for uu: float in [u0 + 0.05, um, u1 - 0.05]:
				if not hv and ti == 1 and uu < um - 0.1:
					continue   # (a leg gone: that end sags)
				var lt := top - 0.03 + (uu - um) * tilt
				k.cbox(p if hv else k.st("own_wood"), P(F, uu, lt * 0.5, dc), Vector3(0.04, lt, 0.04), 0.005, wcol if hv else Color(0.2, 0.15, 0.12, 0.6))
		# buckets along the tier
		var n := 5
		for i in n:
			var u := lerpf(u0 + 0.22, u1 - 0.22, float(i) / (n - 1)) + rng.randf_range(-0.04, 0.04)
			if hv:
				var at := P(F, u, top, dc)
				bucket(k, at, 0.075, 0.17, ZINC.darkened(rng.randf_range(0.0, 0.12)))
				bunch(k, at + Vector3.UP * 0.15, 0.06, 6, kinds_h[(i + ti * 2) % kinds_h.size()], rng)
			elif ti > 0 and rng.randf() < 0.6:
				var at := P(F, u, top, dc)
				var t2 := 0.05 if ti == 1 else 0.0
				at.y += (u - um) * t2
				bucket(k, at, 0.075, 0.17, Color(0.24, 0.2, 0.17))
				bunch(k, at + Vector3.UP * 0.15, 0.06, 5, ["dead"], rng)
			else:
				# kicked over on the pavement, its dead stalks spilled out
				var at := P(F, u + rng.randf_range(-0.1, 0.1), 0.075, 0.55 + rng.randf_range(0.0, 0.25))
				var ax := (B(F) * Vector3(rng.randf_range(-1.0, 1.0), 0.0, 1.0)).normalized()
				var bas := yb(ax)
				k.lathe(p, [[0.0, 0.0, Color(0.24, 0.2, 0.17)], [0.062, 0.0], [0.075, 0.17, null, true], [0.071, 0.17], [0.0, 0.14, CHAR]], 10, at - ax * 0.085, Callable(), bas)
				for j in 4:
					var s0 := at + ax * 0.08
					var e := s0 + ax * rng.randf_range(0.2, 0.4) + Vector3(rng.randf_range(-0.1, 0.1), -0.05, rng.randf_range(-0.1, 0.1))
					e.y = 0.012
					k.tube(p, [s0, s0.lerp(e, 0.5) + Vector3.UP * 0.03, e], 0.004, jit(DEAD, rng, 0.2), 4)
					k.blob(p, e, Vector3(0.02, 0.012, 0.02), Color(0.07, 0.04, 0.04), 3, 6)
	if not hv:
		# shed petals and broken pots on the pavement
		for i in 22:
			var at := P(F, rng.randf_range(-0.4, 2.4), 0.004, rng.randf_range(0.1, 0.9))
			k.blob(p, at, Vector3(0.018, 0.003, 0.012), Color(0.16, 0.04, 0.05).lerp(Color(0.05, 0.04, 0.04), rng.randf()), 2, 6)
		for i in 5:
			var at := P(F, rng.randf_range(-0.3, 2.3), 0.012, rng.randf_range(0.6, 1.0))
			k.cbox(p, at, Vector3(0.09, 0.012, 0.06), 0.003, Color(0.5, 0.26, 0.17), Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)))


# A hanging basket from a hook at `hook` (under the awning arm): four chains to a wire basket of moss and flowers.
# Hell: dead, hanging by one chain (`fallen`: lying on the pavement under its hook, spilled).
static func _basket(k, hook: Vector3, hv: bool, rng: RandomNumberGenerator, fallen: float) -> void:
	var p: SurfaceTool = k.st("paint")
	var mtl := GOLD if hv else RUST
	var ms: SurfaceTool = k.st("gilt" if hv else "iron")
	if fallen > 0.5:
		var g := Vector3(hook.x - signf(hook.x) * 0.1, 0.0, hook.z + 0.15)
		Potting.kit_pot(k, "paint", [[0.0, 0.0, Color(0.14, 0.11, 0.08)], [0.12, 0.04], [0.17, 0.13], [0.165, 0.14], [0.0, 0.11, SOIL]], 12, g + Vector3(0, 0.02, 0), yb(Vector3(0.9, 0.35, 0.2)))
		k.blob(k.st("soil"), g + Vector3(0.22, 0.01, 0.05), Vector3(0.2, 0.025, 0.14), SOIL, 4, 10, 0.4)
		for j in 6:
			var s0 := g + Vector3(0.1 + rng.randf_range(0.0, 0.2), 0.02, rng.randf_range(-0.12, 0.12))
			var e := s0 + Vector3(rng.randf_range(0.1, 0.3), 0.0, rng.randf_range(-0.15, 0.15))
			k.tube(p, [s0, s0.lerp(e, 0.5) + Vector3.UP * 0.04, e + Vector3.UP * 0.01], 0.004, jit(DEAD, rng, 0.2), 4)
		chain(k, [hook, hook + Vector3(0.0, -0.22, 0.02), hook + Vector3(0.02, -0.4, 0.0)])
		return
	var rim := hook + Vector3(0, -0.42, 0)
	var tilt := Basis()
	var chains := 4
	if not hv:
		tilt = Basis(Vector3.FORWARD, 0.55)
		rim = hook + Vector3(0.12 * signf(hook.x), -0.36, 0.0)
		chains = 1
	for i in chains:
		var a := TAU * i / 4.0 + 0.4
		var r := rim + tilt * Vector3(cos(a) * 0.15, 0, sin(a) * 0.15)
		var pts := []
		for j in 6:
			pts.append(hook.lerp(r, j / 5.0))
		if hv:
			k.tube(ms, [hook, r], 0.004, mtl, 4)
		else:
			chain(k, pts)
	Potting.kit_pot(k, "paint", [[0.0, -0.15, Color(0.3, 0.36, 0.22) if hv else Color(0.12, 0.1, 0.08)], [0.08, -0.13], [0.14, -0.07], [0.16, 0.0], [0.15, 0.005], [0.0, -0.02, SOIL]], 14, rim, tilt)
	k.torus(ms, rim, tilt * Vector3.UP, 0.16, 0.006, mtl, 16, 4)
	var top := rim + tilt * Vector3.UP * 0.0
	if hv:
		bunch(k, top, 0.12, 7, ["rose", "lily"], rng)
		# trailing white flowers over the rim
		for i in 7:
			var a := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
			var d := Vector3(cos(a), 0, sin(a))
			var pts := [top + d * 0.15, top + d * 0.2 + Vector3.UP * -0.08, top + d * 0.22 + Vector3.UP * -0.25, top + d * 0.21 + Vector3.UP * -0.42]
			k.tube(p, pts, 0.003, Color(0.3, 0.45, 0.22), 4)
			for j in range(1, 4):
				k.blob(p, (pts[j] as Vector3) + d * 0.012, Vector3(0.022, 0.018, 0.022), WHITE if j % 2 == 0 else jit(LEAF, rng, 0.15), 3, 6)
	else:
		bunch(k, top, 0.12, 6, ["dead"], rng)


static func _can(k, at: Vector3, bas: Basis, col: Color) -> void:
	var g: SurfaceTool = k.st("gilt") if col.g > 0.5 and col.b < 0.5 else k.st("paint")
	var xf := Transform3D(bas, at)
	k.lathe(g, [[0.0, 0.0, col], [0.09, 0.0], [0.09, 0.2, null, true], [0.06, 0.24], [0.0, 0.24]], 14, at, Callable(), bas)
	k.tube(g, [xf * Vector3(0.07, 0.03, 0), xf * Vector3(0.2, 0.18, 0), xf * Vector3(0.26, 0.26, 0)], 0.012, col, 6)
	k.lathe(g, [[0.012, 0.0, col], [0.03, 0.03], [0.026, 0.035], [0.0, 0.03]], 8, xf * Vector3(0.26, 0.26, 0), Callable(), bas * yb(Vector3(0.6, 0.8, 0)))
	k.tube(g, [xf * Vector3(-0.07, 0.2, 0), xf * Vector3(-0.08, 0.33, 0), xf * Vector3(0.04, 0.33, 0), xf * Vector3(0.05, 0.23, 0)], 0.008, col, 5)


static func _lily_pot(k, at: Vector3, hv: bool, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var col := Color(0.93, 0.92, 0.88) if hv else Color(0.3, 0.17, 0.12)
	Potting.kit_pot(k, "clay", [[0.0, 0.0, Color(col.r, col.g, col.b, 0.0 if hv else 0.6)], [0.11, 0.0], [0.15, 0.3, null, true], [0.165, 0.3], [0.165, 0.33], [0.14, 0.33, null, true], [0.135, 0.3, SOIL], [0.0, 0.312]], 18, at)
	bunch(k, at + Vector3.UP * 0.31, 0.08, 6, ["lily"] if hv else ["dead"], rng)


# Two wooden crates of fresh stock by the back door, one on the other, the top one full of flowers.
static func _crates(k, Bk: Dictionary, u: float, rng: RandomNumberGenerator) -> void:
	var wd: SurfaceTool = k.st("own_wood")
	for i in 2:
		var c := P(Bk, u + i * 0.04, 0.13 + 0.27 * i, 0.34)
		var bas := B(Bk) * Basis(Vector3.UP, 0.08 * i)
		for s: float in [-1.0, 1.0]:
			k.board(wd, c + bas.z * s * 0.17, Vector3(0.62, 0.24, 0.02), Color(0.72, 0.6, 0.42), bas, 0.004)
			k.board(wd, c + bas.x * s * 0.3, Vector3(0.02, 0.24, 0.32), Color(0.7, 0.58, 0.4), bas, 0.004)
		k.board(wd, c - Vector3.UP * 0.115, Vector3(0.58, 0.012, 0.32), Color(0.68, 0.56, 0.4), bas, 0.003)
	bunch(k, P(Bk, u + 0.04, 0.5, 0.34) + Vector3.UP * 0.0, 0.2, 12, ["lily", "rose", "spike"], rng)


static func _roof_garden(k, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	# a dovecote on a post (back left)
	var base := Vector3(-1.7, DECK, -1.9)
	k.lathe(p, [[0.0, 0.0, WHITE], [0.16, 0.0], [0.16, 0.05, null, true], [0.05, 0.07], [0.04, 1.1]], 10, base)
	var hc := base + Vector3.UP * 1.3
	k.cbox(p, hc, Vector3(0.5, 0.42, 0.4), 0.01, WHITE)
	for s: float in [-1.0, 1.0]:
		k.cbox(p, hc + Vector3(s * 0.14, 0.3, 0), Vector3(0.33, 0.02, 0.48), 0.004, Color(0.5, 0.7, 0.9), Basis(Vector3.BACK, -s * 0.62))
	for s: float in [-1.0, 1.0]:
		k.cbox(p, hc + Vector3(s * 0.12, 0.0, 0.205), Vector3(0.1, 0.12, 0.012), 0.004, Color(0.12, 0.12, 0.14))
		k.cbox(p, hc + Vector3(s * 0.12, -0.07, 0.23), Vector3(0.14, 0.012, 0.06), 0.003, WHITE)
	k.lathe(k.st("gilt"), [[0.0, 0.0, GOLD], [0.02, 0.0], [0.012, 0.08], [0.025, 0.1], [0.0, 0.16]], 8, hc + Vector3.UP * 0.39)
	bird(k, hc + Vector3(0.12, -0.064, 0.24), Vector3(0.3, 0, 1.0), true)
	bird(k, hc + Vector3(-0.05, 0.41, 0.0), Vector3(1.0, 0, -0.2), true)
	# bay trees in white planters, front right
	for c: Vector3 in [Vector3(1.0, DECK, 1.55), Vector3(1.75, DECK, 1.55), Vector3(-1.9, DECK, 1.55)]:
		k.cbox(p, c + Vector3.UP * 0.18, Vector3(0.4, 0.36, 0.4), 0.02, Color(0.94, 0.93, 0.9))
		k.cbox(k.st("soil"), c + Vector3.UP * 0.365, Vector3(0.34, 0.02, 0.34), 0.004, SOIL)
		k.bar(p, c + Vector3.UP * 0.37, c + Vector3.UP * 0.8, 0.018, Color(0.36, 0.26, 0.18), 6)
		k.blob(p, c + Vector3.UP * 0.98, Vector3(0.26, 0.26, 0.26), jit(Color(0.22, 0.4, 0.2), rng, 0.08), 7, 12, 0.12)


# ---------------------------------------------------------------- hell

static func _hell(k, look: int, rng: RandomNumberGenerator) -> void:
	var F := front(ZF)
	# the door, shut and charred (Ted, Dec 19), its glass gone; the gutted shop behind
	pane(k, F, L0, 0.142, L1, 2.247, LZ - 0.04, 2, true)
	shut_leaf(k, F, (L0 + L1) * 0.5, 1.03, 2.1, LZ, false)
	for i in 8:   # (the leaf that leaned here: its random numbers are still drawn, so nothing else moves)
		rng.randf()
	# the display window boarded
	boards(k, F, -0.58, 2.36, [0.84, 1.14, 1.47, 1.77, 2.1], 0.032, rng, 2)
	# the awning burnt away: rags off the roller box and the front rail
	rags(k, F, -2.6, 2.6, 3.345, 0.06, 6, 0.24, 0.45, rng)
	for i in 6:
		var u := rng.randf_range(-2.5, 2.5)
		rag(k, Vector3(u, 3.02, ZF + 0.88), Vector3(0.0, 0.0, 0.03), rng.randf_range(0.2, 0.62), rng.randf_range(0.07, 0.16), _rag_col(rng), rng, Vector3.RIGHT)
	_staging(k, F, false, rng)
	_basket(k, Vector3(-2.58, 2.985, ZF + 0.55), false, rng, 1.0)
	_basket(k, Vector3(2.58, 2.985, ZF + 0.55), false, rng, 0.0)
	# lamps: the left one sickly, the right one smashed and hanging off
	wall_lantern(k, F, -2.51, 1.9, 0.06, false, true, 0.12)
	wall_lantern(k, F, -0.82, 1.9, 0.03, false, false, -0.5)
	# the ram's skull where the gilt lily would be
	var CC: GDScript = load("res://scripts/crooked_crypt.gd")
	CC._skull(k.st("bone"), P(F, 0.98, 2.56, 0.022), Vector3.BACK, 0.8, BONE, 1)
	for s: float in [-1.0, 1.0]:
		var r := P(F, 0.98 + s * 0.08, 2.62, 0.06)
		var pts := [r, r + Vector3(s * 0.08, 0.04, 0.03), r + Vector3(s * 0.14, -0.04, 0.05), r + Vector3(s * 0.1, -0.12, 0.05)]
		var radii := [0.025, 0.02, 0.013, 0.0]
		HH._tube(k.st("horn"), pts, radii, [BONE, BONE.darkened(0.2), Color(0.3, 0.24, 0.2), Color(0.16, 0.12, 0.1)], 6)
	# upstairs: one window boarded, one box hanging off a bracket, the third's box dead
	boards(k, F, 1.8 - 0.55, 1.8 + 0.55, [4.32, 4.62, 4.94, 5.24], 0.012, rng, -1)
	hanging_box(k, F, -1.8, 3.836, 1.0, rng)
	window_box(k, F, 0.0, 3.836, 1.0, Color(0.2, 0.14, 0.11), false, rng)
	CW.web(k, P(F, -0.38 + 0.005, 5.39 - 0.006, -0.04), Vector3.RIGHT, Vector3.DOWN, 0.2, 0.16)
	CW.web(k, P(F, L1 - 0.005, 2.247 - 0.006, -0.08), Vector3.LEFT, Vector3.DOWN, 0.24, 0.2)
	# dead brambles up the right side and the left
	climber(k, right(XW), -1.7, 0.6, 5.0, false, rng)
	climber(k, left(XW), 1.2, 0.5, 2.8, false, rng)
	# the back: the back door boarded, a heap of dead stock, a cobweb
	var Bk := back(ZB)
	boards(k, Bk, -2.25, -0.95, [0.55, 0.95, 1.38, 1.8], 0.03, rng, 2)
	_dead_heap(k, P(Bk, 0.9, 0.0, 0.45), rng)
	CW.web(k, P(Bk, -2.1 + 0.005, 2.2 - 0.006, -0.06), Vector3.LEFT, Vector3.DOWN, 0.2, 0.16)
	# rubble at the foot (clear of the doorway and the staging), fallen coping stones
	var spots := []
	for i in 14:
		spots.append(P(F, rng.randf_range(-2.6, -2.4) if i % 3 == 0 else rng.randf_range(2.42, 2.66), 0.0, rng.randf_range(0.08, 0.4)))
	for i in 18:
		var sx := -1.0 if i % 2 == 0 else 1.0
		spots.append(Vector3(sx * rng.randf_range(2.78, 2.98), 0.0, rng.randf_range(-2.9, 2.2)))
	for i in 12:
		spots.append(P(Bk, rng.randf_range(-0.5, 2.6), 0.0, rng.randf_range(0.08, 0.35)))
	rubble(k, spots, look, rng)
	for c: Vector3 in [Vector3(2.88, 0.07, 1.3), Vector3(-2.92, 0.07, -0.8), Vector3(1.4, 0.07, ZB - 0.3)]:
		k.cbox(k.st("paint"), c, Vector3(0.48, 0.14, 0.26), 0.01, [Color(0.3, 0.27, 0.26), Color(0.25, 0.14, 0.12)][look], Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, 0.12))
	# the roof: a burnt hole, a charred planter, ravens on the parapet
	roof_hole(k, Vector3(1.3, DECK, 0.9), 1.3, 1.0, rng)
	var p: SurfaceTool = k.st("paint")
	k.cbox(p, Vector3(-1.9, DECK + 0.14, 1.55), Vector3(0.4, 0.28, 0.4), 0.02, Color(0.14, 0.12, 0.11), Basis(Vector3.BACK, 0.05))
	k.tube(p, [Vector3(-1.9, DECK + 0.28, 1.55), Vector3(-1.85, DECK + 0.6, 1.6), Vector3(-1.7, DECK + 0.78, 1.66)], 0.016, CHAR, 5)
	for e: Array in [[-1.4, 0.4], [0.6, 2.4], [2.55, -1.2]]:
		bird(k, Vector3(e[0], TOP, ZF - 0.02), Vector3(cos(e[1]), 0, sin(e[1])), false)
	# a chain hanging off the right awning arm
	chain(k, [Vector3(2.58, 2.99, ZF + 0.3), Vector3(2.58, 2.7, ZF + 0.31), Vector3(2.57, 2.4, ZF + 0.3)])


static func _rag_col(rng: RandomNumberGenerator) -> Color:
	return [Color(0.2, 0.05, 0.04), Color(0.08, 0.065, 0.06), Color(0.14, 0.09, 0.07)][rng.randi() % 3]


static func _dead_heap(k, at: Vector3, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	k.blob(p, at + Vector3.UP * 0.05, Vector3(0.42, 0.14, 0.3), Color(0.09, 0.07, 0.06), 5, 12, 0.35)
	for i in 14:
		var a := rng.randf_range(0, TAU)
		var s0 := at + Vector3(cos(a) * 0.25, 0.1, sin(a) * 0.18)
		var e := s0 + Vector3(cos(a) * rng.randf_range(0.1, 0.3), rng.randf_range(0.05, 0.25), sin(a) * rng.randf_range(0.05, 0.2))
		k.tube(p, [s0, s0.lerp(e, 0.5) + Vector3.UP * 0.05, e], 0.005, jit(DEAD, rng, 0.25), 4)
		k.blob(p, e, Vector3(0.022, 0.016, 0.022), Color(0.12, 0.04, 0.05).lerp(CHAR, rng.randf()), 3, 6)


# ---------------------------------------------------------------- adjust: the built building

const PAL := [
	# [source colour (town_buildings.gd), its kind (alpha) or -1, [heaven 0, heaven 1, hell 0, hell 1]]
	[Color(0.38, 0.47, 0.6), 0.9, [Color(0.94, 0.91, 0.84), Color(0.95, 0.86, 0.68), Color(0.17, 0.16, 0.17), Color(0.32, 0.29, 0.27)]],
	[Color(0.2, 0.42, 0.35), 0.9, [Color(0.68, 0.8, 0.7), Color(0.95, 0.93, 0.87), Color(0.36, 0.08, 0.06), Color(0.44, 0.15, 0.11)]],
	[Color(0.72, 0.36, 0.2), 0.6, [Color(0.5, 0.7, 0.9), Color(0.96, 0.95, 0.91), Color(0.36, 0.07, 0.05), Color(0.12, 0.1, 0.1)]],
	[Color(0.07, 0.52, 0.52), 0.3, [Color(0.52, 0.73, 0.93), Color(0.95, 0.78, 0.42), Color(0.2, 0.05, 0.04), Color(0.1, 0.09, 0.09)]],
]


static func adjust(root: Node3D, hv: bool, look: int) -> void:
	var ops := [
		[0, 0.98, 1.45, 2.32, 0.6, 1.0], [0, -1.8, 0.56, 2.3, 0.14, 1.0],
		[0, -1.8, 0.38, 5.39, 4.09, 0.9], [0, 0.0, 0.38, 5.39, 4.09, 1.0], [0, 1.8, 0.38, 5.39, 4.09, 0.6],
		[1, -1.6, 0.5, 2.2, 0.0, 0.7]]
	var cracks := [[2, -0.9, 6.9, 0.3, 3.9, 0.012], [2, 0.3, 3.9, 0.1, 2.4, 0.008], [2, -0.2, 5.1, -1.3, 4.3, 0.005],
		[0, 0.43, 5.6, 0.95, 6.5, 0.007], [1, 0.6, 0.2, -0.3, 2.9, 0.009], [3, 1.6, 6.9, 0.9, 4.8, 0.008]]
	retheme(root, hv, look, "A", PAL, ops, cracks, TOP, "town_a")


static func material(bucket: String) -> Material:
	return shared_material(bucket)


# ================================================================ shared (town_a / town_c / town_e)

# A face of the building: a point is o + r u + up y + n d (d out of the face). Front +z, u to the right seen from
# outside on every face (town_buildings.gd's own faces).
static func front(z: float) -> Dictionary:
	return {"o": Vector3(0, 0, z), "r": Vector3.RIGHT, "n": Vector3.BACK}


static func back(z: float) -> Dictionary:
	return {"o": Vector3(0, 0, z), "r": Vector3.LEFT, "n": Vector3.FORWARD}


static func right(x: float) -> Dictionary:
	return {"o": Vector3(x, 0, 0), "r": Vector3.FORWARD, "n": Vector3.RIGHT}


static func left(x: float) -> Dictionary:
	return {"o": Vector3(-x, 0, 0), "r": Vector3.BACK, "n": Vector3.LEFT}


static func P(f: Dictionary, u: float, y: float, d: float) -> Vector3:
	return (f["o"] as Vector3) + (f["r"] as Vector3) * u + Vector3.UP * y + (f["n"] as Vector3) * d


static func B(f: Dictionary) -> Basis:
	return Basis(f["r"], Vector3.UP, f["n"])


static func yb(ax: Vector3) -> Basis:
	ax = ax.normalized()
	var x := (Vector3.FORWARD if absf(ax.y) > 0.9 else Vector3.UP).cross(ax).normalized()
	return Basis(x, ax, x.cross(ax).normalized())


static func jit(c: Color, rng: RandomNumberGenerator, a := 0.08) -> Color:
	var f := 1.0 + rng.randf_range(-a, a)
	return Color(clampf(c.r * f, 0, 1), clampf(c.g * f, 0, 1), clampf(c.b * f, 0, 1), c.a)


# A pane of the town's own room glass (town_buildings.gd GLASS_SHADER, themed: 1 heaven, 2 hell) on face f at depth
# d: UV 0..1 across it, UV2 its size in metres, COLOR.a 1 for a shop's deep room. Used for open doorways.
static func pane(k, f: Dictionary, u0: float, y0: float, u1: float, y1: float, d: float, theme: int, shop: bool) -> void:
	var st: SurfaceTool = k.st("own_glass%d" % theme)
	var sz := Vector2(u1 - u0, y1 - y0)
	var col := Color(1, 1, 1, 1.0 if shop else 0.0)
	var v := [[P(f, u0, y0, d), Vector2(0, 0)], [P(f, u1, y0, d), Vector2(1, 0)], [P(f, u1, y1, d), Vector2(1, 1)], [P(f, u0, y1, d), Vector2(0, 1)]]
	for i: int in [0, 3, 2, 0, 2, 1]:
		st.set_color(col)
		st.set_uv(v[i][1])
		st.set_uv2(sz)
		st.set_normal(f["n"])
		st.add_vertex(v[i][0])


# Planks nailed across an opening on face f (their backs at depth d), at heights ys, spanning u0..u1; `hang`: the one
# hanging by its left nail, swung down over the others. Charred in places (the wood shader: alpha = 1 - char).
static func boards(k, f: Dictionary, u0: float, u1: float, ys: Array, d: float, rng: RandomNumberGenerator, hang := -1) -> void:
	var wd: SurfaceTool = k.st("own_wood")
	var ir: SurfaceTool = k.st("iron")
	var bas := B(f)
	var o: Vector3 = f["n"]
	var th := 0.025
	var um := (u0 + u1) * 0.5
	for i in ys.size():
		var plen := (u1 - u0) - rng.randf_range(0.0, 0.06)
		var wide := rng.randf_range(0.16, 0.2)
		var ang := rng.randf_range(-0.025, 0.025)
		var du := rng.randf_range(-0.02, 0.02)
		var col := Color(0.3, 0.25, 0.2).lerp(Color(0.19, 0.15, 0.12), rng.randf())
		col.a = rng.randf_range(0.45, 0.95)
		var y: float = ys[i]
		var b := bas * Basis(Vector3.BACK, ang)
		var c := P(f, um + du, y, d + th * 0.5)
		var half := plen * 0.5 - 0.05
		var nails := [-half, half]
		if i == hang:
			# (a short broken length left hanging steeply by its left nail, in front of the others)
			plen = minf(plen, 0.85)
			var hl := plen * 0.5 - 0.05
			var pin := P(f, u0 + 0.1, y, 0.0)
			b = bas * Basis(Vector3.BACK, -1.0)
			c = pin + o * (d + th * 1.5 + 0.008) + b.x * hl
			nails = [-hl]
		k.board(wd, c, Vector3(plen, wide, th), col, b, 0.006)
		for nx: float in nails:
			for ny: float in [-0.05, 0.05]:
				var at := c + b.x * nx + b.y * ny + o * (th * 0.5)
				k.lathe(ir, [[0.0, 0.0, RUST], [0.007, 0.0], [0.007, 0.002], [0.0, 0.004]], 6, at, Callable(), yb(o))


# A window box standing on a band's top (bottom y0) under the window at u: heaven flowers, hell dead stalks.
static func window_box(k, f: Dictionary, u: float, y0: float, wide: float, col: Color, hv: bool, rng: RandomNumberGenerator, d0 := 0.08) -> void:
	var dep := 0.2
	var h := 0.112
	var bas := B(f)
	var c := P(f, u, y0 + h * 0.5, d0 + dep * 0.5)
	if hv:
		k.cbox(k.st("paint"), c, Vector3(wide, h, dep), 0.008, col, bas)
	else:
		k.board(k.st("own_wood"), c, Vector3(wide, h, dep), Color(col.r, col.g, col.b, 0.55), bas, 0.006)
	var ir: SurfaceTool = k.st("gilt" if hv else "iron")
	for s: float in [-1.0, 1.0]:
		k.bar(ir, P(f, u + s * wide * 0.36, y0 + h - 0.03, -0.01), P(f, u + s * wide * 0.36, y0 + h - 0.03, d0 + 0.004), 0.007, GOLD if hv else RUST, 5)
	box_fill(k, f, u, wide, y0 + h, d0, dep, hv, rng)


# Flowers in a box (its top `top`, from depth d0, dep deep): roses and lilies, ivy over the front; or dead stalks.
static func box_fill(k, f: Dictionary, u: float, wide: float, top: float, d0: float, dep: float, hv: bool, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var o: Vector3 = f["n"]
	var dm := d0 + dep * 0.5
	if not hv:
		k.cbox(k.st("soil"), P(f, u, top + 0.004, dm), Vector3(wide - 0.04, 0.012, dep - 0.04), 0.003, Color(0.15, 0.115, 0.09), B(f))
		bunch_line(k, f, u, wide - 0.1, top, dm, 9, ["dead"], rng)
		return
	k.cbox(k.st("soil"), P(f, u, top + 0.004, dm), Vector3(wide - 0.04, 0.012, dep - 0.04), 0.003, SOIL, B(f))
	for i in 4:
		var du := -wide * 0.36 + i * wide * 0.24
		k.blob(p, P(f, u + du, top + 0.03, dm), flat(f, Vector3(wide * 0.15, 0.055, dep * 0.4)), jit(LEAF, rng, 0.15), 4, 8, 0.25)
	bunch_line(k, f, u, wide - 0.1, top, dm, 9, ["rose", "lily", "rose"], rng)
	for i in 2:
		var du := -wide * 0.25 + i * wide * 0.5 + rng.randf_range(-0.05, 0.05)
		var pts := []
		for j in 5:
			var t := float(j) / 4.0
			pts.append(P(f, u + du + 0.04 * sin(t * 4.0 + i), top + 0.02 - 0.3 * t, d0 + dep + 0.012 + 0.012 * t))
		k.tube(p, pts, 0.003, Color(0.25, 0.35, 0.18), 4)
		for j in range(1, 5):
			k.blob(p, (pts[j] as Vector3) + o * 0.01, flat(f, Vector3(0.024, 0.02, 0.008)), jit(LEAF.darkened(0.1), rng, 0.15), 3, 6)


# Half-sizes given as (along the face, up, out of it) to world axes (faces are axis-aligned).
static func flat(f: Dictionary, r: Vector3) -> Vector3:
	var a: Vector3 = f["r"]
	return r if absf(a.x) > 0.5 else Vector3(r.z, r.y, r.x)


# n flowers in a row along a box.
static func bunch_line(k, f: Dictionary, u: float, wide: float, top: float, dm: float, n: int, kinds: Array, rng: RandomNumberGenerator) -> void:
	for i in n:
		var du := -wide * 0.5 + wide * (i + 0.5) / n + rng.randf_range(-0.03, 0.03)
		var base := P(f, u + du, top, dm + rng.randf_range(-0.05, 0.05))
		var lean := (f["n"] as Vector3) * rng.randf_range(0.0, 0.08) + (f["r"] as Vector3) * rng.randf_range(-0.05, 0.05)
		flower(k, base, base + Vector3.UP * rng.randf_range(0.14, 0.3) + lean, kinds[i % kinds.size()], rng)


# n flowers springing from a container's top (at, radius r).
static func bunch(k, at: Vector3, r: float, n: int, kinds: Array, rng: RandomNumberGenerator) -> void:
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var base := at + d * r * rng.randf_range(0.2, 0.8)
		var tip := base + Vector3.UP * rng.randf_range(0.22, 0.42) + d * rng.randf_range(0.04, 0.14)
		flower(k, base, tip, kinds[i % kinds.size()], rng)


# One flower from base to tip: "lily" (a white trumpet), "rose" (white, or blush), "peony" (pale pink), "spike"
# (a blue delphinium), "dead" (a bent black stalk, a shrivelled head).
static func flower(k, base: Vector3, tip: Vector3, kind: String, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var stem := Color(0.3, 0.48, 0.22)
	var dir := (tip - base).normalized()
	match kind:
		"lily":
			k.tube(p, [base, base.lerp(tip, 0.5) + Vector3.UP * 0.02, tip], 0.004, stem, 4)
			k.lathe(p, [[0.0, 0.0, Color(0.92, 0.86, 0.55)], [0.006, 0.0], [0.011, 0.045, WHITE], [0.034, 0.09], [0.03, 0.096, null, true], [0.0, 0.058]], 6, tip, Callable(), yb(dir + Vector3.UP * 0.4))
			k.blob(p, base.lerp(tip, 0.35) + (tip - base).cross(Vector3.UP).normalized() * 0.02, Vector3(0.015, 0.06, 0.015), LEAF, 2, 4)
		"rose", "peony":
			var col := WHITE if kind == "rose" else Color(0.98, 0.84, 0.86)
			if kind == "rose" and rng.randf() < 0.25:
				col = Color(0.99, 0.92, 0.9)
			var sz := 0.034 if kind == "rose" else 0.05
			k.tube(p, [base, tip], 0.004, stem, 4)
			k.blob(p, tip, Vector3(sz, sz * 0.8, sz), jit(col, rng, 0.02), 3, 6)
			k.blob(p, tip + Vector3.UP * sz * 0.6, Vector3(sz * 0.45, sz * 0.35, sz * 0.45), col.darkened(0.06), 2, 4)
			k.blob(p, base.lerp(tip, 0.55) + Vector3(0.02, 0, 0.01), Vector3(0.028, 0.012, 0.02), jit(LEAF, rng, 0.15), 2, 4)
		"spike":
			var top := tip + Vector3.UP * 0.12
			k.tube(p, [base, top], 0.004, stem, 4)
			var col := Color(0.42, 0.56, 0.9) if rng.randf() < 0.6 else WHITE
			for j in 5:
				var t := 0.55 + j * 0.1
				var rr := 0.03 * (1.0 - j * 0.14)
				k.blob(p, base.lerp(top, t), Vector3(rr, rr * 0.8, rr), jit(col, rng, 0.06), 2, 5)
		_:
			# dead: bent over near the top, a shrivelled black head, a dry leaf
			# (Dec 20: the stalk used to fold straight back on itself at the tip, or end in a zero-length piece when
			# unbent: its tube turned inside out there. Now it hooks over in a round arc toward its lean, then hangs.)
			var bent := rng.randf() < 0.5
			var c := jit(DEAD, rng, 0.25)
			var pts := [base, tip]
			var bend := tip
			if bent:
				var h := Vector3(dir.x, 0.0, dir.z)
				h = h.normalized() if h.length() > 0.05 else Vector3.RIGHT
				pts.append_array([tip + h * 0.011 + Vector3.UP * 0.019, tip + h * 0.033 + Vector3.UP * 0.019, tip + h * 0.044])
				bend = tip + h * 0.044 + Vector3.DOWN * 0.055
				pts.append(bend)
			k.tube(p, pts, 0.004, c, 4)
			k.blob(p, bend, Vector3(0.018, 0.024, 0.018), Color(0.08, 0.05, 0.05).lerp(Color(0.22, 0.05, 0.06), rng.randf() * 0.5), 3, 6)
			if rng.randf() < 0.4:
				k.blob(p, base.lerp(tip, 0.4) + Vector3(0.018, -0.01, 0), Vector3(0.022, 0.006, 0.012), Color(0.14, 0.1, 0.07), 2, 6)


# A zinc bucket standing at `at` (its foot), soil at its top.
static func bucket(k, at: Vector3, r: float, h: float, col: Color) -> void:
	Potting.kit_pot(k, "zinc", [[0.0, 0.0, col], [r * 0.82, 0.0], [r, h, null, true], [r - 0.006, h], [r - 0.012, h - 0.03, SOIL], [0.0, h - 0.025]], 16, at)


# White roses (heaven) or dead brambles (hell) climbing a face from the foot at u0, spreading `half` either side, up
# to `top`, 7 cm off the wall.
static func climber(k, f: Dictionary, u0: float, half: float, top: float, hv: bool, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var o: Vector3 = f["n"]
	var al: Vector3 = f["r"]
	var stem := Color(0.32, 0.36, 0.2) if hv else Color(0.14, 0.11, 0.09)
	for c in 6:
		var spread := (float(c) / 5.0 - 0.5) * 2.0 + rng.randf_range(-0.1, 0.1)
		var pts := []
		var n := 8
		for j in n:
			var t := float(j) / (n - 1)
			var uu := u0 + spread * half * sqrt(t) + 0.06 * sin(t * 7.0 + c * 1.3)
			var y := 0.04 + (top - 0.3 * absf(spread)) * t
			pts.append(P(f, uu, y, 0.07 + 0.01 * sin(t * 5.0 + c)))
		k.tube(p, pts, 0.011 if c == 1 else 0.008, stem, 5)
		for j in range(1, n):
			var a: Vector3 = pts[j - 1]
			var b: Vector3 = pts[j]
			for m in 3:
				var at := a.lerp(b, (m + 0.5) / 3.0)
				var su := (1.0 if (j + m) % 2 == 0 else -1.0) * rng.randf_range(0.03, 0.06)
				var lfp := at + al * su + o * (0.035 if hv else 0.02)
				if hv:
					k.blob(p, lfp, flat(f, Vector3(0.075, 0.055, 0.02)), jit(LEAF, rng, 0.2), 2, 5, 0.35)
				elif rng.randf() < 0.55:
					k.lathe(p, [[0.0, 0.0, stem], [0.006, 0.0], [0.0, 0.03]], 4, at + o * 0.005, Callable(), yb(al * signf(su) + Vector3.UP * 0.3))
					if rng.randf() < 0.3:
						k.blob(p, lfp, flat(f, Vector3(0.03, 0.02, 0.01)), Color(0.08, 0.06, 0.05), 3, 6, 0.4)
			if hv and j > 1 and rng.randf() < 0.55:
				var rp := b + al * rng.randf_range(-0.06, 0.06) + o * 0.042
				k.blob(p, rp, Vector3(0.036, 0.03, 0.036), jit(WHITE, rng, 0.02), 3, 6)
				k.blob(p, rp + o * 0.02, Vector3(0.015, 0.015, 0.015), Color(0.99, 0.95, 0.8), 2, 4)


# A lantern on a wall bracket (a back plate on the face at depth d0, an arm out 0.25 with a stay under it).
# tilt: the lantern leaning on a loosened arm (hell).
static func wall_lantern(k, f: Dictionary, u: float, y: float, d0: float, hv: bool, lit: bool, tilt: float) -> void:
	LK.wall(k, P(f, u, y, d0), f["n"], "holy" if hv else "hell", lit, clampf(tilt, -0.5, 0.12))


# Rubble at ground spots: bricks and half bricks, broken coping, ash lumps.
static func rubble(k, spots: Array, look: int, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	var brick: Color = [Color(0.32, 0.11, 0.08), Color(0.24, 0.19, 0.17)][look]
	var stone: Color = [Color(0.3, 0.27, 0.26), Color(0.46, 0.17, 0.12)][look]
	for i in spots.size():
		var at: Vector3 = spots[i]
		var yaw := Basis(Vector3.UP, rng.randf_range(0, TAU))
		var r := rng.randf()
		if r < 0.55:
			var half := rng.randf() < 0.4
			k.cbox(p, at + Vector3.UP * 0.033, Vector3(0.11 if half else 0.215, 0.065, 0.102), 0.012, jit(brick, rng, 0.25), yaw * Basis(Vector3.RIGHT, rng.randf_range(-0.15, 0.15)))
		elif r < 0.8:
			k.cbox(p, at + Vector3.UP * 0.04, Vector3(rng.randf_range(0.12, 0.26), 0.08, rng.randf_range(0.1, 0.18)), 0.01, jit(stone, rng, 0.2), yaw * Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2)))
		else:
			k.blob(p, at + Vector3.UP * 0.02, Vector3(rng.randf_range(0.08, 0.16), 0.035, rng.randf_range(0.06, 0.12)), Color(0.16, 0.14, 0.13), 4, 10, 0.4)


# A bird at `at` (its feet) facing dir: a dove (heaven: white) or a raven (hell). `peck`: head down to the ground.
static func bird(k, at: Vector3, dir: Vector3, hv: bool, peck := false) -> void:
	BK.bird(k, at, dir, 0.85 if hv else 1.15, not hv, {"pitch": -0.75 if peck else 0.0})


# A chain through pts: links of round bar, alternate links turned.
static func chain(k, pts: Array) -> void:
	var ir: SurfaceTool = k.st("iron")
	var all := []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 0.05))
		for j in n:
			all.append([a.lerp(b, float(j) / n), a.lerp(b, float(j + 1) / n)])
	for i in all.size():
		var a: Vector3 = all[i][0]
		var b: Vector3 = all[i][1]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.FORWARD if i % 2 == 0 else Vector3.RIGHT)
		if side.length() < 0.1:
			side = d.cross(Vector3.UP)
		k.torus(ir, (a + b) * 0.5, side.normalized(), 0.022, 0.005, RUST, 8, 4)


# Rags hanging off a roller box (along face f from u0 to u1, its foot at y, d out): n torn strips of burnt canvas.
static func rags(k, f: Dictionary, u0: float, u1: float, y: float, d: float, n: int, l0: float, l1: float, rng: RandomNumberGenerator) -> void:
	for i in n:
		var u := lerpf(u0, u1, (i + rng.randf_range(0.0, 1.0)) / n)
		var ln := rng.randf_range(l0, l1)
		for j in rng.randi_range(1, 3):
			var du := rng.randf_range(-0.18, 0.18)
			rag(k, P(f, u + du, y - rng.randf_range(0.0, 0.02), d + rng.randf_range(0.0, 0.03)), (f["n"] as Vector3) * rng.randf_range(0.04, 0.16) + (f["r"] as Vector3) * rng.randf_range(-0.1, 0.1), ln * rng.randf_range(0.5, 1.0), rng.randf_range(0.14, 0.34), _rag_col(rng), rng, f["r"])


# One rag from `top`, blown out by `out` at its foot, `ln` long, `w` wide at the top tearing to a point: a strip of
# thin boards, twisting a little.
static func rag(k, top: Vector3, out: Vector3, ln: float, w: float, col: Color, rng: RandomNumberGenerator, along: Vector3) -> void:
	var p: SurfaceTool = k.st("paint")
	var n := 5
	var prev := top
	var tw := rng.randf_range(-0.4, 0.4)
	for j in n:
		var t := float(j + 1) / n
		var nxt := top + Vector3.DOWN * ln * t + out * t * t + along * sin(t * 3.0 + tw) * 0.03
		var mid := (prev + nxt) * 0.5
		var dn := (prev - nxt).normalized()
		var ww := w * (1.0 - 0.45 * t) * rng.randf_range(0.7, 1.0)
		var ax := along.rotated(dn, tw * t).normalized()
		var bz := ax.cross(dn).normalized()
		k.cbox(p, mid, Vector3(ww, prev.distance_to(nxt) + 0.004, 0.004), 0.001, col.darkened(0.25 * t), Basis(ax, dn, bz))
		prev = nxt


# A burnt hole in the felt roof (deck at c.y): the dark void, charred joists across it, the burnt rim curled up.
static func roof_hole(k, c: Vector3, sx: float, sz: float, rng: RandomNumberGenerator) -> void:
	var p: SurfaceTool = k.st("paint")
	k.cbox(p, c + Vector3.UP * 0.004, Vector3(sx, 0.006, sz), 0.002, Color(0.012, 0.01, 0.01))
	for i in 3:
		var z := c.z - sz * 0.35 + i * sz * 0.35
		k.board(k.st("own_wood"), c + Vector3(rng.randf_range(-0.05, 0.05), 0.03, z - c.z), Vector3(sx * rng.randf_range(0.75, 1.05), 0.05, 0.07), Color(0.2, 0.15, 0.12, 0.1), Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)) * Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08)), 0.006)
	for i in 14:
		var a := TAU * i / 14.0
		var at := c + Vector3(cos(a) * sx * 0.5, 0.012, sin(a) * sz * 0.5)
		k.blob(p, at, Vector3(rng.randf_range(0.08, 0.16), 0.012, rng.randf_range(0.05, 0.1)), Color(0.04, 0.035, 0.03), 3, 8, 0.4)


# A window box hanging by one bracket (hell): tipped off the band at u, dead stalks, its soil spilled on the band.
static func hanging_box(k, f: Dictionary, u: float, y0: float, wide: float, rng: RandomNumberGenerator) -> void:
	var bas := B(f) * Basis(Vector3.BACK, -0.5)
	var pivot := P(f, u + wide * 0.4, y0 + 0.08, 0.34)
	var c := pivot + bas * Vector3(-wide * 0.42, -0.04, 0.0)
	k.board(k.st("own_wood"), c, Vector3(wide, 0.112, 0.18), Color(0.2, 0.15, 0.12, 0.5), bas, 0.006)
	var ir: SurfaceTool = k.st("iron")
	k.tube(ir, [P(f, u + wide * 0.36, y0 + 0.082, -0.01), P(f, u + wide * 0.36, y0 + 0.082, 0.24), pivot + bas * Vector3(0.0, 0.0, -0.09)], 0.007, RUST, 5)
	for i in 5:
		var b := c + bas * Vector3(-wide * 0.4 + i * wide * 0.2, 0.06, 0.0)
		var tip := b + bas * Vector3(0.02, rng.randf_range(0.15, 0.25), 0.03)
		flower(k, b, tip, "dead", rng)
	k.blob(k.st("soil"), P(f, u - 0.1, y0 + 0.016, 0.14), flat(f, Vector3(0.3, 0.012, 0.05)), SOIL, 3, 8, 0.3)


const HOLY_DOOR := [Color(0.97, 0.97, 0.95), Color(0.98, 0.96, 0.91)]

# A front door shut in its opening (the leaf's middle at u, its face at depth lz, its foot on the sill): stiles, rails,
# a lower panel, an upper light. Heaven painted, a gilt knob; hell charred, the light's glass gone but for shards.
static func shut_leaf(k, f: Dictionary, u: float, w: float, h: float, lz: float, hv: bool, paint := Color.WHITE) -> void:
	var wd: SurfaceTool = k.st("paint" if hv else "own_wood")
	var tone := func(a: float, dk: float) -> Color:
		return paint.darkened(dk) if hv else Color(0.22, 0.12, 0.09, a)
	var y0 := 0.145
	var th := 0.035
	var d := lz - th * 0.5
	for s: float in [-1.0, 1.0]:
		k.board(wd, P(f, u + s * (w * 0.5 - 0.06), y0 + h * 0.5, d), Vector3(0.12, h, th), tone.call(0.35, 0.0), B(f), 0.006)
	for e: Array in [[0.11, 0.22], [h * 0.47, 0.14], [h - 0.06, 0.12]]:
		k.board(wd, P(f, u, y0 + float(e[0]), d), Vector3(w - 0.24, float(e[1]), th), tone.call(0.3, 0.02), B(f), 0.006)
	k.board(wd, P(f, u, y0 + (0.22 + h * 0.47 - 0.07) * 0.5, d - 0.004), Vector3(w - 0.24, h * 0.47 - 0.07 - 0.22, 0.022), tone.call(0.2, 0.06), B(f), 0.004)
	if hv:
		k.blob(k.st("gilt"), P(f, u + w * 0.5 - 0.06, y0 + 1.0, lz + 0.03), Vector3(0.028, 0.028, 0.022), GOLD, 6, 12)
		return
	var gp: SurfaceTool = k.st("own_gloss")
	var gy0 := y0 + h * 0.47 + 0.07
	var gx := w * 0.5 - 0.12
	for cn: Array in [[-gx, gy0, 1.0, 1.0], [gx, gy0, -1.0, 1.0], [gx, y0 + h - 0.12, -1.0, -1.0]]:
		var a := P(f, u + float(cn[0]), cn[1], d)
		var b := a + (f["r"] as Vector3) * float(cn[2]) * 0.22
		var c := a + Vector3(0, float(cn[3]) * 0.3, 0)
		k.tri(gp, a, b, c, Color(0.08, 0.08, 0.09), f["n"])
		k.tri(gp, a, c, b, Color(0.08, 0.08, 0.09), -(f["n"] as Vector3))


# ---------------------------------------------------------------- shared: materials

static var _own := {}
static func shared_material(bucket: String) -> Material:
	if _own.has(bucket):
		return _own[bucket]
	var m: Material
	match bucket:
		"own_glass1", "own_glass2":
			m = load(TBP).glass_theme(int(bucket.right(1)))
		"own_wood":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(WOOD_SHADER)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"own_gloss":
			var l := StandardMaterial3D.new()
			l.vertex_color_use_as_albedo = true
			l.vertex_color_is_srgb = true
			l.roughness = 0.08
			l.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = l
		"own_lamp":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(1.0, 0.95, 0.84)
			l.roughness = 0.2
			l.emission_enabled = true
			l.emission = Color(1.0, 0.8, 0.52)
			l.emission_energy_multiplier = 1.5
			m = l
		"own_sick":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(0.2, 0.2, 0.1)
			l.roughness = 0.5
			l.emission_enabled = true
			l.emission = Color(0.62, 0.66, 0.2)
			l.emission_energy_multiplier = 0.32
			m = l
		_:
			m = HH._mat("paint")
	_own[bucket] = m
	return m


const WOOD_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float ch = 1.0 - COLOR.a;   // how charred
	vec2 q = UV;
	float wav = vn(vec2(q.x * 1.5, q.y * 4.0));
	float grain = 0.5 + 0.5 * sin((q.y + wav * 0.05) * 240.0);
	float fib = vn(vec2(q.x * 40.0, q.y * 300.0));
	c *= 0.75 + 0.25 * grain * (0.7 + 0.6 * fib);
	float cell = vn(q * vec2(28.0, 55.0));
	vec3 burnt = vec3(0.018, 0.016, 0.014) * (0.6 + smoothstep(0.35, 0.75, cell));
	c = mix(c, burnt, clamp(ch + (vn(q * 3.0) - 0.5) * 0.6 * ch, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.78, 0.95, ch);
}
"""


# ---------------------------------------------------------------- shared: the town surfaces themed

# The built town building (Town_body / Town_fine / Town_glass): its glass themed (town_buildings.gd glass_theme),
# its solid parts repainted from the original colours (pal: the building's own; COMMON after) and drawn with a copy
# of town_buildings.gd's SHADER: heaven clean and polished; hell soot plumes over every opening (ops: [side, u,
# half width, head, sill, weight]; side 0 front, 1 back, 2 right, 3 left), spalled bricks, raked joints, char,
# settlement cracks (cracks: [side, u0, y0, u1, y1, width]), the awning's canvas burnt away.
static func retheme(root: Node3D, hv: bool, look: int, L: String, pal: Array, ops: Array, cracks: Array, top: float, key: String) -> void:
	var TB: GDScript = load(TBP)
	var src := _originals(L)
	var mat := surface_mat(key, hv, look, ops + load("res://scripts/finish2_b12.gd").town_soot(L), cracks, top)   # (the back and side windows smoked too)
	for n in root.find_children("Town_*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var b := String(mi.name).trim_prefix("Town_")
		if b == "glass":
			mi.material_override = TB.glass_theme(1 if hv else 2)
			continue
		if src.has(b):
			var xf := Transform3D.IDENTITY
			var at: Node = mi
			while at != null and at != root:
				if at is Node3D:
					xf = (at as Node3D).transform * xf
				at = at.get_parent()
			mi.mesh = _repaint(src[b], key + ":" + b, hv, look, pal, not hv and b == "body", L + ":" + b, xf)
		mi.material_override = mat
	# the plain town buildings' solid block inside (models.gd _building_core: no slipping through a wall into the
	# hollow inside, no wedging in the recesses), which the bare model's own collision lacks (Dec 20)
	var body := root.get_node_or_null("Body")
	if body != null:
		for cs: CollisionShape3D in load("res://scripts/models.gd")._building_core("city/building_%s_withoutBase" % L, Vector3.ONE):
			body.add_child(cs)


static func _originals(L: String) -> Dictionary:
	var TB: GDScript = load(TBP)
	var cache: Dictionary = TB._meshes
	if not cache.has(L):
		var tmp := Node3D.new()
		TB._build(tmp, "city/building_%s_withoutBase" % L)
		tmp.free()
	var out := {}
	for part: Array in (TB._meshes[L] as Array)[0]:
		out[part[0]] = part[1]
	return out


const COMMON := [
	[Color(0.74, 0.72, 0.68), -1.0, [Color(0.93, 0.92, 0.89), Color(0.95, 0.88, 0.75), Color(0.3, 0.27, 0.26), Color(0.25, 0.14, 0.12)]],
	[Color(0.92, 0.91, 0.87), 0.6, [Color(0.97, 0.97, 0.95), Color(0.98, 0.96, 0.91), Color(0.15, 0.12, 0.11), Color(0.26, 0.24, 0.23)]],
	[Color(0.92, 0.91, 0.87), 0.3, [Color(0.97, 0.97, 0.95), Color(0.98, 0.96, 0.91), Color(0.28, 0.24, 0.2), Color(0.3, 0.28, 0.26)]],
	[Color(0.24, 0.28, 0.26), 0.6, [Color(0.45, 0.62, 0.82), Color(0.92, 0.86, 0.7), Color(0.14, 0.1, 0.09), Color(0.12, 0.1, 0.1)]],
	[Color(0.43, 0.45, 0.47), 0.2, [Color(0.74, 0.76, 0.78), Color(0.78, 0.74, 0.66), Color(0.2, 0.19, 0.19), Color(0.22, 0.2, 0.19)]],
	[Color(0.22, 0.22, 0.23), 0.4, [Color(0.52, 0.55, 0.6), Color(0.58, 0.54, 0.47), Color(0.1, 0.09, 0.09), Color(0.15, 0.1, 0.09)]],
	[Color(0.2, 0.2, 0.2), 0.5, [Color(0.22, 0.27, 0.34), Color(0.32, 0.27, 0.2), Color(0.1, 0.09, 0.09), Color(0.2, 0.11, 0.07)]],
	[Color(0.55, 0.42, 0.22), 0.5, [Color(0.92, 0.76, 0.42), Color(0.92, 0.76, 0.42), Color(0.3, 0.16, 0.08), Color(0.3, 0.16, 0.08)]],
	[Color(0.82, 0.8, 0.74), 0.1, [Color(0.94, 0.93, 0.9), Color(0.95, 0.9, 0.8), Color(0.3, 0.27, 0.25), Color(0.32, 0.22, 0.2)]],
	[Color(0.07, 0.07, 0.075), 0.0, [Color(0.07, 0.07, 0.075), Color(0.07, 0.07, 0.075), Color(0.03, 0.03, 0.03), Color(0.03, 0.03, 0.03)]],
]


static func _lum(c: Color) -> float:
	return maxf(c.r * 0.3 + c.g * 0.59 + c.b * 0.11, 0.004)


static func repaint_color(c: Color, pal: Array, idx: int) -> Color:
	var best: Array = []
	var bd := INF
	var lc := _lum(c)
	for list: Array in [pal, COMMON]:
		for e: Array in list:
			var md: float = e[1]
			if md >= 0.0 and absf(md - c.a) > 0.04:
				continue
			var s: Color = e[0]
			var ls := _lum(s)
			var dc := Vector3(c.r / lc - s.r / ls, c.g / lc - s.g / ls, c.b / lc - s.b / ls).length()
			var d := dc + absf(log(lc / ls)) * 0.35
			if d < bd:
				bd = d
				best = e
	if best.is_empty():
		return c
	var t: Color = (best[2] as Array)[idx]
	var r := clampf(lc / _lum(best[0]), 0.62, 1.4)
	return Color(minf(t.r * r, 1.0), minf(t.g * r, 1.0), minf(t.b * r, 1.0), c.a)


static var _repainted := {}
static func _repaint(src: ArrayMesh, key: String, hv: bool, look: int, pal: Array, drop_canvas: bool, part := "", xf := Transform3D.IDENTITY) -> ArrayMesh:
	var ck := "%s:%s:%d" % [key, hv, look]
	if _repainted.has(ck):
		return _repainted[ck]
	var idx := (0 if hv else 2) + look
	var a := src.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var u1: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var memo := {}
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var oc := PackedColorArray()
	var o1 := PackedVector2Array()
	var o2 := PackedVector2Array()
	var inv := xf.affine_inverse()
	var lob: Array = LOBBY.get(part, [])
	var awn: Array = AWNING.get(part, [])
	var unders := []
	for t in range(0, vs.size(), 3):
		var canvas := absf(cs[t].a - 0.3) < 0.04 and absf(cs[t + 1].a - 0.3) < 0.04 and absf(cs[t + 2].a - 0.3) < 0.04
		if drop_canvas and canvas:
			continue
		if canvas and not awn.is_empty():
			var n := (xf.basis * ns[t]).normalized()
			if n.y < -0.8 and n.z < -0.2:
				unders.append(ov.size())
		for i in range(t, t + 3):
			var c: Color = cs[i]
			if not memo.has(c):
				memo[c] = repaint_color(c, pal, idx)
			var v := vs[i]
			if not lob.is_empty():
				var w := xf * v
				if absf(w.z - LOBBY_Z) < 0.001 and w.y > 0.14 and w.x > float(lob[0]) - 0.001 and w.x < float(lob[1]) + 0.001:
					v = inv * Vector3(w.x, w.y, LOBBY_BACK)
			ov.append(v)
			on.append(ns[i])
			oc.append(memo[c])
			o1.append(u1[i])
			o2.append(u2[i])
	var fill := []
	for p: Vector3 in SHUT.get(part, []):
		fill.append(inv * p)
	var caps := _caps(ov, on, fill, 0.06 / xf.basis.get_scale().x)
	if not unders.is_empty():
		caps.append_array(_awning_rim(ov, on, unders, xf, awn))
	for cap: Array in caps:
		for j in 3:
			var i: int = cap[0][j]
			ov.append(ov[i] if cap.size() < 3 else (cap[2] as PackedVector3Array)[j])
			on.append(cap[1])
			oc.append(oc[i])
			o1.append(o1[i])
			o2.append(o2[i])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ov
	arr[Mesh.ARRAY_NORMAL] = on
	arr[Mesh.ARRAY_COLOR] = oc
	arr[Mesh.ARRAY_TEX_UV] = o1
	arr[Mesh.ARRAY_TEX_UV2] = o2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_repainted[ck] = out
	return out


# Open rims of the base models that these bare buildings let a camera see from outside (Dec 20 see-through check):
# the keystone over C's front door, whose open back hangs below the door head. Each open edge loop of that part whose
# middle (edges weighted by length, as tests/test_faces.gd finds it) lies within 6 cm of a point here (building
# space, before hell's slump) is closed flat, facing away from the part. "letter:part" -> points.
const SHUT := {
	"C:body": [Vector3(-1.80, 2.44, 2.70)],
}

# A's awning is two sheets of canvas 4 mm apart, open at the wall and at its ends (you looked up through the slit):
# a 4 mm strip closes them there ("letter:part" -> [the gap, the wall edge's z, the ends' |x|]; the front is the
# valance's).
const AWNING := {"A:body": [0.004, 2.422, 2.64]}


# The strip from the awning's underside (triangles `unders`) up to its top sheet along the wall edge and the ends:
# caps as _caps gives them, with their own corners as a third entry.
static func _awning_rim(vs: PackedVector3Array, ns: PackedVector3Array, unders: Array, xf: Transform3D, awn: Array) -> Array:
	var inv := xf.affine_inverse()
	var key := func(v: Vector3) -> Vector3i:
		return Vector3i(((xf * v) * 10000.0).round())
	var cnt := {}
	for t: int in unders:
		for e in 3:
			var a: Vector3i = key.call(vs[t + e])
			var b: Vector3i = key.call(vs[t + (e + 1) % 3])
			var k := [a, b] if a < b else [b, a]
			cnt[k] = int(cnt.get(k, 0)) + 1
	var out := []
	for t: int in unders:
		var g := (vs[t + 1] - vs[t]).cross(vs[t + 2] - vs[t])
		var sgn := 1.0 if g.dot(ns[t]) > 0.0 else -1.0
		for e in 3:
			var ia := t + e
			var ib := t + (e + 1) % 3
			var a: Vector3i = key.call(vs[ia])
			var b: Vector3i = key.call(vs[ib])
			if cnt[[a, b] if a < b else [b, a]] != 1:
				continue
			var wa := xf * vs[ia]
			var wb := xf * vs[ib]
			var wall := absf(wa.z - float(awn[1])) < 0.002 and absf(wb.z - float(awn[1])) < 0.002
			var ends := absf(absf(wa.x) - float(awn[2])) < 0.002 and absf(absf(wb.x) - float(awn[2])) < 0.002
			if not (wall or ends):
				continue
			var a2 := inv * (wa + Vector3.UP * float(awn[0]))
			var b2 := inv * (wb + Vector3.UP * float(awn[0]))
			# (the strip runs the rim edge backwards, b -> a, then up)
			for tri: Array in [[ib, ia, ia, vs[ib], vs[ia], a2], [ib, ia, ib, vs[ib], a2, b2]]:
				var p := PackedVector3Array([tri[3], tri[4], tri[5]])
				var fn := (p[1] - p[0]).cross(p[2] - p[0]) * sgn
				out.append([PackedInt32Array([tri[0], tri[1], tri[2]]), fn.normalized(), p])
	return out

# The shop door's lobby lining stops at 2.10, its dark door panel at 2.055: through the slot between them (and past
# the pane and leaf the pair files hang there) you looked into the hollow inside. The lining's back corners are moved
# onto the panel, so it closes on it ("letter:part" -> the lobby's x range).
const LOBBY := {"A:body": [-2.32, -1.28], "E:body": [-0.52, 0.52]}
const LOBBY_Z := 2.1
const LOBBY_BACK := 2.055


# The caps for `fill` (mesh space, within `tol`): [[3 vertex indices whose corners, colours and UVs it takes], normal].
static func _caps(vs: PackedVector3Array, ns: PackedVector3Array, fill: Array, tol: float) -> Array:
	var out := []
	if fill.is_empty():
		return out
	var w := tol / 120.0   # (0.5 mm)
	var vid := PackedInt32Array()
	vid.resize(vs.size())
	var ids := {}
	for i in vs.size():
		var q := Vector3i((vs[i] / w).round())
		if not ids.has(q):
			ids[q] = ids.size()
		vid[i] = ids[q]
	var und := {}
	var dir := {}
	for t in range(0, vs.size(), 3):
		for e in 3:
			var i0 := t + e
			var a := vid[i0]
			var b := vid[t + (e + 1) % 3]
			if a == b:
				continue
			var k := Vector2i(mini(a, b), maxi(a, b))
			und[k] = int(und.get(k, 0)) + 1
			dir[Vector2i(a, b)] = [i0, t]
	var nxt := {}   # the rim: welded corner -> [the next, its vertex index, its triangle]
	for d: Vector2i in dir:
		if und[Vector2i(mini(d.x, d.y), maxi(d.x, d.y))] == 1:
			nxt[d.x] = [d.y] + (dir[d] as Array)
	var seen := {}
	for s: int in nxt:
		if seen.has(s):
			continue
		var loop := []
		var t0 := -1
		var a := s
		while not seen.has(a) and nxt.has(a):
			seen[a] = true
			var e: Array = nxt[a]
			loop.append(e[1])
			t0 = e[2]
			a = e[0]
		if a != s or loop.size() < 3:
			continue
		var mid := Vector3.ZERO
		var wsum := 0.0
		for j in loop.size():
			var p0: Vector3 = vs[loop[j]]
			var p1: Vector3 = vs[loop[(j + 1) % loop.size()]]
			mid += (p0 + p1) * 0.5 * p0.distance_to(p1)
			wsum += p0.distance_to(p1)
		mid /= maxf(wsum, 0.000001)
		var near := false
		for p: Vector3 in fill:
			near = near or p.distance_to(mid) < tol
		if not near:
			continue
		# the cap runs round the rim backwards: laid flat on the rim's plane and cut into triangles
		var nrm := Vector3.ZERO
		for j in loop.size():
			var p0: Vector3 = vs[loop[j]]
			var p1: Vector3 = vs[loop[(j + 1) % loop.size()]]
			nrm += Vector3((p0.y - p1.y) * (p0.z + p1.z), (p0.z - p1.z) * (p0.x + p1.x), (p0.x - p1.x) * (p0.y + p1.y))
		nrm = nrm.normalized()
		var ax := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
		var ay := nrm.cross(ax)
		var rev := loop.duplicate()
		rev.reverse()
		var poly := PackedVector2Array()
		var area := 0.0
		for i: int in rev:
			poly.append(Vector2(vs[i].dot(ax), vs[i].dot(ay)))
		for j in poly.size():
			area += poly[j].cross(poly[(j + 1) % poly.size()])
		var tris := Geometry2D.triangulate_polygon(poly)
		# (which way this mesh's winding faces: from the rim's own triangle and its normals)
		var g := (vs[t0 + 1] - vs[t0]).cross(vs[t0 + 2] - vs[t0])
		var sgn := 1.0 if g.dot(ns[t0] + ns[t0 + 1] + ns[t0 + 2]) > 0.0 else -1.0
		for j in range(0, tris.size(), 3):
			var A := tris[j]
			var B := tris[j + 1]
			var C := tris[j + 2]
			if ((poly[B] - poly[A]).cross(poly[C] - poly[A]) > 0.0) != (area > 0.0):
				var sw := B
				B = C
				C = sw
			var ia: int = rev[A]
			var ib: int = rev[B]
			var ic: int = rev[C]
			var fn := (vs[ib] - vs[ia]).cross(vs[ic] - vs[ia]) * sgn
			if fn.length() > 0.0:
				out.append([PackedInt32Array([ia, ib, ic]), fn.normalized()])
	return out


static var _surf := {}
static func surface_mat(key: String, hv: bool, look: int, ops: Array, cracks: Array, top: float) -> ShaderMaterial:
	var ck := "%s:%s:%d" % [key, hv, look]
	if _surf.has(ck):
		return _surf[ck]
	var sk := "sh:" + key
	if not _surf.has(sk):
		var code: String = (load(TBP) as GDScript).SHADER
		code = _rep(code, "uniform float clean = 0.0;", "uniform float clean = 0.0;\nuniform float hellf = 0.0;\nuniform float polish = 0.0;\nuniform float top_y = 7.0;")
		code = _rep(code, "void vertex() {", DECAY_LIB + _gen(ops, cracks) + "\nvoid vertex() {")
		code = _rep(code, "float peel = smoothstep(0.71, 0.75, fb(", "float peel = (1.0 - 0.6 * hellf) * smoothstep(0.71, 0.75, fb(")
		code = _rep(code, "\t\t// stepped cracks along the joints", SPALL + "\t\t// stepped cracks along the joints")
		code = _rep(code, "dirty * step(0.35, fract(seed * 7.13));", "dirty * max(step(0.35, fract(seed * 7.13)), hellf);")
		code = _rep(code, "\tALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));", DECAY + "\tALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));")
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_surf[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _surf[sk]
	m.set_shader_parameter("clean", 1.0 if hv else 0.0)
	m.set_shader_parameter("polish", 1.0 if hv else 0.0)
	m.set_shader_parameter("hellf", 0.0 if hv else 1.0)
	m.set_shader_parameter("top_y", top)
	_surf[ck] = m
	return m


static func _rep(code: String, find: String, with: String) -> String:
	if code.find(find) < 0:
		push_error("town_a: the town shader has changed (no '%s')" % find.strip_edges())
		return code
	return code.replace(find, with)


static func _gen(ops: Array, cracks: Array) -> String:
	var s := "float soot_ops(int sd, float u, float y, float nz) {\n\tfloat s = 0.0;\n"
	for o: Array in ops:
		s += "\ts = max(s, plume(sd, u, y, nz, vec4(%.1f, %.3f, %.3f, %.3f), vec2(%.3f, %.3f)));\n" % [o[0], o[1], o[2], o[3], o[4], o[5]]
	s += "\treturn s;\n}\nfloat crack_ops(int sd, vec2 q, float px) {\n\tfloat r = 0.0;\n"
	for c: Array in cracks:
		s += "\tif (sd == %d) r = max(r, crack1(q, vec4(%.3f, %.3f, %.3f, %.3f), %.4f, px));\n" % [c[0], c[1], c[2], c[3], c[4], c[5]]
	return s + "\treturn r;\n}\n"


const DECAY_LIB := """
int side_of(vec3 n) {
	if (n.z > 0.7) return 0;
	if (n.z < -0.7) return 1;
	if (n.x > 0.7) return 2;
	if (n.x < -0.7) return 3;
	return -1;
}
// soot from one opening (a: side, u, half width, head; b: sill, weight): a plume rising and spreading from its head,
// a smudge up its jambs
float plume(int sd, float u, float y, float nz, vec4 a, vec2 b) {
	if (int(a.x + 0.5) != sd) return 0.0;
	float dx = abs(u - a.y);
	float dy = y - a.w;
	float spread = a.z * 0.9 + max(dy, 0.0) * 0.42 + (nz - 0.5) * 0.4;
	float pl = (1.0 - smoothstep(spread * 0.4, spread, dx)) * smoothstep(-0.25, 0.03, dy) * exp(-max(dy, 0.0) / (1.2 * b.y + 0.3));
	float jb = (1.0 - smoothstep(a.z, a.z + 0.14 + 0.12 * nz, dx)) * step(b.x - 0.05, y) * step(y, a.w + 0.05) * 0.45;
	return (pl + jb) * min(b.y, 1.0) * (0.72 + 0.45 * nz);
}
// a settlement crack from c.xy to c.zw on its face: jagged, widest in its middle
float crack1(vec2 q, vec4 c, float w, float px) {
	vec2 ab = c.zw - c.xy;
	float L = length(ab);
	vec2 dir = ab / L;
	vec2 nr = vec2(-dir.y, dir.x);
	float t = dot(q - c.xy, dir);
	if (t < 0.0 || t > L) return 0.0;
	float tt = t / L;
	float env = sin(3.14159 * tt);
	float off = ((vn(vec2(t * 3.1, c.x * 7.0)) - 0.5) * 0.36 + (vn(vec2(t * 13.0, c.y * 3.0)) - 0.5) * 0.09) * env;
	float d = abs(dot(q - c.xy, nr) - off);
	float wid = w * (0.2 + 0.8 * env);
	return 1.0 - smoothstep(wid, wid + px * 1.5 + 0.0015, d);
}
"""

const SPALL := """		if (polish > 0.5 && !painted) {
			// kept brick: an even colour, each brick a breath off its neighbours, a light mortar
			vec3 even = COLOR.rgb * (0.95 + 0.07 * r1);
			col = mix(mix(even, COLOR.rgb * 0.85, joint * 0.9), col, 0.2);
		}
		if (hellf > 0.5) {
			// spalled bricks (their faces blown off by frost and fire, the clay showing, pitted), raked-out joints
			float sp = step(0.925, h21(id * 1.37 + vec2(seed, 7.7))) * smoothstep(0.3, 0.55, fb(q * 0.5 + 23.0));
			float pit = vn(q * 90.0);
			vec3 clay = vec3(0.5, 0.24, 0.16) * (0.6 + 0.6 * pit);
			col = mix(col, clay, sp * (1.0 - joint) * 0.85);
			height -= sp * (1.0 - joint) * (0.008 + 0.004 * pit);
			col *= 1.0 - joint * 0.5;
			height -= joint * 0.003;
		}
"""

const DECAY := """	if (hellf > 0.5) {
		int hsd = top ? -1 : side_of(ln);
		float hu = q.x;
		float hy = lp.y;
		float hnz = vn(vec2(hu, hy) * 2.3 + 5.0) * 0.6 + vn(vec2(hu, hy) * 7.0) * 0.4;
		float hs = hsd >= 0 ? soot_ops(hsd, hu, hy, hnz) : 0.0;
		hs = max(hs, smoothstep(top_y - 1.5, top_y - 0.15, hy) * (0.3 + 0.45 * smoothstep(0.3, 0.7, vn(vec2(hu * 2.5, hy * 0.3)))));
		hs = max(hs, (1.0 - smoothstep(0.0, 0.9, hy + (hnz - 0.5) * 0.5)) * 0.6);
		hs = max(hs, smoothstep(0.6, 0.9, vn(vec2(hu * 4.0, hy * 0.35) + 3.0)) * 0.22 * (1.0 - an.y));
		// (weather, each wall its own: one blot of noise used to land on the same spot of every wall)
		hs = max(hs, smoothstep(0.55, 0.85, fb(q * vec2(1.1, 0.28) + 61.0 + seed + float(hsd) * 23.7)) * 0.45);
		float hc = hsd >= 0 ? crack_ops(hsd, q, px) : 0.0;
		col = mix(col, vec3(0.03, 0.026, 0.024) * (0.8 + 0.4 * vn(q * 40.0)), clamp(hs, 0.0, 1.0) * 0.88);
		col = mix(col, vec3(0.008), hc);
		height -= hc * 0.012;
		rough = mix(rough, 0.97, clamp(hs, 0.0, 1.0));
		spec *= 1.0 - 0.6 * clamp(hs, 0.0, 1.0);
	}
	if (polish > 0.5) {
		rough = (mode == 6 || mode == 5) ? 0.3 : rough * 0.82;
		spec = max(spec, 0.5);
	}
"""
