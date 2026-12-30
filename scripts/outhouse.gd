# The outhouse (the Running List, Dec 21), twice, from one set of drawings:
#   "outhouse"       a "building" kind you walk into: weathered boards, a crescent moon cut clean through the door, a
#                    shingled gable, settled a little to one side on its skids; inside a bench with a hole, paper on a peg.
#                    Its door stands open. Front +z, origin the bottom middle, twelve looks (LOOKS): the first four are this
#                    house painted differently, the others are houses of their own (Dec 23: outhouse_looks.gd; Dec 24: outhouse_privies.gd).
#   "outhouse_prop"  the same thing real outhouse size, to be a demon in; every look is a prop of its own (PROPS).
#                    E: the door swings open, a demon leans out round
#                    the jamb from the seat, looks one way, looks the other, blinks, ducks back in, and the door slams.
#                    That demon is the prop's own and always the same one, whoever is or isn't inside. He is all there (Dec
#                    22: he used to stop at the waist): red long johns down to his hooves, both hands, knees that bend.
# Built with fine_kit.gd as the medieval props are (medieval_props.gd: "x_wood:Part", "@Part" where it stands, "!Part"
# hidden till E). Everything above the skids is part "House", leaning by its tilt, so the base stays flat on the ground.
# The door is not DoorKit's: that one has no leaf under 7 cm thick and none with a moon to see through.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
static var MS: GDScript:
	get:
		if MS == null:
			MS = load("res://scripts/medieval_shapes.gd")
		return MS
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var TS: GDScript:
	get:
		if TS == null:
			TS = load("res://scripts/tool_shapes.gd")
		return TS

const KINDS := {"outhouse": "Outhouse (walk-in)"}
const LOOKS := ["Weathered gray boards", "Barn red, white trim", "Whitewash, blue door", "Hellish: charred, red door",
		"Half-timbered, steep blue roof", "Heavenly: white and gold, domed", "Garden: thatch and roses", "Seaside: half a boat on end",
		"Golden pine, lean-to roof", "Forest green, saltbox roof", "Butter yellow, a cupola on top", "Little barn, red tin roof"]   # (new ones at the end: maps store the place)
const PLAIN := 4   # (so many of them are this house, painted; the rest are outhouse_looks.gd's, from COUNTRY on outhouse_privies.gd's)
const COUNTRY := 8
const PROP := "outhouse_prop"
# The prop in each look, in the same order: [type, label, size (measured: built_size(look))]
const PROPS := [
	[PROP, "Outhouse", Vector3(1.25, 2.16, 1.24)],
	["outhouse_prop_red", "Outhouse (barn red)", Vector3(1.25, 2.16, 1.24)],
	["outhouse_prop_white", "Outhouse (whitewashed)", Vector3(1.25, 2.16, 1.24)],
	["outhouse_prop_hell", "Outhouse (Hellish)", Vector3(1.25, 2.16, 1.24)],
	["outhouse_prop_timber", "Outhouse (half-timbered, blue roof)", Vector3(1.29, 2.58, 1.35)],
	["outhouse_prop_holy", "Outhouse (Heavenly)", Vector3(1.25, 2.615, 1.29)],
	["outhouse_prop_garden", "Outhouse (thatch and roses)", Vector3(1.265, 2.605, 1.33)],
	["outhouse_prop_boat", "Outhouse (half a boat)", Vector3(1.125, 2.585, 1.13)],
	["outhouse_prop_pine", "Outhouse (golden pine)", Vector3(1.2, 2.39, 1.425)],
	["outhouse_prop_green", "Outhouse (forest green)", Vector3(1.235, 2.395, 1.3)],
	["outhouse_prop_yellow", "Outhouse (butter yellow)", Vector3(1.24, 2.735, 1.31)],
	["outhouse_prop_barn", "Outhouse (little barn)", Vector3(1.175, 2.425, 1.315)],
]

# w, d: over the walls; base: the skids; eave, ridge: over the ground; ox, oz: how far the roof stands out; dw, dh: the doorway
const SMALL := {"w": 0.98, "d": 1.0, "base": 0.09, "eave": 1.76, "ridge": 2.1, "ox": 0.07, "oz": 0.1, "dw": 0.6, "dh": 1.56, "seat": 0.42, "tilt": 0.016, "boards": 3}
const BIG := {"w": 1.5, "d": 1.62, "base": 0.1, "eave": 2.32, "ridge": 2.8, "ox": 0.11, "oz": 0.15, "dw": 0.9, "dh": 2.02, "seat": 0.46, "tilt": 0.014, "boards": 5}
const TH := 0.024          # a board's thickness
const AJAR := 1.9          # how far the walk-in one's door stands open

# [wall boards, trim, door, shingles, base]
const PAINT := [
	[Color(0.5, 0.49, 0.47), Color(0.42, 0.4, 0.37), Color(0.54, 0.52, 0.48), Color(0.36, 0.34, 0.32), Color(0.34, 0.3, 0.26)],
	[Color(0.55, 0.15, 0.11), Color(0.86, 0.84, 0.78), Color(0.6, 0.17, 0.12), Color(0.3, 0.29, 0.29), Color(0.36, 0.29, 0.22)],
	[Color(0.86, 0.85, 0.8), Color(0.72, 0.7, 0.64), Color(0.24, 0.42, 0.56), Color(0.44, 0.35, 0.26), Color(0.42, 0.35, 0.27)],
	[Color(0.17, 0.14, 0.125), Color(0.13, 0.1, 0.095), Color(0.46, 0.08, 0.05), Color(0.15, 0.125, 0.125), Color(0.12, 0.1, 0.09)],
]
const IRON := Color(0.27, 0.27, 0.29, 0.9)
const SKIN := Color(0.8, 0.13, 0.09, 0.42)
const JOHNS := Color(0.55, 0.055, 0.085, 0.5)       # (red long johns: darker than he is)
const CREAM := Color(0.9, 0.85, 0.72, 0.5)          # (their collar, cuffs and buttons)
const HOOF := Color(0.09, 0.07, 0.07, 0.55)

static var _cache := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(_kind := "") -> Array:
	return LOOKS


static func types() -> Dictionary:
	var out := {}
	for p: Array in PROPS:
		var s: Vector3 = p[2]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[p[0]] = {"shape": "box", "size": s, "label": p[1], "cat": "Buildings", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func is_prop(type_name: String) -> bool:
	return look_of(type_name) >= 0


# Which look a prop's type is (-1: no outhouse).
static func look_of(type_name: String) -> int:
	for i in PROPS.size():
		if PROPS[i][0] == type_name:
			return i
	return -1


# Who draws a look that isn't this house painted. (load, not preload: they are drawn with this file's own tools)
static func _drawer(look: int) -> GDScript:
	return load("res://scripts/outhouse_looks.gd" if look < COUNTRY else "res://scripts/outhouse_privies.gd")


static func _dims(o: Dictionary, look: int) -> Dictionary:
	return o if look < PLAIN else _drawer(look).dims(o, look)


# ---------------------------------------------------------------- putting it together

static func make_prop(look := 0) -> Node3D:
	var key := "prop%d" % look
	if not _cache.has(key):
		var k := {}
		var o := _dims(SMALL, look)
		_build(k, o, look)
		_demon(k, o)
		_cache[key] = _parts(k)
	var c: Array = _cache[key]
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = c[1]
	root.add_child(body)
	var nodes := {"Body": body}
	for part: String in c[2]:
		var n := Node3D.new()
		n.name = "Act_" + part
		n.transform = c[2][part][0]
		n.visible = not c[2][part][1]
		body.add_child(n)
		nodes[part] = n
	for e: Array in c[0]:
		(nodes[e[1]] as Node3D).add_child(_mesh("m_%s_%s" % [e[1], e[0]], e[2], e[0]))
	return root


static func _mesh(node_name: String, mesh: Mesh, bucket: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = FK.material(bucket)
	FK.dress(mi, bucket)
	return mi


# [[bucket, part, mesh], ...], where the body goes (on the ground, centred), {part: [its transform, hidden?]}, its size
static func _parts(k: Dictionary) -> Array:
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		if b[0] == "x":
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b.get_slice(":", 0), b.get_slice(":", 1) if ":" in b else "Body", mesh])
	var box := AABB()
	var first := true
	var at := {}
	for e: Array in out:
		var hidden: bool = k.has("!" + e[1])
		var xf: Transform3D = k.get("@" + e[1], Transform3D())
		if e[1] != "Body":
			at[e[1]] = [xf, hidden]
		if hidden:
			continue
		for v in (e[2] as ArrayMesh).get_faces():
			box = AABB(xf * v, Vector3.ZERO) if first else box.expand(xf * v)
			first = false
	return [out, -Vector3(box.get_center().x, box.position.y, box.get_center().z), at, box.size]


