# The computer shop (hollow_buildings.gd kind "computer_shop"; Ted, Dec 13: a tribute to a friend of his who is in IT,
# very good at video games, a gloater while he plays and the kindest, most helpful man when he isn't, and who works
# on testing models safely in a sandbox). An ORIGINAL shop: a nod through theme and props only, no real brand, game,
# logo or person. A current-day PC repair and LAN gaming shop, 10 x 8 m, flat-roofed behind a parapet, with the
# heaven and hell themes built in ("both, the shop first, but give it heaven and hell themes built-in"):
#   look 0  heavenly: white render, gold and sky blue, marble floor; "Cloud Nine Computing"; the server wall is "the
#           cloud" (a cloud billowing on top, a halo over it), a sky screen behind the counter, halo pendant lamps,
#           wings and a halo round the name board, cloud puffs on the parapet;
#   look 1  hellish: black brick, ember red, iron, a black and red chequered floor; "Firewall & Brimstone"; behind the
#           counter a brick firewall literally aflame (slow, gentle flames in an iron trough), horns on the server
#           wall, the parapet and the pod dividers, flames along the name board;
#   looks 2 and 3  plain: grey render and polished concrete ("Reboot & Respawn"), or warm brick and lino ("Sandbox
#           Systems"); behind the counter a big screen playing a hide-and-seek cartoon (an angel hunts a demon who
#           poofs into a copy of a crate, or of a sandcastle in the sandbox look: Dec 15, was a status board nobody
#           could read). Heaven and the plain looks have two condensers over the server corner (the server's cooling).
# Every look: a pair of glazed doors (DoorKit) propped open outward, a big fixed shop window, a casement thrown wide
# on the left (an escape: open_windows), and inside (computer_shop_inside.gd draws the fine work): three gaming pods
# along the left wall (wall-arm screens drawn by a shader, slow calm content), the server wall in the back-left
# corner (racks built in behind glass: fixtures, the floor in front left for the server-rack prop), the counter
# across the back, the repair bench and pegboard on the right, the trophy shelf ("Hall of Gloat" in hell; bare: the
# trophies are props), "the sandbox": a glass case on a pedestal by the window holding a tiny sandbox with a rubber
# duck, and posters in the shop's own style with its own jokes. Shelves, desks and counters stay bare (Ted's Market
# rule: maps place the possessable props). Bld materials: only other kinds' (MusicStore 300+, HouseKit 400+, the
# HollowBuildings set); its own shaders are dressing materials (material(): "cs_screen", "cs_led", "cs_flame").
# Screens, LEDs and flames are unshaded and stay under the glow threshold; nothing pulses faster than ~0.35 Hz.
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const F10 = preload("res://scripts/finish2_b10.gd")
const IN = preload("res://scripts/computer_shop_inside.gd")
const B9 = preload("res://scripts/finish2_b9.gd")   # (its ceilings: Dec 24)
const SR = preload("res://scripts/shop_roofs.gd")

const W := 10.0
const D := 8.0
const H := 3.9          # the walls' height to the roof slab (the parapet stands on above it)
const PARAPET := 0.75
const T := 0.25
const FLOOR := 0.15
const CEIL := 3.7       # the ceiling's underside
const RECESS := 0.042   # how far up its boards lie between the beams
# The roof (Dec 14: each shop a roof of its own): a box-profile metal skillion rising from behind the front parapet to
# the back, over the sides and back by OH. Its top surface is ROOF_Y0 at the parapet's back face, climbing ROOF_PITCH
# a metre toward the back (first guesses). Solar panels on it face the street (hell: cooling units), a dish at the back.
const ROOF_Y0 := H + 0.33
const ROOF_PITCH := 0.18
const ROOF_TH := 0.14
const OH := 0.28
# the roof's metal per look (alpha under 0.5: box-profile sheet)
const ROOF_COL := [Color("#e3e5e6", 0.3), Color("#625b59", 0.3), Color("#5f7d96", 0.3), Color("#7f8f6a", 0.3)]
# [side, u, width, sill, head, 0 shut / 1 thrown wide open] (house_kit's window list)
const DISPLAY := ["front", -1.9, 4.6, 0.6, 2.6, 0]   # the shop window: one big fixed pane
const SIDE_WIN := ["left", -1.95, 1.2, 1.0, 2.4, 1]   # a casement thrown wide (a way out)
const DOOR := [2.6, 1.8, 2.6]                          # u, width, head
const SIGN := [-3.55, 3.55, 2.86, 3.6]                 # the name board: x from, to, y from, to
const NAMES := ["Cloud Nine Computing", "Firewall & Brimstone", "Reboot & Respawn", "Sandbox Systems"]
const SLOGANS := ["REPAIRS  /  UPGRADES  /  HEAVENLY LAN", "REPAIRS  /  UPGRADES  /  INFERNAL LAN",
		"REPAIRS  /  UPGRADES  /  LAN GAMING", "REPAIRS  /  UPGRADES  /  LAN GAMING"]


# The look's colours and materials. HB: hollow_buildings.gd (passed in: it preloads this script).
static func pal(look: int, HB) -> Dictionary:
	match look:
		0:
			return {"wall_m": MS.PLASTERW, "wall": Color("#f3efe7"), "trim": Color("#f8f5ee"), "base_m": HB.STONE, "base": Color("#dcd6ca"),
				"in_m": HB.PLASTER, "inner": Color("#f2f6fa"), "skirt": Color("#c9a24a"), "ceil": Color("#d3e5f4"),
				"floor_m": HB.MARBLE, "floor": Color("#efebe4"), "fix": Color("#f7f4ee"), "edge": Color("#c9a24a"), "accent": Color("#8fc3ea"),
				"top_m": HB.MARBLE, "top": Color("#f3f0ea"), "board": Color("#fbf8f1"), "ink": Color("#a57d28"), "border": Color("#8fc3ea"),
				"door": Color("#f4f1ea"), "frame": Color("#c9a24a"), "metal": DK.BRASS, "roof": Color("#c9cdd2"), "step": Color("#d8d4cc")}
		1:
			return {"wall_m": MS.BRICK_CLEAN, "wall": Color("#3b2623"), "trim": Color("#2a2523"), "base_m": HB.STONE, "base": Color("#2e2a28"),
				"in_m": HB.PLASTER, "inner": Color("#2f2826"), "skirt": Color("#8e2416"), "ceil": Color("#1f1b1a"),
				"floor_m": K.TILE, "floor": Color("#6a2118", 0.72), "fix": Color("#262220"), "edge": Color("#b8321f"), "accent": Color("#b8321f"),
				"top_m": HB.STONE, "top": Color("#2a2624"), "board": Color("#1d1a19"), "ink": Color("#d8431f"), "border": Color("#5a514c"),
				"door": Color("#2b2624"), "frame": Color("#3a3431"), "metal": DK.IRON, "roof": Color("#4a4644"), "step": Color("#4a4441")}
		2:
			return {"wall_m": MS.PLASTERW, "wall": Color("#c7ccd2"), "trim": Color("#3d4a5a"), "base_m": HB.STONE, "base": Color("#8f9399"),
				"in_m": HB.PLASTER, "inner": Color("#eceeef"), "skirt": Color("#3d4a5a"), "ceil": Color("#f2f2f0"),
				"floor_m": K.TILE, "floor": Color("#9ba1a8", 0.82), "fix": Color("#f1f2f3"), "edge": Color("#2f7fc1"), "accent": Color("#2f7fc1"),
				"top_m": HB.TIMBER, "top": Color("#b48a5e"), "board": Color("#1f3044"), "ink": Color("#f2f4f6"), "border": Color("#2f7fc1"),
				"door": Color("#3d4a5a"), "frame": Color("#3d4a5a"), "metal": Color(0.75, 0.76, 0.78), "roof": Color("#9a9ea3"), "step": Color("#a9a49a")}
	return {"wall_m": MS.BRICKW, "wall": Color("#9b5a44"), "trim": Color("#ece6d8"), "base_m": HB.STONE, "base": Color("#77706a"),
		"in_m": HB.PLASTER, "inner": Color("#f1ede4"), "skirt": Color("#2f5a46"), "ceil": Color("#f3efe6"),
		"floor_m": K.LINO, "floor": Color("#c9b48a"), "fix": Color("#efe8da"), "edge": Color("#e07a2f"), "accent": Color("#e07a2f"),
		"top_m": HB.TIMBER, "top": Color("#a87b4f"), "board": Color("#efe8da"), "ink": Color("#2f5a46"), "border": Color("#e07a2f"),
		"door": Color("#2f5a46"), "frame": Color("#ece6d8"), "metal": DK.BRASS, "roof": Color("#8f8a84"), "step": Color("#a9a49a")}


