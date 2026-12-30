# The Brimstone Forge (hollow_buildings.gd kind "forge"; Ted, Dec 13: more holy and unholy buildings for map-making,
# "Stuff that fits the existing styles of current-day or medieval"). Hell's blacksmith: a walk-in, open-fronted forge
# hall in the medieval village's dress (refined_village_a.gd's stone, slate and kit), 11 x 8 m under a slate roof
# (ridge along x), with a kerbed brimstone yard on its right, 13.8 m in all.
#
#   the hall    black basalt walls on three sides, the front open in three bays between dressed piers and two posts
#               under a great banded lintel; iron trusses (tie beam, king post, principal rafters) under the roof
#   the hearth  against the back wall: a dressed hearth between two cheeks, a mantel, a tapering stone hood and a tall
#               stack through the roof; two horns grow out of the hood (looks 0, 1); a fire of real coals on it
#               (Smithy.coal_bed: the village smithy's coal shader) with slow flame cards over it (FIRE_SHADER)
#   the bellows the smithy's great bellows (Smithy.bellows, its wooden stand and rocker post left out) hung on four
#               chains from an iron beam out of the hood, its rocker arm iron, hung from the same beam
#   the anvil   on a dressed block with a skull carved on its front (a halo in the holy looks)
#   the trough  the smithy's dressed-stone quench trough (Smithy.trough) holding a dim crust of lava (LAVA_SHADER;
#               holy water in the holy looks)
#   racks       bare iron tool racks on both side walls (bars, brackets, hooks: the tools are props)
#   the yard    a basalt kerb round two heaps of brimstone and a few big lumps (Smithy.coal_heap, tinted sulphur)
#   a bunker    of cold coal left of the hearth (Smithy.coal_heap)
#
# Looks: 0 black basalt, bone horns, sulphur yard; 1 red hellstone, black horns; 2 "celestial smithy": white stone,
# sky-blue slates, gold, a sun disc on the hood, a sun-fire (gold flames) and holy water; 3 the same in dawn sandstone.
# No doors and no windows (open-fronted; nothing to escape through: open_windows() is empty).
# Flicker safety: every fire, ember and lava glow is under the glow threshold (at most 0.88 as seen) and moves slower
# than ~0.6 Hz (the flames' noise drifts, their height breathes once in ~12 s, the lava's crust once in ~14 s); no
# light flickers. Bld draws the floor and the iron (or oak) trusses; dress() everything else (looks-only, no_collide).
extends RefCounted

