# The halo café (hollow_buildings.gd kind "halo_cafe"; Ted, Dec 11: one of the twelve holy/unholy buildings, "halo
# café (walk-in, bakery kit)"). A small current-day corner café, 8 x 9 m, flat-roofed behind a parapet: glass
# shopfronts on the front and round the right-hand corner under striped awnings, a glazed door (DoorKit, propped open
# outward), a casement thrown wide on the left (an escape: open_windows), a steel back door (propped open outward), a
# name board in solid capitals (baked from Windows' Bookman Old Style Bold: halo_cafe_lettering.gd) and on the parapet
# the crest: a winged coffee cup under a gilt halo (horns and bat wings in hell). Inside (halo_cafe_inside.gd): the
# espresso bar with its big brass machine (its steam a slow shader puff), the pastry case (bare shelves), the kitchen
# corner from the bakery's kit (range under its hood, three-bowl sink, hand sink, prep bench, refrigerator), a chalk
# menu, café tables and chairs, cloud pendant lamps. Everything is structure; every top and shelf stays bare (Ted's
# Market rule: maps place the possessable props).
#   look 0  "Holy Grounds": white render, gold, sky-blue door, wainscot and awning stripes;
#   look 1  "Golden Hour": warm cream and honey gold, walnut counter, amber lamplight;
#   look 2  "Devil's Brew" (the hell counterpart): soot-black brick, ember red, black iron, horns and bat wings,
#           smoke-cloud lamps with ember undersides, red steam;
#   look 3  "Cloud Nine": sky-blue walls, white and gold, pale lamps.
# Bld materials: only other kinds' (MusicStore 300+, HouseKit 400+, the HollowBuildings set). Dressing materials:
# HouseKit's (K.dmat), the bakery's for the kitchen kit's metals and china (Bakery._mat), and this file's own
# (material()): "hc_steam" (the machine's steam: soft puffs rising in crossed cards, slow, faint, faded edge-on),
# "hc_glow" (the case's light strip and the hell name board: unshaded, steady, at most 0.86 as seen), "hc_cloud"
# (the pendant clouds: lit, their undersides glowing softly, under the glow threshold).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const F10 = preload("res://scripts/finish2_b10.gd")
const IN = preload("res://scripts/halo_cafe_inside.gd")
const LET = preload("res://scripts/halo_cafe_lettering.gd")
const SR = preload("res://scripts/shop_roofs.gd")

const W := 8.0
const D := 9.0
const H := 3.7          # the walls' height to the roof
# The roof (Dec 14: each shop a roof of its own): a barrel vault in standing-seam metal running front to back, out
# over the sides by OH; at the front an arched parapet follows the vault PAR_UP above it and carries the crest on its
# crown; at the back the vault's end is closed by a lunette. First guesses: rise 1.2 m.
const RISE := 1.2
const OH := 0.25
const ROOF_TH := 0.16
const Y_EDGE := H + 0.16     # the vault's top surface over the side walls' outer faces (clear of the string course)
const PAR_UP := 0.38         # the arched parapet's top over the vault's
const VAULT_N := 14
# the metal per look: zinc, gilt, blackened iron, sky blue
const ROOF_COL := [Color("#cfd3d2"), Color("#c49a4c"), Color("#5d5452"), Color("#a6c4e0")]
const T := 0.25
const FLOOR := 0.15
const CEIL := 3.45      # the ceiling's underside
const HW := W * 0.5
const HD := D * 0.5
const TOP := Y_EDGE + RISE + PAR_UP + 0.08   # the coping's top at the arch's crown
# [side, u, width, sill, head, 0 shut / 1 thrown wide open] (house_kit's window list)
const FRONT_WIN := ["front", -1.75, 3.5, 0.5, 2.7, 0]   # the big shopfront left of the door
const FRONT_WIN2 := ["front", 2.8, 1.4, 0.5, 2.7, 0]    # the small one right of it
const SIDE_GLASS := ["right", 1.45, 4.0, 0.5, 2.7, 0]   # round the corner
const SIDE_WIN := ["left", 2.4, 1.1, 1.05, 2.35, 1]     # a casement thrown wide (a way out)
const SHOPFRONTS := [FRONT_WIN, FRONT_WIN2, SIDE_GLASS]
const DOOR := [1.1, 1.0, 2.6]                           # u, width, head
const BACK := [2.6, 1.0, 2.25]                          # the back door: u, width, head
const SIGN := [-3.7, 3.7, 2.98, 3.56]                   # the name board: x from, to, y from, to
const TRANSOM := 2.25
const AWN_HI := 2.86    # the awnings' top edge on the wall...
const AWN_LO := 2.42    # ...and their front edge,
const AWN_OUT := 0.95   # this far out
const CREST := Vector3(0.0, TOP, HD - 0.14)   # the crest's plinth: the middle of its foot on the coping
const NAMES := ["HOLY GROUNDS", "HOLY GROUNDS", "DEVIL'S BREW", "CLOUD NINE"]
const SLOGANS := ["COFFEE  -  PASTRIES  -  BLESSINGS", "GOLDEN HOUR  -  ALL DAY, EVERY DAY", "ESPRESSO  -  REGRET  -  REPEAT",
		"COFFEE SO GOOD IT'S HEAVENLY"]
const GLASS_WORDS := ["FRESHLY GROUND  -  DIVINELY BREWED", "FRESHLY GROUND  -  DIVINELY BREWED", "STRONG ENOUGH TO RAISE THE DEAD",
		"FRESHLY GROUND  -  DIVINELY BREWED"]
const SIDE_WORDS := ["HALO-LUJAH! WE'RE OPEN", "HALO-LUJAH! WE'RE OPEN", "ABANDON DIET, ALL YE WHO ENTER", "HALO-LUJAH! WE'RE OPEN"]
const BACK_PLATE := ["STAFF & SERAPHS ONLY", "STAFF & SERAPHS ONLY", "STAFF ONLY. NO EXIT. (KIDDING.)", "STAFF & SERAPHS ONLY"]