static func built_size(look := 0) -> Vector3:
	make_prop(look).free()
	return _cache["prop%d" % look][3]


# The walk-in one: all of it one mesh a material, and solid as it looks.
static func size(_kind := "outhouse") -> Vector3:
	return Vector3(float(BIG["w"]) + 2.0 * float(BIG["ox"]) + 0.06, float(BIG["ridge"]) + 0.09, float(BIG["d"]) + 2.0 * float(BIG["oz"]) + 0.05)


static func make(_kind := "outhouse", look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS.size() - 1)
	var key := "big%d" % look
	if not _cache.has(key):
		var k := {}
		var o := _dims(BIG, look)
		_build(k, o, look)
		k["@Door"] = (k["@Door"] as Transform3D) * Transform3D(Basis(Vector3.UP, -AJAR), Vector3.ZERO)
		var one := {}
		for b: String in k:
			if b[0] == "x":
				var xf: Transform3D = k.get("@" + b.get_slice(":", 1), Transform3D()) if ":" in b else Transform3D()
				var from: SurfaceTool = k[b]
				FK.into(FK.s(one, b.get_slice(":", 0)), xf, func(t: SurfaceTool) -> void: _pour(from, t))
		var meshes := []
		var names := one.keys()
		names.sort()
		for b: String in names:
			meshes.append([b, CP._end(one[b], true)])
		_cache[key] = [meshes, _shapes(o, k["@Door"], look)]
	var root := Node3D.new()
	root.name = "Outhouse"
	for e: Array in _cache[key][0]:
		root.add_child(_mesh(str(e[0]).to_pascal_case(), e[1], e[0]))
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in _cache[key][1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	return root


# One surface's corners into another, as they are.
static func _pour(from: SurfaceTool, to: SurfaceTool) -> void:
	var arr := from.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in pts.size():
		var g: Vector2 = arr[Mesh.ARRAY_TEX_UV2][i]
		to.set_smooth_group(int(g.x))
		to.set_uv2(g)
		to.set_uv(arr[Mesh.ARRAY_TEX_UV][i])
		to.set_color(arr[Mesh.ARRAY_COLOR][i])
		to.add_vertex(pts[i])


static func _shapes(o: Dictionary, door: Transform3D, look := 0) -> Array:
	var out := []
	var house := _tilt(o)
	var box := func(xf: Transform3D, c: Vector3, s: Vector3) -> void:
		var b := BoxShape3D.new()
		b.size = s
		out.append([b, xf * Transform3D(Basis(), c)])
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var dw: float = o["dw"]
	var th := 0.05
	if not o.get("round", false):   # (the boat's floor and bench are cut to its lines: outhouse_looks.gd solids)
		box.call(Transform3D(), Vector3(0, (y0 + TH) * 0.5, 0), Vector3(W, y0 + TH, D))
		var bz := -D * 0.5 + TH + float(o["seat"])   # the bench
		var by := y0 + TH + float(o["seat"])
		box.call(house, Vector3(0, (y0 + by) * 0.5, (bz - D * 0.5) * 0.5), Vector3(W - 0.06, by - y0, bz + D * 0.5))
	box.call(door, Vector3(dw * 0.5, float(o["dh"]) * 0.5, -0.008), Vector3(dw - 0.01, float(o["dh"]) - 0.02, 0.055))
	if look >= PLAIN:
		return out + _drawer(look).solids(o, look)
	for sx: float in [-1.0, 1.0]:
		box.call(house, Vector3(sx * (W - th) * 0.5, (y0 + E) * 0.5, 0), Vector3(th, E - y0, D))
		var side := (W - dw) * 0.5
		box.call(house, Vector3(sx * (dw + side) * 0.5, (y0 + E) * 0.5, (D - th) * 0.5), Vector3(side, E - y0, th))
		var edge := W * 0.5 + float(o["ox"])
		var a := Vector2(0.0, float(o["ridge"]) + 0.02)
		var b := Vector2(sx * edge, _roof(o, edge) + 0.02)
		var m := (a + b) * 0.5
		box.call(house * Transform3D(Basis(Vector3.BACK, ((b - a) * sx).angle()), Vector3(m.x, m.y, 0)), Vector3.ZERO, Vector3(a.distance_to(b), 0.05, D + 2.0 * float(o["oz"])))
	box.call(house, Vector3(0, (y0 + E) * 0.5, -(D - th) * 0.5), Vector3(W, E - y0, th))
	var top := y0 + float(o["dh"])
	box.call(house, Vector3(0, (top + E) * 0.5, (D - th) * 0.5), Vector3(dw, E - top, th))
	for sz: float in [-1.0, 1.0]:   # the gables
		var g := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for z: float in [D * 0.5, D * 0.5 - th]:
			for p: Vector3 in [Vector3(-W * 0.5, E, z * sz), Vector3(W * 0.5, E, z * sz), Vector3(0, float(o["ridge"]), z * sz)]:
				pts.append(p)
		g.points = pts
		out.append([g, house])
	return out


# ---------------------------------------------------------------- its parts

static func _tilt(o: Dictionary) -> Transform3D:
	var b := Basis(Vector3.BACK, o["tilt"]) * Basis(Vector3.RIGHT, -float(o["tilt"]) * 0.45)
	return Transform3D(b, Vector3(0, o["base"], 0) - b * Vector3(0, o["base"], 0))


# How high the boards under the roof reach, x from the middle.
static func _roof(o: Dictionary, x: float) -> float:
	return float(o["ridge"]) - (float(o["ridge"]) - float(o["eave"])) * absf(x) / (float(o["w"]) * 0.5)


static func _st(k: Dictionary, bucket: String, part := "House") -> SurfaceTool:
	return MS._s(k, bucket, part)


# A sawn board standing in the x-y plane, its face toward +z of xf: from x0 to x1, its foot at y0, its head at ya (at x0) and
# yb (at x1); its face's long edges knocked off. `back` the colour of the side away from you.
static func _plank(st: SurfaceTool, xf: Transform3D, x0: float, x1: float, y0: float, ya: float, yb: float, th: float, col: Color, back: Color, seed: float, lengthwise := false) -> void:
	var e := minf(0.004, (x1 - x0) * 0.2)
	var h := th * 0.5
	var edge := col.darkened(0.22)
	var top := func(x: float) -> float: return lerpf(ya, yb, (x - x0) / (x1 - x0))
	var q := func(x: float, y: float, z: float, c: Color) -> Array: return [xf * Vector3(x, y, z), c, Vector2(y, x) if lengthwise else Vector2(x, y)]
	var face := func(p: Array, out: Vector3, c: Color) -> void:
		FK.grp(st, seed)
		var c4 := []
		for v: Array in p:
			c4.append(q.call(v[0], v[1], v[2], c))
		FK.quad(st, c4[0], c4[1], c4[2], c4[3], xf.basis * out)
	var xa := x0 + e
	var xb := x1 - e
	face.call([[xa, y0, h], [xb, y0, h], [xb, top.call(xb), h], [xa, top.call(xa), h]], Vector3.BACK, col)
	face.call([[x0, y0, h - e], [xa, y0, h], [xa, top.call(xa), h], [x0, ya, h - e]], Vector3(-1, 0, 1), edge)
	face.call([[xb, y0, h], [x1, y0, h - e], [x1, yb, h - e], [xb, top.call(xb), h]], Vector3(1, 0, 1), edge)
	face.call([[x0, y0, -h], [x0, y0, h - e], [x0, ya, h - e], [x0, ya, -h]], Vector3.LEFT, edge)
	face.call([[x1, y0, -h], [x1, y0, h - e], [x1, yb, h - e], [x1, yb, -h]], Vector3.RIGHT, edge)
	face.call([[x0, y0, -h], [x1, y0, -h], [x1, yb, -h], [x0, ya, -h]], Vector3.FORWARD, back)
	var ring := [[x0, -h], [x1, -h], [x1, h - e], [xb, h], [xa, h], [x0, h - e]]
	for up: bool in [false, true]:
		FK.grp(st, seed)
		var c := []
		for v: Array in ring:
			c.append(q.call(v[0], top.call(v[0]) if up else y0, v[1], edge))
		for i in range(1, 5):
			FK.tri(st, c[0], c[i], c[i + 1], xf.basis * (Vector3.UP if up else Vector3.DOWN))


# A flat board with a hole sawn through it: `rect` and the hole (points round it) in the x-y plane, facing +z.
static func _holed(st: SurfaceTool, xf: Transform3D, rect: Rect2, hole: PackedVector2Array, th: float, col: Color, back: Color, seed: float) -> void:
	var a := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var inner := Array(hole)
	var best := [0, 0, 1e9]   # (cut to the hole by a slit, at the nearest pair of corners)
	for i in 4:
		for j in inner.size():
			var d := (a[i] as Vector2).distance_to(inner[j])
			if d < best[2]:
				best = [i, j, d]
	var turn := -1 if signf(TS._area(a)) == signf(TS._area(inner)) else 1
	var face := PackedVector2Array()
	for i in 5:
		face.append(a[(best[0] + i) % 4])
	for i in inner.size() + 1:
		face.append(inner[posmod(best[1] + i * turn, inner.size())])
	var tris := Geometry2D.triangulate_polygon(face)
	if tris.is_empty():
		push_error("outhouse: a board's hole crosses its edge")
	var h := th * 0.5
	for s: float in [1.0, -1.0]:
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p: Vector2 = face[tris[t + j]]
				q.append([xf * Vector3(p.x, p.y, h * s), col if s > 0.0 else back, p])
			FK.tri(st, q[0], q[1], q[2], xf.basis * Vector3(0, 0, s))
	for cut: bool in [false, true]:
		var pts: Array = inner if cut else a
		var way := signf(TS._area(pts)) * (-1.0 if cut else 1.0)
		var c := col.darkened(0.45 if cut else 0.22)
		FK.grp(st, seed)
		for i in pts.size():
			var p: Vector2 = pts[i]
			var r: Vector2 = pts[(i + 1) % pts.size()]
			var t := (r - p).normalized()
			if not cut:
				FK.grp(st, seed)
			FK.quad(st, [xf * Vector3(p.x, p.y, -h), c, p], [xf * Vector3(r.x, r.y, -h), c, r], [xf * Vector3(r.x, r.y, h), c, r], [xf * Vector3(p.x, p.y, h), c, p], xf.basis * Vector3(t.y * way, -t.x * way, 0))


static func _moon(c: Vector2, r: float) -> PackedVector2Array:
	var full := PackedVector2Array()
	var bite := PackedVector2Array()
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0)
		full.append(c + Vector2(r * 0.24, 0) + d * r)
		bite.append(c + Vector2(r * 0.79, r * 0.05) + d * r * 0.83)
	return Geometry2D.clip_polygons(full, bite)[0]


