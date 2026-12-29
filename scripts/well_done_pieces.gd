# The rooms and the big fittings of the map Well Done, the kitchen of the best restaurant in hell: wall facings for four kinds of
# room, the openings in them, their ceilings, the ovens you run through, the great range under its copper hood, storage racks,
# signs, a small stage. "building" kinds, structures you can't be. Shapes: well_done_shapes.gd; surfaces: well_done_shaders.gd and
# fine_kit.gd.
#
# A wall is ONE side of a wall, 15 cm thick, front +z: two back to back, 16 cm apart, are a wall between two rooms, each side its
# room's own. Origin: the bottom middle (a ceiling's: the middle of its underside, beams and all).
#
# Any size: scaled, a wall, an opening, a ceiling or a rack is made again at its true size (Fitted, as volley_net.gd's), so a
# 12 m wall is one piece with tiles no wider than ever. An opening keeps its height (2.4 m; a hatch 1.2 x 0.82) and leaves
# 0.6 m of wall each side: twice as wide, a doorway is an arch to a hall. The others stretch, as every building does.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const Shapes = preload("res://scripts/well_done_shapes.gd")
const Mats = preload("res://scripts/well_done_shaders.gd")
const N = preload("res://scripts/neon_shapes.gd")
const NS = preload("res://scripts/neon_shaders.gd")
const Neon = preload("res://scripts/neon_signs.gd")
const Rail = preload("res://scripts/well_done_train.gd")

const KINDS := {
	"wd_wall": "Wall facing (kitchen, dining room, freezer, storeroom)", "wd_opening": "Doorway or low hatch in a wall facing",
	"wd_ceiling": "Ceiling (kitchen, dining room, freezer, storeroom)", "wd_oven": "Great oven (run through)",
	"wd_range": "Great range under a copper hood", "wd_rack": "Storage rack", "wd_sign": "Restaurant sign", "wd_stage": "Small stage with a curtain",
	"wd_train": "Little train on its track, the Hot Line (nobody can be it)",
}
const SIZES := {
	"wd_wall": Vector3(3.0, 3.0, 0.15), "wd_opening": Vector3(3.0, 3.0, 0.15), "wd_ceiling": Vector3(3.0, 0.5, 3.0), "wd_oven": Shapes.OVEN,
	"wd_range": Shapes.RANGE, "wd_rack": Vector3(3.0, 2.64, 0.8), "wd_sign": Vector3(5.0, 1.5, 0.16), "wd_stage": Shapes.STAGE,
	"wd_train": Rail.UNIT,
}
const LOOKS := {
	"wd_wall": ["Kitchen: gray tile", "Dining room: walnut and damask", "Freezer: frosted panels", "Storeroom: limewashed brick"],
	"wd_opening": ["Doorway, kitchen", "Doorway, dining room", "Doorway, freezer", "Doorway, storeroom",
			"Low hatch, kitchen", "Low hatch, dining room", "Low hatch, freezer", "Low hatch, storeroom", "Doorway, kitchen, to a walk-in freezer (its door open)",
			"Doorway, kitchen, to a walk-in freezer (its door folded back)"],
	"wd_ceiling": ["Pressed copper", "Walnut coffers", "Frosted panels", "Boards on joists"],
	"wd_oven": ["Glowing", "Glowing, bread on the runners", "Cooling down"],
	"wd_rack": ["Timber", "Steel", "Steel, frosted"],
	"wd_sign": ["Well Done, neon", "Tonight's specials", "Walk-in", "Order up"],
	"wd_stage": ["Red velvet", "Violet velvet"],
	"wd_train": ["On the floor", "On the shelf round a kitchen (its corners and its brass rail with it)"],
}
const FITTED := ["wd_wall", "wd_opening", "wd_ceiling", "wd_rack", "wd_train"]   # (made again at their size)
const KEPT := 160                                                   # sizes other than 1 kept ready: more than any one map has (Well Done: 124), for
                                                                    # map_cache.gd misses a new one that pushes an old one out

static var _cache := {}
static var _sized := []
static var _neon := {}
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


