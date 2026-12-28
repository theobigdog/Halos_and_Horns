# Basketball hoops (the Running List, Dec 21): two "building" kinds, structures you can't be.
#   "hoop_wall"  a backboard, rim and net on steel arms that bolt to a wall: its back is flat at z = 0 (as the wall sconces and
#                hooks are), so set it against a building and Shift + arrow slides it up to the wall. Its origin is on the floor
#                under it, so standing on the ground it is at the real height (the rim 3.05 m up).
#   "hoop_pole"  the same board on arms off a pole set in the ground.
# Front +z, four looks (LOOKS). The net is geometry: cords (or chains) knotted in diamonds, nothing that moves. Built with
# fine_kit.gd's materials as the props are; solid where it looks solid (pole, arms, board, rim), the net is not.
# Two solid bodies: "Body" is what stands on the ground or the wall, "Head" the board, its arms and the ring. A ball goes by
# hoop_play.gd instead of the head's boxes (meta "hoop": _lines()), so it drops through the ring and the net.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const SS = preload("res://scripts/sports_shapes.gd")
const Play = preload("res://scripts/hoop_play.gd")

const KINDS := {"hoop_wall": "Basketball hoop (on a wall)", "hoop_pole": "Basketball hoop on a pole"}
const LOOKS := ["Glass board, orange rim, white net", "White steel board, chain net", "Old plywood board, frayed net", "Hellish: charred board, red-hot rim, chains"]

const RIM_Y := 3.05          # the rim's top, as a real one
const BOARD := Vector2(1.83, 1.07)
const BOARD_LOW := 2.9       # the board's foot
const BOARD_TH := 0.035
const RIM_R := 0.2286        # inside
const RIM_T := 0.009         # the rod's radius
const RIM_OUT := 0.152       # from the board's face to the rim's inside
const NET_LONG := 0.43
const BACK := {"hoop_wall": 0.62, "hoop_pole": 0.85}   # the board's back, out from the wall or the pole's middle

static var _cache := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind := "") -> Array:
	return LOOKS


static func size(kind: String) -> Vector3:
	return _built(kind, 0)[2]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS.size() - 1)
	var c: Array = _built(kind, look)
	var root := Node3D.new()
	root.name = "Hoop"
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.position = c[3]
		mi.material_override = FK.material(e[0])
		FK.dress(mi, e[0])
		root.add_child(mi)
	var bodies := {}
	for part: String in ["Body", "Head"]:
		var body := StaticBody3D.new()
		body.name = part
		body.position = c[3]
		body.collision_layer = 1
		root.add_child(body)
		bodies[part] = body
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		(bodies["Head" if s.size() > 2 else "Body"] as StaticBody3D).add_child(cs)
	root.set_meta("hoop", _lines(kind, c[3]))
	root.add_to_group(Play.GROUP)
	return root