# The look's colours and materials. HB: hollow_buildings.gd (passed in: it preloads this script).
static func pal(look: int, HB) -> Dictionary:
	match look:
		1:
			return {"wall_m": MS.PAINT_CLEAN, "wall": Color("#f1dcb8"), "trim": Color("#fff4e0"), "coping": Color("#c9933a"), "base_m": HB.STONE,
				"base": Color("#c9b291"), "in_m": HB.PLASTER, "inner": Color("#fbefdc"), "wains": Color("#e2b25e"), "rail": Color("#a8742c"),
				"skirt": Color("#7a4e26"), "ceil": Color("#fbe8c8"), "floor_m": K.TILE, "floor": Color("#f2e2c4", 0.82), "roof": Color("#a9a296"),
				"step": Color("#cdbfa6"), "door": Color("#c9933a"), "frame": Color("#fff4e0"), "metal": DK.BRASS, "board": Color("#4a2e1a"),
				"border": Color("#c9933a"), "letter_m": "gilt", "letter": Color("#e2b85e"), "ink": Color("#f3d79a"), "awn": [Color("#fff4e0"), Color("#e0a040")],
				"glass_frame": Color("#a8782e"), "counter": Color("#6b4528"), "panel": Color("#8a5a34"), "bead": Color("#d8a84e"), "top_m": HB.MARBLE,
				"top": Color("#efe6d6"), "brass": Color("#c9963c"), "enamel": Color("#fff4e0"), "chalk_bg": Color("#2a2a26"), "chalk": Color("#f6ecd8"),
				"chalk_frame": Color("#7a4e26"), "chair": Color("#d9a35a"), "cloud": Color("#fff4e2"), "glow": 1, "light": Color(1.0, 0.8, 0.55),
				"steam": Color("#fff6ea"), "hell": false, "puffs": Color("#fff8ec"), "strip": Color(1.0, 0.86, 0.62), "shelf": Color("#8a5a34")}
		2:
			return {"wall_m": MS.BRICK_CLEAN, "wall": Color("#2c1a17"), "trim": Color("#2a2523"), "coping": Color("#8e2416"), "base_m": HB.STONE,
				"base": Color("#2e2a28"), "in_m": HB.PLASTER, "inner": Color("#3a2421"), "wains": Color("#1d1515"), "rail": Color("#8e2416"),
				"skirt": Color("#121010"), "ceil": Color("#1f1716"), "floor_m": K.TILE, "floor": Color("#7a2219", 0.4), "roof": Color("#4a4644"),
				"step": Color("#4a4441"), "door": Color("#8e2416"), "frame": Color("#2a2523"), "metal": DK.IRON, "board": Color("#1d1a19"),
				"border": Color("#5a1a12"), "letter_m": "hc_glow", "letter": Color(1.0, 0.42, 0.14), "ink": Color("#d8431f"),
				"awn": [Color("#151212"), Color("#9e2a1c")], "glass_frame": Color(0.13, 0.12, 0.12), "counter": Color("#1d1a19"), "panel": Color("#3a1a16"),
				"bead": Color("#8e2416"), "top_m": HB.STONE, "top": Color("#2a2624"), "brass": Color("#b8643a"), "enamel": Color("#1a1414"),
				"chalk_bg": Color("#141212"), "chalk": Color("#f0d6c0"), "chalk_frame": Color("#3a1a16"), "chair": Color("#9e2a1c"), "cloud": Color("#3a3433"),
				"glow": 2, "light": Color(1.0, 0.45, 0.25), "steam": Color("#ffd8c8"), "hell": true, "puffs": Color("#2a2523"),
				"strip": Color(1.0, 0.45, 0.2), "shelf": Color("#2a2523")}
		3:
			return {"wall_m": MS.PAINT_CLEAN, "wall": Color("#a9cdec"), "trim": Color("#ffffff"), "coping": Color("#e2c46e"), "base_m": HB.STONE,
				"base": Color("#e3e8ee"), "in_m": HB.PLASTER, "inner": Color("#f4f8fc"), "wains": Color("#ffffff"), "rail": Color("#e2c46e"),
				"skirt": Color("#ffffff"), "ceil": Color("#bfe0fa"), "floor_m": K.TILE, "floor": Color("#eef5fc", 0.88), "roof": Color("#c9cdd2"),
				"step": Color("#e1e4e8"), "door": Color("#ffffff"), "frame": Color("#ffffff"), "metal": DK.BRASS, "board": Color("#ffffff"),
				"border": Color("#e2c46e"), "letter_m": "gilt", "letter": Color("#d8b65e"), "ink": Color("#5a8fc0"), "awn": [Color("#ffffff"), Color("#bcdcf6")],
				"glass_frame": Color("#e2c46e"), "counter": Color("#ffffff"), "panel": Color("#cfe6f8"), "bead": Color("#e2c46e"), "top_m": HB.MARBLE,
				"top": Color("#f6f4f0"), "brass": Color("#d8b65e"), "enamel": Color("#ffffff"), "chalk_bg": Color("#2e3c4a"), "chalk": Color("#f2f6fa"),
				"chalk_frame": Color("#ffffff"), "chair": Color("#cfe6f8"), "cloud": Color("#ffffff"), "glow": 3, "light": Color(0.92, 0.95, 1.0),
				"steam": Color("#ffffff"), "hell": false, "puffs": Color("#ffffff"), "strip": Color(0.9, 0.95, 1.0), "shelf": Color("#ffffff")}
	return {"wall_m": MS.PAINT_CLEAN, "wall": Color("#f5f2ea"), "trim": Color("#fbf8f1"), "coping": Color("#d8b65e"), "base_m": HB.STONE,
		"base": Color("#dcd6ca"), "in_m": HB.PLASTER, "inner": Color("#fbfaf6"), "wains": Color("#a9cdec"), "rail": Color("#d8b65e"),
		"skirt": Color("#8fbfe6"), "ceil": Color("#e2f0fb"), "floor_m": K.TILE, "floor": Color("#dcebf8", 0.84), "roof": Color("#c9cdd2"),
		"step": Color("#d8d4cc"), "door": Color("#8fc3ea"), "frame": Color("#fbf8f1"), "metal": DK.BRASS, "board": Color("#fbf8f1"),
		"border": Color("#8fc3ea"), "letter_m": "gilt", "letter": Color("#d8b65e"), "ink": Color("#4f86b8"), "awn": [Color("#ffffff"), Color("#8fc3ea")],
		"glass_frame": Color("#c9a24a"), "counter": Color("#fbf8f1"), "panel": Color("#a9cdec"), "bead": Color("#d8b65e"), "top_m": HB.MARBLE,
		"top": Color("#f3f0ea"), "brass": Color("#d4a640"), "enamel": Color("#fbf8f1"), "chalk_bg": Color("#2b3a36"), "chalk": Color("#f2efe6"),
		"chalk_frame": Color("#d8b65e"), "chair": Color("#8fc3ea"), "cloud": Color("#fbfbfa"), "glow": 0, "light": Color(1.0, 0.93, 0.8),
		"steam": Color("#ffffff"), "hell": false, "puffs": Color("#fdfdfc"), "strip": Color(1.0, 0.95, 0.85), "shelf": Color("#fbf8f1")}


