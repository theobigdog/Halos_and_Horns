# The Hellmouth Pawn Shop (hollow_buildings.gd kind "pawn_shop"; Ted, Dec 11: one of the twelve holy/unholy
# buildings, "walk-in, store kit"). A current-day walk-in pawn shop, 10 x 8 m, flat-roofed behind a parapet with a
# raised false front for its neon. Its doorway is a giant mouth: fat lips round an arch, blunt enamel teeth rooted in
# the gum (rounded tips, nothing that pokes), a dark throat round a pair of glazed doors (DoorKit, propped open
# inward) and the tongue rolled out over the doorstep as the doormat. Soot-stained brick, barred shop windows, a
# three-ball pawn sign, a neon name that looks tired (one letter burns at half strength, one breathes slowly: steady
# light, nothing blinks). Inside (pawn_shop_inside.gd): glass display counters (EMPTY: pawn goods are the map's
# props), a caged cashier window, bare pegboards and wall racks, a "NO REFUNDS. EVER." board, and a red-lit back
# room through a real (propped open) door.
#   look 0  "Soul Exchange": sooty brown-black brick, crimson lips, red neon;
#   look 1  "Pearly Pawn" (the holy counterpart): white render and gold, a cloud arch for the mouth, strings of
#           pearls for teeth, a gilt halo over it, a white and gold welcome mat, gold neon, a soft gold back room;
#   look 2  "Pawned Souls": the hell look in ember-red brick and purple-black lips, amber neon;
#   look 3  "Second Chances": the holy look in pale stone blue, sky-blue neon.
# Every look: an escape casement thrown wide on the left (open_windows), the front windows barred and shut.
# Bld materials: only other kinds' (MusicStore 300+, HouseKit 400+, the HollowBuildings set). Dressing materials:
# HouseKit's (K.dmat), the Den's PARTS for lips, gums, teeth and horns, and this file's own (material()): "pw_neon"
# (unshaded tubes and letters, at most 0.86 as seen: under the glow threshold; one letter steady at half, one
# breathing over 5-7 s, nothing faster), "pw_haze" (a faint glow card behind the neon, mixed not added) and
# "pw_soot" (soft soot plumes over the windows and the mouth).
extends RefCounted

const K = preload("res://scripts/house_kit.gd")
const MS = preload("res://scripts/music_store.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")
const DK = preload("res://scripts/door_kit.gd")
const DD = preload("res://scripts/demon_den.gd")
const IN = preload("res://scripts/pawn_shop_inside.gd")
const SR = preload("res://scripts/shop_roofs.gd")

const W := 10.0
const D := 8.0
const H := 4.2          # the walls' height to the roof slab (the parapet stands on above it)
const PARAPET := 0.7
# The roof (Dec 14: each shop a roof of its own): a hipped roof of clay pantiles rising behind the front parapet and
# the false front, its eaves out over the sides and back by OH; a brick chimney through the back slope (first guesses).
const OH := 0.35
const ROOF_PITCH := 0.62
const ROOF_TH := 0.12
const EAVE_Y := H - 0.06     # the tiles' top surface at the eaves' edge (over the wall, clear of the string course)
const CHIMNEY := [3.0, 3.65, -2.5, -1.9, 7.05]   # x from, to, z from, to, top
# the tiles per look (alpha under 0.5: glazed): charred red-black, pale gold glaze, terracotta, sky-blue glaze
const ROOF_COL := [Color("#4a2721", 1.0), Color("#e2c47c", 0.3), Color("#a8462a", 1.0), Color("#8fb6da", 0.3)]
const T := 0.25
const FLOOR := 0.15
const CEIL := 3.95      # the ceiling's underside
const HD := D * 0.5     # the front's outer face (z)
# [side, u, width, sill, head, 0 shut / 1 thrown wide open] (house_kit's window list)
const WIN_L := ["front", -3.3, 1.5, 0.85, 2.55, 0]    # the barred shop windows either side of the mouth
const WIN_R := ["front", 3.3, 1.5, 0.85, 2.55, 0]
const SIDE_WIN := ["left", 1.3, 1.1, 0.95, 2.35, 1]   # a casement thrown wide (a way out)
const BACK_WIN := ["right", -2.7, 0.8, 1.5, 2.3, 0]   # the back room's small barred window
const DOOR := [0.0, 1.8, 2.55]                         # u, width, head
# The mouth: the lips' centre line runs round an arch (half width MW, straight sides up to MS_Y, an elliptical top
# reaching MT) and along the ground either side of the door as the lower lip.
const MW := 2.2
const MS_Y := 2.05
const MT := 3.8
const LIP_Z := 0.07     # the lips' centre line out from the front face
const FALSE_FRONT := [-3.1, 3.1, 6.2]                  # the raised middle of the parapet: x from, to, top
const SIGN := [-2.75, 2.75, 4.6, 5.9]                  # the neon's backer board: x from, to, y from, to
const NAMES := ["SOUL EXCHANGE", "PEARLY PAWN", "PAWNED SOULS", "SECOND CHANCES"]
const SLOGANS := ["PAWN  -  LOANS  -  CASH FOR SOULS", "LOANS ON ANYTHING HEAVENLY", "WE BUY  -  WE SELL  -  NO RETURNS",
		"PAWN  -  LOANS  -  GOLDEN DEALS"]
# which letter of the name burns at half strength (steady) and which one breathes slowly
const TIRED := [6, 3, 9, 7]
const BREATH := [11, 8, 2, 11]


static func holy(look: int) -> bool:
	return look == 1 or look == 3


