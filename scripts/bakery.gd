# The bakery (Ted, Dec 3: "an enterable, largish bakery/pastry shop... the shop out front and the bakery in the
# back... display cases with goodies built into the structure... spacious, with cover obstacles... dessert pictures
# on the walls"). A pastel-painted brick shop with a striped awning. Out front: a marble floor, a long glass case
# of little cakes beside the till, a back counter under shelves of loaves, a plinth in the middle with a cake under
# a dome, a pillar, a window seat, both windows dressed. Through an arch and a second doorway: the bakery, with a
# brick deck oven along the back wall, a work island, a cooling rack and flour bins. Big props (bakery_props.gd)
# are the map's to place; Cakie hides under this floor (cakie_spot(): main.gd puts a real one there, like a palm's
# coconuts). build() is what you bump into (HollowBuildings' Bld, the music store's materials); dress() is the
# fine work.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const MS = preload("res://scripts/music_store.gd")
const BP = preload("res://scripts/bakery_props.gd")

const W := 13.0
const D := 12.0
const H := 4.2
const T := 0.25
const FLOOR := 0.15
const DOOR_X := 0.3
const WALL := ["#d79aa6", "#93c4b0", "#e3c98f", "#9fb6d8"]      # rose, mint, butter, powder blue (by look)
const STRIPE := ["#e37c95", "#4fa88d", "#e0a232", "#5a84c6"]
const CREAM := Color(0.96, 0.94, 0.89)
const CHOC := Color(0.3, 0.17, 0.1)

# Where things stand (holder space: +z the street).
const CASE := [-6.24, -2.9, 1.7, 2.5]    # x0, x1, z0, z1 of the glass case
const CASE_LO := 0.72                    # the case's glass starts here...
const CASE_HI := 1.32                    # ...and its top is here
const ISLAND := Vector3(1.9, FLOOR, 3.0)  # the cake plinth in the shop (its middle, on the floor)
const PILLAR := Vector3(4.3, FLOOR, 3.0)   # (under the shop's beam)
const ARCH := [0.5, 2.0, 2.9]            # the arch through to the bakery: middle x, width, top
const SIDE_DOOR := [4.75, 1.7, 2.7]      # and the plain doorway beside it
const OVEN := [0.4, 4.6, -4.3, 2.3]      # x0, x1, front z, top


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var wall := Color(WALL[look])
	var trim := CREAM
	var hw := W * 0.5
	var hd := D * 0.5
	var ops := {
		"front": [HB._op(-3.7, 3.6, 0.75, 3.0, "win"), HB._op(DOOR_X, 1.9, FLOOR, 2.85, "door"), HB._op(4.0, 3.0, 0.75, 3.0, "win")],
		"right": [HB._op(3.2, 1.6, 1.0, 2.6, "win"), HB._op(-3.2, 1.6, 1.0, 2.6, "win")],
		"left": [HB._op(4.0, 1.6, 1.0, 2.6, "win")],
		"back": [HB._op(-4.0, 1.4, FLOOR, 2.5, "door")],
	}
	b.shell(MS.BRICKW, W, D, 0.0, H, ops, wall, trim, null, true, T, true, HB.TRIM)
	b.shell(HB.STONE, W + 0.12, D + 0.12, 0.0, 0.55, ops, Color("#a8a39a"), trim, null, false, T + 0.02, false)
	# flat roof, a cornice, a low parapet, and a raised panel over the door to carry the sign
	b.ab(MS.SCREED, Vector3(-hw + T, H - 0.25, -hd + T), Vector3(hw - T, H - 0.05, hd - T), Color("#a29f98"))
	b.shell(MS.PAINT, W + 0.3, D + 0.3, H - 0.3, H + 0.05, {}, trim, trim, null, false, T + 0.15, false)
	b.shell(MS.BRICKW, W, D, H + 0.05, H + 0.5, {}, wall, trim)
	b.shell(MS.PAINT, W + 0.12, D + 0.12, H + 0.5, H + 0.62, {}, trim, trim, null, false, T + 0.12, false)
	b.ab(MS.BRICKW, Vector3(DOOR_X - 2.1, H + 0.62, hd - T - 0.02), Vector3(DOOR_X + 2.1, H + 1.45, hd + 0.02), wall)
	b.ab(MS.PAINT, Vector3(DOOR_X - 2.19, H + 1.45, hd - T - 0.1), Vector3(DOOR_X + 2.19, H + 1.57, hd + 0.1), trim, false)
	# pilasters between the openings, capped
	for px: float in [-hw + 0.22, -1.6, 2.2, hw - 0.22]:
		b.ab(MS.PAINT, Vector3(px - 0.18, 0.56, hd + 0.005), Vector3(px + 0.18, H - 0.42, hd + 0.1), trim, false)
		b.ab(MS.PAINT, Vector3(px - 0.23, H - 0.42, hd), Vector3(px + 0.23, H - 0.32, hd + 0.16), trim.darkened(0.06), false)
	# floors: marble out front, flagstones in the bakery (the partition stands on the join)
	b.ab(HB.CHECKER, Vector3(-hw + T, 0.0, 0.0), Vector3(hw - T, FLOOR, hd - T), Color("#ece6da"))
	b.ab(HB.FLAG, Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, 0.0), Color("#a39b8e"))
	HB._step(b, DOOR_X, hd, 2.4, Color("#b7b2a8"))
	# the awning: dress() draws the striped cloth; this is the slope you land on
	var out := 1.3
	var hi := 3.55
	var lo := 3.15
	var slope := Vector3(0, lo - hi, out)
	var nrm := Vector3.RIGHT.cross(slope.normalized())
	if nrm.y < 0.0:
		nrm = -nrm
	b.cbox(Vector3(0, (hi + lo) * 0.5 - 0.03, hd + out * 0.5), Vector3(W - 0.3, 0.05, slope.length()), Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm)))
	# the partition between shop and bakery: an arch, and a plain doorway nearer the right wall
	b.wall(MS.PLASTERW, 0, 0.0, -hw + T, hw - T, FLOOR, H - 0.29, 0.2,
			[HB._op(ARCH[0], ARCH[1], FLOOR, ARCH[2], "arch"), HB._op(SIDE_DOOR[0], SIDE_DOOR[1], FLOOR, SIDE_DOOR[2], "hole")], Color("#f1e6dc"), true)
	# the side doorway's frame, both faces (a head on two jambs; the arch is plain plaster)
	var d0: float = SIDE_DOOR[0] - SIDE_DOOR[1] * 0.5
	var d1: float = SIDE_DOOR[0] + SIDE_DOOR[1] * 0.5
	for sz: float in [-1.0, 1.0]:
		var z0 := sz * 0.1
		var z1 := sz * 0.135
		b.ab(MS.PAINT, Vector3(d0 - 0.1, FLOOR, z0), Vector3(d0 + 0.01, SIDE_DOOR[2] + 0.1, z1), trim, false)
		b.ab(MS.PAINT, Vector3(d1 - 0.01, FLOOR, z0), Vector3(d1 + 0.1, SIDE_DOOR[2] + 0.1, z1), trim, false)
		b.ab(MS.PAINT, Vector3(d0 - 0.13, SIDE_DOOR[2] + 0.1, sz * 0.08), Vector3(d1 + 0.13, SIDE_DOOR[2] + 0.2, sz * 0.145), trim, false)
	_shop(b, HB, look)
	_back(b, HB)
	# inside: plaster over a painted wainscot, a boarded ceiling, a beam across each room
	b.shell(MS.PLASTERW, W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, H - 0.27, MS._wider(ops, 0.06), Color("#f4ebe2"), trim, null, false, 0.012, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.03, D - T * 2.0 + 0.03, FLOOR - 0.02, 0.98, MS._wider(ops, 0.1), wall.lightened(0.35), trim, null, false, 0.036, false)
	b.ab(HB.PLANKS, Vector3(-hw + T + 0.05, H - 0.29, -hd + T + 0.05), Vector3(hw - T - 0.05, H - 0.255, hd - T - 0.05), Color("#d9c3a0"), false)
	for z: float in [-3.0, 3.0]:
		b.ab(HB.TIMBER, Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.3, z + 0.1), Color("#8a6444"), false)
		b.solid(Vector3(-hw + T, H - 0.47, z - 0.1), Vector3(hw - T, H - 0.3, z + 0.1))
		for sx: float in [-1.0, 1.0]:
			HB._knee(b, Vector3(sx * (hw - T), H - 0.474, z), Vector3(-sx, 0, 0), Color("#8f6a48"), Color("#c4bcae"), 0.45, 0, HB.CARVED)


