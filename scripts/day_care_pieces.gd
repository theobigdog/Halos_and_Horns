# The giant nursery of the map Cherub Day Care: its papered wall, building blocks, a crib, a toy chest one climbs into, a bookcase whose
# books are stairs, a wooden railway and its train, a mobile. "building" kinds, structures you can't be. Everything was ordered in size
# "Almighty", about six and a half times too big for a cherub, so a player is as tall as a mouse here.
# Shapes: day_care_shapes.gd, materials: day_care_shaders.gd; day_pieces.gd is the door the game asks at.
# Origin the bottom middle, front +z, but: dc_wall's is the foot of its papered face (it goes on 0.5 m behind that; the mouse holes 1.6 m),
# a curved track's is the middle of its bend, and dc_mobile hangs from its own. What is solid is laid out here, by hand.
extends RefCounted

const Shapes = preload("res://scripts/day_care_shapes.gd")
const Mats = preload("res://scripts/day_care_shaders.gd")

const KINDS := {
	"dc_wall": "Giant nursery wall (and its floor, its ceiling)", "dc_block": "Giant building block", "dc_crib": "Giant crib", "dc_toy_chest": "Giant toy chest (climb in)",
	"dc_bookcase": "Giant bookcase (climb the books)", "dc_track": "Giant toy railway track", "dc_train": "Giant toy train", "dc_mobile": "Giant nursery mobile (hangs from a ceiling)",
}
const SIZES := {
	"dc_wall": Vector3(11.0, 14.0, 1.2), "dc_block": Vector3(4.0, 2.0, 2.0), "dc_crib": Vector3(10.9, 8.8, 6.3), "dc_toy_chest": Vector3(9.2, 9.1, 6.4),
	"dc_bookcase": Vector3(9.6, 9.2, 2.7), "dc_track": Vector3(6.0, 0.2, 2.4), "dc_train": Vector3(5.2, 3.2, 2.2), "dc_mobile": Vector3(8.0, 4.7, 8.0),
}
const LOOKS := {
	"dc_wall": ["Wallpaper", "Window, curtains open", "Door (shut)", "Two mouse holes (demons only)", "Moon night light", "Window, curtains drawn", "Ceiling, a painted sky", "Floor boards"],
	"dc_block": ["Cube, halo", "Cube, star", "Cube, moon", "Cube, cloud", "Pillar", "Arch", "Plank", "Ramp"],
	"dc_crib": ["White, lilac quilt", "Mint, blue quilt"], "dc_toy_chest": ["Sky blue", "Rose"], "dc_bookcase": ["Cream", "Lilac"],
	"dc_track": ["Straight", "Bend"], "dc_train": ["Engine", "Open wagon", "Flat wagon", "Guard's van"],
}

static var _built := {}    # kind#look -> [[name, mesh], ...]
static var _solids := {}   # kind#look -> [[shape, where], ...]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	match kind:
		"dc_wall": return ["Fences/pillars/walls"]
		"dc_crib", "dc_toy_chest", "dc_bookcase": return ["Furniture"]
		"dc_mobile": return ["Decorations"]
	return ["Playground"]


static func materials() -> Array:
	return Mats.materials()


static func make(kind: String, look := 0) -> Node3D:
	var key := "%s#%d" % [kind, look]
	if not _built.has(key):
		_built[key] = Shapes.build(kind, look)
	if not _solids.has(key):
		_solids[key] = solids(kind, look)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for e: Array in _built[key]:
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		Mats.dress(mi, e[0])
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	for s: Array in _solids[key]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	root.add_child(body)
	return root


# ---------------------------------------------------------------- what is solid

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	return _boxc(Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)))


static func _boxc(c: Vector3, s: Vector3, bas := Basis()) -> Array:
	var b := BoxShape3D.new()
	b.size = s
	return [b, Transform3D(bas, c)]


static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Transform3D()]


# An outline in x, y, from z0 to z1.
static func _prism(outline: Array, z0: float, z1: float) -> Array:
	var pts := []
	for p: Vector2 in outline:
		pts.append(Vector3(p.x, p.y, z0))
		pts.append(Vector3(p.x, p.y, z1))
	return _hull(pts)