# The look's colours and materials. HB: hollow_buildings.gd (passed in: it preloads this script).
static func pal(look: int, HB) -> Dictionary:
	match look:
		1:
			return {"wall_m": MS.PLASTERW, "wall": Color("#f4f0e6"), "trim": Color("#d9b65a"), "base_m": HB.STONE, "base": Color("#e2dccd"),
				"in_m": HB.PLASTER, "inner": Color("#f5f2ea"), "skirt": Color("#c9a24a"), "ceil": Color("#e3eef8"),
				"floor_m": HB.MARBLE, "floor": Color("#efebe4"), "fix": Color("#f7f4ee"), "edge": Color("#c9a24a"), "accent": Color("#8fc3ea"),
				"top_m": HB.MARBLE, "top": Color("#f3f0ea"), "board": Color("#fbf8f1"), "ink": Color("#a57d28"),
				"door": Color("#f4f1ea"), "frame": Color("#c9a24a"), "metal": DK.BRASS, "roof": Color("#c9cdd2"), "step": Color("#d8d4cc"),
				"bars": Color("#d2ad55"), "bars_m": "gilt", "backer": Color("#1d2a44"), "neon": Color(1.0, 0.84, 0.45), "neon2": Color(0.58, 0.82, 1.0),
				"felt": Color("#2d4f7a"), "lip": Color(0.98, 0.98, 0.97), "throat": [Color("#bcd9f2"), Color("#eef5fb")], "back_light": Color(1.0, 0.86, 0.55)}
		2:
			return {"wall_m": MS.BRICKW, "wall": Color("#7a2f22"), "trim": Color("#1f1a19"), "base_m": HB.STONE, "base": Color("#2e2a28"),
				"in_m": HB.PLASTER, "inner": Color("#3a2420"), "skirt": Color("#151110"), "ceil": Color("#241e1c"),
				"floor_m": K.LINO, "floor": Color("#4a2620"), "fix": Color("#1e1a19"), "edge": Color("#b8321f"), "accent": Color("#d8631f"),
				"top_m": HB.STONE, "top": Color("#2a2624"), "board": Color("#e9dfc8"), "ink": Color("#8e1f14"),
				"door": Color("#241f1d"), "frame": Color("#3a3431"), "metal": DK.IRON, "roof": Color("#4a4644"), "step": Color("#4a4441"),
				"bars": Color(0.13, 0.12, 0.12), "bars_m": "iron", "backer": Color("#120f10"), "neon": Color(1.0, 0.55, 0.12), "neon2": Color(1.0, 0.3, 0.14),
				"felt": Color("#3a0f2e"), "lip": Color(0.3, 0.08, 0.2), "throat": [Color("#140708"), Color("#3a0d12")], "back_light": Color(1.0, 0.22, 0.12)}
		3:
			return {"wall_m": MS.PLASTERW, "wall": Color("#dfe8f0"), "trim": Color("#f8f6f0"), "base_m": HB.STONE, "base": Color("#c9cfd6"),
				"in_m": HB.PLASTER, "inner": Color("#eef3f8"), "skirt": Color("#8fb4d6"), "ceil": Color("#f6f8fb"),
				"floor_m": HB.MARBLE, "floor": Color("#e9edf1"), "fix": Color("#f8f9fb"), "edge": Color("#d8b65e"), "accent": Color("#8fc3ea"),
				"top_m": HB.MARBLE, "top": Color("#f3f4f6"), "board": Color("#fbfbf8"), "ink": Color("#3f6f9e"),
				"door": Color("#f6f7f8"), "frame": Color("#d8b65e"), "metal": DK.BRASS, "roof": Color("#c9cdd2"), "step": Color("#d8d8d2"),
				"bars": Color("#f2efe6"), "bars_m": "gloss", "backer": Color("#22324a"), "neon": Color(0.6, 0.85, 1.0), "neon2": Color(1.0, 0.86, 0.5),
				"felt": Color("#5d84ad"), "lip": Color(0.98, 0.98, 0.97), "throat": [Color("#a9cbe8"), Color("#f1f7fc")], "back_light": Color(0.75, 0.88, 1.0)}
	return {"wall_m": MS.BRICKW, "wall": Color("#4a3a33"), "trim": Color("#211c1a"), "base_m": HB.STONE, "base": Color("#2e2a28"),
		"in_m": HB.PLASTER, "inner": Color("#4a2a26"), "skirt": Color("#1a1514"), "ceil": Color("#2a2321"),
		"floor_m": K.LINO, "floor": Color("#3e3230"), "fix": Color("#1d1a19"), "edge": Color("#b8321f"), "accent": Color("#b8321f"),
		"top_m": HB.STONE, "top": Color("#2a2624"), "board": Color("#efe6d2"), "ink": Color("#a3241a"),
		"door": Color("#2b2624"), "frame": Color("#3a3431"), "metal": DK.IRON, "roof": Color("#4a4644"), "step": Color("#4a4441"),
		"bars": Color(0.13, 0.12, 0.12), "bars_m": "iron", "backer": Color("#100d0d"), "neon": Color(1.0, 0.26, 0.14), "neon2": Color(1.0, 0.62, 0.22),
		"felt": Color("#5a0e14"), "lip": Color(0.5, 0.07, 0.09), "throat": [Color("#120506"), Color("#3c0b0e")], "back_light": Color(1.0, 0.2, 0.12)}


static func ops(HB) -> Dictionary:
	return {
		"front": [HB._op(WIN_L[1], WIN_L[2], WIN_L[3], WIN_L[4]), HB._op(DOOR[0], DOOR[1], FLOOR, DOOR[2], "door"), HB._op(WIN_R[1], WIN_R[2], WIN_R[3], WIN_R[4])],
		"left": [HB._op(SIDE_WIN[1], SIDE_WIN[2], SIDE_WIN[3], SIDE_WIN[4])],
		"right": [HB._op(BACK_WIN[1], BACK_WIN[2], BACK_WIN[3], BACK_WIN[4])],
		"back": [],
	}


# The front doors (DoorKit, the same spec in build() and dress()): a pair of glazed shop doors with push bars, opening
# in and propped back against the front wall's inside (outward they would swing into the teeth).
static func front_door(look: int) -> Dictionary:
	var HB = load("res://scripts/hollow_buildings.gd")
	var c := pal(look, HB)
	var sp := DK.on_wall("front", W, D, DOOR[0], FLOOR, T)
	sp.merge({"side": "front", "u": DOOR[0], "w": DOOR[1], "h": float(DOOR[2]) - FLOOR, "z_in": -T * 0.5 - 0.026,
		"style": "glazed", "leaves": 2, "swing": -1.0, "open": -1.0, "exterior": true, "bars": Vector2i(1, 2), "hardware": "push",
		"col": c["door"], "frame_col": c["frame"], "casing_col": c["frame"], "metal": c["metal"], "casing_in": [0.085, 0.03],
		"casing_out": [0.085, 0.03], "clear": [0.06, 0.06]}, true)
	return DK.make(sp)


static func build(b, look: int, HB) -> void:
	look = clampi(look, 0, 3)
	var c := pal(look, HB)
	var hw := W * 0.5
	var hd := HD
	var op := ops(HB)
	var dd := front_door(look)
	var trim: Color = c["trim"]
	# the walls, up through the parapet; a footing band (none inside the mouth: the throat comes down to the ground
	# there); a coping on top; a string course where the roof is
	b.shell(c["wall_m"], W, D, 0.0, H, K.holes(op), c["wall"], trim, null, true, T, true, MS.PAINT)
	var foot := K.bands(op, 0.0, [dd], 1, DK, 0)
	foot["front"] = [HB._op(0.0, MW * 2.0 - 0.1, -1.0, 1.0, "hole")]
	b.shell(c["base_m"], W + 0.08, D + 0.08, 0.0, 0.45, foot, c["base"], trim, null, false, 0.24, false)
	b.ab(c["wall_m"], Vector3(-hw, H, hd - T), Vector3(hw, H + PARAPET, hd), c["wall"])
	b.ab(MS.PAINT, Vector3(-hw - 0.05, H + PARAPET, hd - T - 0.05), Vector3(hw + 0.05, H + PARAPET + 0.08, hd + 0.05), trim)
	_roof(b, c, look)
	b.shell(MS.PAINT, W + 0.06, D + 0.06, H - 0.02, H + 0.1, {}, Color(trim).darkened(0.08), trim, null, false, 0.22, false)
	# the false front: the middle of the parapet raised for the neon, standing 6 cm proud of the front, with its own cap
	var ff: Array = FALSE_FRONT
	b.ab(c["wall_m"], Vector3(ff[0], H + 0.25, hd - T + 0.012), Vector3(ff[1], ff[2], hd + 0.06), c["wall"])
	b.ab(MS.PAINT, Vector3(ff[0] - 0.06, ff[2], hd - T - 0.03), Vector3(ff[1] + 0.06, ff[2] + 0.09, hd + 0.11), trim, false)
	# the neon's backer board on it (the tubes and letters are dress()'s)
	b.ab(MS.PAINT_CLEAN, Vector3(SIGN[0], SIGN[2], hd + 0.06), Vector3(SIGN[1], SIGN[3], hd + 0.1), c["backer"], false)
	b.solid(Vector3(SIGN[0], SIGN[2], hd + 0.06), Vector3(SIGN[1], SIGN[3], hd + 0.1))
	for win: Array in [WIN_L, WIN_R, BACK_WIN]:
		K.shut_window(b, W, D, win)
	K.window_collide(b, W, D, SIDE_WIN)
	DK.collide(b, dd)
	# the ceiling (the roof is over it)
	b.ab(MS.PAINT_CLEAN, Vector3(-hw + T, CEIL, -hd + T), Vector3(hw - T, H, hd - T), c["ceil"])
	# the floor and the doorstep (the tongue lies over it)
	b.ab(c["floor_m"], Vector3(-hw + T, 0.0, -hd + T), Vector3(hw - T, FLOOR, hd - T), c["floor"])
	HB._step(b, DOOR[0], hd, 2.0, c["step"])
	# the jaw beside the door (the lower lip and its teeth) and the lips' sides: things to bump into
	for sx: float in [-1.0, 1.0]:
		b.solid(Vector3(sx * 1.03, 0.0, hd), Vector3(sx * (MW + 0.18), 0.6, hd + 0.26))
		b.solid(Vector3(sx * (MW - 0.12), 0.6, hd), Vector3(sx * (MW + 0.14), MS_Y + 0.6, hd + 0.22))
	_inside_shell(b, HB, look, op, dd)
	IN.build(b, look, HB)