static func ops(HB) -> Dictionary:
	var out := {"front": [], "back": [], "left": [], "right": []}
	for win: Array in SHOPFRONTS + [SIDE_WIN]:
		(out[win[0]] as Array).append(HB._op(win[1], win[2], win[3], win[4]))
	(out["front"] as Array).append(HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door"))
	(out["back"] as Array).append(HB._op(BACK[0], BACK[1], FLOOR, BACK[2], "door"))
	return out


# The doors (DoorKit, the same specs in build() and dress()): a glazed café door, opening out and propped right back
# against the front; a panelled steel back door, opening out against the back wall.
static func doors(look: int) -> Array:
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	var fr := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	fr.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "glazed", "leaves": 1, "hinge": -1.0, "swing": 1.0, "open": -1.0, "exterior": true, "bars": Vector2i(1, 2), "hardware": "lever",
		"col": c["door"], "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"], "casing_in": [0.085, 0.04],
		"casing_out": [0.085, 0.03], "clear": [0.06, 0.06]}, true)
	var bk := DK.on_wall("back", W, D, BACK[0], FLOOR, T)
	bk.merge({"side": "back", "u": BACK[0], "w": BACK[1], "h": float(BACK[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "panel", "panels": 4, "leaves": 1, "hinge": -1.0, "swing": 1.0, "open": -1.0, "exterior": true, "hardware": "lever",
		"col": Color(c["door"]).lightened(0.08), "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"],
		"casing_in": [0.075, 0.035], "casing_out": [0.075, 0.03], "clear": [0.06, 0.06]}, true)
	return [DK.make(fr), DK.make(bk)]


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var c := pal(look, HB)
	var op := ops(HB)
	var dd := doors(look)
	var trim: Color = c["trim"]
	# the walls, up through the parapet; a footing band; a coping on top; a string course where the roof is
	b.shell(c["wall_m"], W, D, 0.0, H, K.holes(op), c["wall"], trim, null, true, T, true, MS.PAINT_CLEAN)
	b.shell(c["base_m"], W + 0.08, D + 0.08, 0.0, 0.45, K.bands(op, 0.0, dd, 1, DK, 0), c["base"], trim, null, false, 0.24, false)
	_roof(b, c, look)
	b.shell(MS.PAINT, W + 0.06, D + 0.06, H - 0.02, H + 0.1, {}, Color(c["coping"]).lightened(0.12), trim, null, false, 0.22, false)
	for win: Array in SHOPFRONTS:
		K.shut_window(b, W, D, win)
	K.window_collide(b, W, D, SIDE_WIN)
	for d: Dictionary in dd:
		DK.collide(b, d)
	# the ceiling (the vault is over it), the floor
	b.ab(HB.PLASTER, Vector3(-HW + T, CEIL, -HD + T), Vector3(HW - T, H, HD - T), c["ceil"])
	b.ab(c["floor_m"], Vector3(-HW + T, 0.0, -HD + T), Vector3(HW - T, FLOOR, HD - T), c["floor"])
	# the doorsteps
	HB._step(b, DOOR[0], HD, 1.6, c["step"])
	b.ab(HB.PAVED, Vector3(BACK[0] - 0.75, 0.0, -HD - 0.55), Vector3(BACK[0] + 0.75, 0.1, -HD), c["step"])
	# the name board over the shopfront: a moulded surround, the board in it (the lettering is dress()'s)
	b.ab(MS.PAINT, Vector3(SIGN[0] - 0.1, SIGN[2] - 0.08, HD), Vector3(SIGN[1] + 0.1, SIGN[3] + 0.08, HD + 0.07), c["border"], false)
	b.ab(MS.PAINT_CLEAN, Vector3(SIGN[0], SIGN[2], HD + 0.05), Vector3(SIGN[1], SIGN[3], HD + 0.11), c["board"], false)
	b.solid(Vector3(SIGN[0] - 0.1, SIGN[2] - 0.08, HD), Vector3(SIGN[1] + 0.1, SIGN[3] + 0.08, HD + 0.11))
	# the awnings (front and round the corner): something to bump into, as drawn
	for aw: Array in awnings():
		var f := _awning_frame(aw)
		var a0: Vector3 = f[0]
		var a1: Vector3 = f[1]
		var along: Vector3 = f[2]
		var dir := (a1 - a0).normalized()
		var bas := Basis(along, along.cross(dir) * -1.0, dir).orthonormalized()
		var mid := (float(aw[1]) + float(aw[2])) * 0.5
		b.cbox((a0 + a1) * 0.5 + along * mid, Vector3(float(aw[2]) - float(aw[1]), 0.05, a0.distance_to(a1)), bas)
	# the crest on the parapet: its plinth (drawn), the cup, the wings and the halo (dress(): boxes here)
	b.ab(MS.PAINT, CREST + Vector3(-0.62, -0.07, -0.17), CREST + Vector3(0.62, 0.2, 0.17), c["coping"])
	b.solid(CREST + Vector3(-0.46, 0.2, -0.46), CREST + Vector3(0.46, 0.76, 0.46))
	for sx: float in [-1.0, 1.0]:
		b.cbox(CREST + Vector3(sx * 0.95, 0.85, -0.02), Vector3(1.3, 0.62, 0.12), Basis(Vector3.BACK, sx * 0.32))
	b.solid(CREST + Vector3(-0.42, 1.2, -0.12), CREST + Vector3(0.42, 1.62, 0.12))
	# the kitchen hood's vent on the roof
	var vy := vault_y(IN.RANGE_X)
	b.solid(Vector3(IN.RANGE_X - 0.3, vy - 0.1, -HD + T + 0.05), Vector3(IN.RANGE_X + 0.3, vy + 0.66, -HD + T + 0.55))
	_inside_shell(b, HB, look, op, dd)
	IN.build(b, look, HB, c)


# The vault's top surface over x.
static func vault_y(x: float) -> float:
	return SR.vault_y(x, HW, Y_EDGE, RISE)


# The coping's top over x along the arched parapet.
static func arch_top(x: float) -> float:
	return vault_y(x) + PAR_UP + 0.08


# The arched front parapet and its coping, the lunette at the back, the vault, and a verge trim round its back end.
static func _roof(b, c: Dictionary, look: int) -> void:
	var arc: Array = SR.vault_arc(HW, -HW, 12, HW, Y_EDGE, RISE, PAR_UP)
	SR.infill(b, c["wall_m"], "front", W, D, [Vector2(-HW, H), Vector2(HW, H)] + arc, T, c["wall"])
	SR.infill(b, c["wall_m"], "back", W, D, [Vector2(-HW, H), Vector2(HW, H)] + SR.vault_arc(HW, -HW, 12, HW, Y_EDGE, RISE, -0.07), T, c["wall"])
	# the coping: a stone on each stretch of the arch (alternate ones a touch deeper: their faces would meet in one plane)
	var z := HD - T * 0.5
	for i in arc.size() - 1:
		var a: Vector2 = arc[i]
		var e: Vector2 = arc[i + 1]
		var d := (e - a).normalized() * 0.03
		SR.rake(b, MS.PAINT, Vector3(a.x - d.x, a.y - d.y + 0.04, z), Vector3(e.x + d.x, e.y + d.y + 0.04, z), Vector3.BACK,
				Vector2(T + 0.1 + (0.012 if i % 2 == 1 else 0.0), 0.08), c["coping"])
	var z0 := -HD - OH
	var z1 := HD - T + 0.06
	SR.vault(b, K.SEAM, HW, Y_EDGE, RISE, OH, VAULT_N, ROOF_TH, z0, z1, ROOF_COL[look])
	# the verge round the vault's back end, just under its edge
	var back: Array = SR.vault_arc(HW + OH * 0.9, -HW - OH * 0.9, 12, HW, Y_EDGE, RISE, -0.1)
	for i in back.size() - 1:
		var a: Vector2 = back[i]
		var e: Vector2 = back[i + 1]
		var d := (e - a).normalized() * 0.03
		SR.rake(b, MS.PAINT, Vector3(a.x - d.x, a.y - d.y, z0 - 0.02), Vector3(e.x + d.x, e.y + d.y, z0 - 0.02), Vector3.BACK,
				Vector2(0.05 + (0.012 if i % 2 == 1 else 0.0), 0.16), c["coping"], false)


# Linings: plaster on every wall, a painted wainscot under a chair rail, a skirting, a cornice band under the ceiling;
# each runs 2 mm into the doors' casings (house_kit.bands).
static func _inside_shell(b, HB, look: int, op: Dictionary, dd: Array) -> void:
	var c := pal(look, HB)
	var iw := W - T * 2.0
	var id := D - T * 2.0
	b.shell(c["in_m"], iw + 0.012, id + 0.012, FLOOR + 0.01, CEIL - 0.004, K.bands(op, 0.06, dd, -1, DK, 1), c["inner"], c["trim"], null, false, 0.012, false)
	# (behind the wainscot's boards: they, their rail and their skirting are dress()'s, Dec 23)
	b.shell(MS.PAINT_CLEAN, iw + 0.03, id + 0.03, FLOOR + 0.02, 0.99, K.bands(op, 0.12, dd, -1, DK, 2), Color(c["wains"]).darkened(0.5), c["wains"], null, false, 0.013, false)
	b.shell(MS.PAINT_CLEAN, iw + 0.04, id + 0.04, CEIL - 0.12, CEIL - 0.01, {}, c["rail"], c["rail"], null, false, 0.045, false)


# The awnings: [side, from, to] along the wall (u), over the shopfronts.
static func awnings() -> Array:
	return [["front", -3.85, 3.85], ["right", -0.75, 3.85]]


# [the awning's top edge at u = 0, its front edge at u = 0, along the wall, out of it].
static func _awning_frame(aw: Array) -> Array:
	var f := K.wall_frame(aw[0], W, D, 0.0, 0.0)
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var face: Vector3 = (f[0] as Vector3) + out * T * 0.5
	return [face + out * 0.03 + Vector3.UP * AWN_HI, face + out * AWN_OUT + Vector3.UP * AWN_LO, along, out]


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
		_glazing(k, FRONT_WIN, c, GLASS_WORDS[look])
		_glazing(k, FRONT_WIN2, c, "")
		_glazing(k, SIDE_GLASS, c, SIDE_WORDS[look])
		_sign(k, look, c)
		for aw: Array in awnings():
			_awning(k, aw, c)
		_crest(k, c)
		_parapet(k, c)
		_back_plate(k, look, c)
		_roof_vent(k)
		IN.dress(k, look, c)
		var op := ops(HB)
		var dd := doors(look)
		F10.wainscot(F10.bags(k), IN.WALL_X - 0.003, IN.WALL_Z - 0.003, [FLOOR, FLOOR + 0.12, 0.965, 1.025],
				[K.bands(op, 0.12, dd, -1, DK, 2), K.bands(op, 0.18, dd, -1, DK, 4, 0.14, 0.965), K.bands(op, 0.14, dd, -1, DK, 3)], c["wains"], c["rail"], c["skirt"])
		F10.take_clouds(k, "halo_cafe%d" % look)
		_cache[look] = commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	F10.hang_clouds(mi, "halo_cafe%d" % look)
	for at: Vector3 in IN.LIGHTS:
		K.light(root, at, c["light"], 0.6, 5.5)


const UV_BUCKETS := ["hc_steam"]


# Buckets into one mesh: the house kit's materials, the bakery's metals and this café's own.
static func commit(k: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		if m == F10.BAGS:   # (finish2_b10.gd's own: normals and materials of theirs)
			F10.put(mesh, k[m])
			continue
		var st: SurfaceTool = k[m]
		var had := mesh.get_surface_count()
		if m in UV_BUCKETS:
			st.commit(mesh)   # (normals and UVs set as drawn)
		else:
			st.generate_normals()
			st.index()
			st.commit(mesh)
		if mesh.get_surface_count() == had:
			continue   # (nothing in it: its material would land on the bucket before it)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m))
		mesh.surface_set_name(mesh.get_surface_count() - 1, m)   # (so tests/test_faces.gd can say which bucket)
	return mesh


static func CS() -> GDScript:
	return load("res://scripts/computer_shop.gd")


# A wall's frame for a window or anything on it: [the wall's middle at u = 0, y = 0; along; out; the basis whose x
# reads left to right from outside, y up, z out (a proper rotation on every side)].
static func wall_basis(side: String) -> Array:
	var f := K.wall_frame(side, W, D, 0.0, 0.0)
	var out: Vector3 = f[2]
	return [f[0], f[1], out, Basis(Vector3.UP.cross(out), Vector3.UP, out)]


# A shopfront: one big pane in a metal frame, a transom bar with the transom light over it and mullions under it; the
# words on the transom light, printed in the glass (read the right way from the street, mirrored inside).
static func _glazing(k: Dictionary, win: Array, c: Dictionary, words: String) -> void:
	var wb := wall_basis(win[0])
	var along: Vector3 = wb[1]
	var out: Vector3 = wb[2]
	var bas: Basis = wb[3]
	var base: Vector3 = (wb[0] as Vector3) + out * (T * 0.5 - 0.07)
	var u0: float = float(win[1]) - float(win[2]) * 0.5 + 0.014
	var u1: float = float(win[1]) + float(win[2]) * 0.5 - 0.014
	var y0: float = float(win[3]) + 0.014
	var y1: float = float(win[4]) - 0.014
	var at := func(u: float, y: float) -> Vector3:
		return base + along * u + Vector3.UP * y
	var frame: Color = c["glass_frame"]
	var steel := K.s(k, "steel")
	var um := (u0 + u1) * 0.5
	P.hbox(steel, at.call(um, y0 + 0.03), Vector3(u1 - u0, 0.06, 0.09), frame, bas)
	P.hbox(steel, at.call(um, y1 - 0.03), Vector3(u1 - u0, 0.06, 0.088), frame, bas)
	for u: float in [u0 + 0.03, u1 - 0.03]:
		P.hbox(steel, at.call(u, (y0 + y1) * 0.5), Vector3(0.06, y1 - y0 - 0.12, 0.086), frame, bas)
	P.hbox(steel, at.call(um, TRANSOM), Vector3(u1 - u0 - 0.12, 0.05, 0.07), frame, bas)
	var n := int(floor((u1 - u0) / 1.3))
	for i in n:
		var u := lerpf(u0, u1, float(i + 1) / (n + 1))
		P.hbox(steel, at.call(u, (y0 + 0.06 + TRANSOM - 0.025) * 0.5), Vector3(0.05, TRANSOM - 0.025 - y0 - 0.06, 0.07), frame, bas)
	P.hbox(K.s(k, "glass"), at.call(um, (y0 + y1) * 0.5), Vector3(u1 - u0 - 0.1, y1 - y0 - 0.1, 0.012), Color.WHITE, bas)
	if words == "":
		return
	var ink: Color = c["letter"] if not c["hell"] else Color("#e8a070")
	var st := K.s(k, "gloss")
	var p: Vector3 = at.call(um, (TRANSOM + y1) * 0.5 - 0.06)
	CS().text(st, words, Transform3D(bas, p), 0.12, u1 - u0 - 0.5, ink)
	CS().text(st, words, Transform3D(Basis(Vector3.UP, PI) * bas, p), 0.12, u1 - u0 - 0.5, ink)


# The name board's solid capitals (halo_cafe_lettering.gd) and the slogan under them (flat, a hair off the board).
static func _sign(k: Dictionary, look: int, c: Dictionary) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var face := HD + 0.114   # (the board is a looks-only box: it grows 4 mm)
	var mid: float = (SIGN[0] + SIGN[1]) * 0.5
	letters(K.s(k, c["letter_m"]), NAMES[look], Transform3D(Basis(), Vector3(mid, 3.33, face - 0.002)), 0.34, c["letter"])
	TF._text_flat(K.s(k, "gloss"), SLOGANS[look], Vector3(mid, 3.025, face + 0.005), 0.075, SIGN[1] - SIGN[0] - 1.6, c["ink"])
	# a gilt (ember, in hell) line under the board
	P.hbox(K.s(k, "hc_glow" if c["hell"] else "gilt"), Vector3(mid, SIGN[2] - 0.11, HD + 0.075), Vector3(SIGN[1] - SIGN[0] + 0.2, 0.02, 0.02),
			Color(0.92, 0.32, 0.1) if c["hell"] else Color("#d8b65e"))


# Solid lettering standing on a board: xf's origin is the middle of the line on the board's face, its +z out of the
# board; h the capitals' height. The faces shade flat, the sides as one smooth run.
static func letters(st: SurfaceTool, text: String, xf: Transform3D, h: float, col: Color) -> void:
	var tris := LET.tris(text)
	P.grp(st)
	var face := P._group
	P.grp(st)
	var side := P._group
	var lift := LET.DEPTH * 0.5
	for i in range(0, tris.size() - 2, 3):
		var a := xf * (Vector3(tris[i].x, tris[i].y, tris[i].z + lift) * h)
		var b := xf * (Vector3(tris[i + 1].x, tris[i + 1].y, tris[i + 1].z + lift) * h)
		var cc := xf * (Vector3(tris[i + 2].x, tris[i + 2].y, tris[i + 2].z + lift) * h)
		var local := (tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i])
		var g := face if -local.z > local.length() * 0.9 else side
		st.set_smooth_group(g)
		st.set_uv2(Vector2(g, 0))
		CP._tri(st, a, b, cc, col, -(b - a).cross(cc - a))
	P.grp0(st)


# A striped canvas awning on iron arms: the slope in stripes, a scalloped valance along its front, its two cheeks.
static func _awning(k: Dictionary, aw: Array, c: Dictionary) -> void:
	var f := _awning_frame(aw)
	var a0: Vector3 = f[0]
	var a1: Vector3 = f[1]
	var along: Vector3 = f[2]
	var out_dir: Vector3 = f[3]
	var u0: float = aw[1]
	var u1: float = aw[2]
	var cloth := K.s(k, "cloth")
	var stripes: Array = c["awn"]
	var n := int(round((u1 - u0) / 0.42))
	var up := (a1 - a0).cross(along).normalized()
	if up.y < 0.0:
		up = -up
	for i in n:
		var ua := lerpf(u0, u1, float(i) / n)
		var ub := lerpf(u0, u1, float(i + 1) / n)
		var col: Color = stripes[i % 2]
		CP._quad(cloth, a0 + along * ua, a0 + along * ub, a1 + along * ub, a1 + along * ua, col, up)
		var um := (ua + ub) * 0.5
		var drop := Vector3.DOWN * 0.13
		CP._quad(cloth, a1 + along * ua, a1 + along * ub, a1 + along * ub + drop, a1 + along * ua + drop, col, out_dir)
		CP._tri(cloth, a1 + along * ua + drop, a1 + along * ub + drop, a1 + along * um + Vector3.DOWN * 0.2, col, out_dir)
	for u: float in [u0, u1]:
		CP._tri(cloth, a0 + along * u, a1 + along * u, a1 + along * u + Vector3.DOWN * 0.13, stripes[0], along * (1.0 if u > u0 else -1.0))
	var iron := K.s(k, "iron")
	var dark := Color(0.16, 0.15, 0.14) if not c["hell"] else Color(0.1, 0.09, 0.09)
	for u: float in [u0 + 0.1, u1 - 0.1]:
		var wall := a0 - out_dir * 0.03 + Vector3.DOWN * 0.62 + along * u
		DK.tube(iron, [wall, a1 + along * u - (a1 - a0).normalized() * 0.03 + Vector3.DOWN * 0.03], 0.014, dark, 6)
		P.hbox(iron, wall + out_dir * 0.012, Vector3(0.08, 0.12, 0.024), dark, Basis(Vector3.UP.cross(out_dir), Vector3.UP, out_dir))


# ---------------------------------------------------------------- the crest

# The crest on the parapet over the door: a coffee cup on its saucer, three steam curls rising from it and a halo over
# them, a wing from each side of the cup (stacked feathers, a shoulder over their roots). Hell: a black cup with an
# ember band, horns over it in place of the halo, bat wings.
static func _crest(k: Dictionary, c: Dictionary) -> void:
	var hell: bool = c["hell"]
	var at := CREST + Vector3(0, 0.2, 0)
	var cup := Color("#fbf8f1") if not hell else Color("#1d1a19")
	var band := Color("#d8b65e") if not hell else Color("#8e2416")
	var china := K.s(k, "gloss")
	P.lathe(china, [[0.0, 0.0, cup.darkened(0.08)], [0.42, 0.0], [0.46, 0.03], [0.44, 0.045, cup], [0.2, 0.05], [0.0, 0.05]], at, 32)
	P.lathe(china, [[0.0, 0.05, cup], [0.2, 0.05], [0.25, 0.08], [0.3, 0.2], [0.34, 0.38, band], [0.345, 0.43, cup], [0.35, 0.52],
			[0.33, 0.53], [0.31, 0.5], [0.27, 0.2], [0.0, 0.2]], at, 32)
	CS().torus(china, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0.38, 0.3, 0.0)), 0.11, 0.028, cup, 20, 8)
	var gilt := K.s(k, "gilt") if not hell else K.s(k, "hc_glow")
	var curl := Color("#d8b65e") if not hell else Color(0.95, 0.38, 0.14)
	for i in 3:
		var x0 := -0.16 + i * 0.16
		var pts := []
		for j in 9:
			var t := j / 8.0
			pts.append(at + Vector3(x0 + 0.06 * sin(t * TAU + i), 0.56 + t * 0.48, 0.0))
		DK.tube(gilt, pts, 0.022, curl, 8)
	if hell:
		var iron := K.s(k, "gloss")
		for sx: float in [-1.0, 1.0]:
			CS().horn(iron, at + Vector3(sx * 0.2, 0.52, 0.0), Vector3(sx * 0.6, 1.0, 0.1), Vector3(-sx, 0.3, 0.0), 0.62, 0.075, Color("#d9cdb5"), Color("#2a1a16"))
			_bat_wing(k, at + Vector3(sx * 0.33, 0.3, 0.0), sx, 1.0)
	else:
		CS().torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(72.0)), at + Vector3(0, 1.22, 0.0)), 0.32, 0.04, Color("#d8b65e"), 32, 8)
		for sx: float in [-1.0, 1.0]:
			_wing(k, at + Vector3(sx * 0.33, 0.28, 0.0), sx, 1.0, Color("#d8b65e"))