static func ops(HB) -> Dictionary:
	return {
		"front": [HB._op(DISPLAY[1], DISPLAY[2], DISPLAY[3], DISPLAY[4]), HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door")],
		"left": [HB._op(SIDE_WIN[1], SIDE_WIN[2], SIDE_WIN[3], SIDE_WIN[4])],
		"right": [],
		"back": [],
	}


# The front doors (DoorKit, the same spec in build() and dress()): a pair of glazed shop doors with push bars, opening
# out and propped right back against the front (clear of the shop window's sill and the footing).
static func front_door(look: int) -> Dictionary:
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	var sp := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	sp.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "glazed", "leaves": 2, "swing": 1.0, "open": -1.0, "exterior": true, "bars": Vector2i(1, 1), "hardware": "push",
		"col": c["door"], "frame_col": c["frame"], "casing_col": c["trim"], "metal": c["metal"], "casing_in": [0.085, 0.04],
		"casing_out": [0.085, 0.03], "clear": [0.06, 0.06]}, true)
	return DK.make(sp)


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var c := pal(look, HB)
	var hw := W * 0.5
	var hd := D * 0.5
	var op := ops(HB)
	var dd := front_door(look)
	var trim: Color = c["trim"]
	# the walls up to the roof; a footing band; the front parapet with its coping (the roof rises behind it)
	b.shell(c["wall_m"], W, D, 0.0, H, K.holes(op), c["wall"], trim, null, true, T, true, MS.PAINT)
	b.shell(c["base_m"], W + 0.08, D + 0.08, 0.0, 0.45, K.bands(op, 0.0, [dd], 1, DK, 0), c["base"], trim, null, false, 0.24, false)
	_roof(b, c, look)
	# a string course where the roof is, outside
	b.shell(MS.PAINT, W + 0.06, D + 0.06, H - 0.02, H + 0.1, {}, Color(trim).darkened(0.08), trim, null, false, 0.22, false)
	K.shut_window(b, W, D, DISPLAY)
	K.window_collide(b, W, D, SIDE_WIN)
	DK.collide(b, dd)
	# the ceiling (the roof is over it)
	# (what you see: boards 4 cm up in it between beams, finish2_b9.gd's; the office's tiles are where it was)
	b.solid(Vector3(-hw + T, CEIL, -hd + T), Vector3(hw - T, H, hd - T))
	b.ab(B9.PAINTED + look, Vector3(-hw + T, CEIL + (0.0 if look == 2 else RECESS), -hd + T), Vector3(hw - T, H, hd - T), c["ceil"], false, Vector3.ZERO)
	# the floor and the doorstep
	b.ab(c["floor_m"], Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), c["floor"])
	HB._step(b, DOOR[0], hd, 2.4, c["step"])
	# the name board on the front, over the window and the door: a moulded surround, the board in it (the words and
	# the look's ornaments are dress()'s)
	b.ab(MS.PAINT, Vector3(SIGN[0] - 0.12, SIGN[2] - 0.08, hd), Vector3(SIGN[1] + 0.12, SIGN[3] + 0.08, hd + 0.07), c["border"], false)
	b.ab(MS.PAINT_CLEAN, Vector3(SIGN[0], SIGN[2], hd + 0.05), Vector3(SIGN[1], SIGN[3], hd + 0.11), c["board"], false)
	b.solid(Vector3(SIGN[0] - 0.12, SIGN[2] - 0.08, hd), Vector3(SIGN[1] + 0.12, SIGN[3] + 0.08, hd + 0.11))
	_inside_shell(b, HB, look, op, dd)
	IN.build(b, look, HB)


# The roof's top surface over z.
static func roof_y(z: float) -> float:
	return ROOF_Y0 + (D * 0.5 - T - z) * ROOF_PITCH


# The front parapet and coping; the side walls raked up under the roof and the back wall carried up to it; the
# skillion; a fascia along the back and flashings down the sides.
static func _roof(b, c: Dictionary, look: int) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var trim: Color = c["trim"]
	var zf := hd - T   # the parapet's back face
	b.ab(c["wall_m"], Vector3(-hw, H, zf), Vector3(hw, H + PARAPET, hd), c["wall"])
	b.ab(MS.PAINT, Vector3(-hw - 0.05, H + PARAPET, zf - 0.06), Vector3(hw + 0.05, H + PARAPET + 0.08, hd + 0.05), trim)
	var zb := -hd
	for side: String in ["left", "right"]:
		SR.infill(b, c["wall_m"], side, W, D, [Vector2(zf, H), Vector2(zb, H), Vector2(zb, roof_y(zb) - 0.06), Vector2(zf, roof_y(zf) - 0.06)], T, c["wall"])
	b.ab(c["wall_m"], Vector3(-hw + T, H, zb), Vector3(hw - T, roof_y(zb) - 0.06, zb + T), c["wall"])
	# the sheet: tucked 6 cm into the parapet at the front, out over the sides and the back
	var x0 := -hw - OH
	var x1 := hw + OH
	var z1 := zf + 0.06
	var z0 := zb - OH
	var rc: Color = ROOF_COL[look]
	K.prism(b, K.SEAM, [Vector3(x0, roof_y(z1), z1), Vector3(x1, roof_y(z1), z1), Vector3(x1, roof_y(z0), z0), Vector3(x0, roof_y(z0), z0)], ROOF_TH, rc)
	# the fascia under the back edge, the flashings down each side's edge (looks only)
	b.box(MS.PAINT, Vector3(0.0, roof_y(z0) - 0.12, z0 - 0.025), Vector3(x1 - x0 + 0.06, 0.2, 0.05), trim, false)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (hw + OH + 0.02)
		SR.rake(b, MS.PAINT, Vector3(x, roof_y(z1) - 0.04, z1), Vector3(x, roof_y(z0) - 0.04, z0 - 0.04), Vector3.RIGHT, Vector2(0.04, 0.2), trim)
	# a downpipe off the fascia at the back corner (looks only)
	b.box(MS.PAINT, Vector3(hw - 0.3, (roof_y(z0) - 0.2) * 0.5, zb - 0.07), Vector3(0.08, roof_y(z0) - 0.2, 0.08), Color(trim).darkened(0.15), false)
	b.box(MS.PAINT, Vector3(hw - 0.3, roof_y(z0) - 0.22, (zb - 0.07 + z0) * 0.5 - 0.01), Vector3(0.066, 0.07, absf(z0 - zb) + 0.02), Color(trim).darkened(0.15), false)


# Linings: plaster (or the look's colour) on every wall, a skirting, a cornice band under the ceiling; each runs 2 mm
# into the door's casing (house_kit.bands).
static func _inside_shell(b, HB, look: int, op: Dictionary, dd: Dictionary) -> void:
	var c := pal(look, HB)
	var dk := [dd]
	b.shell(c["in_m"], W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, CEIL - 0.004, K.bands(op, 0.06, dk, -1, DK, 2), c["inner"], c["trim"], null, false, 0.012, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.12, K.bands(op, 0.14, dk, -1, DK, 3), c["skirt"], c["skirt"], null, false, 0.065, false)


# ---------------------------------------------------------------- the dressing

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	if not _cache.has(look):
		var HB = load("res://scripts/hollow_buildings.gd")
		var c := pal(look, HB)
		var k := {}
		DK.draw(k, front_door(look))
		K.window(k, W, D, SIDE_WIN, c["trim"], Vector2i(2, 3))
		_shop_window(k, c)
		_sign(k, look, c)
		match look:
			0: _outside_heaven(k)
			1: _outside_hell(k)
			_: _outside_plain(k, c)
		_roof_kit(k, look, c)
		IN.dress(k, look, c)
		F10.take_clouds(k, "computer_shop%d" % look)
		_cache[look] = commit(k)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[look]
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	F10.hang_clouds(mi, "computer_shop%d" % look)
	var warm: Color = [Color(1.0, 0.96, 0.88), Color(1.0, 0.62, 0.42), Color(0.95, 0.97, 1.0), Color(1.0, 0.92, 0.8)][look]
	K.light(root, Vector3(-2.0, 3.25, 0.9), warm, 0.7, 6.0)
	K.light(root, Vector3(2.0, 3.25, 0.6), warm, 0.65, 6.0)
	K.light(root, Vector3(-0.2, 3.25, -2.5), warm, 0.6, 5.5)
	if look == 1:   # (the firewall's glow on the counter and the staff behind it: steady)
		K.light(root, Vector3(-0.2, 1.9, -3.0), Color(1.0, 0.45, 0.18), 0.55, 3.5)


# Buckets into one mesh: the house kit's materials, and this shop's own (screens, LEDs, flames, the sand).
static func commit(k: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		if m == F10.BAGS:   # (finish2_b10.gd's own: normals and materials of theirs)
			F10.put(mesh, k[m])
			continue
		var st: SurfaceTool = k[m]
		if m == "cs_screen" or m == "cs_flame" or m == "cs_solar":
			st.commit(mesh)   # (normals and UVs set as drawn)
		else:
			st.index()
			st.generate_normals()
			st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m))
	return mesh


# A shop window: one big pane between steel mullion and transom, in the shell's own frame.
static func _shop_window(k: Dictionary, c: Dictionary) -> void:
	var hd := D * 0.5
	var x0: float = DISPLAY[1] - DISPLAY[2] * 0.5 + 0.014
	var x1: float = DISPLAY[1] + DISPLAY[2] * 0.5 - 0.014
	var y0: float = DISPLAY[3] + 0.014
	var y1: float = DISPLAY[4] - 0.014
	var z := hd - 0.07
	var frame: Color = c["frame"]
	var steel := K.s(k, "steel")
	# the frame inside the shell's opening: sill, head and jambs, then the transom and the mullion
	P.hbox(steel, Vector3((x0 + x1) * 0.5, y0 + 0.03, z), Vector3(x1 - x0, 0.06, 0.09), frame)
	P.hbox(steel, Vector3((x0 + x1) * 0.5, y1 - 0.03, z), Vector3(x1 - x0, 0.06, 0.088), frame)
	for x: float in [x0 + 0.03, x1 - 0.03]:
		P.hbox(steel, Vector3(x, (y0 + y1) * 0.5, z), Vector3(0.06, y1 - y0 - 0.12, 0.086), frame)
	P.hbox(steel, Vector3((x0 + x1) * 0.5, 2.2, z), Vector3(x1 - x0 - 0.12, 0.05, 0.07), frame)
	P.hbox(steel, Vector3(DISPLAY[1], (y0 + 0.06 + 2.175) * 0.5, z), Vector3(0.05, 2.175 - y0 - 0.06, 0.07), frame)
	P.hbox(K.s(k, "glass"), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), Vector3(x1 - x0 - 0.1, y1 - y0 - 0.1, 0.01), Color.WHITE)