# The hipped roof: tiles from the eaves to a short ridge along x, its front slope starting inside the parapet; caps
# along the hips and the ridge, gutters along the sides and the back, the chimney.
static func _roof(b, c: Dictionary, look: int) -> void:
	var hw := W * 0.5
	var hd := HD
	var x0 := -hw - OH
	var x1 := hw + OH
	var z0 := -hd - OH
	var z1 := hd - T + 0.08
	var rc: Color = ROOF_COL[look]
	var r: Array = SR.hip(b, K.PANTILE, x0, x1, z0, z1, EAVE_Y, ROOF_PITCH, ROOF_TH, rc)
	var ra: Vector3 = r[1]
	var rb: Vector3 = r[2]
	var cap := Color(rc.darkened(0.12), rc.a)
	for e: Array in [[Vector3(x0, EAVE_Y, z0), ra], [Vector3(x0, EAVE_Y, z1), ra], [Vector3(x1, EAVE_Y, z0), rb], [Vector3(x1, EAVE_Y, z1), rb], [ra - Vector3(0.1, 0, 0), rb + Vector3(0.1, 0, 0)]]:
		var a: Vector3 = e[0]
		var bb: Vector3 = e[1]
		var dir := (bb - a).normalized()
		SR.rake(b, K.PANTILE, a + Vector3(0, 0.05, 0), bb + Vector3(0, 0.05, 0), dir.cross(Vector3.UP), Vector2(0.2, 0.11), cap)
	# gutters (looks only) a little under the tiles' edge
	var gut := Color(c["trim"]).darkened(0.1)
	b.box(MS.PAINT, Vector3(0.0, EAVE_Y - 0.1, z0 - 0.05), Vector3(x1 - x0 + 0.1, 0.11, 0.12), gut, false)
	for sx: float in [-1.0, 1.0]:
		b.box(MS.PAINT, Vector3(sx * (hw + OH + 0.05), EAVE_Y - 0.1, (z0 + 0.01 + z1 - 0.1) * 0.5), Vector3(0.1, 0.1, z1 - 0.1 - z0 - 0.01), gut, false)
	# the chimney: brick from inside the roof up past the ridge, a stone cap
	var ch: Array = CHIMNEY
	b.ab(c["wall_m"], Vector3(ch[0], H, ch[2]), Vector3(ch[1], ch[4], ch[3]), c["wall"])
	b.ab(MS.PAINT, Vector3(ch[0] - 0.06, ch[4], ch[2] - 0.06), Vector3(ch[1] + 0.06, ch[4] + 0.1, ch[3] + 0.06), c["trim"])


# Linings: plaster (or the look's colour) on every wall, a skirting, a cornice band under the ceiling; each runs 2 mm
# into the door's casing (house_kit.bands).
static func _inside_shell(b, HB, look: int, op: Dictionary, dd: Dictionary) -> void:
	var c := pal(look, HB)
	var dk := [dd]
	b.shell(c["in_m"], W - T * 2.0 + 0.012, D - T * 2.0 + 0.012, FLOOR + 0.01, CEIL - 0.004, K.bands(op, 0.06, dk, -1, DK, 2), c["inner"], c["trim"], null, false, 0.012, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.05, D - T * 2.0 + 0.05, FLOOR - 0.01, FLOOR + 0.12, K.bands(op, 0.14, dk, -1, DK, 3), c["skirt"], c["skirt"], null, false, 0.065, false)
	b.shell(MS.PAINT, W - T * 2.0 + 0.04, D - T * 2.0 + 0.04, CEIL - 0.12, CEIL - 0.01, {}, c["skirt"], c["skirt"], null, false, 0.045, false)


# ---------------------------------------------------------------- the dressing

static var _cache := {}


static func dress(root: Node3D, look: int) -> void:
	look = clampi(look, 0, 3)
	var low: bool = load("res://scripts/graphics.gd").quality <= 0
	var c := pal(look, load("res://scripts/hollow_buildings.gd"))
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		var k := {}
		DK.draw(k, front_door(look))
		K.window(k, W, D, SIDE_WIN, c["frame"], Vector2i(2, 3))
		for win: Array in [WIN_L, WIN_R, BACK_WIN]:
			_barred_window(k, win, c)
		_throat(k, look, c)
		if holy(look):
			_cloud_arch(k, look, c)
		else:
			_mouth(k, look, c)
		_neon(k, look, c)
		_three_balls(k, look, c)
		_crown(k, look, c)
		_chimney_pots(k, look)
		var fine := {}
		IN.dress(k, look, c, fine)
		_cache[key] = [commit(k, low), IN.F2.mesh(fine)]
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key][0]
	IN.F2.inside(root, _cache[key][1])
	mi.set_meta("no_collide", true)
	root.add_child(mi)
	var warm: Color = [Color(1.0, 0.86, 0.72), Color(1.0, 0.96, 0.88), Color(1.0, 0.8, 0.62), Color(0.95, 0.97, 1.0)][look]
	K.light(root, Vector3(-2.3, 3.4, 1.4), warm, 0.65, 6.0)
	K.light(root, Vector3(1.4, 3.4, 1.4), warm, 0.6, 6.0)
	K.light(root, Vector3(-2.9, 3.2, -2.9), warm, 0.45, 4.0)
	K.light(root, Vector3(-0.1, 3.2, -1.0), warm, 0.45, 4.5)
	# the back room: lit red in hell (gold or sky-blue in heaven), steady; and the glow by its door
	var bl: Color = c["back_light"]
	K.light(root, Vector3(3.2, 2.6, -2.7), bl, 0.9, 3.6)
	K.light(root, Vector3(3.1, 2.45, -1.15), bl, 0.35, 2.2)


# Buckets into one mesh: HouseKit's materials, the Den's PARTS (lips, gums, teeth, horns) and this shop's own.
const DEN_BUCKETS := ["tooth", "gum", "horn"]
const UV_BUCKETS := ["pw_haze", "pw_soot", "pw_sign"]


static func commit(k: Dictionary, low := false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k[m]
		if not (m in UV_BUCKETS):
			st.index()
			st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, DD.part_material(m, low) if m in DEN_BUCKETS else material(m))
		mesh.surface_set_name(mesh.get_surface_count() - 1, m)
	return mesh


