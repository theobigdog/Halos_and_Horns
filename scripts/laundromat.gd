# The Infernal Laundromat (hollow_buildings.gd kind "laundromat"; Ted, Dec 11: one of the twelve holy/unholy buildings,
# "infernal laundromat (walk-in)"). A current-day coin laundry run by demons, 9 x 11 m, flat-roofed behind a parapet:
# a glass shopfront under a name board, a pair of glazed doors (DoorKit, propped open outward), a casement thrown wide
# on the left (an escape: open_windows), a steel back door (propped open inward). Inside (laundromat_inside.gd): a row
# of front-loading washers down the left wall, a back-to-back island of them down the middle under a bare folding top,
# stacked dryers down the right wall, a bare folding counter, a change machine, a "lost souls" bin, gang seating of
# moulded plastic chairs under the window, a horned clock over the back door, cracked tiles and scorch marks. Every
# porthole shows slow, churning suds in a shader (lm_suds). Machines, chairs and bins are structure; tops stay bare
# (Ted's Market rule: maps place the possessable props: no baskets, bottles or clothes are built in).
#   look 0  "Wash & Damnation": soot-black brick, ember red, black enamel machines, ember-red suds, red-black tiles;
#   look 1  "Spin Cycle of Torment": a rundown 70s coin-op: brown brick, a striped awning, wood panelling, harvest
#           gold and avocado machines, brimstone-yellow suds, orange tiles;
#   look 2  "The Agitator": neon night: dark render, pink and teal neon (steady), white machines, crimson suds,
#           black and white tiles, an OPEN sign in the window;
#   look 3  "Next to Godliness" (the heavenly counterpart): white and gold, marble, gilt portholes, cloud suds, a halo
#           on the clock instead of horns, no scorches.
# Bld materials: only other kinds' (MusicStore 300+, HouseKit 400+, the HollowBuildings set). Dressing materials:
# HouseKit's (K.dmat) and this file's own (material()): "lm_suds" (the portholes), "lm_glow" (lamps, displays and neon:
# unshaded and steady, at most 0.86 as seen: under the glow threshold), "lm_decal" (scorches and cracks, mixed over
# what they lie on, pulled toward the camera in the vertex stage so they never fight the surface under them).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const F10 = preload("res://scripts/finish2_b10.gd")
const IN = preload("res://scripts/laundromat_inside.gd")
const SR = preload("res://scripts/shop_roofs.gd")

const W := 9.0
const D := 11.0
const H := 3.8          # the walls' height to the roof
# The roof (Dec 14: each shop a roof of its own): a corrugated-iron gable, its ridge running front to back so the shop
# shows a gable to the street; a louvred ventilator along the ridge, the dryers' stacks through the right slope, a
# round louvre in the front gable. First guesses: pitch 0.5, the eaves and the gable ends out 0.3.
const PITCH_R := 0.5
const OH := 0.3
const ROOF_TH := 0.1
const Y_EDGE := H + 0.13                 # the sheet's top surface over the side walls' outer faces (clear of the string course)
const RIDGE := Y_EDGE + HW * PITCH_R      # the ridge's top surface (x = 0)
const VENT_Z := 3.0                      # the ridge ventilator runs z -VENT_Z..VENT_Z
const LOUVRE_Y := H + 1.3                # the round louvre in the front gable
# the iron per look (alpha: how much rust): rusted, painted rust-orange, night blue, white
const ROOF_COL := [Color("#5d524d", 0.22), Color("#b0703a", 0.3), Color("#6d7c93", 0.07), Color("#eceef0", 0.0)]
const T := 0.25
const FLOOR := 0.15
const CEIL := 3.55      # the ceiling's underside
const HW := W * 0.5
const HD := D * 0.5
# [side, u, width, sill, head, 0 shut / 1 thrown wide open] (house_kit's window list)
const DISPLAY := ["front", -1.75, 4.6, 0.55, 2.75, 0]   # the shopfront: one big fixed pane under a transom light
const SIDE_WIN := ["left", 3.85, 1.1, 1.0, 2.3, 1]      # a casement thrown wide (a way out)
const DOOR := [2.3, 1.6, 2.6]                           # u, width, head
const BACK := [0.0, 1.0, 2.25]                          # the back door: u, width, head
const SIGN := [-4.13, 4.13, 2.97, 3.62]                   # the name board: x from, to, y from, to
const TRANSOM := 2.2
const NAMES := ["WASH & DAMNATION", "SPIN CYCLE OF TORMENT", "THE AGITATOR", "NEXT TO GODLINESS"]
const SLOGANS := ["COIN LAUNDRY  -  OPEN 24/7/ETERNITY", "COIN-OP LAUNDRY  -  SINCE 1666", "SELF SERVICE  -  ALL NIGHT, EVERY NIGHT",
		"SELF SERVICE LAUNDRY  -  SPOTLESS SOULS"]
const GLASS_WORDS := ["WASH  -  DRY  -  FOLD  -  REPENT", "WASH  -  DRY  -  FOLD  -  FAR OUT", "WASH  -  DRY  -  FOLD  -  24 HRS",
		"WASH  -  DRY  -  FOLD  -  FORGIVE"]
const BACK_PLATE := ["STAFF & THE DAMNED ONLY", "STAFF ONLY", "STAFF ONLY. YES, EVEN AT NIGHT.", "STAFF & CHERUBS ONLY"]


