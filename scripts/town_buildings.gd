# The town buildings A to H, rebuilt by hand (Dec 9 night; the brief: "the last bought-in models... Keep the KayKit
# piece's character and read, but make it look real"). Routed in refined_models._script_for; `live` is the switch
# for the whole set (false = the KayKit models again, with everything Models._mark_windows did for them).
#
# Each building keeps its KayKit model's storeys, window rows, door places, bands and roof line to the centimetre
# (measured off the models: storeys 3.15 m, a band of 0.45 m at every floor and at the top projecting 0.225, windows
# 0.74 x 1.3 on a 1.8 m grid, doors 2.1 m on a 0.14 step), so Sara's town still fits together, but it is built as
# real masonry: brick (drawn in the shader, in metres, bond and all) with depth: reveals, stone sills and lintels,
# box-framed sash windows with glazing bars, moulded bands and bracketed cornices, coped parapets round a felted
# roof, timber shopfronts with stallrisers, pilasters, fascias and canvas awnings.
#
# Everything is built in metres in the building's own space (front +z, bottom-centre on the origin, centred like
# the catalog's offset), then stored at the KayKit models' own scale (U metres to a mesh unit, the MeshInstance
# scaled by U): TownFronts (doors, cards, lettering), TownWindows (broken and lit windows), the tests and the
# breakable glass all count in those units. mark() gives Models the same records the KayKit meshes gave it (the
# door's place, the windows, a shop's lettering spots and cards) from this file's own numbers, and core() the
# solid boxes inside, flush with the walls and open where a doorway is set back.
#
# Materials: one shader for everything solid ("TOWN": brick, stone, render, paint, iron, roof felt, canvas, lead,
# tiles, chosen by the vertex colour's alpha; colours written as seen, made linear once), one for the glass
# ("TOWN_GLASS": a room behind each pane, seen in depth, curtains and all). The grime overlay still goes over the
# solid parts (it leaves the cracks to us: own_cracks); the "Clean" look (1) swaps in a clean copy of the shader.
extends RefCounted

const G = preload("res://scripts/stone_glsl.gd")
const B12 = preload("res://scripts/finish2_b12.gd")   # (the backs and sides: windows, pipes, meters, back doors: Dec 24)
const Units = preload("res://scripts/rooftop_units.gd")   # (the air conditioners on some of the roofs: Dec 21)

static var live := true

const U := 4.5   # metres to a mesh unit (the KayKit buildings' own scale)

const BUILDERS := {
	"city/building_A_withoutBase": "_build",
	"city/building_B_withoutBase": "_build",
	"city/building_C_withoutBase": "_build",
	"city/building_D_withoutBase": "_build",
	"city/building_E_withoutBase": "_build",
	"city/building_F_withoutBase": "_build",
	"city/building_G_withoutBase": "_build",
	"city/building_H_withoutBase": "_build",
}

# ---------------------------------------------------------------- the buildings

# What each one is, metres, the building's own space (front +z). blocks: [x0, x1, front wall z, storeys], left to
# right (G and H are two buildings side by side, F has its middle set back); zb: the back wall; door: [the doorway's
# middle, its clear width (a shop's 1.04 leaf; a house's 0.96 in a 6 cm frame), how far the door stands back, which
# block]. (KayKit: houses' fronts at 2.70, the shops' at 2.362 with an awning out to 3.262; backs at -2.70 or -3.038.)
const SPEC := {
	"A": {"zb": -3.038, "blocks": [[-2.7, 2.7, 2.362, 2]], "shop": true, "door": [-1.8, 1.04, 0.262, 0]},
	"B": {"zb": -2.70, "blocks": [[-3.6, 3.6, 2.70, 2]], "door": [-2.7, 1.08, 0.266, 0]},
	"C": {"zb": -2.70, "blocks": [[-2.7, 2.7, 2.70, 3]], "door": [-1.8, 1.08, 0.266, 0]},
	"D": {"zb": -2.70, "blocks": [[-3.6, 3.6, 2.70, 3]], "door": [-2.7, 1.08, 0.266, 0]},
	"E": {"zb": -3.038, "blocks": [[-4.5, 4.5, 2.362, 3]], "shop": true, "door": [0.0, 1.04, 0.262, 0]},
	"F": {"zb": -2.70, "blocks": [[-4.5, -0.9, 2.70, 3], [-0.9, 0.9, 1.80, 3], [0.9, 4.5, 2.70, 3]], "door": [0.0, 1.08, 0.266, 1]},
	"G": {"zb": -3.038, "blocks": [[-4.5, 0.9, 2.362, 3], [0.9, 4.5, 1.462, 3]], "shop": true, "door": [0.0, 1.04, 0.262, 0]},
	"H": {"zb": -2.70, "blocks": [[-4.5, 0.9, 2.70, 4], [0.9, 4.5, 1.80, 3]], "door": [-1.8, 1.08, 0.266, 0]},
}
const HOUSE_DOOR := 0.96

const STOREY := 3.15
const BAND_Y0 := 3.38     # a storey's band: from 3.38 to 3.83 over its floor (KayKit's grey bands)
const BAND_Y1 := 3.83
const BAND_OUT := 0.225
const TOP_BAND := 0.445   # the cornice under the parapet's top
const ROOF_DOWN := 0.195  # the roof deck, under the parapet's top
const WIN_W := 0.76
const SILL_Y := 0.94      # a window's opening, over its storey's floor
const HEAD_Y := 2.24
const REVEAL := 0.11      # how far a window's frame stands back from the wall face
const DOOR_W := 1.04      # (TownFronts.SHOP_DOOR; houses 0.96)
const DOOR_Y0 := 0.142
const DOOR_H := 2.105

# Colours, as seen
const WHITE := Color(0.92, 0.91, 0.87)
const STONE := Color(0.74, 0.72, 0.68)
const STONE_D := Color(0.6, 0.59, 0.56)
const LEAD := Color(0.43, 0.45, 0.47)
const FELT := Color(0.22, 0.22, 0.23)
const IRON := Color(0.11, 0.12, 0.12)
const DARK := Color(0.07, 0.07, 0.075)

# The kinds of surface (the vertex colour's alpha, in tenths: the shader's `mode`)
const BRICK := 1.0
const PBRICK := 0.9    # painted brick
const DRESSED := 0.8   # dressed stone, cast stone
const RENDER := 0.7
const PAINT := 0.6     # painted timber
const METAL := 0.5     # painted iron
const ROOF := 0.4      # felt and chippings
const CANVAS := 0.3
const ZINC := 0.2      # lead and zinc flashings, cappings
const TILES := 0.1     # a shop lobby's mosaic floor
const PLAIN := 0.0


static func letter(id: String) -> String:
	return id.trim_prefix("city/building_").substr(0, 1)


# ---------------------------------------------------------------- building

static var _meshes := {}