# A shut shop window: a steel frame and one pane in the shell's own opening, and outside, a bolted grille of round
# bars in a flat frame on stand-off lugs (it stands 5 cm off the wall face).
static func _barred_window(k: Dictionary, win: Array, c: Dictionary) -> void:
	var f := K.wall_frame(win[0], W, D, win[1], win[3])
	var o: Vector3 = f[0]
	var along: Vector3 = f[1]
	var out: Vector3 = f[2]
	var bas := Basis(along, Vector3.UP, out)
	var ww: float = float(win[2]) - 0.028
	var hh: float = float(win[4]) - float(win[3]) - 0.028
	var mid := o + Vector3.UP * (float(win[4]) - float(win[3])) * 0.5
	var pz := T * 0.5 - 0.07
	var steel := K.s(k, "steel")
	var fr: Color = c["frame"]
	for sx: float in [-1.0, 1.0]:
		P.hbox(steel, mid + along * sx * (ww * 0.5 - 0.03) + out * pz, Vector3(0.06, hh, 0.09), fr, bas)
	for sy: float in [-1.0, 1.0]:
		P.hbox(steel, mid + Vector3.UP * sy * (hh * 0.5 - 0.03) + out * pz, Vector3(ww - 0.12, 0.06, 0.088), fr, bas)
	P.hbox(K.s(k, "glass"), mid + out * pz, Vector3(ww - 0.1, hh - 0.1, 0.01), Color.WHITE, bas)
	# the grille: a flat frame round the opening's outside, round bars up it, two flat rails across
	var bm := K.s(k, c["bars_m"])
	var bc: Color = c["bars"]
	var gz := T * 0.5 + 0.05
	var gw: float = float(win[2]) + 0.16
	var gh: float = float(win[4]) - float(win[3]) + 0.16
	for sx: float in [-1.0, 1.0]:
		P.hbox(bm, mid + along * sx * (gw * 0.5 - 0.025) + out * gz, Vector3(0.05, gh, 0.014), bc, bas)
		for sy: float in [-0.35, 0.35]:   # (lugs back to the wall)
			P.hbox(bm, mid + along * sx * (gw * 0.5 - 0.025) + Vector3.UP * sy * gh + out * (T * 0.5 + 0.024), Vector3(0.04, 0.04, 0.045), bc.darkened(0.2), bas)
	for sy: float in [-1.0, 1.0]:
		P.hbox(bm, mid + Vector3.UP * sy * (gh * 0.5 - 0.025) + out * gz, Vector3(gw - 0.1, 0.05, 0.0135), bc, bas)
	for sy: float in [-0.33, 0.33]:
		P.hbox(bm, mid + Vector3.UP * sy * gh + out * (gz + 0.019), Vector3(gw - 0.1, 0.04, 0.012), bc, bas)
	var n := int(round((gw - 0.1) / 0.13))
	for i in n:
		var u := -(gw - 0.1) * 0.5 + (i + 0.5) * (gw - 0.1) / n
		var p0 := mid + along * u + out * (gz + 0.006) - Vector3.UP * (gh * 0.5 - 0.05)
		DK.tube(bm, [p0, p0 + Vector3.UP * (gh - 0.1)], 0.015, bc, 8)
	# soot over the head (hell only: smoke from a shop that never closes)
	if c["bars_m"] == "iron" and win[0] == "front":
		var top := o + Vector3.UP * (float(win[4]) - float(win[3]) + 0.05) + out * (T * 0.5 + 0.005)
		_plume(k, top, float(win[2]) * 0.62, 1.1, 0.8)


# ---------------------------------------------------------------- the mouth

# Where the lips run: the centre line from the lower lip's inner end on the left, round the corner of the mouth, up the
# side, over the arch and down the other side to the right one; [points, radii].
static func lip_path(z := HD + LIP_Z) -> Array:
	var half := []   # [Vector2, radius] from the left inner end to the top of the arch
	for i in 8:   # the lower lip, plump in its middle, thin at the door and at the corner
		var t := i / 7.0
		var x := lerpf(-1.06, -1.85, t)
		var r := 0.05 + 0.13 * smoothstep(0.0, 0.35, t) - 0.06 * smoothstep(0.65, 1.0, t)
		half.append([Vector2(x, 0.13 + 0.015 * sin(t * PI)), r])
	for i in range(1, 7):   # the corner of the mouth
		var a := deg_to_rad(270.0 - 90.0 * i / 6.0)
		half.append([Vector2(-1.85 + cos(a) * 0.34, 0.47 + sin(a) * 0.34), 0.1 + 0.01 * i / 6.0])
	for i in range(1, 8):   # up the side
		var t := i / 7.0
		half.append([Vector2(-MW, lerpf(0.47, MS_Y, t)), lerpf(0.11, 0.13, t)])
	for i in range(1, 25):   # the arch to the top: the upper lip swells toward the middle, a bow at its top
		var th := PI - PI * 0.5 * i / 24.0
		var deg := absf(rad_to_deg(th) - 90.0)
		var y := MS_Y + (MT - MS_Y) * sin(th) - 0.06 * exp(-pow(deg / 7.0, 2.0))
		var r := 0.13 + 0.1 * pow(sin(th), 1.5) + 0.035 * exp(-pow((deg - 11.0) / 6.0, 2.0)) - 0.02 * exp(-pow(deg / 4.0, 2.0))
		half.append([Vector2(MW * cos(th), y), r])
	var pts := []
	var radii := []
	for e: Array in half:
		pts.append(Vector3((e[0] as Vector2).x, (e[0] as Vector2).y, z))
		radii.append(e[1])
	for i in range(half.size() - 2, -1, -1):
		var e: Array = half[i]
		pts.append(Vector3(-(e[0] as Vector2).x, (e[0] as Vector2).y, z))
		radii.append(e[1])
	return [pts, radii]


# The half width of the mouth's opening at height y (the lips' centre line).
static func mouth_hw(y: float) -> float:
	if y >= MS_Y:
		return MW * sqrt(maxf(0.0, 1.0 - pow((y - MS_Y) / (MT - MS_Y), 2.0)))
	if y >= 0.47:
		return MW
	if y >= 0.13:
		return 1.85 + sqrt(maxf(0.0, 0.34 * 0.34 - pow(0.47 - y, 2.0)))
	return 1.85