# A board's own shade of the paint: worn unevenly, no two alike.
static func _shade(c: Color, r: float, look: int) -> Color:
	if look == 0:   # (bare old wood: silver, with a browner board among them)
		return c.lerp(Color(0.5, 0.39, 0.28), 0.55 * smoothstep(0.62, 1.0, r)).darkened(0.16 * (1.0 - r))
	if look == 1:
		c = c.lerp(Color(0.42, 0.24, 0.18), 0.35 * smoothstep(0.7, 1.0, r))
	return c.darkened(0.2 * (1.0 - r))


static func _build(k: Dictionary, o: Dictionary, look: int) -> void:
	if look >= PLAIN:
		_drawer(look).build(k, o, look)
		return
	var W: float = o["w"]
	var D: float = o["d"]
	var y0: float = o["base"]
	var E: float = o["eave"]
	var dw: float = o["dw"]
	var dh: float = o["dh"]
	var wall: Color = PAINT[look][0]
	var trim: Color = PAINT[look][1]
	var under: Color = PAINT[look][4]
	var bare: Color = PAINT[3][0] if look == 3 else PAINT[0][0]
	var inside := bare.darkened(0.38)
	var tilt := _tilt(o)
	k["@House"] = tilt
	# the skids and the floor
	for sx: float in [-1.0, 1.0]:
		MS._beam(k, Vector3(sx * (W * 0.5 - 0.068), y0 * 0.5, -D * 0.5 - 0.035), Vector3(sx * (W * 0.5 - 0.068), y0 * 0.5, D * 0.5 + 0.045), 0.11, y0, under, Vector3.RIGHT, "", 0.012)
	for sz: float in [-1.0, 1.0]:
		MS._beam(k, Vector3(-W * 0.5 + 0.13, y0 * 0.55, sz * (D * 0.5 - 0.06)), Vector3(W * 0.5 - 0.13, y0 * 0.55, sz * (D * 0.5 - 0.06)), 0.07, y0 * 0.8, under.darkened(0.1), Vector3.BACK)
	var nf := 5 if W < 1.2 else 7
	for i in nf:
		var hw := (W - 0.09) * 0.5 / nf
		var r: float = MS._h(i, 0.7)
		_plank(_st(k, "x_beam"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3((2.0 * i + 1.0 - nf) * hw, y0 + 0.014, 0)), -hw + 0.002, hw - 0.002, -D * 0.5 + 0.004, D * 0.5 - 0.03, D * 0.5 - 0.03, TH, bare.darkened(0.18 + 0.12 * r), bare.darkened(0.4), r)
	# corner posts
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (W * 0.5 - TH - 0.032), 0, sz * (D * 0.5 - TH - 0.032))
			MS._beam(k, p + Vector3(0, y0 + 0.02, 0), p + Vector3(0, E - 0.02, 0), 0.055, 0.055, inside, Vector3.RIGHT, "House")
	# the walls: boards nailed on outside, no two quite as long
	var foot := y0 - 0.012
	var wood := _st(k, "x_wood")
	var board := func(xf: Transform3D, a: float, b: float, y: float, ya: float, yb: float, r: float) -> void:
		_plank(wood, xf, a + 0.0018, b - 0.0018, y, ya, yb, TH, _shade(wall, r, look), inside.darkened(0.12 * r), r)
	var ns := 6 if W < 1.2 else 8
	for sx: float in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * (W - TH) * 0.5, 0, 0))
		for i in ns:
			var r: float = MS._h(i + 10.0 * sx, 0.31)
			board.call(face, D * (float(i) / ns - 0.5), D * (float(i + 1) / ns - 0.5), foot - 0.02 * r, E - 0.012, E - 0.012, r)
	var hx := W * 0.5 - TH - 0.001
	var rear := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -(D - TH) * 0.5))
	var nb := 6 if W < 1.2 else 8   # (an even number: two meet under the ridge)
	for i in nb:
		var a := lerpf(-hx, hx, float(i) / nb)
		var b := lerpf(-hx, hx, float(i + 1) / nb)
		var r: float = MS._h(i, 0.83)
		board.call(rear, a, b, foot - 0.02 * r, _roof(o, a) - 0.014, _roof(o, b) - 0.014, r)
	var front := Transform3D(Basis(), Vector3(0, 0, (D - TH) * 0.5))
	for sx: float in [-1.0, 1.0]:
		var n := 1 if hx - dw * 0.5 < 0.22 else 2
		for i in n:
			var a := lerpf(dw * 0.5, hx, float(i) / n) * sx
			var b := lerpf(dw * 0.5, hx, float(i + 1) / n) * sx
			var r: float = MS._h(i + 3.0 * sx, 0.57)
			board.call(front, minf(a, b), maxf(a, b), foot - 0.02 * r, _roof(o, minf(a, b)) - 0.014, _roof(o, maxf(a, b)) - 0.014, r)
	var top := y0 + dh
	var no := 4 if W < 1.2 else 6
	for i in no:   # over the door
		var a := dw * (float(i) / no - 0.5)
		var b := dw * (float(i + 1) / no - 0.5)
		board.call(front, a, b, top, _roof(o, a) - 0.014, _roof(o, b) - 0.014, MS._h(i, 0.12))
	# the door's casing, nailed over the boards
	var cw := 0.066 if W < 1.2 else 0.085
	var cz := D * 0.5 + 0.0095
	for sx: float in [-1.0, 1.0]:
		_plank(wood, Transform3D(Basis(), Vector3(sx * (dw + cw) * 0.5, 0, cz)), -cw * 0.5, cw * 0.5, y0 - 0.004, top + 0.004, top + 0.004, 0.02, _shade(trim, MS._h(sx, 0.4), look), trim.darkened(0.3), 0.3 + 0.2 * sx)
	_plank(_st(k, "x_plank"), Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, top + 0.006 + cw * 0.5, cz + 0.002)), -cw * 0.5, cw * 0.5, -dw * 0.5 - cw - 0.02, dw * 0.5 + cw + 0.016, dw * 0.5 + cw + 0.016, 0.026, _shade(trim, 0.6, look), trim.darkened(0.3), 0.8, true)
	_roofing(k, o, look, bare)
	_door(k, o, PAINT[look][2], bare)
	k["@Door"] = tilt * Transform3D(Basis(), _hinge(o))
	_bench(k, o, bare)