static func _build(root: Node3D, id: String) -> void:
	var L := letter(id)
	if not _meshes.has(L):
		var k := _kit()
		var info := {}
		_draw(k, info, L)
		Units.draw(k, L, _deck_at.bind(L))
		_meshes[L] = [_commit(k), info]
	var made: Array = _meshes[L]
	for part: Array in made[0]:
		var mi := MeshInstance3D.new()
		mi.name = "Town_" + str(part[0])
		mi.mesh = part[1]
		mi.scale = Vector3.ONE * U
		mi.material_override = _mat(part[0])
		if part[0] in ["fine", "glass"] or str(part[0]).begins_with("unit"):   # (what is solid of a unit: roof_boxes)
			mi.set_meta("no_collide", true)
		if part[0] == "glass":
			mi.set_meta("no_grime", true)   # (it does cast a shadow: with panes in the back too, the sun would shine right through)
		if part[0] != "glass":
			mi.set_meta("own_cracks", true)
		if part[0] in ["unit_fine", "unit_fan"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = Units.FINE_END[clampi(load("res://scripts/graphics.gd").quality, 0, 2)]
			mi.set_meta("no_grime", true)
		if part[0] == "unit_fan":
			mi.set_meta("extra", true)   # (its blades turn in their own shader: a tint drawn over them would stand still)
		if part[0] == "body":
			mi.set_meta("town", made[1])
		root.add_child(mi)


# ---------------------------------------------------------------- what Models asks

# Models._mark_windows, for a hand-built one: the door (TownFronts.dress hangs the new door, a shop's card and
# lettering, broken and lit windows on it) and the records the KayKit meshes gave (_knobs, the core for the
# festive lights).
static func mark(id: String, holder: Node3D, extra_scale: Vector3, cores: Dictionary, knobs: Dictionary) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var key1 := id + "@" + str(Vector3.ONE)
	if not cores.has(key1):
		var all := AABB()
		var parts := core(id, Vector3.ONE)
		for i in parts.size():
			all = parts[i] if i == 0 else all.merge(parts[i])
		cores[key1] = all
	var look := int(TF.piece.get("look", 0))
	for c in holder.find_children("Town_*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if look == 1 and str(mi.name) != "Town_glass" and mi.material_override == _mat(str(mi.name).trim_prefix("Town_")):
			mi.material_override = _mat(str(mi.name).trim_prefix("Town_"), true)
		if not mi.has_meta("town"):
			continue
		var info: Dictionary = mi.get_meta("town")
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != null and at != holder:
			if at is Node3D:
				xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var per := xf.basis.get_scale()
		var found := []
		for d: Dictionary in info.get("doors", []):
			var one := d.duplicate()
			found.append(one)
		if found.is_empty():
			continue
		found[0]["windows"] = info.get("windows", [])
		found[0]["posters"] = (info.get("poster_list", []) as Array).size()
		if info.has("poster_list"):
			found[0]["poster_list"] = info["poster_list"]
		if info.has("signs"):
			found[0]["signs"] = info["signs"]
		knobs["%s:%s@%s" % [id, mi.name, extra_scale]] = found
		for d: Dictionary in found:
			mi.add_child(TF.dress(id, d, per))


# The solid boxes inside (Models._building_core): metres, the building's own space, stretched with it.
static func core(id: String, extra_scale: Vector3) -> Array:
	var L := letter(id)
	var out := []
	for b: AABB in _cores(L):
		out.append(AABB(b.position * extra_scale, b.size * extra_scale))
	return out


# The air conditioners' solid boxes, stretched with the building (Models.make_structure). Not in core(): that is the walls'.
static func roof_boxes(id: String, extra_scale: Vector3) -> Array:
	var out := []
	if not live or not BUILDERS.has(id):
		return out
	var L := letter(id)
	for b: AABB in Units.boxes(L, _deck_at.bind(L)):
		out.append(AABB(b.position * extra_scale, b.size * extra_scale))
	return out


static func _cores(L: String) -> Array:
	var s: Dictionary = SPEC[L]
	var zb: float = s["zb"]
	var d: Array = s["door"]
	var out := []
	for bi in (s["blocks"] as Array).size():
		var b: Array = s["blocks"][bi]
		var x0: float = b[0]
		var x1: float = b[1]
		var zf: float = b[2]
		var top := _top_n(int(b[3])) - ROOF_DOWN - 0.05
		if int(d[3]) != bi:
			out.append(AABB(Vector3(x0, 0, zb), Vector3(x1 - x0, top, zf - zb)))
			continue
		# a block to the doorway's back, the wall either side of the doorway and over it (the doorway itself is open)
		var dx0: float = d[0] - d[1] * 0.5
		var dx1: float = d[0] + d[1] * 0.5
		var zd := zf - float(d[2])
		var hd := DOOR_Y0 + DOOR_H + (0.02 if s.get("shop", false) else 0.08)
		out.append(AABB(Vector3(x0, 0, zb), Vector3(x1 - x0, top, zd - zb)))
		if dx0 > x0 + 0.01:
			out.append(AABB(Vector3(x0, 0, zd), Vector3(dx0 - x0, top, zf - zd)))
		if dx1 < x1 - 0.01:
			out.append(AABB(Vector3(dx1, 0, zd), Vector3(x1 - dx1, top, zf - zd)))
		out.append(AABB(Vector3(dx0, hd, zd), Vector3(dx1 - dx0, top - hd, zf - zd)))
	return out


static func _top_n(n: int) -> float:
	return 0.675 + STOREY * n


# The roof deck's height at a place (H is two roofs).
static func _deck_at(x: float, L: String) -> float:
	for b: Array in SPEC[L]["blocks"]:
		if x <= float(b[1]):
			return _top_n(int(b[3])) - ROOF_DOWN
	return 0.0


# ---------------------------------------------------------------- the buildings, block by block

# defs: per block of SPEC: "walls": a colour (alpha = kind) per storey; "rows": the window places along the front, per
# storey; "lintel": a head style per storey ("key", "flat", "hood"); "bars": glazing bars [across, up] per sash;
# "band": the bands' colour; "shop": [u0, u1] and "front": the shopfront (_shopfront's options) on the ground floor;
# "awning": two colours, a blind over the ground-floor windows; "cornice_z": the top cornice's face (F's middle).
static func _building(k: Dictionary, info: Dictionary, L: String, defs: Array) -> void:
	var s: Dictionary = SPEC[L]
	var zb: float = s["zb"]
	var blocks: Array = s["blocks"]
	var d: Array = s["door"]
	for bi in blocks.size():
		var b: Array = blocks[bi]
		var o: Dictionary = defs[bi]
		var x0: float = b[0]
		var x1: float = b[1]
		var zf: float = b[2]
		var n: int = b[3]
		var top := _top_n(n)
		var F := _face(Vector3(0, 0, zf), Vector3.RIGHT, Vector3.BACK)
		var Bk := _face(Vector3(0, 0, zb), Vector3.LEFT, Vector3.FORWARD)
		var R := _face(Vector3(x1, 0, 0), Vector3.FORWARD, Vector3.RIGHT)    # (u = -z)
		var Lf := _face(Vector3(x0, 0, 0), Vector3.BACK, Vector3.LEFT)       # (u = z)
		# where a neighbour hides this block's side: [u0, y0, u1, y1]
		var hide_l := []
		var hide_r := []
		if bi > 0:
			var nb: Array = blocks[bi - 1]
			hide_l = [[zb - 1.0, -1.0, minf(zf, nb[2]), _top_n(int(nb[3]))]]
			hide_l.append_array(_under_roof(nb, defs[bi - 1], 1.0))
		if bi < blocks.size() - 1:
			var nb: Array = blocks[bi + 1]
			hide_r = [[-minf(zf, nb[2]), -1.0, -zb + 1.0, _top_n(int(nb[3]))]]
			hide_r.append_array(_under_roof(nb, defs[bi + 1], -1.0))
		var walls: Array = o["walls"]
		var rows: Array = o["rows"]
		var band_col: Color = o.get("band", _c(STONE, DRESSED))
		var has_door := int(d[3]) == bi
		var back_door := bi == blocks.size() - 1
		for st in n:
			var y0 := 0.0 if st == 0 else BAND_Y0 + STOREY * (st - 1)
			var y1 := (BAND_Y0 + STOREY * st) if st < n - 1 else top - TOP_BAND
			var holes := []
			for x: float in rows[st]:
				holes.append([x - WIN_W * 0.5, STOREY * st + SILL_Y, x + WIN_W * 0.5, STOREY * st + HEAD_Y])
			if st == 0 and o.has("front"):
				holes.append([float(o["shop"][0]), 0.0, float(o["shop"][1]), BAND_Y0])
			elif st == 0 and has_door:
				holes.append([d[0] - d[1] * 0.5, 0.0, d[0] + d[1] * 0.5, DOOR_Y0 + DOOR_H + 0.06])
			_wall(k, F, x0, x1, y0, y1, holes, walls[st])
			var sy1 := y1 if st < n - 1 else top
			_wall(k, R, -zf, -zb, y0, sy1, hide_r + B12.town_holes(L, "right" if back_door else "inner"), walls[st])
			_wall(k, Lf, zb, zf, y0, sy1, hide_l + (B12.town_holes(L, "left") if bi == 0 else []), walls[st])
			_wall(k, Bk, -x1, -x0, y0, y1, B12.town_holes(L, "back") + ([[-x1 + 0.6, 0.0, -x1 + 1.6, 2.2]] if st == 0 and back_door else []), walls[st])
			for h: Array in holes:
				if h[1] > 0.5:
					_window(k, F, h[0], h[1], h[2], h[3], {"bars": o.get("bars", [1, 0]), "paint": o.get("frame", WHITE),
							"lintel": (o["lintel"] as Array)[st], "brick": walls[st]}, info)
			if st > 0:
				_band(k, F, x0, x1, y0, y0 + (BAND_Y1 - BAND_Y0), band_col)
		if o.has("front"):
			var fr: Dictionary = o["front"]
			fr["brick"] = walls[0]
			fr["door_x"] = d[0]
			_shopfront(k, F, float(o["shop"][0]), float(o["shop"][1]), info, fr)
			if fr.has("posters"):
				_posters_on_glass(info, fr)
		elif has_door:
			_house_door(k, F, info, d[0], HOUSE_DOOR, d[2], walls[0], o)
		if o.has("awning"):
			_awning(k, F, x0 + 0.12, x1 - 0.12, o["awning"])
		var cz: float = o.get("cornice_z", zf)
		if cz > zf + 0.01:
			# (F's middle: the cornice runs across the recess at the front's line; its soffit and the wall under it)
			_quad(k, "body", Vector3(x0, top - TOP_BAND, zf), Vector3(x1, top - TOP_BAND, zf), Vector3(x1, top - TOP_BAND, cz), Vector3(x0, top - TOP_BAND, cz), band_col, Vector3.DOWN)
		var open_end := 0   # (an end against a taller-fronted neighbour of the same height: _step_joint closes it)
		for e in [[bi - 1, 1], [bi + 1, 2]]:
			if e[0] >= 0 and e[0] < blocks.size() and int(blocks[e[0]][3]) == n \
					and float((defs[e[0]] as Dictionary).get("cornice_z", blocks[e[0]][2])) > cz + 0.01:
				open_end |= int(e[1])
		_cornice(k, _face(Vector3(0, 0, cz), Vector3.RIGHT, Vector3.BACK), x0, x1, top, band_col, true, open_end)
		_cornice(k, Bk, -x1, -x0, top, band_col, false)
		var same_l := bi > 0 and int(blocks[bi - 1][3]) == n
		var same_r := bi < blocks.size() - 1 and int(blocks[bi + 1][3]) == n
		_roof(k, x0, x1, zb, cz, top, not same_l, not same_r, x1 - x0 > 3.0)
		if back_door:
			B12.town_door(load("res://scripts/town_buildings.gd"), k, Bk, -x1 + 0.6, -x1 + 1.6, L)
		if bi == 0:
			_downpipe(k, Bk, -x0 - 0.18, top - TOP_BAND + 0.12)
	B12.town_back(load("res://scripts/town_buildings.gd"), k, L, s, func(face: String, u: float, st: int) -> Color:
		for bi in blocks.size():
			if (face == "back" and -u > float(blocks[bi][0]) and -u < float(blocks[bi][1])) or (face == "right" and bi == blocks.size() - 1) or (face in ["left", "inner"] and bi == 0):
				return (defs[bi]["walls"] as Array)[mini(st, int(blocks[bi][3]) - 1)]
		return _c(STONE_D, BRICK))
	for bi in blocks.size() - 1:
		var bl: Array = blocks[bi]
		var br: Array = blocks[bi + 1]
		var zl: float = (defs[bi] as Dictionary).get("cornice_z", bl[2])
		var zr: float = (defs[bi + 1] as Dictionary).get("cornice_z", br[2])
		if int(bl[3]) != int(br[3]) or absf(zl - zr) < 0.01:
			continue
		var fwd := bi if zl > zr else bi + 1
		var back := bi + 1 if fwd == bi else bi
		var n: int = bl[3]
		_step_joint(k, bl[1], _top_n(n), minf(zl, zr), maxf(zl, zr), Vector3.LEFT if fwd == bi else Vector3.RIGHT,
				(defs[back] as Dictionary).get("band", _c(STONE, DRESSED)), (defs[fwd]["walls"] as Array)[n - 1])


# What a side wall leaves out where the neighbour's roof runs on past its set-back front to the cornice's line (F's middle):
# the wall ends at that cornice's soffit. (Ted, Dec 21: "Building F has brick texture protruding through the roof": the
# walls either side of the recess went on up to the parapet's top, 0.195 m of brick standing on the roof.)
static func _under_roof(nb: Array, o: Dictionary, sg: float) -> Array:
	var cz: float = o.get("cornice_z", nb[2])
	if cz < float(nb[2]) + 0.01:
		return []
	var top := _top_n(int(nb[3]))
	return [[minf(sg * float(nb[2]), sg * cz), top - TOP_BAND, maxf(sg * float(nb[2]), sg * cz), top]]


# A house's front door: a panelled leaf (TownFronts hangs it) in a painted frame, set back in a brick reveal, a stone
# step out to the pavement, a stone head with a keystone over it.
static func _house_door(k: Dictionary, f: Dictionary, info: Dictionary, dx: float, dw: float, rec: float, col: Color, o: Dictionary) -> void:
	var a := dx - dw * 0.5 - 0.06
	var c := dx + dw * 0.5 + 0.06
	var head := DOOR_Y0 + DOOR_H + 0.06
	_fquad_side(k, f, a, 0.0, head, 0.0, -rec, true, col)
	_fquad_side(k, f, c, 0.0, head, 0.0, -rec, false, col)
	# (from the stone head's back on: its underside is the first 2 cm, and the two in one plane flickered)
	_quad(k, "body", _p(f, a, head, -0.02), _p(f, c, head, -0.02), _p(f, c, head, -rec), _p(f, a, head, -rec), col, Vector3.DOWN)
	var pc := _c(o.get("frame", WHITE), PAINT)
	_fbox(k, "body", f, a, a + 0.06, DOOR_Y0, head, -rec - 0.05, -rec + 0.035, pc, [], Vector2(0, 0))
	_fbox(k, "body", f, c - 0.06, c, DOOR_Y0, head, -rec - 0.05, -rec + 0.035, pc, [], Vector2(0, 0))
	_fbox(k, "body", f, a + 0.06, c - 0.06, head - 0.06, head, -rec - 0.05, -rec + 0.035, pc, [], Vector2(1, 0))
	# (a plain dark board behind the leaf: what you bump into, and what shows if the leaf is ever thinner)
	_fquad(k, "body", f, a, DOOR_Y0, c, head, -rec - 0.045, _c(DARK, PLAIN))
	# the step, the threshold, the head
	_fbox(k, "body", f, a - 0.06, c + 0.06, 0.0, DOOR_Y0, -rec - 0.05, 0.19, _c(STONE_D, DRESSED), ["back", "bottom"])
	_fbox(k, "fine", f, a + 0.06, c - 0.06, DOOR_Y0, DOOR_Y0 + 0.012, -rec + 0.02, -rec + 0.06, _c(Color(0.55, 0.42, 0.22), METAL), ["bottom"])
	var stone := _c(STONE, DRESSED)
	_fbox(k, "body", f, a - 0.14, c + 0.14, head, head + 0.22, -0.02, 0.02, stone, ["back"])
	var um := (a + c) * 0.5
	_plate(k, "body", f, [Vector2(um - 0.06, head - 0.02), Vector2(um + 0.06, head - 0.02), Vector2(um + 0.085, head + 0.27), Vector2(um - 0.085, head + 0.27)], 0.0, 0.05, stone)
	info["doors"] = [{"knob": AABB(_p(f, dx + dw * 0.5 - 0.1, DOOR_Y0 + 1.0, -rec) / U, Vector3.ONE * 0.01),
			"door": AABB(_p(f, dx - dw * 0.5, DOOR_Y0, -rec) / U, Vector3(dw, DOOR_H, 0.0) / U), "inset": Vector2.ZERO, "proud": 0.0}]


# The cards in a shop's windows (TownFronts' POSTERS for the KayKit model, same words and colours), moved onto this
# building's glass: KayKit's mesh units are over its own -0.45 m foot; each card kept clear of the frame.
static func _posters_on_glass(info: Dictionary, fr: Dictionary) -> void:
	var TF = load("res://scripts/town_fronts.gd")
	var src: Array = TF.POSTERS.get(str(fr["posters"]), [])
	var out := []
	var gz: float = info.get("shop_glass_z", 2.27)
	var gy: Array = info.get("shop_glass_y", [0.64, 2.02])
	for c: Array in src:
		var x: float = float(c[0]) * 4.5
		var y: float = float(c[1]) * 4.5 - 0.45
		var hh: float = float(c[4]) * 4.5 * 0.5
		y = clampf(y, float(gy[0]) + hh + 0.04, float(gy[1]) - hh - 0.04)
		var e := c.duplicate(true)
		e[0] = x / U
		e[1] = y / U
		e[2] = (gz + 0.006 + 0.0006 * out.size()) / U
		out.append(e)
	info["poster_list"] = out


# ---------------------------------------------------------------- the eight

const A_UP := Color(0.38, 0.47, 0.6)       # the florist's: slate-blue paint over the brick upstairs,
const A_DOWN := Color(0.2, 0.42, 0.35)     # glazed green brick round the shop,
const A_SHOP := Color(0.72, 0.36, 0.2)     # a terracotta shopfront, a teal awning
const A_AWN := Color(0.07, 0.52, 0.52)
const B_DOWN := Color(0.42, 0.46, 0.54)    # blue engineering brick
const B_UP := Color(0.74, 0.36, 0.2)       # orange-red stock brick
const C_RED := Color(0.7, 0.29, 0.22)
const D_DOWN := Color(0.8, 0.62, 0.38)     # buff brick
const D_UP := Color(0.26, 0.52, 0.32)      # green-painted brick
const E_DOWN := Color(0.8, 0.52, 0.3)
const E_UP := Color(0.7, 0.32, 0.24)
const E_SHOP := Color(0.9, 0.87, 0.78)
const E_AWN := Color(0.86, 0.28, 0.2)
const F_LEFT := Color(0.72, 0.3, 0.24)
const F_MID := Color(0.82, 0.66, 0.45)
const F_RIGHT := Color(0.86, 0.6, 0.32)
const G_DOWN := Color(0.34, 0.44, 0.68)    # blue-painted brick round the bookshop
const G_UP := Color(0.76, 0.4, 0.24)
const G_RIGHT := Color(0.22, 0.5, 0.36)
const G_SHOP := Color(0.13, 0.2, 0.38)
const G_AWN := Color(0.2, 0.45, 0.78)
const H_LEFT := Color(0.46, 0.49, 0.56)
const H_RIGHT := Color(0.86, 0.6, 0.3)
const H_AWN := Color(0.9, 0.44, 0.16)


static func _draw(k: Dictionary, info: Dictionary, L: String) -> void:
	match L:
		"A":
			_building(k, info, L, [{"walls": [_c(A_DOWN, PBRICK), _c(A_UP, PBRICK)], "rows": [[], [-1.8, 0.0, 1.8]],
					"lintel": ["", "key"], "bars": [1, 1], "shop": [-2.62, 2.62],
					"front": {"paint": A_SHOP, "bays": [[-0.44, 2.40]], "piers": [[-1.2, -0.44]], "awning": [A_AWN, WHITE], "sign_w": 4.2}}])
		"B":
			_building(k, info, L, [{"walls": [_c(B_DOWN, BRICK), _c(B_UP, BRICK)], "rows": [[-0.9, 0.9, 2.7], [-2.7, -0.9, 0.9, 2.7]],
					"lintel": ["flat", "key"], "bars": [1, 0]}])
		"C":
			_building(k, info, L, [{"walls": [_c(C_RED, BRICK), _c(C_RED, BRICK), _c(C_RED, BRICK)],
					"rows": [[0.0, 1.8], [-1.8, 0.0, 1.8], [-1.8, 0.0, 1.8]], "lintel": ["hood", "key", "flat"], "bars": [1, 1]}])
		"D":
			_building(k, info, L, [{"walls": [_c(D_DOWN, BRICK), _c(D_UP, PBRICK), _c(D_UP, PBRICK)],
					"rows": [[-0.9, 0.9, 2.7], [-2.7, -0.9, 0.9, 2.7], [-2.7, -0.9, 0.9, 2.7]], "lintel": ["flat", "hood", "key"], "bars": [1, 0]}])
		"E":
			var up := [-3.6, -1.8, 0.0, 1.8, 3.6]
			_building(k, info, L, [{"walls": [_c(E_DOWN, BRICK), _c(E_UP, BRICK), _c(E_UP, BRICK)], "rows": [[], up, up],
					"lintel": ["", "flat", "key"], "bars": [1, 1], "shop": [-4.32, 4.32],
					"front": {"paint": E_SHOP, "bays": [[-4.10, -0.6], [0.6, 4.10]], "piers": [], "awning": [E_AWN, WHITE],
							"sign_per_bay": true, "posters": "E"}}])
		"F":
			_building(k, info, L, [
					{"walls": [_c(F_LEFT, BRICK), _c(F_LEFT, BRICK), _c(F_LEFT, BRICK)], "rows": [[-3.6, -1.8], [-3.6, -1.8], [-3.6, -1.8]],
						"lintel": ["key", "key", "hood"], "bars": [1, 0]},
					{"walls": [_c(F_MID, BRICK), _c(F_MID, BRICK), _c(F_MID, BRICK)], "rows": [[], [0.0], [0.0]],
						"lintel": ["", "flat", "flat"], "bars": [0, 1], "cornice_z": 2.70},
					{"walls": [_c(F_RIGHT, BRICK), _c(F_RIGHT, BRICK), _c(F_RIGHT, BRICK)], "rows": [[1.8, 3.6], [1.8, 3.6], [1.8, 3.6]],
						"lintel": ["key", "key", "hood"], "bars": [1, 0]}])
		"G":
			_building(k, info, L, [
					{"walls": [_c(G_DOWN, PBRICK), _c(G_UP, BRICK), _c(G_UP, BRICK)], "rows": [[], [-3.6, -1.8, 0.0], [-3.6, -1.8, 0.0]],
						"lintel": ["", "key", "flat"], "bars": [1, 1], "shop": [-4.32, 0.82],
						"front": {"paint": G_SHOP, "bays": [[-4.10, -1.30]], "piers": [[-1.30, -0.6]], "awning": [G_AWN, WHITE], "sign_w": 4.4, "posters": "G"}},
					{"walls": [_c(G_RIGHT, PBRICK), _c(G_RIGHT, PBRICK), _c(G_RIGHT, PBRICK)], "rows": [[1.8, 3.6], [1.8, 3.6], [1.8, 3.6]],
						"lintel": ["hood", "hood", "key"], "bars": [1, 0]}])
		"H":
			var l := [-3.6, -1.8, 0.0]
			_building(k, info, L, [
					{"walls": [_c(H_LEFT, BRICK), _c(H_LEFT, BRICK), _c(H_LEFT, BRICK), _c(H_LEFT, BRICK)], "rows": [[-3.6, 0.0], l, l, l],
						"lintel": ["key", "flat", "flat", "key"], "bars": [1, 1]},
					{"walls": [_c(H_RIGHT, BRICK), _c(H_RIGHT, BRICK), _c(H_RIGHT, BRICK)], "rows": [[1.8, 3.6], [1.8, 3.6], [1.8, 3.6]],
						"lintel": ["flat", "key", "key"], "bars": [1, 0], "awning": [H_AWN, WHITE]}])


# ---------------------------------------------------------------- facade parts

# A wall face: o its origin, r along it, n out of it (up is up). A point on it: _p(f, u, y, d), d out of the face.
static func _face(o: Vector3, r: Vector3, n: Vector3) -> Dictionary:
	return {"o": o, "r": r, "n": n}


static func _p(f: Dictionary, u: float, y: float, d: float) -> Vector3:
	return (f["o"] as Vector3) + (f["r"] as Vector3) * u + Vector3.UP * y + (f["n"] as Vector3) * d


# A colour with its kind of surface in the alpha.
static func _c(col: Color, kind: float) -> Color:
	return Color(col.r, col.g, col.b, kind)


# A plain wall face u0..u1, y0..y1 with rectangular holes [u0, y0, u1, y1] cut out of it (as few quads as it takes).
# `back`: the face also carries the wall's thickness round its edges (the parapet's top is the cornice's, so not there).
static func _wall(k: Dictionary, f: Dictionary, u0: float, u1: float, y0: float, y1: float, holes: Array, col: Color, _side := false) -> void:
	var us := [u0, u1]
	var ys := [y0, y1]
	for h: Array in holes:
		for v in [h[0], h[2]]:
			if v > u0 and v < u1 and not us.has(v):
				us.append(v)
		for v in [h[1], h[3]]:
			if v > y0 and v < y1 and not ys.has(v):
				ys.append(v)
	us.sort()
	ys.sort()
	for j in ys.size() - 1:
		var run := -1
		for i in us.size():
			var solid := false
			if i < us.size() - 1:
				var cu: float = (us[i] + us[i + 1]) * 0.5
				var cy: float = (ys[j] + ys[j + 1]) * 0.5
				solid = true
				for h: Array in holes:
					if cu > h[0] and cu < h[2] and cy > h[1] and cy < h[3]:
						solid = false
						break
			if solid and run < 0:
				run = i
			elif not solid and run >= 0:
				_fquad(k, "body", f, us[run], ys[j], us[i], ys[j + 1], 0.0, col)
				run = -1


# A flat rectangle on a face at d, facing out.
static func _fquad(k: Dictionary, b: String, f: Dictionary, u0: float, y0: float, u1: float, y1: float, d: float, col: Color, uv := Vector2.ZERO) -> void:
	_quad(k, b, _p(f, u0, y0, d), _p(f, u1, y0, d), _p(f, u1, y1, d), _p(f, u0, y1, d), col, f["n"], uv)


# A box in face terms (u, y, d ranges); `skip`: which of its sides to leave out, in face terms
# ("back" = -n, "bottom", "top", "left" = -r, "right" = +r, "front").
static func _fbox(k: Dictionary, b: String, f: Dictionary, u0: float, u1: float, y0: float, y1: float, d0: float, d1: float, col: Color, skip := [], uv := Vector2.ZERO) -> void:
	var lo := _p(f, u0, y0, d0)
	var hi := _p(f, u1, y1, d1)
	var mn := lo.min(hi)
	var mx := lo.max(hi)
	var r: Vector3 = f["r"]
	var n: Vector3 = f["n"]
	var dirs := {"back": -n, "front": n, "left": -r, "right": r, "bottom": Vector3.DOWN, "top": Vector3.UP}
	var sk := []
	for s in skip:
		sk.append(dirs[s])
	_box(k, b, mn, mx, col, sk, uv)


# An axis-aligned box lo..hi; skip: outward directions of the sides to leave out.
static func _box(k: Dictionary, b: String, lo: Vector3, hi: Vector3, col: Color, skip := [], uv := Vector2.ZERO) -> void:
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			if skip.has(n):
				continue
			var a1 := (ax + 1) % 3
			var a2 := (ax + 2) % 3
			var c := [lo, hi]
			var pts := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var p := Vector3.ZERO
				p[ax] = hi[ax] if sg > 0.0 else lo[ax]
				p[a1] = (c[q[0]] as Vector3)[a1]
				p[a2] = (c[q[1]] as Vector3)[a2]
				pts.append(p)
			var shade := col
			_quad(k, b, pts[0], pts[1], pts[2], pts[3], shade, n, uv)


# A profile (y, d pairs, round the section) swept along a face from u0 to u1, ends capped (unless told not to).
# clip: the ends are only drawn in front of the wall face (a cornice or band ending at a building's side would
# otherwise lie in the side wall's own plane, and flicker). skip_end: 1 leaves the u0 end open, 2 the u1 end (something
# else closes it: _step_joint).
static func _sweep(k: Dictionary, b: String, f: Dictionary, prof: Array, u0: float, u1: float, col: Color, caps := true, uv := Vector2.ZERO, clip := false, skip_end := 0) -> void:
	var m := prof.size()
	var area := 0.0
	for i in m:
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[(i + 1) % m]
		area += a.x * c.y - c.x * a.y
	var ccw := area > 0.0
	for i in m:
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[(i + 1) % m]
		var e := c - a
		if e.length() < 0.00001:
			continue
		var on := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)   # (outward, in y-d)
		var nrm: Vector3 = Vector3.UP * on.x + (f["n"] as Vector3) * on.y
		_quad(k, b, _p(f, u0, a.x, a.y), _p(f, u1, a.x, a.y), _p(f, u1, c.x, c.y), _p(f, u0, c.x, c.y), col, nrm, uv)
	if caps:
		var polys := [PackedVector2Array(prof)]
		if clip:
			polys = Geometry2D.clip_polygons(polys[0], PackedVector2Array([Vector2(-1e3, -10.0), Vector2(1e3, -10.0), Vector2(1e3, 0.0), Vector2(-1e3, 0.0)]))
		for poly: PackedVector2Array in polys:
			var tri := Geometry2D.triangulate_polygon(poly)
			for t in range(0, tri.size(), 3):
				for end in [[u0, -1.0, 1], [u1, 1.0, 2]]:
					if skip_end & int(end[2]):
						continue
					var pa: Vector2 = poly[tri[t]]
					var pb: Vector2 = poly[tri[t + 1]]
					var pc: Vector2 = poly[tri[t + 2]]
					_tri(k, b, _p(f, end[0], pa.x, pa.y), _p(f, end[0], pb.x, pb.y), _p(f, end[0], pc.x, pc.y), col, (f["r"] as Vector3) * float(end[1]), uv)


# An outline (u, y pairs) pushed out of a face from d0 to d1: brackets, keystones, voussoirs.
static func _plate(k: Dictionary, b: String, f: Dictionary, poly: Array, d0: float, d1: float, col: Color, back := false, uv := Vector2.ZERO) -> void:
	var m := poly.size()
	var area := 0.0
	for i in m:
		var a: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % m]
		area += a.x * c.y - c.x * a.y
	var ccw := area > 0.0
	for i in m:
		var a: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % m]
		var e := c - a
		if e.length() < 0.00001:
			continue
		var on := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)
		var nrm: Vector3 = (f["r"] as Vector3) * on.x + Vector3.UP * on.y
		_quad(k, b, _p(f, a.x, a.y, d0), _p(f, c.x, c.y, d0), _p(f, c.x, c.y, d1), _p(f, a.x, a.y, d1), col, nrm, uv)
	var tri := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
	for t in range(0, tri.size(), 3):
		var pa: Vector2 = poly[tri[t]]
		var pb: Vector2 = poly[tri[t + 1]]
		var pc: Vector2 = poly[tri[t + 2]]
		_tri(k, b, _p(f, pa.x, pa.y, d1), _p(f, pb.x, pb.y, d1), _p(f, pc.x, pc.y, d1), col, f["n"], uv)
		if back:
			_tri(k, b, _p(f, pa.x, pa.y, d0), _p(f, pb.x, pb.y, d0), _p(f, pc.x, pc.y, d0), col, -(f["n"] as Vector3), uv)