# The shop: the glass case and the till beside it, the back counter, the window displays, the plinth, the pillar,
# the window seat.
static func _shop(b, HB, look: int) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var base := Color(WALL[look]).lightened(0.2)
	var marble := Color("#ebe7e1")
	var wood := Color("#a57a52")
	# the glass case: a painted base, a marble ledge, the glass (dress()), a rail round the top
	b.ab(MS.PAINT, Vector3(CASE[0], FLOOR, CASE[2]), Vector3(CASE[1], CASE_LO, CASE[3]), base)
	b.ab(HB.MARBLE, Vector3(CASE[0] + 0.02, CASE_LO, CASE[2] - 0.02), Vector3(CASE[1] + 0.02, CASE_LO + 0.04, CASE[3] + 0.03), marble, false)
	b.cbox(Vector3((CASE[0] + CASE[1]) * 0.5, (CASE_LO + CASE_HI) * 0.5 + 0.02, (CASE[2] + CASE[3]) * 0.5), Vector3(CASE[1] - CASE[0], CASE_HI - CASE_LO, CASE[3] - CASE[2]))
	b.ab(HB.TIMBER, Vector3(CASE[0] + 0.005, CASE_HI, CASE[3] - 0.04), Vector3(CASE[1], CASE_HI + 0.04, CASE[3]), wood, false)
	b.ab(HB.TIMBER, Vector3(CASE[1] - 0.04, CASE_LO + 0.04, CASE[2] + 0.02), Vector3(CASE[1], CASE_HI, CASE[3] - 0.04), wood, false)
	# the till counter beside it
	b.ab(MS.PAINT, Vector3(CASE[1], FLOOR, CASE[2]), Vector3(-1.9, 0.98, CASE[3] - 0.05), base.darkened(0.08))
	b.ab(HB.MARBLE, Vector3(CASE[1] + 0.06, 0.98, CASE[2] - 0.03), Vector3(-1.87, 1.03, CASE[3] - 0.02), marble, false)
	# the back counter along the partition, and two shelves of loaves over it
	b.ab(MS.PAINT, Vector3(-hw + T, FLOOR, 0.1), Vector3(-0.95, 0.94, 0.72), base.darkened(0.04))
	b.ab(HB.MARBLE, Vector3(-hw + T + 0.02, 0.94, 0.11), Vector3(-0.92, 0.99, 0.76), marble, false)
	for y: float in [1.55, 2.1]:
		b.ab(HB.TIMBER, Vector3(-hw + T + 0.005, y - 0.04, 0.1), Vector3(-3.2, y, 0.46), wood, false)
		b.cbox(Vector3((-hw + T - 3.2) * 0.5, y - 0.02, 0.28), Vector3(-3.2 + hw - T, 0.04, 0.36))
	# the two window displays: raised boards behind the glass, edged
	for sh: Array in [[-hw + T + 0.25, -1.75], [2.35, hw - T - 0.6]]:
		b.ab(HB.PLANKS, Vector3(sh[0], FLOOR, hd - T - 1.0), Vector3(sh[1], 0.62, hd - T), wood.lightened(0.15))
		b.ab(HB.TIMBER, Vector3(float(sh[0]) + 0.01, 0.53, hd - T - 1.04), Vector3(float(sh[1]) - 0.01, 0.628, hd - T - 0.98), wood.darkened(0.25), false)
	# the plinth with its cake under a dome (dress())
	var c := ISLAND
	b.ab(MS.PAINT, Vector3(c.x - 0.55, FLOOR, c.z - 0.55), Vector3(c.x + 0.55, 0.86, c.z + 0.55), base)
	b.ab(HB.MARBLE, Vector3(c.x - 0.6, 0.86, c.z - 0.6), Vector3(c.x + 0.6, 0.92, c.z + 0.6), marble, false)
	b.ab(MS.PAINT, Vector3(c.x - 0.58, FLOOR - 0.02, c.z - 0.58), Vector3(c.x + 0.58, 0.28, c.z + 0.58), base.darkened(0.2), false)
	b.cbox(Vector3(c.x, 1.25, c.z), Vector3(0.7, 0.66, 0.7))
	# the pillar: a cased post with a base and a capital, holding the beam over it
	var p := PILLAR
	b.ab(MS.PLASTERW, Vector3(p.x - 0.21, FLOOR, p.z - 0.21), Vector3(p.x + 0.21, H - 0.47, p.z + 0.21), Color("#f4ebe2"))
	b.ab(MS.PAINT, Vector3(p.x - 0.27, FLOOR - 0.02, p.z - 0.27), Vector3(p.x + 0.27, 0.42, p.z + 0.27), Color(WALL[look]).darkened(0.1), false)
	b.ab(MS.PAINT, Vector3(p.x - 0.28, H - 0.62, p.z - 0.28), Vector3(p.x + 0.28, H - 0.49, p.z + 0.28), CREAM, false)
	# the window seat along the right wall: a box with a cushion
	b.ab(MS.PAINT, Vector3(hw - T - 0.55, FLOOR, 1.0), Vector3(hw - T, 0.46, 4.8), base.darkened(0.12))
	b.ab(MS.VELVET, Vector3(hw - T - 0.53, 0.46, 1.03), Vector3(hw - T - 0.02, 0.56, 4.77), Color(STRIPE[look]).darkened(0.15), false)