# The look's colours and materials. HB: hollow_buildings.gd (passed in: it preloads this script).
static func pal(look: int, HB) -> Dictionary:
	match look:
		0:
			return {"wall_m": MS.BRICK_CLEAN, "wall": Color("#2c1a17"), "trim": Color("#2a2523"), "base_m": HB.STONE, "base": Color("#2e2a28"),
				"in_m": HB.PLASTER, "inner": Color("#3a2b28"), "skirt": Color("#8e2416"), "ceil": Color("#231d1c"),
				"floor_m": K.TILE, "floor": Color("#7a2219", 0.18), "roof": Color("#4a4644"), "step": Color("#4a4441"),
				"door": Color("#2b2624"), "frame": Color("#3a3431"), "metal": DK.IRON, "board": Color("#1d1a19"), "ink": Color("#d8431f"),
				"border": Color("#5a514c"), "body": Color("#1f1c1c"), "body2": Color("#2a1a18"), "panel": Color("#121010"),
				"ring_m": "steel", "ring": Color("#b9b4ae"), "accent": Color("#b8321f"), "chair": Color("#9e2a1c"), "top_m": HB.STONE,
				"top": Color("#2a2624"), "fix": Color("#262220"), "glow": Color(1.0, 0.62, 0.42), "light": Color(1.0, 0.55, 0.35),
				"suds": 0, "scorch": 1.0, "cracks": 1.0, "face": Color("#d9cdb5"), "hands": Color("#8e2416"),
				"note_bg": Color("#1d1615"), "note_ink": Color("#e2552a"), "display": Color(0.95, 0.25, 0.12)}
		1:
			return {"wall_m": MS.BRICKW, "wall": Color("#8c5a3e"), "trim": Color("#e8d9b0"), "base_m": HB.STONE, "base": Color("#6e665e"),
				"in_m": K.BEAD, "inner": Color("#8a5a32"), "skirt": Color("#4a3020"), "ceil": Color("#efe4c8"),
				"floor_m": K.TILE, "floor": Color("#d0802f", 0.55), "roof": Color("#8f8a84"), "step": Color("#a9a49a"),
				"door": Color("#6b4a2c"), "frame": Color("#e8d9b0"), "metal": DK.BRASS, "board": Color("#efe2bf"), "ink": Color("#b5481c"),
				"border": Color("#6b4a2c"), "body": Color("#c99a2e"), "body2": Color("#7c8a35"), "panel": Color("#4a3020"),
				"ring_m": "steel", "ring": Color("#c9c6bf"), "accent": Color("#d0661e"), "chair": Color("#d0661e"), "top_m": HB.TIMBER,
				"top": Color("#a87b4f"), "fix": Color("#e9dcc0"), "glow": Color(1.0, 0.9, 0.72), "light": Color(1.0, 0.86, 0.66),
				"suds": 1, "scorch": 0.5, "cracks": 1.0, "face": Color("#f1e6c8"), "hands": Color("#4a3020"),
				"note_bg": Color("#f2e6c4"), "note_ink": Color("#6b3a1a"), "display": Color(1.0, 0.45, 0.12)}
		2:
			return {"wall_m": MS.BRICK_CLEAN, "wall": Color("#3d3350"), "trim": Color("#15131a"), "base_m": HB.STONE, "base": Color("#1f1d24"),
				"in_m": HB.PLASTER, "inner": Color("#2e2440"), "skirt": Color("#15131a"), "ceil": Color("#1b1722"),
				"floor_m": K.TILE, "floor": Color("#e6e4ea", 0.1), "roof": Color("#4a4650"), "step": Color("#55525a"),
				"door": Color("#15131a"), "frame": Color("#15131a"), "metal": Color(0.75, 0.76, 0.78), "board": Color("#0e0d12"),
				"ink": Color("#ff4fa8"), "border": Color("#2de0d0"), "body": Color("#e9ecef"), "body2": Color("#dfe3e8"),
				"panel": Color("#1b1a20"), "ring_m": "steel", "ring": Color("#c9ccd1"), "accent": Color("#ff4fa8"), "chair": Color("#2bb8ad"),
				"top_m": HB.STONE, "top": Color("#1d1b22"), "fix": Color("#22202a"), "glow": Color(0.92, 0.84, 1.0), "light": Color(0.86, 0.62, 1.0),
				"suds": 2, "scorch": 0.6, "cracks": 1.0, "face": Color("#15131a"), "hands": Color("#ff4fa8"),
				"note_bg": Color("#15131a"), "note_ink": Color("#2de0d0"), "display": Color(0.18, 0.9, 0.82)}
	return {"wall_m": MS.PLASTERW, "wall": Color("#f3efe7"), "trim": Color("#f8f5ee"), "base_m": HB.STONE, "base": Color("#dcd6ca"),
		"in_m": HB.PLASTER, "inner": Color("#f6f7fa"), "skirt": Color("#c9a24a"), "ceil": Color("#dfeaf6"),
		"floor_m": HB.MARBLE, "floor": Color("#efebe4"), "roof": Color("#c9cdd2"), "step": Color("#d8d4cc"),
		"door": Color("#f4f1ea"), "frame": Color("#c9a24a"), "metal": DK.BRASS, "board": Color("#fbf8f1"), "ink": Color("#a57d28"),
		"border": Color("#8fc3ea"), "body": Color("#f7f5f0"), "body2": Color("#eef3f8"), "panel": Color("#dfe7ef"),
		"ring_m": "gilt", "ring": Color("#d8b65e"), "accent": Color("#8fc3ea"), "chair": Color("#8fc3ea"), "top_m": HB.MARBLE,
		"top": Color("#f3f0ea"), "fix": Color("#f7f4ee"), "glow": Color(1.0, 0.97, 0.9), "light": Color(1.0, 0.96, 0.88),
		"suds": 3, "scorch": 0.0, "cracks": 0.0, "face": Color("#fbf8f1"), "hands": Color("#a57d28"),
		"note_bg": Color("#eaf3fb"), "note_ink": Color("#2c4a6e"), "display": Color(0.45, 0.75, 0.95)}