static func _hinge(o: Dictionary) -> Vector3:
	return Vector3(-float(o["dw"]) * 0.5 + 0.004, float(o["base"]) + 0.012, float(o["d"]) * 0.5 + 0.024)


static func _roofing(k: Dictionary, o: Dictionary, look: int, bare: Color) -> void:
	var W: float = o["w"]
	var big := W > 1.2
	var hx := W * 0.5 + float(o["ox"])
	var hz := float(o["d"]) * 0.5 + float(o["oz"])
	var R: float = o["ridge"]
	var trim: Color = PAINT[look][1]
	var shingle: Color = PAINT[look][3]
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * hx, _roof(o, hx), 0)
		var up := Vector3(0, R, 0) - foot
		var run := up.length()
		up /= run
		var out := Vector3(up.y * sx, absf(up.x), 0)     # (square to the slope, upward)
		var f := Basis(Vector3(0, 0, -sx), up, out)      # (x along the eaves, y up the slope, z out of it)
		var xf := Transform3D(f, foot)
		_plank(_st(k, "x_beam"), xf, -hz, hz, 0.0, run, run, 0.02, bare.darkened(0.3), bare.darkened(0.42), 0.4 + 0.1 * sx)
		var rows := 7 if big else 5
		var ex := (run + 0.02) / rows
		var wide := 0.17 if big else 0.15
		var n := roundi(hz * 2.0 / wide)
		for r in rows:
			var x := -hz - 0.012 - 0.5 * wide * float(r % 2)
			for i in n + 2:
				var h: float = MS._h(i + r * 17.0 + 40.0 * sx, 0.45)
				var a := maxf(x, -hz - 0.012)
				x += wide * lerpf(0.86, 1.14, h)
				var b := minf(x, hz + 0.012)
				if b - a < 0.02:
					continue
				if look != 1 and h > 0.965 and r > 0 and r < rows - 1:   # (one has blown off)
					continue
				var y: float = -0.03 + r * ex + 0.022 * (MS._h(i * 3.0 + r, 0.9) - 0.5) - (0.03 if h < 0.06 else 0.0)
				var c := shingle.lightened(0.16 * h) if h > 0.4 else shingle.darkened(0.6 * (0.4 - h))
				if look != 3:   # moss, down where it stays wet
					c = c.lerp(Color(0.3, 0.38, 0.17), 0.55 * smoothstep(0.55, 0.95, MS._h(i * 1.7 + r * 5.0, 0.21)) * (1.0 - 0.7 * float(r) / rows))
				var askew: float = 0.1 * (MS._h(i + r * 7.0, 0.77) - 0.5) + (0.12 if h < 0.06 else 0.0)
				_shingle(_st(k, "x_wood"), xf * Transform3D(Basis(Vector3.BACK, askew), Vector3((a + b) * 0.5, y, 0.01)), (b - a) * 0.5 - 0.002, minf(ex * 1.45, run - y - 0.004), 0.017 + 0.006 * h, c, h, r * 2 + i % 2, a < -hz + 0.03 or b > hz - 0.03)
		# the barge boards, front and back
		var bw := 0.1 if big else 0.075
		for sz: float in [-1.0, 1.0]:
			var way := -sx * sz   # (does its length run up the slope, or down?)
			var bx := Transform3D(Basis(up * way, out, Vector3(0, 0, sz)) * Basis(Vector3.BACK, -PI * 0.5), foot + Vector3(0, 0, sz * (hz + 0.0085)) - out * bw * 0.5)
			var lo := -0.028 if way > 0.0 else -run
			var hi := run if way > 0.0 else 0.028
			_plank(_st(k, "x_plank"), bx, -bw * 0.5, bw * 0.5, lo, hi, hi, 0.018 + 0.003 * float(sx > 0.0), _shade(trim, 0.5 + 0.3 * sx, look), trim.darkened(0.3), 0.55 + 0.2 * way, true)
		# a ridge board on each side of the top
		var lap := 0.028 if sx > 0.0 else 0.008
		_plank(_st(k, "x_beam"), Transform3D(f, Vector3(0, R, 0) + out * 0.036), -hz - 0.022, hz + 0.022, -0.085, lap, lap, 0.018, trim.darkened(0.12), trim.darkened(0.35), 0.62)