# A thin plate cut to an outline: pts (Vector2, x along xf's x, y up), fanned from pts[0] (every corner must be seen
# from it), th thick through xf's z. Faces flat, sides one run.
static func plate(st: SurfaceTool, pts: Array, xf: Transform3D, th: float, col: Color) -> void:
	var n := pts.size()
	var z := xf.basis.z.normalized()
	for sg: float in [1.0, -1.0]:
		P.grp(st)
		var p0: Vector2 = pts[0]
		for i in range(1, n - 1):
			var pa: Vector2 = pts[i]
			var pb: Vector2 = pts[i + 1]
			CP._tri(st, xf * Vector3(p0.x, p0.y, sg * th * 0.5), xf * Vector3(pa.x, pa.y, sg * th * 0.5), xf * Vector3(pb.x, pb.y, sg * th * 0.5),
					col if sg > 0.0 else col.darkened(0.1), z * sg)
	P.grp(st)
	var area := 0.0   # (the outline's winding gives every edge its outward side, concave corners too)
	for i in n:
		area += (pts[i] as Vector2).cross(pts[(i + 1) % n])
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var e := b - a
		var nrm2 := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var nrm := xf.basis * Vector3(nrm2.x, nrm2.y, 0.0)
		CP._quad(st, xf * Vector3(a.x, a.y, th * 0.5), xf * Vector3(b.x, b.y, th * 0.5), xf * Vector3(b.x, b.y, -th * 0.5), xf * Vector3(a.x, a.y, -th * 0.5),
				col.darkened(0.05), nrm)
	P.grp0(st)