# Its lines, for a ball (hoop_play.gd): the ring (its middle, R to the middle of the rod, t the rod's radius), the net (how
# long, how wide at its foot), plates [middle, along, up, half sizes, roundness], bars [from, to, radius]; "gap": how far
# apart the arms behind the board are, "ridge" over them.
static func _lines(kind: String, at: Vector3) -> Dictionary:
	var D: float = BACK[kind]
	var F := D + BOARD_TH
	var ring := at + Vector3(0, RIM_Y - RIM_T, F + RIM_OUT + RIM_R + RIM_T)
	var bars := []
	for y: float in [3.12, 3.62]:
		bars.append([at + Vector3(-0.5, y, D - 0.03), at + Vector3(0.5, y, D - 0.03), 0.025])
	var ax: float = 0.28 if kind == "hoop_wall" else 0.12
	var from := 0.03 if kind == "hoop_wall" else 0.07
	var low := 2.58 if kind == "hoop_wall" else 2.72
	for sx: float in [-ax, ax]:
		bars.append([at + Vector3(sx, 3.62, from), at + Vector3(sx, 3.62, D - 0.05), 0.025])
		bars.append([at + Vector3(sx, low, from), at + Vector3(sx, 3.12, D - 0.05), 0.0225])
	for sx: float in [-0.05, 0.05]:   # (the ring's bracket)
		bars.append([at + Vector3(sx, RIM_Y - 0.14, F), at + Vector3(sx, RIM_Y - RIM_T * 2.0, F + RIM_OUT + 0.01), 0.008])
	var back := at + Vector3(0, RIM_Y + 0.1, F)
	var out := Vector3(0, -0.1 - RIM_T, RIM_OUT)
	var over := 3.78 if kind == "hoop_wall" else 3.72
	return {"ring": ring, "R": RIM_R + RIM_T, "t": RIM_T, "net": NET_LONG, "foot": 0.162, "wide": BOARD.x * 0.5, "front": ring.z + RIM_R + RIM_T * 2.0,
			"board": [at + Vector3(0, BOARD_LOW + BOARD.y * 0.5, D + BOARD_TH * 0.5), Vector3.RIGHT, Vector3.UP, (BOARD - Vector2.ONE * BOARD_TH) * 0.5, BOARD_TH * 0.5],
			"slope": [back + out * 0.5, Vector3.RIGHT, out.normalized(), Vector2(0.1, out.length() * 0.5), 0.0],
			"top": at + (Vector3(0, BOARD_LOW + BOARD.y, D + BOARD_TH * 0.5) if kind == "hoop_wall" else Vector3(0, 3.76, 0)),   # (hoop_cheer.gd)
			"bars": bars, "gap": ax * 2.0 - 0.05, "ridge": [at + Vector3(0, over, from), at + Vector3(0, over, D), 0.06]}


# [[bucket, mesh], ...], [[shape, transform], ...], size
static func _built(kind: String, look: int) -> Array:
	var key := "%s%d" % [kind, look]
	if _cache.has(key):
		return _cache[key]
	var k := {}
	var shapes := []
	_build(k, shapes, kind, look)
	var meshes := []
	var names := k.keys()
	names.sort()
	var box := AABB()
	var first := true
	for b: String in names:
		if b[0] != "x":
			continue
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() == 0:
			continue
		for v in mesh.get_faces():
			box = AABB(v, Vector3.ZERO) if first else box.expand(v)
			first = false
		meshes.append([b, mesh])
	# (x is centred already; the wall one keeps its back at z = 0, the pole one is centred over its footprint)
	var shift := Vector3(-box.get_center().x, 0, 0 if kind == "hoop_wall" else -box.get_center().z)
	var sz := Vector3(box.size.x, box.end.y, box.end.z if kind == "hoop_wall" else box.size.z)
	_cache[key] = [meshes, shapes, sz, shift]
	return _cache[key]


# ---------------------------------------------------------------- the parts

static func _s(k: Dictionary, b: String) -> SurfaceTool:
	return FK.s(k, b)


# A squared bar from a to b, w across (toward `side`), d the other way, its edges rounded.
static func _bar(k: Dictionary, b: String, a: Vector3, e: Vector3, w: float, d: float, col: Color, side := Vector3.RIGHT, r := 0.006) -> void:
	var y := (e - a).normalized()
	var x := side - y * side.dot(y)
	if x.length() < 0.05:
		x = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP)
	x = x.normalized()
	FK.chunk(_s(k, b), (a + e) * 0.5, Vector3(w, a.distance_to(e), d), r, col, Basis(x, y, x.cross(y)), MS._h(a.x * 3.1 + e.y * 7.7 + a.z), 2)


# (`head`: part of the hoop's head, not of what holds it up: make())
static func _box(shapes: Array, c: Vector3, s: Vector3, b := Basis(), head := false) -> void:
	var bs := BoxShape3D.new()
	bs.size = s
	shapes.append([bs, Transform3D(b, c), true] if head else [bs, Transform3D(b, c)])


# A bar's solid, along a to e.
static func _bar_box(shapes: Array, a: Vector3, e: Vector3, w: float) -> void:
	var y := (e - a).normalized()
	var x := Vector3.RIGHT - y * Vector3.RIGHT.dot(y)
	x = x.normalized() if x.length() > 0.05 else y.cross(Vector3.BACK)
	_box(shapes, (a + e) * 0.5, Vector3(w, a.distance_to(e), w), Basis(x, y, x.cross(y)).orthonormalized(), true)