# The throat: a panel 2 cm proud of the front inside the lips, dark (sky in heaven) and darkest by the door, cut round
# the door's casing; its edges are under the lips and on the ground.
static func _throat(k: Dictionary, look: int, c: Dictionary) -> void:
	var st := K.s(k, "paint")
	var deep: Color = c["throat"][0]
	var pale: Color = c["throat"][1]
	var z0 := HD
	var z1 := HD + 0.02
	var cut: Array = DK.cut(front_door(look), 1)   # (2 mm in under the door's outside casing)
	var HOLE := [float(cut[0]), FLOOR + float(cut[1])]
	var ys := [0.0, 0.13, 0.25, 0.36, 0.47, 0.9, 1.4, 1.9, MS_Y, 2.35, HOLE[1]]
	for i in 12:
		ys.append(lerpf(HOLE[1], MT - 0.002, (i + 1) / 12.0))
	var colat := func(x: float, y: float) -> Color:
		var d := Vector2(x / MW, (y - 1.3) / 2.5).length()
		return deep.lerp(pale, smoothstep(0.35, 1.0, d) if not holy(look) else smoothstep(0.0, 1.0, y / MT))
	for i in ys.size() - 1:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		var h0 := mouth_hw(y0)
		var h1 := mouth_hw(y1)
		var spans := [[-h0, -h1, -HOLE[0], -HOLE[0]], [HOLE[0], HOLE[0], h0, h1]] if y1 <= HOLE[1] + 0.001 else [[-h0, -h1, h0, h1]]
		for s: Array in spans:
			var a := Vector3(s[0], y0, z1)
			var bb := Vector3(s[2], y0, z1)
			var cc := Vector3(s[3], y1, z1)
			var d := Vector3(s[1], y1, z1)
			DK._tri3(st, a, bb, cc, colat.call(a.x, a.y), colat.call(bb.x, bb.y), colat.call(cc.x, cc.y), Vector3.BACK)
			DK._tri3(st, a, cc, d, colat.call(a.x, a.y), colat.call(cc.x, cc.y), colat.call(d.x, d.y), Vector3.BACK)
	# the cut faces round the door's casing and the panel's foot on the ground
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * HOLE[0]
		CP._quad(st, Vector3(x, 0, z0), Vector3(x, HOLE[1], z0), Vector3(x, HOLE[1], z1), Vector3(x, 0, z1), deep, Vector3(-sx, 0, 0))
		CP._quad(st, Vector3(sx * HOLE[0], 0, z0), Vector3(sx * 1.85, 0, z0), Vector3(sx * 1.85, 0, z1), Vector3(sx * HOLE[0], 0, z1), deep, Vector3.DOWN)
	CP._quad(st, Vector3(-HOLE[0], HOLE[1], z0), Vector3(HOLE[0], HOLE[1], z0), Vector3(HOLE[0], HOLE[1], z1), Vector3(-HOLE[0], HOLE[1], z1), deep, Vector3.DOWN)


# Hell: fat lips round the arch and along the ground, blunt teeth rooted in them (incisors, canines, molars: every tip
# rounded), a gum swelling round each root, and the tongue rolled out over the step as the doormat.
static func _mouth(k: Dictionary, look: int, c: Dictionary) -> void:
	var lp := lip_path()
	var lip: Color = c["lip"]
	var gum := DD._st(k, "gum")
	DD._sweep(gum, lp[0], lp[1], 12, lip, {"side": Vector3.BACK, "squash": Vector2(1.05, 1.0),
		"sec": func(ph: float, u: float) -> float: return 1.0 + 0.035 * sin(ph * 3.0 + u * 61.0),
		"col": func(u: float) -> Color: return lip.lightened(0.08 * sin(u * 47.0) * sin(u * 47.0))})
	var bone := DD._st(k, "tooth")
	var ivory := Color(0.96, 0.94, 0.88)
	var gumc := Color(lip).darkened(0.25)
	var z := HD + LIP_Z + 0.03
	# upper teeth: [degrees from the top, length, radius, flat (an incisor)]
	var upper := [[6.0, 0.58, 0.075, true], [18.0, 0.52, 0.072, true], [31.0, 0.78, 0.085, false], [44.0, 0.46, 0.08, false],
			[57.0, 0.4, 0.085, false], [70.0, 0.32, 0.09, false]]
	for sx: float in [-1.0, 1.0]:
		for t: Array in upper:
			var th := deg_to_rad(90.0 + sx * float(t[0]))
			var on := Vector2(MW * cos(th), MS_Y + (MT - MS_Y) * sin(th))
			var nrm := Vector2(cos(th) / MW, sin(th) / (MT - MS_Y)).normalized()   # (the ellipse's outward normal)
			var root := Vector3(on.x - nrm.x * 0.06, on.y - nrm.y * 0.06, z)
			var dir := (Vector3(-nrm.x, -nrm.y, 0.0) + Vector3.DOWN * 0.9).normalized()
			tooth(bone, root, dir, float(t[1]), float(t[2]), ivory, 0.5 if t[3] else 1.0)
			DD._blob(gum, root + Vector3(nrm.x, nrm.y, 0.0) * 0.015, Vector3.ONE * float(t[2]) * 1.35, gumc, {"lat": 3, "lon": 6})
	# lower teeth along the lower lip, standing up: [x, length, radius]
	for sx: float in [-1.0, 1.0]:
		for t: Array in [[1.2, 0.56, 0.08], [1.44, 0.4, 0.082], [1.66, 0.34, 0.085], [1.86, 0.28, 0.085]]:
			var root := Vector3(sx * float(t[0]), 0.2, z)
			tooth(bone, root, Vector3(sx * 0.08, 1.0, 0.05).normalized(), float(t[1]), float(t[2]), ivory, 0.75)
			DD._blob(gum, root + Vector3(0, -0.02, 0), Vector3(1.3, 0.9, 1.3) * float(t[2]), gumc, {"lat": 3, "lon": 6})
	_tongue(k, c)


# A tooth from its root along `dir`: an even body, a rounded end (never a point), `flat` squashing it front to back
# (an incisor 0.5). UV.y runs root to tip (the Den's tooth shader yellows the root, which is in the gum).
static func tooth(st: SurfaceTool, root: Vector3, dir: Vector3, ln: float, r: float, col: Color, flat := 1.0) -> void:
	var pts := []
	var radii := []
	var dome := minf(r * 0.7, ln * 0.3)
	var ud := 1.0 - dome / ln
	var us := [0.0, ud * 0.35, ud * 0.7, ud]
	for i in range(1, 7):
		us.append(ud + (1.0 - ud) * (1.0 - cos(PI * 0.5 * i / 6.0)))
	for u: float in us:
		pts.append(root + dir * ln * u + Vector3.BACK * 0.04 * u * u)
		var body := r * (1.0 - 0.42 * u)
		var f := clampf((u - ud) / (1.0 - ud), 0.0, 1.0)
		radii.append(maxf(body * sqrt(maxf(1.0 - f * f, 0.0)), 0.003))
	DD._sweep(st, pts, radii, 10, col, {"side": Vector3.BACK, "squash": Vector2(flat, 1.0),
		"col": func(u: float) -> Color: return col.lerp(Color(0.97, 0.95, 0.9), u)})


# The tongue over the doorstep: a soft rounded pad with a groove down its middle, from the threshold out over the
# step and down onto the ground in front (2 cm above the step's top: you walk on the step).
static func _tongue(k: Dictionary, c: Dictionary) -> void:
	var st := DD._st(k, "gum")
	var pink := Color(c["lip"]).lerp(Color(0.85, 0.35, 0.38), 0.55)
	var z0 := HD + 0.035
	var z1 := HD + 1.3
	var n := 14
	var m := 10
	var grid := []
	for i in n + 1:
		var s := float(i) / n
		var zz := lerpf(z0, z1, s)
		var w := 0.62 + 0.1 * sin(s * PI * 0.8)
		if s > 0.6:
			w *= sqrt(maxf(1.0 - pow((s - 0.6) / 0.4, 2.0), 0.0))
		var row := []
		for j in m + 1:
			var v := float(j) / m * 2.0 - 1.0
			var x := v * maxf(w, 0.002)
			var crown := 1.0 - v * v
			var ystep := lerpf(0.118, 0.035, smoothstep(HD + 0.5, HD + 0.78, zz))
			var y := ystep + 0.022 * crown - 0.012 * exp(-pow(v * w / 0.06, 2.0))
			row.append(Vector3(x, y, zz))
		grid.append(row)
	for i in n:
		for j in m:
			var a: Vector3 = grid[i][j]
			var b2: Vector3 = grid[i + 1][j]
			var cc: Vector3 = grid[i + 1][j + 1]
			var d: Vector3 = grid[i][j + 1]
			var col := pink.darkened(0.12 * absf(float(j) / m * 2.0 - 1.0))
			DD._q(st, a, b2, cc, d, col, Vector3.UP)
	# its edges down to the ground (inside the step where they cross it) and the end at the threshold
	for i in n:
		for e: int in [0, m]:
			var a: Vector3 = grid[i][e]
			var b2: Vector3 = grid[i + 1][e]
			var out := Vector3(-1.0 if e == 0 else 1.0, 0.0, 0.0)
			DD._q(st, a, b2, Vector3(b2.x, -0.005, b2.z), Vector3(a.x, -0.005, a.z), pink.darkened(0.25), out)
	for j in m:
		var a: Vector3 = grid[0][j]
		var b2: Vector3 = grid[0][j + 1]
		DD._q(st, a, b2, Vector3(b2.x, 0.09, b2.z), Vector3(a.x, 0.09, a.z), pink.darkened(0.3), Vector3.FORWARD)