# A feather's outline: L long along x from its root, w wide, a round tip, a narrower root.
static func _feather(L: float, w: float) -> Array:
	var pts := [Vector2(0.0, 0.0)]
	pts.append(Vector2(L * 0.15, -w * 0.42))
	pts.append(Vector2(L - w * 0.5, -w * 0.5))
	for j in 7:
		var a := -PI * 0.5 + PI * j / 6.0
		pts.append(Vector2(L - w * 0.5 + cos(a) * w * 0.5, sin(a) * w * 0.5))
	pts.append(Vector2(L * 0.15, w * 0.42))
	return pts


# An angel's wing standing up out of `root`, spreading toward sx (+1 right, -1 left): five long feathers stacked from
# the top down, each shorter and turned further down, then a rounded shoulder over their roots, in front. s: scale.
static func _wing(k: Dictionary, root: Vector3, sx: float, s: float, col: Color) -> void:
	var st := K.s(k, "gilt")
	for j in 5:
		var ang := deg_to_rad(38.0 - j * 13.0)
		var L := (1.25 - j * 0.17) * s
		var bas := Basis(Vector3(sx * cos(ang), sin(ang), 0.0), Vector3(-sx * sin(ang), cos(ang), 0.0), Vector3.BACK)
		if bas.determinant() < 0.0:
			bas = Basis(bas.x, bas.y, -bas.z)
		var o := root + Vector3(sx * 0.02 * j * s, (0.36 - j * 0.1) * s, (-0.02 - j * 0.018) * maxf(s, 0.4))
		plate(st, _feather(L, 0.17 * s), Transform3D(bas, o), maxf(0.022 * s, 0.007), col.darkened(0.04 * j))
	var sh := []
	for j in 13:
		var a := TAU * j / 13.0
		sh.append(Vector2(cos(a) * 0.3 * s + 0.12 * s, sin(a) * 0.24 * s))
	var bas2 := Basis(Vector3(sx, 0, 0), Vector3.UP, Vector3.BACK)
	if bas2.determinant() < 0.0:
		bas2 = Basis(bas2.x, bas2.y, -bas2.z)
	plate(st, sh, Transform3D(bas2, root + Vector3(0, 0.3 * s, 0.03 * maxf(s, 0.4))), maxf(0.04 * s, 0.012), col.lightened(0.06))