# A band at a floor: a moulded string course from y0 to y1, out to BAND_OUT at its top (KayKit's grey bands):
# a fillet, an ogee, the corona with a drip under it, its top weathered back to the wall.
static func _band(k: Dictionary, f: Dictionary, u0: float, u1: float, y0: float, y1: float, col: Color) -> void:
	var h := y1 - y0
	var prof := [Vector2(y0, -0.02), Vector2(y0, 0.035), Vector2(y0 + h * 0.12, 0.035), Vector2(y0 + h * 0.14, 0.05),
			Vector2(y0 + h * 0.3, 0.06), Vector2(y0 + h * 0.36, 0.09), Vector2(y0 + h * 0.42, 0.14), Vector2(y0 + h * 0.5, 0.175),
			Vector2(y0 + h * 0.56, 0.2), Vector2(y0 + h * 0.58, BAND_OUT), Vector2(y1 - h * 0.16, BAND_OUT),
			Vector2(y1 - h * 0.12, BAND_OUT - 0.012), Vector2(y1 - 0.004, BAND_OUT - 0.03), Vector2(y1, 0.06), Vector2(y1, -0.02)]
	_sweep(k, "body", f, prof, u0, u1, col, true, Vector2.ZERO, true)
	# the joints between its stones (a hairline sunk into it every 1.1 m or so)
	var n := maxi(1, int(round((u1 - u0) / 1.1)))
	for i in range(1, n):
		var u := lerpf(u0, u1, float(i) / n)
		_fbox(k, "fine", f, u - 0.004, u + 0.004, y0 + h * 0.58, y1 - h * 0.16, BAND_OUT - 0.001, BAND_OUT + 0.0015, col.darkened(0.45), ["back"])


# The cornice under the parapet's top (TOP_BAND tall, out BAND_OUT), the parapet's coping on it. The front one is
# a bracketed cornice over a frieze and corbelled brick; the back's a plain corbel and coping.
static func _cornice(k: Dictionary, f: Dictionary, u0: float, u1: float, top: float, col: Color, front: bool, skip_end := 0) -> void:
	var y0 := top - TOP_BAND
	if front:
		_sweep(k, "body", f, _front_cornice(top), u0, u1, col, true, Vector2.ZERO, true, skip_end)
		# brackets under the corona, scrolled, every 0.55 m or so, and a dentil course between them
		var n := maxi(2, int(round((u1 - u0) / 0.56)))
		for i in n:
			var u := lerpf(u0, u1, (i + 0.5) / n)
			var sc := []
			for p in [[0.0, 0.0], [0.0, 0.205], [0.06, 0.205], [0.075, 0.19], [0.07, 0.15], [0.05, 0.09], [0.035, 0.055],
					[0.032, 0.03], [0.04, 0.012], [0.03, 0.0]]:
				sc.append(Vector2(p[1], y0 + 0.27 - p[0]))   # (u's place is the depth here: drawn in the d-y plane)
			_bracket(k, f, u, 0.06, sc, col)
		var dn := int((u1 - u0) / 0.09)
		for i in dn:
			var u := u0 + (u1 - u0) * (i + 0.5) / dn
			_fbox(k, "fine", f, u - 0.025, u + 0.025, y0 + 0.205, y0 + 0.25, 0.098, 0.128, col, ["back", "top"])
	else:
		var prof := [Vector2(y0, -0.02), Vector2(y0, 0.075), Vector2(y0 + 0.075, 0.075), Vector2(y0 + 0.075, 0.15),
				Vector2(y0 + 0.15, 0.15), Vector2(y0 + 0.15, BAND_OUT), Vector2(top - 0.06, BAND_OUT), Vector2(top, BAND_OUT - 0.04),
				Vector2(top, -0.27), Vector2(top - ROOF_DOWN - 0.02, -0.27)]
		_sweep(k, "body", f, prof, u0, u1, col, true, Vector2.ZERO, true)


# The front cornice's section (y, d): frieze, bed mould, corona with its cymatium; the top slopes back to the coping's
# inner edge.
static func _front_cornice(top: float) -> Array:
	var y0 := top - TOP_BAND
	return [Vector2(y0, -0.02), Vector2(y0, 0.04), Vector2(y0 + 0.012, 0.04), Vector2(y0 + 0.012, 0.03),
			Vector2(y0 + 0.17, 0.03), Vector2(y0 + 0.18, 0.045), Vector2(y0 + 0.2, 0.05), Vector2(y0 + 0.215, 0.07),
			Vector2(y0 + 0.225, 0.07), Vector2(y0 + 0.235, 0.09), Vector2(y0 + 0.25, 0.098), Vector2(y0 + 0.27, 0.1),
			Vector2(y0 + 0.27, 0.205), Vector2(y0 + 0.282, 0.208), Vector2(y0 + 0.34, 0.208), Vector2(y0 + 0.355, 0.218),
			Vector2(y0 + 0.375, BAND_OUT), Vector2(y0 + 0.395, BAND_OUT), Vector2(top - 0.012, BAND_OUT - 0.02),
			Vector2(top, BAND_OUT - 0.05), Vector2(top, -0.27), Vector2(top - ROOF_DOWN - 0.02, -0.27)]