# The name board's words and the slogan under them (flat lettering a hair off the board's face).
static func _sign(k: Dictionary, look: int, c: Dictionary) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var hd := D * 0.5
	var z := hd + 0.119   # (the board is a looks-only box: it grows 4 mm)
	var st := K.s(k, "gloss")
	var mid: float = (SIGN[0] + SIGN[1]) * 0.5
	TF._text_flat(st, NAMES[look], Vector3(mid, 3.14, z), 0.32, SIGN[1] - SIGN[0] - 0.4, c["ink"])
	TF._text_flat(st, SLOGANS[look], Vector3(mid, 2.95, z), 0.1, SIGN[1] - SIGN[0] - 1.2, Color(c["ink"]).lerp(c["board"], 0.25))


# Heaven: white wings either side of the board, a gilt halo over it, cloud puffs on the parapet's corners.
static func _outside_heaven(k: Dictionary) -> void:
	var HS = load("res://scripts/house_shop.gd")
	var hd := D * 0.5
	var wing := Color(0.97, 0.96, 0.93)
	for sx: float in [-1.0, 1.0]:
		var at := Vector3(sx * (SIGN[1] + 0.17), 3.05, hd + 0.002)   # (laid on the wall, one-sided)
		HS._wing(load("res://scripts/demon_den.gd")._st(k, "wings"), at, sx, 1.15, Vector3.RIGHT, Vector3.UP, Vector3.BACK, wing, true, false)
	torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70.0)), Vector3(0.0, 3.9, hd + 0.3)), 0.36, 0.028, Color("#d8b65e"), 28, 8)
	var puffs := K.s(k, "paint")
	var top := H + PARAPET + 0.08
	for sx: float in [-1.0, 1.0]:
		for p: Array in [[Vector3(4.62, top - 0.06, hd - 0.12), Vector3(0.36, 0.26, 0.3)], [Vector3(4.2, top - 0.08, hd - 0.1), Vector3(0.3, 0.2, 0.26)],
				[Vector3(4.7, top - 0.08, hd - 0.3), Vector3(0.28, 0.2, 0.3)]]:
			var at: Vector3 = p[0]
			P.blob(puffs, Vector3(at.x * sx, at.y, at.z), p[1], Color(0.98, 0.98, 0.97), 0.05, at.x * sx, Color(1, 1, 1), 6)


# Hell: horns rising from the parapet's front corners, iron spikes along the front coping, flames along the board.
static func _outside_hell(k: Dictionary) -> void:
	var hd := D * 0.5
	var top := H + PARAPET + 0.08
	var bone := Color("#d9cdb5")
	for sx: float in [-1.0, 1.0]:
		horn(K.s(k, "gloss"), Vector3(sx * 4.72, top - 0.12, hd - 0.18), Vector3(sx * 0.35, 1.0, 0.15), Vector3(-sx, 0.2, 0.0), 1.15, 0.17, bone, Color("#2a1a16"))
	for i in 15:
		var x := lerpf(-4.3, 4.3, i / 14.0)
		P.lathe(K.s(k, "iron"), [[0.0, 0.0, Color(0.16, 0.14, 0.13)], [0.045, 0.0], [0.04, 0.02], [0.0, 0.3]], Vector3(x, top - 0.004, hd - 0.12), 6)
	flames(k, Vector3(SIGN[0] + 0.2, SIGN[3] + 0.075, hd + 0.03), Vector3(SIGN[1] - 0.2, SIGN[3] + 0.075, hd + 0.03), 0.45, 2, 3.0)
	# an ember line under the board
	P.hbox(K.s(k, "cs_led"), Vector3(0.0, SIGN[2] - 0.095, hd + 0.04), Vector3(SIGN[1] - SIGN[0], 0.02, 0.02), Color(0.92, 0.32, 0.1, 1.0))


# Plain: a round blade sign over the door with a power symbol on both faces.
static func _outside_plain(k: Dictionary, c: Dictionary) -> void:
	var hd := D * 0.5
	var at := Vector3(4.0, 3.05, hd + 0.42)
	var iron := K.s(k, "iron")
	P.hbox(iron, Vector3(4.0, 3.32, hd + 0.03), Vector3(0.14, 0.2, 0.06), Color(0.2, 0.21, 0.22))
	DK.tube(iron, [Vector3(4.0, 3.32, hd + 0.06), Vector3(4.0, 3.32, hd + 0.62)], 0.014, Color(0.2, 0.21, 0.22), 6)
	for z: float in [hd + 0.3, hd + 0.56]:
		DK.tube(iron, [Vector3(4.0, 3.32, z), Vector3(4.0, 3.32 - 0.07, z)], 0.006, Color(0.2, 0.21, 0.22), 6)
	var xf := Transform3D(Basis(Vector3.BACK, -PI * 0.5), at)   # (the lathe's up turned to +x: the disc faces +-x)
	P.into(K.s(k, "gloss"), xf, func(t: SurfaceTool) -> void:
		P.lathe(t, [[0.0, -0.03, c["board"]], [0.24, -0.03], [0.25, -0.02, c["border"]], [0.25, 0.02], [0.24, 0.03, c["board"]], [0.0, 0.03]], Vector3.ZERO, 32), true)
	for sd: float in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, PI * 0.5 * sd), at + Vector3(sd * 0.0315, 0, 0))
		power_icon(K.s(k, "cs_led"), face, 0.13, Color(c["ink"], 1.0))


# On the roof: a dish on a mast at the back corner; solar panels flush on the slope facing the street (hell: three
# pairs, and two cooling units with a red glow down in their fans, steady).
static func _roof_kit(k: Dictionary, look: int, c: Dictionary) -> void:
	var hd := D * 0.5
	var hw := W * 0.5
	var up := Vector3(0.0, 1.0, ROOF_PITCH).normalized()          # the slope's normal
	var down := Vector3.RIGHT.cross(up)                            # down the slope (toward the street)
	var metal := Color(0.7, 0.71, 0.73)
	var zd := -hd + 0.9
	SR.dish(k, Vector3(hw - 0.9, roof_y(zd) + 0.02, zd), Vector3(-0.35, 0.5, 0.6), 0.42, Color(0.9, 0.9, 0.88) if look != 1 else Color(0.22, 0.2, 0.2), metal, up)
	if look != 1:
		_condensers(k, look)
	if look == 1:
		var iron := K.s(k, "iron")
		for x: float in [-2.6, -0.9]:
			var z := 1.2
			var y := roof_y(z)
			P.hbox(iron, Vector3(x, y + 0.02, z), Vector3(1.2, 0.3, 1.0), Color(0.14, 0.13, 0.13))   # (its foot, into the slope)
			P.hbox(iron, Vector3(x, y + 0.55, z), Vector3(1.1, 0.8, 0.9), Color(0.2, 0.18, 0.18))
			for j in 4:
				P.hbox(iron, Vector3(x, y + 0.3 + j * 0.15, z + 0.452), Vector3(0.9, 0.025, 0.012), Color(0.1, 0.09, 0.09))
			# the fan's shroud, and the fan turning over a red glow under its grille (fan_top: Dec 15, was still)
			P.lathe(iron, [[0.36, 0.0, Color(0.12, 0.11, 0.11)], [0.36, 0.06], [0.33, 0.06], [0.33, 0.0]], Vector3(x, y + 0.945, z), 20)
			fan_top(k, Vector3(x, y + 0.956, z), 0.33, Color(0.2, 0.18, 0.18), true)
	var bas := Basis(Vector3.RIGHT, up, down)
	var steel := K.s(k, "steel")
	var cells := uv_st(k, "cs_solar")
	for row in 2:
		for i in (5 if look != 1 else 3):   # (hell has its cooling units on the left half)
			var x := (-3.2 if look != 1 else 0.78) + i * 1.12
			var zc := 2.55 - row * 1.78
			var at := Vector3(x, roof_y(zc), zc) + up * 0.075
			P.hbox(steel, at, Vector3(1.04, 0.04, 1.68), metal, bas)
			var t := at + up * 0.0205
			var hx := Vector3.RIGHT * 0.5
			var hz := down * 0.82
			uv_quad(cells, t - hx + hz, t + hx + hz, t + hx - hz, t - hx - hz, up, Vector2(0, 0), Vector2(6, 10), Color.WHITE)
			# two rails under it
			for sx: float in [-0.3, 0.3]:
				P.hbox(steel, at - up * 0.045 + Vector3.RIGHT * sx, Vector3(0.04, 0.06, 1.6), metal.darkened(0.2), bas)


# The server wall's cooling (Dec 15, Ted: "with that big server - we need an A/C unit on the roof"): two condensers
# over the server corner at the back left (heaven, plain; hell keeps its two cooling units at the front). Each stands
# level on two steel rails across the slope: a casing, a coil behind a wire guard on three sides, a service panel to
# the street, a fan turning under its grille on top (fan_top); an isolator box on a post between them, and each one's
# line set (an insulated suction pipe and a copper liquid pipe) out of its back and down into a hooded roof curb.
# Sizes are first guesses.
const COND_X := [-3.95, -2.85]
const COND_Z := -2.25
const COND_W := 0.92
const COND_H := 0.72