# A split shingle: `long` from its thick foot at the origin, `hw` half wide, lying on y = up the slope, facing +z.
# Its underside is drawn only where it stands out past the roof board: the foot of the lowest row, and all of the last ones along the
# gable (verge). Each lies a hair higher than its neighbors (place: the row * 2, + 1 for every other one in it): in one plane they
# flickered.
static func _shingle(st: SurfaceTool, xf: Transform3D, hw: float, long: float, th: float, col: Color, seed: float, place: int, verge: bool) -> void:
	var lift := 0.0003 * (place % 4)
	var q := func(x: float, y: float, z: float, c: Color) -> Array: return [xf * Vector3(x, y, z + lift), c, Vector2(x, y)]
	var foot := col.darkened(0.3)
	FK.grp(st, seed)
	FK.quad(st, q.call(-hw, 0.0, th, col), q.call(hw, 0.0, th, col), q.call(hw, long, 0.002, col), q.call(-hw, long, 0.002, col), xf.basis.z)
	FK.grp(st, seed)
	FK.quad(st, q.call(-hw, 0.0, 0.0, foot), q.call(hw, 0.0, 0.0, foot), q.call(hw, 0.0, th, foot), q.call(-hw, 0.0, th, foot), -xf.basis.y)
	for s: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		FK.tri(st, q.call(s * hw, 0.0, 0.0, foot), q.call(s * hw, 0.0, th, foot), q.call(s * hw, long, 0.0, foot), xf.basis.x * s)
	if place < 2 or verge:
		var on := long if verge else minf(long, 0.09)
		FK.grp(st, seed)
		FK.quad(st, q.call(-hw, 0.0, 0.0, foot), q.call(hw, 0.0, 0.0, foot), q.call(hw, on, 0.0, foot), q.call(-hw, on, 0.0, foot), -xf.basis.z)


# The door, its hinge line on y at the origin, shut: boards, two battens and a brace, the moon, straps, a pull and a button.
static func _door(k: Dictionary, o: Dictionary, col: Color, bare: Color) -> void:
	var w: float = float(o["dw"]) - 0.008
	var h: float = float(o["dh"]) - 0.02
	var n: int = o["boards"]
	var big := n > 3
	var st := _st(k, "x_wood", "Door")
	var z := -0.02      # (the boards' middle)
	var back := bare.darkened(0.25)
	var mr := 0.1 if big else 0.088
	var pw := w / n
	for i in n:
		var a := pw * i + 0.0015
		var b := pw * (i + 1) - 0.0015
		var r: float = MS._h(i, 0.66)
		var c := col.darkened(0.16 * (1.0 - r))
		if i == n / 2:
			_holed(st, Transform3D(Basis(), Vector3(0, 0, z)), Rect2(a, 0.0, b - a, h), _moon(Vector2((a + b) * 0.5, h - 0.24 - mr), minf(mr, pw * 0.42)), TH, c, back, r)
		else:
			_plank(st, Transform3D(Basis(), Vector3(0, 0, z)), a, b, 0.004 * r, h - 0.004 * r, h - 0.004 * r, TH, c, back.darkened(0.1 * r), r)
	var f := z + TH * 0.5   # (their face)
	var bw := 0.11 if big else 0.085
	var y1 := 0.3 if big else 0.24
	var y2 := h - 0.24 - mr * 2.0 - bw * 0.5 - 0.06
	var dark := col.darkened(0.14)
	for y: float in [y1, y2]:
		_plank(_st(k, "x_plank", "Door"), Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, y, f + 0.009)), -bw * 0.5, bw * 0.5, 0.012, w - 0.012, w - 0.012, 0.018, dark, dark, 0.2 + y * 0.3, true)
	var p0 := Vector2(0.06, y1 + bw * 0.5)   # the brace, up from the hinge side
	var p1 := Vector2(w - 0.06, y2 - bw * 0.5)
	var d := (p1 - p0).normalized()
	var long := p0.distance_to(p1)
	var skew := bw * 0.42 * d.x / d.y   # (its square ends stay clear of the battens)
	_plank(st, Transform3D(Basis(Vector3(d.y, -d.x, 0), Vector3(d.x, d.y, 0), Vector3.BACK), Vector3(p0.x, p0.y, f + 0.0075)), -bw * 0.42, bw * 0.42, skew, long - skew, long - skew, 0.015, dark.darkened(0.06), dark, 0.71)
	# strap hinges on the battens, their eyes round the pins
	var ir := _st(k, "x_iron", "Door")
	var hinge := _hinge(o)
	for y: float in [y1, y2]:
		var l := w * 0.62
		TS._loft(ir, [[Vector3(0.0, y, f + 0.021), 0.02, 0.003, IRON], [Vector3(l * 0.72, y, f + 0.021), 0.012, 0.003], [Vector3(l * 0.8, y, f + 0.021), 0.02, 0.003], [Vector3(l, y, f + 0.021), 0.002, 0.002]], Vector3.UP, IRON, 0.35, 2, 8)
		var pin := Vector3(-0.004, y, f + 0.021)
		MS._turn(ir, Transform3D(Basis(), pin - Vector3(0, 0.026, 0)), [[0.0, 0.0, IRON], [0.011, 0.0], [0.011, 0.052], [0.0, 0.052]], 10)
		MS._turn(_st(k, "x_iron"), Transform3D(Basis(), hinge + pin - Vector3(0, 0.042, 0)), [[0.0, 0.0, IRON], [0.0065, 0.0], [0.0065, 0.08], [0.0, 0.086]], 8)
		for u: float in [0.12, 0.42, 0.68]:
			TS._rivet(ir, Vector3(l * u, y, f + 0.0235), Vector3.BACK, 0.0065, IRON)
	# a bent iron pull, and a turn-button on the casing
	var hy := h * 0.52
	var hxx := w - 0.05
	TS._loft(ir, [[Vector3(hxx, hy - 0.075, f + 0.002), 0.012, 0.006, IRON], [Vector3(hxx, hy - 0.05, f + 0.03), 0.008, 0.006], [Vector3(hxx, hy, f + 0.042), 0.008, 0.007], [Vector3(hxx, hy + 0.05, f + 0.03), 0.008, 0.006], [Vector3(hxx, hy + 0.075, f + 0.002), 0.012, 0.006]], Vector3.RIGHT, IRON, 1.0, 3, 8)
	var at := Transform3D(Basis(Vector3.BACK, 0.12), Vector3(float(o["dw"]) * 0.5 + 0.034, hinge.y + hy + 0.17, float(o["d"]) * 0.5 + 0.0285))
	_plank(_st(k, "x_wood"), at, -0.014, 0.014, -0.05, 0.05, 0.05, 0.016, col.darkened(0.3), col.darkened(0.4), 0.9)
	TS._rivet(_st(k, "x_iron"), at * Vector3(0, 0, 0.0085), Vector3.BACK, 0.007, IRON)


