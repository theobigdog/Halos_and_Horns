# The rooms and the machines of the map Halo Works, the factory where halos are made: wall facings for seven kinds of room, with tall
# arched windows, doorways, hatches, and the openings a conveyor belt runs through; ceilings; a catwalk and its stair; the Great Press; a
# foundry pot, a polishing bench, a rail with halos on their way overhead, signs. "building" kinds, structures you can't be. Shapes, what is solid and
# surfaces: halo_works_room.gd, halo_works_walk.gd, halo_works_press.gd, halo_works_things.gd.
#
# A wall is ONE side of a wall, 15 cm thick, front +z, as museum_pieces.gd's: two back to back, 16 cm apart, are a wall between two
# rooms, each side its room's own. Origin: the bottom middle (a ceiling's: the middle of its underside; a catwalk's and the rail's: of their underside too).
#
# Any size: what is in FITTED is made again at its true size when scaled, never stretched. A doorway leaves 0.6 m of wall each side and
# takes the rest; hatches, vents and belt openings keep their size, whatever the wall's.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const WD = preload("res://scripts/well_done_shaders.gd")
const Room = preload("res://scripts/halo_works_room.gd")
const Walk = preload("res://scripts/halo_works_walk.gd")
const Press = preload("res://scripts/halo_works_press.gd")
const Things = preload("res://scripts/halo_works_things.gd")
const Mill = preload("res://scripts/horn_mill.gd")
const SHAPES := [Room, Walk, Press, Things, Mill]

