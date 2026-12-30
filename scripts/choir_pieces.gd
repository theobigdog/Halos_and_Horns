# The rooms and the furniture of the map Choir Practice, heaven's opera house on a ten-minute break: walls for eight kinds of room, their
# doorways, hatches and vents, ceilings, the painted dome, the balcony, stairs, the stage over its trap room, the pit, the fly bridge,
# seats, the curtain, painted scenery, signs. "building" kinds, structures you can't be. Shapes, what is solid and surfaces:
# choir_room.gd (the rooms), choir_stage.gd, choir_things.gd, choir_organ.gd (the Great Organ), choir_shaders.gd.
#
# A wall is ONE side of a wall, 15 cm thick, front +z, as museum_pieces.gd's: two back to back, 16 cm apart, are a wall between two
# rooms. Its hatches and vents are that map's to the last screw, so that everybody knows which is which.
# What is in FITTED is made again at its true size when scaled, never stretched.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const Museum = preload("res://scripts/museum_pieces.gd")
const Surfaces = preload("res://scripts/choir_shaders.gd")
const Room = preload("res://scripts/choir_room.gd")
const Stage = preload("res://scripts/choir_stage.gd")
const Things = preload("res://scripts/choir_things.gd")
const Organ = preload("res://scripts/choir_organ.gd")
const Colors = preload("res://scripts/choir_colors.gd")   # (a piece's "color")

const KINDS := {
	"choir_wall": "Opera house wall facing", "choir_opening": "Opera house doorway", "choir_hatch": "Opera house hatch (both teams, crouching)",
	"choir_vent": "Opera house vent (demons only)", "choir_ceiling": "Opera house ceiling", "choir_dome": "Opera house ceiling with its painted dome",
	"choir_column": "Opera house column (under a balcony)", "choir_balcony": "Opera house balcony (a horseshoe with boxes)",
	"choir_stair": "Opera house stair (one flight, with its landing)", "choir_loft": "Organ loft with its stair",
	"choir_stage": "Stage over its trap room", "choir_pit": "Orchestra pit's walls and rail", "choir_bridge": "Fly bridge over a stage",
	"choir_seats": "Row of folding theater seats (bolted down)", "choir_curtain": "Stage curtain (shuts and opens with a switch it is linked to)",
	"choir_scene": "Painted scenery", "choir_drape": "Side drape of a stage", "choir_runner": "Peacock carpet", "choir_sign": "Opera house sign or playbill",
	"choir_doors": "Opera house front doors (shut)",
	"choir_organ": "Great Organ (the arch of a stage)", "choir_keys": "Organ console (played with a switch it is linked to)",
}
const SIZES := {
	"choir_wall": Vector3(3.0, 3.0, 0.15), "choir_opening": Vector3(3.0, 3.0, 0.15), "choir_hatch": Vector3(3.0, 3.0, 0.15), "choir_vent": Vector3(1.5, 3.0, 0.15),
	"choir_ceiling": Vector3(3.0, 0.5, 3.0), "choir_dome": Room.DOME, "choir_column": Vector3(0.7, 4.0, 0.7), "choir_balcony": Room.BALCONY,
	"choir_stair": Room.STAIR, "choir_loft": Room.LOFT,
	"choir_stage": Stage.STAGE, "choir_pit": Stage.PIT, "choir_bridge": Stage.BRIDGE,
	"choir_seats": Vector3(3.0, 1.0, 0.45), "choir_curtain": Vector3(19.0, 6.9, 0.7), "choir_scene": Vector3(3.2, 2.0, 0.8), "choir_drape": Vector3(2.0, 6.0, 0.3),
	"choir_runner": Vector3(3.0, 0.02, 1.8), "choir_sign": Vector3(3.0, 1.0, 0.12), "choir_doors": Vector3(3.6, 3.4, 0.2),
	"choir_organ": Organ.SIZE, "choir_keys": Organ.KEYS,
}
const FITTED := ["choir_wall", "choir_opening", "choir_hatch", "choir_vent", "choir_ceiling", "choir_seats", "choir_drape", "choir_runner"]   # (made again at their size)
const FLAT := ["choir_wall", "choir_opening", "choir_hatch", "choir_vent"]
const KEPT := 150                                                    # sizes other than 1 kept ready
const PARTS := [Room, Stage, Things]

static var _cache := {}
static var _sized := []
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


class Fitted extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE
	@export var color := ""   # (choir_colors.gd; "": as it comes)

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/choir_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func fits(kind: String) -> bool:
	return kind in FITTED


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	for p: GDScript in PARTS:
		if p.LOOKS.has(kind):
			return p.LOOKS[kind]
	return []


static func cats(kind: String) -> Array:
	match kind:
		"choir_curtain", "choir_keys": return ["Opera house", "Powerables"]
		"choir_sign": return ["Opera house", "Signs"]
		"choir_seats", "choir_scene", "choir_drape", "choir_runner": return ["Opera house", "Furniture"]
	return ["Opera house", "Fences/pillars/walls"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return Surfaces.materials() + Museum.Room.materials() + Organ.materials()


# A bucket's material by its name alone. "ch_...": choir_shaders.gd's; the rest are the museum's and the kits'.
static func material(b: String) -> Material:
	return Surfaces.material(b) if Surfaces.owns(b) else (Organ.material(b) if Organ.owns(b) else Museum.material(b))


static func dress(mi: MeshInstance3D, b: String) -> void:
	if Surfaces.owns(b) or Organ.owns(b):
		mi.material_override = material(b)
		mi.set_meta("no_grime", true)
		(Surfaces if Surfaces.owns(b) else Organ).dress(mi, b)
	else:
		Museum.dress(mi, b)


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
	if kind in ["choir_curtain", "choir_keys"]:
		load("res://scripts/choir_works.gd").add(root, kind)   # (what a power link switches)
	return root


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"ch_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root.kind, root.look, Vector3.ONE)
	else:
		var real := Node3D.new()
		real.name = "Fit"
		real.set_meta(&"ch_part", true)
		real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
		_fill(real, root.kind, root.look, s)
		root.add_child(real)
	if root.color != "":
		Colors.paint(root, root.kind, root.look, Color(root.color))


# A piece just made, in another color. (One that is made again at its size stays so.)
static func paint(root: Node3D, kind: String, look: int, color: Color) -> void:
	if root is Fitted or (kind == "lf_sign" and "color" in root):   # (lost_pieces.gd's are made again too)
		root.color = color.to_html(false)
	Colors.paint(root, kind, look, color)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _made(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta(&"ch_part", true)
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		root.add_child(mi)
	for glass in [false, true]:   # (what one sees through is a body of its own: solid, but the camera looks past it)
		var body: StaticBody3D = null
		for s: Array in c[1]:
			if (s.size() > 2 and s[2]) != glass:
				continue
			if body == null:
				body = StaticBody3D.new()
				body.name = "Glass" if glass else "Body"
				body.collision_layer = 1
				body.set_meta(&"ch_part", true)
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
	return d


# [[bucket, mesh], ...], [[shape, where, is it see-through], ...]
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
		"choir_organ":
			Organ.organ(k)
			Organ.CS.both_sides(k)
			solid = Organ.organ_solids()
		"choir_keys":
			Organ.keys(k)
			Organ.CS.both_sides(k)
			solid = Organ.keys_solids()
		_:
			for p: GDScript in PARTS:
				if p.has(kind):
					p.build(k, kind, look, d)
					solid = p.solids(kind, look, d)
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