# The seat (a box of boards, a round hole worn smooth, dark under it) and the paper on its peg.
static func _bench(k: Dictionary, o: Dictionary, bare: Color) -> void:
	var W: float = o["w"]
	var y0: float = float(o["base"]) + TH + 0.002
	var s: float = o["seat"]
	var hx := W * 0.5 - TH - 0.004
	var zb := -float(o["d"]) * 0.5 + TH + 0.002
	var zf := zb + s
	var pale := bare.lerp(Color(0.62, 0.47, 0.31), 0.6)
	var plank := _st(k, "x_plank")
	for i in 3:
		var high := (s - TH - 0.004) / 3.0
		var r: float = MS._h(i, 0.3)
		_plank(plank, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, y0, zf - 0.03)), -high * (i + 1) + 0.003, -high * i, -hx, hx, hx, TH, pale.darkened(0.12 + 0.12 * r), bare.darkened(0.6), r, true)
	var hole := PackedVector2Array()
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0)
		hole.append(Vector2(d.x * 0.119, d.y * 0.1375))
	var mid := Vector3(0, y0 + s - TH * 0.5, (zb + zf) * 0.5)
	_holed(plank, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), mid), Rect2(-hx, -s * 0.5 - 0.006, hx * 2.0, s), hole, TH, pale, bare.darkened(0.6), 0.44)
	FK.into(_st(k, "x_pitch"), Transform3D(Basis(), mid - Vector3(0, 0.09, 0)), func(t: SurfaceTool) -> void: FK.disc(t, 0.19, 0.0, Color(0.02, 0.018, 0.015, 0.0), 20))
	# paper on a peg in the back wall, a few sheets hanging
	var pr := 0.052
	var at := Vector3(minf(W * 0.29, 0.34), y0 + s + 0.27, zb + pr + 0.03)
	var white := Color(0.95, 0.94, 0.9)
	FK.into(_st(k, "x_towel"), Transform3D(Basis(Vector3.BACK, -PI * 0.5), at - Vector3(0.05, 0, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.019, 0.0, Color(white, 0.0)], [pr, 0.0], [pr, 0.0, white, true], [pr, 0.1], [pr, 0.1, Color(white, 0.0), true], [0.019, 0.1]], 22, 0.2))
	FK.sweep(plank, [at - Vector3(0.075, 0, 0), at + Vector3(0.075, 0, 0)], [0.012, 0.012], bare.darkened(0.2), 8)
	for sx: float in [-1.0, 1.0]:
		MS._slab(k, at + Vector3(sx * 0.068, 0.0, -pr * 0.5 - 0.012), Vector3(0.016, 0.05, pr + 0.036), bare.darkened(0.25), Basis(), "House", 0.004)
	TS._loft(_st(k, "x_towel"), [[at + Vector3(0, 0.0, pr + 0.0005), 0.048, 0.0012, white], [at + Vector3(0, -0.06, pr + 0.001), 0.048, 0.0012], [at + Vector3(0, -0.13, pr + 0.006), 0.048, 0.0012], [at + Vector3(0.004, -0.17, pr + 0.016), 0.048, 0.0012]], Vector3.RIGHT, white, 0.35, 2, 8)


# ---------------------------------------------------------------- the demon in it (hidden till E)

const HIP := Vector3(0.03, 0.5, -0.24)      # where he sits: his middle, over the hole (the house's own space)
const NECK := Vector3(0, 0.48, 0.0)         # the top of his spine over it, standing straight
const CHIN := Vector3(0, 0.15, 0.025)       # and his head's middle over that
const THIGH := 0.25
const SHIN := 0.4
const ARM := 0.17
const FORE := 0.17
const FEET := [Vector3(-0.085, 0.176, 0.055), Vector3(0.135, 0.176, 0.02)]   # his ankles, over the boards: they never move
const LIMBS := ["ThighL", "ThighR", "ShinL", "ShinR", "ArmL", "ArmR", "ForeL", "ForeR", "HandL", "Feet"]