class Fitted extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/well_done_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func fits(kind: String) -> bool:
	return kind in FITTED


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	match kind:
		"wd_oven", "wd_range": return ["Kitchen"]
		"wd_rack": return ["Kitchen", "Furniture"]
		"wd_sign": return ["Signs", "Kitchen"]
		"wd_stage": return ["Music", "Party"]
		"wd_train": return ["Kitchen", "Decorations"]
	return ["Kitchen", "Fences/pillars/walls"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return Mats.materials()


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, maxi(looks(kind).size() - 1, 0))
	var root: Node3D
	if fits(kind):
		var f := Fitted.new()
		f.kind = kind
		f.look = look
		root = f
	else:
		root = Node3D.new()
	root.name = kind.to_pascal_case()
	_fill(root, kind, look, Vector3.ONE)
	return root


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"wd_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root.kind, root.look, Vector3.ONE)
		return
	var real := Node3D.new()
	real.name = "Fit"
	real.set_meta(&"wd_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _made(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta(&"wd_part", true)
		mi.set_meta("no_collide", true)
		if e[0] == "neon":
			mi.set_surface_override_material(0, e[2])
			mi.set_surface_override_material(1, e[3])
			mi.set_meta("no_grime", true)
		else:
			Mats.dress(mi, e[0])
		root.add_child(mi)
	if kind == "wd_train":   # (its cars, which move)
		var d := _dims(kind, at)
		var t: Node3D = Rail.train(d.x, d.z, _car, Mats.dress)
		t.set_meta(&"wd_part", true)
		root.add_child(t)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.set_meta(&"wd_part", true)
	for s: Array in c[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.position = s[1]
		body.add_child(cs)
	root.add_child(body)


# The size a piece has at this scale. (A wall's or an opening's thickness stays: its length and height are what is asked for.)
static func _dims(kind: String, at: Vector3) -> Vector3:
	var d: Vector3 = SIZES[kind] * at
	if kind in ["wd_wall", "wd_opening"]:
		return Vector3(maxf(d.x, 0.3), maxf(d.y, 0.6), 0.15)
	if kind == "wd_rack":
		return Vector3(maxf(d.x, 0.6), maxf(d.y, 0.6), maxf(d.z, 0.35))
	if kind == "wd_train":
		return Vector3(maxf(d.x, 2.4), Rail.UNIT.y, maxf(d.z, 2.4))   # (no smaller than its own length goes round)
	return d


# [[bucket, mesh, materials...], ...], [[shape, where], ...]
static func _made(kind: String, look: int, at: Vector3) -> Array:
	var key := "%s#%d" % [kind, look]
	var unit := at.is_equal_approx(Vector3.ONE)
	if not unit:
		key += " %.4f %.4f %.4f" % [at.x, at.y, at.z]
	_guard.lock()
	if _cache.has(key):
		var had: Array = _cache[key]
		_guard.unlock()
		return had
	var d := _dims(kind, at)
	var k := {}
	match kind:
		"wd_wall": Shapes.wall(k, d.x, d.y, look)
		"wd_opening": Shapes.opening(k, d.x, d.y, look)
		"wd_ceiling": Shapes.ceiling(k, d.x, d.z, look)
		"wd_oven": Shapes.oven(k, look)
		"wd_range": Shapes.great_range(k)
		"wd_rack": Shapes.rack(k, d.x, d.y, d.z, look)
		"wd_stage": Shapes.stage(k, look)
		"wd_train": Rail.track(k, d.x, d.z, look)
		"wd_sign":
			if look == 1:
				Shapes.specials(k)
			elif look > 1:
				Shapes.plate(k, look)
	var out := _ended(k)
	if kind == "wd_sign" and look == 0:
		out.append(_well_done())
	_cache[key] = [out, solids(kind, look, d)]
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	var done: Array = _cache[key]
	_guard.unlock()
	return done


static func _ended(k: Dictionary) -> Array:
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() > 0:
			out.append([b, mesh])
	return out


# One car of the little train: [[bucket, mesh], ...]. (Kept with the pieces, so map_cache.gd has it too.)
static func _car(what: String) -> Array:
	var key := "wd_train car " + what
	_guard.lock()
	if not _cache.has(key):
		var k := {}
		Rail.car(k, what)
		_cache[key] = [_ended(k), []]
	var had: Array = _cache[key][0]
	_guard.unlock()
	return had


# ---------------------------------------------------------------- the neon

# WELL DONE, 5 x 1.5: the two words, a fork and a knife crossed over a covered dish that steams, flames running under it all.
static func _well_done() -> Array:
	if _neon.is_empty():
		var p := N.Pen.new()
		p.tag = "wd_sign"
		p.r = 0.0165
		p.up = 0.06
		p.f = Transform3D(Basis(), Vector3(0, 0, Neon.FACE))
		var red := p.group(Neon.RED)
		var warm := p.group(Neon.WARM)
		var white := p.group(Neon.WHITE)
		var orange := p.group(Neon.ORANGE)
		var a := p.group(Neon.ORANGE, Vector4(1, 1.6, 0.0, 0.5))
		var b := p.group(Neon.ORANGE, Vector4(1, 1.6, 0.5, 0.5))
		var s0 := p.group(Neon.WHITE, Vector4(1, 2.8, 0.0, 0.5))
		var s1 := p.group(Neon.WHITE, Vector4(1, 2.8, 0.5, 0.5))
		p.board(N.fillet([[-2.44, 0.05], [-2.44, 1.05], [-2.2, 1.3], [-0.72, 1.3], [-0.5, 1.47], [0.5, 1.47], [0.72, 1.3], [2.2, 1.3], [2.44, 1.05], [2.44, 0.05]], true, 0.07), Neon.FACE, Color(0.09, 0.035, 0.04), Neon.BRASS)
		p.word("WELL", Vector2(-1.36, 0.5), 0.52, red, {"wide": 1.02, "gap": 0.2, "paint": Color(0.5, 0.09, 0.07), "brush": 0.17})
		p.word("DONE", Vector2(1.37, 0.5), 0.52, red, {"wide": 1.02, "gap": 0.2, "paint": Color(0.5, 0.09, 0.07), "brush": 0.17})
		# the dish: a dome on a plate, a knob, steam
		p.coat = 0.0085
		p.fill(N.arc(Vector2(0, 0.62), Vector2(0.36, 0.34), 0, 180, 0.0, 0.13), Color(0.42, 0.3, 0.13))
		p.tube(N.arc(Vector2(0, 0.62), Vector2(0.37, 0.35), 4, 176, 0.0, 0.13), warm)
		p.tube([Vector2(-0.47, 0.555), Vector2(0.47, 0.555)], warm)
		p.tube([Vector2(-0.3, 0.49), Vector2(0.3, 0.49)], warm)
		N.ring(p, Vector2(0, 1.02), 0.042, warm)
		for j in 3:   # three wisps, by turns
			var wisp := []
			for i in 9:
				var t := i / 8.0
				wisp.append(Vector2(-0.14 + 0.14 * j + 0.026 * sin(TAU * t) * (1.0 if j % 2 == 0 else -1.0), 1.1 + 0.05 * (j % 2) + 0.24 * t))
			p.tube(wisp, s0 if j % 2 == 0 else s1)
		# flames along the foot, two sets by turns, and a line under them
		for i in 15:
			var x := -2.1 + 0.3 * i
			var hgt := 0.2 + 0.05 * ((i * 5) % 3)
			p.tube(N.fillet([[x - 0.09, 0.15], [x - 0.075, 0.23, 0.05], [x - 0.01, 0.15 + hgt], [x + 0.02, 0.24, 0.03], [x + 0.075, 0.27, 0.03], [x + 0.09, 0.15]]), a if i % 2 == 0 else b)
		p.tube([Vector2(-2.28, 0.115), Vector2(2.28, 0.115)], orange)
		p.tube(N.fillet([[-2.33, 0.3], [-2.33, 1.0, 0.1], [-2.15, 1.19, 0.1], [-0.68, 1.19]]), white)
		p.tube(N.fillet([[2.33, 0.3], [2.33, 1.0, 0.1], [2.15, 1.19, 0.1], [0.68, 1.19]]), white)
		var rect := Rect2(-2.5, 0.0, 5.0, 1.5)
		var pic := p.light_picture(rect, 0.03, 0.06, 0.17)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.metal.arrays())
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.glass.arrays())
		_neon = {"mesh": mesh, "metal": NS.material("metal", p.groups, pic, rect, pic.get_height() / 3), "glass": NS.material("glass", p.groups)}
	return ["neon", _neon["mesh"], _neon["metal"], _neon["glass"]]