static func _drum(r: float, y0: float, y1: float, at := Vector3.ZERO, n := 16) -> Array:
	var pts := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		var d := Vector3(cos(a), 0, sin(a)) * r
		pts.append(at + d + Vector3.UP * y0)
		pts.append(at + d + Vector3.UP * y1)
	return _hull(pts)


# What is left of a rectangle round an arched opening (its middle cx, half width r, foot y0, crown y1), up to `top` and out to `edge` either side.
static func _round_arch(cx: float, r: float, y0: float, y1: float, top: float, edge: float, z0: float, z1: float, n := 8) -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		if edge > r:
			out.append(_box(cx + s * r, cx + s * edge, y0, top, z0, z1))
	var spring := y1 - r
	for i in n:
		var a := Vector2(cos(PI * i / n), sin(PI * i / n)) * r + Vector2(cx, spring)
		var b := Vector2(cos(PI * (i + 1) / n), sin(PI * (i + 1) / n)) * r + Vector2(cx, spring)
		out.append(_prism([a, b, Vector2(b.x, top), Vector2(a.x, top)], z0, z1))
	return out


static func solids(kind: String, look := 0) -> Array:
	match kind:
		"dc_wall": return _wall(look)
		"dc_block": return _block(look)
		"dc_crib": return _crib()
		"dc_toy_chest": return _chest()
		"dc_bookcase": return _bookcase()
		"dc_track": return _track(look)
		"dc_train": return _train(look)
		"dc_mobile": return _mobile()
	return []


static func _wall(look: int) -> Array:
	var x := Shapes.W * 0.5
	if look == 6:
		return [_box(-x, x, 0.0, Shapes.LID, -x, x)]
	if look == 7:
		return [_box(-x, x, 0.0, Shapes.BOARD, -x, x)]
	var h := Shapes.H
	var out := []
	if look in [1, 5]:
		var r: Rect2 = Shapes.WIN
		out = [_box(-x, r.position.x, 0, h, -0.5, 0), _box(r.end.x, x, 0, h, -0.5, 0), _box(r.position.x, r.end.x, 0, r.position.y, -0.5, 0), _box(r.position.x, r.end.x, r.end.y, h, -0.5, 0),
			_box(r.position.x, r.end.x, r.position.y, r.end.y, -0.5, -0.17),                                  # the sashes and their panes
			_box(-r.end.x - 0.75, r.end.x + 0.75, r.position.y - 0.22, r.position.y, -0.5, 1.26)]             # the sill
	elif look == 3:
		var dw: float = Shapes.DEN.x * 0.5
		var dh: float = Shapes.DEN.y
		var zb: float = -0.1 - Shapes.DEN.z
		var r: float = Shapes.HOLE.x * 0.5
		out = [_box(-x, -dw, 0, h, -0.5, 0), _box(dw, x, 0, h, -0.5, 0), _box(-dw, dw, dh, h, -0.5, 0), _box(-dw, dw, Shapes.BASE, dh, -0.1, 0),
			_box(-dw - 0.3, dw + 0.3, 0, dh + 0.3, zb - 0.3, zb), _box(-dw - 0.3, dw + 0.3, dh, dh + 0.3, zb, -0.5),
			_box(-dw - 0.3, -dw, 0, dh, zb, -0.5), _box(dw, dw + 0.3, 0, dh, zb, -0.5), _box(-dw, dw, 0, 0.012, zb, 0.2),
			_box(-0.65, 0.65, 0.0, 0.41, zb, zb + 0.77),                                                     # the matchbox bed
			_box(-dw, Shapes.HOLES[0] - 0.8, 0, Shapes.BASE, -0.1, 0.2), _box(Shapes.HOLES[0] + 0.8, Shapes.HOLES[1] - 0.8, 0, Shapes.BASE, -0.1, 0.2), _box(Shapes.HOLES[1] + 0.8, dw, 0, Shapes.BASE, -0.1, 0.2)]
		for hx: float in Shapes.HOLES:
			out.append_array(_round_arch(hx, r, 0.0, Shapes.HOLE.y, Shapes.BASE, 0.8, -0.1, 0.2, 6))
		out.append_array([_box(-x, -dw, 0, Shapes.BASE, 0, 0.18), _box(dw, x, 0, Shapes.BASE, 0, 0.18), _box(-x, x, 4.1, Shapes.RAIL, 0, 0.2)])
		return out
	else:
		out = [_box(-x, x, 0, h, -0.5, 0)]
	if look == 2:
		var dx: float = Shapes.DOOR.x * 0.5
		for s: float in [-1.0, 1.0]:
			out.append(_box(s * dx, s * (dx + 0.6), 0, Shapes.DOOR.y + 0.65, 0, 0.27))
			out.append(_box(s * (dx + 0.55), s * x, 0, Shapes.BASE, 0, 0.18))
			out.append(_box(s * (dx + 0.55), s * x, 4.1, Shapes.RAIL, 0, 0.2))
		out.append(_box(-dx - 0.75, dx + 0.75, Shapes.DOOR.y, Shapes.DOOR.y + 0.65, 0, 0.31))
		out.append(_drum(0.34, 4.96, 5.64, Vector3(-dx + 0.42, 0, 0.45), 10))
	else:
		out.append(_box(-x, x, 0, Shapes.BASE, 0, 0.18))
		out.append(_box(-x, x, 4.1, Shapes.RAIL, 0, 0.2))
	if look == 4:
		out.append(_box(-0.75, 0.75, 1.4, 3.7, 0, 0.18))
		out.append(_hull([Vector3(-1.2, 2.2, 0.0), Vector3(-0.3, 1.55, 0.0), Vector3(0.9, 1.75, 0.0), Vector3(1.4, 2.5, 0.0), Vector3(-1.45, 3.3, 0.0), Vector3(-1.0, 4.2, 0.0), Vector3(-0.3, 4.6, 0.0),
				Vector3(-1.2, 2.2, 0.86), Vector3(-0.3, 1.55, 0.86), Vector3(0.9, 1.75, 0.86), Vector3(1.4, 2.5, 0.86), Vector3(-1.45, 3.3, 0.86), Vector3(-1.0, 4.2, 0.86), Vector3(-0.3, 4.6, 0.86)]))
	return out