static func _condensers(k: Dictionary, look: int) -> void:
	var body: Color = [Color("#eeece6"), Color("#2a2625"), Color("#c3c7cb"), Color("#cdc6b4")][look]
	var steel := K.s(k, "steel")
	var rail := Color(0.55, 0.57, 0.6)
	var coil := Color(0.17, 0.18, 0.19)
	var wire := Color(0.6, 0.62, 0.64)
	var w := COND_W
	var h := COND_H
	var zc := COND_Z
	var yl := roof_y(zc - w * 0.5 - 0.04) + 0.12   # the casings' feet, level
	var hw := w * 0.5
	for x: float in COND_X:
		for rz: float in [zc - hw + 0.1, zc + hw - 0.1]:
			var yb := roof_y(rz) - 0.04
			P.hbox(steel, Vector3(x, (yb + yl) * 0.5, rz), Vector3(w + 0.16, yl - yb, 0.08), rail)
		var ym := yl + h * 0.5
		P.hbox(steel, Vector3(x, ym, zc), Vector3(w, h, w), body)
		# the coil and its guard on the two sides and the back: the coil 1-11 mm proud, wires over it
		for n: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			var along := Vector3(absf(n.z), 0.0, absf(n.x))
			var fc := Vector3(x, ym, zc) + n * (hw + 0.006)
			P.hbox(steel, fc, along * (w - 0.12) + Vector3.UP * (h - 0.16) + n.abs() * 0.01, coil)
			var wc := Vector3(x, ym, zc) + n * (hw + 0.016)
			for i in 13:
				var off := lerpf(-hw + 0.07, hw - 0.07, i / 12.0)
				P.hbox(steel, wc + along * off, along * 0.008 + Vector3.UP * (h - 0.14) + n.abs() * 0.008, wire)
			for dy: float in [-(h * 0.5 - 0.075), h * 0.5 - 0.075]:
				P.hbox(steel, wc + Vector3.UP * dy + n * 0.006, along * (w - 0.1) + Vector3.UP * 0.008 + n.abs() * 0.008, wire)
		# the service panel to the street, its handle and rating plate
		var front := zc + hw
		P.hbox(steel, Vector3(x + 0.12, ym - 0.04, front + 0.006), Vector3(0.5, 0.44, 0.01), Color(body).lightened(0.06))
		P.hbox(steel, Vector3(x + 0.3, ym - 0.04, front + 0.02), Vector3(0.03, 0.12, 0.022), Color(0.25, 0.26, 0.27))
		P.hbox(K.s(k, "paint"), Vector3(x - 0.05, ym + 0.1, front + 0.0125), Vector3(0.12, 0.07, 0.004), Color(0.85, 0.85, 0.82))
		if look == 0:   # a gilt band round the top
			P.hbox(K.s(k, "gilt"), Vector3(x, yl + h - 0.04, zc), Vector3(w + 0.03, 0.03, w + 0.03), Color("#d8b65e"))
		# the shroud and the fan on top
		P.lathe(steel, [[0.4, 0.0, Color(body).darkened(0.12)], [0.4, 0.07], [0.37, 0.07], [0.37, 0.0], [0.4, 0.0]], Vector3(x, yl + h - 0.005, zc), 24)
		fan_top(k, Vector3(x, yl + h + 0.006, zc), 0.37, Color(body).darkened(0.05), false, 0.012)
		# the line set: out of the back, along, and down into a hooded curb on the roof
		var zcurb := zc - hw - 0.32
		var px := x + 0.22
		var ry := roof_y(zcurb)
		P.hbox(steel, Vector3(px + 0.04, ry + 0.03, zcurb), Vector3(0.26, 0.16, 0.24), Color(0.5, 0.52, 0.55))
		P.hbox(steel, Vector3(px + 0.04, ry + 0.13, zcurb), Vector3(0.32, 0.05, 0.3), Color(0.58, 0.6, 0.63))
		var ye := yl + 0.2
		for pipe: Array in [[0.0, 0.028, Color(0.08, 0.08, 0.09), "iron"], [0.08, 0.009, Color(0.78, 0.48, 0.3), "brass"]]:
			var ox: float = pipe[0]
			DK.tube(K.s(k, pipe[3]), [Vector3(px + ox, ye, zc - hw + 0.02), Vector3(px + ox, ye, zcurb + 0.12), Vector3(px + ox, ye - 0.04, zcurb + 0.03),
					Vector3(px + ox, ry + 0.14, zcurb)], pipe[1], pipe[2], 8)
	# the isolator in front of the gap between them: a post, a grey box with its red handle, conduit into each unit's
	# front beside its service panel
	var ix: float = (COND_X[0] + COND_X[1]) * 0.5
	var iz := zc + hw + 0.2
	var iy := yl + 0.42
	P.hbox(steel, Vector3(ix, (roof_y(iz - 0.09) - 0.04 + iy + 0.1) * 0.5, iz - 0.09), Vector3(0.05, iy + 0.1 - roof_y(iz - 0.09) + 0.04, 0.05), rail)
	P.hbox(steel, Vector3(ix, iy, iz), Vector3(0.16, 0.24, 0.12), Color(0.62, 0.64, 0.66))
	P.hbox(steel, Vector3(ix, iy + 0.02, iz + 0.07), Vector3(0.03, 0.1, 0.03), Color(0.85, 0.2, 0.12))
	for sx: float in [-1.0, 1.0]:
		var xe := ix + sx * 0.14
		DK.tube(steel, [Vector3(ix + sx * 0.07, iy - 0.07, iz), Vector3(xe - sx * 0.03, iy - 0.07, iz), Vector3(xe, iy - 0.07, iz - 0.04),
				Vector3(xe, iy - 0.07, zc + hw - 0.02)], 0.012, Color(0.5, 0.52, 0.55), 6)


# A condenser's fan seen from above, turning in the roof shader (cs_solar, COLOR.a under 0.9): a quad over the casing's
# top, the casing's own colour round an opening of radius r, the blades under a wire grille; `hot` glows red down in it.
# `skirt` closes the slit between the quad and the top it stands on (test_faces saw the quad's back through it).
static func fan_top(k: Dictionary, at: Vector3, r: float, col: Color, hot: bool, skirt := 0.0) -> void:
	var h := r / 0.86   # (the opening is 0.86 of the quad's half-width)
	var a := at + Vector3(-h, 0.0, h)
	var b2 := at + Vector3(h, 0.0, h)
	var c := at + Vector3(h, 0.0, -h)
	var d := at + Vector3(-h, 0.0, -h)
	var tone := Color(col, 0.3 if hot else 0.7)
	var st := uv_st(k, "cs_solar")
	uv_quad(st, a, b2, c, d, Vector3.UP, Vector2(0, 0), Vector2(1, 1), tone)
	if skirt > 0.0:   # (UV 0,0 is outside the opening: the casing's colour)
		var dn := Vector3.DOWN * skirt
		for e: Array in [[a, b2, Vector3.BACK], [b2, c, Vector3.RIGHT], [c, d, Vector3.FORWARD], [d, a, Vector3.LEFT]]:
			uv_quad(st, e[0], e[1], e[1] + dn, e[0] + dn, e[2], Vector2.ZERO, Vector2.ZERO, tone)
		uv_quad(st, a + dn, b2 + dn, c + dn, d + dn, Vector3.DOWN, Vector2.ZERO, Vector2.ZERO, tone)   # (closed underneath)


# ---------------------------------------------------------------- shared drawing

# A torus: its axis xf.basis.y, through xf.origin (r the ring, rt the tube).
static func torus(st: SurfaceTool, xf: Transform3D, r: float, rt: float, col: Color, seg := 24, sides := 6) -> void:
	P.grp(st)
	for i in seg:
		for j in sides:
			var pt := func(a: int, b2: int) -> Vector3:
				var u := TAU * a / seg
				var v := TAU * b2 / sides
				return xf * Vector3(cos(u) * (r + rt * cos(v)), rt * sin(v), sin(u) * (r + rt * cos(v)))
			var cen := xf * Vector3(cos(TAU * (i + 0.5) / seg) * r, 0.0, sin(TAU * (i + 0.5) / seg) * r)
			var a: Vector3 = pt.call(i, j)
			var bb: Vector3 = pt.call(i + 1, j)
			var cc: Vector3 = pt.call(i + 1, j + 1)
			var dd: Vector3 = pt.call(i, j + 1)
			CP._quad(st, a, bb, cc, dd, col, (a + cc) * 0.5 - cen)
	P.grp0(st)


# A horn from `base` along a bending path (up `dir`, curling toward `curl`), closed at both ends: ridged bone toward
# the tip, dark at the root.
static func horn(st: SurfaceTool, base: Vector3, dir: Vector3, curl: Vector3, ln: float, r: float, tip: Color, root: Color) -> void:
	var pts := [base - dir.normalized() * 0.01]
	var radii := [0.0]
	var p := base
	var d := dir.normalized()
	var n := 9
	for i in n + 1:
		var f := float(i) / n
		pts.append(p)
		radii.append(maxf(r * (1.0 - f) + 0.004, 0.004) if i < n else 0.0)
		p += d * (ln / n)
		d = (d + curl.normalized() * 0.16).normalized()
	# rings carried along the path (one frame turned bit by bit, so the joints meet), closed at both ends
	var sides := 10
	var rings := []
	var side := Vector3.RIGHT
	for i in pts.size():
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := t.cross(side)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
	P.grp(st)
	for i in pts.size() - 1:
		var col := root.lerp(tip, smoothstep(0.1, 0.6, float(i) / (pts.size() - 1)))
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for j in sides:
			var a: Vector3 = rings[i][j]
			var b2: Vector3 = rings[i + 1][j]
			var c2: Vector3 = rings[i + 1][(j + 1) % sides]
			var d2: Vector3 = rings[i][(j + 1) % sides]
			if float(radii[i]) < 0.0001:
				CP._tri(st, a, b2, c2, col, (b2 + c2) * 0.5 - mid)
			elif float(radii[i + 1]) < 0.0001:
				CP._tri(st, a, b2, d2, col, (a + d2) * 0.5 - mid)
			else:
				CP._quad(st, a, b2, c2, d2, col, (a + c2) * 0.5 - mid)
	P.grp0(st)