# The bakery: the deck oven and its flue, the work island, the cooling rack, the flour bins.
static func _back(b, HB) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var brick := Color("#a0543e")
	b.ab(MS.BRICKW, Vector3(OVEN[0], FLOOR, -hd + T), Vector3(OVEN[1], OVEN[3], OVEN[2]), brick)
	b.ab(HB.STONE, Vector3(OVEN[0] - 0.06, OVEN[3], -hd + T + 0.01), Vector3(OVEN[1] + 0.06, OVEN[3] + 0.1, OVEN[2] + 0.06), Color("#8d8880"), false)
	b.ab(MS.BRICKW, Vector3(2.2, OVEN[3] + 0.1, -hd + T), Vector3(2.9, H - 0.29, -hd + T + 0.6), brick.darkened(0.1))
	b.ab(HB.STONE, Vector3(OVEN[0] - 0.04, FLOOR - 0.02, OVEN[2] - 0.02), Vector3(OVEN[1] + 0.04, 0.4, OVEN[2] + 0.05), Color("#8d8880"), false)
	# the work island: painted cupboards, a thick maple top
	b.ab(MS.PAINT, Vector3(-2.4, FLOOR, -3.0), Vector3(1.2, 0.86, -1.8), Color("#e8e1d4"))
	b.ab(HB.TIMBER, Vector3(-2.46, 0.86, -3.06), Vector3(1.26, 0.95, -1.74), Color("#d2aa78"), false)
	b.cbox(Vector3(-0.6, 0.9, -2.4), Vector3(3.72, 0.1, 1.32))
	# the cooling rack along the left wall (its trays and buns are dress()'s)
	var x0 := -hw + T + 0.02
	var x1 := -hw + T + 0.56
	for z: float in [-4.6, -3.1, -1.6]:
		for x: float in [x0, x1 - 0.04]:
			b.ab(HB.IRON, Vector3(x, FLOOR, z - 0.02), Vector3(x + 0.04, 2.0, z + 0.02), Color(0.62, 0.63, 0.65), false)
	for i in 5:
		var y := 0.42 + i * 0.36
		b.ab(HB.IRON, Vector3(x0 + 0.01, y - 0.02, -4.6), Vector3(x1 - 0.01, y, -1.6), Color(0.66, 0.67, 0.69), false)
	b.cbox(Vector3((x0 + x1) * 0.5, 1.07, -3.1), Vector3(x1 - x0, 1.86, 3.04))
	# three flour bins on the right
	for i in 3:
		var z := -2.8 + i * 0.55
		b.ab(HB.BOARDS, Vector3(hw - T - 0.62, FLOOR, z), Vector3(hw - T - 0.02, 0.82, z + 0.5), Color("#c9b08a"))
		b.ab(HB.TIMBER, Vector3(hw - T - 0.65, 0.82, z + 0.015), Vector3(hw - T - 0.015, 0.87, z + 0.485), Color("#9b7650"), false)


# A Cakie lives under the bakery's floor, below the map, where only a demon looking down through the floor finds it
# (Ted, Dec 3). main.gd places it from this spot, in the building's own space.
static func cakie_spot() -> Vector3:
	return Vector3(-1.0, -0.55, -3.9)


# ---------------------------------------------------------------- the fine work

