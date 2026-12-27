# The rooms and the furniture of the map Do Not Touch, a museum at closing time: walls for seven kinds of room, the doorways, staff
# hatches and vents in them, ceilings, a glass dome, columns, a dinosaur on its plinth, pedestals, glass cases, a queue rope, the
# ticket desk, labels, signs, a shop shelf. "building" kinds, structures you can't be. Shapes, what is solid and surfaces:
# museum_room.gd and museum_stair.gd (the rooms), museum_dino.gd, museum_things.gd (the rest).
#
# A wall is ONE side of a wall, 15 cm thick, front +z, as well_done_pieces.gd's: two back to back, 16 cm apart, are a wall between
# two rooms, each side its room's own. Origin: the bottom middle (a ceiling's and the dome's: the middle of its underside).
#
# Any size: what is in FITTED is made again at its true size when scaled, never stretched. An opening leaves 0.6 m of wall each side
# and takes the rest; a hatch and a vent keep their size, whatever the wall's: an angel crouches through a hatch, only a demon fits a vent.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const WD = preload("res://scripts/well_done_shaders.gd")
const Room = preload("res://scripts/museum_room.gd")
const Stair = preload("res://scripts/museum_stair.gd")
const Dino = preload("res://scripts/museum_dino.gd")
const Things = preload("res://scripts/museum_things.gd")
const Alarm = preload("res://scripts/museum_alarm.gd")
const Crates = preload("res://scripts/museum_crates.gd")

const KINDS := {
	"mu_wall": "Museum wall facing", "mu_opening": "Museum doorway", "mu_hatch": "Museum staff hatch (both teams, crouching)",
	"mu_vent": "Museum vent (demons only)", "mu_ceiling": "Museum ceiling", "mu_dome": "Museum dome (glass, with its ceiling)",
	"mu_column": "Museum column", "mu_dino": "Dinosaur skeleton on a plinth", "mu_pedestal": "Museum pedestal",
	"mu_case": "Glass case (open at the back)", "queue_rope": "Queue rope on posts", "mu_desk": "Ticket desk",
	"mu_label": "Museum label (for a wall or pedestal)", "mu_sign": "Museum sign", "mu_shelf": "Gift shop shelf",
	"mu_stair": "Museum stair (one flight, with its landing)", "mu_balcony": "Museum balcony floor", "mu_doors": "Museum front doors or loading door (shut)",
	"mu_bell": "Alarm bell (rings when a switch it is linked to is worked)", "mu_crates": "Shipping crates with a way through (both teams, crouching)",
}
const SIZES := {
	"mu_wall": Vector3(3.0, 3.0, 0.15), "mu_opening": Vector3(3.0, 3.0, 0.15), "mu_hatch": Vector3(3.0, 3.0, 0.15), "mu_vent": Vector3(1.5, 3.0, 0.15),
	"mu_ceiling": Vector3(3.0, 0.5, 3.0), "mu_dome": Room.DOME, "mu_column": Vector3(0.8, 4.0, 0.8), "mu_dino": Dino.SIZE,
	"mu_pedestal": Vector3(0.7, 1.0, 0.7), "mu_case": Vector3(1.8, 2.1, 0.9), "queue_rope": Vector3(2.0, 1.0, 0.36), "mu_desk": Things.DESK,
	"mu_label": Vector3(0.36, 0.24, 0.02), "mu_sign": Vector3(3.0, 1.0, 0.12), "mu_shelf": Vector3(2.0, 1.9, 0.5),
	"mu_stair": Stair.STAIR, "mu_balcony": Vector3(3.0, 0.3, 3.0), "mu_doors": Stair.DOORS,
	"mu_bell": Alarm.SIZE, "mu_crates": Crates.SIZE,
}
const FITTED := ["mu_wall", "mu_opening", "mu_hatch", "mu_vent", "mu_ceiling", "queue_rope", "mu_shelf", "mu_balcony"]   # (made again at their size)
const FLAT := ["mu_wall", "mu_opening", "mu_hatch", "mu_vent"]
const KEPT := 110                                                    # sizes other than 1 kept ready: more than any one map has (Do Not Touch: 87), for
                                                                     # map_cache.gd misses a new one that pushes an old one out

static var _cache := {}
static var _sized := []
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