# A bat's wing from `root` toward sx: an arm up to the wrist, four fingers fanning from it, the membrane between them
# scalloped back toward the wrist; the bones in iron over it.
static func _bat_wing(k: Dictionary, root: Vector3, sx: float, s: float) -> void:
	var skin := K.s(k, "gloss")
	var bone := K.s(k, "iron")
	var wrist := Vector2(0.62, 0.62) * s
	var tips := [Vector2(1.55, 0.95) * s, Vector2(1.65, 0.45) * s, Vector2(1.4, 0.02) * s, Vector2(0.92, -0.18) * s]
	var bas := Basis(Vector3(sx, 0, 0), Vector3.UP, Vector3.BACK)
	if bas.determinant() < 0.0:
		bas = Basis(bas.x, bas.y, -bas.z)
	var xf := Transform3D(bas, root)
	var mem := Color("#3a1210")
	for i in tips.size() - 1:
		var ta: Vector2 = tips[i]
		var tb: Vector2 = tips[i + 1]
		var sc := wrist.lerp((ta + tb) * 0.5, 0.72)
		plate(skin, [wrist, ta, sc, tb], xf, maxf(0.016 * s, 0.006), mem)
	var last: Vector2 = tips[tips.size() - 1]
	plate(skin, [wrist, last, wrist.lerp(last, 0.5) + Vector2(-0.18, -0.12) * s, Vector2(0.0, -0.05) * s, Vector2(0.0, 0.3) * s], xf, maxf(0.016 * s, 0.006), mem)
	var dark := Color(0.12, 0.1, 0.1)
	var bz := 0.02 * maxf(s, 0.3)
	DK.tube(bone, [xf * Vector3(0, 0.3 * s, bz), xf * Vector3(wrist.x, wrist.y, bz)], maxf(0.035 * s, 0.008), dark, 8)
	for t: Vector2 in tips:
		DK.tube(bone, [xf * Vector3(wrist.x, wrist.y, bz * 0.9), xf * Vector3(t.x, t.y, bz * 0.9)], maxf(0.018 * s, 0.005), dark, 6)
	CS().horn(bone, xf * Vector3(wrist.x, wrist.y, bz), bas * Vector3(0.2, 1.0, 0.0), bas * Vector3(-1.0, 0.0, 0.0), 0.16 * s, 0.03 * s, Color("#d9cdb5"), dark)