# ---------------------------------------------------------------- what is solid

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5]


static func _hull(pts: Array) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO]


# A box turned about y, its middle at `mid`.
static func _turned(mid: Vector3, s: Vector3, b: Basis) -> Array:
	var pts := []
	for i in 8:
		pts.append(mid + b * (Vector3(-0.5 if i & 1 else 0.5, -0.5 if i & 2 else 0.5, -0.5 if i & 4 else 0.5) * s))
	return _hull(pts)


# The shelf high on a kitchen wall: over it a slope of 53 degrees, so nobody and nothing comes to rest up there, in the little train's way.
static func _shelf(w: float) -> Array:
	var y := Shapes.PLATE_RAIL
	var pts := []
	for x: float in [-w * 0.5, w * 0.5]:
		for p: Vector2 in [Vector2(0.0, -0.04), Vector2(0.28, -0.04), Vector2(0.28, 0.02), Vector2(0.0, 0.39)]:
			pts.append(Vector3(x, y + p.y, Shapes.HT + p.x))
	return _hull(pts)


# ...and its four rounded corners, which come with the train.
static func _shelf_corners(w: float, d: float) -> Array:
	var out := []
	var r: float = Rail.BEND - (Rail.SHELF - Rail.INSET)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector2(w * 0.5 - Rail.SHELF, d * 0.5 - Rail.SHELF)
			for i in 4:   # (wedges: the curve bends inward, one hull would bridge it)
				var pts := [Vector3(sx * c.x, -0.04, sz * c.y), Vector3(sx * c.x, 0.39, sz * c.y)]
				for a: float in [PI * 0.125 * i, PI * 0.125 * (i + 1)]:
					for y: float in [-0.04, 0.02]:
						pts.append(Vector3(sx * (c.x - r + cos(a) * r), y, sz * (c.y - r + sin(a) * r)))
				out.append(_hull(pts))
	return out