# What each look is made of: [mount bucket, mount colour, rim bucket, rim colour, net bucket, net colour, net radius]
static func _mats(look: int) -> Array:
	match look:
		1: return ["x_steel", Color(0.66, 0.67, 0.68, 0.15), "x_paint", Color(0.9, 0.33, 0.07, 0.75), "x_steel", Color(0.7, 0.71, 0.73, 0.3), 0.0034]
		2: return ["x_paint", Color(0.3, 0.32, 0.3, 0.2), "x_paint", Color(0.8, 0.32, 0.1, 0.1), "x_rope", Color(0.8, 0.78, 0.71, 0.1), 0.0034]
		3: return ["x_iron", Color(0.16, 0.15, 0.15, 0.7), "x_hot", Color(0.8, 0.3, 0.1, 0.6), "x_iron", Color(0.12, 0.11, 0.11, 0.85), 0.0036]
	return ["x_paint", Color(0.18, 0.19, 0.2, 0.6), "x_paint", Color(0.92, 0.36, 0.06, 0.8), "x_rope", Color(0.96, 0.96, 0.94, 0.3), 0.0032]


static func _build(k: Dictionary, shapes: Array, kind: String, look: int) -> void:
	var m := _mats(look)
	var D: float = BACK[kind]
	var F := D + BOARD_TH
	var mid_y := BOARD_LOW + BOARD.y * 0.5
	_board(k, look, D)
	_box(shapes, Vector3(0, mid_y, D + BOARD_TH * 0.5), Vector3(BOARD.x, BOARD.y, BOARD_TH), Basis(), true)
	# the frame on the board's back the arms hold
	for y: float in [3.12, 3.62]:
		_bar(k, m[0], Vector3(-0.5, y, D - 0.03), Vector3(0.5, y, D - 0.03), 0.05, 0.05, m[1], Vector3.UP)
	for sx: float in [-0.46, 0.46]:
		_bar(k, m[0], Vector3(sx, 3.05, D - 0.03), Vector3(sx, 3.7, D - 0.03), 0.045, 0.04, m[1], Vector3.RIGHT)
	_rim(k, shapes, look, F)
	_net(k, look, F)
	if kind == "hoop_wall":
		for sx: float in [-0.28, 0.28]:
			_bar(k, m[0], Vector3(sx, 2.5, 0.016), Vector3(sx, 3.72, 0.016), 0.08, 0.032, m[1], Vector3.RIGHT)   # (the wall plate)
			_box(shapes, Vector3(sx, 3.11, 0.016), Vector3(0.08, 1.22, 0.032))
			for y: float in [2.6, 3.06, 3.62]:
				MS._nail(k, Vector3(sx, y, 0.034), Vector3.BACK, 0.014)
			_bar(k, m[0], Vector3(sx, 3.62, 0.03), Vector3(sx, 3.62, D - 0.05), 0.05, 0.05, m[1], Vector3.RIGHT)
			_bar_box(shapes, Vector3(sx, 3.62, 0.03), Vector3(sx, 3.62, D - 0.05), 0.05)
			_bar(k, m[0], Vector3(sx, 2.58, 0.03), Vector3(sx, 3.12, D - 0.05), 0.045, 0.045, m[1], Vector3.RIGHT)
			_bar_box(shapes, Vector3(sx, 2.58, 0.03), Vector3(sx, 3.12, D - 0.05), 0.045)
		return
	# the pole, its foot, the arms off it
	var top := 3.72
	match look:
		2:   # an old wooden post, its top cut on a slope
			FK.chunk(_s(k, "x_wood"), Vector3(0, top * 0.5, 0), Vector3(0.15, top, 0.15), 0.012, Color(0.44, 0.33, 0.22), Basis(), 0.4, 2)
			_box(shapes, Vector3(0, top * 0.5, 0), Vector3(0.15, top, 0.15))
		3:
			FK.chunk(_s(k, "x_iron"), Vector3(0, top * 0.5, 0), Vector3(0.13, top, 0.13), 0.01, m[1], Basis(), 0.4, 2)
			_box(shapes, Vector3(0, top * 0.5, 0), Vector3(0.13, top, 0.13))
			for y: float in [0.5, 1.4, 2.3]:   # iron bands with spikes
				FK.chunk(_s(k, "x_iron"), Vector3(0, y, 0), Vector3(0.16, 0.05, 0.16), 0.008, m[1], Basis(), 0.41, 2)
				for i in 4:
					var d := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0))
					MS._turn(_s(k, "x_iron"), Transform3D(MS._to(d), Vector3(0, y, 0) + d * 0.075), [[0.0, 0.0, m[1]], [0.02, 0.0], [0.0, 0.07]], 6)
		_:
			var col: Color = m[1] if look == 0 else Color(0.66, 0.67, 0.68, 0.15)
			MS._turn(_s(k, m[0]), Transform3D(), [[0.0, 0.0, col], [0.075, 0.0], [0.075, top], [0.06, top + 0.012], [0.0, top + 0.016]], 20, 0.4)
			_box(shapes, Vector3(0, top * 0.5, 0), Vector3(0.15, top, 0.15))
			MS._turn(_s(k, "x_stone"), Transform3D(), [[0.0, -0.02, Color(0.62, 0.61, 0.58)], [0.26, -0.02], [0.27, 0.02], [0.24, 0.035], [0.0, 0.035]], 24, 0.5)   # (the footing)
			MS._turn(_s(k, m[0]), Transform3D(), [[0.0, 0.0, col], [0.095, 0.0], [0.095, 0.09], [0.08, 0.1], [0.0, 0.1]], 20, 0.41)
			if look == 0:   # the padding
				FK.chunk(_s(k, "x_plastic"), Vector3(0, 1.05, 0), Vector3(0.22, 1.7, 0.22), 0.05, Color(0.1, 0.22, 0.55, 0.3), Basis(), 0.42, 3)
				_box(shapes, Vector3(0, 1.05, 0), Vector3(0.22, 1.7, 0.22))
	for sx: float in [-0.12, 0.12]:
		var ax := 0.08 if look == 2 else 0.07
		_bar(k, m[0], Vector3(sx, 3.62, ax), Vector3(sx, 3.62, D - 0.05), 0.05, 0.05, m[1], Vector3.RIGHT)
		_bar_box(shapes, Vector3(sx, 3.62, ax), Vector3(sx, 3.62, D - 0.05), 0.05)
		_bar(k, m[0], Vector3(sx, 2.72, ax), Vector3(sx, 3.12, D - 0.05), 0.045, 0.045, m[1], Vector3.RIGHT)
		_bar_box(shapes, Vector3(sx, 2.72, ax), Vector3(sx, 3.12, D - 0.05), 0.045)
		MS._nail(k, Vector3(sx + signf(sx) * 0.026, 3.62, ax + 0.02), Vector3(signf(sx), 0, 0), 0.012)
		MS._nail(k, Vector3(sx + signf(sx) * 0.024, 2.74, ax + 0.02), Vector3(signf(sx), 0, 0), 0.012)