static func ops(HB) -> Dictionary:
	return {
		"front": [HB._op(DISPLAY[1], DISPLAY[2], DISPLAY[3], DISPLAY[4]), HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door")],
		"left": [HB._op(SIDE_WIN[1], SIDE_WIN[2], SIDE_WIN[3], SIDE_WIN[4])],
		"right": [],
		"back": [HB._op(BACK[0], BACK[1], FLOOR, BACK[2], "door")],
	}


# The doors (DoorKit, the same specs in build() and dress()): a pair of glazed shop doors with push bars, opening out
# and propped right back against the front; a steel back door, panelled, propped open inward against the back wall.
static func doors(look: int) -> Array:
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	var fr := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	fr.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "glazed", "leaves": 2, "swing": 1.0, "open": -1.0, "exterior": true, "bars": Vector2i(1, 1), "hardware": "push",
		"col": c["door"], "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"], "casing_in": [0.085, 0.04],
		"casing_out": [0.085, 0.03], "clear": [0.06, 0.06]}, true)
	var bk := DK.on_wall("back", W, D, BACK[0], FLOOR, T)
	bk.merge({"side": "back", "u": BACK[0], "w": BACK[1], "h": float(BACK[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "panel", "panels": 4, "leaves": 1, "hinge": 1.0, "swing": -1.0, "open": -1.0, "exterior": true, "hardware": "lever",
		"col": Color(c["door"]).lightened(0.06), "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"],
		"casing_in": [0.075, 0.035], "casing_out": [0.075, 0.03], "clear": [0.06, 0.06]}, true)
	return [DK.make(fr), DK.make(bk)]


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var c := pal(look, HB)
	var op := ops(HB)
	var dd := doors(look)
	var trim: Color = c["trim"]
	# the walls up to the eaves; a footing band; the gables and the roof; a string course where the roof is
	b.shell(c["wall_m"], W, D, 0.0, H, K.holes(op), c["wall"], trim, null, true, T, true, MS.PAINT)
	b.shell(c["base_m"], W + 0.08, D + 0.08, 0.0, 0.45, K.bands(op, 0.0, dd, 1, DK, 0), c["base"], trim, null, false, 0.24, false)
	_roof(b, c, look)
	b.shell(MS.PAINT, W + 0.06, D + 0.06, H - 0.02, H + 0.1, {}, Color(trim).darkened(0.08), trim, null, false, 0.22, false)
	K.shut_window(b, W, D, DISPLAY)
	K.window_collide(b, W, D, SIDE_WIN)
	for d: Dictionary in dd:
		DK.collide(b, d)
	# the ceiling (the roof is over it), the floor
	b.ab(MS.PAINT_CLEAN, Vector3(-HW + T, CEIL, -HD + T), Vector3(HW - T, H, HD - T), c["ceil"])
	b.ab(c["floor_m"], Vector3(-HW + T, 0.0, -HD + T), Vector3(HW - T, FLOOR, HD - T), c["floor"])
	# the doorsteps
	HB._step(b, DOOR[0], HD, 2.2, c["step"])
	b.ab(HB.PAVED, Vector3(BACK[0] - 0.75, 0.0, -HD - 0.55), Vector3(BACK[0] + 0.75, 0.1, -HD), c["step"])
	# the name board over the shopfront: a moulded surround, the board in it (the words are dress()'s)
	b.ab(MS.PAINT, Vector3(SIGN[0] - 0.1, SIGN[2] - 0.08, HD), Vector3(SIGN[1] + 0.1, SIGN[3] + 0.08, HD + 0.07), c["border"], false)
	b.ab(MS.PAINT_CLEAN, Vector3(SIGN[0], SIGN[2], HD + 0.05), Vector3(SIGN[1], SIGN[3], HD + 0.11), c["board"], false)
	b.solid(Vector3(SIGN[0] - 0.1, SIGN[2] - 0.08, HD), Vector3(SIGN[1] + 0.1, SIGN[3] + 0.08, HD + 0.11))
	if look == 1:   # (the 70s awning over the shopfront: something to bump into, as drawn)
		var a0 := Vector3(0.0, 2.84, HD + 0.03)
		var a1 := Vector3(0.0, 2.42, HD + 0.95)
		var dir := (a1 - a0).normalized()
		var bas := Basis(Vector3.RIGHT, Vector3.RIGHT.cross(dir) * -1.0, dir).orthonormalized()
		b.cbox(Vector3(-1.86, (a0.y + a1.y) * 0.5, (a0.z + a1.z) * 0.5), Vector3(5.08, 0.05, a0.distance_to(a1)), bas)
	_inside_shell(b, HB, look, op, dd)
	IN.build(b, look, HB, c)


# Linings: plaster (panelling in the 70s) on every wall, a skirting, a cornice band under the ceiling; each runs 2 mm
# into the doors' casings (house_kit.bands).
static func _inside_shell(b, HB, look: int, op: Dictionary, dd: Array) -> void:
	var c := pal(look, HB)
	b.shell(c["in_m"], W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, CEIL - 0.004, K.bands(op, 0.06, dd, -1, DK, 2), c["inner"], c["trim"], null, false, 0.012, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.12, K.bands(op, 0.14, dd, -1, DK, 3), c["skirt"], c["skirt"], null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, CEIL - 0.12, CEIL - 0.01, {}, c["skirt"], c["skirt"], null, false, 0.045, false)


# ---------------------------------------------------------------- the dressing

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	if not _cache.has(look):
		var k := {}
		for d: Dictionary in doors(look):
			DK.draw(k, d)
		K.window(k, W, D, SIDE_WIN, c["trim"], Vector2i(2, 3))
		_shop_window(k, look, c)
		_sign(k, look, c)
		_vents(k, look, c)
		_roof_kit(k, look, c)
		_back_plate(k, look, c)
		match look:
			0: _outside_hell(k, c)
			1: _outside_70s(k, c)
			2: _outside_neon(k, c)
			_: _outside_heaven(k)
		_outside_marks(k, look, c)
		IN.dress(k, look, c)
		_cache[look] = commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	for at: Vector3 in IN.LAMPS:
		K.light(root, at + Vector3(0, -0.35, 0), c["light"], 0.62, 6.0)


# (Ted, Dec 14: in the hell and 70s looks "the outside brick looks washed out from a distance".) The fix (joints
# filtered round their true width, not widened by a pixel's width far off) is in the music store's shared brick now,
# so every building that uses it keeps its brick's colour at range. material("lm_brick") / ("lm_brick_clean") are that
# shared brick (fx_warmup still names them).
static func brick_material(wall_m: int) -> ShaderMaterial:
	return MS.material(wall_m, false)


const UV_BUCKETS := ["lm_suds", "lm_decal"]


# Buckets into one mesh: the house kit's materials and this laundromat's own.
static func commit(k: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		if m == F10.BAGS:   # (finish2_b10.gd's own: normals and materials of theirs)
			F10.put(mesh, k[m])
			continue
		var st: SurfaceTool = k[m]
		if m in UV_BUCKETS:
			st.commit(mesh)   # (normals and UVs set as drawn)
		else:
			st.generate_normals()
			st.index()
			st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m))
	return mesh