static var _cache := {}


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _mat(m: String) -> Material:
	match m:
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.86, 0.95, 1.0, 0.14)
			g.roughness = 0.04
			g.specular = 0.9
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			g.shadow_to_opacity = false
			return g
		"paint": return RM._paint(Color.WHITE, 0.55, 0.0)
		"gloss": return RM._paint(Color.WHITE, 0.2, 0.0)
		"brass": return RM._paint(Color.WHITE, 0.3, 0.5)
		"iron": return RM._paint(Color.WHITE, 0.5, 0.45)
		"bulb": return RM._glow(Color(1.0, 0.86, 0.6), 2.0)
		"ember": return RM._glow(Color(1.0, 0.45, 0.12), 2.6)
		"cloth":
			var c := RM._paint(Color.WHITE, 0.85, 0.0)
			c.cull_mode = BaseMaterial3D.CULL_DISABLED
			return c
		"art":
			var sh := Shader.new()
			sh.code = ART
			var sm := ShaderMaterial.new()
			sm.shader = sh
			return sm
	return BP.material(m)   # (the goodies: food, china, steel... as the props have them)


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var k := {}
		_awning(k, look)
		_sign(k, look)
		_case_goods(k)
		_window_goods(k, look)
		_plinth(k)
		_till(k)
		_loaves(k)
		_rack(k)
		_oven(k)
		_pictures(k)
		_lamps(k)
		var mesh := ArrayMesh.new()
		var names: Array = k.keys()
		names.sort()
		for m: String in names:
			var st: SurfaceTool = k[m]
			st.index()
			st.generate_normals()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
		_cache[look] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	for at: Vector3 in [Vector3(-2.6, 3.1, 3.0), Vector3(2.8, 3.1, 3.2), Vector3(-0.5, 3.1, -3.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 0.75
		l.omni_range = 5.5
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.position = at
		root.add_child(l)
	var glow := OmniLight3D.new()   # (the oven's mouths)
	glow.name = "OvenGlow"
	glow.light_color = Color(1.0, 0.5, 0.2)
	glow.light_energy = 0.5
	glow.omni_range = 2.5
	glow.light_specular = 0.0
	glow.light_volumetric_fog_energy = 0.0
	glow.position = Vector3((OVEN[0] + OVEN[1]) * 0.5, 0.9, OVEN[2] + 0.5)
	root.add_child(glow)


static func _f(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# ---- outside

# A striped awning with a scalloped valance, over the windows and the door.
static func _awning(k: Dictionary, look: int) -> void:
	var st := _s(k, "cloth")
	var hd := D * 0.5
	var hi := 3.55
	var lo := 3.15
	var out := 1.3
	var stripe := Color(STRIPE[look])
	var n := 31
	var x0 := -W * 0.5 + 0.15
	var wd := (W - 0.3) / n
	var at := func(x: float, f: float) -> Vector3:   # (f: 0 at the wall, 1 at the edge; the cloth sags a little)
		return Vector3(x, lerpf(hi, lo, f) - sin(f * PI) * 0.05, hd + 0.02 + out * f)
	for i in n:
		var col := stripe if i % 2 == 0 else CREAM
		var xa := x0 + i * wd
		var xb := xa + wd
		P.grp(st)
		for s in 4:
			var f0 := s / 4.0
			var f1 := (s + 1) / 4.0
			CP._quad(st, at.call(xa, f0), at.call(xb, f0), at.call(xb, f1), at.call(xa, f1), col, Vector3.UP)
		# the valance: a scallop hanging from the front edge
		var top0: Vector3 = at.call(xa, 1.0)
		var top1: Vector3 = at.call(xb, 1.0)
		var pts := []
		for s in 7:
			var u := s / 6.0
			pts.append(top0.lerp(top1, u) + Vector3(0, -0.14 - sin(u * PI) * 0.1, 0))
		for s in 6:
			CP._quad(st, top0.lerp(top1, s / 6.0), top0.lerp(top1, (s + 1) / 6.0), pts[s + 1], pts[s], col, Vector3.BACK)
	P.grp0(st)
	# the iron arms that hold it out
	var iron := _s(k, "iron")
	for x: float in [-6.0, -1.6, 2.2, 6.0]:
		P.tube(iron, [Vector3(x, 2.75, hd + 0.02), Vector3(x, 3.0, hd + out * 0.6), Vector3(x, lo - 0.02, hd + out - 0.02)], 0.018, Color(0.15, 0.15, 0.16), 6)


# The sign over the door: a painted board, edged, with the name in chocolate brown and a cupcake on top.
static func _sign(k: Dictionary, look: int) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var paint := _s(k, "paint")
	var hd := D * 0.5
	var c := Vector3(DOOR_X, H + 1.03, hd + 0.05)
	P.sb(paint, c, Vector3(3.6, 0.66, 0.06), 0.02, CREAM)
	P.sb(paint, c + Vector3(0, 0, -0.005), Vector3(3.72, 0.78, 0.05), 0.02, Color(STRIPE[look]).darkened(0.1))
	var letters := _s(k, "gloss")
	TF._text_flat(letters, "Bri's Bakery", Vector3(c.x, c.y - 0.15, c.z + 0.033), 0.3, 3.2, CHOC, 0.5)
	var goods := _s(k, "food")
	_mini_cupcake(goods, Vector3(DOOR_X, H + 1.57, hd + 0.0), 3.2, Color(0.97, 0.6, 0.74), Color(STRIPE[look]))


# ---- the goodies (tiny and cheap: a case holds dozens)

static func _mini_cupcake(st: SurfaceTool, at: Vector3, s: float, frost: Color, case_col: Color) -> void:
	P.into(st, Transform3D(Basis().scaled(Vector3.ONE * s), at), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, _f(case_col, BP.MATT)], [0.034, 0.0], [0.045, 0.052], [0.047, 0.056, _f(Color(0.85, 0.6, 0.32), BP.CRUST)],
				[0.049, 0.064, _f(frost, BP.ICING)], [0.04, 0.08], [0.042, 0.09], [0.026, 0.108], [0.012, 0.126], [0.0, 0.13]], Vector3.ZERO, 8)
		P.blob(t, Vector3(0, 0.124, 0), Vector3(0.011, 0.011, 0.011), _f(Color(0.8, 0.05, 0.1), BP.GLOSS), 0.0, 0.0, Color(-1, 0, 0), 3))


static func _mini_donut(st: SurfaceTool, at: Vector3, icing: Color, tilt := 0.0) -> void:
	var dough := _f(Color(0.86, 0.6, 0.32), BP.CRUST)
	var prof := []
	for i in 9:
		var a := -PI * 0.5 + i * PI / 4.0
		var top := sin(a) > 0.05 or (i == 2)
		var r := 0.022 * (1.08 if top else 1.0)
		prof.append([0.046 + cos(a) * r, 0.022 + sin(a) * r, _f(icing, BP.ICING) if top else dough])
	P.into(st, Transform3D(Basis(Vector3.RIGHT, tilt), at), func(t: SurfaceTool) -> void: P.lathe(t, prof, Vector3.ZERO, 12))


static func _mini_tart(st: SurfaceTool, at: Vector3, fruit: Color) -> void:
	var crust := _f(Color(0.88, 0.64, 0.34), BP.CRUST)
	P.into(st, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, 0.0, crust], [0.05, 0.0], [0.058, 0.03], [0.054, 0.034], [0.048, 0.026, _f(Color(0.98, 0.92, 0.7), BP.ICING)], [0.0, 0.028]], Vector3.ZERO, 12)
		for i in 5:
			var a := TAU * i / 5.0
			P.blob(t, Vector3(cos(a) * 0.026, 0.024, sin(a) * 0.026), Vector3(0.012, 0.01, 0.012), _f(fruit, BP.GLOSS), 0.0, 0.0, Color(-1, 0, 0), 3)
		P.blob(t, Vector3(0, 0.026, 0), Vector3(0.013, 0.011, 0.013), _f(fruit, BP.GLOSS), 0.0, 0.0, Color(-1, 0, 0), 3))


static func _mini_macarons(st: SurfaceTool, at: Vector3, cols: Array) -> void:
	for i in cols.size():
		var c: Color = cols[i]
		var y := i * 0.034
		P.into(st, Transform3D(Basis(Vector3.UP, i * 0.7), at + Vector3(0, y, 0)), func(t: SurfaceTool) -> void:
			P.lathe(t, [[0.0, 0.0, _f(c, BP.MATT)], [0.026, 0.0], [0.03, 0.008], [0.028, 0.012, _f(Color(0.98, 0.95, 0.9), BP.ICING)], [0.027, 0.02, _f(c, BP.MATT)],
					[0.03, 0.024], [0.022, 0.032], [0.0, 0.034]], Vector3.ZERO, 10))