static func solids(kind: String, look: int, d: Vector3) -> Array:
	var ht: float = Shapes.HT
	match kind:
		"wd_wall": return [_box(-d.x * 0.5, d.x * 0.5, 0.0, d.y, -ht, ht)] + ([_shelf(d.x)] if look == 0 and d.y > Shapes.PLATE_RAIL + 0.9 else [])
		"wd_train": return _shelf_corners(d.x, d.z) if look == 1 else []
		"wd_opening":
			var o: Rect2 = Shapes.hole(d.x, d.y, Shapes.is_hatch(look))
			var out := [_box(-d.x * 0.5, o.position.x, 0.0, d.y, -ht, ht), _box(o.end.x, d.x * 0.5, 0.0, d.y, -ht, ht), _box(o.position.x, o.end.x, o.end.y, d.y, -ht, ht)]
			if look >= Shapes.WALK_IN:   # the cold store's door
				for e: Array in Shapes.cold_leaves(o, look == Shapes.WALK_IN_BACK):
					var at: Transform3D = e[0]
					out.append(_turned(at * Vector3(e[1] * (e[2] + e[3]) * 0.5, e[4] * 0.5, -0.06), Vector3(e[3] - e[2], e[4], 0.14), at.basis))
			elif Shapes.is_hatch(look):   # its slide, run up over it
				out.append(_box(-o.size.x * 0.5 - 0.03, o.size.x * 0.5 + 0.03, o.end.y + 0.02, o.end.y + 0.98, ht, ht + 0.08))
			if (look >= Shapes.WALK_IN or look % 4 == 0) and d.y > Shapes.PLATE_RAIL + 0.9:   # (the shelf goes on over a kitchen's doorway)
				out.append(_shelf(d.x))
			return out
		"wd_ceiling":
			var up: float = Shapes.ceiling_up(look)
			var out := [_box(-d.x * 0.5, d.x * 0.5, up, up + 0.22, -d.z * 0.5, d.z * 0.5)]
			if look == 1:
				var nx := maxi(roundi(d.x / 3.0), 1)
				var nz := maxi(roundi(d.z / 3.0), 1)
				for i in nx + 1:
					var x := -d.x * 0.5 + d.x * i / nx
					out.append(_box(x - 0.12, x + 0.12, 0.0, up, -d.z * 0.5, d.z * 0.5))
				for j in nz + 1:
					var z := -d.z * 0.5 + d.z * j / nz
					out.append(_box(-d.x * 0.5, d.x * 0.5, 0.02, up, z - 0.11, z + 0.11))
			elif look == 3:
				var m := maxi(roundi(d.z / 0.9), 1)
				for i in m:
					var z := -d.z * 0.5 + d.z * (i + 0.5) / m
					out.append(_box(-d.x * 0.5, d.x * 0.5, 0.0, up, z - 0.045, z + 0.045))
			return out
		"wd_rack":
			var out := []
			for y: float in Shapes.rack_tops(d.y):
				out.append(_box(-d.x * 0.5, d.x * 0.5, y - 0.04, y, -d.z * 0.5, d.z * 0.5))
			var bays := maxi(roundi(d.x / 1.5), 1)
			var r := 0.045 if look == 0 else 0.022
			for i in bays + 1:
				var x := -d.x * 0.5 + 0.045 + (d.x - 0.09) * i / bays
				for sg: float in [-1.0, 1.0]:
					out.append(_box(x - r, x + r, 0.0, d.y + 0.05, sg * (d.z * 0.5 - 0.045) - r, sg * (d.z * 0.5 - 0.045) + r))
			return out
		"wd_oven":
			var hx: float = d.x * 0.5
			var hz: float = d.z * 0.5
			var mx: float = Shapes.OVEN_IN.x * 0.5
			var my: float = Shapes.OVEN_IN.y
			var top: float = Shapes.OVEN_TOP
			var out := [_box(-hx, -mx, 0.0, my, -hz, hz), _box(mx, hx, 0.0, my, -hz, hz), _box(-hx, hx, my, top, -hz, hz), _box(-mx, mx, 0.0, 0.03, -hz + 0.1, hz - 0.1), _box(-0.15, 0.15, top, top + 0.28, -0.15, 0.15)]
			if look == 1:
				for sg: float in [-1.0, 1.0]:
					for y: float in [0.5, 1.0, 1.5]:
						out.append(_box(minf(sg * (mx - 0.25), sg * mx), maxf(sg * (mx - 0.25), sg * mx), y - 0.01, y + 0.1, -hz + 0.25, hz - 0.25))
			for sg: float in [-1.0, 1.0]:   # the doors, swung up
				var b := Basis(Vector3.RIGHT, deg_to_rad(-72.0 * sg))
				var c := Vector3(0, my + 0.13, sg * (hz + 0.06)) + b * Vector3(0, 0.31, 0)
				out.append(_turned(c, Vector3(mx * 2.0 + 0.06, 0.62, 0.1), b))
			return out
		"wd_range":
			var b: Vector3 = Shapes.RANGE_BODY
			var out := [_box(-b.x * 0.5 - 0.05, b.x * 0.5 + 0.05, 0.0, b.y, -b.z * 0.5 - 0.05, b.z * 0.5 + 0.05)]
			var h: Array = Shapes.HOOD
			for e: Array in [[0, 1], [1, 3], [3, 4], [4, 5], [5, 7]]:
				var pts := []
				for i: int in e:
					for sx: float in [-1.0, 1.0]:
						for sz: float in [-1.0, 1.0]:
							pts.append(Vector3(sx * h[i][0], h[i][2], sz * h[i][1]))
				out.append(_hull(pts))
			return out
		"wd_sign":
			return [[_box(-2.44, 2.44, 0.05, 1.3, 0.0, 0.13), _box(-0.6, 0.6, 1.3, 1.47, 0.0, 0.13)], [_box(-0.65, 0.65, 0.0, 1.9, 0.0, 0.06)], [_box(-0.7, 0.7, 0.0, 0.55, 0.0, 0.03)], [_box(-0.7, 0.7, 0.0, 0.55, 0.0, 0.03)]][look]
		"wd_stage":
			var h: float = Shapes.STAGE_H
			var pts := []
			for y: float in [0.0, h]:
				for i in 9:
					var x := -3.0 + 0.75 * i
					pts.append(Vector3(x, y, Shapes.stage_front(x)))
				pts.append(Vector3(-3.0, y, -1.7))
				pts.append(Vector3(3.0, y, -1.7))
			var out := [_hull(pts), _box(-3.0, 3.0, h, h + 3.08, -1.7, -1.52), _box(-3.0, 3.0, h + 2.84, h + 3.08, -1.36, -1.0)]
			for sg: float in [-1.0, 1.0]:
				out.append(_box(minf(sg * 2.3, sg * 2.98), maxf(sg * 2.3, sg * 2.98), h, h + 2.84, -1.36, -1.08))
			return out
	return []