# The board: its face at z = back + BOARD_TH, the target box over the rim and a line round the edge.
static func _board(k: Dictionary, look: int, back: float) -> void:
	var c := Vector3(0, BOARD_LOW + BOARD.y * 0.5, back + BOARD_TH * 0.5)
	var face := back + BOARD_TH
	var line_b := "x_paint"
	var line_c := Color(0.96, 0.96, 0.95, 0.55)
	match look:
		0:   # glass in an aluminium frame
			FK.chunk(_s(k, "x_glass"), c, Vector3(BOARD.x - 0.06, BOARD.y - 0.06, 0.014), 0.003, Color(0.78, 0.88, 0.92, 0.05), Basis(), 0.5, 2)
			var fr := Color(0.72, 0.73, 0.75, 0.25)
			var h := BOARD * 0.5
			for e: Array in [[Vector3(-h.x, -h.y + 0.02, 0), Vector3(h.x, -h.y + 0.02, 0)], [Vector3(-h.x, h.y - 0.02, 0), Vector3(h.x, h.y - 0.02, 0)],
					[Vector3(-h.x + 0.02, -h.y + 0.04, 0), Vector3(-h.x + 0.02, h.y - 0.04, 0)], [Vector3(h.x - 0.02, -h.y + 0.04, 0), Vector3(h.x - 0.02, h.y - 0.04, 0)]]:
				_bar(k, "x_steel", c + e[0], c + e[1], 0.04, BOARD_TH, fr, Vector3.UP if absf((e[1] - e[0]).x) < 0.01 else Vector3.BACK, 0.004)
			face = c.z + 0.007
		1:
			FK.chunk(_s(k, "x_paint"), c, Vector3(BOARD.x, BOARD.y, BOARD_TH), 0.012, Color(0.93, 0.93, 0.91, 0.6), Basis(), 0.5, 2)
			line_c = Color(0.86, 0.22, 0.08, 0.6)
		2:   # plywood, its edges gone grey, the paint worn
			FK.chunk(_s(k, "x_plank"), c, Vector3(BOARD.x, BOARD.y, BOARD_TH), 0.006, Color(0.66, 0.54, 0.38), Basis(), 0.5, 2)
			line_c = Color(0.88, 0.86, 0.8, 0.05)
		3:   # charred planks, the lines glowing like embers
			for i in 6:
				var y := BOARD_LOW + BOARD.y * (i + 0.5) / 6.0
				FK.chunk(_s(k, "x_plank"), Vector3(0, y, c.z), Vector3(BOARD.x, BOARD.y / 6.0 - 0.006, BOARD_TH), 0.006, Color(0.12, 0.095, 0.085).lightened(0.05 * MS._h(i)), Basis(), MS._h(i, 0.3), 2)
			line_b = "x_hot"
			line_c = Color(0.9, 0.3, 0.08, 0.5)
	var lw := 0.05
	var z := face + 0.002
	var rect := func(x0: float, y0: float, x1: float, y1: float) -> void:
		for e: Array in [[Vector3(x0, y0 + lw * 0.5, z), Vector3(x1, y0 + lw * 0.5, z)], [Vector3(x0, y1 - lw * 0.5, z), Vector3(x1, y1 - lw * 0.5, z)],
				[Vector3(x0 + lw * 0.5, y0 + lw, z), Vector3(x0 + lw * 0.5, y1 - lw, z)], [Vector3(x1 - lw * 0.5, y0 + lw, z), Vector3(x1 - lw * 0.5, y1 - lw, z)]]:
			var a: Vector3 = e[0]
			var b: Vector3 = e[1]
			var along := b - a
			var s := Vector3(absf(along.x), lw, 0.004) if absf(along.x) > 0.01 else Vector3(lw, absf(along.y), 0.004)
			FK.chunk(_s(k, line_b), (a + b) * 0.5, s, 0.0015, line_c, Basis(), 0.6, 1)
	rect.call(-0.295, RIM_Y, 0.295, RIM_Y + 0.45)   # (the box over the rim)
	if look != 0:
		rect.call(-BOARD.x * 0.5 + 0.03, BOARD_LOW + 0.03, BOARD.x * 0.5 - 0.03, BOARD_LOW + BOARD.y - 0.03)
	else:
		rect.call(-BOARD.x * 0.5 + 0.045, BOARD_LOW + 0.045, BOARD.x * 0.5 - 0.045, BOARD_LOW + BOARD.y - 0.045)