# Heaven: the same arch built of cloud puffs, strings of pearls hanging in it for teeth, a gilt halo over the top,
# a white and gold welcome mat on the step.
static func _cloud_arch(k: Dictionary, look: int, c: Dictionary) -> void:
	var lp := lip_path(HD + 0.1)
	var pts: Array = lp[0]
	var radii: Array = lp[1]
	var puffs := K.s(k, "paint")
	var run := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7351 + look
	for i in pts.size():
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		if i > 0 and run < 0.24 and i < pts.size() - 1:
			continue
		run = 0.0
		var p: Vector3 = pts[i]
		var r := clampf(float(radii[i]) * 1.6, 0.13, 0.34) * rng.randf_range(0.85, 1.15)
		var top := Color(1.0, 1.0, 1.0)
		var under := Color(0.86, 0.9, 0.97)
		P.blob(puffs, p - Vector3.UP * r * 0.85, Vector3(r * 1.1, r * 0.85, r * 0.8), under, 0.08, float(i), top, 6)
	# pearls: a string along the inside of the arch and short strands hanging from it over the door
	var pearl := K.s(k, "gloss")
	var pc := Color(0.97, 0.95, 0.92)
	var z := HD + 0.17
	for i in 31:
		var th := deg_to_rad(lerpf(22.0, 158.0, i / 30.0))
		var at := Vector2((MW - 0.24) * cos(th), MS_Y + (MT - MS_Y - 0.26) * sin(th))
		P.blob(pearl, Vector3(at.x, at.y - 0.05, z), Vector3.ONE * 0.05, pc, 0.0, 0.0, pc.lightened(0.3), 5)
	for sx: float in [-1.0, 0.0, 1.0]:
		for deg: float in ([0.0] if sx == 0.0 else [16.0, 34.0]):
			var th := deg_to_rad(90.0 + sx * deg)
			var at := Vector2((MW - 0.24) * cos(th), MS_Y + (MT - MS_Y - 0.26) * sin(th))
			var drop := 3 if deg < 20.0 else 2
			for j in drop:
				var y := at.y - 0.05 - 0.1 * (j + 1)
				P.blob(pearl, Vector3(at.x, y - 0.045, z), Vector3.ONE * 0.045, pc, 0.0, 0.0, pc.lightened(0.3), 5)
			DK.tube(K.s(k, "gilt"), [Vector3(at.x, at.y, z - 0.02), Vector3(at.x, at.y - 0.1 * drop - 0.02, z - 0.02)], 0.004, Color("#d8b65e"), 4)
	# the halo over the arch
	torus(K.s(k, "gilt"), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(68.0)), Vector3(0.0, MT + 0.5, HD + 0.42)), 0.55, 0.045, Color("#d8b65e"), 32, 8)
	DK.tube(K.s(k, "gilt"), [Vector3(0.0, MT + 0.36, HD + 0.06), Vector3(0.0, MT + 0.42, HD + 0.36)], 0.012, Color("#c9a24a"), 6)
	# the welcome mat on the step: white with a gold border and gold lettering
	var mat := K.s(k, "cloth")
	var mz := HD + 0.3
	P.hbox(mat, Vector3(0.0, 0.108, mz), Vector3(1.5, 0.012, 0.44), Color(0.97, 0.97, 0.95))
	for sz: float in [-1.0, 1.0]:
		P.hbox(K.s(k, "paint"), Vector3(0.0, 0.1155, mz + sz * 0.19), Vector3(1.46, 0.004, 0.035), c["edge"])
	for sx: float in [-1.0, 1.0]:
		P.hbox(K.s(k, "paint"), Vector3(sx * 0.71, 0.1155, mz), Vector3(0.035, 0.004, 0.34), c["edge"])
	text(K.s(k, "paint"), "BLESSED BARGAINS", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.1185, mz + 0.05)), 0.1, 1.25, c["edge"])


# ---------------------------------------------------------------- the neon and the signs

# The name in neon on its backer: the letters (one of them burning at half strength, steady; one breathing slowly),
# the slogan under them, a tube round the board, a faint glow card behind, two brackets and a transformer box.
#   Dec 19 (a note: the sign "flickers when the player or builder moves around"): the glow card lay exactly in the backer's
# drawn face (a looks-only box grows 4 mm), so the two fought; it stands 6 mm off it now. And the Soul Exchange's thin
# letters and border broke up at a distance: look 0 shows its neon as one picture with mipmaps on a quad
# (assets/textures/pawn/soul_exchange.png, drawn from _tubes() by tools/make_pawn_sign.gd: run it again after changing
# the name, slogan, colours or layout), and the picture's X flickers like a tube about to go (SIGN_SHADER).
const PICTURE := "res://assets/textures/pawn/soul_exchange.png"
const PIC_SIZE := Vector2(5.5, 1.3)      # what the picture covers, the board's own size


# Where the tired letter (the X) is on the picture, left to right, 0..1.
static func tired_span(look: int) -> Vector2:
	var TF = load("res://scripts/town_fronts.gd")
	var nm: String = NAMES[look]
	var wide: float = float(TF.glyphs(nm)[1])
	var h := 0.46 * minf(1.0, (SIGN[1] - SIGN[0] - 0.4) / (wide * 0.46))
	var b: float = -wide * h * 0.5 + float(TF.glyphs(nm.substr(0, TIRED[look] + 1))[1]) * h
	var a: float = b - float(TF.glyphs(nm.substr(TIRED[look], 1))[1]) * h
	return Vector2(a / PIC_SIZE.x + 0.5, b / PIC_SIZE.x + 0.5)


static func _neon(k: Dictionary, look: int, c: Dictionary) -> void:
	if look == 0:
		var mx: float = (SIGN[0] + SIGN[1]) * 0.5
		var my: float = (SIGN[2] + SIGN[3]) * 0.5
		var hf := PIC_SIZE * 0.5
		var pz := HD + 0.118
		uv_quad(uv_st(k, "pw_sign"), Vector3(mx - hf.x, my - hf.y, pz), Vector3(mx + hf.x, my - hf.y, pz), Vector3(mx + hf.x, my + hf.y, pz),
				Vector3(mx - hf.x, my + hf.y, pz), Vector3.BACK, Vector2(0, 1), Vector2(1, 0), Color.WHITE)
	else:
		_tubes(K.s(k, "pw_neon"), look, c)
	_sign_fittings(k, c["neon"])