# The shopfront: one big pane between an aluminium frame, a transom bar with the transom light over it and a mullion
# under it; the words on the transom light, printed in the glass (read the right way from the street, mirrored inside).
static func _shop_window(k: Dictionary, look: int, c: Dictionary) -> void:
	var x0: float = DISPLAY[1] - DISPLAY[2] * 0.5 + 0.014
	var x1: float = DISPLAY[1] + DISPLAY[2] * 0.5 - 0.014
	var y0: float = DISPLAY[3] + 0.014
	var y1: float = DISPLAY[4] - 0.014
	var z := HD - 0.07
	var frame: Color = Color(0.72, 0.73, 0.75) if look != 1 else Color("#8a6a3a")
	if look == 0 or look == 2:
		frame = Color(0.13, 0.12, 0.12)
	elif look == 3:
		frame = Color("#c9a24a")
	var steel := K.s(k, "steel")
	P.hbox(steel, Vector3((x0 + x1) * 0.5, y0 + 0.03, z), Vector3(x1 - x0, 0.06, 0.09), frame)
	P.hbox(steel, Vector3((x0 + x1) * 0.5, y1 - 0.03, z), Vector3(x1 - x0, 0.06, 0.088), frame)
	for x: float in [x0 + 0.03, x1 - 0.03]:
		P.hbox(steel, Vector3(x, (y0 + y1) * 0.5, z), Vector3(0.06, y1 - y0 - 0.12, 0.086), frame)
	P.hbox(steel, Vector3((x0 + x1) * 0.5, TRANSOM, z), Vector3(x1 - x0 - 0.12, 0.05, 0.07), frame)
	P.hbox(steel, Vector3(DISPLAY[1], (y0 + 0.06 + TRANSOM - 0.025) * 0.5, z), Vector3(0.05, TRANSOM - 0.025 - y0 - 0.06, 0.07), frame)
	P.hbox(K.s(k, "glass"), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), Vector3(x1 - x0 - 0.1, y1 - y0 - 0.1, 0.012), Color.WHITE)
	# the words, in the glass's middle plane, both ways
	var ink: Color = [Color("#e8e2d8"), Color("#f2e6c4"), Color("#2de0d0"), Color("#c9a24a")][look]
	var st := K.s(k, "gloss")
	var mid := (x0 + x1) * 0.5
	CS().text(st, GLASS_WORDS[look], Transform3D(Basis(), Vector3(mid, 2.42, z)), 0.13, x1 - x0 - 0.5, ink)
	CS().text(st, GLASS_WORDS[look], Transform3D(Basis(Vector3.UP, PI), Vector3(mid, 2.42, z)), 0.13, x1 - x0 - 0.5, ink)


static func CS() -> GDScript:
	return load("res://scripts/computer_shop.gd")


# The name board's words and the slogan under them (flat lettering a hair off the board's face; neon at night).
static func _sign(k: Dictionary, look: int, c: Dictionary) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var z := HD + 0.119   # (the board is a looks-only box: it grows 4 mm)
	var mid: float = (SIGN[0] + SIGN[1]) * 0.5
	var st: SurfaceTool = K.s(k, ["gloss", "gloss", "lm_glow", "gilt"][look])
	var ink: Color = c["ink"]
	TF._text_flat(st, NAMES[look], Vector3(mid, 3.2, z), 0.3, SIGN[1] - SIGN[0] - 0.4, ink)
	var slog: Color = Color(ink).lerp(c["board"], 0.25) if look != 2 else Color(c["border"])
	TF._text_flat(K.s(k, "lm_glow") if look == 2 else K.s(k, "gloss"), SLOGANS[look], Vector3(mid, 3.04, z), 0.09, SIGN[1] - SIGN[0] - 1.4, slog)


# The dryers' vent hoods on the right wall outside, one over each stack (louvred steel), soot over them in hell.
# The gables front and back, the corrugated sheet, barge boards, the ridge's cap and its ventilator (a painted box
# under a little roof of its own; its louvres are dress()'s), and the dryers' stacks (to bump into).
static func _roof(b, c: Dictionary, look: int) -> void:
	var trim: Color = c["trim"]
	var gy := func(x: float) -> float: return SR.gable_y(x, HW, Y_EDGE, PITCH_R)
	for side: String in ["front", "back"]:
		SR.infill(b, c["wall_m"], side, W, D, [Vector2(-HW, H), Vector2(HW, H), Vector2(HW, gy.call(HW) - 0.07), Vector2(0.0, RIDGE - 0.07),
				Vector2(-HW, gy.call(-HW) - 0.07)], T, c["wall"])
	var z0 := -HD - OH
	var z1 := HD + OH
	var rc: Color = ROOF_COL[look]
	SR.gable_z(b, K.TIN, HW, OH, Y_EDGE, PITCH_R, z0, z1, ROOF_TH, rc)
	# barge boards under the sheet's ends (the two halves of one end differ in thickness: they cross at the apex)
	var ye := Y_EDGE - OH * PITCH_R
	for zz: float in [z1 + 0.03, z0 - 0.03]:
		for sx: float in [-1.0, 1.0]:
			var th := 0.05 if sx < 0.0 else 0.064
			SR.rake(b, MS.PAINT, Vector3(sx * (HW + OH), ye - 0.1, zz), Vector3(0.0, RIDGE - 0.1, zz), Vector3.BACK, Vector2(th, 0.22), trim)
	# the ridge's cap either side of the ventilator
	for r: Array in [[z0 - 0.02, -VENT_Z + 0.01], [VENT_Z - 0.01, z1 + 0.02]]:
		b.box(MS.PAINT, Vector3(0.0, RIDGE - 0.04, (float(r[0]) + float(r[1])) * 0.5), Vector3(0.34, 0.12, float(r[1]) - float(r[0])), Color(rc.darkened(0.15), rc.a), false)
	b.ab(MS.PAINT, Vector3(-0.45, RIDGE - 0.4, -VENT_Z), Vector3(0.45, RIDGE + 0.36, VENT_Z), trim)
	SR.gable_z(b, K.TIN, 0.45, 0.16, RIDGE + 0.4, PITCH_R, -VENT_Z - 0.15, VENT_Z + 0.15, 0.06, rc)
	# the stacks: one per pair of dryers, up through the right slope
	for i in range(0, IN.DRY_N, 2):
		var z: float = IN.DRY_Z0 + i * IN.PITCH
		var y: float = gy.call(STACK_X)
		b.cbox(Vector3(STACK_X, y + 0.45, z), Vector3(0.26, 0.9, 0.26))


const STACK_X := 3.15


