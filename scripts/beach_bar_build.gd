# The house of the beach bar (kind beach_bar, see beach_bar.gd): floor, posts and beams, the hipped roof with everything you see of it from
# below, the wall behind the bottles, railings, the sign on the eave. Its floor is at 0.07 m; posts stand on a rectangle of 7.7 x 5.7 m, the
# beams on them leave 2.7 m. All of it is one surface, the glasses a second one.
extends RefCounted

const S = preload("res://scripts/resort_hotel_shapes.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const BS = preload("res://scripts/beach_bar_shaders.gd")
const G = preload("res://scripts/beach_bar_shapes.gd")
const Inside = preload("res://scripts/beach_bar_inside.gd")
const UP := Vector3.UP

const F := 0.07          # the floor
const PX := 3.85         # the posts' lines
const PZ := 2.85
const MID := 1.6         # the two posts in front
const BACK := 2.43       # the two at the ends of the back wall
const PB := 2.7          # the beams on the posts, from and to
const PT := 2.92
const EX := BS.EX
const EZ := BS.EZ
const YE := BS.YE
const SLOPE := BS.SLOPE
const DECK := 0.05       # from the boards you see from below to where the tiles lie
const FAN_AT := Vector3(0.0, 0.0, 1.45)

const LOOKS := [
	{"roof": "#dc4f2c", "pan": "#a8431f", "post": "#a9683a", "beam": "#8f5530", "deck": "#e0ac6c", "fascia": "#17908f", "stone": "#fbe6c6", "clay": "#d98a5c", "trim": "#cf6f43", "wall": "#ffdab3", "niche": "#17696b",
		"teal": "#1fa9a6", "panel": "#1b9694", "bar": "#7c4526", "top": "#a85c2c", "cream": "#fff3dc", "coral": "#ea5a3c", "gold": "#f5cc6b", "red": "#d3341f", "horn": "#6b2a20", "ink": "#fff5e2",
		"sign": "#178f92", "back": "#a32c18", "slate": "#22302e", "chalk": "#fbf6e8", "chalk2": "#ffb98a", "chalk3": "#8fe3dc", "bulb": "#ffd27a", "wire": "#2c2622", "shade": "#1fa9a6",
		"glass": "#dff6f4", "leaf": "#4f8f3a", "blooms": ["#f0457a", "#ff8a5c", "#ffd24a", "#fff3ea", "#e23b4e"],
		"bottles": ["#1f8f5f", "#c8641a", "#1d6fb8", "#b8211a", "#e0a01f", "#c4eef2", "#7a2f8e", "#e9e2c8", "#5a9a24", "#e0567a"], "tiles": ["#f8ecd2", "#1b9a9c", "#e0633a", "#f3b53a", "#1f4f70"]},
	{"roof": "#4a2a35", "pan": "#2a171c", "post": "#54342a", "beam": "#3e2720", "deck": "#6e4635", "fascia": "#8e1a12", "stone": "#6b5750", "clay": "#6e4038", "trim": "#8a2d1c", "wall": "#a04a2c", "niche": "#3a1a18",
		"teal": "#a3241a", "panel": "#7c1d15", "bar": "#33201b", "top": "#5e2a20", "cream": "#e8c9a0", "coral": "#ff7a2a", "gold": "#e0a24e", "red": "#e0301c", "horn": "#1f1513", "ink": "#ffd9a0",
		"sign": "#33201d", "back": "#7c1d15", "slate": "#1c1716", "chalk": "#ffe2bd", "chalk2": "#ff8a4a", "chalk3": "#ffc25c", "bulb": "#ff7a2c", "wire": "#171211", "shade": "#8e1a12",
		"glass": "#ffd9b8", "leaf": "#3a2a22", "blooms": ["#ff7a2a", "#e0301c", "#ffb347", "#8e1a12", "#ff5a2a"],
		"bottles": ["#b8211a", "#e0641a", "#7a1430", "#e8991f", "#4a1a5e", "#d8361c", "#2a2a30", "#e8b05a", "#8e1a12", "#c23a5a"], "tiles": ["#c9a78e", "#7c1d15", "#d2531f", "#e8993a", "#2b1d1c"]},
]


static func material(look: int) -> ShaderMaterial:
	return BS.solid("bar%d" % look, (LOOKS[look]["tiles"] as Array).map(func(c): return Color(c)), FAN_AT, float(look))


static func palette(look: int) -> Dictionary:
	var P := {}
	for key: String in LOOKS[look]:
		var v = LOOKS[look][key]
		P[key] = Color(v) if v is String else (v as Array).map(func(c): return Color(c))
	return P


static func build(look: int) -> Dictionary:
	var P := palette(look)
	var k := G.B.new()
	_floor(k, P)
	_frame(k, P)
	_roof(k, P)
	_timbers(k, P)
	_wall(k, P)
	_sides(k, P)
	_sign(k, P, look)
	Inside.build(k, P, look)
	var mesh := ArrayMesh.new()
	k.s.index()
	k.s.generate_normals()
	k.s.commit(mesh)
	mesh.surface_set_material(0, material(look))
	k.gl.index()
	k.gl.generate_normals()
	k.gl.commit(mesh)
	mesh.surface_set_material(1, BS.glass())
	return {"mesh": mesh, "shapes": k.shapes}


# ---------------------------------------------------------------- floor and frame

static func _floor(k, P: Dictionary) -> void:
	var all := S.loop(4.02, 3.02, 15.0)
	k.band(all, [[0.33, -0.02, P["stone"], false, SH.COPING], [0.33, 0.045], [0.318, 0.061], [0.298, F], [0.06, F]])
	k.m(SH.TERRACE)
	k.fill(S.pts(all.slice(0, -1), 0.06, F), 1.0, P["clay"])
	k.hull(S.pts(all, 0.33, -0.15) + S.pts(all, 0.33, 0.045) + S.pts(all, 0.3, F))


static func _post(k, P: Dictionary, x: float, z: float) -> void:
	k.m(SH.STONE)
	k.cbox(k.s, Vector3(x, F + 0.125, z), Vector3(0.31, 0.27, 0.31), 0.03, P["stone"])
	k.box_shape(Vector3(x, F + 0.155, z), Vector3(0.31, 0.33, 0.31))
	k.m(SH.TERRA)
	k.cbox(k.s, Vector3(x, F + 0.285, z), Vector3(0.275, 0.07, 0.275), 0.02, P["trim"])
	k.m(SH.WOOD)
	k.beam(Vector3(x, F + 0.3, z), Vector3(x, PB - 0.02, z), 0.23, 0.23, P["post"], true, Vector3.BACK, 0.028, 0)
	k.cbox(k.s, Vector3(x, PB - 0.04, z), Vector3(0.33, 0.08, 0.33), 0.022, P["beam"])


static func _frame(k, P: Dictionary) -> void:
	for sx: float in [-1.0, 1.0]:
		for at: Vector2 in [Vector2(PX, PZ), Vector2(MID, PZ), Vector2(PX, 0.0), Vector2(PX, -PZ), Vector2(BACK, -PZ)]:
			_post(k, P, at.x * sx, at.y)
	k.m(SH.WOOD)
	var c := (PB + PT) * 0.5
	for sz: float in [-1.0, 1.0]:
		k.beam(Vector3(-4.0, c, PZ * sz), Vector3(4.0, c, PZ * sz), 0.2, PT - PB, P["beam"], true, UP, 0.02)
	for sx: float in [-1.0, 1.0]:
		k.beam(Vector3(PX * sx, c - 0.005, -2.8), Vector3(PX * sx, c - 0.005, 2.8), 0.19, PT - PB - 0.03, P["beam"], true, UP, 0.02, 0)
	var o := 0.115
	for sx: float in [-1.0, 1.0]:
		var ox := Vector3(sx, 0.0, 0.0)
		for e: Array in [[Vector3((PX - o) * sx, PB, PZ), -ox, 0.55], [Vector3(PX * sx, PB, PZ - o), Vector3.FORWARD, 0.55], [Vector3((MID + o) * sx, PB, PZ), ox, 0.55], [Vector3((MID - o) * sx, PB, PZ), -ox, 0.55],
				[Vector3(PX * sx, PB, o), Vector3.BACK, 0.55], [Vector3(PX * sx, PB, -o), Vector3.FORWARD, 0.55], [Vector3(PX * sx, PB, -PZ + o), Vector3.BACK, 0.55],
				[Vector3((PX - o) * sx, PB, -PZ), -ox, 0.36], [Vector3((BACK + o) * sx, PB, -PZ), ox, 0.36]]:
			k.brace(e[0], e[1], e[2], 0.09, P["post"])


# ---------------------------------------------------------------- the roof

# The four sides: along the eave, out of the house, half the eave, the house's half depth on that side.
const SIDES := [[Vector3.RIGHT, Vector3.BACK, EX, EZ], [Vector3.LEFT, Vector3.FORWARD, EX, EZ], [Vector3.FORWARD, Vector3.RIGHT, EZ, EX], [Vector3.BACK, Vector3.LEFT, EZ, EX]]


# A point of one side: u along the eave, d in from it, up from the boards.
static func _on(sd: Array, u: float, d: float, up: float) -> Vector3:
	return (sd[0] as Vector3) * u + (sd[1] as Vector3) * (float(sd[3]) - d) + UP * (YE + SLOPE * d + up)


static func _roof(k, P: Dictionary) -> void:
	var ln := sqrt(1.0 + SLOPE * SLOPE)
	for i in 4:
		var sd: Array = SIDES[i]
		var hf: float = sd[2]
		var flat := hf - EZ      # (the ridge's half, 0 at the short sides)
		for e: Array in [[0.0, BS.PLANKS, P["deck"], -1.0], [DECK, BS.PAN, P["pan"], 1.0]]:
			k.m(e[1])
			k.grp(k.s)
			var p := []
			var uv := []
			for q: Vector2 in [Vector2(-hf, 0.0), Vector2(hf, 0.0), Vector2(flat, EZ), Vector2(-flat, EZ)]:
				p.append(_on(sd, q.x, q.y, e[0]))
				uv.append(Vector2(q.x, q.y * ln))
			var out: Vector3 = ((sd[1] as Vector3) * SLOPE + UP) * float(e[3])
			if flat > 0.01:
				k.quad(k.s, p[0], p[1], p[2], p[3], e[2], out, uv[0], uv[1], uv[2], uv[3])
			else:
				k.tri(k.s, p[0], p[1], p[2], e[2], out, uv[0], uv[1], uv[2])
		k.tiled(sd[0], sd[1], hf, sd[3], YE + DECK, SLOPE, P["roof"], i * 40.0)
		var slab := []
		for q: Vector2 in [Vector2(-hf, 0.0), Vector2(hf, 0.0), Vector2(flat, EZ), Vector2(-flat, EZ)]:
			slab.append(_on(sd, q.x, q.y, 0.0))
			slab.append(_on(sd, q.x, q.y, DECK + 0.1))
		for u: float in [-hf, hf]:
			slab.append(_on(sd, u, -0.105, DECK))
			slab.append(_on(sd, u, -0.105, DECK + 0.1))
		k.hull(slab)
	# hips, ridge, and a glazed knob where they meet
	for sx: float in [-1.0, 1.0]:
		var top := Vector3((EX - EZ) * sx, YE + SLOPE * EZ + DECK + 0.05, 0.0)
		for sz: float in [-1.0, 1.0]:
			var low := Vector3(EX * sx, YE + DECK + 0.05, EZ * sz) + Vector3(sx, -SLOPE, sz) * 0.06
			var out := Vector3(sx, 0.0, sz).normalized()
			var up := (UP + out * SLOPE / sqrt(2.0)).normalized()
			k.capped(low, top, up, 0.13, P["roof"], sx * 3.0 + sz * 7.0)
			var side := out.cross(UP) * 0.09
			k.hull([low + side - up * 0.05, low - side - up * 0.05, top + side - up * 0.05, top - side - up * 0.05, low + side * 0.6 + up * 0.13, low - side * 0.6 + up * 0.13, top + side * 0.6 + up * 0.13, top - side * 0.6 + up * 0.13])
		k.m(SH.TERRA)
		k.lathe(k.s, [[0.0, -0.05, P["trim"]], [0.2, -0.05, null, true], [0.19, 0.08], [0.12, 0.13], [0.07, 0.16], [0.07, 0.2]], 12, top + UP * 0.06)
		k.m(SH.PAINT)
		k.lathe(k.s, [[0.06, 0.19, P["teal"]], [0.115, 0.26], [0.1, 0.35], [0.04, 0.42], [0.0, 0.5]], 12, top + UP * 0.06)
		k.cyl_shape(top + UP * 0.2, 0.12, 0.5)
	var y := YE + SLOPE * EZ + DECK + 0.05
	k.capped(Vector3(-(EX - EZ), y, 0.0), Vector3(EX - EZ, y, 0.0), UP, 0.135, P["roof"], 19.0, false)
	k.box_shape(Vector3(0.0, y + 0.03, 0.0), Vector3((EX - EZ) * 2.0, 0.24, 0.17))
	# the boards along the eaves
	k.m(SH.WOOD)
	for sz: float in [-1.0, 1.0]:
		k.beam(Vector3(-EX - 0.03, YE - 0.012, (EZ + 0.015) * sz), Vector3(EX + 0.03, YE - 0.012, (EZ + 0.015) * sz), 0.034, 0.15, P["fascia"], false, UP, 0.008)
	for sx: float in [-1.0, 1.0]:
		k.beam(Vector3((EX + 0.015) * sx, YE - 0.012, -EZ), Vector3((EX + 0.015) * sx, YE - 0.012, EZ), 0.034, 0.146, P["fascia"], false, UP, 0.008)


# What holds it up, all of it in sight: rafters, hips, ridge, and two trusses.
static func _timbers(k, P: Dictionary) -> void:
	k.m(SH.WOOD)
	var col: Color = P["beam"]
	for i in 4:
		var sd: Array = SIDES[i]
		var nrm := ((sd[1] as Vector3) * SLOPE + UP).normalized()
		var at := [0.35, 1.0, 1.66, 2.32, 2.98, 3.64, 4.24] if i < 2 else [0.0, 0.66, 1.32, 1.98, 2.64, 3.24]
		for u: float in at:
			for sg: float in ([1.0] if u == 0.0 else [-1.0, 1.0]):
				var d := minf(float(sd[2]) - u, EZ) - 0.09
				k.beam(_on(sd, u * sg, 0.0, 0.0) - nrm * 0.058, _on(sd, u * sg, d, 0.0) - nrm * 0.058, 0.085, 0.13, col.lightened(0.05 * G.B.h(u * 7.0 + i)), false, nrm, 0.012, 1)
	for sx: float in [-1.0, 1.0]:
		var top := Vector3((EX - EZ) * sx, YE + SLOPE * EZ, 0.0)
		for sz: float in [-1.0, 1.0]:
			var low := Vector3(EX * sx, YE, EZ * sz)
			var up := (UP + Vector3(sx, 0.0, sz) * SLOPE * 0.5).normalized()
			k.beam(low.lerp(top, 0.035) - up * 0.11, top - up * 0.11, 0.115, 0.2, col.darkened(0.06), false, up, 0.016, 1)
	var ry := YE + SLOPE * EZ
	k.beam(Vector3(-(EX - EZ), ry - 0.13, 0.0), Vector3(EX - EZ, ry - 0.13, 0.0), 0.1, 0.25, col.darkened(0.06), false, UP, 0.016, 0)
	for sx: float in [-1.0, 1.0]:
		k.beam(Vector3(sx, 2.825, -2.8), Vector3(sx, 2.825, 2.8), 0.14, 0.17, col, true, UP, 0.016, 0)
		k.beam(Vector3(sx, 2.86, 0.0), Vector3(sx, ry - 0.1, 0.0), 0.124, 0.15, col.lightened(0.03), true, Vector3.BACK, 0.018, 0)
		k.beam(Vector3(sx, 2.815, 0.0), Vector3(PX * sx * 0.99, 2.815, 0.0), 0.13, 0.155, col, true, UP, 0.016, 0)
		for sz: float in [-1.0, 1.0]:
			k.beam(Vector3(sx, 3.12, 0.03 * sz), Vector3(sx, YE + SLOPE * (EZ - 1.25) - 0.14, 1.25 * sz), 0.1, 0.11, col.lightened(0.05), true, UP, 0.014, 0)


# ---------------------------------------------------------------- the wall behind the bottles

const WX := 2.332        # half its length, from post to post
const WZ := -2.95        # its outer face; the bottles' arches stand in front of it
const NICHE := -2.76
const ARCHES := -2.5
const SIDE_X := 1.588    # the outer arches' middles
const TOP := 1.03        # of the cupboards under them


static func _wall(k, P: Dictionary) -> void:
	var s: SurfaceTool = k.s
	k.m(SH.STUCCO)
	k.grp(s)
	k.quad(s, Vector3(-WX, F, WZ), Vector3(WX, F, WZ), Vector3(WX, PB + 0.01, WZ), Vector3(-WX, PB + 0.01, WZ), P["wall"], Vector3.FORWARD)
	for sx: float in [-1.0, 1.0]:
		k.grp(s)
		k.quad(s, Vector3(WX * sx, 1.0, -2.76), Vector3(WX * sx, 1.0, ARCHES), Vector3(WX * sx, 2.65, ARCHES), Vector3(WX * sx, 2.65, -2.76), P["wall"], Vector3(sx, 0.0, 0.0))
	k.box_shape(Vector3(0.0, 1.38, (WZ + NICHE) * 0.5), Vector3(WX * 2.0, 2.64, NICHE - WZ))
	# two rows of painted tiles over the cupboards, dark boards behind the bottles
	k.m(SH.MOSAIC, 0.0)
	k.grp(s)
	k.quad(s, Vector3(-WX, TOP - 0.03, NICHE), Vector3(WX, TOP - 0.03, NICHE), Vector3(WX, TOP + 0.36, NICHE), Vector3(-WX, TOP + 0.36, NICHE), Color.WHITE, Vector3.BACK,
			Vector2(0.03, -0.025), Vector2(WX * 1.667 + 0.03, -0.025), Vector2(WX * 1.667 + 0.03, 0.3), Vector2(0.03, 0.3))
	k.m(BS.PLANKS)
	k.grp(s)
	k.quad(s, Vector3(-WX, TOP + 0.36, NICHE), Vector3(WX, TOP + 0.36, NICHE), Vector3(WX, 2.6, NICHE), Vector3(-WX, 2.6, NICHE), P["niche"], Vector3.BACK,
			Vector2(0.0, 0.0), Vector2(0.0, WX * 2.0), Vector2(1.21, WX * 2.0), Vector2(1.21, 0.0))
	for e: Array in [[-SIDE_X, 0.6], [0.0, 0.7], [SIDE_X, 0.6]]:
		var xf := Transform3D(Basis(), Vector3(e[0], 0.0, ARCHES))
		var hw: float = e[1]
		var path := S.K.arch(hw, TOP - 0.01, 2.0, 0.42, 14)
		k.m(SH.STUCCO)
		k.arch_face(xf, path, hw + 0.144, TOP - 0.01, 2.65, 0.0, 1.0, P["wall"])
		k.reveal(xf, path, NICHE - ARCHES, 0.0, P["wall"])
		k.arch_wall(xf, path, hw + 0.144, TOP - 0.02, 2.65, NICHE - ARCHES, 0.0)
		k.m(SH.TERRA)
		k.frame(path, [[0.0, -0.045], [-0.012, -0.04], [-0.012, 0.025], [0.015, 0.04, true], [0.085, 0.034], [0.1, -0.005, true]], xf, P["trim"])
	k.m(SH.TERRA)
	k.cbox(s, Vector3(0.0, 2.648, -2.6), Vector3(WX * 2.0 - 0.01, 0.08, 0.36), 0.02, P["trim"])
	k.box_shape(Vector3(0.0, 2.648, -2.6), Vector3(WX * 2.0 - 0.01, 0.08, 0.36))
	# outside: a foot of clay, three hatches with their shutters closed
	k.cbox(s, Vector3(0.0, F + 0.13, WZ - 0.012), Vector3(WX * 2.0 - 0.02, 0.3, 0.05), 0.014, P["trim"])
	for x: float in [-SIDE_X, 0.0, SIDE_X]:
		var xf := Transform3D(Basis(UP, PI), Vector3(x, 1.0, WZ))
		var path := S.K.arch(0.46, 0.0, 0.86, 0.34, 12)
		k.m(SH.TERRA)
		k.frame(path, [[-0.01, -0.02], [-0.01, 0.035], [0.02, 0.048, true], [0.1, 0.038], [0.12, -0.02, true]], xf, P["trim"])
		k.m(SH.STONE)
		k.cbox(s, xf * Vector3(0.0, -0.045, 0.05), Vector3(1.2, 0.09, 0.18), 0.016, P["stone"])
		k.box_shape(xf * Vector3(0.0, -0.045, 0.05), Vector3(1.2, 0.09, 0.18))
		for sg: float in [-1.0, 1.0]:
			var poly := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.445, 0.0)] if sg > 0.0 else [Vector2(0.0, 0.0), Vector2(0.445, 0.0)])
			for i in 7:
				var t := PI * 0.5 * i / 6.0
				if sg > 0.0:
					poly.append(Vector2(cos(t) * 0.445, 0.86 + sin(t) * 0.33))
				else:
					poly.append(Vector2(0.445 - sin(t) * 0.445, 0.86 + cos(t) * 0.33))
			var leaf := Transform3D(xf.basis, xf * Vector3(0.004 if sg > 0.0 else -0.449, 0.0, -0.02))
			k.m(SH.LOUVER)
			k._leaf(poly, leaf, 0.445, P["teal"])