# Where two blocks of one height meet with their fronts apart (G): from the forward block's roof you looked at the back
# of its own side wall (it rises past the roof to the parapet's top, and a block whose neighbour is as tall has no
# parapet on that side) and into the open end of the set-back block's coping (its end cap is only drawn in front of
# its wall, `clip`). One face 1 mm off the joint's plane, toward the forward block's roof, closes both above the roof:
# the set-back cornice's whole end (that end of its sweep is left open, so nothing lies doubled 1 mm apart) and the
# wall round it, in their own colours (Dec 15, test_faces).
static func _step_joint(k: Dictionary, x: float, top: float, z_in: float, z_out: float, toward: Vector3, cap_col: Color, wall_col: Color) -> void:
	var prof := PackedVector2Array(_front_cornice(top))
	var y0 := top - ROOF_DOWN - 0.02   # (on down past the roof deck, as the coping's inner face goes: no crack along it)
	var d1 := z_out - 0.27 - z_in   # (to where the forward block's own coping starts: that end is inside it)
	# the set-back cornice's end (its sweep leaves this end open: skip_end) above the roof, and the wall round it
	var cap := Geometry2D.intersect_polygons(prof, PackedVector2Array([Vector2(y0, -10.0), Vector2(top + 1.0, -10.0), Vector2(top + 1.0, 10.0), Vector2(y0, 10.0)]))
	var wall := Geometry2D.clip_polygons(PackedVector2Array([Vector2(y0, 0.0), Vector2(top, 0.0), Vector2(top, d1), Vector2(y0, d1)]), prof)
	# (a millimetre out from the side wall, which faces the other way in this plane: a ray met that wall's back first)
	x += toward.x * 0.001
	for part in [[cap, cap_col], [wall, wall_col]]:
		for poly: PackedVector2Array in part[0]:
			var tri := Geometry2D.triangulate_polygon(poly)
			for t in range(0, tri.size(), 3):
				var pa: Vector2 = poly[tri[t]]
				var pb: Vector2 = poly[tri[t + 1]]
				var pc: Vector2 = poly[tri[t + 2]]
				_tri(k, "body", Vector3(x, pa.x, z_in + pa.y), Vector3(x, pb.x, z_in + pb.y), Vector3(x, pc.x, z_in + pc.y), part[1], toward)


# One console bracket: its side outline `sc` (depth, height pairs) pushed across the face `wide`.
static func _bracket(k: Dictionary, f: Dictionary, u: float, wide: float, sc: Array, col: Color) -> void:
	var side := _face(_p(f, u - wide * 0.5, 0, 0), f["n"], -(f["r"] as Vector3))   # (looking along -r: its r is the face's n)
	var poly := []
	for p: Vector2 in sc:
		poly.append(Vector2(p.x, p.y))
	_plate(k, "body", side, poly, -wide, 0.0, col, true)


# A window in a wall: the opening u0..u1, y0..y1, brick reveals back to the frame, a stone sill, a head, and a
# box-framed sash window (two sashes, glazing bars, glass). o: {"bars": [across, up] per sash, "paint", "lintel":
# "key" (stone with a keystone), "flat" (gauged brick), "hood" (moulded hood on brackets), "brick": the reveal's colour}.
static func _window(k: Dictionary, f: Dictionary, u0: float, y0: float, u1: float, y1: float, o: Dictionary, info: Dictionary) -> void:
	var col: Color = o["brick"]
	var paint: Color = o.get("paint", WHITE)
	var pc := _c(paint, PAINT)
	var stone := _c(STONE, DRESSED)
	var rv := REVEAL
	# reveals and soffit (the sill covers the bottom)
	_fquad_side(k, f, u0, y0, y1, 0.0, -rv, true, col)
	_fquad_side(k, f, u1, y0, y1, 0.0, -rv, false, col)
	var sf := -0.02 if str(o.get("lintel", "key")) == "key" else 0.0      # (behind a stone lintel: its own underside is the first 2 cm, and the two flickered)
	_quad(k, "body", _p(f, u0, y1, sf), _p(f, u1, y1, sf), _p(f, u1, y1, -rv), _p(f, u0, y1, -rv), col, Vector3.DOWN)
	# the stone sill: weathered top, horns past the opening, a drip groove under its nose
	var sh := 0.13
	var sp := [Vector2(y0 - sh, -rv), Vector2(y0 - sh, 0.075), Vector2(y0 - sh + 0.018, 0.075), Vector2(y0 - sh + 0.018, 0.068),
			Vector2(y0 - sh + 0.026, 0.068), Vector2(y0 - sh + 0.026, 0.075), Vector2(y0 - 0.035, 0.075), Vector2(y0 - 0.012, 0.0),
			Vector2(y0, -0.02), Vector2(y0, -rv)]
	_sweep(k, "body", f, sp, u0 - 0.09, u1 + 0.09, stone)
	# the head
	match str(o.get("lintel", "key")):
		"key":
			_fbox(k, "body", f, u0 - 0.12, u1 + 0.12, y1, y1 + 0.2, -0.02, 0.018, stone, ["back"])
			var um := (u0 + u1) * 0.5
			_plate(k, "body", f, [Vector2(um - 0.05, y1 - 0.03), Vector2(um + 0.05, y1 - 0.03), Vector2(um + 0.075, y1 + 0.24), Vector2(um - 0.075, y1 + 0.24)], 0.0, 0.045, stone)
		"flat":
			var n := 9
			for i in n:
				var a := lerpf(u0 - 0.1, u1 + 0.1, float(i) / n)
				var c := lerpf(u0 - 0.1, u1 + 0.1, float(i + 1) / n)
				var fan := ((a + c) * 0.5 - (u0 + u1) * 0.5) * 0.35
				_plate(k, "body", f, [Vector2(a + 0.004, y1), Vector2(c - 0.004, y1), Vector2(c - 0.004 + fan * 0.6, y1 + 0.24), Vector2(a + 0.004 + fan * 0.6, y1 + 0.24)], -0.01, 0.012, col)
		"hood":
			var hp := [Vector2(y1 + 0.03, -0.01), Vector2(y1 + 0.03, 0.06), Vector2(y1 + 0.06, 0.075), Vector2(y1 + 0.1, 0.1),
					Vector2(y1 + 0.14, 0.1), Vector2(y1 + 0.17, 0.04), Vector2(y1 + 0.17, -0.01)]
			_sweep(k, "body", f, hp, u0 - 0.16, u1 + 0.16, stone)
			for uu in [u0 - 0.1, u1 + 0.1]:
				var sc := [Vector2(0.0, y1 + 0.03), Vector2(0.075, y1 + 0.03), Vector2(0.06, y1 - 0.04), Vector2(0.03, y1 - 0.12), Vector2(0.0, y1 - 0.14)]
				_bracket(k, f, uu, 0.05, sc, stone)
	# the frame: a box frame in the reveal, its timber sill sloping out over the stone one
	var fz := -rv
	var fw := 0.055
	_fbox(k, "fine", f, u0, u0 + fw, y0, y1, fz - 0.1, fz + 0.012, pc, ["back"], Vector2(0, 0))
	_fbox(k, "fine", f, u1 - fw, u1, y0, y1, fz - 0.1, fz + 0.012, pc, ["back"], Vector2(0, 0))
	_fbox(k, "fine", f, u0 + fw, u1 - fw, y1 - fw, y1, fz - 0.1, fz + 0.012, pc, ["back"], Vector2(1, 0))
	_sweep(k, "fine", f, [Vector2(y0, fz - 0.1), Vector2(y0, fz + 0.035), Vector2(y0 + 0.02, fz + 0.035), Vector2(y0 + 0.045, fz - 0.02), Vector2(y0 + 0.045, fz - 0.1)], u0 + fw, u1 - fw, pc, true, Vector2(1, 0))
	# two sashes: the upper outside, the lower behind it; their meeting rails at the middle
	var gx0 := u0 + fw
	var gx1 := u1 - fw
	var gy0 := y0 + 0.045
	var gy1 := y1 - fw
	var mid := (gy0 + gy1) * 0.5 + 0.03
	var bars: Array = o.get("bars", [1, 1])
	var panes := []
	for which in [["upper", mid - 0.02, gy1, fz - 0.01, fz - 0.05], ["lower", gy0, mid + 0.02, fz - 0.055, fz - 0.095]]:
		var sy0: float = which[1]
		var sy1: float = which[2]
		var za: float = which[3]
		var zb2: float = which[4]
		var st := 0.045
		var top_r := 0.04 if which[0] == "upper" else 0.032
		var bot_r := 0.032 if which[0] == "upper" else 0.07
		# (their backs and buried ends aren't drawn: the glass shows a room of its own, nobody sees behind it)
		_fbox(k, "fine", f, gx0, gx0 + st, sy0, sy1, zb2, za, pc, ["back", "left"], Vector2(0, 0))
		_fbox(k, "fine", f, gx1 - st, gx1, sy0, sy1, zb2, za, pc, ["back", "right"], Vector2(0, 0))
		_fbox(k, "fine", f, gx0 + st, gx1 - st, sy1 - top_r, sy1, zb2, za, pc, ["back", "left", "right"], Vector2(1, 0))
		_fbox(k, "fine", f, gx0 + st, gx1 - st, sy0, sy0 + bot_r, zb2, za, pc, ["back", "left", "right"], Vector2(1, 0))
		var ix0 := gx0 + st
		var ix1 := gx1 - st
		var iy0 := sy0 + bot_r
		var iy1 := sy1 - top_r
		var gz := (za + zb2) * 0.5
		# glazing bars, slim and moulded (a narrow face and a deeper back)
		var nb: int = bars[0]
		for i in range(1, nb + 1):
			var bu := lerpf(ix0, ix1, float(i) / (nb + 1))
			_fbox(k, "fine", f, bu - 0.011, bu + 0.011, iy0, iy1, gz - 0.012, za - 0.004, pc, ["back", "top", "bottom"], Vector2(0, 0))
		var nu: int = bars[1] if bars.size() > 1 else 0
		for i in range(1, nu + 1):
			var by := lerpf(iy0, iy1, float(i) / (nu + 1))
			_fbox(k, "fine", f, ix0, ix1, by - 0.011, by + 0.011, gz - 0.012, za - 0.004, pc, ["back", "left", "right"], Vector2(1, 0))
		_glass(k, f, ix0, iy0, ix1, iy1, gz, false)
		panes.append([ix0, iy0, ix1, iy1, gz])
	# (a sash horn under each of the upper sash's stiles)
	for uu in [gx0 + 0.0225, gx1 - 0.0225]:
		_plate(k, "fine", f, [Vector2(uu - 0.02, mid - 0.02), Vector2(uu + 0.02, mid - 0.02), Vector2(uu + 0.012, mid - 0.075), Vector2(uu - 0.012, mid - 0.06)], fz - 0.05, fz - 0.012, pc, true)
	_record_window(info, f, gx0, gy0, gx1, gy1, panes)


# One side of an opening (a reveal): the face at u, from y0 to y1, between depths da and db; `left` side faces +r.
static func _fquad_side(k: Dictionary, f: Dictionary, u: float, y0: float, y1: float, da: float, db: float, left: bool, col: Color, b := "body") -> void:
	var r: Vector3 = f["r"]
	_quad(k, b, _p(f, u, y0, da), _p(f, u, y0, db), _p(f, u, y1, db), _p(f, u, y1, da), col, r if left else -r)


# A pane of glass (its room behind it is the glass shader's): UV across it 0..1, UV2 its size in metres.
static func _glass(k: Dictionary, f: Dictionary, u0: float, y0: float, u1: float, y1: float, d: float, shop: bool) -> void:
	var w := u1 - u0
	var h := y1 - y0
	var col := Color(1, 1, 1, 1.0 if shop else 0.0)
	var a := _p(f, u0, y0, d)
	var b := _p(f, u1, y0, d)
	var c := _p(f, u1, y1, d)
	var e := _p(f, u0, y1, d)
	var bag: Array = _bag(k, "glass")
	var n: Vector3 = f["n"]
	# (three triangles fanned from the middle of the bottom edge, as _quad3: on two, test_faces' rays ran down the
	# diagonal into the hollow building behind and called the pane open. UV is flat across it, so it looks the same.)
	var m := (a + b) * 0.5
	for t in [[a, Vector2(0, 0), e, Vector2(0, 1), m, Vector2(0.5, 0)], [m, Vector2(0.5, 0), e, Vector2(0, 1), c, Vector2(1, 1)],
			[m, Vector2(0.5, 0), c, Vector2(1, 1), b, Vector2(1, 0)]]:
		for i in 3:
			(bag[0] as Array).append(t[i * 2])
			(bag[1] as Array).append(n)
			(bag[2] as Array).append(col)
			(bag[3] as Array).append(t[i * 2 + 1])
			(bag[4] as Array).append(Vector2(w, h))


# What TownWindows and the breakable glass know about a window: [x0, y0, x1, y1, z, [panes]] in mesh units, the
# building's own space (fronts face +z: every window here is on a front). `extra`: glass that belongs to the window's
# room but not to the window itself (a shop's transom lights), kept as a seventh entry [[x0, y0, x1, y1, z]...]: only
# TownWindows' chosen insides read it (the breakable glass and the lit rooms go by the window as before).
static func _record_window(info: Dictionary, f: Dictionary, u0: float, y0: float, u1: float, y1: float, panes: Array, extra := []) -> void:
	if (f["n"] as Vector3) != Vector3.BACK:
		return
	var ps := []
	var zmax := -INF
	for p: Array in panes:
		var a := _p(f, p[0], p[1], p[4]) / U
		var b := _p(f, p[2], p[3], p[4]) / U
		ps.append([minf(a.x, b.x), a.y, maxf(a.x, b.x), b.y, a.z])
		zmax = maxf(zmax, a.z)
	ps.sort_custom(func(p, q): return p[1] < q[1])
	var lo := _p(f, u0, y0, 0) / U
	var hi := _p(f, u1, y1, 0) / U
	if not info.has("windows"):
		info["windows"] = []
	var rec := [minf(lo.x, hi.x), lo.y, maxf(lo.x, hi.x), hi.y, zmax, ps]
	if not extra.is_empty():
		var xs := []
		for p: Array in extra:
			var a := _p(f, p[0], p[1], p[4]) / U
			var b := _p(f, p[2], p[3], p[4]) / U
			xs.append([minf(a.x, b.x), a.y, maxf(a.x, b.x), b.y, a.z])
		rec.append(xs)
	(info["windows"] as Array).append(rec)
	(info["windows"] as Array).sort_custom(func(p, q): return p[1] < q[1] - 0.01 or (absf(p[1] - q[1]) <= 0.01 and p[0] < q[0]))