static func _mini_slice(st: SurfaceTool, at: Vector3, yaw: float, sponge: Color, icing: Color) -> void:
	# a wedge of layer cake on its side: two sponge layers, cream between, icing over the top and the back
	var r := 0.11
	var a := 0.55
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var pts := [Vector3.ZERO, Vector3(sin(-a * 0.5), 0, cos(-a * 0.5)) * r, Vector3(sin(a * 0.5), 0, cos(a * 0.5)) * r]
	var layers := [[0.0, 0.03, _f(sponge, BP.SPONGE)], [0.03, 0.042, _f(Color(0.98, 0.94, 0.86), BP.ICING)], [0.042, 0.072, _f(sponge, BP.SPONGE)], [0.072, 0.086, _f(icing, BP.ICING)]]
	var mid: Vector3 = (pts[0] + pts[1] + pts[2]) / 3.0
	P.into(st, xf, func(t: SurfaceTool) -> void:
		for l: Array in layers:
			var y0: float = l[0]
			var y1: float = l[1]
			var col: Color = l[2]
			P.grp(t)
			for i in 3:
				var p0: Vector3 = pts[i]
				var p1: Vector3 = pts[(i + 1) % 3]
				var out: Vector3 = ((p0 + p1) * 0.5 - mid).normalized()
				CP._quad(t, p0 + Vector3(0, y0, 0), p1 + Vector3(0, y0, 0), p1 + Vector3(0, y1, 0), p0 + Vector3(0, y1, 0), col, out)
		P.grp(t)
		CP._tri(t, pts[0] + Vector3(0, 0.086, 0), pts[1] + Vector3(0, 0.086, 0), pts[2] + Vector3(0, 0.086, 0), _f(icing, BP.ICING), Vector3.UP)
		P.grp0(t)
		P.blob(t, (pts[1] + pts[2]) * 0.45 + Vector3(0, 0.086, 0), Vector3(0.014, 0.014, 0.014), _f(Color(0.85, 0.08, 0.12), BP.GLOSS), 0.0, 0.0, Color(-1, 0, 0), 3))


static func _loaf(st: SurfaceTool, at: Vector3, yaw: float, l: float, crust: Color) -> void:
	P.into(st, Transform3D(Basis(Vector3.UP, yaw), at), func(t: SurfaceTool) -> void:
		P.blob(t, Vector3.ZERO, Vector3(l * 0.5, l * 0.22, l * 0.26), _f(crust, BP.CRUST), 0.06, yaw * 3.0, _f(crust.darkened(0.15), BP.CRUST), 4)
		for s in 3:   # scored slashes
			var x := (s - 1) * l * 0.25
			P.tube(t, [Vector3(x - l * 0.07, l * 0.4, -l * 0.12), Vector3(x + l * 0.07, l * 0.41, l * 0.12)], l * 0.025, _f(Color(0.96, 0.86, 0.64), BP.MATT), 4))


# The glass case: its panes, a glass shelf, and rows of little cakes, tarts, donuts and macarons.
static func _case_goods(k: Dictionary) -> void:
	var glass := _s(k, "glass")
	var x0: float = CASE[0] + 0.01
	var x1: float = CASE[1] - 0.04
	var z0: float = CASE[2] + 0.02
	var z1: float = CASE[3] - 0.04
	var y0 := CASE_LO + 0.04
	var y1 := CASE_HI
	CP._quad(glass, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Color.WHITE, Vector3.BACK)
	CP._quad(glass, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Color.WHITE, Vector3.UP)
	CP._quad(glass, Vector3(x1 - 0.005, y0, z0), Vector3(x1 - 0.005, y1, z0), Vector3(x1 - 0.005, y1, z1), Vector3(x1 - 0.005, y0, z1), Color.WHITE, Vector3.RIGHT)
	var mid := y0 + 0.28
	CP._quad(glass, Vector3(x0, mid, z0), Vector3(x0, mid, z1), Vector3(x1, mid, z1), Vector3(x1, mid, z0), Color.WHITE, Vector3.UP)
	var food := _s(k, "food")
	var pinks := [Color(0.97, 0.6, 0.74), Color(0.82, 0.7, 0.95), Color(0.98, 0.95, 0.88), Color(0.55, 0.85, 0.72), Color(0.4, 0.22, 0.12)]
	var n := 12
	for i in n:
		var x := lerpf(x0 + 0.14, x1 - 0.14, float(i) / (n - 1))
		var c: Color = pinks[i % pinks.size()]
		match i % 4:
			0: _mini_cupcake(food, Vector3(x, y0, z0 + 0.2), 1.0, c, Color(0.98, 0.96, 0.92))
			1: _mini_tart(food, Vector3(x, y0, z0 + 0.22), Color(0.85, 0.08, 0.14) if i % 3 == 0 else Color(0.35, 0.3, 0.75))
			2: _mini_slice(food, Vector3(x, y0, z0 + 0.15), 0.2 * i, Color(0.4, 0.24, 0.14) if i % 3 else Color(0.95, 0.85, 0.6), c)
			3: _mini_macarons(food, Vector3(x, y0, z0 + 0.22), [c, pinks[(i + 2) % 5], pinks[(i + 1) % 5]])
		match (i + 2) % 3:
			0: _mini_donut(food, Vector3(x, mid + 0.002, z0 + 0.24), c)
			1: _mini_cupcake(food, Vector3(x, mid + 0.002, z0 + 0.22), 0.9, pinks[(i + 3) % 5], Color(0.55, 0.78, 0.9))
			2: _mini_tart(food, Vector3(x, mid + 0.002, z0 + 0.24), Color(0.98, 0.75, 0.2))
	# the price cards, little white tents along the front
	var paint := _s(k, "paint")
	for i in n:
		var x := lerpf(x0 + 0.14, x1 - 0.14, float(i) / (n - 1))
		var c := Vector3(x, y0, z1 - 0.05)
		if i % 2 == 1:
			continue
		CP._quad(paint, c + Vector3(-0.03, 0, 0.01), c + Vector3(0.03, 0, 0.01), c + Vector3(0.03, 0.04, 0), c + Vector3(-0.03, 0.04, 0), Color(0.98, 0.97, 0.94), Vector3(0, 0.25, 1).normalized())