static func _block(look: int) -> Array:
	match look:
		4: return [_drum(0.93, 0.0, 0.35), _drum(0.79, 0.35, 1.65), _drum(0.93, 1.65, 2.0)]
		5: return _round_arch(0.0, 1.25, 0.0, 1.25, 2.0, 2.0, -1.0, 1.0, 10)
		6: return [_box(-3, 3, 0, 0.5, -1, 1)]
		7: return [_prism([Vector2(-2, 0), Vector2(-2, 0.1), Vector2(1.88, 2.0), Vector2(2, 2.0), Vector2(2, 0)], -1.0, 1.0)]
	return [_box(-1, 1, 0, 2, -1, 1)]


static func _crib() -> Array:
	var hx: float = Shapes.CRIB.x * 0.5 - 0.27
	var hz: float = Shapes.CRIB.z * 0.5 - 0.27
	var out := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			out.append(_boxc(Vector3(sx * hx, 3.95, sz * hz), Vector3(0.52, 7.9, 0.52)))
			out.append(_drum(0.34, 7.9, 8.5, Vector3(sx * hx, 0, sz * hz), 10))
	for sz: int in [1, -1]:
		var z := sz * hz
		out.append(_box(-hx, hx, 2.38, 2.83, z - 0.17, z + 0.17))
		out.append(_box(-hx, hx, 7.13, 7.47, z - 0.22, z + 0.22))
		for i in Shapes.BARS:
			if not i in Shapes.GONE[sz]:
				var c := CylinderShape3D.new()
				c.radius = 0.13
				c.height = 4.4
				out.append([c, Transform3D(Basis(), Vector3((i - (Shapes.BARS - 1) * 0.5) * Shapes.BAR_STEP, 5.0, z))])
	for sx: float in [-1.0, 1.0]:
		var up := 6.6 if sx < 0 else 5.4
		out.append(_box(sx * hx - 0.14, sx * hx + 0.14, 2.38, up - 0.9, -hz, hz))
		out.append(_box(sx * hx - 0.14, sx * hx + 0.14, up - 0.9, up - 0.3, -hz * 0.62, hz * 0.62))
		out.append(_box(sx * hx - 0.14, sx * hx + 0.14, up - 0.3, up + 0.02, -hz * 0.22, hz * 0.22))
	out.append(_box(-hx + 0.3, hx - 0.3, 2.38, Shapes.BED, -hz + 0.22, hz - 0.22))
	var mx := hx - 0.32
	out.append(_hull([Vector3(-mx + 0.35, Shapes.BED, -1.5), Vector3(-mx + 0.35, Shapes.BED, 1.7), Vector3(-mx + 2.35, Shapes.BED, -1.5), Vector3(-mx + 2.35, Shapes.BED, 1.7),
			Vector3(-mx + 0.7, Shapes.BED + 0.74, -1.0), Vector3(-mx + 0.7, Shapes.BED + 0.74, 1.2), Vector3(-mx + 2.0, Shapes.BED + 0.74, -1.0), Vector3(-mx + 2.0, Shapes.BED + 0.74, 1.2)]))   # the pillow
	out.append(_box(0.35, mx - 0.35, Shapes.BED, Shapes.BED + 0.12, -hz + 0.45, hz - 0.45))   # the quilt
	out.append(_box(3.3, 4.77, 3.75, 7.62, hz + 0.18, hz + 0.36))                             # ...and the one over the rail
	out.append(_box(3.3, 4.77, 5.0, 7.62, hz - 0.36, hz + 0.18))
	return out