# The flat roof inside the parapets: felt and chippings, a hatch, vent pipes, a lead flashing up the parapets.
static func _roof(k: Dictionary, x0: float, x1: float, z0: float, z1: float, top: float, pl := true, pr := true, kit := true) -> void:
	var y := top - ROOF_DOWN
	var felt := _c(FELT, ROOF)
	var i0 := x0 + 0.27
	var i1 := x1 - 0.27
	var j0 := z0 + 0.27
	var j1 := z1 - 0.27
	_quad3(k, "body", Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), felt, Vector3.UP)
	# the side parapets (the front and back ones are the cornices'): brick up to a stone coping
	var cop := _c(STONE, DRESSED)
	for side in [[x0, 1.0, pl], [x1, -1.0, pr]]:
		if not side[2]:
			continue
		var xs: float = side[0]
		var sg: float = side[1]
		var inner := xs + sg * 0.27
		_box(k, "body", Vector3(minf(xs, inner), y - 0.02, j0 - 0.001), Vector3(maxf(xs, inner), top - 0.06, j1 + 0.001), _c(STONE_D, PBRICK), [Vector3.DOWN, Vector3(-sg, 0, 0)])
		_box(k, "body", Vector3(minf(xs, inner + sg * 0.03), top - 0.06, z0 + 0.25), Vector3(maxf(xs, inner + sg * 0.03), top, z1 - 0.25), cop, [Vector3(-sg, 0, 0)])   # (its underside too: the inner lip stands 3 cm out)
		# the flashing turned up the parapet's inner face
		_box(k, "body", Vector3(minf(inner, inner + sg * 0.012), y - 0.01, j0), Vector3(maxf(inner, inner + sg * 0.012), y + 0.16, j1), _c(LEAD, ZINC), [Vector3.DOWN])
	# a roof hatch, two vent pipes
	if not kit:
		return
	var hx := lerpf(i0, i1, 0.3)
	var hz := lerpf(j0, j1, 0.62)
	_box(k, "body", Vector3(hx - 0.42, y, hz - 0.42), Vector3(hx + 0.42, y + 0.22, hz + 0.42), _c(STONE_D, RENDER), [Vector3.DOWN])
	_box(k, "body", Vector3(hx - 0.47, y + 0.22, hz - 0.47), Vector3(hx + 0.47, y + 0.3, hz + 0.47), _c(Color(0.35, 0.37, 0.36), METAL), [Vector3.DOWN])
	for v in [[lerpf(i0, i1, 0.8), lerpf(j0, j1, 0.3), 0.55], [lerpf(i0, i1, 0.72), lerpf(j0, j1, 0.36), 0.38]]:
		# (Dec 15, test_faces: the pipe's mouth was open, so you looked through it into its inside's back; it is
		# stopped with a dark disc where the collar starts, and the collar is a closed ring)
		_pipe(k, "fine", Vector3(v[0], y, v[1]), Vector3(v[0], y + float(v[2]), v[1]), 0.05, _c(Color(0.24, 0.25, 0.25), METAL), 10, 2,
				_c(Color(0.06, 0.06, 0.06), METAL))
		_ring(k, "fine", Vector3(v[0], y + float(v[2]), v[1]), 0.05, 0.065, 0.03, _c(Color(0.24, 0.25, 0.25), METAL))


# A round pipe from a to b. ends: 1 closes the a end, 2 the b end, 3 both (in `cap`'s colour if one is given).
static func _pipe(k: Dictionary, b: String, a: Vector3, c: Vector3, r: float, col: Color, n := 10, ends := 0, cap := Color(-1, 0, 0)) -> void:
	var ax := (c - a).normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	var cc := col if cap.r < 0.0 else cap
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var o0 := (u * cos(a0) + v * sin(a0)) * r
		var o1 := (u * cos(a1) + v * sin(a1)) * r
		var om := (u * cos((a0 + a1) * 0.5) + v * sin((a0 + a1) * 0.5))
		_quad(k, b, a + o0, a + o1, c + o1, c + o0, col, om)
		if ends & 1:
			_tri(k, b, a, a + o0, a + o1, cc, -ax)
		if ends & 2:
			_tri(k, b, c, c + o0, c + o1, cc, ax)


# A collar round a pipe at `at`: radius r0 to r1, `h` tall (upright pipes). Closed: outside, top, inside, underneath.
static func _ring(k: Dictionary, b: String, at: Vector3, r0: float, r1: float, h: float, col: Color, n := 10) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dm := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		_quad(k, b, at + d0 * r1, at + d1 * r1, at + d1 * r1 + Vector3.UP * h, at + d0 * r1 + Vector3.UP * h, col, dm)
		_quad(k, b, at + d0 * r0 + Vector3.UP * h, at + d1 * r0 + Vector3.UP * h, at + d1 * r1 + Vector3.UP * h, at + d0 * r1 + Vector3.UP * h, col, Vector3.UP)
		_quad(k, b, at + d0 * r0, at + d1 * r0, at + d1 * r0 + Vector3.UP * h, at + d0 * r0 + Vector3.UP * h, col, -dm)
		_quad(k, b, at + d0 * r0, at + d1 * r0, at + d1 * r1, at + d0 * r1, col, Vector3.DOWN)


# A cast-iron downpipe down a face at u, from the top (a hopper head under the cornice) to a shoe at the foot.
static func _downpipe(k: Dictionary, f: Dictionary, u: float, y1: float) -> void:
	var col := _c(Color(0.16, 0.17, 0.17), METAL)
	var d := 0.085
	_pipe(k, "fine", _p(f, u, 0.12, d), _p(f, u, y1 - 0.3, d), 0.045, col)
	_fbox(k, "fine", f, u - 0.13, u + 0.13, y1 - 0.3, y1 - 0.02, 0.02, 0.2, col, ["back"])
	_fbox(k, "fine", f, u - 0.15, u + 0.15, y1 - 0.06, y1 - 0.02, 0.0, 0.22, col, ["back"])
	_fbox(k, "fine", f, u - 0.05, u + 0.05, 0.0, 0.12, d - 0.05, d + 0.1, col, ["back", "bottom"])
	for y in range(1, int((y1 - 0.4) / 1.8) + 1):
		_fbox(k, "fine", f, u - 0.06, u + 0.06, y * 1.8, y * 1.8 + 0.05, 0.0, d + 0.05, col, ["back"])


# ---------------------------------------------------------------- the shopfront

# A timber shopfront in the ground floor's opening u0..u1 (up to the band): pilasters with consoles at the ends,
# a fascia with its cornice, the entrance lobby with the door set back, display windows over panelled stallrisers
# with transom lights, a canvas awning. o: {"paint", "door_x", "bays": [[u0, u1]...] (display windows), "piers":
# [[u0, u1]...] (panelled piers between), "awning": [colour, colour], "brick", "sign_w"}.
static func _shopfront(k: Dictionary, f: Dictionary, u0: float, u1: float, info: Dictionary, o: Dictionary) -> void:
	var paint: Color = o["paint"]
	var pc := _c(paint, PAINT)
	var dark := _c(paint.darkened(0.25), PAINT)
	var dx: float = o["door_x"]
	var dw := DOOR_W
	var lob := 0.262                 # the lobby: the door this far back from the shopfront
	var head := DOOR_Y0 + DOOR_H     # the door's top
	var fy0 := 2.36                  # the fascia (under the awning's valance)
	var fy1 := 2.72
	var face_d := -0.03              # the shopfront's face, a little behind the brick
	# the opening's soffit and reveals back to the shopfront
	_quad(k, "body", _p(f, u0, BAND_Y0, 0.0), _p(f, u1, BAND_Y0, 0.0), _p(f, u1, BAND_Y0, face_d), _p(f, u0, BAND_Y0, face_d), o["brick"], Vector3.DOWN)
	_fquad_side(k, f, u0, 0.0, BAND_Y0, 0.0, face_d, true, o["brick"])
	_fquad_side(k, f, u1, 0.0, BAND_Y0, 0.0, face_d, false, o["brick"])
	# the backing board over everything (it's what shows between the parts, and it keeps the inside out of sight)
	_fquad(k, "body", f, u0, fy0, u1, BAND_Y0, face_d, dark)
	# fascia: a board in a moulded frame, a cornice over it with a lead top
	_fbox(k, "body", f, u0 + 0.2, u1 - 0.2, fy0, fy1, face_d, face_d + 0.05, pc, ["back"], Vector2(1, 0))
	_sweep(k, "body", f, [Vector2(fy0 - 0.06, face_d), Vector2(fy0 - 0.06, face_d + 0.07), Vector2(fy0 - 0.03, face_d + 0.085),
			Vector2(fy0, face_d + 0.07), Vector2(fy0, face_d)], u0 + 0.16, u1 - 0.16, pc, true, Vector2(1, 0))
	for e in [[fy0, fy0 + 0.025], [fy1 - 0.025, fy1]]:
		_fbox(k, "fine", f, u0 + 0.2, u1 - 0.2, e[0], e[1], face_d + 0.05, face_d + 0.062, pc.lightened(0.05), ["back"], Vector2(1, 0))
	var cp := [Vector2(fy1, face_d), Vector2(fy1, face_d + 0.07), Vector2(fy1 + 0.03, face_d + 0.09), Vector2(fy1 + 0.06, face_d + 0.13),
			Vector2(fy1 + 0.085, face_d + 0.16), Vector2(fy1 + 0.11, face_d + 0.16), Vector2(fy1 + 0.13, face_d)]
	_sweep(k, "body", f, cp, u0 - 0.02, u1 + 0.02, pc, true, Vector2(1, 0))
	_sweep(k, "body", f, [Vector2(fy1 + 0.11, face_d + 0.17), Vector2(fy1 + 0.13, face_d + 0.17), Vector2(fy1 + 0.16, face_d - 0.002), Vector2(fy1 + 0.11, face_d - 0.002)], u0 - 0.03, u1 + 0.03, _c(LEAD, ZINC))
	# pilasters at the ends: a plinth block, the shaft with a sunk panel, a console under the cornice
	for pu in [u0, u1 - 0.22]:
		var a: float = pu
		var c: float = pu + 0.22
		_fbox(k, "body", f, a, c, 0.0, 0.34, face_d, 0.06, dark, ["back"])
		_fbox(k, "body", f, a + 0.015, c - 0.015, 0.34, fy0 - 0.06, face_d, 0.045, pc, ["back"], Vector2(0, 0))
		_fbox(k, "fine", f, a + 0.05, c - 0.05, 0.45, fy0 - 0.2, 0.045, 0.05, pc.darkened(0.12), ["back"], Vector2(0, 0))
		var sc := [Vector2(0.0, fy1 + 0.1), Vector2(0.13, fy1 + 0.1), Vector2(0.13, fy1 + 0.02), Vector2(0.1, fy0 + 0.1),
				Vector2(0.07, fy0 - 0.02), Vector2(0.06, fy0 - 0.12), Vector2(0.0, fy0 - 0.14)]
		var dd := []
		for p: Vector2 in sc:
			dd.append(Vector2(p.x + face_d, p.y))
		_bracket(k, f, (a + c) * 0.5, 0.18, dd, pc)
	# the lobby: tiled floor, panelled sides, the door at its back (TownFronts hangs the leaf), a light over it
	var l0 := dx - dw * 0.5
	var l1 := dx + dw * 0.5
	var lz := face_d - lob + 0.03   # (the door's face)
	_quad(k, "body", _p(f, l0, DOOR_Y0, lz), _p(f, l1, DOOR_Y0, lz), _p(f, l1, DOOR_Y0, face_d + 0.04), _p(f, l0, DOOR_Y0, face_d + 0.04), _c(Color(0.82, 0.8, 0.74), TILES), Vector3.UP)
	_fbox(k, "body", f, l0 - 0.06, l1 + 0.06, 0.0, DOOR_Y0, face_d + 0.04, 0.19, _c(STONE_D, DRESSED), ["bottom"])
	# (Dec 15, test_faces: the step's back stood open into the hollow under the lobby floor; that is closed now, a
	# riser under the door and the floor's two sides down to the ground)
	_quad(k, "body", _p(f, l0, 0.0, lz), _p(f, l1, 0.0, lz), _p(f, l1, DOOR_Y0, lz), _p(f, l0, DOOR_Y0, lz), _c(STONE_D, DRESSED), -(f["n"] as Vector3))
	_quad(k, "body", _p(f, l0, 0.0, lz), _p(f, l0, 0.0, face_d + 0.04), _p(f, l0, DOOR_Y0, face_d + 0.04), _p(f, l0, DOOR_Y0, lz), _c(STONE_D, DRESSED), -(f["r"] as Vector3))
	_quad(k, "body", _p(f, l1, 0.0, lz), _p(f, l1, 0.0, face_d + 0.04), _p(f, l1, DOOR_Y0, face_d + 0.04), _p(f, l1, DOOR_Y0, lz), _c(STONE_D, DRESSED), f["r"])
	for side in [[l0, true], [l1, false]]:
		# (from the frame's back on: the frame's own cheek stands in this plane before it, and the two flickered)
		_fquad_side(k, f, side[0], DOOR_Y0, head, face_d, lz, side[1], dark)
		var su: float = side[0]
		var sg := 1.0 if side[1] else -1.0
		_fbox(k, "fine", f, minf(su, su + sg * 0.012), maxf(su, su + sg * 0.012), DOOR_Y0 + 0.12, DOOR_Y0 + 0.8, lz + 0.04, face_d, pc, [], Vector2(0, 0))
	_quad(k, "body", _p(f, l0, head, face_d), _p(f, l1, head, face_d), _p(f, l1, head, lz), _p(f, l0, head, lz), dark, Vector3.DOWN)
	# behind the leaf (it stands in front of this, shut; this is what stops you walking in)
	_fquad(k, "body", f, l0, DOOR_Y0, l1, head, lz - 0.045, _c(DARK, PLAIN))
	# the door frame's face round the lobby mouth, and a fanlight over it
	_fbox(k, "body", f, l0 - 0.08, l0, 0.0, fy0, face_d, face_d + 0.05, pc, ["back"], Vector2(0, 0))
	_fbox(k, "body", f, l1, l1 + 0.08, 0.0, fy0, face_d, face_d + 0.05, pc, ["back"], Vector2(0, 0))
	# (the door head up to the fascia: one moulded rail)
	_fbox(k, "body", f, l0, l1, head, fy0, face_d, face_d + 0.05, pc, ["back"], Vector2(1, 0))
	_fbox(k, "fine", f, l0, l1, head + 0.02, head + 0.04, face_d + 0.05, face_d + 0.062, pc.darkened(0.08), ["back"], Vector2(1, 0))
	# piers between bays: panelled
	for pr: Array in o.get("piers", []):
		_fbox(k, "body", f, pr[0], pr[1], 0.0, fy0, face_d, face_d + 0.035, pc, ["back"], Vector2(0, 0))
		for e in [[0.12, 0.62], [0.74, fy0 - 0.12]]:
			_panel(k, f, pr[0] + 0.07, e[0], pr[1] - 0.07, e[1], face_d + 0.035, pc)
	# display windows: stallriser, sill, plate glass in two or three lights, transom lights
	var signs := []
	var cards := []
	for bay: Array in o.get("bays", []):
		var b0: float = bay[0]
		var b1: float = bay[1]
		var ry := 0.56
		_fbox(k, "body", f, b0, b1, 0.0, ry, face_d, face_d + 0.03, pc, ["back"], Vector2(1, 0))
		_fbox(k, "body", f, b0, b1, 0.0, 0.1, face_d + 0.03, face_d + 0.05, dark, ["back"], Vector2(1, 0))
		var pn := maxi(1, int(round((b1 - b0) / 0.8)))
		for i in pn:
			_panel(k, f, lerpf(b0 + 0.06, b1 - 0.06, float(i) / pn) + (0.0 if i == 0 else 0.03), 0.16, lerpf(b0 + 0.06, b1 - 0.06, float(i + 1) / pn) - (0.0 if i == pn - 1 else 0.03), ry - 0.07, face_d + 0.03, pc)
		_sweep(k, "body", f, [Vector2(ry, face_d - 0.1), Vector2(ry, face_d + 0.09), Vector2(ry + 0.03, face_d + 0.09), Vector2(ry + 0.075, face_d - 0.02), Vector2(ry + 0.075, face_d - 0.1)], b0, b1, pc, true, Vector2(1, 0))
		var gy0 := ry + 0.075
		var ty := 2.02    # the transom
		var gz := face_d - 0.06
		# frame members
		_fbox(k, "body", f, b0, b0 + 0.07, gy0, fy0, face_d - 0.1, face_d + 0.035, pc, ["back"], Vector2(0, 0))
		_fbox(k, "body", f, b1 - 0.07, b1, gy0, fy0, face_d - 0.1, face_d + 0.035, pc, ["back"], Vector2(0, 0))
		_fbox(k, "body", f, b0 + 0.07, b1 - 0.07, ty, ty + 0.07, face_d - 0.1, face_d + 0.04, pc, ["back"], Vector2(1, 0))
		_fbox(k, "body", f, b0 + 0.07, b1 - 0.07, fy0 - 0.06, fy0, face_d - 0.1, face_d + 0.035, pc, ["back"], Vector2(1, 0))
		var lights := maxi(2, int(round((b1 - b0) / 1.0)))
		var glass_panes := []
		var transoms := []
		for i in lights:
			var a := lerpf(b0 + 0.07, b1 - 0.07, float(i) / lights)
			var c := lerpf(b0 + 0.07, b1 - 0.07, float(i + 1) / lights)
			if i > 0:
				_fbox(k, "body", f, a - 0.025, a + 0.025, gy0, ty, gz - 0.03, face_d + 0.02, pc, [], Vector2(0, 0))
			_glass(k, f, a + (0.025 if i > 0 else 0.0), gy0, c - (0.025 if i < lights - 1 else 0.0), ty, gz, true)
			glass_panes.append([a + (0.025 if i > 0 else 0.0), gy0, c - (0.025 if i < lights - 1 else 0.0), ty, gz])
			# the transom light over it, in small leaded squares
			var ta := a + (0.025 if i > 0 else 0.0)
			var tc := c - (0.025 if i < lights - 1 else 0.0)
			_glass(k, f, ta, ty + 0.07, tc, fy0 - 0.06, gz, true)
			transoms.append([ta, ty + 0.07, tc, fy0 - 0.06, gz])
			if i > 0:
				_fbox(k, "body", f, a - 0.025, a + 0.025, ty + 0.07, fy0 - 0.06, gz - 0.03, face_d + 0.02, pc, [], Vector2(0, 0))
			var tn := maxi(2, int(round((tc - ta) / 0.16)))
			for j in range(1, tn):
				var tu := lerpf(ta, tc, float(j) / tn)
				_fbox(k, "fine", f, tu - 0.006, tu + 0.006, ty + 0.07, fy0 - 0.06, gz + 0.001, gz + 0.012, _c(Color(0.2, 0.2, 0.2), METAL), [], Vector2(0, 0))
			_fbox(k, "fine", f, ta, tc, (ty + fy0) * 0.5 - 0.002, (ty + fy0) * 0.5 + 0.01, gz + 0.001, gz + 0.012, _c(Color(0.2, 0.2, 0.2), METAL), [], Vector2(1, 0))
		# the window as TownWindows knows it: the glass below the transom
		var win_panes := []
		var wx0 := INF
		var wx1 := -INF
		for gp: Array in glass_panes:
			win_panes.append(gp)
			wx0 = minf(wx0, gp[0])
			wx1 = maxf(wx1, gp[2])
		# (and the transom lights over it, which only a chosen inside draws over: the same room seen higher up. Without
		# them the old glass room showed through the top of every shop window: RL, Dec 16)
		_record_window(info, f, wx0, gy0, wx1, ty, [[wx0, gy0, wx1, ty, gz]], transoms)
		# lettering goes on the fascia over this bay (TownFronts: [centre x, centre y, z, width, capital height, arch], mesh units)
		signs.append([(b0 + b1) * 0.5, (fy0 + fy1) * 0.5, f["o"].z + face_d + 0.05])
	# the awning: a canvas blind from under the band out over the street, scalloped valance, iron arms
	if o.has("awning"):
		_awning(k, f, u0 - 0.02, u1 + 0.02, o["awning"])
	# lettering spots: the shop's name across the fascia (one, or one per bay where TownFronts expects two)
	var mid := (u0 + u1) * 0.5
	var sw: float = o.get("sign_w", (u1 - u0) - 0.6)
	var sz := (float(f["o"].z) + face_d + 0.05) / U
	if o.get("sign_per_bay", false):
		info["signs"] = []
		for bay: Array in o["bays"]:
			(info["signs"] as Array).append([(bay[0] + bay[1]) * 0.5 / U, (fy0 + fy1) * 0.5 / U, sz, (bay[1] - bay[0] - 0.3) / U, 0.2 / U, 0.0])
	else:
		info["signs"] = [[mid / U, (fy0 + fy1) * 0.5 / U, sz, sw / U, 0.21 / U, 0.0]]
	info["shop_glass_z"] = float(f["o"].z) + face_d - 0.06
	info["shop_glass_y"] = [0.635, 2.02]
	info["doors"] = [{"knob": AABB(_p(f, l1 - 0.1, DOOR_Y0 + 1.0, lz) / U, Vector3.ONE * 0.01),
			"door": AABB(_p(f, l0, DOOR_Y0, lz) / U, Vector3(dw, DOOR_H, 0.0) / U), "inset": Vector2.ZERO, "proud": 0.03 / U}]
	info["lobby"] = [l0, l1]