static func _demon(k: Dictionary, o: Dictionary) -> void:
	for p: String in ["Demon", "Head", "Eyes", "Lids", "Hand"] + LIMBS:
		k["!" + p] = true
		k["@" + p] = k["@House"]
	var skin := _st(k, "x_moist", "Head")
	var brow := Color(0.17, 0.03, 0.03, 0.2)
	var horn := Color(0.78, 0.68, 0.5)
	var blob := func(st: SurfaceTool, at: Vector3, r: Vector3, c: Color, bas := Basis(), lat := 8, lon := 12) -> void:
		FK.into(st, Transform3D(bas, at), func(t: SurfaceTool) -> void: FK.egg(t, r, c, lat, lon))
	# head: broad at the cheeks, a stub of a chin
	FK.egg(skin, Vector3(0.152, 0.15, 0.138), func(d: Vector3) -> Color: return SKIN.darkened(0.22 * clampf(-d.y, 0.0, 1.0) + 0.1 * clampf(-d.z, 0.0, 1.0)), 14, 22, 0.2, func(d: Vector3) -> float:
		return 0.1 * exp(-pow((d.y + 0.28) / 0.3, 2.0)) * absf(d.x) + 0.07 * exp(-pow((d.y + 0.85) / 0.25, 2.0)) * maxf(d.z, 0.0))
	for sx: float in [-1.0, 1.0]:
		TS._loft(skin, [[Vector3(sx * 0.13, -0.005, -0.012), 0.036, 0.014, SKIN.darkened(0.06)], [Vector3(sx * 0.175, 0.018, -0.02), 0.04, 0.013], [Vector3(sx * 0.225, 0.055, -0.035), 0.022, 0.009], [Vector3(sx * 0.262, 0.088, -0.05), 0.002, 0.002, SKIN.darkened(0.3)]], Vector3.UP, SKIN, 1.0, 3, 10)
		TS._loft(_st(k, "x_bone", "Head"), [[Vector3(sx * 0.07, 0.115, 0.025), 0.034, 0.034, Color(0.42, 0.33, 0.24)], [Vector3(sx * 0.096, 0.165, 0.028), 0.029, 0.029, horn], [Vector3(sx * 0.137, 0.215, 0.02), 0.022, 0.022, Color(0.9, 0.82, 0.64)], [Vector3(sx * 0.15, 0.27, 0.004), 0.012, 0.012, Color(0.95, 0.9, 0.76)], [Vector3(sx * 0.137, 0.312, -0.004), 0.002, 0.002]], Vector3.RIGHT, horn, 1.0, 3, 12)
		# big round eyes, and brows gone up in the middle: caught
		blob.call(skin, Vector3(sx * 0.061, 0.03, 0.1), Vector3(0.053, 0.06, 0.045), Color(0.98, 0.95, 0.84, 0.85), Basis(), 10, 16)
		FK.chunk(skin, Vector3(sx * 0.064, 0.106, 0.131), Vector3(0.075, 0.018, 0.024), 0.007, brow, Basis(Vector3.BACK, sx * -0.38), 0.3, 2)
		blob.call(skin, Vector3(sx * 0.1, -0.044, 0.098), Vector3(0.03, 0.021, 0.012), Color(0.97, 0.36, 0.32, 0.3), Basis(Vector3.UP, sx * 0.62), 6)   # (blushing)
		# pupils (they look about on their own) and lids (they come down for a blink)
		var px := _st(k, "x_moist", "Eyes")
		blob.call(px, Vector3(sx * 0.055, 0.03, 0.137), Vector3(0.0225, 0.028, 0.0125), Color(0.03, 0.02, 0.03, 1.0))
		blob.call(px, Vector3(sx * 0.055 + 0.008, 0.042, 0.148), Vector3(0.0065, 0.0075, 0.004), Color(1.0, 1.0, 1.0, 1.0), Basis(), 5, 8)
		blob.call(_st(k, "x_moist", "Lids"), Vector3(sx * 0.061, 0.03, 0.102), Vector3(0.0565, 0.0635, 0.054), SKIN.darkened(0.12), Basis(), 8, 14)
		TS._loft(_st(k, "x_bone", "Head"), [[Vector3(sx * 0.018, -0.072, 0.139), 0.0065, 0.005, Color(0.95, 0.92, 0.82)], [Vector3(sx * 0.018, -0.09, 0.141), 0.001, 0.001]], Vector3.RIGHT, Color(0.95, 0.92, 0.82), 1.0, 1, 6)
	blob.call(skin, Vector3(0, -0.018, 0.146), Vector3(0.023, 0.019, 0.02), SKIN.lightened(0.08), Basis(), 7, 10)   # nose
	blob.call(skin, Vector3(0.004, -0.083, 0.128), Vector3(0.034, 0.017, 0.012), Color(0.16, 0.02, 0.03, 0.5), Basis(Vector3.RIGHT, 0.25), 6)   # a small "oh"
	TS._loft(skin, [[Vector3(0, -0.125, 0.115), 0.022, 0.016, brow], [Vector3(0, -0.165, 0.126), 0.014, 0.011], [Vector3(0, -0.2, 0.146), 0.001, 0.001]], Vector3.RIGHT, brow, 1.0, 2, 8)
	# he was in a hurry: a streamer of paper caught on a horn
	var paper := Color(0.96, 0.95, 0.91, 0.2)
	TS._loft(_st(k, "x_cloth", "Head"), [[Vector3(0.118, 0.205, -0.0), 0.026, 0.0015, paper], [Vector3(0.152, 0.236, -0.004), 0.028, 0.0015], [Vector3(0.19, 0.18, -0.03), 0.028, 0.0015], [Vector3(0.205, 0.08, -0.06), 0.028, 0.0015], [Vector3(0.212, -0.02, -0.075), 0.028, 0.0015], [Vector3(0.205, -0.1, -0.07), 0.028, 0.0015]], Vector3.BACK, paper, 0.35, 3, 8)
	# long johns, buttoned to the neck
	var cl := _st(k, "x_cloth", "Demon")
	TS._loft(cl, [[Vector3(0, -0.105, -0.004), 0.05, 0.045, JOHNS.darkened(0.2)], [Vector3(0, -0.085, -0.002), 0.1, 0.09], [Vector3(0, -0.04, 0), 0.134, 0.12, JOHNS.darkened(0.1)], [Vector3(0, 0.08, 0.006), 0.137, 0.122, JOHNS], [Vector3(0, 0.24, 0.0), 0.15, 0.112], [Vector3(0, 0.36, -0.004), 0.135, 0.088], [Vector3(0, 0.425, 0.0), 0.062, 0.055], [Vector3(0, 0.432, 0.001), 0.06, 0.054, CREAM], [Vector3(0, 0.455, 0.004), 0.056, 0.052, CREAM.darkened(0.12)]], Vector3.RIGHT, JOHNS, 1.0, 3, 18)
	FK.sweep(_st(k, "x_moist", "Demon"), [Vector3(0, 0.42, 0.0), Vector3(0, 0.49, 0.004), Vector3(0, 0.55, 0.01)], [0.046, 0.043, 0.046], SKIN.darkened(0.2), 12)
	# (a cream band down his front, its buttons)
	TS._loft(cl, [[Vector3(0, 0.05, 0.128), 0.017, 0.004, CREAM], [Vector3(0, 0.15, 0.123), 0.019, 0.004], [Vector3(0, 0.25, 0.1135), 0.019, 0.004], [Vector3(0, 0.345, 0.0935), 0.019, 0.004], [Vector3(0, 0.415, 0.058), 0.016, 0.004]], Vector3.RIGHT, CREAM, 0.35, 3, 8)
	for i in 4:
		TS._rivet(_st(k, "x_bone", "Demon"), Vector3(0, 0.335 - 0.08 * i, [0.1, 0.117, 0.125, 0.13][i]), Vector3(0, 0.12, 1).normalized(), 0.011, Color(0.3, 0.2, 0.14))
	# arms and legs: each half its own part, hung from its top end (_reach puts them); hooves and hands on the ends
	for s: String in ["L", "R"]:
		_limb(k, "Arm" + s, ARM, [0.052, 0.047, 0.042], false)
		_limb(k, "Fore" + s, FORE, [0.042, 0.039, 0.033], true)
		_limb(k, "Thigh" + s, THIGH, [0.074, 0.068, 0.056], false)
		_limb(k, "Shin" + s, SHIN, [0.056, 0.053, 0.036], true)
	for f: Vector3 in FEET:
		var skin_low := _st(k, "x_moist", "Feet")
		TS._loft(skin_low, [[f + Vector3(0, 0.07, -0.004), 0.027, 0.027, SKIN.darkened(0.2)], [f + Vector3(0, 0.02, 0), 0.026, 0.027], [f + Vector3(0, -0.012, 0.012), 0.034, 0.038], [f + Vector3(0, -0.026, 0.014), 0.036, 0.042]], Vector3.RIGHT, SKIN, 1.0, 2, 12)
		for sx: float in [-1.0, 1.0]:   # (cloven)
			TS._loft(skin_low, [[f + Vector3(sx * 0.016, -0.018, 0.012), 0.018, 0.036, HOOF.lightened(0.12)], [f + Vector3(sx * 0.019, -0.042, 0.022), 0.0195, 0.046, HOOF], [f + Vector3(sx * 0.0205, -0.0595, 0.026), 0.0205, 0.051]], Vector3.RIGHT, HOOF, 0.8, 2, 10)
	# (and the end of the roll stuck under one of them)
	var fl: Vector3 = FEET[1] + Vector3(0.0, -0.0565, 0.0)
	TS._loft(_st(k, "x_towel", "Feet"), [[fl + Vector3(0.0, 0, -0.0), 0.036, 0.0012, Color(0.95, 0.94, 0.9)], [fl + Vector3(0.05, 0.0, 0.03), 0.036, 0.0012], [fl + Vector3(0.09, 0.022, 0.06), 0.036, 0.0012], [fl + Vector3(0.125, 0.001, 0.1), 0.036, 0.0012], [fl + Vector3(0.14, 0.003, 0.17), 0.036, 0.0012]], Vector3(0.55, 0, -0.8).normalized(), Color(0.95, 0.94, 0.9), 0.35, 2, 8)
	# his hands: four fingers bent over an edge (the jamb's, or his knee's), a thumb, a palm behind them
	for h: String in ["Hand", "HandL"]:
		var st := _st(k, "x_moist", h)
		TS._loft(st, [[Vector3(-0.03, 0, -0.092), 0.026, 0.02, SKIN.darkened(0.12)], [Vector3(-0.032, 0, -0.07), 0.036, 0.021, SKIN], [Vector3(-0.029, 0, -0.04), 0.062, 0.021], [Vector3(-0.024, 0, -0.012), 0.066, 0.017], [Vector3(-0.022, 0, 0.0), 0.05, 0.01]], Vector3.UP, SKIN, 0.85, 2, 8)
		TS._loft(st, [[Vector3(-0.032, 0.04, -0.066), 0.016, 0.016, SKIN], [Vector3(-0.034, 0.078, -0.05), 0.0165, 0.0155], [Vector3(-0.026, 0.1, -0.022), 0.014, 0.013], [Vector3(-0.018, 0.106, 0.004), 0.005, 0.005, Color(0.25, 0.08, 0.06, 0.6)]], Vector3.RIGHT, SKIN, 1.0, 2, 8)
		for i in 4:
			var y := 0.036 * (1.5 - i)
			var l := 0.055 - 0.006 * absf(i - 1.3)
			TS._loft(st, [[Vector3(-0.02, y * 0.8, -0.04), 0.017, 0.016, SKIN], [Vector3(-0.024, y, 0.008), 0.0175, 0.0165], [Vector3(0.0, y * 1.04, 0.03), 0.0165, 0.016], [Vector3(l * 0.7, y * 1.08, 0.027), 0.0145, 0.0135], [Vector3(l, y * 1.1, 0.022), 0.006, 0.006, Color(0.25, 0.08, 0.06, 0.6)]], Vector3.UP, SKIN, 1.0, 2, 8)
	k["@Hand"] = (k["@House"] as Transform3D) * Transform3D(Basis(Vector3.BACK, 0.1), Vector3(float(o["dw"]) * 0.5 + 0.002, 0.84, float(o["d"]) * 0.5 + 0.02))