# Flames (cs_flame) burning along a to b, `tall` at their tallest, `layers` deep a few cm apart: the shared flame
# (flame_fx.gd, Dec 14: flat cards before), a row of tongues with a lower row in front. (`u_per_m` was the old
# cards' noise scale.)
static func flames(k: Dictionary, a: Vector3, b2: Vector3, tall: float, layers: int, _u_per_m := 3.0) -> void:
	var st := uv_st(k, "cs_flame")
	var out := (b2 - a).cross(Vector3.UP).normalized()
	var depth := 0.035 * layers
	FlameFX.row(st, a - out * depth * 0.3, b2 - out * depth * 0.3, tall, 0.1, {"depth": depth, "embers": 0.6})
	FlameFX.row(st, a + out * depth * 0.4, b2 + out * depth * 0.4, tall * 0.6, 0.55, {"depth": depth * 0.5, "embers": 0.0, "bright": 0.85})


# A power symbol (a broken ring and a bar) on a face: xf's z is out of it.
static func power_icon(st: SurfaceTool, xf: Transform3D, r: float, col: Color) -> void:
	var n := 20
	for i in n:
		var a0 := deg_to_rad(-50.0 + 280.0 * i / n) - PI * 0.5
		var a1 := deg_to_rad(-50.0 + 280.0 * (i + 1) / n) - PI * 0.5
		var o0 := Vector3(cos(a0), -sin(a0), 0)
		var o1 := Vector3(cos(a1), -sin(a1), 0)
		CP._quad(st, xf * (o0 * r), xf * (o1 * r), xf * (o1 * r * 0.8), xf * (o0 * r * 0.8), col, xf.basis.z)
	CP._quad(st, xf * Vector3(-r * 0.1, r * 0.05, 0), xf * Vector3(r * 0.1, r * 0.05, 0), xf * Vector3(r * 0.1, r * 1.05, 0), xf * Vector3(-r * 0.1, r * 1.05, 0), col, xf.basis.z)


# Flat lettering on any face: xf's origin is the baseline's middle, its z out of the face.
static func text(st: SurfaceTool, txt: String, xf: Transform3D, h: float, fit: float, col: Color, align := 0) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	P.into(st, xf, func(t: SurfaceTool) -> void:
		TF._text_flat(t, txt, Vector3.ZERO, h, fit, col, 0.0, align))


# A bucket whose vertices carry their own UV and normal (screens and flames).
static func uv_st(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		k[m] = st
	return k[m]


# A quad a-b-c-d (bottom left, bottom right, top right, top left) facing `n`, UV from uv0 (at a) to uv1 (at c).
static func uv_quad(st: SurfaceTool, a: Vector3, b2: Vector3, c: Vector3, d: Vector3, n: Vector3, uv0: Vector2, uv1: Vector2, col: Color) -> void:
	var corners := [[a, uv0], [b2, Vector2(uv1.x, uv0.y)], [c, uv1], [d, Vector2(uv0.x, uv1.y)]]
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		var p0: Vector3 = corners[tri[0]][0]
		var p1: Vector3 = corners[tri[1]][0]
		var p2: Vector3 = corners[tri[2]][0]
		var order: Array = tri if (p1 - p0).cross(p2 - p0).dot(n) < 0.0 else [tri[0], tri[2], tri[1]]
		for j: int in order:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(corners[j][1])
			st.add_vertex(corners[j][0])


# ---------------------------------------------------------------- materials

# The screens' and LEDs' shader (unshaded, opaque). mode 0: a screen, its scene from COLOR.r * 8 (0 heaven sky,
# 1 hell lava, 2 a desktop, 3 a side-scroller, 4 a space shooter, 5 a top-down arena, 6 the hide-and-seek cartoon (COLOR.b 1: in a sandbox), 7 a loader),
# COLOR.g its own phase. mode 1: an LED or glow strip in COLOR.rgb; COLOR.a 1 steady, under 1 a slow breath (a
# 3-7 s period). Colours written as seen, made linear once here; the brightest is 0.86 (0.72 linear), well under the
# glow threshold (0.95), and nothing changes brightness faster than ~0.35 Hz (scenes only drift).
const FX_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform int mode = 0;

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
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.03 + 17.0) * 0.3 + vn(p * 4.1 + 31.0) * 0.15;
}
float ring(vec2 p, vec2 c, float r, float w) {
	return smoothstep(w, w * 0.35, abs(length(p - c) - r));
}
float boxm(vec2 p, vec2 lo, vec2 hi) {
	vec2 a = smoothstep(lo - 0.004, lo + 0.004, p) * (1.0 - smoothstep(hi - 0.004, hi + 0.004, p));
	return a.x * a.y;
}

// ---- the cartoon behind the counter in the plain looks (scene 6; Ted, Dec 15: the status board's green squares went)
float sd_box(vec2 p, vec2 b) {
	vec2 q = abs(p) - b;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}
float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
float sd_ell(vec2 p, vec2 r) {
	float k0 = length(p / r);
	float k1 = max(length(p / (r * r)), 1e-4);
	return k0 * (k0 - 1.0) / k1;
}
float sd_tri(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
	vec2 e0 = p1 - p0;
	vec2 e1 = p2 - p1;
	vec2 e2 = p0 - p2;
	vec2 v0 = p - p0;
	vec2 v1 = p - p1;
	vec2 v2 = p - p2;
	vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float sg = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(q0, q0), sg * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(q1, q1), sg * (v1.x * e1.y - v1.y * e1.x))),
			vec2(dot(q2, q2), sg * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}
float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}
float cover(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}
// a shape d filled with col inside an outline w wide (cartoon style: the outline a darker shade, never black)
void ink(inout vec3 c, float d, vec3 col, vec3 edge, float w, float px, float a) {
	c = mix(c, edge, cover(d - w, px) * a);
	c = mix(c, col, cover(d, px) * a);
}

// The hiding place: a crate (v 0) or a sandcastle (v 1), q from the middle of its foot.
void hs_prop(inout vec3 c, vec2 q, float v, float px) {
	if (v < 0.5) {
		vec2 o = q - vec2(0.0, 0.088);
		float d = sd_box(o, vec2(0.084));
		float inner = sd_box(o, vec2(0.062));
		ink(c, d, vec3(0.62, 0.42, 0.22), vec3(0.32, 0.2, 0.1), 0.007, px, 1.0);
		c = mix(c, vec3(0.76, 0.55, 0.32), cover(inner, px));
		float seam = min(abs(o.y - 0.021), abs(o.y + 0.021)) - 0.002;
		c = mix(c, vec3(0.55, 0.36, 0.18), cover(max(seam, inner), px));
		c = mix(c, vec3(0.4, 0.26, 0.13), cover(abs(inner) - 0.0025, px));
		float brace = max(sd_seg(o, vec2(-0.062, -0.062), vec2(0.062, 0.062)) - 0.012, inner);
		ink(c, brace, vec3(0.68, 0.47, 0.26), vec3(0.4, 0.26, 0.13), 0.003, px, 1.0);
		for (int i = 0; i < 4; i++) {   // nail heads at the corners
			vec2 nh = vec2(float(i % 2) * 2.0 - 1.0, float(i / 2) * 2.0 - 1.0) * 0.073;
			c = mix(c, vec3(0.3, 0.27, 0.25), cover(length(o - nh) - 0.0045, px));
		}
	} else {
		float base = sd_box(q - vec2(0.0, 0.045), vec2(0.092, 0.045));
		float tower = sd_box(q - vec2(0.0, 0.122), vec2(0.04, 0.042));
		float cren = min(sd_box(q - vec2(-0.072, 0.1), vec2(0.014, 0.012)), sd_box(q - vec2(0.072, 0.1), vec2(0.014, 0.012)));
		cren = min(cren, min(sd_box(q - vec2(-0.026, 0.172), vec2(0.011, 0.011)), sd_box(q - vec2(0.026, 0.172), vec2(0.011, 0.011))));
		float d = min(min(base, tower), cren);
		ink(c, d, vec3(0.93, 0.8, 0.55), vec3(0.62, 0.47, 0.27), 0.006, px, 1.0);
		c = mix(c, vec3(0.82, 0.67, 0.43), cover(abs(q.y - 0.06) - 0.002, px) * cover(base, px));   // a line round the mould
		float door = min(sd_box(q - vec2(0.0, 0.017), vec2(0.018, 0.017)), length(q - vec2(0.0, 0.034)) - 0.018);
		c = mix(c, vec3(0.4, 0.29, 0.17), cover(door, px));
		c = mix(c, vec3(0.4, 0.29, 0.17), cover(length(q - vec2(0.0, 0.128)) - 0.012, px));
		ink(c, sd_seg(q, vec2(0.0, 0.18), vec2(0.0, 0.245)) - 0.002, vec3(0.45, 0.3, 0.18), vec3(0.45, 0.3, 0.18), 0.0, px, 1.0);
		ink(c, sd_tri(q, vec2(0.002, 0.245), vec2(0.002, 0.212), vec2(0.048, 0.23)), vec3(0.95, 0.45, 0.2), vec3(0.6, 0.22, 0.08), 0.003, px, 1.0);
	}
}