const KINDS := {
	"hw_wall": "Factory wall facing", "hw_window": "Factory wall with arched windows", "hw_door": "Factory doorway",
	"hw_hatch": "Factory service hatch (both teams, crouching)", "hw_vent": "Factory vent (demons only)",
	"hw_belt": "Belt openings in a factory wall (both teams)", "hw_belt_low": "Small belt openings in a factory wall (demons only)",
	"hw_arcade": "Factory arcade (open arches over a rail)", "hw_ceiling": "Factory ceiling",
	"hw_catwalk": "Catwalk", "hw_stair": "Catwalk stair", "hw_press": "The Great Press (stamps when a switch it is linked to is worked)",
	"hw_pot": "Foundry pot", "hw_wheel": "Polishing bench", "hw_rail": "Overhead rail with halos", "hw_sign": "Factory sign",
	"hw_mill": "The Horn Mill (another pair of horns each time a switch it is linked to is worked)",
}
const FLAT := ["hw_wall", "hw_window", "hw_door", "hw_hatch", "hw_vent", "hw_belt", "hw_belt_low", "hw_arcade"]
const SIZES := {
	"hw_wall": Vector3(3.0, 3.0, 0.15), "hw_window": Vector3(3.0, 3.0, 0.15), "hw_door": Vector3(3.0, 3.0, 0.15), "hw_hatch": Vector3(3.0, 3.0, 0.15),
	"hw_vent": Vector3(3.0, 3.0, 0.15), "hw_belt": Vector3(6.0, 3.0, 0.15), "hw_belt_low": Vector3(6.0, 3.0, 0.15), "hw_arcade": Vector3(3.0, 3.0, 0.15),
	"hw_ceiling": Vector3(3.0, 0.5, 3.0), "hw_catwalk": Walk.DECK, "hw_stair": Walk.STAIR, "hw_press": Press.SIZE,
	"hw_pot": Things.POT, "hw_wheel": Things.WHEEL, "hw_rail": Things.RAIL, "hw_sign": Vector3(3.0, 1.0, 0.12),
	"hw_mill": Mill.SIZE,
}
const FITTED := FLAT + ["hw_ceiling", "hw_catwalk", "hw_rail"]   # (made again at their size)
const KEPT := 140                                                # sizes other than 1 kept ready: more than any one map has (Halo Works: 100), for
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
			load("res://scripts/halo_works_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func fits(kind: String) -> bool:
	return kind in FITTED


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	if kind in FLAT:
		return Room.ROOMS
	match kind:
		"hw_ceiling": return Room.CEILINGS
		"hw_catwalk": return Walk.DECKS
		"hw_stair": return Walk.STAIRS
	return Things.LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	match kind:
		"hw_sign": return ["Factory", "Signs"]
		"hw_press", "hw_mill": return ["Factory", "Powerables"]
		"hw_pot", "hw_wheel": return ["Factory", "Tools"]
		"hw_rail": return ["Factory", "Decorations"]
	return ["Factory", "Fences/pillars/walls"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	var out := []
	for p: GDScript in SHAPES:
		out.append_array(p.materials())
	return out


# A bucket's material by its name alone. "hr_...", "hk_...", "hp_...", "ht_...": the shape files' own surfaces; the rest are the kits'.
static func material(b: String) -> Material:
	for p: GDScript in SHAPES:
		if p.owns(b):
			return p.material(b)
	return WD.material(b)


static func dress(mi: MeshInstance3D, b: String) -> void:
	for p: GDScript in SHAPES:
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
	if kind == "hw_press":
		_works(root)
	elif kind == "hw_mill":
		_mill(root)
	return root


# The press's moving part (Press.ram, made about its own origin at Press.RAM_AT) and the script that moves it.
static func _works(root: Node3D) -> void:
	_moving(root, "Ram", "hw_press_ram", Press.RAM_AT)
	var works := Node3D.new()
	works.set_script(Press)
	works.name = "Works"
	works.position = Press.VOICE_AT
	root.add_child(works)


# The Horn Mill's: its turntable, its bell, the script, and that puts the first six pairs of horns on.
static func _mill(root: Node3D) -> void:
	_moving(root, "Table", "hw_mill_table", Vector3.ZERO)
	_moving(root, "Ram", "hw_mill_ram", Mill.BELL_AT)
	var works := Node3D.new()
	works.set_script(Mill)
	works.name = "Works"
	works.position = Mill.VOICE_AT
	root.add_child(works)
	works.reset()


static func _moving(root: Node3D, named: String, made: String, at: Vector3) -> void:
	var part := Node3D.new()
	part.name = named
	part.position = at
	for e: Array in _made(made, 0, Vector3.ONE)[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		part.add_child(mi)
	root.add_child(part)


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"hw_part"):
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
	real.set_meta(&"hw_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _made(kind, look, at)
	for e: Array in c[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta(&"hw_part", true)
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		root.add_child(mi)
	for glass in [false, true]:   # (panes are a body of their own: solid, but the camera looks past them)
		var body: StaticBody3D = null
		for s: Array in c[1]:
			if (s.size() > 2 and s[2]) != glass:
				continue
			if body == null:
				body = StaticBody3D.new()
				body.name = "Glass" if glass else "Body"
				body.collision_layer = 1
				body.set_meta(&"hw_part", true)
				if glass:
					body.set_meta("see_through", true)
				root.add_child(body)
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.position = s[1]
			body.add_child(cs)


# The size a piece has at this scale. (A wall's thickness stays, a catwalk's too: length, width and height are what is asked for.)
static func _dims(kind: String, at: Vector3) -> Vector3:
	var d: Vector3 = SIZES[kind] * at
	if kind in FLAT:
		return Vector3(maxf(d.x, 0.3), maxf(d.y, 0.6), 0.15)
	if kind == "hw_catwalk":
		return Vector3(maxf(d.x, 0.6), Walk.DECK.y, maxf(d.z, 0.6))
	if kind == "hw_rail":
		return Vector3(maxf(d.x, 2.0), Things.RAIL.y, Things.RAIL.z)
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
	if kind in FLAT:
		var what := kind.trim_prefix("hw_")
		Room.wall(k, d.x, d.y, look, what)
		solid = Room.wall_solids(d.x, d.y, look, what)
	else:
		match kind:
			"hw_ceiling":
				Room.ceiling(k, d.x, d.z, look)
				solid = Room.ceiling_solids(d.x, d.z, look)
			"hw_catwalk":
				Walk.deck(k, d.x, d.z, look)
				solid = Walk.deck_solids(d.x, d.z, look)
			"hw_stair":
				Walk.stair(k, look)
				solid = Walk.stair_solids(look)
			"hw_press":
				Press.build(k)
				solid = Press.solids()
			"hw_press_ram":
				Press.ram(k)
			"hw_mill":
				Mill.build(k)
				solid = Mill.solids()
			"hw_mill_table":
				Mill.table(k)
			"hw_mill_ram":
				Mill.ram(k)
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