static func _vents(k: Dictionary, look: int, c: Dictionary) -> void:
	var steel := K.s(k, "steel")
	var col := Color(0.62, 0.63, 0.64) if look != 3 else Color(0.92, 0.9, 0.86)
	for i in IN.DRY_N:
		var z: float = IN.DRY_Z0 + i * IN.PITCH
		var at := Vector3(HW, 2.25, z)
		P.hbox(steel, at + Vector3(0.05, 0, 0), Vector3(0.1, 0.24, 0.24), col)
		for j in 3:
			P.hbox(K.s(k, "iron"), at + Vector3(0.102, -0.07 + j * 0.07, 0), Vector3(0.006, 0.022, 0.2), col.darkened(0.45))
		if float(c["scorch"]) > 0.0:
			decal(k, Vector3(HW + 0.003, 2.6, z), Vector3.RIGHT, Vector2(0.5, 0.75), 0, 0.17 + i * 0.13, 0.55 * float(c["scorch"]))


# On the roof: the ventilator's louvres, the dryers' stacks with their caps, the round louvre in the front gable.
static func _roof_kit(k: Dictionary, look: int, c: Dictionary) -> void:
	var iron := K.s(k, "iron")
	var slat: Color = Color(c["trim"]).darkened(0.25)
	for sx: float in [-1.0, 1.0]:
		for j in 5:
			var y := RIDGE - 0.3 + j * 0.13
			P.hbox(iron, Vector3(sx * 0.47, y, 0.0), Vector3(0.05, 0.022, VENT_Z * 2.0 - 0.1), slat, Basis(Vector3.BACK, sx * 0.6))
	var steel := K.s(k, "steel")
	var col := Color(0.62, 0.63, 0.64) if look != 3 else Color(0.92, 0.9, 0.86)
	for i in range(0, IN.DRY_N, 2):
		var z: float = IN.DRY_Z0 + i * IN.PITCH
		var y := SR.gable_y(STACK_X, HW, Y_EDGE, PITCH_R)
		P.lathe(steel, [[0.0, -0.05, col], [0.11, -0.05], [0.11, 0.82], [0.105, 0.82], [0.0, 0.82]], Vector3(STACK_X, y, z), 14)
		P.lathe(steel, [[0.0, 0.88, col], [0.13, 0.88], [0.2, 0.9], [0.2, 0.92], [0.0, 1.0]], Vector3(STACK_X, y, z), 14)
		for a in 3:
			var d := Vector3(cos(a * TAU / 3.0), 0, sin(a * TAU / 3.0))
			P.hbox(steel, Vector3(STACK_X, y + 0.86, z) + d * 0.1, Vector3(0.012, 0.08, 0.012), col.darkened(0.2))
		if float(c["scorch"]) > 0.0:
			P.lathe(K.s(k, "paint"), [[0.0, 0.0, Color(0.08, 0.07, 0.07)], [0.104, 0.0], [0.104, 0.12], [0.0, 0.12]], Vector3(STACK_X, y + 0.71, z), 14)
	# the round louvre: a ring, slats across it
	var at := Vector3(0.0, LOUVRE_Y, HD)
	var ring: Color = c["trim"]
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)   # (the lathe's up turned to +z)
	P.into(K.s(k, "paint"), xf, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.36, -0.01, ring], [0.42, -0.01], [0.42, 0.05], [0.36, 0.05], [0.36, -0.01]], Vector3.ZERO, 28)
		P.lathe(t, [[0.365, 0.005, Color(0.06, 0.06, 0.07)], [0.0, 0.005]], Vector3.ZERO, 28), true)
	for j in 5:
		var y := -0.26 + j * 0.13
		var half := sqrt(maxf(0.36 * 0.36 - y * y, 0.0))
		P.hbox(iron, at + Vector3(0.0, y, 0.035), Vector3(half * 2.0, 0.025, 0.06), slat, Basis(Vector3.RIGHT, -0.6))


# A plate by the back door, outside.
static func _back_plate(k: Dictionary, look: int, c: Dictionary) -> void:
	var at := Vector3(BACK[0] + 1.15, 1.55, -HD - 0.004)
	var bas := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)
	P.hbox(K.s(k, "paint"), at - Vector3(0, 0, 0.004), Vector3(0.78, 0.2, 0.008), c["note_bg"], bas)
	CS().text(K.s(k, "gloss"), BACK_PLATE[look], Transform3D(bas, at + Vector3(0, -0.025, -0.0085)), 0.05, 0.7, c["note_ink"])


# Hell: horns rising from the parapet's front corners, iron spikes along the front coping, an ember line under the
# board, small horns on the board's ends.
static func _outside_hell(k: Dictionary, c: Dictionary) -> void:
	var bone := Color("#d9cdb5")
	for sx: float in [-1.0, 1.0]:
		var x := sx * (HW + OH - 0.15)
		CS().horn(K.s(k, "gloss"), Vector3(x, SR.gable_y(x, HW, Y_EDGE, PITCH_R) - 0.05, HD + OH - 0.1), Vector3(sx * 0.5, 1.0, 0.25), Vector3(-sx, 0.2, 0.0), 1.15, 0.17, bone, Color("#2a1a16"))
	# iron spikes up the front gable's two slopes, standing straight up off the sheet's edge
	for sx: float in [-1.0, 1.0]:
		for i in 6:
			var x := sx * lerpf(3.9, 0.45, i / 5.0)
			P.lathe(K.s(k, "iron"), [[0.0, 0.0, Color(0.16, 0.14, 0.13)], [0.045, 0.0], [0.04, 0.02], [0.0, 0.3]], Vector3(x, SR.gable_y(x, HW, Y_EDGE, PITCH_R) - 0.02, HD + OH - 0.08), 8)
	P.hbox(K.s(k, "lm_glow"), Vector3(0.0, SIGN[2] - 0.1, HD + 0.075), Vector3(SIGN[1] - SIGN[0], 0.02, 0.02), Color(0.92, 0.32, 0.1))
	_board_horns(k, Color("#d9cdb5"), Color("#2a1a16"))


