# The rooms and the furniture of the map Take a Number, hell's waiting room: walls for a waiting room, a back office and a tiled hall with the
# doorways, hatches, vents and windows in them, glass between rooms, hung ceilings with their lamps, floors, a steel stair and an upper floor;
# the long counter, the number board, the ticket machine, cubicle walls, desks, a file shelf up to the ceiling, pigeonholes, the door marked
# EXIT, a snack machine, Complaints, a plant in a tub, signs. "building" kinds, structures you can't be. Shapes and what is solid:
# office_room.gd and office_things.gd; the pen they are drawn with: office_pen.gd; large surfaces: office_shaders.gd.
#
# A wall is ONE side of a wall, 15 cm thick, front +z, as well_done_pieces.gd's: two back to back, 16 cm apart, are a wall between
# two rooms, each side its room's own. Origin: the bottom middle (a ceiling's: the middle of its underside, a sign's: its middle).
#
# Any size: what is in FITTED is made again at its true size when scaled, never stretched. A doorway leaves 0.3 m of wall each side and takes
# the rest; a hatch and a vent keep their size, whatever the wall's: an angel crouches through a hatch, only a demon fits a vent.
extends RefCounted

const Pen = preload("res://scripts/office_pen.gd")
const Room = preload("res://scripts/office_room.gd")
const Things = preload("res://scripts/office_things.gd")
const More = preload("res://scripts/office_more.gd")
const Shaders = preload("res://scripts/office_shaders.gd")