# The letters, the slogan and the border tube.
static func _tubes(neon: SurfaceTool, look: int, c: Dictionary) -> void:
	var nm: String = NAMES[look]
	var z := HD + 0.1 + 0.012
	var mid: float = (SIGN[0] + SIGN[1]) * 0.5
	var h := 0.46
	var fit: float = SIGN[1] - SIGN[0] - 0.4
	var TF = load("res://scripts/town_fronts.gd")
	var total: float = float(TF.glyphs(nm)[1]) * h
	var sx := minf(1.0, fit / total)
	h *= sx   # (shrunk evenly to fit, so the letters drawn one by one line up)
	total *= sx
	var col: Color = c["neon"]
	for i in nm.length():
		var ch := nm.substr(i, 1)
		if ch != " ":
			# (its right edge where the text up to it ends, its own width back from there: glyphs() measures ink, so a
			# space's width only shows in the text up to the letter after it)
			var x: float = mid - total * 0.5 + (float(TF.glyphs(nm.substr(0, i + 1))[1]) - float(TF.glyphs(ch)[1]) * 0.5) * h
			var a := 1.0
			if i == TIRED[look]:
				a = 0.55
			elif i == BREATH[look]:
				a = 0.3
			TF._text_flat(neon, ch, Vector3(x, 5.18, z), h, 10.0, Color(col, a))
	# the slogan in the second colour, steady
	TF._text_flat(neon, SLOGANS[look], Vector3(mid, 4.8, z), 0.15, SIGN[1] - SIGN[0] - 0.6, Color(c["neon2"], 1.0))
	# the border tube, held off the board on clear posts
	var x0: float = SIGN[0] + 0.09
	var x1: float = SIGN[1] - 0.09
	var y0: float = SIGN[2] + 0.09
	var y1: float = SIGN[3] - 0.09
	var loop := []
	var r := 0.1
	for corner: Array in [[x1 - r, y1 - r, 0.0], [x0 + r, y1 - r, 90.0], [x0 + r, y0 + r, 180.0], [x1 - r, y0 + r, 270.0]]:
		for j in 5:
			var a := deg_to_rad(float(corner[2]) + 90.0 * j / 4.0)
			loop.append(Vector3(float(corner[0]) + cos(a) * r, float(corner[1]) + sin(a) * r, z + 0.02))
	loop.append(loop[0])
	DK.tube(neon, loop, 0.012, Color(c["neon2"] if holy(look) else c["neon"], 1.0), 6, false, false)


# What holds it: clear posts, the glow card, the transformer box.
static func _sign_fittings(k: Dictionary, col: Color) -> void:
	var z := HD + 0.1 + 0.012
	var x0: float = SIGN[0] + 0.09
	var x1: float = SIGN[1] - 0.09
	var y0: float = SIGN[2] + 0.09
	var y1: float = SIGN[3] - 0.09
	for p: Vector3 in [Vector3(x0 + 0.6, y1, 0), Vector3(x1 - 0.6, y1, 0), Vector3(x0 + 0.6, y0, 0), Vector3(x1 - 0.6, y0, 0)]:
		DK.tube(K.s(k, "glass"), [Vector3(p.x, p.y, HD + 0.1), Vector3(p.x, p.y, z + 0.012)], 0.006, Color.WHITE, 5)
	# the glow card just off the board (mixed over it, faint)
	var haze := uv_st(k, "pw_haze")
	uv_quad(haze, Vector3(SIGN[0] + 0.03, SIGN[2] + 0.03, HD + 0.11), Vector3(SIGN[1] - 0.03, SIGN[2] + 0.03, HD + 0.11),
			Vector3(SIGN[1] - 0.03, SIGN[3] - 0.03, HD + 0.11), Vector3(SIGN[0] + 0.03, SIGN[3] - 0.03, HD + 0.11), Vector3.BACK,
			Vector2(0, 0), Vector2(1, 1), Color(col, 0.28))
	# the transformer box on the false front beside the board, and its conduit
	var iron := K.s(k, "iron")
	P.hbox(iron, Vector3(SIGN[1] + 0.2, SIGN[2] + 0.2, HD + 0.1), Vector3(0.2, 0.26, 0.08), Color(0.2, 0.2, 0.21))
	DK.tube(iron, [Vector3(SIGN[1] + 0.2, SIGN[2] + 0.07, HD + 0.09), Vector3(SIGN[1] + 0.2, H + 0.3, HD + 0.09)], 0.012, Color(0.2, 0.2, 0.21), 6)


# The pawnbroker's three balls on a bracket at the right-hand corner (iron in hell, gilt in heaven).
static func _three_balls(k: Dictionary, look: int, c: Dictionary) -> void:
	var gold := holy(look)
	var mm := K.s(k, "gilt" if gold else "iron")
	var bc := Color("#d8b65e") if gold else Color(0.16, 0.15, 0.15)
	var iron := K.s(k, "iron")
	var ic := Color(0.15, 0.14, 0.14)
	var x := 4.45
	var y := 3.55
	P.hbox(iron, Vector3(x, y, HD + 0.03), Vector3(0.16, 0.24, 0.06), ic)
	DK.tube(iron, [Vector3(x, y + 0.06, HD + 0.06), Vector3(x, y + 0.06, HD + 0.78)], 0.018, ic, 8)
	DK.tube(iron, [Vector3(x, y - 0.08, HD + 0.06), Vector3(x, y + 0.04, HD + 0.5)], 0.012, ic, 6)
	# the cross arm and the three balls: two hanging from its ends, one below them in the middle
	var arm := Vector3(x, y + 0.06, HD + 0.6)
	DK.tube(iron, [arm + Vector3(-0.24, 0, 0), arm + Vector3(0.24, 0, 0)], 0.014, ic, 6)
	for b: Array in [[Vector3(-0.22, 0, 0), 0.25], [Vector3(0.22, 0, 0), 0.25], [Vector3(0, 0, 0), 0.62]]:
		var top: Vector3 = arm + (b[0] as Vector3)
		var drop: float = b[1]
		DK.tube(iron, [top, top - Vector3.UP * drop], 0.006, ic, 5)
		P.blob(mm, top - Vector3.UP * (drop + 0.24), Vector3.ONE * 0.12, bc, 0.0, 0.0, bc, 8)


# The top of the false front: horns in hell, cloud puffs in heaven.
# Two clay pots on the chimney's cap (hell: a dull ember glow down in them, steady).
static func _chimney_pots(k: Dictionary, look: int) -> void:
	var ch: Array = CHIMNEY
	var top := float(ch[4]) + 0.1
	var pot := Color("#a4532f") if not holy(look) else Color("#e9e2d2")
	for i in 2:
		var at := Vector3(lerpf(float(ch[0]), float(ch[1]), 0.3 + 0.4 * i), top - 0.01, (float(ch[2]) + float(ch[3])) * 0.5)
		P.lathe(K.s(k, "paint"), [[0.0, 0.0, pot.darkened(0.1)], [0.11, 0.0], [0.09, 0.12, pot], [0.085, 0.3], [0.1, 0.33], [0.1, 0.36], [0.075, 0.36],
				[0.075, 0.2, Color(0.05, 0.04, 0.04)], [0.0, 0.2]], at, 14)