# A soft puff (a flattened sphere, lon x lat facets): the parapet's clouds and the pendant lamps'.
static func puff(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, lon := 12, lat := 6) -> void:
	P.grp(st)
	for i in lat:
		var t0 := PI * i / lat
		var t1 := PI * (i + 1) / lat
		for j in lon:
			var a0 := TAU * j / lon
			var a1 := TAU * (j + 1) / lon
			var v := func(t: float, a: float) -> Vector3:
				return c + Vector3(cos(a) * sin(t) * r.x, -cos(t) * r.y, sin(a) * sin(t) * r.z)
			var v00: Vector3 = v.call(t0, a0)
			var v01: Vector3 = v.call(t0, a1)
			var v10: Vector3 = v.call(t1, a0)
			var v11: Vector3 = v.call(t1, a1)
			var out := (v00 + v11) * 0.5 - c
			if i == 0:
				CP._tri(st, v00, v10, v11, col, out)
			elif i == lat - 1:
				CP._tri(st, v00, v10, v01, col, out)
			else:
				CP._quad(st, v00, v10, v11, v01, col, out)
	P.grp0(st)


# The parapet's corners: cloud puffs in heaven; horns and an iron spike row along the front coping in hell.
static func _parapet(k: Dictionary, c: Dictionary) -> void:
	if c["hell"]:
		for sx: float in [-1.0, 1.0]:
			CS().horn(K.s(k, "gloss"), Vector3(sx * 3.78, arch_top(3.78) - 0.12, HD - 0.18), Vector3(sx * 0.35, 1.0, 0.15), Vector3(-sx, 0.2, 0.0), 1.0, 0.15,
					Color("#d9cdb5"), Color("#2a1a16"))
		for i in 12:
			var x := lerpf(-3.4, 3.4, i / 11.0)
			if absf(x) < 0.8:
				continue
			P.lathe(K.s(k, "iron"), [[0.0, 0.0, Color(0.16, 0.14, 0.13)], [0.045, 0.0], [0.04, 0.02], [0.0, 0.28]], Vector3(x, arch_top(x) - 0.01, HD - 0.12), 8)
		return
	var st := K.s(k, "paint")
	var col: Color = c["puffs"]
	for sx: float in [-1.0, 1.0]:
		for p: Array in [[Vector3(3.72, 0.12, HD - 0.12), Vector3(0.34, 0.22, 0.28)], [Vector3(3.3, 0.08, HD - 0.08), Vector3(0.26, 0.17, 0.22)],
				[Vector3(3.8, 0.08, HD - 0.3), Vector3(0.24, 0.16, 0.24)]]:
			var at: Vector3 = p[0]
			puff(st, Vector3(at.x * sx, arch_top(at.x) + at.y, at.z), p[1], col)