// The demon, q from between its feet: tail, feet, horns, one round body-and-head, eyes looking `lk` (-1..1), a grin
// with its tongue out by `tongue` (0..1).
void hs_demon(inout vec3 c, vec2 q, float lk, float tongue, float px) {
	vec3 red = vec3(0.84, 0.2, 0.15);
	vec3 dk = vec3(0.4, 0.07, 0.05);
	float tl = min(sd_seg(q, vec2(-0.05, 0.06), vec2(-0.12, 0.085)), sd_seg(q, vec2(-0.12, 0.085), vec2(-0.125, 0.15))) - 0.008;
	float tip = sd_tri(q, vec2(-0.147, 0.142), vec2(-0.103, 0.142), vec2(-0.125, 0.188));
	ink(c, min(tl, tip), red, dk, 0.006, px, 1.0);
	float ft = min(sd_ell(q - vec2(-0.036, 0.013), vec2(0.03, 0.015)), sd_ell(q - vec2(0.036, 0.013), vec2(0.03, 0.015)));
	ink(c, ft, vec3(0.55, 0.1, 0.08), dk, 0.006, px, 1.0);
	float hn = min(sd_tri(q, vec2(-0.052, 0.222), vec2(-0.02, 0.246), vec2(-0.072, 0.302)), sd_tri(q, vec2(0.052, 0.222), vec2(0.02, 0.246), vec2(0.072, 0.302)));
	ink(c, hn, vec3(0.96, 0.9, 0.76), vec3(0.45, 0.35, 0.25), 0.006, px, 1.0);
	float bd = smin(sd_ell(q - vec2(0.0, 0.088), vec2(0.072, 0.07)), length(q - vec2(0.0, 0.19)) - 0.068, 0.04);
	ink(c, bd, red, dk, 0.007, px, 1.0);
	c = mix(c, vec3(0.93, 0.42, 0.32), cover(sd_ell(q - vec2(0.0, 0.075), vec2(0.045, 0.04)), px));
	for (int i = 0; i < 2; i++) {
		float sx = float(i) * 2.0 - 1.0;
		ink(c, sd_ell(q - vec2(sx * 0.026, 0.2), vec2(0.018, 0.022)), vec3(0.98, 0.97, 0.93), dk, 0.004, px, 1.0);
		c = mix(c, vec3(0.08, 0.06, 0.06), cover(length(q - vec2(sx * 0.026 + lk * 0.008, 0.197)) - 0.0095, px));
	}
	float mouth = max(sd_ell(q - vec2(0.0, 0.162), vec2(0.034, 0.022)), q.y - 0.162);
	c = mix(c, vec3(0.3, 0.04, 0.04), cover(mouth, px));
	c = mix(c, vec3(0.98, 0.97, 0.93), cover(max(mouth, 0.155 - q.y), px));   // teeth along the top
	if (tongue > 0.01) {
		ink(c, sd_ell(q - vec2(0.004, 0.145 - 0.012 * tongue), vec2(0.014, 0.02 * tongue)), vec3(0.96, 0.48, 0.55), vec3(0.6, 0.2, 0.25), 0.003, px, 1.0);
	}
}

// The angel, q from the middle of its robe: wings beating by `flap`, a gold halo, eyes looking `lk` (-1..1).
void hs_angel(inout vec3 c, vec2 q, float flap, float lk, float px) {
	vec3 wedge = vec3(0.55, 0.62, 0.78);
	for (int i = 0; i < 2; i++) {
		float sx = float(i) * 2.0 - 1.0;
		float an = 0.4 + flap;
		vec2 dir = vec2(sx * cos(an), sin(an));
		vec2 rel = q - vec2(sx * 0.03, 0.025);
		vec2 w = vec2(dot(rel, dir), dot(rel, vec2(-dir.y, dir.x) * sx));
		float wd = sd_ell(w - vec2(0.07, 0.0), vec2(0.075, 0.032));
		wd = min(wd, sd_ell(w - vec2(0.05, -0.022), vec2(0.05, 0.022)));
		ink(c, wd, vec3(0.98, 0.98, 1.0), wedge, 0.006, px, 1.0);
		c = mix(c, wedge, cover(abs(w.y + 0.006) - 0.0018, px) * cover(wd + 0.012, px) * step(0.03, w.x));
	}
	float robe = max(sd_ell(q - vec2(0.0, -0.02), vec2(0.062, 0.085)), -(q.y + 0.09));
	ink(c, robe, vec3(0.93, 0.95, 1.0), wedge, 0.006, px, 1.0);
	c = mix(c, vec3(0.96, 0.8, 0.36), cover(max(robe, q.y + 0.074), px));   // a gold hem
	ink(c, length(q - vec2(0.0, 0.075)) - 0.048, vec3(1.0, 0.86, 0.74), vec3(0.62, 0.44, 0.34), 0.005, px, 1.0);
	ink(c, max(length(q - vec2(0.0, 0.08)) - 0.053, 0.09 - q.y - 0.006 * sin(q.x * 160.0)), vec3(0.98, 0.79, 0.33), vec3(0.62, 0.45, 0.15), 0.005, px, 1.0);
	for (int i = 0; i < 2; i++) {
		float sx = float(i) * 2.0 - 1.0;
		c = mix(c, vec3(0.15, 0.2, 0.42), cover(length(q - vec2(sx * 0.018 + lk * 0.008, 0.072)) - 0.0075, px));
		c = mix(c, vec3(1.0, 0.62, 0.62), cover(length(q - vec2(sx * 0.031, 0.058)) - 0.009, px) * 0.45);
	}
	c = mix(c, vec3(0.45, 0.22, 0.18), cover(max(abs(length(q - vec2(0.0, 0.072)) - 0.022) - 0.0028, q.y - 0.056), px));
	float halo = abs(sd_ell(q - vec2(0.0, 0.152), vec2(0.05, 0.015))) - 0.0055;
	ink(c, halo, vec3(1.0, 0.85, 0.34), vec3(0.72, 0.5, 0.12), 0.003, px, 1.0);
}