static func _chest() -> Array:
	const T := 0.34
	var hx: float = Shapes.CHEST.x * 0.5
	var hz: float = Shapes.CHEST.z * 0.5
	var h: float = Shapes.CHEST.y
	var f: float = Shapes.CHEST_FLOOR
	var a: Vector3 = Shapes.ARCH
	var out := [_box(-hx + 0.1, hx - 0.1, f - 0.2, f + 0.03, -hz + 0.1, hz - 0.05),
		_box(-hx, hx, f, h + 0.1, -hz, -hz + T), _box(-hx, -hx + T, f, h + 0.1, -hz, hz), _box(hx - T, hx, f, h + 0.1, -hz, hz),
		_box(-hx, hx, h - 0.16, h + 0.1, hz - 0.48, hz + 0.08), _box(-hx, hx, h - 0.16, h + 0.1, -hz - 0.05, -hz + 0.48),
		_box(-hx - 0.05, -hx + 0.48, h - 0.16, h + 0.1, -hz, hz), _box(hx - 0.48, hx + 0.05, h - 0.16, h + 0.1, -hz, hz)]
	for s: float in [-1.0, 1.0]:
		out.append_array(_round_arch(s * a.z, a.x * 0.5, f, f + a.y, h - 0.1, a.x * 0.5, hz - T, hz, 8))
		out.append(_box(s * (a.z + a.x * 0.5), s * hx, f, h - 0.1, hz - T, hz))
		for sz: float in [-1.0, 1.0]:
			out.append(_box(s * hx, s * (hx - 0.95), 0, f - 0.1, sz * hz, sz * (hz - 0.4)))   # its feet
			out.append(_box(s * hx, s * (hx - 0.4), 0, f - 0.1, sz * hz, sz * (hz - 0.95)))
	out.append(_box(-a.z + a.x * 0.5, a.z - a.x * 0.5, f, h - 0.1, hz - T, hz))
	var lid := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), Vector3(0, h + 0.12, -hz + 0.12))
	out.append(_boxc(lid * Vector3(0, 2.7, -0.14), Vector3(Shapes.CHEST.x + 0.1, 5.4, 0.34), lid.basis))
	return out


static func _bookcase() -> Array:
	var out := []
	for s: Array in Shapes.solid_boards():
		out.append(_boxc(s[0], s[1]))
	var hz: float = Shapes.CASE.z * 0.5
	for sz: float in [-1.0, 1.0]:
		out.append(_box(-4.79, 4.79, Shapes.CASE.y - 0.3, Shapes.CASE.y - 0.02, sz * (hz - 0.02), sz * (hz + 0.08)))
	for q: Array in Shapes.PILES:
		var x: float = Shapes.bay_x(q[0]) + float(q[2])
		out.append(_box(x, x + float(q[3]), q[1], float(q[1]) + Shapes.PILE_T * int(q[4]), Shapes.PILE_Z - Shapes.PILE_D * 0.5, Shapes.PILE_Z + Shapes.PILE_D * 0.5 + 0.04))
	for q: Array in Shapes.ROWS:
		var xf := Transform3D(Basis(Vector3.BACK, -float(q[5])), Vector3(Shapes.bay_x(q[0]) + float(q[2]), q[1], Shapes.PILE_Z))
		out.append(_boxc(xf * Vector3(float(q[3]) * 0.5, float(q[4]) * 0.5, 0), Vector3(q[3], q[4], 1.75), xf.basis))
	return out