const RV = preload("res://scripts/refined_village_a.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const Smithy = preload("res://scripts/village_smithy.gd")
const K = preload("res://scripts/house_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const F2 = preload("res://scripts/finish2_b11.gd")   # (the anvil, the hearth's lining, the horns, the charred timbers)

const HCX := -1.1            # the hall's middle (x); the yard is on its right
const HW := 5.5
const HD := 4.0
const T := 0.5               # the walls' thickness
const HX0 := HCX - HW        # the hall's left outer face
const HX1 := HCX + HW        # its right outer face (the yard starts here)
const YX1 := 6.9             # the yard kerb's outer face
const FY := 0.15             # the floor
const OH := 0.45             # the roof's overhang at the eaves
const YE := 4.1              # the roof's top at its eaves' edge
const YR := 7.25             # ...and at the ridge
const RTH := 0.12            # the roof's thickness
const LY0 := 3.65            # the lintel's underside (the bays' clear height above the floor: 3.5 m)
const PIER := 0.9            # the front corner piers (x and z)
const POSTS := [-1.6, 1.6]   # the front posts' middles (hall x); bays 2.75 / 2.7 / 2.75 m clear
const POST_W := 0.5
const HEARTH := [1.6, -3.5, -1.85]   # hall x half width, z back, z front
const HEARTH_TOP := 0.9
const HOOD_Y0 := 2.1
const HOOD_Y1 := 4.4
const STACK_TOP := 8.0
const ANVIL := Vector3(HCX + 0.1, FY, -0.45)
const TROUGH := Vector3(HCX + 2.75, FY, -0.2)
const BELLOWS := Vector3(HCX + 1.95, FY + 0.7, -2.75)   # the nose's front, the bottom board's top
const BEAM_Y := 2.9
const BUNKER := [HCX - 3.25, HCX - 1.75, -3.5, -2.35]
const TRUSS_X := [HCX - 3.3, HCX + 3.3]
const LOOKS := ["Brimstone Forge (basalt)", "Brimstone Forge (red hellstone)", "Celestial Smithy (white stone)", "Celestial Smithy (dawn sandstone)"]


static func looks() -> Array:
	return LOOKS


# The look's colours. "yard" tints the coal-heap kit's black lumps (0.085) to brimstone or sunstone.
static func pal(look: int) -> Dictionary:
	match look:
		1:
			return {"stone": Color(0.33, 0.15, 0.11), "dress": Color(0.4, 0.2, 0.15), "roof": Color(0.22, 0.13, 0.11), "floor": Color(0.3, 0.2, 0.17),
				"horn": Color(0.11, 0.095, 0.09), "horn_tip": Color(0.5, 0.15, 0.09), "horn_burnt": 0.0, "deco": "iron", "deco_col": Color(0.14, 0.12, 0.11), "yard": Color(6.0, 4.6, 1.2), "holy": false,
				"truss": Color(0.15, 0.13, 0.12), "fire": Color(1.0, 0.5, 0.22), "fill": Color(1.0, 0.76, 0.58)}
		2:
			return {"stone": Color(0.87, 0.85, 0.81), "dress": Color(0.93, 0.91, 0.86), "roof": Color(0.55, 0.67, 0.83), "floor": Color(0.84, 0.82, 0.78),
				"horn": Color(0.9, 0.75, 0.35), "horn_tip": Color(0.9, 0.75, 0.35), "deco": "gold", "deco_col": Color(0.92, 0.74, 0.32), "yard": Color(9.0, 8.2, 5.4), "holy": true,
				"truss": Color(0.78, 0.66, 0.5), "fire": Color(1.0, 0.82, 0.52), "fill": Color(1.0, 0.95, 0.86)}
		3:
			return {"stone": Color(0.83, 0.73, 0.58), "dress": Color(0.9, 0.82, 0.68), "roof": Color(0.72, 0.5, 0.42), "floor": Color(0.8, 0.72, 0.6),
				"horn": Color(0.9, 0.75, 0.35), "horn_tip": Color(0.9, 0.75, 0.35), "deco": "gold", "deco_col": Color(0.92, 0.74, 0.32), "yard": Color(9.0, 7.6, 4.8), "holy": true,
				"truss": Color(0.7, 0.55, 0.4), "fire": Color(1.0, 0.8, 0.5), "fill": Color(1.0, 0.92, 0.8)}
	return {"stone": Color(0.155, 0.148, 0.146), "dress": Color(0.22, 0.21, 0.2), "roof": Color(0.19, 0.19, 0.22), "floor": Color(0.29, 0.27, 0.26),
		"horn": Color(0.76, 0.69, 0.53), "horn_tip": Color(0.1, 0.085, 0.08), "horn_burnt": 1.0, "deco": "iron", "deco_col": Color(0.13, 0.125, 0.12), "yard": Color(5.8, 4.8, 1.3), "holy": false,
		"truss": Color(0.14, 0.13, 0.13), "fire": Color(1.0, 0.5, 0.22), "fill": Color(1.0, 0.78, 0.6)}


# ---------------------------------------------------------------- the roof's line

static func _slope() -> float:
	return (YR - YE) / (HD + OH - 0.01)


# The roof's top surface at z (RV._gable_roof's planes), and its underside straight below.
static func roof_top(z: float) -> float:
	return YE + (YR - YE) * (HD + OH - absf(z)) / (HD + OH - 0.01)


static func roof_under(z: float) -> float:
	return roof_top(z) - RTH * sqrt(1.0 + _slope() * _slope())


# The walls' tops: 2 cm up into the roof where it meets their outer faces.
static func eave() -> float:
	return roof_under(HD) + 0.02


static func _gable_apex() -> float:
	return roof_under(0.01) + 0.02


# The hood's outer front face's z at height y, and its sides' outer x (from the hall's middle).
static func _hood_z(y: float) -> float:
	return -1.95 - (y - HOOD_Y0) / (HOOD_Y1 - HOOD_Y0) * 0.65


static func _hood_x(y: float) -> float:
	return 1.55 - (y - HOOD_Y0) / (HOOD_Y1 - HOOD_Y0) * 0.8


# ---------------------------------------------------------------- build(): what you walk on and bump into

static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	var e := eave()
	# the floor: hall and yard on one basalt (marble) slab, a step at the front (drawn: it also gives the kind's size)
	b.ab(HB.FLAG, Vector3(HX0 - 0.12, 0.0, -HD - 0.12), Vector3(YX1, FY, HD + 0.4), pl["floor"])
	# the walls, piers, posts and lintel (drawn in dress())
	b.solid(Vector3(HX0, FY, -HD), Vector3(HX1, e, -HD + T))
	b.solid(Vector3(HX0, FY, -HD + T), Vector3(HX0 + T, e, HD - PIER))
	b.solid(Vector3(HX1 - T, FY, -HD + T), Vector3(HX1, e, HD - PIER))
	b.solid(Vector3(HX0 - 0.08, FY, HD - PIER), Vector3(HX0 + PIER, e, HD + 0.08))
	b.solid(Vector3(HX1 - PIER, FY, HD - PIER), Vector3(HX1 + 0.08, e, HD + 0.08))
	for px: float in POSTS:
		b.solid(Vector3(HCX + px - POST_W * 0.5, FY, HD - 0.5), Vector3(HCX + px + POST_W * 0.5, LY0, HD))
	b.solid(Vector3(HX0 + PIER, LY0, HD - 0.55), Vector3(HX1 - PIER, e, HD + 0.04))
	var ap := _gable_apex()
	for x: float in [HX0, HX1]:
		var xi := x + (T if x < HCX else -T)
		_hull(b, [Vector3(x, e, -HD), Vector3(x, e, HD), Vector3(x, ap, 0), Vector3(xi, e, -HD), Vector3(xi, e, HD), Vector3(xi, ap, 0)])
	# the roof: a slab each side (you can stand on it)
	for s: float in [-1.0, 1.0]:
		var pts := []
		for x: float in [HX0 - 0.3, HX1 + 0.3]:
			for z: float in [(HD + OH) * s, 0.01 * s]:
				pts.append(Vector3(x, roof_top(z), z))
				pts.append(Vector3(x, roof_under(z), z))
		_hull(b, pts)
	# the hearth, its cheeks, the mantel, the hood and the stack
	var hx: float = HEARTH[0]
	var hz0: float = HEARTH[1]
	var hz1: float = HEARTH[2]
	b.solid(Vector3(HCX - hx, FY, hz0), Vector3(HCX + hx, HEARTH_TOP, hz1))
	for s: float in [-1.0, 1.0]:
		b.solid(Vector3(HCX + s * 1.3, HEARTH_TOP, hz0), Vector3(HCX + s * hx, 1.85, hz1))
	b.solid(Vector3(HCX - 1.68, 1.85, hz1 - 0.1), Vector3(HCX + 1.68, 2.18, hz1 + 0.08))
	var hood := []
	for y: float in [HOOD_Y0, HOOD_Y1]:
		for s: float in [-1.0, 1.0]:
			hood.append(Vector3(HCX + s * _hood_x(y), y, _hood_z(y)))
			hood.append(Vector3(HCX + s * _hood_x(y), y, -3.55))
	_hull(b, hood)
	b.solid(Vector3(HCX - 0.82, HOOD_Y1 - 0.1, -3.6), Vector3(HCX + 0.82, STACK_TOP + 0.4, -2.52))
	# the coal bunker's walls
	b.solid(Vector3(BUNKER[0], FY, BUNKER[3] - 0.1), Vector3(BUNKER[1], FY + 0.42, BUNKER[3]))
	for x: float in [BUNKER[0], BUNKER[1] - 0.1]:
		b.solid(Vector3(x, FY, BUNKER[2]), Vector3(x + 0.1, FY + 0.45, BUNKER[3] - 0.1))
	# the anvil on its block, the trough (solid to its rim: nobody wades in lava), the bellows
	b.solid(Vector3(ANVIL.x - 0.36, FY, ANVIL.z - 0.3), Vector3(ANVIL.x + 0.36, FY + 0.55, ANVIL.z + 0.3))
	b.solid(Vector3(ANVIL.x - 0.19, FY + 0.55, ANVIL.z - 0.15), Vector3(ANVIL.x + 0.19, FY + 0.87, ANVIL.z + 0.15))
	b.solid(Vector3(ANVIL.x - 0.29, FY + 0.87, ANVIL.z - 0.11), Vector3(ANVIL.x + 0.6, FY + 1.01, ANVIL.z + 0.11))
	b.solid(Vector3(TROUGH.x - 0.78, FY, TROUGH.z - 0.34), Vector3(TROUGH.x + 0.78, FY + 0.6, TROUGH.z + 0.34))
	b.solid(Vector3(BELLOWS.x, BELLOWS.y - 0.06, BELLOWS.z - 0.34), Vector3(BELLOWS.x + 1.15, BELLOWS.y + 0.3, BELLOWS.z + 0.34))
	# the trusses and the bellows' beam, solid (props hide up there): oak in the holy looks, drawn here; charred in the others (_fine)
	var tm: int = HB.TIMBER if pl["holy"] else -1
	var tc: Color = pl["truss"]
	for x: float in TRUSS_X:
		_bar(b, tm, Vector3(x - 0.1, e - 0.02, -HD + T - 0.1), Vector3(x + 0.1, e + 0.18, HD - 0.45), tc)
		_bar(b, tm, Vector3(x - 0.08, e + 0.18, -0.2), Vector3(x + 0.08, roof_under(0.2) - 0.02, 0.2), tc)
		for r: Array in _rafters(x):
			if tm < 0:
				b.cbox(r[0], r[1], r[2])
			else:
				b.box(tm, r[0], r[1], tc, true, r[2])
	var bb := _bellows_beam()
	_bar(b, tm, bb[0], bb[1], tc)
	# the racks' bars (thin, but solid: things hang and stand on them)
	for r: Array in _racks():
		b.solid(Vector3(r[0] - 0.02, float(r[3]) - 0.02, r[1]), Vector3(r[0] + 0.02, float(r[3]) + 0.02, r[2]))
	# the yard: its kerbs, the brimstone heaps (a hull you can climb)
	b.solid(Vector3(HX1 - 0.05, FY, -HD + 0.03), Vector3(YX1 - 0.35, FY + 0.58, -HD + 0.38))
	b.solid(Vector3(YX1 - 0.35, FY, -HD + 0.03), Vector3(YX1, FY + 0.58, HD - 0.3))
	for h: Array in _heaps():
		_hull(b, _heap_pts(h))


# A bar between two corners: looks-only and a box to bump into (the builder's timber, any material).
static func _bar(b, m: int, p0: Vector3, p1: Vector3, col: Color) -> void:
	if m >= 0:   # (under 0: drawn elsewhere)
		b.ab(m, p0, p1, col, false)
	b.solid(p0, p1)


# A truss's two rafters: [middle, size, basis].
static func _rafters(x: float) -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		# (the rafters stop inside the king post: their square-cut tops crossed over the ridge and shared a plane)
		var lo := Vector3(x, roof_under(3.55), 3.55 * s)
		var hi := Vector3(x, roof_under(0.2), 0.2 * s)
		var along := (hi - lo).normalized()
		var a := -absf(along.z)
		var down := Vector3(0, a, -a * along.y / along.z).normalized()   # (square to the roof, pointing down)
		out.append([(lo + hi) * 0.5 + down * 0.12, Vector3(0.12, 0.2, lo.distance_to(hi)), _rafter_basis(along, down)])
	return out


static func _bellows_beam() -> Array:
	return [Vector3(HCX + 1.2, BEAM_Y - 0.08, BELLOWS.z - 0.06), Vector3(HX1 - T + 0.05, BEAM_Y + 0.08, BELLOWS.z + 0.06)]


static func _rafter_basis(along: Vector3, down: Vector3) -> Basis:
	var y := -down
	var x := y.cross(along).normalized()
	return Basis(x, y, along)


static func _hull(b, pts: Array) -> void:
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts)
	b.shapes.append([sh, Transform3D()])


# The racks: [x, z from, z to, bar height, which wall (-1 left, 1 right)]
static func _racks() -> Array:
	var xl := HX0 + T + 0.11
	var xr := HX1 - T - 0.11
	return [[xl, -2.3, 0.9, 1.3, -1.0], [xl, -2.3, 0.9, 1.85, -1.0], [xr, 0.6, 2.5, 1.3, 1.0], [xr, 0.6, 2.5, 1.85, 1.0]]


# The brimstone heaps: [middle, w, d, h, lumps]
static func _heaps() -> Array:
	return [[Vector3(5.48, FY, -2.45), 1.9, 2.0, 0.75, 70], [Vector3(5.5, FY, 0.95), 1.4, 1.3, 0.45, 40]]


# Smithy.coal_heap's mound, sampled (for its hull).
static func _heap_pts(h: Array) -> Array:
	var c: Vector3 = h[0]
	var w: float = h[1]
	var d: float = h[2]
	var ht: float = h[3]
	var out := []
	for i in 7:
		for j in 7:
			var u := float(i) / 6.0 * 2.0 - 1.0
			var v := float(j) / 6.0 * 2.0 - 1.0
			var ee := clampf(1.0 - maxf(absf(u), absf(v)), 0.0, 1.0)
			out.append(c + Vector3(u * w * 0.5, ht * (1.0 - pow(1.0 - ee, 2.0)) * (1.0 - 0.35 * absf(u)) * 0.92, v * d * 0.5))
	return out


# No windows: open-fronted.
static func open_windows(_look: int) -> Array:
	return []


# ---------------------------------------------------------------- dress(): the look

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var pl := pal(look)
	if not _cache.has(look):
		var kv := {}
		var ku := {}
		var rng := RandomNumberGenerator.new()
		rng.seed = 6613
		_shell(kv, pl)
		_hearth(kv, ku, pl, rng)
		_bellows(kv, pl, rng)
		_anvil(kv, pl)
		_trough(kv, pl)
		_rack_parts(kv)
		_bunker(kv, pl, rng)
		_yard(kv, pl, rng)
		var fire: ArrayMesh = (ku["fb_fire"] as SurfaceTool).commit()
		_cache[look] = [RV._finish(kv), fire, F2.mesh(_fine(pl))]
	var made: Array = _cache[look]
	for e: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = "Forge" + str(e[0]).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(e[0]) if e[0] != "stone" else stone_material(pl["holy"])
		mi.set_meta("no_collide", true)
		if e[0] in ["gold", "coal", "fb_lava", "fb_holy"]:
			mi.set_meta("no_grime", true)
		root.add_child(mi)
	root.add_child(F2.node(made[2], "ForgeFine"))
	var fm := MeshInstance3D.new()
	fm.name = "ForgeFire"
	fm.mesh = made[1]
	fm.material_override = FlameFX.material("gold" if pl["holy"] else "hell")
	FlameFX.dress(fm)
	root.add_child(fm)
	# steady lights (never a flicker): the fire, a fill over the floor, the trough
	K.light(root, Vector3(HCX, 1.5, -2.0), pl["fire"], 1.2, 7.0)
	K.light(root, Vector3(HCX, 3.2, 1.3), pl["fill"], 0.45, 8.0)
	K.light(root, TROUGH + Vector3(0, 0.95, 0), Color(1.0, 0.4, 0.14) if not pl["holy"] else Color(0.85, 0.92, 1.0), 0.3, 2.6)


# What finish2_b11.gd makes: the anvil on its block, the hearth's lining and fireback, the hood's horns, the trusses.
static func _fine(pl: Dictionary) -> Dictionary:
	var k := {}
	var holy: bool = pl["holy"]
	F2.anvil(k, ANVIL + Vector3(0, 0.55, 0), Vector3(0.72, 0.55, 0.6))
	var throat := []
	for y: float in [1.85, HOOD_Y0, HOOD_Y1 - 0.12]:
		throat.append([_hood_x(y) - (0.05 if y > 2.0 else 0.0), y - HEARTH_TOP, _hood_z(y) - 0.17 + HD - T])
	F2.hearth(k, Vector3(HCX, HEARTH_TOP, -HD + T), 1.3, float(HEARTH[2]) + HD - T, 1.85 - HEARTH_TOP, throat, holy)
	if not holy:
		var n := Vector3(0, 0.65, 2.3).normalized()
		for s: float in [-1.0, 1.0]:
			var root := Vector3(HCX + s * 0.85, 3.25, _hood_z(3.25))
			var ctl := [root + n * 0.06, root + Vector3(s * 0.55, -0.05, 0.4), root + Vector3(s * 1.35, 0.25, 0.55), root + Vector3(s * 1.3, 1.3, 0.75)]
			F2.horn(k, ctl, 0.22, pl["horn"], pl["horn_tip"], pl["horn_burnt"], 0.35 + s * 0.12)
			var at := func(t: float) -> Vector3: return (ctl[0] as Vector3).bezier_interpolate(ctl[1], ctl[2], ctl[3], t)
			F2.horn_cup(k, root, n, at.call(0.16), ((at.call(0.18) as Vector3) - at.call(0.14)).normalized(), 0.2, 0.29)
	var e := eave()
	var list := []
	var rafters := []
	for x: float in TRUSS_X:
		list.append([x, e - 0.02, -HD + T - 0.1, HD - 0.45, roof_under(0.2) - 0.02])
		for r: Array in _rafters(x):
			rafters.append([Transform3D(r[2], r[0]), (r[1] as Vector3).z])
	F2.trusses(k, list, rafters, _bellows_beam(), not holy, pl["truss"])
	return k


# The walls, gables, piers, posts, lintel and roof.
static func _shell(kv: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(kv, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	var ash := Color(sc.r, sc.g, sc.b, RV.ASHLAR)
	var dr := Color(dc.r, dc.g, dc.b, RV.DRESSED)
	var e := eave()
	_blk(st, HX0, HX1, -HD, -HD + T, FY, e, ash)
	_blk(st, HX0, HX0 + T, -HD + T, HD - PIER, FY, e, ash)
	_blk(st, HX1 - T, HX1, -HD + T, HD - PIER, FY, e, ash)
	var ap := _gable_apex()
	RV._sheet(st, [Vector3(HX0, e, -HD), Vector3(HX0, e, HD), Vector3(HX0, ap, 0)], T, ash, Vector3.LEFT)
	RV._sheet(st, [Vector3(HX1, e, -HD), Vector3(HX1, e, HD), Vector3(HX1, ap, 0)], T, ash, Vector3.RIGHT)
	# the corner piers (dressed, standing proud of the side walls and the front), a plinth round each
	for s: float in [-1.0, 1.0]:
		var xo := HX0 - 0.08 if s < 0.0 else HX1 + 0.08
		var xi := HX0 + PIER if s < 0.0 else HX1 - PIER
		_blk(st, minf(xo, xi), maxf(xo, xi), HD - PIER, HD + 0.08, FY, e, dr)
		_blk(st, minf(xo, xi) - 0.06, maxf(xo, xi) + 0.06, HD - PIER - 0.06, HD + 0.14, FY, FY + 0.36, dr.darkened(0.06))
	# the posts: a plinth, the shaft, a capital under the lintel
	for px: float in POSTS:
		var x := HCX + px
		var h := POST_W * 0.5
		_blk(st, x - h - 0.07, x + h + 0.07, HD - 0.57, HD + 0.07, FY, FY + 0.32, dr.darkened(0.06))
		RV._prism(st, _rect(x - h, x + h, HD - 0.5, HD), FY + 0.32, LY0 - 0.22, dr, false, false)
		_blk(st, x - h - 0.06, x + h + 0.06, HD - 0.56, HD + 0.06, LY0 - 0.22, LY0, dr.darkened(0.04), true)
	# the lintel, banded with iron (gold in the holy looks)
	_blk(st, HX0 + PIER - 0.05, HX1 - PIER + 0.05, HD - 0.55, HD + 0.04, LY0, e - 0.01, dr, true)
	var dk := RV._s(kv, pl["deco"])
	var dcol: Color = pl["deco_col"]
	for y: float in [LY0 + 0.1, e - 0.13]:
		P.hbox(dk, Vector3(HCX, y, HD + 0.052), Vector3(HX1 - HX0 - PIER * 2.0 - 0.06, 0.06, 0.024), dcol)
	for px: float in [-4.0, -2.4, -0.8, 0.8, 2.4, 4.0]:
		P.hbox(dk, Vector3(HCX + px, (LY0 + e) * 0.5, HD + 0.059), Vector3(0.07, e - LY0 - 0.16, 0.026), dcol)
	# the roof: RV._gable_roof's slates, but its two sheets stop short of the ridge (their thickness carried each one's
	# underside past the middle, and their ends and barge boards shared planes there), a fat ridge roll over the gap,
	# barge boards that stop short too, a stone apex block with a finial over their ends
	var r0 := HX0 - 0.3
	var r1 := HX1 + 0.3
	var zr := 0.085
	for s: float in [-1.0, 1.0]:
		var col: Color = (pl["roof"] as Color).darkened(0.03 if s > 0.0 else 0.0)
		RV._roof(kv, "slate", Vector3(r0, YE, s * (HD + OH)), Vector3(r1, YE, s * (HD + OH)), Vector3(r1, roof_top(zr), s * zr), Vector3(r0, roof_top(zr), s * zr), RTH, col)
	RV._rod(st, Vector3(r0 - 0.02, YR - 0.01, 0), Vector3(r1 + 0.02, YR - 0.01, 0), 0.095, Color(dc.r * 0.9, dc.g * 0.9, dc.b * 0.9, RV.DRESSED), 10)
	for ex: float in [r0 - 0.03, r1 + 0.03]:
		var out := -1.0 if ex < HCX else 1.0
		for s: float in [-1.0, 1.0]:
			RV._beam(kv, Vector3(ex, YE - 0.12, s * (HD + OH + 0.02)), Vector3(ex, roof_top(0.2) - 0.1, s * 0.2), 0.24, 0.05, Vector3(out, 0, 0), RV.OAK_D, 51.0 + ex * 3.0 + s)
		_blk(st, ex - 0.17, ex + 0.17, -0.3, 0.3, roof_top(0.3) - 0.32, YR + 0.1, dr, true)
		var fc := Vector3(ex, YR + 0.1, 0)
		if pl["holy"]:
			P.blob(RV._s(kv, "gold"), fc, Vector3(0.11, 0.11, 0.11), pl["deco_col"])
		else:
			P.into(RV._s(kv, "iron"), Transform3D(Basis(), fc), func(t: SurfaceTool) -> void:
				P.lathe(t, [[0.0, 0.0, Color(0.12, 0.11, 0.1)], [0.07, 0.0], [0.07, 0.05], [0.03, 0.12], [0.0, 0.55]], Vector3.ZERO, 8))


static func _rect(x0: float, x1: float, z0: float, z1: float) -> Array:
	return [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]


static func _blk(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, col: Color, bottom := false) -> void:
	RV._prism(st, _rect(x0, x1, z0, z1), y0, y1, col, bottom)


# The hearth: its block, cheeks and mantel, the fireback, the coals and flames, the hood, its horns (or the sun) and
# the stack.
static func _hearth(kv: Dictionary, ku: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	var ash := Color(sc.r, sc.g, sc.b, RV.ASHLAR)
	var dr := Color(dc.r, dc.g, dc.b, RV.DRESSED)
	var hx: float = HEARTH[0]
	var hz0: float = HEARTH[1] - 0.02
	var hz1: float = HEARTH[2]
	_blk(st, HCX - hx, HCX + hx, hz0, hz1, FY, HEARTH_TOP, dr)
	for s: float in [-1.0, 1.0]:
		_blk(st, minf(HCX + s * 1.3, HCX + s * hx), maxf(HCX + s * 1.3, HCX + s * hx), hz0, hz1, HEARTH_TOP, 1.85, dr.darkened(0.03))
	_blk(st, HCX - 1.68, HCX + 1.68, hz1 - 0.1, hz1 + 0.08, 1.85, 2.18, dr, true)
	# the fire: the smithy's coals, flame cards rising from them
	Smithy.coal_bed(kv, Vector3(HCX, HEARTH_TOP, -2.72), 0.62, 0.44, 0.17, rng, 170)
	var hot := 1.0 if pl["holy"] else 0.0
	_flames(ku, Vector3(HCX - 0.55, HEARTH_TOP + 0.08, -2.72), Vector3(HCX + 0.55, HEARTH_TOP + 0.08, -2.72), 0.8, 4, hot, 0.0)
	# the hood: three tapering stone panels from the mantel to the stack, a soot-black throat inside
	var y0 := HOOD_Y0
	var y1 := HOOD_Y1
	var bl := Vector3(HCX - _hood_x(y0), y0, _hood_z(y0))
	var br := Vector3(HCX + _hood_x(y0), y0, _hood_z(y0))
	var tr := Vector3(HCX + _hood_x(y1), y1, _hood_z(y1))
	var tl := Vector3(HCX - _hood_x(y1), y1, _hood_z(y1))
	RV._sheet(st, [bl, br, tr, tl], 0.15, ash, Vector3(0, 0.3, 1))
	for s: float in [-1.0, 1.0]:
		RV._sheet(st, [Vector3(HCX + s * _hood_x(y0), y0, _hood_z(y0)), Vector3(HCX + s * _hood_x(y0), y0, -3.55),
				Vector3(HCX + s * _hood_x(y1), y1, -3.55), Vector3(HCX + s * _hood_x(y1), y1, _hood_z(y1))], 0.15, ash, Vector3(s, 0.35, 0))
	RV._poly(RV._s(kv, "paint"), [Vector3(HCX - 0.72, y1 - 0.12, -3.55), Vector3(HCX + 0.72, y1 - 0.12, -3.55), Vector3(HCX + 0.72, y1 - 0.12, -2.62),
			Vector3(HCX - 0.72, y1 - 0.12, -2.62)], Color(0.035, 0.03, 0.03), Vector3.DOWN)
	# the stack through the roof, a capstone on four corner stones
	_blk(st, HCX - 0.82, HCX + 0.82, -3.6, -2.52, y1 - 0.1, STACK_TOP, ash, true)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var x := HCX + cx * 0.69
			var z := -3.06 + cz * 0.41
			_blk(st, x - 0.13, x + 0.13, z - 0.13, z + 0.13, STACK_TOP, STACK_TOP + 0.26, dr)
	_blk(st, HCX - 0.92, HCX + 0.92, -3.7, -2.42, STACK_TOP + 0.26, STACK_TOP + 0.42, dr, true)
	# the hood's crest: horns (hell) or a sun (heaven)
	var n := Vector3(0, 0.65, 2.3).normalized()
	if pl["holy"]:
		_sun(kv, Vector3(HCX, 3.2, _hood_z(3.2)), n, pl)


# A gilded sun on the hood's face: a disc and sixteen rays, long and short.
static func _sun(kv: Dictionary, c: Vector3, n: Vector3, pl: Dictionary) -> void:
	var gd := RV._s(kv, "gold")
	var gc: Color = pl["deco_col"]
	var x := Vector3.RIGHT
	var z := x.cross(n)
	P.into(gd, Transform3D(Basis(x, n, z), c - n * 0.02), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, gc], [0.4, 0.0], [0.42, 0.05], [0.3, 0.085], [0.0, 0.095]], Vector3.ZERO, 32))
	for i in 16:
		var a := TAU * i / 16.0
		var d := x * cos(a) + z * sin(a)
		var sd := n.cross(d).normalized()
		var r1 := 0.86 if i % 2 == 0 else 0.66
		var base := c + n * 0.03
		RV._sheet(gd, [base + d * 0.4 + sd * 0.07, base + d * r1, base + d * 0.4 - sd * 0.07], 0.035, gc.darkened(0.05 * (i % 2)), n)


# The fire standing from a to b2 over the coals, `tall` at its tallest, `layers` deep 8 cm apart: the shared flame
# (flame_fx.gd, Dec 14: flat cards before). `hot` (the sun-fire) is the material's now (FlameFX "gold").
static func _flames(ku: Dictionary, a: Vector3, b2: Vector3, tall: float, layers: int, _hot: float, phase: float) -> void:
	if not ku.has("fb_fire"):
		ku["fb_fire"] = FlameFX.begin()
	var st: SurfaceTool = ku["fb_fire"]
	var mid := (a + b2) * 0.5 - Vector3(0, 0.06, 0)
	FlameFX.bed(st, mid, a.distance_to(b2) * 0.5, 0.08 * layers * 0.5 + 0.06, tall, phase, {"embers": 0.7, "n": 9})


# The smithy's great bellows, hung: Smithy.bellows without its wooden stand and rocker post (its "oak" bucket), its
# rocker arm in iron, the pivot hung from an iron beam out of the hood, the bottom board on two iron straps and four
# chains from the same beam.
static func _bellows(kv: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var tip := BELLOWS
	var kb := {}
	Smithy.bellows(kb, tip, Vector3(HCX + HEARTH[0] - 0.02, HEARTH_TOP - 0.08, tip.z - 0.02), rng)
	kb.erase("oak")
	# (the nose block's underside and front shared planes with the bottom board's: its corners move 4 mm up and
	# 8 mm forward, so it stands proud of the board instead)
	var nose := func(m: String, v: Vector3) -> Vector3:
		if m == "planks" and absf(absf(v.z - tip.z) - 0.08) < 0.0005 and (absf(v.x - tip.x) < 0.0005 or absf(v.x - tip.x - 0.13) < 0.0005):
			if absf(v.y - (tip.y + 0.02 - 0.065)) < 0.0005:
				v.y += 0.004
			if absf(v.x - tip.x) < 0.0005:
				v.x -= 0.008
		return v
	_merge(kv, kb, Color(1, 1, 1), [], nose)
	# (the leather's pleats are open at the front, where they meet the nose block, and wider than it: a leather
	# gusset closes the mouth between the boards)
	P.hbox(RV._s(kv, "paint"), Vector3(tip.x + 0.137, tip.y + 0.031, tip.z), Vector3(0.05, 0.054, 0.33), Smithy.LEATHER.darkened(0.15))
	var ir := RV._s(kv, "iron")
	var ic := Color(0.15, 0.145, 0.14)
	# the rocker arm (where the smithy's oak one was) and the pivot's hanger up to the beam
	var arm_a := Vector3(tip.x - 0.3, 2.0, tip.z)
	var arm_b := Vector3(tip.x + 1.06, 1.88, tip.z)
	var ax := (arm_b - arm_a).normalized()
	P.hbox(ir, (arm_a + arm_b) * 0.5, Vector3(arm_a.distance_to(arm_b) + 0.08, 0.075, 0.06), ic, Basis(ax, Vector3.BACK.cross(ax).normalized(), Vector3.BACK))
	var px := tip.x + 0.62
	var piv := arm_a.lerp(arm_b, (px - arm_a.x) / (arm_b.x - arm_a.x))
	var top := piv.y + 0.17
	P.hbox(ir, Vector3(px, (top + BEAM_Y - 0.08) * 0.5 + 0.004, tip.z), Vector3(0.045, BEAM_Y - 0.08 - top + 0.02, 0.022), ic)
	# the straps under the bottom board and the chains up to eyes under the beam
	for u: float in [0.28, 0.92]:
		var w := 0.07 + (0.32 - 0.07) * (1.0 - pow(1.0 - clampf(u / 0.82, 0.0, 1.0), 2.0)) + 0.12
		var x := tip.x + u
		var yb := tip.y - 0.045 - 0.012
		P.hbox(ir, Vector3(x, yb, tip.z), Vector3(0.05, 0.024, w * 2.0 + 0.04), ic)
		var eye := Vector3(x, BEAM_Y - 0.08 - 0.03, tip.z)
		P.tube(ir, P.arc(eye + Vector3(0, 0.03, 0), Vector3.BACK, Vector3.DOWN, 0.03, 0.0, PI, 6), 0.009, ic, 5)
		for s: float in [-1.0, 1.0]:
			var a := Vector3(x, yb + 0.012, tip.z + s * w)
			P.hbox(ir, a + Vector3(0, 0.05, 0), Vector3(0.05, 0.1, 0.024), ic)
			_chain(ir, a + Vector3(0, 0.1, 0), eye - Vector3(0, 0.03, 0), ic)


# A chain from a to b: links 10 cm long, each turned a quarter from the last.
static func _chain(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var d := (b - a).normalized()
	var f1 := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.BACK).normalized()
	var f2 := d.cross(f1).normalized()
	var n := maxi(1, ceili(a.distance_to(b) / 0.085))
	for i in n:
		var c := a.lerp(b, (i + 0.5) / n)
		var side := f2 if i % 2 == 0 else f1
		# a closed ring of rings (a tube bent round on itself leaves its two ends open where they meet)
		var nrm := side.cross(d).normalized()
		var rings := []
		var mids := []
		for j in 8:
			var t := TAU * j / 8.0
			var m := c + d * cos(t) * 0.05 + side * sin(t) * 0.028
			var outw := (d * cos(t) / 0.05 + side * sin(t) / 0.028).normalized()
			var ring := []
			for q in 4:
				var a2 := TAU * q / 4.0 + PI * 0.25
				ring.append(m + (outw * cos(a2) + nrm * sin(a2)) * 0.0095)
			rings.append(ring)
			mids.append(m)
		P.grp(st)
		for j in 8:
			var j2 := (j + 1) % 8
			for q in 4:
				var q2 := (q + 1) % 4
				var a3: Vector3 = rings[j][q]
				var b3: Vector3 = rings[j2][q]
				var c3: Vector3 = rings[j2][q2]
				var d3: Vector3 = rings[j][q2]
				var o := (a3 + c3) * 0.5 - ((mids[j] as Vector3) + (mids[j2] as Vector3)) * 0.5
				Smithy._tri3(st, a3, b3, c3, col, col, col, o)
				Smithy._tri3(st, a3, c3, d3, col, col, col, o)
		P.grp0(st)


# The anvil (the smithy's shape) on a dressed block with a skull carved on its front (a halo in the holy looks).
static func _anvil(kv: Dictionary, pl: Dictionary) -> void:
	var st := RV._s(kv, "stone")
	var dc: Color = pl["dress"]
	var dr := Color(dc.r, dc.g, dc.b, RV.DRESSED)
	var AC := ANVIL
	_blk(st, AC.x - 0.36, AC.x + 0.36, AC.z - 0.3, AC.z + 0.3, FY, FY + 0.55, dr)
	_blk(st, AC.x - 0.4, AC.x + 0.4, AC.z - 0.34, AC.z + 0.34, FY, FY + 0.09, dr.darkened(0.08))
	var face := Vector3(AC.x, FY + 0.31, AC.z + 0.3)
	if pl["holy"]:
		var gd := RV._s(kv, "gold")
		var gc: Color = pl["deco_col"]
		P.tube(gd, P.arc(face + Vector3(0, 0, 0.012), Vector3.RIGHT, Vector3.UP, 0.13, 0.0, TAU, 24), 0.016, gc, 6)
		for i in 8:
			var a := TAU * i / 8.0 + PI / 8.0
			var d := Vector3(cos(a), sin(a), 0)
			var sd := Vector3(-sin(a), cos(a), 0)
			RV._sheet(gd, [face + d * 0.03 + sd * 0.02 + Vector3(0, 0, 0.018), face + d * 0.085 + Vector3(0, 0, 0.018), face + d * 0.03 - sd * 0.02 + Vector3(0, 0, 0.018)], 0.022, gc, Vector3.BACK)
	else:
		_skull(kv, face, dc.lightened(0.05))


# A skull in relief on a face looking +z (c: the face's point behind its middle): the brow and cranium half sunk in the
# stone, dark sockets and nose, the upper jaw, a row of teeth.
static func _skull(kv: Dictionary, c: Vector3, col: Color) -> void:
	var st := RV._s(kv, "paint")
	var dark := Color(0.04, 0.035, 0.035)
	P.blob(st, c + Vector3(0, -0.08, -0.015), Vector3(0.12, 0.11, 0.075), col, 0.02, 1.0)
	P.blob(st, c + Vector3(0, -0.175, -0.005), Vector3(0.07, 0.03, 0.055), col.darkened(0.04), 0.0, 0.0, Color(-1, 0, 0), 5)
	for s: float in [-1.0, 1.0]:
		P.blob(st, c + Vector3(s * 0.045, -0.02, 0.028), Vector3(0.033, 0.028, 0.028), dark, 0.0, 0.0, Color(-1, 0, 0), 5)
	P.blob(st, c + Vector3(0, -0.06, 0.035), Vector3(0.016, 0.019, 0.02), dark, 0.0, 0.0, Color(-1, 0, 0), 4)
	for i in 6:
		var x := (float(i) - 2.5) * 0.019
		P.hbox(st, c + Vector3(x, -0.1, 0.028 - absf(x) * 0.35), Vector3(0.015, 0.026, 0.06), col.lightened(0.1))


# The smithy's quench trough, in the hall's stone, holding lava (holy water in the holy looks).
static func _trough(kv: Dictionary, pl: Dictionary) -> void:
	var kt := {}
	Smithy.trough(kt, TROUGH, 1.5, 0.62, 0.6)
	var dc: Color = pl["dress"]
	var liquid := "fb_holy" if pl["holy"] else "fb_lava"
	kt[liquid] = kt["water"]
	kt.erase("water")
	_merge(kv, kt, Color(dc.r / 0.6, dc.g / 0.58, dc.b / 0.54), [liquid])


# The coal bunker left of the hearth: three low dressed walls against the back wall, cold coal heaped in it.
static func _bunker(kv: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var dc: Color = pl["dress"]
	var dr := Color(dc.r, dc.g, dc.b, RV.DRESSED)
	var x0: float = BUNKER[0]
	var x1: float = BUNKER[1]
	var z0: float = BUNKER[2] - 0.02
	var z1: float = BUNKER[3]
	_blk(st, x0, x1, z1 - 0.1, z1, FY, FY + 0.42, dr)
	for x: float in [x0, x1 - 0.1]:
		_blk(st, x, x + 0.1, z0, z1 - 0.1, FY, FY + 0.45, dr.darkened(0.04))
	Smithy.coal_heap(kv, Vector3((x0 + x1) * 0.5, FY, (z0 + z1) * 0.5 - 0.05), x1 - x0 - 0.26, z1 - z0 - 0.2, 0.36, rng, 44)


# Bare iron racks on the side walls: two bars on flat brackets, J hooks on the upper one.
static func _rack_parts(kv: Dictionary) -> void:
	var ir := RV._s(kv, "iron")
	var ic := Color(0.13, 0.125, 0.12)
	for r: Array in _racks():
		var x: float = r[0]
		var z0: float = r[1]
		var z1: float = r[2]
		var y: float = r[3]
		var s: float = r[4]
		RV._rod(ir, Vector3(x, y, z0), Vector3(x, y, z1), 0.018, ic, 8)
		var wall := x + s * 0.11
		for k in 3:
			var z := lerpf(z0 + 0.12, z1 - 0.12, k / 2.0)
			P.hbox(ir, Vector3((x + wall) * 0.5 + s * 0.005, y - 0.005, z), Vector3(0.13, 0.05, 0.024), ic)
		if y > 1.5:
			var nh := int((z1 - z0) / 0.4)
			for k in nh:
				var z := lerpf(z0 + 0.25, z1 - 0.25, float(k) / maxf(nh - 1, 1))
				# over the bar from the wall side, down the room side, a curl at the foot
				var pts := P.arc(Vector3(x, y, z), Vector3.UP, Vector3(s, 0, 0), 0.026, PI * 0.6, -PI * 0.5, 6)
				pts.append_array(P.arc(Vector3(x - s * 0.026 + s * 0.03, y - 0.15, z), Vector3(-s, 0, 0), Vector3.DOWN, 0.03, 0.0, PI * 0.9, 5))
				P.tube(ir, pts, 0.007, ic, 5)


# The yard: a basalt kerb on its back and outer sides, two heaps of brimstone and big lumps round their feet (the
# smithy's coal heap and lumps, tinted).
static func _yard(kv: Dictionary, pl: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := RV._s(kv, "stone")
	var sc: Color = pl["stone"]
	var dc: Color = pl["dress"]
	var ash := Color(sc.r, sc.g, sc.b, RV.ASHLAR)
	var dr := Color(dc.r, dc.g, dc.b, RV.DRESSED)
	_blk(st, HX1 - 0.05, YX1 - 0.35, -HD + 0.03, -HD + 0.38, FY, FY + 0.5, ash)
	_blk(st, YX1 - 0.35, YX1, -HD + 0.03, HD - 0.3, FY, FY + 0.5, ash)
	_blk(st, HX1, YX1 - 0.39, -HD - 0.01, -HD + 0.42, FY + 0.5, FY + 0.58, dr, true)
	_blk(st, YX1 - 0.39, YX1 + 0.04, -HD - 0.01, HD - 0.26, FY + 0.5, FY + 0.58, dr, true)
	var ky := {}
	for h: Array in _heaps():
		Smithy.coal_heap(ky, h[0], h[1], h[2], h[3], rng, h[4])
	var cs: SurfaceTool = RV._s(ky, "coal")
	for i in 9:
		var a := rng.randf() * TAU
		var hp: Array = _heaps()[i % 2]
		var hc: Vector3 = hp[0]
		var r := rng.randf_range(0.09, 0.17)
		var p := hc + Vector3(cos(a) * (float(hp[1]) * 0.5 + 0.1), 0.0, sin(a) * (float(hp[2]) * 0.5 + 0.1))
		p.x = clampf(p.x, HX1 + 0.25, YX1 - 0.55)
		var lo := Color(0.07, 0.065, 0.06, 0.0)
		var hi := Color(0.1, 0.095, 0.08, 0.0)
		Smithy.lump(cs, p + Vector3(0, r * 0.45, 0), r, rng.randf_range(0.6, 0.85), lo, hi, rng)
	var tint: Color = pl["yard"]
	# (brimstone is cold rock: drawn lit, in the plain painted material, not the coal shader, whose glow left the
	# heaps one flat yellow)
	ky["paint"] = ky["coal"]
	ky.erase("coal")
	_merge(kv, ky, tint)
	# big sulphur lumps over each heap's face (the heap alone read as a flat yellow mat), pale to ochre
	var bs := RV._s(kv, "paint")
	var base := Color(tint.r * 0.075, tint.g * 0.075, tint.b * 0.075)
	for hp: Array in _heaps():
		var hc: Vector3 = hp[0]
		var w: float = hp[1]
		var d: float = hp[2]
		var ht: float = hp[3]
		for i in int(hp[4]) / 2:
			var u := rng.randf_range(-0.8, 0.8)
			var v := rng.randf_range(-0.8, 0.8)
			var ee := clampf(1.0 - maxf(absf(u), absf(v)), 0.0, 1.0)
			var y := ht * (1.0 - pow(1.0 - ee, 2.0)) * (1.0 - 0.35 * absf(u))
			var r := rng.randf_range(0.06, 0.13)
			var k := rng.randf_range(0.7, 1.3)
			var lo := Color(base.r * k * 0.75, base.g * k * 0.7, base.b * k * 0.6)
			var hi := Color(minf(base.r * k * 1.15, 0.9), minf(base.g * k * 1.15, 0.85), base.b * k)
			Smithy.lump(bs, hc + Vector3(u * w * 0.5, y + r * 0.15, v * d * 0.5), r, rng.randf_range(0.6, 0.85), lo, hi, rng)


# Copy every bucket of src into dst's buckets (refined_village_a's, smoothing groups kept), colours multiplied by
# tint (alpha kept: a stone's kind, a coal's heat), except buckets named in `plain`.
static func _merge(dst: Dictionary, src: Dictionary, tint: Color, plain := [], fix := Callable()) -> void:
	for m: String in src:
		var arr := (src[m] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var groups = arr[Mesh.ARRAY_TEX_UV2]
		var d := RV._s(dst, m)
		var tn := tint if not (m in plain) else Color(1, 1, 1)
		for i in verts.size():
			var g := int(groups[i].x) if groups != null else 0
			d.set_smooth_group(g)
			d.set_uv2(Vector2(g, 0))
			var c: Color = cols[i]
			d.set_color(Color(clampf(c.r * tn.r, 0.0, 1.0), clampf(c.g * tn.g, 0.0, 1.0), clampf(c.b * tn.b, 0.0, 1.0), c.a))
			d.add_vertex(verts[i] if not fix.is_valid() else fix.call(m, verts[i]))
		P.grp0(d)


# ---------------------------------------------------------------- materials

# Flames: standing cards, UV.x along (noise units), UV.y 0 at the foot to 1 at the top; COLOR.r 0 hell's red-orange,
# 1 the sun-fire's gold; COLOR.g a phase per card. Tongues sway once in ~18 s and their height breathes once in ~12 s;
# the noise inside them drifts up at most ~0.55 cycles a second at any one spot (never a flicker). At most 0.88 as seen
# (0.75 linear), mixed over what is behind (not additive): under the glow threshold.
const FIRE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float seed = COLOR.g * 10.0;
	vec2 uv = UV;
	float t = TIME;
	float tongue = 0.5 + 0.5 * sin(uv.x * 2.4 + seed + 0.7 * sin(t * 0.35 + uv.x * 0.6));
	float n = vn(vec2(uv.x * 1.3 + seed, uv.y * 1.5 - t * 0.3)) * 0.65 + vn(vec2(uv.x * 2.7 - seed, uv.y * 2.5 - t * 0.22)) * 0.35;
	float breath = 0.88 + 0.12 * sin(t * 0.52 + seed);
	float ends = smoothstep(0.0, 0.22, COLOR.b) * smoothstep(1.0, 0.78, COLOR.b);
	float top = (0.28 + 0.64 * tongue * (0.5 + 0.5 * n)) * breath * (0.35 + 0.65 * ends);
	float a = (1.0 - smoothstep(top - 0.22, top, uv.y)) * smoothstep(0.0, 0.08, uv.y);
	float heat = clamp(1.0 - uv.y / max(top, 0.05), 0.0, 1.0) * (0.75 + 0.25 * n);
	vec3 c;
	if (COLOR.r < 0.5) {
		c = mix(vec3(0.62, 0.1, 0.03), vec3(0.95, 0.42, 0.08), smoothstep(0.15, 0.55, heat));
		c = mix(c, vec3(1.0, 0.8, 0.36), smoothstep(0.62, 0.95, heat));
	} else {
		c = mix(vec3(0.85, 0.5, 0.12), vec3(1.0, 0.8, 0.36), smoothstep(0.15, 0.55, heat));
		c = mix(c, vec3(1.0, 0.95, 0.78), smoothstep(0.62, 0.95, heat));
	}
	ALBEDO = pow(c * 0.88, vec3(2.2));
	ALPHA = a * 0.9 * smoothstep(0.0, 0.35, ends);
}
"""

# A pool's surface, from where it is (no UV). mode 0 lava: a dark crust broken into plates (about 20 cm) drifting a
# few cm a minute, glowing in the seams; each plate's glow swells and fades once in ~14 s. mode 1 holy water: pale,
# glassy, a soft gold light in slow ripples. Emission at most 0.7 linear (lava) and 0.3 (water): under the glow
# threshold; a seam finer than a pixel becomes an even glow, never a shimmer.
const LAVA_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
varying vec3 lp;

vec2 h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint a = q.x * 1597334677u ^ q.y * 3812015801u;
	a = (a ^ (a >> 16u)) * 2246822519u;
	uint b = a * 747796405u + 2891336453u;
	return vec2(float(a & 65535u), float(b & 65535u)) / 65535.0;
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 p = lp.xz * 5.0 + vec2(TIME * 0.012, TIME * 0.007);
	vec2 i0 = floor(p);
	vec2 f0 = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 best = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h2(i0 + g) * 0.8 + 0.1;
			float dd = length(g + o - f0);
			if (dd < d1) { d2 = d1; d1 = dd; best = i0 + g; } else if (dd < d2) { d2 = dd; }
		}
	}
	float px = fwidth(p.x) + fwidth(p.y);
	float seam = 1.0 - smoothstep(0.03, 0.16 + px, d2 - d1);
	seam = mix(seam, 0.3, smoothstep(0.3, 1.0, px));
	float id = h2(best + 17.0).x;
	float breath = 0.8 + 0.2 * sin(TIME * 0.45 + id * 6.2832);
	if (mode == 0) {
		float heat = clamp(seam * breath, 0.0, 1.0);
		vec3 crust = vec3(0.09, 0.065, 0.055) * (0.75 + 0.5 * id);
		vec3 glow = mix(vec3(0.62, 0.11, 0.025), vec3(0.95, 0.45, 0.1), heat);
		ALBEDO = pow(max(crust, vec3(0.0)), vec3(2.2)) * (1.0 - heat);
		EMISSION = pow(glow, vec3(2.2)) * heat * 0.8 + pow(vec3(0.55, 0.09, 0.02), vec3(2.2)) * 0.18;
		ROUGHNESS = 0.88;
		SPECULAR = 0.2;
	} else {
		float rip = 0.5 + 0.5 * sin(length(lp.xz - vec2(0.3, 0.1)) * 38.0 - TIME * 0.6);
		rip = mix(rip, 0.5, smoothstep(0.2, 0.8, fwidth(lp.x) * 38.0));
		ALBEDO = pow(vec3(0.72, 0.84, 0.95), vec3(2.2)) * 0.35;
		EMISSION = pow(vec3(1.0, 0.88, 0.55), vec3(2.2)) * (0.14 + 0.1 * rip * breath + 0.06 * seam);
		ROUGHNESS = 0.06;
		SPECULAR = 0.6;
	}
}
"""

static var _mats := {}
static var _shaders := {}


static func material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"fb_fire":
			out = FlameFX.material("hell")   # (the gold looks burn FlameFX "gold": see where ForgeFire is made)
		"fb_lava", "fb_holy":
			var sm2 := ShaderMaterial.new()
			sm2.shader = _shader("lava", LAVA_SHADER)
			sm2.set_shader_parameter("mode", 0 if m == "fb_lava" else 1)
			out = sm2
		_:
			out = RV._mat(m)
	_mats[m] = out
	return out


# The village kit's stone with its weather changed: its moss (low on the walls, in the joints, on tops) glowed green
# in the hall's firelight. Here it is soot in the hell looks and nothing at all in the holy ones. If the kit's shader
# ever changes so the lines aren't found, the kit's own stone is used as it is.
const _MOSS_LINE := "col = mix(col, mzf.rgb, moss * 0.8);"   # (Dec 14: the kit's moss is fuzzy now, moss_glsl.gd)


static func stone_material(holy: bool) -> Material:
	var key := "stone_holy" if holy else "stone_soot"
	if _mats.has(key):
		return _mats[key]
	var base := RV._mat("stone") as ShaderMaterial
	var out: Material = base
	if base != null and base.shader.code.contains(_MOSS_LINE) and base.shader.code.contains("uniform int mode = 0;"):
		var code := base.shader.code.replace("uniform int mode = 0;", "uniform int mode = 0;\nuniform vec3 soot_col = vec3(0.05, 0.045, 0.04);\nuniform float soot_amt = 0.75;")
		code = code.replace(_MOSS_LINE, "col = mix(col, soot_col * (0.8 + 0.4 * fine), moss * soot_amt);")
		var sm := base.duplicate() as ShaderMaterial
		sm.shader = _shader("stone", code)
		sm.set_shader_parameter("soot_amt", 0.0 if holy else 0.75)
		out = sm
	_mats[key] = out
	return out


# Every material the forge draws with that the village kit doesn't (for fx_warmup.gd).
static func materials() -> Array:
	return [material("fb_fire"), material("fb_lava"), material("fb_holy"), stone_material(false), stone_material(true)]


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]