// The game on the big screen: a demon walks in, sees an angel coming, poofs into a copy of the crate (sandcastle)
// beside it; the angel hovers, looks round, puzzled ("?"), while the demon's tail peeks out whenever it looks away;
// the angel flies off, the demon pops back out, sticks its tongue out after it and wanders off. A 20 s loop; every
// motion is smooth, the two poofs are soft puffs that swell and fade over 0.9 s (nothing flashes).
vec3 hide_and_seek(vec2 uv, vec2 a, float t, float v) {
	float px = max(fwidth(a.x), fwidth(a.y)) * 0.9 + 1e-5;
	float G = 0.2;
	float S = 1.25;
	float pxl = px / S;
	// the sky, a sun, drifting clouds, two rows of hills, the ground (grass, or a sandbox's sand and its board)
	vec3 c = mix(vec3(0.86, 0.94, 1.0), vec3(0.5, 0.72, 0.94), smoothstep(0.25, 1.0, uv.y));
	c = mix(c, vec3(1.0, 0.96, 0.72), cover(length(a - vec2(1.47, 0.83)) - 0.065, px));
	c = mix(c, vec3(1.0, 0.98, 0.86), (1.0 - smoothstep(0.065, 0.13, length(a - vec2(1.47, 0.83)))) * 0.35);
	float cl = fbm(vec2(a.x * 2.2 + t * 0.03, uv.y * 5.0));
	c = mix(c, vec3(0.99, 0.99, 1.0), smoothstep(0.58, 0.61, cl) * smoothstep(0.5, 0.7, uv.y) * 0.92);
	float h1 = 0.36 + 0.05 * sin(a.x * 3.1 + 1.0) + 0.02 * sin(a.x * 7.3);
	c = mix(c, v < 0.5 ? vec3(0.62, 0.79, 0.66) : vec3(0.7, 0.8, 0.72), cover(uv.y - h1, px));
	float h2 = 0.27 + 0.03 * sin(a.x * 5.0 + 2.0);
	c = mix(c, v < 0.5 ? vec3(0.47, 0.7, 0.45) : vec3(0.55, 0.74, 0.5), cover(uv.y - h2, px));
	if (v < 0.5) {
		c = mix(c, mix(vec3(0.32, 0.55, 0.26), vec3(0.43, 0.69, 0.34), uv.y / G), cover(uv.y - G, px));
		for (int i = 0; i < 9; i++) {   // daisies in the grass
			vec2 fp = vec2(0.08 + float(i) * 0.19 + 0.05 * sin(float(i) * 3.7), 0.05 + 0.1 * fract(float(i) * 0.618));
			c = mix(c, vec3(0.98, 0.98, 0.95), cover(length(a - fp) - 0.009, px));
			c = mix(c, vec3(0.98, 0.8, 0.25), cover(length(a - fp) - 0.004, px));
		}
	} else {
		vec3 sand = mix(vec3(0.84, 0.7, 0.47), vec3(0.95, 0.84, 0.6), uv.y / G);
		sand *= 1.0 - 0.05 * smoothstep(0.3, 1.0, sin(a.x * 46.0 + sin(uv.y * 38.0) * 2.0));
		c = mix(c, sand, cover(uv.y - G, px));
		c = mix(c, vec3(0.62, 0.42, 0.24), cover(uv.y - 0.05, px));   // the sandbox's front board
		float seams = min(abs(uv.y - 0.05) - 0.004, max((0.5 - abs(fract(a.x * 1.5) - 0.5)) / 1.5 - 0.003, uv.y - 0.05));
		c = mix(c, vec3(0.5, 0.33, 0.18), cover(seams, px));
		vec2 dq = a - vec2(1.5, G - 0.02);   // a rubber duck in the corner
		ink(c, sd_ell(dq - vec2(0.0, 0.032), vec2(0.05, 0.03)), vec3(1.0, 0.83, 0.15), vec3(0.72, 0.5, 0.06), 0.005, px, 1.0);
		ink(c, length(dq - vec2(0.03, 0.078)) - 0.025, vec3(1.0, 0.83, 0.15), vec3(0.72, 0.5, 0.06), 0.005, px, 1.0);
		ink(c, sd_tri(dq, vec2(0.05, 0.082), vec2(0.05, 0.066), vec2(0.078, 0.072)), vec3(0.98, 0.5, 0.12), vec3(0.7, 0.3, 0.05), 0.003, px, 1.0);
		c = mix(c, vec3(0.06), cover(length(dq - vec2(0.036, 0.085)) - 0.0045, px));
	}
	// the story's clock
	float p = mod(t, 20.0);
	float hx = 0.95;       // where the demon hides
	float dx = hx;
	float bob = 0.0;
	if (p < 2.5) {
		dx = mix(-0.3, hx, p / 2.5);
		bob = abs(sin(p * 7.0)) * 0.016;
	} else if (p > 17.5) {
		dx = mix(hx, 2.0, (p - 17.5) / 2.5);
		bob = abs(sin(p * 7.0)) * 0.016;
	} else if (p > 14.0 && p < 17.1) {
		bob = abs(sin((p - 14.0) * 4.0)) * 0.045;
	}
	float hidden = step(4.4, p) * (1.0 - step(13.6, p));
	vec2 ap = vec2(2.3, 0.7);
	if (p > 3.4 && p < 6.0) {
		ap = mix(vec2(1.95, 0.82), vec2(1.3, 0.58), smoothstep(3.4, 6.0, p));
	} else if (p >= 6.0 && p < 10.6) {
		ap = vec2(1.3, 0.58 + 0.012 * sin((p - 6.0) * 2.0));
	} else if (p >= 10.6 && p < 13.4) {
		ap = mix(vec2(1.3, 0.58), vec2(-0.35, 0.98), smoothstep(10.6, 13.4, p));
	}
	float alk = p < 6.0 ? -0.7 : (p < 10.6 ? sin((p - 6.0) * 1.4) : -1.0);
	float dlk = p < 2.6 ? 0.0 : (p < 4.4 ? 1.0 : (p < 17.5 ? -1.0 : 0.5));
	// the decoy, then the demon's tail peeking from behind the copy, the copy, the demon
	hs_prop(c, (a - vec2(0.6, G)) / S, v, pxl);
	float peek = hidden * max(smoothstep(0.35, 0.75, alk) * step(p, 10.6), smoothstep(11.4, 11.9, p));
	if (peek > 0.01) {
		vec2 q = (a - vec2(hx, G)) / S;
		float wag = 0.006 * sin(p * 3.0);
		vec2 e1 = vec2(-0.08 - 0.06 * peek, 0.045);
		vec2 e2 = e1 + vec2(wag, 0.04 * peek);
		float tl = min(sd_seg(q, vec2(-0.06, 0.03), e1), sd_seg(q, e1, e2)) - 0.0075;
		float tip = sd_tri(q, e2 + vec2(-0.02, -0.004), e2 + vec2(0.02, -0.004), e2 + vec2(0.0, 0.04 * peek));
		ink(c, min(tl, tip), vec3(0.84, 0.2, 0.15), vec3(0.4, 0.07, 0.05), 0.006, pxl, 1.0);
	}
	if (hidden > 0.5) {
		hs_prop(c, (a - vec2(hx, G)) / S, v, pxl);
	} else {
		hs_demon(c, (a - vec2(dx, G + bob)) / S, dlk, smoothstep(14.2, 14.6, p) * (1.0 - smoothstep(17.0, 17.4, p)), pxl);
	}
	// "!" over the demon as it sees the angel
	float bang = smoothstep(3.4, 3.7, p) * (1.0 - smoothstep(4.1, 4.4, p));
	if (bang > 0.01) {
		vec2 q = (a - vec2(hx, G)) / S;
		float d = min(sd_seg(q, vec2(0.0, 0.335), vec2(0.0, 0.385)) - 0.011, length(q - vec2(0.0, 0.31)) - 0.011);
		ink(c, d, vec3(1.0, 0.78, 0.2), vec3(0.6, 0.35, 0.05), 0.005, pxl, bang);
	}
	// the poofs: soft puffs swelling and fading round the swap
	for (int k = 0; k < 2; k++) {
		float f = (p - (k == 0 ? 4.0 : 13.2)) / 0.9;
		if (f > 0.0 && f < 1.0) {
			vec2 q = (a - vec2(hx, G)) / S - vec2(0.0, 0.13);
			float d = 1e3;
			for (int i = 0; i < 6; i++) {
				float an = float(i) * 1.047 + 0.4;
				d = min(d, length(q - vec2(cos(an), sin(an) * 0.85) * 0.085 * (0.5 + f)) - (0.06 + 0.05 * f));
			}
			ink(c, d, vec3(0.97, 0.97, 0.98), vec3(0.74, 0.78, 0.84), 0.006, pxl, sin(3.1416 * f) * 0.92);
		}
	}
	// the angel and its "?"
	if (ap.x < 2.1) {
		vec2 q = (a - ap) / S;
		hs_angel(c, q, sin(p * 6.5) * 0.3, alk, pxl);
		float qm = smoothstep(6.6, 7.0, p) * (1.0 - smoothstep(10.2, 10.6, p));
		if (qm > 0.01) {
			vec2 b = q - vec2(0.115, 0.17);
			float bub = min(length(b) - 0.048, sd_tri(b, vec2(-0.034, -0.022), vec2(-0.014, -0.04), vec2(-0.06, -0.062)));
			ink(c, bub, vec3(1.0), vec3(0.55, 0.62, 0.78), 0.005, pxl, qm);
			float arc = abs(length(b - vec2(0.0, 0.012)) - 0.016) - 0.0055;
			arc = (b.x < 0.0 && b.y < 0.012) ? 1.0 : arc;
			float mark = min(min(arc, sd_seg(b, vec2(0.0, -0.004), vec2(0.0, -0.014)) - 0.0055), length(b - vec2(0.0, -0.029)) - 0.0065);
			c = mix(c, vec3(0.2, 0.33, 0.66), cover(mark, pxl) * qm);
		}
	}
	return c;
}

vec3 scene(int s, vec2 uv, float seed, float t, float v) {
	vec2 a = vec2(uv.x * 1.7, uv.y);   // (screens are wide: round things in these units)
	vec3 c = vec3(0.0);
	if (s == 0) {
		c = mix(vec3(0.6, 0.79, 0.96), vec3(0.88, 0.94, 1.0), uv.y);
		float n = fbm(uv * vec2(3.0, 2.2) + vec2(t * 0.025 + seed, seed * 0.3));
		c = mix(c, vec3(0.97, 0.97, 0.95), smoothstep(0.5, 0.72, n) * 0.9);
		c = mix(c, vec3(0.96, 0.8, 0.42), ring(a, vec2(0.85, 0.62), 0.17, 0.03));
	} else if (s == 1) {
		vec2 p = uv * vec2(4.0, 3.0) + vec2(seed, -t * 0.04);
		float n = fbm(p) * 0.7 + fbm(p * 2.0 + t * 0.02) * 0.3;
		c = mix(vec3(0.12, 0.02, 0.02), vec3(0.62, 0.1, 0.03), smoothstep(0.35, 0.7, n));
		c = mix(c, vec3(0.95, 0.52, 0.14), smoothstep(0.035, 0.0, abs(n - 0.56)) * 0.8);
	} else if (s == 2) {
		c = mix(vec3(0.1, 0.3, 0.45), vec3(0.32, 0.6, 0.72), uv.y);
		float w = 0.45 + 0.08 * sin(uv.x * 5.0 + t * 0.15 + seed);
		c = mix(c, vec3(0.2, 0.5, 0.6), (1.0 - smoothstep(w - 0.01, w + 0.01, uv.y)) * 0.5);
		c = mix(c, vec3(0.14, 0.15, 0.17), 1.0 - smoothstep(0.065, 0.075, uv.y));
		for (int i = 0; i < 3; i++) {
			c = mix(c, vec3(0.7, 0.75, 0.8), boxm(uv, vec2(0.04 + float(i) * 0.06, 0.015), vec2(0.08 + float(i) * 0.06, 0.055)));
		}
	} else if (s == 3) {
		c = mix(vec3(0.5, 0.74, 0.95), vec3(0.86, 0.93, 1.0), uv.y);
		c = mix(c, vec3(1.0, 0.95, 0.7), 1.0 - smoothstep(0.06, 0.075, length(a - vec2(1.4, 0.82))));
		float x1 = uv.x + t * 0.02 + seed;
		float h1 = 0.44 + 0.07 * sin(x1 * 9.0) + 0.035 * sin(x1 * 23.0);
		c = mix(c, vec3(0.45, 0.64, 0.55), 1.0 - smoothstep(h1 - 0.006, h1 + 0.006, uv.y));
		float x2 = uv.x + t * 0.05 + seed * 2.0;
		float h2 = 0.29 + 0.05 * sin(x2 * 14.0);
		c = mix(c, vec3(0.3, 0.56, 0.32), 1.0 - smoothstep(h2 - 0.006, h2 + 0.006, uv.y));
		c = mix(c, vec3(0.55, 0.38, 0.22), 1.0 - smoothstep(0.155, 0.165, uv.y));
		float cx = fract(x2 * 3.0);
		c = mix(c, vec3(0.98, 0.84, 0.3), (1.0 - smoothstep(0.018, 0.026, length(vec2((cx - 0.5) / 1.7 * 0.6, uv.y - 0.4)))));
		float hop = 0.17 + 0.05 * abs(sin(t * 1.1 + seed));
		c = mix(c, vec3(0.88, 0.28, 0.24), boxm(uv, vec2(0.24, hop), vec2(0.28, hop + 0.08)));
		c = mix(c, vec3(0.3, 0.8, 0.4), boxm(uv, vec2(0.04, 0.91), vec2(0.3, 0.94)));
	} else if (s == 4) {
		c = mix(vec3(0.02, 0.02, 0.08), vec3(0.09, 0.05, 0.18), uv.y);
		vec2 p = a * vec2(12.0, 9.0) + vec2(seed * 5.0, t * 0.25);
		vec2 cell = floor(p);
		float r = hh(cell + 7.0);
		float d = length(fract(p) - vec2(0.3 + 0.4 * hh(cell + 3.0), 0.3 + 0.4 * hh(cell + 5.0)));
		c += vec3(0.75) * step(0.82, r) * (1.0 - smoothstep(0.06, 0.13, d));
		float pl = length(a - vec2(1.25, 0.7));
		c = mix(c, mix(vec3(0.85, 0.45, 0.2), vec3(0.5, 0.18, 0.1), smoothstep(0.0, 0.16, length(a - vec2(1.2, 0.76)))), 1.0 - smoothstep(0.14, 0.15, pl));
		float sx = 0.5 + 0.05 * sin(t * 0.4 + seed);
		vec2 q = vec2((uv.x - sx) * 1.7, uv.y - 0.1);
		float ship = step(0.0, q.y) * step(q.y, 0.1) * step(abs(q.x) * 2.2, 0.1 - q.y);
		c = mix(c, vec3(0.7, 0.85, 0.95), ship);
		c = mix(c, vec3(1.0, 0.55, 0.2), boxm(uv, vec2(sx - 0.006, 0.07), vec2(sx + 0.006, 0.1)));
	} else if (s == 5) {
		c = vec3(0.22, 0.36, 0.24) + 0.04 * vn(a * 8.0);
		vec2 g = abs(fract(a * 6.0) - 0.5);
		c = mix(c, vec3(0.3, 0.46, 0.32), (1.0 - smoothstep(0.44, 0.48, max(g.x, g.y))) * 0.0 + smoothstep(0.44, 0.49, max(g.x, g.y)) * 0.5);
		vec2 m = vec2(0.85, 0.5);
		vec2 o = vec2(cos(t * 0.35 + seed), sin(t * 0.35 + seed)) * vec2(0.32, 0.22);
		c = mix(c, vec3(0.3, 0.55, 0.95), 1.0 - smoothstep(0.045, 0.055, length(a - m - o)));
		c = mix(c, vec3(0.92, 0.3, 0.25), 1.0 - smoothstep(0.045, 0.055, length(a - m + o)));
		c = mix(c, vec3(0.1, 0.11, 0.12), boxm(uv, vec2(0.0, 0.9), vec2(1.0, 1.0)));
		c = mix(c, vec3(0.3, 0.55, 0.95), boxm(uv, vec2(0.05, 0.93), vec2(0.43, 0.97)));
		c = mix(c, vec3(0.92, 0.3, 0.25), boxm(uv, vec2(0.57, 0.93), vec2(0.66, 0.97)));
	} else if (s == 6) {
		c = hide_and_seek(uv, a, t, v);
	} else {
		c = vec3(0.07, 0.08, 0.11);
		vec2 p = a - vec2(0.85, 0.5);
		float ang = atan(p.y, p.x) / 6.2832 + 0.5;
		float arc = step(fract(ang + t * 0.12), 0.3);
		c = mix(c, vec3(0.35, 0.65, 0.9), ring(a, vec2(0.85, 0.5), 0.16, 0.025) * (0.25 + 0.75 * arc));
	}
	return c;
}