# The ring on its bracket: a plate on the board, a flange out to the ring, a brace under it.
static func _rim(k: Dictionary, shapes: Array, look: int, face: float) -> void:
	var m := _mats(look)
	var c := Vector3(0, RIM_Y - RIM_T, face + RIM_OUT + RIM_R + RIM_T)
	var flat := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c)
	SS._torus(_s(k, m[2]), flat, RIM_R + RIM_T, RIM_T, m[3], 48, 8, 0.55)
	var bc: Color = m[3].darkened(0.1)
	FK.chunk(_s(k, m[2]), Vector3(0, RIM_Y - 0.07, face + 0.006), Vector3(0.2, 0.16, 0.012), 0.004, bc, Basis(), 0.56, 1)
	for sx: float in [-0.05, 0.05]:
		_bar(k, m[2], Vector3(sx, RIM_Y - RIM_T, face + 0.01), Vector3(sx, RIM_Y - RIM_T, face + RIM_OUT + 0.012), 0.012, 0.018, bc, Vector3.RIGHT, 0.003)
		_bar(k, m[2], Vector3(sx, RIM_Y - 0.14, face + 0.01), Vector3(sx, RIM_Y - RIM_T * 2.0, face + RIM_OUT + 0.01), 0.012, 0.012, bc, Vector3.RIGHT, 0.003)
	for i in 12:   # the net's little hooks under the ring
		var a := TAU * (i + 0.5) / 12.0
		var p := c + Vector3(cos(a), 0, sin(a)) * (RIM_R + RIM_T)
		SS._torus(_s(k, m[2]), Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, -0.012, 0)), 0.008, 0.0022, bc, 8, 4, 0.57)
	_box(shapes, Vector3(0, RIM_Y - 0.07, face + 0.08), Vector3(0.2, 0.14, 0.16), Basis(), true)
	# (the ring itself, in short straight pieces. They reach 6 cm further in than the rod: a demon's own round foot, a hair
	# too wide for the ring, sank into it to the waist and hung there, on nothing it could jump off. No matter to a ball)
	for i in 12:
		var a := TAU * i / 12.0
		var p := c + Vector3(cos(a), 0, sin(a)) * (RIM_R + RIM_T - 0.03)
		_box(shapes, p, Vector3(0.13, 0.025, 0.085), Basis(Vector3.UP, -a + PI * 0.5), true)