static func _board_horns(k: Dictionary, tip: Color, root: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		CS().horn(K.s(k, "gloss"), Vector3(sx * (SIGN[1] + 0.02), SIGN[3] + 0.02, HD + 0.08), Vector3(sx * 0.5, 1.0, 0.1), Vector3(-sx, 0.3, 0.0), 0.42, 0.06, tip, root)


# The 70s: a striped canvas awning on iron arms over the shopfront, small horns on the board.
static func _outside_70s(k: Dictionary, c: Dictionary) -> void:
	var cloth := K.s(k, "cloth")
	var a0 := Vector3(0.0, 2.84, HD + 0.03)
	var a1 := Vector3(0.0, 2.42, HD + 0.95)
	var x0 := -4.4
	var x1 := 0.68
	var n := 12
	var stripes := [Color("#d0661e"), Color("#efe2bf"), Color("#7a4a26")]
	var out := (a1 - a0).cross(Vector3.RIGHT).normalized()
	if out.y < 0.0:
		out = -out
	for i in n:
		var xa := lerpf(x0, x1, float(i) / n)
		var xb := lerpf(x0, x1, float(i + 1) / n)
		var col: Color = stripes[i % 3]
		CP._quad(cloth, Vector3(xa, a0.y, a0.z), Vector3(xb, a0.y, a0.z), Vector3(xb, a1.y, a1.z), Vector3(xa, a1.y, a1.z), col, out)
		# the valance: a scalloped drop along the front edge
		var xm := (xa + xb) * 0.5
		CP._quad(cloth, Vector3(xa, a1.y, a1.z), Vector3(xb, a1.y, a1.z), Vector3(xb, a1.y - 0.13, a1.z), Vector3(xa, a1.y - 0.13, a1.z), col, Vector3.BACK)
		CP._tri(cloth, Vector3(xa, a1.y - 0.13, a1.z), Vector3(xb, a1.y - 0.13, a1.z), Vector3(xm, a1.y - 0.2, a1.z), col, Vector3.BACK)
	# the ends (cheeks) and the iron arms under it
	for x: float in [x0, x1]:
		CP._tri(cloth, Vector3(x, a0.y, a0.z), Vector3(x, a1.y, a1.z), Vector3(x, a1.y - 0.13, a1.z), stripes[1], Vector3.LEFT if x < 0.0 else Vector3.RIGHT)
	var iron := K.s(k, "iron")
	for x: float in [-4.3, 0.6]:
		DK.tube(iron, [Vector3(x, 2.25, HD + 0.02), Vector3(x, a1.y - 0.03, a1.z - 0.03)], 0.014, Color(0.18, 0.16, 0.15), 6)
		P.hbox(iron, Vector3(x, 2.25, HD + 0.012), Vector3(0.08, 0.12, 0.024), Color(0.18, 0.16, 0.15))
	_board_horns(k, Color("#e8d9b0"), Color("#4a3020"))


# Neon night: a teal tube round the board on clear posts, horns in black lacquer, an OPEN sign hung in the window.
static func _outside_neon(k: Dictionary, c: Dictionary) -> void:
	var glow := K.s(k, "lm_glow")
	var z := HD + 0.15
	var x0: float = SIGN[0] + 0.07
	var x1: float = SIGN[1] - 0.07
	var y0: float = SIGN[2] + 0.06
	var y1: float = SIGN[3] - 0.06
	var loop := []
	var r := 0.08
	for corner: Array in [[x1 - r, y1 - r, 0.0], [x0 + r, y1 - r, 90.0], [x0 + r, y0 + r, 180.0], [x1 - r, y0 + r, 270.0]]:
		for j in 5:
			var a := deg_to_rad(float(corner[2]) + 90.0 * j / 4.0)
			loop.append(Vector3(float(corner[0]) + cos(a) * r, float(corner[1]) + sin(a) * r, z))
	loop.append(loop[0])
	DK.tube(glow, loop, 0.012, c["border"], 6, false, false)
	for p: Vector2 in [Vector2(x0 + 0.6, y1), Vector2(x1 - 0.6, y1), Vector2(x0 + 0.6, y0), Vector2(x1 - 0.6, y0)]:
		DK.tube(K.s(k, "glass"), [Vector3(p.x, p.y, HD + 0.115), Vector3(p.x, p.y, z)], 0.006, Color.WHITE, 5)
	_board_horns(k, Color("#1a1820"), Color("#0e0d12"))
	# the OPEN sign: a dark backer on two chains from the transom bar, the word and a border in red neon (steady)
	var at := Vector3(-3.0, 1.62, HD - 0.24)
	P.hbox(K.s(k, "gloss"), at, Vector3(0.72, 0.34, 0.03), Color(0.06, 0.05, 0.07))
	for sx: float in [-1.0, 1.0]:
		DK.tube(K.s(k, "iron"), [at + Vector3(sx * 0.3, 0.17, 0), Vector3(at.x + sx * 0.3, TRANSOM - 0.03, at.z)], 0.004, Color(0.6, 0.6, 0.62), 4)
	var red := Color(1.0, 0.24, 0.2)
	CS().text(glow, "OPEN", Transform3D(Basis(), at + Vector3(0, -0.07, 0.0175)), 0.16, 0.56, red)
	CS().text(glow, "24 HRS", Transform3D(Basis(Vector3.UP, PI), at + Vector3(0, -0.04, -0.0175)), 0.09, 0.56, c["border"])
	for e: Array in [[Vector3(0, -0.14, 0), Vector3(0.672, 0.012, 0.012)], [Vector3(0, 0.14, 0), Vector3(0.672, 0.012, 0.012)],
			[Vector3(-0.33, 0, 0), Vector3(0.012, 0.268, 0.012)], [Vector3(0.33, 0, 0), Vector3(0.012, 0.268, 0.012)]]:
		P.hbox(glow, at + (e[0] as Vector3) + Vector3(0, 0, 0.022), e[1], red)


# Heaven: a gilt halo over the board, cloud puffs on the parapet's corners, a gilt line under the board.
static func _outside_heaven(k: Dictionary) -> void:
	CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70.0)), Vector3(0.0, 4.05, HD + 0.3)), 0.38, 0.028, Color("#d8b65e"), 28, 8)
	P.hbox(K.s(k, "gilt"), Vector3(0.0, SIGN[2] - 0.1, HD + 0.075), Vector3(SIGN[1] - SIGN[0], 0.02, 0.02), Color("#d8b65e"))
	var puffs := K.s(k, "paint")
	# cloud puffs resting on the front eaves' corners and on the gable's peak
	for sx: float in [-1.0, 1.0]:
		for p: Array in [[Vector3(4.5, 0.12, HD + 0.05), Vector3(0.36, 0.26, 0.3)], [Vector3(4.05, 0.14, HD + 0.12), Vector3(0.3, 0.2, 0.26)],
				[Vector3(4.55, 0.1, HD - 0.4), Vector3(0.28, 0.2, 0.3)]]:
			var at: Vector3 = p[0]
			var y := SR.gable_y(at.x, HW, Y_EDGE, PITCH_R) + at.y
			P.blob(puffs, Vector3(at.x * sx, y, at.z), p[1], Color(0.98, 0.98, 0.97), 0.05, at.x * sx, Color(1, 1, 1), 6)
	for p: Array in [[Vector3(0.0, RIDGE + 0.16, HD + 0.15), Vector3(0.42, 0.3, 0.34)], [Vector3(0.34, RIDGE + 0.02, HD + 0.2), Vector3(0.3, 0.22, 0.28)],
			[Vector3(-0.32, RIDGE + 0.04, HD + 0.1), Vector3(0.3, 0.22, 0.28)]]:
		P.blob(puffs, p[0], p[1], Color(0.98, 0.98, 0.97), 0.05, (p[0] as Vector3).x + 7.0, Color(1, 1, 1), 6)