void fragment() {
	vec3 c;
	if (mode == 0) {
		c = scene(int(floor(COLOR.r * 8.0 + 0.5)), UV, COLOR.g * 10.0, TIME, COLOR.b);
		vec2 e = min(UV, 1.0 - UV);
		c *= mix(0.84, 1.0, smoothstep(0.0, 0.05, min(e.x, e.y)));
	} else {
		float ph = COLOR.a;
		float br = ph > 0.99 ? 1.0 : 0.8 + 0.2 * sin(TIME * 6.2832 / (3.0 + ph * 4.0) + ph * 37.0);
		c = COLOR.rgb * br;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0) * 0.86, vec3(2.2));
}
"""

# Flames (the firewall, the hell look's name board): standing strips, UV.x along (noise units), UV.y 0 at the foot
# to 1 at the top; COLOR.g a phase per layer. Tongues rise and sway slowly (every motion under ~0.8 Hz, the colour
# set by height, never flashing), at most 0.88 as seen (0.75 linear): under the glow threshold. Double-sided, mixed
# over what is behind (not additive).
# Solar cells: UV counts cells (6 x 10 a panel); dark blue-black silicon with a faint crystal sheen per cell, thin
# silver fingers across each, white gaps between cells. Glossy glass over it.
const SOLAR_SHADER := """
shader_type spatial;
render_mode cull_back;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
  if (COLOR.a < 0.9) {
	// a condenser's top (fan_top, Dec 15): the casing (COLOR.rgb, as seen) round an opening 0.86 of the quad's half-width,
	// four swept blades turning at ~0.2 turns a second (a blade passes a point under 1 Hz) under a ring-and-spoke grille
	// that fades to its average where its wires would shimmer; COLOR.a under 0.5 lights the well a steady dull red.
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float pr = max(fwidth(r), 1e-4);
	float hot = step(COLOR.a, 0.5);
	float ang = atan(p.y, p.x) + TIME * 1.3;
	float blade = smoothstep(0.1, 0.6, sin(ang * 4.0 - r * 1.8)) * smoothstep(0.17, 0.21, r);
	vec3 well = mix(vec3(0.05, 0.05, 0.055), vec3(0.42, 0.1, 0.04), hot);
	vec3 col = mix(well, mix(vec3(0.44, 0.46, 0.48), vec3(0.12, 0.1, 0.1), hot), blade);
	col = mix(col, vec3(0.3, 0.31, 0.33), 1.0 - smoothstep(0.17, 0.17 + pr, r));
	float sharp = 1.0 - smoothstep(0.02, 0.05, pr);
	float rw = abs(fract(r * 7.0 + 0.5) - 0.5) / 7.0;
	float sw = min(abs(p.x), abs(p.y));
	float grille = max(1.0 - smoothstep(0.008, 0.008 + pr, rw), 1.0 - smoothstep(0.012, 0.012 + pr, sw));
	col = mix(col, vec3(0.62, 0.64, 0.66), mix(0.25, grille, sharp));
	float hole = 1.0 - smoothstep(0.86 - pr, 0.86 + pr, r);
	col = mix(COLOR.rgb, col, hole);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = vec3(0.32, 0.05, 0.015) * hot * hole * (1.0 - blade) * (1.0 - grille * sharp) * step(0.21, r);
	ROUGHNESS = 0.55;
	METALLIC = 0.3;
  } else {
	vec2 c = floor(UV);
	vec2 f = fract(UV);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float far = smoothstep(0.04, 0.15, px);
	float gap = 1.0 - smoothstep(0.02, 0.02 + px, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float fing = (1.0 - smoothstep(0.006, 0.006 + px * 0.2, abs(fract(f.y * 4.0) - 0.5) * 0.25)) * (1.0 - smoothstep(0.03, 0.08, px));
	vec3 si = vec3(0.025, 0.04, 0.1) * (0.85 + 0.3 * h21(c));
	vec3 col = mix(si, vec3(0.32, 0.34, 0.38), fing * 0.35);
	col = mix(col, vec3(0.55, 0.57, 0.6), mix(gap * 0.8, 0.12, far));
	ALBEDO = col;
	ROUGHNESS = 0.12;
	METALLIC = 0.2;
	SPECULAR = 0.6;
  }
}
"""


const FLAME_SHADER := """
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
	float tongue = 0.5 + 0.5 * sin(uv.x * 2.6 + seed + 0.8 * sin(t * 0.45 + uv.x * 0.7));
	float n = vn(vec2(uv.x * 1.3 + seed, uv.y * 1.6 - t * 0.5)) * 0.65 + vn(vec2(uv.x * 2.9 - seed, uv.y * 2.8 - t * 0.75)) * 0.35;
	float top = 0.3 + 0.62 * tongue * (0.5 + 0.5 * n);
	float a = (1.0 - smoothstep(top - 0.22, top, uv.y)) * smoothstep(0.0, 0.06, uv.y);
	float heat = clamp(1.0 - uv.y / max(top, 0.05), 0.0, 1.0) * (0.75 + 0.25 * n);
	vec3 c = mix(vec3(0.62, 0.1, 0.03), vec3(0.95, 0.42, 0.08), smoothstep(0.15, 0.55, heat));
	c = mix(c, vec3(1.0, 0.8, 0.36), smoothstep(0.62, 0.95, heat));
	ALBEDO = pow(c * 0.88, vec3(2.2));
	ALPHA = a * 0.92;
}
"""

static var _mats := {}


static func material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"cs_screen", "cs_led":
			var sm := ShaderMaterial.new()
			sm.shader = _shader("fx", FX_SHADER)
			sm.set_shader_parameter("mode", 0 if m == "cs_screen" else 1)
			out = sm
		"cs_solar":
			var sm3 := ShaderMaterial.new()
			sm3.shader = _shader("solar", SOLAR_SHADER)
			out = sm3
		"cs_flame":
			out = FlameFX.material("hell")   # (the shared flame: Dec 14)
		"sand":
			out = load("res://scripts/sandbox_props.gd").material("sand")
		_:
			out = K.dmat(m)
	_mats[m] = out
	return out


static var _shaders := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]


# Every window drawn open: [the middle of its clear opening on the sill, out] (building space), for the escape test.
static func open_windows(_look: int) -> Array:
	return K.open_list(W, D, [SIDE_WIN])