class Fitted extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/museum_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func fits(kind: String) -> bool:
	return kind in FITTED


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	match kind:
		"mu_wall", "mu_opening", "mu_hatch", "mu_vent": return Room.ROOMS
		"mu_ceiling": return Room.CEILINGS
		"mu_column": return Room.COLUMNS
		"mu_stair": return Stair.STAIR_LOOKS
		"mu_doors": return Stair.DOOR_LOOKS
	return Things.LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	match kind:
		"mu_dino": return ["Museum", "Creatures"]
		"queue_rope": return ["Museum", "Party"]
		"mu_label", "mu_sign": return ["Museum", "Signs"]
		"mu_bell": return ["Museum", "Powerables"]
		"mu_pedestal", "mu_case", "mu_desk", "mu_shelf": return ["Museum", "Furniture"]
	return ["Museum", "Fences/pillars/walls"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	var out := []
	for p: GDScript in [Room, Dino, Things]:
		out.append_array(p.materials())
	return out


# A bucket's material by its name alone. "mr_...", "md_...", "mt_...": the shape files' own surfaces; the rest are the kits'.
static func material(b: String) -> Material:
	for p: GDScript in [Room, Dino, Things]:
		if p.owns(b):
			return p.material(b)
	return WD.material(b)


static func dress(mi: MeshInstance3D, b: String) -> void:
	for p: GDScript in [Room, Dino, Things]:
		if p.owns(b):
			mi.material_override = p.material(b)
			mi.set_meta("no_grime", true)
			p.dress(mi, b)
			return
	WD.dress(mi, b)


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
	if kind == "mu_bell":
		_works(root)
	return root


# The alarm bell's moving part and what rings it.
static func _works(root: Node3D) -> void:
	var arm := Node3D.new()
	arm.name = "Hammer"
	arm.position = Alarm.HINGE
	for e: Array in _made("mu_bell_hammer", 0, Vector3.ONE)[0]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		arm.add_child(mi)
	root.add_child(arm)
	var works := Node3D.new()
	works.set_script(Alarm)
	works.name = "Alarm"
	works.position = Alarm.GONG
	root.add_child(works)


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"mu_part"):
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
	real.set_meta(&"mu_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _made(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta(&"mu_part", true)
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		root.add_child(mi)
	for glass in [false, true]:   # (panes are a body of their own: solid to walk into and to shoot at, but the camera looks past them)
		var body: StaticBody3D = null
		for s: Array in c[1]:
			if (s.size() > 2 and s[2]) != glass:
				continue
			if body == null:
				body = StaticBody3D.new()
				body.name = "Glass" if glass else "Body"
				body.collision_layer = 1
				body.set_meta(&"mu_part", true)
				if glass:
					body.set_meta("see_through", true)
				root.add_child(body)
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.position = s[1]
			body.add_child(cs)


# The size a piece has at this scale. (A wall's thickness stays: its length and height are what is asked for.)
static func _dims(kind: String, at: Vector3) -> Vector3:
	var d: Vector3 = SIZES[kind] * at
	if kind in FLAT:
		return Vector3(maxf(d.x, 0.3), maxf(d.y, 0.6), 0.15)
	if kind == "queue_rope":
		return Vector3(maxf(d.x, 0.5), 1.0, 0.36)
	if kind == "mu_shelf":
		return Vector3(maxf(d.x, 0.6), maxf(d.y, 0.6), maxf(d.z, 0.3))
	return d


# [[bucket, mesh], ...], [[shape, where, is it glass], ...]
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
	var d := _dims(kind, at) if SIZES.has(kind) else Vector3.ONE
	var k := {}
	var solid := []
	match kind:
		"mu_wall", "mu_opening", "mu_hatch", "mu_vent":
			Room.wall(k, d.x, d.y, look, kind.trim_prefix("mu_"))
			solid = Room.wall_solids(d.x, d.y, look, kind.trim_prefix("mu_"))
		"mu_ceiling":
			Room.ceiling(k, d.x, d.z, look)
			solid = Room.ceiling_solids(d.x, d.z, look)
		"mu_dome":
			Room.dome(k)
			solid = Room.dome_solids()
		"mu_column":
			Room.column(k, look)
			solid = Room.column_solids(look)
		"mu_stair":
			Stair.stair(k, look)
			solid = Stair.stair_solids(look)
		"mu_balcony":
			Stair.balcony(k, d.x)
			solid = Stair.balcony_solids(d.x)
		"mu_doors":
			Stair.doors(k, look)
			solid = Stair.doors_solids(look)
		"mu_dino":
			Dino.build(k)
			solid = Dino.solids()
		"mu_bell":
			Alarm.build(k)
			solid = Alarm.solids()
		"mu_crates":
			Crates.build(k)
			solid = Crates.solids()
		"mu_bell_hammer":
			Alarm.hammer_parts(k)
		_:
			Things.build(k, kind, look, d)
			solid = Things.solids(kind, look, d)
	var out := []
	var names := k.keys()
	names.sort()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() > 0:
			out.append([b, mesh])
	_cache[key] = [out, solid]
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	var done: Array = _cache[key]
	_guard.unlock()
	return done


# ---------------------------------------------------------------- for the shape files' solids

static func box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, glass := false) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, glass]


static func hull(pts: Array, glass := false) -> Array:
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	return [c, Vector3.ZERO, glass]