# ---------------------------------------------------------------- the sides: a railing in front, a bench along it, flowers

static func _sides(k, P: Dictionary) -> void:
	for sx: float in [-1.0, 1.0]:
		k.rail([Vector3(PX * sx, F, 0.12), Vector3(PX * sx, F, PZ - 0.12)], P["post"], P["teal"], false, false, 0.2, 1.3)
		k.m(SH.WOOD)
		for i in 3:
			k.beam(Vector3((3.38 + i * 0.122) * sx, F + 0.42, 1.2), Vector3((3.38 + i * 0.122) * sx, F + 0.42, 2.62), 0.112, 0.036, (P["top"] as Color).lightened(0.06 * i), false, UP, 0.009)
		for z: float in [1.32, 2.5]:
			k.beam(Vector3(3.5 * sx, F - 0.01, z), Vector3(3.5 * sx, F + 0.402, z), 0.34, 0.05, P["bar"], true, Vector3.BACK, 0.008, 0)
		k.box_shape(Vector3(3.5 * sx, F + 0.42, 1.91), Vector3(0.36, 0.036, 1.42))
		var fx := Transform3D(Basis(UP, PI * 0.5 * sx), Vector3((PX + 0.06) * sx, 0.5, 1.45))
		k.planter(fx, 1.7, P["teal"], P["leaf"], P["blooms"], sx * 3.0 + 4.0)