# The window displays: a cake stand of cupcakes on the left, a stacked donut and macaron tower on the right.
static func _window_goods(k: Dictionary, look: int) -> void:
	var hd := D * 0.5
	var china := _s(k, "china")
	var food := _s(k, "food")
	var y := 0.62
	# a three-tier stand
	var c := Vector3(-3.6, y, hd - T - 0.5)
	P.lathe(china, [[0.0, 0.0, Color(0.97, 0.97, 0.96)], [0.12, 0.0], [0.12, 0.015], [0.02, 0.03], [0.02, 0.82], [0.0, 0.84]], c, 16)
	for t: Array in [[0.08, 0.34], [0.36, 0.26], [0.62, 0.18]]:
		var ty: float = t[0]
		var r: float = t[1]
		P.lathe(china, [[0.0, ty, Color(0.97, 0.97, 0.96)], [r, ty], [r + 0.01, ty + 0.025], [r - 0.01, ty + 0.03], [0.0, ty + 0.012]], c, 24)
		var m := maxi(3, int(TAU * r / 0.15))
		for i in m:
			var a := TAU * i / m
			_mini_cupcake(food, c + Vector3(cos(a) * (r - 0.06), ty + 0.012, sin(a) * (r - 0.06)), 1.0, Color(0.97, 0.6, 0.74) if i % 2 == 0 else Color(0.82, 0.7, 0.95), Color(STRIPE[look]))
	# loaves either side of it
	for s: float in [-1.0, 1.0]:
		_loaf(food, Vector3(-3.6 + s * 1.0, y + 0.06, hd - T - 0.5), 0.4 * s, 0.32, Color(0.78, 0.5, 0.24))
	# the right window: a donut tower on a board, macarons in a pyramid
	var r0 := Vector3(3.4, y, hd - T - 0.5)
	P.tube(food, [r0, r0 + Vector3(0, 0.5, 0)], 0.012, _f(Color(0.8, 0.62, 0.4), BP.MATT), 6)
	var ic := [Color(0.97, 0.6, 0.74), Color(0.82, 0.7, 0.95), Color(0.98, 0.85, 0.3), Color(0.98, 0.95, 0.88), Color(0.4, 0.22, 0.12), Color(0.97, 0.6, 0.74)]
	for i in 6:
		_mini_donut(food, r0 + Vector3(0, i * 0.075, 0), ic[i])
	var m0 := Vector3(4.6, y, hd - T - 0.5)
	var mc := [Color(0.97, 0.6, 0.74), Color(0.55, 0.85, 0.72), Color(0.82, 0.7, 0.95), Color(0.98, 0.85, 0.3)]
	for row in 3:
		var cnt := 3 - row
		for i in cnt:
			var x := (i - (cnt - 1) * 0.5) * 0.07
			_mini_macarons(food, m0 + Vector3(x, row * 0.07, 0), [mc[(row + i) % 4], mc[(row + i + 1) % 4]])


# The cake under the dome on the plinth: three tiers, piped borders, a strawberry on top.
static func _plinth(k: Dictionary) -> void:
	var c := ISLAND + Vector3(0, 0.92 - FLOOR, 0)
	var china := _s(k, "china")
	P.lathe(china, [[0.0, 0.0, Color(0.97, 0.97, 0.96)], [0.16, 0.0], [0.16, 0.015], [0.04, 0.03], [0.035, 0.1], [0.3, 0.11], [0.3, 0.125], [0.0, 0.125]], c, 24)
	var food := _s(k, "food")
	var y := c.y + 0.125
	var cols := [Color(0.98, 0.95, 0.9), Color(0.97, 0.75, 0.82), Color(0.98, 0.95, 0.9)]
	var r := 0.24
	for i in 3:
		var h := 0.12 - i * 0.015
		P.lathe(food, [[0.0, y, _f(cols[i], BP.ICING)], [r, y], [r, y + h - 0.01], [r - 0.012, y + h], [0.0, y + h]], Vector3(c.x, 0, c.z), 24)
		P.lathe(food, [[r - 0.002, y + 0.005, _f(Color(0.9, 0.45, 0.6), BP.ICING)], [r + 0.012, y + 0.012], [r + 0.012, y + 0.022], [r - 0.002, y + 0.03]], Vector3(c.x, 0, c.z), 24)
		y += h
		r -= 0.07
	P.blob(food, Vector3(c.x, y, c.z), Vector3(0.03, 0.03, 0.03), _f(Color(0.82, 0.08, 0.12), BP.GLOSS), 0.05, 0.0, Color(-1, 0, 0), 5)
	var glass := _s(k, "glass")
	var prof := []
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		prof.append([0.31 * cos(a), c.y + 0.125 + 0.5 * sin(a)])
	prof.append([0.0, c.y + 0.63])
	CP._lathe(glass, prof, 28, CP._flat(Color.WHITE), Vector3(c.x, 0, c.z))
	P.blob(glass, Vector3(c.x, c.y + 0.63, c.z), Vector3(0.03, 0.03, 0.03), Color.WHITE, 0.0, 0.0, Color(-1, 0, 0), 4)


# A cash register on the till counter, and a tip jar.
static func _till(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var brass := _s(k, "brass")
	var c := Vector3((CASE[1] - 1.9) * 0.5, 1.03, (CASE[2] + CASE[3]) * 0.5 - 0.05)
	P.sb(brass, c + Vector3(0, 0.08, 0), Vector3(0.42, 0.16, 0.34), 0.02, Color(0.8, 0.62, 0.3))
	P.sb(brass, c + Vector3(0, 0.2, -0.08), Vector3(0.38, 0.12, 0.18), 0.02, Color(0.78, 0.6, 0.28), Basis(Vector3.RIGHT, -0.5))
	P.sb(paint, c + Vector3(0, 0.33, -0.12), Vector3(0.22, 0.1, 0.04), 0.01, Color(0.15, 0.15, 0.16))
	for r in 3:
		for i in 4:
			P.lathe(paint, [[0.0, 0.0, CREAM], [0.014, 0.0], [0.014, 0.012], [0.0, 0.014]], c + Vector3(-0.12 + i * 0.08, 0.22 + r * 0.03, 0.02 + r * 0.05), 8)
	var glass := _s(k, "glass")
	CP._lathe(glass, [[0.0, 0.0], [0.06, 0.0], [0.065, 0.14], [0.055, 0.15]], 16, CP._flat(Color.WHITE), c + Vector3(0.38, 0.0, 0.08))


# Loaves on the shelves over the back counter.
static func _loaves(k: Dictionary) -> void:
	var food := _s(k, "food")
	var crusts := [Color(0.78, 0.5, 0.24), Color(0.62, 0.36, 0.17), Color(0.86, 0.62, 0.34)]
	var i := 0
	for y: float in [1.55, 2.1]:
		var x := -6.0
		while x < -3.45:
			var l := 0.28 + 0.06 * ((i * 7) % 3)
			_loaf(food, Vector3(x + l * 0.5, y, 0.29), 0.0, l, crusts[i % 3])
			x += l + 0.06
			i += 1
	# and baguettes standing in a basket at the end of the counter
	var wood := _s(k, "paint")
	var b0 := Vector3(-1.3, 0.99, 0.42)
	P.lathe(wood, [[0.0, 0.0, Color(0.74, 0.56, 0.32)], [0.13, 0.0], [0.16, 0.3], [0.14, 0.3], [0.11, 0.02], [0.0, 0.02]], b0, 14)
	for j in 5:
		var a := TAU * j / 5.0
		var lean := Vector3(cos(a) * 0.12, 1.0, sin(a) * 0.12).normalized()
		var foot := b0 + Vector3(cos(a) * 0.05, 0.03, sin(a) * 0.05)
		P.tube(food, [foot, foot + lean * 0.6], 0.03, _f(Color(0.82, 0.56, 0.28), BP.CRUST), 6)


# Trays on the cooling rack, rolls and buns on them.
static func _rack(k: Dictionary) -> void:
	var steel := _s(k, "steel")
	var food := _s(k, "food")
	var x := -W * 0.5 + T + 0.29
	for i in 5:
		var y := 0.42 + i * 0.36
		for z: float in [-3.85, -2.35]:
			P.sb(steel, Vector3(x, y + 0.012, z), Vector3(0.46, 0.02, 1.3), 0.006, Color(0.6, 0.61, 0.63))
			if (i + int(z)) % 2 == 1:
				continue
			for r in 2:
				for c in 5:
					var at := Vector3(x - 0.1 + r * 0.2, y + 0.022, z - 0.5 + c * 0.25)
					P.blob(food, at, Vector3(0.07, 0.05, 0.07), _f(Color(0.85, 0.58, 0.28) if i % 2 == 0 else Color(0.62, 0.38, 0.2), BP.CRUST), 0.05, float(c + r * 5),
							Color(-1, 0, 0), 4)


# The oven's two mouths: iron doors with handles and a little window glowing, a thermometer, a peel leaning on it.
static func _oven(k: Dictionary) -> void:
	var iron := _s(k, "iron")
	var ember := _s(k, "ember")
	var brass := _s(k, "brass")
	var z: float = OVEN[2] + 0.02
	for cx: float in [1.45, 3.55]:
		P.sb(iron, Vector3(cx, 1.05, z + 0.02), Vector3(1.4, 0.62, 0.05), 0.02, Color(0.14, 0.14, 0.15))
		P.sb(ember, Vector3(cx, 1.12, z + 0.048), Vector3(0.6, 0.16, 0.01), 0.005, Color.WHITE)
		P.tube(brass, [Vector3(cx - 0.4, 0.86, z + 0.05), Vector3(cx - 0.4, 0.86, z + 0.1), Vector3(cx + 0.4, 0.86, z + 0.1), Vector3(cx + 0.4, 0.86, z + 0.05)], 0.014, Color(0.82, 0.64, 0.3), 6)
		P.into(brass, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cx, 1.6, z)), func(t: SurfaceTool) -> void:   # (a thermometer's dial, facing out)
			P.lathe(t, [[0.0, 0.0, Color(0.85, 0.7, 0.35)], [0.07, 0.0], [0.07, 0.025], [0.0, 0.03]], Vector3.ZERO, 14))
	var wood := _s(k, "paint")
	P.sb(wood, Vector3(0.15, 1.2, OVEN[2] + 0.25), Vector3(0.05, 1.9, 0.04), 0.01, Color(0.7, 0.52, 0.32), Basis(Vector3.RIGHT, 0.12))
	P.sb(wood, Vector3(0.15, 0.25, OVEN[2] + 0.33), Vector3(0.36, 0.3, 0.02), 0.04, Color(0.72, 0.54, 0.33), Basis(Vector3.RIGHT, 0.12))