# A plate by the back door, outside.
static func _back_plate(k: Dictionary, look: int, c: Dictionary) -> void:
	var at := Vector3(BACK[0] + 0.98, 1.55, -HD - 0.004)
	var bas := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)
	var bg := Color("#fbf8f1") if not c["hell"] else Color("#1d1615")
	var ink := Color("#4f86b8") if not c["hell"] else Color("#e2552a")
	P.hbox(K.s(k, "paint"), at - Vector3(0, 0, 0.004), Vector3(0.6, 0.18, 0.008), bg, bas)
	CS().text(K.s(k, "gloss"), BACK_PLATE[look], Transform3D(bas, at + Vector3(0, -0.02, -0.0085)), 0.04, 0.54, ink)


# The kitchen hood's vent on the roof: a steel stack with a cowl.
static func _roof_vent(k: Dictionary) -> void:
	var st := K.s(k, "steel")
	var z := -HD + T + 0.3
	var vy := vault_y(IN.RANGE_X)
	P.hbox(st, Vector3(IN.RANGE_X, vy + 0.26, z), Vector3(0.36, 0.72, 0.36), Color(0.72, 0.73, 0.75))
	P.hbox(st, Vector3(IN.RANGE_X, vy + 0.63, z), Vector3(0.56, 0.05, 0.5), Color(0.78, 0.79, 0.8))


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

# Steam: a plume rising up a card (UV v up), widening as it goes and swaying a little, soft puffs drifting up through
# it (~0.1 heights a second: nothing at any spot changes faster than ~0.4 Hz), faded at its foot and top and when the
# card is seen edge-on (two crossed cards: one is always face-on). COLOR.rgb its tint as seen, COLOR.a its own phase.
# Mixed over the scene (not added), at most 40% cover, unshaded: steady, nowhere near the glow threshold.
const STEAM_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
""" + HASH_GLSL + """
void fragment() {
	float ph = COLOR.a * 17.0;
	float y = UV.y;
	float sway = 0.07 * sin(y * 3.0 + TIME * 0.3 + ph) * y;
	float x = (UV.x - 0.5 - sway) / (0.14 + 0.3 * y);
	float body = exp(-x * x * 3.5);
	float n = vn(vec2(UV.x * 3.0 + ph, y * 2.5 - TIME * 0.25)) * 0.65 + vn(vec2(UV.x * 6.0 - ph, y * 5.0 - TIME * 0.4)) * 0.35;
	float a = body * smoothstep(0.0, 0.18, y) * (1.0 - smoothstep(0.4, 1.0, y)) * smoothstep(0.22, 0.72, n);
	a *= smoothstep(0.15, 0.6, abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALBEDO = pow(clamp(COLOR.rgb, 0.0, 1.0) * 0.86, vec3(2.2));
	ALPHA = clamp(a * 0.4, 0.0, 0.4);
}
"""

# Light strips and the hell board's ember letters: the vertex colour as seen, steady, at most 0.86 (unshaded).
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
void fragment() {
	ALBEDO = pow(clamp(COLOR.rgb, 0.0, 1.0) * 0.86, vec3(2.2));
}
"""

# The pendant clouds: their own colour, lit, matte; their undersides glow softly in the look's lamp colour (COLOR.a * 4:
# 0 warm white, 1 amber, 2 ember, 3 cool white) and take less of the room's light, so the lamp under each never
# lifts them past ~0.6 linear (under the glow threshold). Steady.
const CLOUD_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_disabled;
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float under = smoothstep(0.15, -0.75, wn.y);
	int pal = int(floor(COLOR.a * 4.0 + 0.5));
	vec3 glow = vec3(1.0, 0.9, 0.72);
	if (pal == 1) { glow = vec3(1.0, 0.68, 0.32); }
	else if (pal == 2) { glow = vec3(0.75, 0.2, 0.05); }
	else if (pal == 3) { glow = vec3(0.78, 0.88, 1.0); }
	ALBEDO = base * (1.0 - 0.75 * under);
	ROUGHNESS = 0.95;
	EMISSION = glow * (0.08 + 0.42 * under);
}
"""

static var _mats := {}


static func material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"hc_steam", "hc_glow", "hc_cloud":
			var sm := ShaderMaterial.new()
			var sh: Shader = load("res://scripts/shader_ahead.gd").of({"hc_steam": STEAM_SHADER, "hc_glow": GLOW_SHADER, "hc_cloud": CLOUD_SHADER}[m])
			sm.shader = sh
			out = sm
		"steel", "polished", "chrome", "iron", "china", "wood", "led_blue":
			out = load("res://scripts/bakery.gd")._mat(m)   # (the kitchen kit's metals and china, as the bakery has them)
		_:
			out = K.dmat(m)
	_mats[m] = out
	return out


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, [SIDE_WIN])