# ---------------------------------------------------------------- the sign

const SIGN := Vector3(0.0, 3.16, 3.5)


static func _sign(k, P: Dictionary, look: int) -> void:
	var s: SurfaceTool = k.s
	k.m(SH.WOOD)
	var planks := [[-2.16, 2.1, 0.25, 0.012], [-2.04, 2.2, 0.24, -0.006], [-2.2, 2.05, 0.25, 0.004]]      # (from, to, height, a little askew)
	var y := SIGN.y - 0.37
	for i in 3:
		var e: Array = planks[i]
		var hi: float = e[2]
		var yc := y + hi * 0.5
		k.beam(Vector3(e[0], yc - float(e[3]), SIGN.z), Vector3(e[1], yc + float(e[3]), SIGN.z), 0.045 - 0.005 * (i % 2), hi, (P["sign"] as Color).lightened(0.07 * (i % 2)).darkened(0.05 * i), false, UP, 0.01)
		y += hi - 0.004
	for x: float in [-1.55, 1.55]:
		k.beam(Vector3(x, 2.6, SIGN.z - 0.06), Vector3(x, 3.6, SIGN.z - 0.06), 0.09, 0.075, P["post"], false, Vector3.BACK, 0.012)
		k.m(SH.HORN)
		k.bar(s, Vector3(x, 3.42, SIGN.z - 0.08), Vector3(x, YE + SLOPE * 1.12 + 0.1, EZ - 1.12), 0.014, P["wire"], 6)
		k.m(SH.GILT)
		for yy: float in [2.9, 3.4]:
			k.lathe(s, [[0.017, 0.0, P["gold"]], [0.014, 0.008], [0.0, 0.012]], 8, Vector3(x, yy, SIGN.z + 0.022), Callable(), Basis(Vector3.RIGHT, PI * 0.5))
		k.m(SH.WOOD)
	k.box_shape(SIGN + Vector3(0.0, 0.0, -0.02), Vector3(4.3, 0.76, 0.12))
	k.box_shape(SIGN + Vector3(0.0, 0.58, -0.005), Vector3(0.95, 0.42, 0.3))
	# the letters: sawn out by hand, none quite like the next
	var tall := 0.47
	var r := 0.13
	var gap := 0.17
	var text := "SIN & TONIC"
	var w: float = G.B.wide(text, tall, r, gap)
	var sc := tall / (1.0 + r * 2.0)
	var x := -w * 0.5 + 0.11 * sc
	k.m(SH.PAINT)
	for i in text.length():
		var ch := text[i]
		if ch == " ":
			x += (0.42 + gap) * sc
			continue
		var lw: float = float(S.LT.W[ch]) * sc
		var turn := (G.B.h(i * 3.3 + 1.0) - 0.5) * 0.13
		var size := 0.8 if ch == "&" else 1.0 + (G.B.h(i * 9.1) - 0.5) * 0.09
		var bas := Basis(Vector3.BACK, turn).scaled_local(Vector3(sc * size, sc * size, 1.0))
		var mid := Vector3(x + r * sc + lw * 0.5, SIGN.y + 0.005 + (G.B.h(i * 5.0) - 0.5) * 0.03, SIGN.z + 0.018)
		var xf := Transform3D(bas, mid - bas * Vector3(float(S.LT.W[ch]) * 0.5, 0.5, 0.0))
		var face: Color = P["gold"] if ch == "&" else P["ink"]
		k._letter(ch, r, xf, 0.0, 0.05, P["back"], (P["back"] as Color).darkened(0.15), false, 24.0)
		k._letter(ch, r * 0.52, xf, 0.05, 0.066, face, (face as Color).darkened(0.18), false, 24.0)
		x += lw + (r * 2.0 + gap - (0.22 if ch == "T" else 0.0)) * sc      # (the O slips under the arm of the T)
	if look == 0:
		_toast(k, P)
	else:
		_trophy(k, P)