# Framed pictures of desserts: a cupcake, a donut, a slice of cake, an ice-cream cone, macarons, a croissant
# (ART draws them; a picture's design is its vertex colour's red, times 8).
const PICTURES := [
	[Vector3(6.21, 2.2, 1.4), Vector3.LEFT, 0], [Vector3(6.21, 2.2, 4.95), Vector3.LEFT, 1],
	[Vector3(-6.21, 2.3, 1.1), Vector3.RIGHT, 2], [Vector3(-6.21, 2.3, 2.45), Vector3.RIGHT, 3],
	[Vector3(-2.3, 2.0, 0.13), Vector3.BACK, 4], [Vector3(2.7, 1.85, 0.13), Vector3.BACK, 5],
	[Vector3(-3.6, 2.0, -0.13), Vector3.FORWARD, 0],
]


static func _pictures(k: Dictionary) -> void:
	var frame := _s(k, "gloss")
	var art := _s(k, "art")
	for p: Array in PICTURES:
		var at: Vector3 = p[0]
		var n: Vector3 = p[1]
		var side := Vector3.UP.cross(n).normalized()
		var bas := Basis(side, Vector3.UP, n)
		P.sb(frame, at, Vector3(0.78, 0.98, 0.04), 0.012, Color(0.93, 0.85, 0.62), bas)
		var c := at + n * 0.022
		var hw := 0.32
		var hh := 0.42
		var col := Color(float(p[2]) / 8.0 + 0.01, 0, 0)
		art.set_color(col)
		art.set_normal(n)
		for v: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:   # (clockwise seen from the front)
			art.set_uv(Vector2(v[0], v[1]))
			art.add_vertex(c + side * hw * v[0] + Vector3.UP * hh * v[1])


# Pendant lamps: a fluted glass shade on a cord, a warm bulb.
static func _lamps(k: Dictionary) -> void:
	var paint := _s(k, "paint")
	var bulb := _s(k, "bulb")
	for at: Vector3 in [Vector3(-4.3, 0, 2.1), Vector3(-1.2, 0, 4.0), Vector3(1.9, 0, 3.0), Vector3(4.6, 0, 4.0), Vector3(-0.6, 0, -2.4), Vector3(2.6, 0, -2.4)]:
		var top := H - 0.29
		var y := 2.75
		P.tube(paint, [Vector3(at.x, top, at.z), Vector3(at.x, y + 0.3, at.z)], 0.006, Color(0.12, 0.12, 0.12), 4)
		P.lathe(paint, [[0.0, y + 0.26, CREAM], [0.04, y + 0.25], [0.2, y + 0.005], [0.22, y], [0.2, y + 0.06], [0.05, y + 0.26], [0.04, y + 0.3], [0.0, y + 0.3]],
				Vector3(at.x, 0, at.z), 16)
		P.blob(bulb, Vector3(at.x, y - 0.02, at.z), Vector3(0.05, 0.06, 0.05), Color.WHITE, 0.0, 0.0, Color(-1, 0, 0), 4)