# Half an arm or a leg, hanging down y from its joint: rounded over at both ends, a ribbed cream cuff on the lower half's.
static func _limb(k: Dictionary, part: String, l: float, r: Array, cuff: bool) -> void:
	var sts := [[Vector3(0, r[0] * 0.8, 0), r[0] * 0.55, r[0] * 0.55, JOHNS], [Vector3(0, r[0] * 0.35, 0), r[0] * 0.92, r[0] * 0.92], [Vector3(0, -0.02, 0), r[0], r[0]], [Vector3(0, -l * 0.5, 0), r[1], r[1]]]
	if cuff:
		sts.append_array([[Vector3(0, -l + 0.075, 0), r[2] * 1.08, r[2] * 1.08, JOHNS], [Vector3(0, -l + 0.07, 0), r[2] * 1.02, r[2] * 1.02, CREAM.darkened(0.15)], [Vector3(0, -l + 0.045, 0), r[2] * 1.05, r[2] * 1.05, CREAM], [Vector3(0, -l + 0.02, 0), r[2] * 0.98, r[2] * 0.98, CREAM.darkened(0.1)]])
	else:
		sts.append_array([[Vector3(0, -l + 0.01, 0), r[2], r[2]], [Vector3(0, -l - r[2] * 0.45, 0), r[2] * 0.9, r[2] * 0.9], [Vector3(0, -l - r[2] * 0.85, 0), r[2] * 0.5, r[2] * 0.5]])
	TS._loft(_st(k, "x_cloth", part), sts, Vector3.RIGHT, JOHNS, 1.0, 1, 12)


# ---------------------------------------------------------------- E

# Two halves of a limb (la, lb long) from a to b, its joint bent toward `way`: [the upper half's place, the lower half's].
static func _reach(a: Vector3, b: Vector3, la: float, lb: float, way: Vector3) -> Array:
	var d := b - a
	var l := clampf(d.length(), absf(la - lb) + 0.005, la + lb - 0.001)
	d = d.normalized()
	var x := (la * la - lb * lb + l * l) / (2.0 * l)
	var j := a + d * x + (way - d * way.dot(d)).normalized() * sqrt(maxf(la * la - x * x, 0.0))
	return [_hung(a, j, way), _hung(j, b, way)]


static func _hung(a: Vector3, b: Vector3, front: Vector3) -> Transform3D:
	var y := (a - b).normalized()
	var x := y.cross(front).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), a)


const TIME := {"o_peek": 3.7}
const VERBS := {"o_peek": "open the door and peek round it"}
const SLAM := 2.98   # the door meets its frame


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(_kind: String) -> Array:
	return [[0.0, "outhouse_latch", -9.0], [0.1, "outhouse_opens", -9.0], [0.95, "o_hm", -9.0], [2.46, "outhouse_pulled", -9.0], [SLAM - 0.01, "outhouse_slams", -5.0]]


static func pose(_id: String, acts: Dictionary, t: float) -> void:
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	var T: float = TIME["o_peek"]
	if t <= 0.0 or t >= T:
		return
	var rest := func(n: String) -> Transform3D: return (acts[n] as Node3D).get_meta("rest")
	# the door: a hesitant push, then pulled to with a bang (and a small bounce)
	var open := 1.22 * (0.35 * smoothstep(0.04, 0.34, t) + 0.65 * smoothstep(0.3, 0.72, t))
	if t > SLAM:
		open = 0.07 * absf(sin((t - SLAM) * 15.0)) * exp(-(t - SLAM) * 9.0) * (1.0 - smoothstep(T - 0.2, T, t))
	elif t > 2.52:
		open = 1.22 * (1.0 - pow((t - 2.52) / (SLAM - 2.52), 3.0))
	acts["Door"].transform = rest.call("Door") * Transform3D(Basis(Vector3.UP, -open), Vector3.ZERO)
	if t > SLAM:   # the whole thing shakes on its skids
		var a := 0.02 * sin((t - SLAM) * 38.0) * exp(-(t - SLAM) * 7.0) * (1.0 - smoothstep(T - 0.15, T, t))
		acts["Body"].transform = Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, absf(a) * -0.6), Vector3.ZERO) * (rest.call("Body") as Transform3D)
	if t < 0.05 or t > SLAM - 0.02:
		return
	for n: String in ["Demon", "Head", "Eyes", "Hand"] + LIMBS:
		acts[n].visible = true
	var house: Transform3D = rest.call("Demon")
	# out: he slides off the seat and leans into the doorway; back in a good deal quicker
	var out := smoothstep(0.42, 0.95, t) * (1.0 - smoothstep(2.3, 2.6, t))
	var over := 0.05 * sin(PI * clampf((t - 0.8) / 0.4, 0.0, 1.0))
	var torso := Transform3D(Basis(Vector3.BACK, -0.16 * out) * Basis(Vector3.RIGHT, 0.12 + (0.5 + over) * out), HIP + Vector3(0.05, 0.15, 0.3) * out)
	acts["Demon"].transform = house * torso
	# a look to his left, a look to his right, blinking, then straight at you, and gone
	var look := 0.85 * (smoothstep(0.98, 1.16, t) - smoothstep(1.48, 1.74, t)) - 0.8 * (smoothstep(1.48, 1.74, t) - smoothstep(2.02, 2.14, t))
	var eyes := 0.012 * (smoothstep(0.88, 0.96, t) - smoothstep(1.4, 1.52, t)) - 0.012 * (smoothstep(1.4, 1.52, t) - smoothstep(1.98, 2.06, t))
	var nod := -0.1 * sin(PI * clampf((t - 2.1) / 0.24, 0.0, 1.0))
	var tip := -0.3 * out * (1.0 - 0.35 * smoothstep(1.48, 1.74, t))
	var head := house * Transform3D(Basis(Vector3.BACK, tip) * Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, 0.06 + nod), torso * NECK) * Transform3D(Basis(), CHIN)
	acts["Head"].transform = head
	acts["Eyes"].transform = head * Transform3D(Basis(), Vector3(eyes, 0, 0))
	acts["Lids"].visible = (t > 1.3 and t < 1.39) or (t > 1.9 and t < 1.98) or (t > 2.03 and t < 2.11)
	acts["Lids"].transform = head
	var grip := smoothstep(0.6, 0.84, t) * (1.0 - smoothstep(2.24, 2.44, t))
	# his hooves stay on the boards and his knees give; one hand on his knee, the other goes from the other knee to the jamb
	var jamb: Transform3D = house.affine_inverse() * (rest.call("Hand") as Transform3D)
	for i in 2:
		var s: String = ["L", "R"][i]
		var sx := -1.0 if i == 0 else 1.0
		var leg := _reach(torso * Vector3(sx * 0.07, 0.095, 0.005), FEET[i], THIGH, SHIN, Vector3(sx * 0.25, 0.35, 1.0))
		acts["Thigh" + s].transform = house * leg[0]
		acts["Shin" + s].transform = house * leg[1]
		var knee: Transform3D = Transform3D(Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), (leg[1] as Transform3D).origin + Vector3(0, 0.075, 0.0))
		var hand := knee
		if i == 1:
			hand = knee.interpolate_with(jamb, grip)
			hand.origin += Vector3(-0.05, 0.03, 0.0) * sin(PI * grip)   # (round the jamb, not through it)
		var from: Vector3 = torso * Vector3(sx * 0.115, 0.335, 0.0)
		var short: Vector3 = hand * Vector3(-0.03, 0, -0.085) - from
		hand.origin -= short - short.limit_length(ARM + FORE - 0.004)   # (no further than his arm is long: it never comes off)
		acts["Hand" if i == 1 else "HandL"].transform = house * hand
		var arm := _reach(from, hand * Vector3(-0.03, 0, -0.085), ARM, FORE, Vector3(sx * 1.0, -0.35, -0.3))
		acts["Arm" + s].transform = house * arm[0]
		acts["Fore" + s].transform = house * arm[1]