# A glass cut from wood and painted, 0.5 m high, standing on xf.
static func _goblet(k, xf: Transform3D, col: Color, drink: Color) -> void:
	k.m(SH.PAINT)
	k.lathe(k.s, [[0.0, 0.0, col], [0.105, 0.0], [0.1, 0.02], [0.03, 0.045], [0.02, 0.08], [0.018, 0.2], [0.03, 0.225], [0.2, 0.42], [0.195, 0.432], [0.18, 0.425, drink, true], [0.0, 0.42]], 16, xf.origin, Callable(), xf.basis)


# Heaven and hell drink to each other over the "&".
static func _toast(k, P: Dictionary) -> void:
	var foot := SIGN + Vector3(0.0, 0.34, -0.005)
	for sg: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, -sg * -0.32)
		var xf := Transform3D(lean, foot + Vector3(sg * 0.35, -0.01, 0.0))
		_goblet(k, xf, P["cream"] if sg < 0.0 else P["red"], P["teal"] if sg < 0.0 else P["gold"])
		if sg < 0.0:
			k.halo(xf * Vector3(-0.02, 0.58, 0.0), xf.basis * Vector3(0.12, 1.0, 0.25), 0.15, 0.021, P["gold"])
		else:
			k.horns(Transform3D(xf.basis, xf * Vector3(0.0, 0.4, 0.0)), 0.25, P["horn"], 0.34)
	k.m(SH.GILT)
	for i in 3:
		var a := (i - 1) * 0.5
		var d := Vector3(sin(a), cos(a), 0.0)
		var c := foot + Vector3(0.0, 0.5, 0.0)
		k.beam(c + d * 0.08, c + d * 0.2, 0.022, 0.022, P["gold"], false, Vector3.BACK, 0.005)


# Down below they keep the other side's halo on one horn.
static func _trophy(k, P: Dictionary) -> void:
	var foot := SIGN + Vector3(0.0, 0.33, -0.005)
	_goblet(k, Transform3D(Basis().scaled(Vector3.ONE * 1.25), foot), P["red"], P["coral"])
	k.horns(Transform3D(Basis(), foot + Vector3(0.0, 0.5, 0.0)), 0.5, P["horn"], 0.32, 10)
	k.halo(foot + Vector3(0.375, 0.76, 0.0), Vector3(-0.5, 1.0, 0.35), 0.17, 0.02, P["gold"])