# The pictures: UV -1..1 over the canvas, a mat round it, the design by COLOR.r * 8. Flat, cheerful, original.
const ART := """
shader_type spatial;
render_mode diffuse_burley;
float sd_circle(vec2 p, vec2 c, float r) { return length(p - c) - r; }
float sd_box(vec2 p, vec2 c, vec2 b) { vec2 d = abs(p - c) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sd_ell(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float fill(float d, float px) { return 1.0 - smoothstep(-px, px, d); }
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
void fragment() {
	vec2 q = UV;
	vec2 p = q * vec2(0.76, 1.0);   // (the canvas is taller than wide: p is in canvas widths)
	int design = int(COLOR.r * 8.0 + 0.5);
	float px = fwidth(p.y) * 1.2;
	vec3 bgs[6] = vec3[](vec3(0.99, 0.86, 0.9), vec3(0.85, 0.94, 0.98), vec3(0.98, 0.94, 0.82), vec3(0.88, 0.96, 0.88), vec3(0.94, 0.89, 0.99), vec3(0.99, 0.91, 0.82));
	vec3 col = bgs[design % 6];
	// soft dots on the background
	vec2 g = fract(p * 5.0) - 0.5;
	col = mix(col, col * 1.06, fill(length(g) - 0.12, 0.02));
	vec3 ink = vec3(0.3, 0.17, 0.1);
	if (design == 0) {          // a cupcake
		float wrap = sd_box(p, vec2(0.0, -0.42), vec2(0.26 - (p.y + 0.42) * 0.25, 0.2));
		vec3 stripes = mix(vec3(0.4, 0.75, 0.85), vec3(0.98), step(0.5, fract(p.x * 8.0)));
		col = mix(col, stripes, fill(wrap, px));
		float fr = min(min(sd_ell(p, vec2(0.0, -0.16), vec2(0.34, 0.12)), sd_ell(p, vec2(0.0, 0.02), vec2(0.26, 0.11))), sd_ell(p, vec2(0.0, 0.17), vec2(0.16, 0.1)));
		col = mix(col, vec3(0.97, 0.62, 0.76), fill(fr, px));
		col = mix(col, vec3(0.99, 0.82, 0.88), fill(fr + 0.05, px) * step(0.0, p.y + p.x * 0.4 - 0.05) * 0.5);
		col = mix(col, vec3(0.82, 0.08, 0.14), fill(sd_circle(p, vec2(0.0, 0.33), 0.07), px));
		for (int i = 0; i < 9; i++) {
			vec2 c = vec2(h21(vec2(float(i), 1.0)) - 0.5, h21(vec2(float(i), 2.0)) * 0.4 - 0.2) * vec2(0.5, 1.0);
			col = mix(col, vec3(0.3, 0.7, 0.95) * (0.6 + 0.6 * h21(vec2(float(i), 3.0))), fill(sd_box(p, c, vec2(0.025, 0.008)), px) * fill(fr, px));
		}
	} else if (design == 1) {   // a donut
		float d = abs(length(p) - 0.27) - 0.17;
		col = mix(col, vec3(0.86, 0.6, 0.32), fill(d, px));
		float ice = abs(length(p) - 0.27) - 0.14 + 0.02 * sin(atan(p.y, p.x) * 9.0);
		col = mix(col, vec3(0.97, 0.6, 0.74), fill(ice, px));
		for (int i = 0; i < 22; i++) {
			float a = float(i) * 2.4;
			float r = 0.2 + 0.14 * h21(vec2(float(i), 5.0));
			vec2 c = vec2(cos(a), sin(a)) * r;
			vec3 sc = vec3(h21(vec2(float(i), 6.0)), h21(vec2(float(i), 7.0)), h21(vec2(float(i), 8.0))) * 0.6 + 0.4;
			col = mix(col, sc, fill(sd_box(p, c, vec2(0.025, 0.008)), px) * fill(ice, px));
		}
	} else if (design == 2) {   // a slice of layer cake
		vec2 r = p - vec2(-0.05, -0.2);
		float wedge = max(max(-r.y, r.y - 0.45), max(r.x - 0.32 + r.y * 0.0, -r.x - 0.3 + r.y * 0.9));
		float layer = fract((r.y) / 0.15);
		vec3 lay = mix(vec3(0.45, 0.26, 0.14), vec3(0.98, 0.93, 0.84), step(0.72, layer));
		col = mix(col, lay, fill(wedge, px));
		col = mix(col, vec3(0.98, 0.93, 0.84), fill(max(wedge, -(r.y - 0.4)), px));
		col = mix(col, vec3(0.82, 0.08, 0.14), fill(sd_circle(p, vec2(0.0, 0.33), 0.07), px));
		col = mix(col, vec3(0.97, 0.97, 0.98), fill(sd_ell(p, vec2(0.0, -0.24), vec2(0.42, 0.06)), px) * step(p.y, -0.22));
	} else if (design == 3) {   // an ice-cream cone
		vec2 r = p - vec2(0.0, -0.05);
		float cone = max(r.y, abs(r.x) - (r.y + 0.6) * 0.32);
		cone = max(cone, -r.y - 0.6);
		vec2 w = vec2(r.x + r.y, r.x - r.y) * 14.0;
		vec3 waf = vec3(0.86, 0.62, 0.32) * (0.85 + 0.15 * step(0.15, min(abs(fract(w.x) - 0.5), abs(fract(w.y) - 0.5))));
		col = mix(col, waf, fill(cone, px));
		col = mix(col, vec3(0.62, 0.88, 0.74), fill(sd_circle(p, vec2(0.0, 0.08), 0.21), px));
		col = mix(col, vec3(0.97, 0.62, 0.76), fill(sd_circle(p, vec2(0.0, 0.32), 0.18), px));
		col = mix(col, vec3(0.82, 0.08, 0.14), fill(sd_circle(p, vec2(0.04, 0.5), 0.05), px));
	} else if (design == 4) {   // a stack of macarons
		vec3 mc[4] = vec3[](vec3(0.97, 0.62, 0.76), vec3(0.62, 0.88, 0.74), vec3(0.8, 0.7, 0.95), vec3(0.98, 0.84, 0.35));
		for (int i = 0; i < 4; i++) {
			vec2 c = vec2(0.0, -0.42 + float(i) * 0.24);
			float shell = sd_ell(p, c, vec2(0.3, 0.1));
			col = mix(col, mc[i], fill(shell, px));
			col = mix(col, vec3(0.98, 0.95, 0.9), fill(sd_box(p, c, vec2(0.27, 0.018)), px));
		}
	} else {                    // a croissant
		for (int i = -3; i <= 3; i++) {
			float t = float(i) / 3.0;
			vec2 c = vec2(t * 0.34, -0.05 + (1.0 - t * t) * 0.1 - abs(t) * 0.08);
			float s = 0.16 - abs(t) * 0.07;
			col = mix(col, mix(vec3(0.86, 0.56, 0.24), vec3(0.95, 0.75, 0.42), 0.5 + 0.5 * cos(float(i) * 1.3)), fill(sd_ell(p, c, vec2(s * 0.7, s)), px));
		}
	}
	// the mat and a thin inner line
	float edge = max(abs(q.x), abs(q.y));
	col = mix(col, vec3(0.98, 0.96, 0.92), smoothstep(0.88 - px, 0.88 + px, edge));
	col = mix(col, ink * 2.0, (1.0 - smoothstep(0.004, 0.004 + px, abs(edge - 0.88))) * 0.6);
	ALBEDO = lin(col);
	ROUGHNESS = 0.7;
}
"""