const KINDS := {
	"tn_wall": "Office wall facing", "tn_opening": "Office doorway", "tn_hatch": "Office staff hatch (both teams, crouching)", "tn_vent": "Office vent (demons only)",
	"tn_window": "Office windows with blinds", "tn_glass": "Office glass wall or railing", "tn_floor": "Office floor (carpet, vinyl)", "tn_ceiling": "Office ceiling with lamps",
	"tn_stair": "Office stair (3.2 m, with its landing)", "tn_deck": "Office upper floor", "tn_counter": "Office counter with its glass", "tn_board": "Number board with a clock",
	"tn_ticket": "Ticket machine", "tn_cubicle": "Cubicle wall", "tn_desk": "Office desk", "tn_shelf": "File shelf up to the ceiling", "tn_pigeon": "Pigeonholes for letters",
	"tn_exit": "Door frame that says EXIT", "tn_snack": "Snack machine (scenery)", "tn_complaints": "Complaints window (shut)", "tn_plant": "Office plant in a tub", "tn_sign": "Office sign or poster",
	"tn_duct": "Office air duct (demons only)", "tn_lift": "Elevator (shut)", "tn_speaker": "Office loudspeaker (says something when a switch it is linked to is worked)", "tn_small": "Office desk things",
}
const SIZES := {
	"tn_wall": Vector3(3.0, 3.0, 0.15), "tn_opening": Vector3(3.0, 3.0, 0.15), "tn_hatch": Vector3(3.0, 3.0, 0.15), "tn_vent": Vector3(3.0, 3.0, 0.15),
	"tn_window": Vector3(3.0, 3.0, 0.15), "tn_glass": Vector3(3.0, 3.0, 0.1), "tn_floor": Vector3(3.0, 0.02, 3.0), "tn_ceiling": Vector3(3.0, 0.2, 3.0),
	"tn_stair": Room.STAIR, "tn_deck": Vector3(3.0, Room.DECK, 3.0), "tn_counter": Things.COUNTER, "tn_board": Things.BOARD, "tn_ticket": Things.TICKET,
	"tn_cubicle": Things.CUBICLE, "tn_desk": Things.DESK, "tn_shelf": Things.SHELF, "tn_pigeon": Things.PIGEON, "tn_exit": Things.EXIT, "tn_snack": Things.SNACK,
	"tn_complaints": Things.COMPLAINTS, "tn_plant": Things.PLANT, "tn_sign": Things.SIGN,
	"tn_duct": More.DUCT, "tn_lift": More.LIFT, "tn_speaker": More.SPEAKER, "tn_small": More.SMALL,
}
const FITTED := ["tn_wall", "tn_opening", "tn_hatch", "tn_vent", "tn_window", "tn_glass", "tn_floor", "tn_ceiling", "tn_deck", "tn_counter", "tn_cubicle", "tn_shelf", "tn_duct"]
const FLAT := ["tn_wall", "tn_opening", "tn_hatch", "tn_vent", "tn_window"]
const WORKS := {"tn_board": ["res://scripts/office_numbers.gd", "board"], "tn_ticket": ["res://scripts/office_numbers.gd", "ticket"], "tn_speaker": ["res://scripts/office_speaker.gd", ""]}
const KEPT := 160                                                    # sizes other than 1 kept ready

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
			load("res://scripts/office_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func fits(kind: String) -> bool:
	return kind in FITTED


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	match kind:
		"tn_wall", "tn_opening", "tn_hatch", "tn_vent", "tn_window": return Room.WALLS
		"tn_glass": return Room.GLASSES
		"tn_floor": return Room.FLOORS
		"tn_ceiling": return Room.CEILINGS
		"tn_stair": return Room.STAIRS
		"tn_counter": return Things.COUNTERS
		"tn_cubicle": return Things.CUBICLES
		"tn_desk": return Things.DESKS
		"tn_sign": return Things.SIGNS
		"tn_snack": return Things.SNACKS
		"tn_duct": return More.DUCTS
		"tn_small": return More.SMALLS
	return []


static func cats(kind: String) -> Array:
	match kind:
		"tn_sign", "tn_board": return ["Office", "Signs"]
		"tn_plant": return ["Office", "Plants/landscaping"]
		"tn_counter", "tn_ticket", "tn_cubicle", "tn_desk", "tn_shelf", "tn_pigeon", "tn_snack", "tn_complaints", "tn_small": return ["Office", "Furniture"]
	return ["Office", "Fences/pillars/walls"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return Shaders.materials()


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
	if WORKS.has(kind):   # (what power_links.gd hands the count of its link)
		var w := Node3D.new()
		w.set_script(load(WORKS[kind][0]))
		w.name = "Counter"
		if WORKS[kind][1] != "":
			w.what = WORKS[kind][1]
		root.add_child(w)
	return root


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"tn_part"):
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
	real.set_meta(&"tn_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var c: Array = _made(kind, look, at)
	for i in 2:
		if c[0][i] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = ["Mesh", "Panes"][i]
		mi.mesh = c[0][i]
		mi.set_meta(&"tn_part", true)
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", true)   # (its own shaders wear it)
		if i == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	for i in 2:   # (panes are a body of their own: solid to walk into and to shoot at, but the camera looks past them)
		if c[1 + i].is_empty():
			continue
		var body := StaticBody3D.new()
		body.name = ["Body", "Glass"][i]
		body.collision_layer = 1
		body.set_meta(&"tn_part", true)
		if i == 1:
			body.set_meta("see_through", true)
		root.add_child(body)
		for s: Array in c[1 + i]:
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.transform = s[1]
			body.add_child(cs)


# The size a piece has at this scale. (A wall's thickness stays: its length and height are what is asked for.)
static func dims(kind: String, at: Vector3) -> Vector3:
	var d: Vector3 = SIZES[kind] * at
	if kind in FLAT:
		return Vector3(maxf(d.x, 0.2), maxf(d.y, 0.4), 0.15)
	match kind:
		"tn_glass", "tn_cubicle": return Vector3(maxf(d.x, 0.3), maxf(d.y, 0.4), 0.1)
		"tn_counter": return Vector3(maxf(d.x, 0.1), Things.COUNTER.y, Things.COUNTER.z)
		"tn_shelf": return Vector3(maxf(d.x, 0.5), maxf(d.y, 1.5), Things.SHELF.z)
		"tn_duct": return Vector3(maxf(d.x, 0.8), More.DUCT.y, More.DUCT.z)
	return d


# [[mesh, mesh of the panes], [[shape, place], ...], [the same of the panes]]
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
	var d := dims(kind, at)
	var k := Pen.new()
	match kind:
		"tn_wall", "tn_opening", "tn_hatch", "tn_vent", "tn_window":
			Room.wall(k, d.x, d.y, look, kind.trim_prefix("tn_"))
			Room.wall_solids(k, d.x, d.y, kind.trim_prefix("tn_"))
		"tn_glass": Room.glass(k, d.x, d.y, look)
		"tn_floor": Room.floor_of(k, d.x, d.z, look)
		"tn_ceiling":
			Room.ceiling(k, d.x, d.z, look)
			Room.ceiling_solids(k, d.x, d.z)
		"tn_deck": Room.deck(k, d.x, d.z)
		"tn_stair":
			Room.stair(k, look)
			Room.stair_solids(k, look)
		"tn_counter": Things.counter(k, d.x, look)
		"tn_board": Things.board(k)
		"tn_ticket": Things.ticket(k)
		"tn_cubicle": Things.cubicle(k, d.x, look)
		"tn_desk": Things.desk(k, look)
		"tn_shelf": Things.shelf(k, d.x, d.y)
		"tn_pigeon": Things.pigeon(k)
		"tn_exit": Things.exit(k)
		"tn_snack": Things.snack(k, look)
		"tn_complaints": Things.complaints(k)
		"tn_plant": Things.plant(k)
		"tn_sign": Things.placard(k, look)
		"tn_duct": More.duct(k, d.x, look)
		"tn_lift": More.lift(k)
		"tn_speaker": More.speaker(k)
		"tn_small": More.small(k, look)
	_cache[key] = [k.meshes(), k.shapes, k.panes]
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	var done: Array = _cache[key]
	_guard.unlock()
	return done