# Scorches and cracks on the outside walls (none in heaven): over the shopfront, on the right pier, on the back.
static func _outside_marks(k: Dictionary, look: int, c: Dictionary) -> void:
	var s: float = c["scorch"]
	var cr: float = c["cracks"]
	if s > 0.0:
		decal(k, Vector3(-2.6, 4.05, HD + 0.003), Vector3.BACK, Vector2(1.3, 0.9), 0, 0.31, 0.6 * s)
		decal(k, Vector3(3.85, 1.2, HD + 0.003), Vector3.BACK, Vector2(0.7, 1.1), 0, 0.77, 0.5 * s)
		decal(k, Vector3(-2.2, 1.6, -HD - 0.003), Vector3.FORWARD, Vector2(1.2, 1.6), 0, 0.53, 0.55 * s)
	if cr > 0.0:
		decal(k, Vector3(0.95, 1.7, HD + 0.003), Vector3.BACK, Vector2(0.6, 1.2), 1, 0.12, 0.8 * cr)
		decal(k, Vector3(-HW - 0.003, 1.3, -1.5), Vector3.LEFT, Vector2(1.6, 1.0), 1, 0.66, 0.8 * cr)
		decal(k, Vector3(2.6, 2.9, -HD - 0.003), Vector3.FORWARD, Vector2(1.4, 1.0), 1, 0.41, 0.8 * cr)


# ---------------------------------------------------------------- shared drawing

# A decal (lm_decal): a square of `size` on a face, `n` out of it (up for a floor), centre `at` (a few mm off the
# face). kind 0 scorch, 1 crack; seed 0..1 picks its shape; a how strong.
static func decal(k: Dictionary, at: Vector3, n: Vector3, size: Vector2, kind: int, seed: float, a: float, turn := 0.0) -> void:
	var st: SurfaceTool = CS().uv_st(k, "lm_decal")
	var right := Vector3.UP.cross(n)
	if right.length() < 0.1:
		right = Vector3.RIGHT
	right = right.normalized().rotated(n, turn)
	var up := n.cross(right).normalized()
	var hx := right * size.x * 0.5
	var hy := up * size.y * 0.5
	CS().uv_quad(st, at - hx - hy, at + hx - hy, at + hx + hy, at - hx + hy, n, Vector2(0, 0), Vector2(1, 1), Color(float(kind), seed, 0.0, a))


# A disc with UVs (0..1 across it, v up the face), facing `n`: the portholes' suds.
static func uv_disc(st: SurfaceTool, at: Vector3, n: Vector3, r: float, seg: int, col: Color) -> void:
	var ax := Vector3.UP.cross(n)
	if ax.length() < 0.1:
		ax = Vector3.RIGHT
	ax = ax.normalized()
	var ay := n.cross(ax).normalized()
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var pts := [at, at + (ax * cos(a0) + ay * sin(a0)) * r, at + (ax * cos(a1) + ay * sin(a1)) * r]
		var uvs := [Vector2(0.5, 0.5), Vector2(0.5 + 0.5 * cos(a0), 0.5 + 0.5 * sin(a0)), Vector2(0.5 + 0.5 * cos(a1), 0.5 + 0.5 * sin(a1))]
		var order := [0, 1, 2] if ((pts[1] as Vector3) - (pts[0] as Vector3)).cross((pts[2] as Vector3) - (pts[0] as Vector3)).dot(n) < 0.0 else [0, 2, 1]
		for j: int in order:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(uvs[j])
			st.add_vertex(pts[j])


# ---------------------------------------------------------------- materials

const HASH_GLSL := """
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
"""