# A raised and fielded panel on a face at d (stallrisers, piers).
static func _panel(k: Dictionary, f: Dictionary, u0: float, y0: float, u1: float, y1: float, d: float, col: Color) -> void:
	var m := 0.035
	_fbox(k, "fine", f, u0, u1, y0, y0 + 0.012, d, d + 0.012, col.darkened(0.08), ["back"], Vector2(1, 0))
	_fbox(k, "fine", f, u0, u1, y1 - 0.012, y1, d, d + 0.012, col.darkened(0.08), ["back"], Vector2(1, 0))
	_fbox(k, "fine", f, u0, u0 + 0.012, y0 + 0.012, y1 - 0.012, d, d + 0.012, col.darkened(0.08), ["back"], Vector2(0, 0))
	_fbox(k, "fine", f, u1 - 0.012, u1, y0 + 0.012, y1 - 0.012, d, d + 0.012, col.darkened(0.08), ["back"], Vector2(0, 0))
	# the field: bevels up to a flat middle
	var a0 := _p(f, u0 + 0.012, y0 + 0.012, d)
	var a1 := _p(f, u1 - 0.012, y0 + 0.012, d)
	var a2 := _p(f, u1 - 0.012, y1 - 0.012, d)
	var a3 := _p(f, u0 + 0.012, y1 - 0.012, d)
	var b0 := _p(f, u0 + m, y0 + m, d + 0.014)
	var b1 := _p(f, u1 - m, y0 + m, d + 0.014)
	var b2 := _p(f, u1 - m, y1 - m, d + 0.014)
	var b3 := _p(f, u0 + m, y1 - m, d + 0.014)
	var n: Vector3 = f["n"]
	var r: Vector3 = f["r"]
	_quad(k, "fine", a0, a1, b1, b0, col, (n - Vector3.UP).normalized())
	_quad(k, "fine", a1, a2, b2, b1, col, (n + r).normalized())
	_quad(k, "fine", a2, a3, b3, b2, col, (n + Vector3.UP).normalized())
	_quad(k, "fine", a3, a0, b0, b3, col, (n - r).normalized())
	_quad(k, "fine", b0, b1, b2, b3, col, n)


# A canvas awning over u0..u1: from the wall under the band (y 3.37) down and out to 0.9 m, a 0.23 m valance
# with a scalloped edge, the stripes running down it, iron arms under it and a roller box at the wall.
static func _awning(k: Dictionary, f: Dictionary, u0: float, u1: float, cols: Array) -> void:
	var y_wall := BAND_Y0 - 0.01
	var y_edge := 3.05
	var out := 0.9
	var drop := 0.16
	var stripes := maxi(4, int(round((u1 - u0) / 0.3)))
	var sag := 0.02
	for i in stripes:
		var a := lerpf(u0, u1, float(i) / stripes)
		var c := lerpf(u0, u1, float(i + 1) / stripes)
		var col := _c(cols[i % 2], CANVAS)
		# the slope, in four strips with a little sag between the arms
		var rows := 4
		for j in rows:
			var t0 := float(j) / rows
			var t1 := float(j + 1) / rows
			var y0 := lerpf(y_wall, y_edge, t0) - sin(t0 * PI) * sag
			var y1 := lerpf(y_wall, y_edge, t1) - sin(t1 * PI) * sag
			var d0 := 0.06 + (out - 0.06) * t0
			var d1 := 0.06 + (out - 0.06) * t1
			var nrm := Vector3.UP * (d1 - d0) + (f["n"] as Vector3) * (y0 - y1)
			_quad(k, "body", _p(f, a, y0, d0), _p(f, c, y0, d0), _p(f, c, y1, d1), _p(f, a, y1, d1), col, nrm.normalized())
			_quad(k, "body", _p(f, a, y0 - 0.004, d0), _p(f, a, y1 - 0.004, d1), _p(f, c, y1 - 0.004, d1), _p(f, c, y0 - 0.004, d0), _c((cols[i % 2] as Color).darkened(0.25), CANVAS), -nrm.normalized())
		# the valance: straight top, two scallops a stripe
		var poly := [Vector2(a, y_edge), Vector2(c, y_edge)]
		var sc := 6
		for q in range(sc, -1, -1):
			var t := float(q) / sc
			var uu := lerpf(a, c, t)
			var dip := absf(sin(t * TAU)) * 0.055
			poly.append(Vector2(uu, y_edge - drop + 0.055 - dip))
		var vf := _face(_p(f, 0, 0, out), f["r"], f["n"])
		_plate(k, "body", vf, poly, -0.004, 0.0, col, true)
	# the roller box against the wall, the arms (iron, jointed at the elbow)
	_fbox(k, "body", f, u0, u1, y_wall - 0.02, y_wall + 0.09, 0.0, 0.11, _c(Color(0.28, 0.3, 0.3), METAL), ["back"])
	for uu in [u0 + 0.06, u1 - 0.06]:
		_pipe(k, "fine", _p(f, uu, 2.96, 0.02), _p(f, uu, y_edge - 0.03, out - 0.02), 0.014, _c(IRON, METAL), 6)
		_fbox(k, "fine", f, uu - 0.035, uu + 0.035, 2.9, 3.0, 0.0, 0.025, _c(IRON, METAL), ["back"])
	_pipe(k, "fine", _p(f, u0, y_edge - 0.015, out - 0.02), _p(f, u1, y_edge - 0.015, out - 0.02), 0.016, _c(IRON, METAL), 8, 3)


# ---------------------------------------------------------------- the mesh kit

static func _kit() -> Dictionary:
	return {}


# A bucket's arrays: verts, normals, colours, uv, uv2.
static func _bag(k: Dictionary, b: String) -> Array:
	if not k.has(b):
		k[b] = [[], [], [], [], []]   # (plain Arrays: a Packed one taken out of an Array is a copy)
	return k[b]


# A triangle facing `n` (Godot's front faces wind clockwise seen from the front).
static func _tri(k: Dictionary, b: String, a: Vector3, c: Vector3, e: Vector3, col: Color, n: Vector3, uv := Vector2.ZERO) -> void:
	var fn := (c - a).cross(e - a)
	if fn.length_squared() < 1e-14:
		return
	if fn.dot(n) > 0.0:
		var t := c
		c = e
		e = t
	var nn := n.normalized() if n.length_squared() > 0.0 else -fn.normalized()
	var bag := _bag(k, b)
	for p in [a, c, e]:
		(bag[0] as Array).append(p)
		(bag[1] as Array).append(nn)
		(bag[2] as Array).append(col)
		(bag[3] as Array).append(uv)
		(bag[4] as Array).append(Vector2.ZERO)


static func _quad(k: Dictionary, b: String, a: Vector3, c: Vector3, d: Vector3, e: Vector3, col: Color, n: Vector3, uv := Vector2.ZERO) -> void:
	_tri(k, b, a, c, d, col, n, uv)
	_tri(k, b, a, d, e, col, n, uv)