# The net: knotted in diamonds from twelve hooks, narrowing toward its foot, a little wider again at the bottom.
static func _net(k: Dictionary, look: int, face: float) -> void:
	var m := _mats(look)
	var c := Vector3(0, RIM_Y - RIM_T - 0.012, face + RIM_OUT + RIM_R + RIM_T)
	var rows := 5
	var node := func(row: int, j: int) -> Vector3:
		var f := float(row) / rows
		var r := lerpf(RIM_R + RIM_T, 0.15, sin(f * PI * 0.5)) + 0.012 * smoothstep(0.75, 1.0, f)
		var a := TAU * (j + 0.5 + 0.5 * row) / 12.0
		return c + Vector3(cos(a) * r, -NET_LONG * f * (1.0 - 0.06 * f), sin(a) * r)
	var st := _s(k, m[4])
	for row in rows:
		for j in 12:
			for dj: int in [0, -1]:
				if look == 2 and row >= 2 and MS._h(row * 12.0 + j * 2.0 + dj, 0.8) < 0.16:
					continue   # (frayed: a few cords gone near the bottom)
				var a: Vector3 = node.call(row, j)
				var b: Vector3 = node.call(row + 1, posmod(j + dj, 12))
				var sag := (a + b) * 0.5 + Vector3(0, -0.006, 0) + (Vector3((a + b).x * 0.5 - c.x, 0, (a + b).z * 0.5 - c.z)).normalized() * 0.004
				FK.sweep(st, [a, sag, b], [m[6], m[6], m[6]], m[5], 4, 0.6 + 0.01 * j, Vector3.UP, false)
	if look == 2:   # (and the bottom row's loose ends hang a little lower)
		for j in 12:
			if MS._h(j, 0.9) < 0.5:
				var a: Vector3 = node.call(rows, j)
				FK.sweep(st, [a, a + Vector3(0.004, -0.05 - 0.04 * MS._h(j, 0.2), 0.003)], [m[6], m[6] * 0.7], m[5], 4, 0.7, Vector3.RIGHT, true)