# The portholes: the drum turning slowly (a turn every ~12 s) with its perforations (faded before they get finer than
# a pixel), the wash sloshing in its lower half (its surface tilts and rolls over 4-30 s), swirling colour in it, a head
# of round bubbles riding the surface and clumps of suds turning with the drum; a dryer (COLOR.b 1) is a hot tumble with
# no water. COLOR.r * 4 the look's colours (0 ember red, 1 brimstone, 2 crimson, 3 cloud), COLOR.g each machine's own
# phase. Unshaded, steady: colours written as seen, at most 0.86 (0.72 linear, under the glow threshold), turned linear
# once; nothing changes brightness faster than ~0.15 Hz.
const SUDS_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
""" + HASH_GLSL + """
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	int pal = int(floor(COLOR.r * 4.0 + 0.5));
	float ph = COLOR.g * 10.0;
	bool dryer = COLOR.b > 0.5;
	float t = TIME;
	vec3 deep = vec3(0.3, 0.03, 0.02);
	vec3 hot = vec3(0.92, 0.36, 0.08);
	vec3 foam = vec3(0.98, 0.68, 0.45);
	vec3 drum = vec3(0.08, 0.06, 0.06);
	if (pal == 1) {
		deep = vec3(0.45, 0.22, 0.03); hot = vec3(0.95, 0.74, 0.2); foam = vec3(0.98, 0.92, 0.6); drum = vec3(0.13, 0.11, 0.08);
	} else if (pal == 2) {
		deep = vec3(0.3, 0.02, 0.09); hot = vec3(0.92, 0.2, 0.28); foam = vec3(1.0, 0.72, 0.86); drum = vec3(0.07, 0.06, 0.09);
	} else if (pal == 3) {
		deep = vec3(0.5, 0.7, 0.92); hot = vec3(0.76, 0.88, 1.0); foam = vec3(1.0, 1.0, 0.98); drum = vec3(0.8, 0.82, 0.86);
	}
	float spin = t * 0.52 + ph;
	float cs = cos(spin);
	float sn = sin(spin);
	vec2 q = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y);
	vec2 g = q * 6.0;
	float fw = length(fwidth(g));
	float hole = 1.0 - smoothstep(0.17, 0.25, length(fract(g) - 0.5));
	vec3 col = drum * (1.0 - 0.45 * hole * (1.0 - smoothstep(0.12, 0.35, fw)));
	float n = vn(q * 2.3 + ph) * 0.6 + vn(q * 5.1 - ph + vec2(t * 0.12, 0.0)) * 0.4;
	vec2 bq = q * 5.0 + vec2(0.0, t * 0.15);
	vec2 bc = floor(bq);
	vec2 bf = fract(bq) - 0.5;
	float br = 0.16 + 0.2 * hh(bc + 3.0);
	vec2 bo = (vec2(hh(bc + 5.0), hh(bc + 9.0)) - 0.5) * 0.4;
	float bd = length(bf - bo);
	float bfw = fwidth(bd) + 0.002;
	float bub = 1.0 - smoothstep(br - bfw, br + bfw, bd);
	float clump = smoothstep(0.5, 0.72, vn(q * 3.0 + vec2(ph, t * 0.07)));
	if (dryer) {
		col = mix(drum, hot, smoothstep(0.3, 0.85, n) * 0.85);
		col = mix(col, foam, clump * (0.55 + 0.45 * bub) * 0.75);
	} else {
		float lvl = -0.08 + 0.08 * sin(t * 0.33 + ph);
		float tilt = 0.24 * sin(t * 0.21 + ph * 1.3);
		float surf = lvl + tilt * p.x + 0.05 * sin(p.x * 3.0 + t * 0.7 + ph);
		float aa = fwidth(p.y) * 1.5 + 0.02;
		float wet = 1.0 - smoothstep(surf - aa, surf + aa, p.y);
		vec3 liq = mix(deep, hot, smoothstep(0.3, 0.75, n));
		float band = 1.0 - smoothstep(0.0, 0.17, abs(p.y - surf));
		col = mix(col, liq, wet);
		float suds = clamp(max(band * (0.55 + 0.45 * bub), clump * bub * wet), 0.0, 1.0);
		col = mix(col, foam, suds);
	}
	col *= mix(1.0, 0.55, smoothstep(0.7, 1.0, r));
	float sheen = (1.0 - smoothstep(0.0, 0.09, abs(length(p - vec2(-0.2, -0.25)) - 0.78))) * smoothstep(0.1, 0.5, p.y - p.x * 0.4);
	col = mix(col, vec3(1.0), sheen * 0.16);
	ALBEDO = pow(clamp(col, 0.0, 1.0) * 0.86, vec3(2.2));
}
"""

# Lamps' diffusers, displays, neon: the vertex colour as seen, steady, at most 0.86 (unshaded).
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
void fragment() {
	ALBEDO = pow(clamp(COLOR.rgb, 0.0, 1.0) * 0.86, vec3(2.2));
}
"""

# Scorches (COLOR.r 0: a soft, ragged soot blotch, darkest in its middle, a brown fringe) and cracks (1: a jagged
# hairline with a branch, its width kept to at least a pixel by fading it out instead of thinning it: no shimmer).
# COLOR.g its shape, COLOR.a how strong. Mixed over the surface (not added), lit; pulled 0.2% of its distance toward
# the camera (its place on screen unchanged), so it never fights the face it lies on.
const DECAL_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, skip_vertex_transform;
""" + HASH_GLSL + """
void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.998;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.0) * 0.3 + vn(p * 4.3 + 13.0) * 0.15;
}
float zig(float x, float s) {   // (straight runs between random heights: a crack's jag)
	return mix(hh(vec2(floor(x), s)), hh(vec2(floor(x) + 1.0, s)), fract(x));
}
void fragment() {
	float seed = COLOR.g * 37.0;
	vec2 p = UV * 2.0 - 1.0;
	float a = 0.0;
	vec3 col = vec3(0.04, 0.03, 0.025);
	if (COLOR.r < 0.5) {
		float d = length(p * vec2(1.0, 0.9));
		float n = fbm(p * 2.6 + seed);
		float m = 1.0 - smoothstep(0.25, 0.95, d + (n - 0.5) * 0.7);
		a = m * (0.55 + 0.45 * fbm(p * 7.0 + seed * 2.0));
		col = mix(vec3(0.22, 0.12, 0.06), vec3(0.03, 0.025, 0.02), smoothstep(0.15, 0.6, m));
	} else {
		float x = p.x;
		float y0 = (fbm(vec2(x * 2.2 + seed, seed)) - 0.5) * 0.9 + (zig(x * 9.0 + seed, 3.0) - 0.5) * 0.2 + (zig(x * 23.0 + seed, 7.0) - 0.5) * 0.07;
		float dist = abs(p.y - y0);
		float bx = x - (hh(vec2(seed, 1.0)) - 0.5) * 0.8;
		float y1 = y0 + bx * (0.6 + 0.6 * hh(vec2(seed, 2.0))) * step(0.0, bx) + (vn(vec2(x * 9.0, seed + 5.0)) - 0.5) * 0.08;
		dist = min(dist, abs(p.y - y1) + step(bx, 0.0) * 9.0 + smoothstep(0.35, 0.6, bx));
		float w = 0.016 * (1.0 - smoothstep(0.5, 1.0, abs(x)));
		float px = fwidth(p.y) + 0.0001;
		float cover = clamp(w / px, 0.0, 1.0);
		a = (1.0 - smoothstep(max(w, px) * 0.5, max(w, px) * 1.5, dist)) * cover * (1.0 - smoothstep(0.75, 1.0, abs(x)));
		col = vec3(0.05, 0.045, 0.04);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	ALPHA = clamp(a * COLOR.a, 0.0, 1.0);
}
"""

static var _mats := {}


static func material(m: String) -> Material:
	if m == "lm_brick" or m == "lm_brick_clean":   # (the shared brick, which fixes its own far joints now)
		return brick_material(MS.BRICK_CLEAN if m == "lm_brick_clean" else MS.BRICKW)
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"lm_suds", "lm_glow", "lm_decal":
			var sm := ShaderMaterial.new()
			var sh: Shader = load("res://scripts/shader_ahead.gd").of({"lm_suds": SUDS_SHADER, "lm_glow": GLOW_SHADER, "lm_decal": DECAL_SHADER}[m])
			sm.shader = sh
			out = sm
		_:
			out = K.dmat(m)
	_mats[m] = out
	return out


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, [SIDE_WIN])