# The same flat quad in three triangles, fanned from the middle of its first side (a lone sheet with nothing behind
# it, like the roof deck: tests/test_faces.gd's rays aim at its middle and halfway to its corners, which on a
# two-triangle quad all lie on the diagonal, where a ray slips between the triangles and reports the sheet open).
static func _quad3(k: Dictionary, b: String, a: Vector3, c: Vector3, d: Vector3, e: Vector3, col: Color, n: Vector3, uv := Vector2.ZERO) -> void:
	var m := (a + c) * 0.5
	_tri(k, b, a, m, e, col, n, uv)
	_tri(k, b, m, d, e, col, n, uv)
	_tri(k, b, m, c, d, col, n, uv)


# The buckets as meshes, in mesh units: [[bucket, ArrayMesh]...]
static func _commit(k: Dictionary) -> Array:
	var out := []
	for b in ["body", "fine", "glass", "unit", "unit_fine", "unit_fan"]:
		if not k.has(b):
			continue
		var bag: Array = k[b]
		var vs: Array = bag[0]
		var scaled := PackedVector3Array()
		scaled.resize(vs.size())
		for i in vs.size():
			scaled[i] = vs[i] / U
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = scaled
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(bag[1])
		arr[Mesh.ARRAY_COLOR] = PackedColorArray(bag[2])
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array(bag[3])
		arr[Mesh.ARRAY_TEX_UV2] = PackedVector2Array(bag[4])
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.append([b, am])
	return out


# ---------------------------------------------------------------- materials

static var _mats := {}   # (materials by bucket, and their two Shaders under "@solid" / "@glass")


static func _mat(b: String, clean := false) -> Material:
	if b.begins_with("unit"):
		return Units.material(b, clean)
	var glass := b == "glass"
	var key := ("glass" if glass else "body") + ("|clean" if clean and not glass else "")
	if _mats.has(key):
		return _mats[key]
	# (one Shader each for the solid parts and the glass; the clean look is the same shader with `clean` set)
	var sk := "@glass" if glass else "@solid"
	if not _mats.has(sk):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(GLASS_SHADER if glass else SHADER)
		_mats[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _mats[sk]
	if not glass:
		m.set_shader_parameter("clean", 1.0 if clean else 0.0)
	_mats[key] = m
	return m


# The town glass themed for the Heavenly (1) or Hellish (2) town buildings (holy_houses/town_*.gd; note #25).
static func glass_theme(theme: int) -> Material:
	var key := "glass@%d" % theme
	if not _mats.has(key):
		var m := (_mat("glass") as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("theme", theme)
		_mats[key] = m
	return _mats[key]


# For fx_warmup: every material the town buildings draw with.
static func materials() -> Array:
	return [_mat("body"), _mat("glass"), _mat("body", true)]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;

// Everything solid on a town building (town_buildings.gd). COLOR: the colour as seen; its alpha the kind of surface
// (tenths): 1 brick, 0.9 painted brick, 0.8 dressed stone, 0.7 render, 0.6 painted timber, 0.5 painted iron, 0.4 roof
// felt, 0.3 canvas, 0.2 lead, 0.1 mosaic tiles, 0 plain. UV.x: 1 if timber's grain runs across (rails), 0 up (stiles).
// Detail is drawn in metres in the building's own space (the MeshInstance is scaled to metres: stretched buildings
// keep true-sized bricks).
uniform float clean = 0.0;   // the Clean look: no cracks, peeling, soot or stains
varying vec3 lp;
varying vec3 ln;
varying flat float seed;
""" + G.LIB + """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float sn(vec2 p) { return vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p) * 0.65 + vn(p * 2.3 + 11.0) * 0.35; }
float fb(vec2 p) { return sn(p) * 0.55 + sn(p * 2.7 + 3.0) * 0.3 + sn(p * 7.1 + 9.0) * 0.15; }

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL;
	vec3 o = floor(MODEL_MATRIX[3].xyz * 2.0 + 0.5);
	seed = fract(dot(o, vec3(0.1371, 0.2713, 0.1937)) + fract(o.x * 0.0618 + o.z * 0.0377)) * 10.0;
}