static func _crown(k: Dictionary, look: int, c: Dictionary) -> void:
	var ff: Array = FALSE_FRONT
	var top: float = float(ff[2]) + 0.09
	if holy(look):
		var puffs := K.s(k, "paint")
		for sx: float in [-1.0, 1.0]:
			for p: Array in [[Vector3(2.95, top - 0.08, HD - 0.08), Vector3(0.36, 0.26, 0.3)], [Vector3(2.55, top - 0.06, HD - 0.05), Vector3(0.28, 0.2, 0.26)],
					[Vector3(3.2, top - 0.2, HD - 0.1), Vector3(0.25, 0.2, 0.26)]]:
				var at: Vector3 = p[0]
				P.blob(puffs, Vector3(at.x * sx, at.y, at.z), p[1], Color(0.9, 0.93, 0.98), 0.06, at.x * sx, Color(1, 1, 1), 6)
		return
	var horn := DD._st(k, "horn")
	for sx: float in [-1.0, 1.0]:
		var pts := []
		var radii := []
		var p := Vector3(sx * (float(ff[1]) - 0.3), top - 0.05, HD - 0.1)
		var d := Vector3(sx * 0.45, 1.0, 0.1).normalized()
		for i in 11:
			var u := i / 10.0
			pts.append(p)
			radii.append(maxf(0.16 * (1.0 - u * 0.85), 0.03) if i < 10 else 0.0)
			p += d * 0.11
			d = (d + Vector3(-sx * 0.2, 0.02, 0.0)).normalized()
		# (the tip is a small round end, not a point)
		radii[9] = 0.035
		radii[10] = 0.004
		DD._sweep(horn, pts, radii, 10, Color("#2a1a16"), {"col": func(u: float) -> Color: return Color("#2a1a16").lerp(Color("#d9cdb5"), smoothstep(0.15, 0.8, u))})


# ---------------------------------------------------------------- shared drawing

# A soft soot plume on the front rising from `at` (its foot's middle), alpha `a` at its foot (pw_soot).
static func _plume(k: Dictionary, at: Vector3, wide: float, tall: float, a: float) -> void:
	var st := uv_st(k, "pw_soot")
	var o := at - Vector3.RIGHT * wide * 0.5
	uv_quad(st, o, o + Vector3.RIGHT * wide, o + Vector3(wide, tall, 0), o + Vector3.UP * tall, Vector3.BACK, Vector2(0, 0), Vector2(1, 1), Color(0, 0, 0, a))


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


# Flat lettering on any face: xf's origin is the baseline's middle, its z out of the face.
static func text(st: SurfaceTool, txt: String, xf: Transform3D, h: float, fit: float, col: Color, align := 0) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	P.into(st, xf, func(t: SurfaceTool) -> void:
		TF._text_flat(t, txt, Vector3.ZERO, h, fit, col, 0.0, align))


# A bucket whose vertices carry their own UV and normal (the glow card, the soot).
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

# Neon tubes and letters, the strip lights' diffusers and the red bulb: unshaded, COLOR.rgb as seen (made linear once
# here), at most 0.86 (0.72 linear: under the glow threshold, 0.95). COLOR.a says how it burns: 1 steady; 0.5-0.99
# steady at that share (a tired letter: dim, never blinking); under 0.5 a slow gentle breath between 78% and 100%
# over 5-7 s (0.2 Hz at most).
const NEON_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

void fragment() {
	float a = COLOR.a;
	float br = 1.0;
	if (a < 0.45) {
		br = 0.89 + 0.11 * sin(TIME * 6.2832 / (5.0 + a * 6.0) + a * 40.0);
	} else if (a < 0.99) {
		br = a;
	}
	ALBEDO = pow(clamp(COLOR.rgb * br, 0.0, 1.0) * 0.86, vec3(2.2));
}
"""

# The Soul Exchange's picture (no glow card in it); between x_at.x and x_at.y and above the slogan is the X: lit, then every few
# seconds one to three short dips, now and then out for a second (at most about two flashes a second).
const SIGN_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 x_at = vec2(0.4, 0.5);

float hh(float k, float j) {
	uint h = uint(int(k) + 4096) * 1597334677u ^ uint(int(j) + 64) * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float((h ^ (h >> 13u)) & 65535u) / 65535.0;
}
float tube(float t) {
	const float P = 5.0;
	float k = floor(t / P);
	float s = t - k * P - hh(k, 0.0) * 1.4;
	if (s < 0.0) { return 1.0; }
	float n = 1.0 + floor(hh(k, 1.0) * 2.99);
	float i = floor(s / 0.45);
	if (i < n) {
		return s - i * 0.45 < 0.17 + 0.1 * hh(k, 2.0 + i) ? 0.25 * hh(k, 6.0 + i) : 0.6 + 0.4 * hh(k, 10.0 + i);
	}
	s -= n * 0.45;
	float len = 0.5 + 1.1 * hh(k, 14.0);
	if (hh(k, 15.0) < 0.45 && s < len + 0.2) { return s < len ? 0.0 : 0.5; }
	return 1.0;
}
void fragment() {
	vec4 c = texture(pic, UV);
	float is_x = step(x_at.x, UV.x) * step(UV.x, x_at.y) * step(UV.y, 0.62) * step(0.1, UV.y);
	ALBEDO = mix(c.rgb, mix(pow(vec3(0.2, 0.06, 0.05), vec3(2.2)), c.rgb, tube(TIME)), is_x);
	ALPHA = c.a;
}
"""

# The faint glow round the neon: a card over the backer, mixed (not added) and strongest in its middle.
const HAZE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

void fragment() {
	vec2 e = clamp(min(UV, 1.0 - UV) * vec2(6.0, 3.0), 0.0, 1.0);
	float a = smoothstep(0.0, 1.0, e.x) * smoothstep(0.0, 1.0, e.y);
	ALBEDO = pow(max(COLOR.rgb * 0.55, vec3(0.0)), vec3(2.2));
	ALPHA = a * COLOR.a;
}
"""

# Soot: a soft plume, thickest at its foot and in its middle, broken up by lattice noise (integer hash), lit.
const SOOT_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
varying vec3 lp;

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

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 w = vec2(lp.x + lp.z, lp.y);
	float wob = (vn(w * vec2(3.0, 1.5)) - 0.5) * 0.35;
	float side = clamp(1.0 - abs((UV.x + wob * UV.y) * 2.0 - 1.0), 0.0, 1.0);
	float n = vn(w * vec2(5.0, 2.2)) * 0.6 + vn(w * vec2(13.0, 6.0) + 7.0) * 0.4;
	float a = pow(side, 1.4) * pow(max(1.0 - UV.y, 0.0), 1.3) * (0.45 + 0.75 * n) * smoothstep(0.0, 0.06, UV.y);
	ALBEDO = pow(vec3(0.07, 0.06, 0.055), vec3(2.2));
	ROUGHNESS = 0.95;
	ALPHA = clamp(a, 0.0, 1.0) * COLOR.a;
}
"""

static var _mats := {}


static func material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var out: Material
	match m:
		"pw_sign":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(m, SIGN_SHADER)
			sm.set_shader_parameter("pic", load(PICTURE))
			sm.set_shader_parameter("x_at", tired_span(0))
			sm.render_priority = 1   # (over the glow card)
			out = sm
		"pw_neon", "pw_haze", "pw_soot":
			var sm := ShaderMaterial.new()
			sm.shader = _shader(m, {"pw_neon": NEON_SHADER, "pw_haze": HAZE_SHADER, "pw_soot": SOOT_SHADER}[m])
			out = sm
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