# (The hole is not cut out of its board: the next one's peg fills it, and lies a hair lower.)
static func _track(look: int) -> Array:
	var peg := []
	var end := Shapes.track_end(look, 1)
	for y: float in [0.0, Shapes.TRACK_H - Shapes.PEG_LOW]:
		for s: float in [-1.0, 1.0]:
			peg.append(end * Vector3(-0.05, y, s * Shapes.PEG_NECK))
		for i in 9:
			var d := Vector2.from_angle((i / 8.0 - 0.5) * PI * 1.1) * Shapes.PEG_R
			peg.append(end * Vector3(Shapes.PEG_OUT + d.x, y, d.y))
	if look == 0:
		return [_box(-3, 3, 0, Shapes.TRACK_H, -Shapes.TRACK_W * 0.5, Shapes.TRACK_W * 0.5), _hull(peg)]
	var out := [_hull(peg)]
	for i in 5:
		var pts := []
		for e: int in [i, i + 1]:
			var a := (e / 5.0 - 0.5) * PI * 0.25
			for r: float in [Shapes.TRACK_R - 1.2, Shapes.TRACK_R + 1.2]:
				for y: float in [0.0, Shapes.TRACK_H]:
					pts.append(Vector3(sin(a) * r, y, cos(a) * r - Shapes.TRACK_R))
		out.append(_hull(pts))
	return out


static func _train(look: int) -> Array:
	var out := [_box(-2.4, 2.4, 0.61, 0.85, -0.95, 0.95)]
	for x: float in [-1.35, 1.35]:
		out.append(_box(x - 0.42, x + 0.42, 0.0, 0.61, -0.92, 0.92))
	match look:
		0:
			out.append(_boxc(Vector3(0.75, 1.6, 0), Vector3(2.2, 1.5, 1.06)))
			out.append(_boxc(Vector3(0.75, 1.6, 0), Vector3(2.2, 1.06, 1.5)))
			out.append(_drum(0.38, 2.3, 3.1, Vector3(1.45, 0, 0), 10))
			out.append(_drum(0.26, 2.3, 2.6, Vector3(0.7, 0, 0), 10))
			for q: Array in Shapes.cab_boards(-1.25):
				out.append(_boxc(q[0], q[1]))
			out.append(_boxc(Vector3(-1.25, 2.86, 0), Vector3(2.05, 0.2, 2.1)))
		1:
			for q: Array in Shapes.wagon_boards():
				out.append(_boxc(q[0], q[1], q[2]))
		2:
			out.append(_box(-2.12, -1.88, 0.85, 1.9, -0.9, 0.9))
		3:
			for q: Array in Shapes.van_boards():
				out.append(_boxc(q[0], q[1]))
			out.append(_boxc(Vector3(0, 2.96, 0), Vector3(4.3, 0.2, 2.16)))
			out.append(_boxc(Vector3(0.4, 3.14, 0), Vector3(1.5, 0.22, 1.1)))
	return out


static func _mobile() -> Array:
	var out := [_boxc(Vector3(0, -3.72, 0), Vector3(2.5, 1.2, 1.1)), _drum(0.7, -0.26, 0.0)]
	for i in 16:   # the big ring
		var a := TAU * (i + 0.5) / 16.0
		out.append(_boxc(Vector3(cos(a) * 3.3, -1.9, sin(a) * 3.3), Vector3(0.3, 0.3, 1.34), Basis(Vector3.UP, -a)))
	for q: Array in Shapes.FLOCK:
		var a := deg_to_rad(q[1])
		var s: float = q[4]
		var c := Vector3(cos(a) * float(q[2]), q[3], sin(a) * float(q[2]))
		out.append(_boxc(c, Vector3(s * 0.85, s * (0.42 if q[0] == "cloud" else 0.8), s * 0.36 if q[0] == "cloud" else 0.26), Basis(Vector3.UP, -a + PI * 0.5)))
	return out