void fragment() {
	vec3 col = COLOR.rgb;
	int mode = int(COLOR.a * 10.0 + 0.5);
	vec3 an = abs(ln);
	bool top = an.y > 0.7;
	vec2 q = top ? lp.xz : vec2(an.x > an.z + 0.002 ? lp.z * sign(ln.x) : -lp.x * sign(ln.z), lp.y);
	q.x = -q.x;   // (u runs to the right, seen from outside)
	float px = max(length(dFdx(lp)), length(dFdy(lp)));
	float fk = 1.0 - smoothstep(0.0015, 0.006, px);       // fine relief, only where it still shows
	float near = 1.0 - smoothstep(0.012, 0.05, px);
	float dirty = 1.0 - clean;
	float height = 0.0;
	float rough = 0.85;
	float spec = 0.35;
	float metal = 0.0;
	float cav = 0.0;                            // 1 down in a joint
	float n1 = sn(q * 1.3 + seed);
	float big = fb(q * 0.35 + seed * 3.0);

	if (mode >= 9) {
		// ---------------- brick: common bond (a header course every sixth), real sizes, each brick its own firing
		bool painted = mode == 9;
		vec2 bs = vec2(0.2125, 0.0675);        // brick and a 10 mm joint
		float row = floor((q.y + 0.004) / bs.y);
		float head = step(5.5, mod(row, 6.0));
		float bw = mix(bs.x, bs.x * 0.5, head);
		float ux = q.x / bw + 0.5 * mod(row, 2.0) + (head > 0.5 ? 0.25 : 0.0);
		vec2 id = vec2(floor(ux), row);
		vec2 fr = vec2(fract(ux), fract((q.y + 0.004) / bs.y));
		vec2 cr = vec2(min(fr.x, 1.0 - fr.x) * bw, min(fr.y, 1.0 - fr.y) * bs.y);
		float wob = (vn(q * 31.0) - 0.5) * 0.003;
		float d = min(cr.x, cr.y) + wob;
		float joint = 1.0 - smoothstep(0.0035, 0.0055 + px * 0.6, d);
		joint *= 1.0 - smoothstep(0.03, 0.06, px);           // (far off, the joints melt into the wall's tone)
		float r1 = h21(id + 3.7);
		float r2 = h21(id * 1.7 + 11.0);
		float grit = vn(q * 90.0);
		vec3 brick;
		if (painted) {
			// old paint over brick: a little of each brick's own tone comes through, chips and flaking down to the clay
			brick = col * (0.92 + 0.12 * r1) * (0.94 + 0.08 * n1);
			brick *= 1.0 + (grit - 0.5) * 0.08 * fk;
			float peel = smoothstep(0.71, 0.75, fb(q * 0.7 + 50.0 + seed)) * smoothstep(0.35, 0.6, vn(q * 7.0)) * dirty;
			float chip = step(0.975, fract(r2 * 13.0 + r1)) * smoothstep(0.4, 0.6, vn(q * 14.0 + r1 * 9.0)) * dirty;
			float bare = max(peel, chip * 0.8) * (1.0 - joint);
			vec3 clay = vec3(0.52, 0.22, 0.14) * (0.75 + 0.5 * r1);
			brick = mix(brick, clay, bare);
			height -= bare * 0.0015;
		} else {
			brick = col * (0.78 + 0.34 * r1);
			brick *= mix(vec3(1.0), vec3(0.7, 0.62, 0.6), step(0.9, r2));          // a dark, overburnt one
			brick *= mix(vec3(1.0), vec3(1.12, 1.04, 0.9), step(r2, 0.08));        // a pale one
			brick *= mix(vec3(1.0), vec3(0.78, 0.72, 0.74), head * step(0.5, r1)); // dark headers
			brick *= 0.92 + 0.16 * vn(q * vec2(24.0, 60.0) + id * 7.0) * fk + (grit - 0.5) * 0.12 * fk;
		}
		// a chipped arris here and there
		float cut = 0.022 * step(0.8, fract(r1 * 9.7 + (fr.x > 0.5 ? 0.5 : 0.0) + (fr.y > 0.5 ? 0.27 : 0.0))) - cr.x - cr.y + (grit - 0.5) * 0.01;
		float nick = smoothstep(0.0, 0.003 + px, cut) * (1.0 - joint);
		vec3 mortar = painted ? col * 0.66 * (0.85 + 0.2 * grit) : mix(vec3(0.62, 0.6, 0.55), col, 0.12) * (0.75 + 0.35 * grit);
		col = mix(brick * (1.0 - 0.25 * nick), mortar, joint * (painted ? 0.85 : 0.92));
		height += (1.0 - joint) * 0.006 + grit * 0.0008 * fk - nick * 0.004;
		cav = joint * 0.8;
		rough = painted ? 0.72 : 0.9;
		// stepped cracks along the joints, in a few places on a few buildings
		float zone = smoothstep(0.62, 0.72, fb(q * 0.22 + seed * 7.1)) * dirty * step(0.35, fract(seed * 7.13));
		if (zone > 0.01 && px < 0.05) {
			float line = (q.x - q.y * (0.9 + 0.4 * h21(vec2(floor(q.y * 0.4), seed)))) * 0.8;
			float lane = abs(fract(line * 0.5 + seed) - 0.5);
			float onl = 1.0 - smoothstep(0.03, 0.06, lane);
			float st = max(joint * onl, 0.0);
			col *= 1.0 - 0.55 * st * zone;
			height -= st * zone * 0.004;
		}
		// soot and rain: streaks down from sills and ledges, damp and salts at the foot, the street's grime low down
		float streak = smoothstep(0.5, 0.85, vn(vec2(q.x * 3.2, q.y * 0.25) + seed)) * near * dirty;
		col *= 1.0 - 0.16 * streak;
		float foot = smoothstep(0.9, 0.0, q.y + 0.3 * (n1 - 0.5));
		col *= 1.0 - 0.3 * foot * dirty;
		float salt = smoothstep(0.62, 0.8, fb(q * 1.6 + 7.0)) * smoothstep(1.1, 0.2, q.y) * dirty;
		col = mix(col, vec3(0.82, 0.8, 0.74), salt * 0.35 * (1.0 - joint * 0.5));
		col *= 0.9 + 0.14 * big;
	} else if (mode == 8 || mode == 7) {
		// ---------------- dressed stone (sills, lintels, bands, copings) and render: fine grain, tooling, stains
		float grain = vn(q * 60.0);
		float tool = sin(q.y * 900.0 + vn(q * 8.0) * 6.0) * 0.5 + 0.5;
		col *= 0.88 + 0.2 * n1 + (grain - 0.5) * 0.12 * fk;
		if (mode == 8) {
			col *= 1.0 - tool * 0.05 * fk;
			height += grain * 0.0012 * fk + tool * 0.0006 * fk;
			// joints between long stones
			float sj = abs(fract(q.x / 0.95 + 0.5) - 0.5) * 0.95;
			float sjl = (1.0 - smoothstep(0.002, 0.004 + px, sj)) * (top ? 0.0 : 1.0) * near;
			col *= 1.0 - 0.4 * sjl;
			height -= sjl * 0.003;
			cav = sjl;
			// lichen and soot on what faces the weather
			float lich = smoothstep(0.62, 0.75, fb(q * 3.0 + 21.0)) * (top ? 1.0 : 0.35) * dirty;
			col = mix(col, mix(vec3(0.62, 0.64, 0.5), vec3(0.85, 0.82, 0.6), vn(q * 30.0)), lich * 0.5);
			float soot = smoothstep(0.45, 0.8, fb(vec2(q.x * 2.0, q.y * 0.5) + 31.0)) * (1.0 - an.y) * dirty;
			col *= 1.0 - 0.3 * soot;
			if (px < 0.02 && dirty > 0.5) {
				float c = st_crack(q + seed * 3.0, 1.6, 0.18, 0.004 + px * 0.5) * smoothstep(0.55, 0.7, vn(q * 0.8 + 5.0));
				col *= 1.0 - 0.5 * c;
				height -= c * 0.003;
			}
		} else {
			float trowel = fb(q * vec2(3.0, 7.0) + 4.0);
			col *= 0.95 + 0.1 * trowel;
			height += trowel * 0.002 * fk;
		}
		rough = 0.9;
	} else if (mode == 6) {
		// ---------------- painted timber: brush marks along the grain, paint crazed and worn through in places
		bool across = UV.x > 0.5;
		vec2 g = across ? q.xy : q.yx;
		float brush = vn(vec2(g.x * 4.0, g.y * 160.0)) * 0.6 + vn(vec2(g.x * 9.0, g.y * 400.0)) * 0.4;
		col *= 0.95 + 0.08 * (brush - 0.5) * fk + 0.06 * (n1 - 0.5);
		height += brush * 0.0006 * fk;
		float craze = st_crack(q * 1.0 + seed, 9.0, 0.5, 0.0012 + px * 0.4) * smoothstep(0.55, 0.7, fb(q * 2.0 + 13.0)) * dirty * fk;
		col *= 1.0 - 0.35 * craze;
		float worn = smoothstep(0.7, 0.78, fb(q * 4.0 + 40.0)) * dirty;
		col = mix(col, vec3(0.42, 0.33, 0.24) * (0.8 + 0.4 * brush), worn * 0.7);
		col *= 1.0 - 0.18 * smoothstep(0.55, 0.9, vn(vec2(q.x * 7.0, q.y * 0.6))) * near * dirty;
		rough = mix(0.42, 0.85, worn);
		spec = 0.45;
	} else if (mode == 5) {
		// ---------------- painted iron: a little sheen, rust bleeding through
		float rust = smoothstep(0.6, 0.75, fb(q * 6.0 + 3.0)) * dirty;
		col = mix(col, vec3(0.32, 0.14, 0.07) * (0.7 + 0.5 * vn(q * 40.0)), rust * 0.6);
		rough = mix(0.45, 0.9, rust);
		spec = 0.5;
	} else if (mode == 4) {
		// ---------------- the roof: bitumen felt with chippings, laps every metre, puddle stains
		float chip = vn(q * 140.0);
		col *= 0.8 + 0.4 * chip * fk + 0.15 * n1;
		col = mix(col, vec3(0.55, 0.54, 0.5), smoothstep(0.72, 0.9, chip) * 0.4 * fk);
		float lap = 1.0 - smoothstep(0.004, 0.01 + px, abs(fract(q.y) - 0.5) * 1.0 - 0.49);
		col *= 1.0 - 0.15 * lap;
		float pond = smoothstep(0.55, 0.7, fb(q * 0.6 + 9.0)) * dirty;
		col = mix(col, col * vec3(0.8, 0.82, 0.85) + vec3(0.05), pond * 0.5);
		height += chip * 0.002 * fk;
		rough = 0.95;
	} else if (mode == 3) {
		// ---------------- canvas: a twill you can still see from across the street, faded on top, rain runs
		vec2 wv = q * 520.0;
		float weave = (sin(wv.x) * 0.5 + 0.5) * (sin(wv.y * 1.4) * 0.5 + 0.5);
		col *= 1.0 - weave * 0.12 * fk;
		float twill = sin((q.x * 0.8 + q.y) * 1400.0) * 0.5 + 0.5;
		col *= 1.0 - twill * 0.08 * fk;
		col = mix(col, mix(col, vec3(dot(col, vec3(0.333))), 0.3) * 1.06, 0.35 * smoothstep(0.2, 0.7, ln.y) * dirty);
		float runs = smoothstep(0.5, 0.85, vn(vec2(q.x * 11.0, q.y * 0.7))) * dirty;
		col *= 1.0 - 0.14 * runs;
		height += weave * 0.0005 * fk + twill * 0.0004 * fk;
		rough = 0.95;
		spec = 0.2;
	} else if (mode == 2) {
		// ---------------- lead: grey with a white bloom where the rain runs off
		col *= 0.9 + 0.15 * n1;
		col = mix(col, vec3(0.78, 0.8, 0.8), smoothstep(0.55, 0.85, vn(vec2(q.x * 6.0, q.y * 1.5))) * 0.35 * dirty);
		rough = 0.6;
		metal = 0.35;
	} else if (mode == 1) {
		// ---------------- mosaic: small square tesserae, a border, a key pattern round it
		vec2 t = q / 0.024;
		vec2 tf = fract(t) - 0.5;
		vec2 ti = floor(t);
		float grout = 1.0 - smoothstep(0.38, 0.45, max(abs(tf.x), abs(tf.y)));
		float edge = step(abs(fract(q.y / 0.26) - 0.5), 0.1);
		vec3 tile = mix(vec3(0.9, 0.88, 0.82), vec3(0.12, 0.13, 0.14), step(0.82, h21(ti)) * (1.0 - edge));
		tile = mix(tile, vec3(0.55, 0.18, 0.12), edge * step(0.5, fract((ti.x + ti.y) * 0.5)));
		col = mix(vec3(0.5, 0.48, 0.44), tile * (0.94 + 0.1 * h21(ti + 5.0)), grout * near + (1.0 - near) * 0.85);
		height += grout * 0.0012 * fk;
		rough = 0.55;
		spec = 0.45;
		col *= 1.0 - 0.25 * smoothstep(0.55, 0.8, fb(q * 3.0)) * dirty;
	} else {
		col *= 0.9 + 0.1 * n1;
	}
#ifdef LOOK
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, cav, px, col, height, rough, spec, metal);   // (moss, soot, ice, blood: look_layer.gd)
#endif
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1v = cross(dpy, NORMAL);
	vec3 r2v = cross(NORMAL, dpx);
	float det = dot(dpx, r1v);
	vec3 grad = sign(det) * (dFdx(height) * r1v + dFdy(height) * r2v);
	float gl = length(grad);
	grad *= min(1.0, abs(det) * 0.55 / max(gl, 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.008, 0.035, px)));
}
"""

const GLASS_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;

// A town building's glass (town_buildings.gd): sky and street in it from the angle you look, and behind it a room,
// seen in depth (its walls, floor and ceiling found along the line of sight), lit a little from the window, with
// curtains, a blind or nets. UV: where on the pane (0..1); UV2: the pane's size in metres; COLOR.a: 1 a shop window.
// theme (note #25, the Heavenly / Hellish town buildings; 0 = the town as it is): 1 heaven, a bright room lit from
// within behind clean glass, white and gold curtains; 2 hell, a dim room lit from below by embers, smoke under the
// ceiling, the glass sooted and cracked, some panes broken out.
uniform int theme = 0;
varying flat vec3 cam;   // the camera, in the building's own space (metres)
varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL;
	cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * s;
}

void fragment() {
	vec3 n = normalize(ln);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));   // across the pane, to the right seen from outside
	vec3 v = normalize(lp - cam);                         // the line of sight, into the room
	vec3 d = vec3(dot(v, t), v.y, dot(v, n));             // in the pane's terms (z out of it)
	int own = int(COLOR.a * 10.0 + 0.5);                  // 10 a shop window; 4, 5: one at the back that draws its own sashes
	bool shop = own == 10;
	bool frost = own == 5;
	vec2 size = UV2;
	vec2 p = UV * size;                                   // metres across and up the pane
	// which room: one per window, from where the pane is
	vec2 rid = floor(vec2(dot(lp, t), lp.y) / vec2(1.8, 3.15) + 0.5);
	float h1 = h21(rid + 1.3);
	float h2 = h21(rid * 1.7 + 5.1);
	float h3 = h21(rid + 9.9);
	// the room: wider than the window, 3.5 m deep (a shop 5), floor 0.9 m under a window's foot, ceiling over its head
	float depth = shop ? 5.0 : 3.5;
	vec2 lo = vec2(-1.1, shop ? -0.75 : -0.95);
	vec2 hi = vec2(size.x + 1.1, size.y + (shop ? 0.9 : 0.5));
	float tx = d.x > 0.0 ? (hi.x - p.x) / d.x : (lo.x - p.x) / min(d.x, -1e-4);
	float ty = d.y > 0.0 ? (hi.y - p.y) / d.y : (lo.y - p.y) / min(d.y, -1e-4);
	float tz = depth / max(-d.z, 1e-4);
	float th = min(tx, min(ty, tz));
	vec3 hit = vec3(p, 0.0) + vec3(d.x, d.y, -d.z) * th;
	vec3 wallc = mix(vec3(0.78, 0.72, 0.6), mix(vec3(0.62, 0.7, 0.66), vec3(0.75, 0.62, 0.55), h2), h1 * 0.8);
	vec3 c;
	if (th == tz) {
		c = wallc;
		// a picture or a dresser on the back wall
		vec2 b = hit.xy - vec2(size.x * (0.3 + 0.4 * h3), size.y * 0.6);
		float pic = step(abs(b.x), 0.3) * step(abs(b.y), 0.22);
		c = mix(c, mix(vec3(0.3, 0.22, 0.15), vec3(0.4, 0.5, 0.55) * (0.6 + 0.4 * h2), step(abs(b.x), 0.26) * step(abs(b.y), 0.18)), pic * step(0.3, h3));
		float low = 1.0 - step(lo.y + 0.85, hit.y);
		c = mix(c, vec3(0.28, 0.2, 0.14) * (0.8 + 0.4 * h1), low * step(0.5, h2) * step(abs(hit.x - size.x * 0.5), 0.8));
		if (shop) {
			// shelves along the back, goods standing on them (jars, boxes, pots: their own widths, heights, colours)
			float ry = (hit.y - lo.y - 0.4) / 0.42;
			if (ry > 0.0) {
				float row = floor(ry);
				float ly = fract(ry) * 0.42;
				float cx = hit.x / 0.16;
				vec2 cid = vec2(floor(cx), row);
				float fx = fract(cx);
				float hg = 0.1 + 0.22 * h21(cid + 2.0);
				float wd = 0.25 + 0.3 * h21(cid + 7.0);
				float item = step(0.28, h21(cid + 4.0)) * step(abs(fx - 0.5), wd) * step(0.035, ly) * step(ly, 0.035 + hg);
				vec3 goods = mix(mix(vec3(0.72, 0.3, 0.36), vec3(0.3, 0.52, 0.3), step(0.5, h21(cid + 9.0))), vec3(0.85, 0.75, 0.45), step(0.75, h21(cid + 11.0)));
				goods *= 0.75 + 0.3 * h21(cid + 13.0);
				c = mix(c, goods, item);
				c = mix(c, vec3(0.34, 0.24, 0.16), step(ly, 0.035));
			}
		}
	} else if (th == ty) {
		c = d.y > 0.0 ? vec3(0.86, 0.84, 0.8) : vec3(0.32, 0.22, 0.15) * (0.8 + 0.3 * step(0.5, fract(hit.x * 6.0)));   // ceiling, boards
	} else {
		c = wallc * 0.82;
	}
	// light falls off into the room, and toward the floor
	float into = -hit.z / depth;
	c *= mix(0.85, 0.3, into) * (0.75 + 0.25 * clamp((hit.y - lo.y) / (hi.y - lo.y), 0.0, 1.0));
	// what hangs in the window, just behind the glass
	if (!shop) {
		vec2 at = p + vec2(d.x, d.y) * (0.06 / max(-d.z, 0.05));
		float k = h21(rid + 3.3);
		vec3 cloth = mix(vec3(0.62, 0.18, 0.14), mix(vec3(0.2, 0.36, 0.28), vec3(0.86, 0.8, 0.66), h2), step(0.35, h1));
		float folds = 0.8 + 0.2 * sin(at.x * 70.0);
		float cover = 0.0;
		if (k < 0.45) {
			float e = 0.16 + 0.08 * h3 + (1.0 - smoothstep(0.0, size.y * 0.5, at.y)) * 0.06;   // curtains drawn back
			cover = max(1.0 - step(e, at.x), step(size.x - e, at.x));
		} else if (k < 0.7) {
			cover = step(size.y * (0.55 + 0.35 * h3), at.y);                                 // a blind, part down
			cloth = mix(cloth, vec3(0.92, 0.88, 0.78), 0.6);
			folds = 1.0;
		} else if (k < 0.88) {
			cover = step(at.y, size.y * 0.5) * 0.75;                                         // a net curtain
			cloth = vec3(0.92, 0.92, 0.88);
			folds = 0.85 + 0.15 * sin(at.x * 150.0);
		}
		c = mix(c, cloth * folds * 0.75, cover);
	}
	if (frost) {   // (a stair's or a bathroom's: rolled glass, light through it and no more)
		float rib = 0.5 + 0.5 * sin(p.x * 420.0);
		c = mix(c * 0.6 + vec3(0.3, 0.34, 0.34), vec3(0.64, 0.71, 0.7), 0.6) * (0.86 + 0.14 * UV.y) * (0.96 + 0.06 * rib * (1.0 - smoothstep(0.001, 0.004, length(fwidth(p)))));
	}
	// a film of dirt toward the frame
	vec2 e = min(UV, 1.0 - UV) * size;
	float grime = 1.0 - smoothstep(0.0, 0.08, min(e.x, e.y));
	if (theme == 1) {
		c = mix(c * vec3(1.08, 1.02, 0.92), vec3(0.97, 0.93, 0.84), 0.1) * (1.0 - 0.15 * into);
		c = mix(c, vec3(0.95, 0.78, 0.4), step(abs(hit.y - lo.y - 0.95), 0.03) * step(-0.5, -abs(-hit.z - depth)));
		grime = 0.0;
		EMISSION = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.3;
	} else if (theme == 2) {
		float up = clamp((hit.y - lo.y) / (hi.y - lo.y), 0.0, 1.0);
		float emb = 0.0;
		if (th == ty && d.y < 0.0) {
			float en = h21(floor(hit.xz * vec2(4.0, 4.0)) + rid) * 0.5 + h21(floor(hit.xz * vec2(9.0, 9.0)) + rid * 3.0) * 0.5;
			emb = smoothstep(0.55, 0.9, en) * (0.4 + 0.6 * into);
		}
		c = c * vec3(0.18, 0.1, 0.08) + vec3(1.0, 0.3, 0.06) * 0.22 * pow(1.0 - up, 2.0);
		c = mix(c, vec3(0.04, 0.03, 0.03), smoothstep(0.6, 1.0, up) * 0.7);
		float pid = h21(floor(UV * vec2(2.0, 2.0)) + rid * 5.0);
		bool broke = pid < 0.2;
		float soot = broke ? 0.0 : clamp(smoothstep(0.3, 1.0, UV.y) * 0.6 + step(0.6, h21(floor(UV * 9.0) + rid)) * 0.3, 0.0, 1.0);
		float see = mix(0.75, 0.15, soot);
		EMISSION = (pow(max(c, vec3(0.0)), vec3(2.2)) * 0.6 + vec3(1.0, 0.25, 0.04) * emb * 1.2) * see;
		c = mix(c * see, vec3(0.06, 0.045, 0.035), soot * 0.6);
		grime = broke ? 0.0 : grime + soot * 0.6;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.55 + vec3(0.01, 0.01, 0.008) * grime;
	ROUGHNESS = 0.06 + grime * 0.25;
	SPECULAR = 0.55;
	METALLIC = 0.0;
	if (frost) { ROUGHNESS = 0.3; }
	if (own == 4 || own == 5) {
		// the sashes: stiles and rails, the meeting rail (a frosted one: a rail under its top light), a bar down the middle of
		// a wide one; the lower sash stands back behind the upper
		float mid = frost ? size.y * 0.68 : size.y * 0.5;
		float pw = max(length(fwidth(p)) * 0.6, 0.0008);
		float m = max(max(0.075 - e.x, 0.095 - p.y), max(0.075 - (size.y - p.y), 0.022 - abs(p.y - mid)));
		if (size.x < 0.4) { m = max(max(0.02 - e.x, 0.02 - e.y), -1.0); }
		else if (size.x > 0.6) { m = max(m, 0.011 - abs(p.x - size.x * 0.5)); }
		float on = smoothstep(-pw, pw, m);
		float low = 1.0 - smoothstep(mid - 0.022 - pw, mid - 0.022 + pw, p.y);
		float cast = (1.0 - smoothstep(0.0, 0.05, mid - 0.022 - p.y)) * low;        // (what the upper sash throws on the lower)
		vec3 pt = theme == 1 ? vec3(0.95, 0.94, 0.9) : (theme == 2 ? vec3(0.13, 0.1, 0.09) : COLOR.rgb);
		pt *= 0.9 + 0.12 * h21(floor(vec2(p.x * 90.0, p.y * 9.0)));
		pt *= 1.0 - 0.18 * low;
		pt *= 1.0 - 0.35 * cast;
		ALBEDO = mix(ALBEDO * (1.0 - 0.5 * cast) * (1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.02, -m))), pow(max(pt, vec3(0.0)), vec3(2.2)), on);
		EMISSION *= 1.0 - on;
		ROUGHNESS = mix(ROUGHNESS, 0.55, on);
		SPECULAR = mix(SPECULAR, 0.4, on);
		float height = smoothstep(0.0, 0.011, m) * 0.006 - low * 0.004;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1v = cross(dpy, NORMAL);
		vec3 r2v = cross(NORMAL, dpx);
		float det = dot(dpx, r1v);
		vec3 grad = sign(det) * (dFdx(height) * r1v + dFdy(height) * r2v);
		grad *= min(1.0, abs(det) * 0.7 / max(length(grad), 1e-12));
		NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - smoothstep(0.004, 0.02, pw)));
	}
}
"""
