# The funfair of the map No Refunds (Dec 26 2026): a striped tent and the canvas walls laced between its poles, food stalls and prize booths,
# a ticket kiosk, a bell and hammer game, the staff's wagon, a small stage, the gate. "building" kinds, structures you can't be. Drawn with
# funfair_pen.gd in funfair_canvas.gd and funfair_stands.gd, two draws a piece, each kind and look made once. Fronts: +z; origin: bottom middle.
# Two kinds of way through, told apart at a glance: white rope and arrows, 1.1 m wide and 1.3 high, for both teams (an angel crouches);
# black edges, 0.56 m wide, for demons only. No prize here is modeled: what stands on a shelf is a real prop, or it is paint.
# Heights to stand things on: Stands.COUNTER, SHELF (prize booths), BENCH (food stalls), Canvas.DECK (the stage).
extends RefCounted

const Pen = preload("res://scripts/funfair_pen.gd")
const Canvas = preload("res://scripts/funfair_canvas.gd")
const Stands = preload("res://scripts/funfair_stands.gd")
const Works = preload("res://scripts/funfair_striker.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")

const KINDS := {"nr_tent": "Fair tent (roof on poles, 9 m)", "nr_canvas": "Fair tent wall (any length)", "nr_stall": "Fair stall (food or prizes)", "nr_kiosk": "Fair ticket kiosk",
	"nr_striker": "Bell and hammer game (link it to a button)", "nr_wagon": "Fair staff wagon", "nr_stage": "Fair stage (crawl under it)", "nr_gate": "Fair gate (No Refunds)"}
const SIZES := {"nr_tent": Vector3(9.0, 7.6, 9.0), "nr_canvas": Vector3(3.0, 2.7, 0.44), "nr_stall": Vector3(4.0, 4.4, 3.4), "nr_kiosk": Vector3(3.0, 4.6, 3.1),
	"nr_striker": Vector3(1.5, 5.6, 1.9), "nr_wagon": Vector3(2.7, 3.8, 5.0), "nr_stage": Vector3(7.2, 5.1, 4.2), "nr_gate": Vector3(9.2, 6.6, 1.5)}
const KEPT := 60

static var _built := {}
static var _sized := []
static var _guard := Mutex.new()


# A canvas wall is made again at its own length and height, never stretched.
class Fitted extends Node3D:
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/funfair_pieces.gd").fit(self)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	match kind:
		"nr_tent", "nr_striker", "nr_stage": return Pen.SET_NAMES
		"nr_canvas":
			var out := []
			for f: String in Canvas.FORMS:
				for s: String in Pen.SET_NAMES:
					out.append("%s: %s" % [s, f])
			return out
		"nr_stall": return Stands.STALLS.map(func(t: Array) -> String: return t[0])
		"nr_kiosk": return Stands.KIOSKS
		"nr_wagon": return Stands.WAGONS
	return Stands.GATES


static func cats(kind: String) -> Array:
	match kind:
		"nr_canvas": return ["Party", "Fences/pillars/walls"]
		"nr_striker": return ["Party", "Powerables"]
		"nr_gate": return ["Party", "Fences/pillars/walls"]
	return ["Party", "Buildings"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [S.material(false), S.material(true)]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var root: Node3D
	if kind == "nr_canvas":
		var f := Fitted.new()
		f.kind = kind
		f.look = look
		root = f
	else:
		root = Node3D.new()
	root.name = kind.to_pascal_case()
	_fill(root, kind, look, Vector3.ONE)
	if kind == "nr_striker":
		var works := Works.new()
		works.name = "Works"
		works.position = Vector3(0, Stands.STRIKER_FOOT, -0.405)
		works.add_child(_mesh(_data("puck", 0, Vector3.ONE)[0], "Puck"))
		root.add_child(works)
	return root


static func fit(root: Fitted) -> void:
	var s := root.scale.abs()
	root.made_at = root.scale
	for c in root.get_children():
		if c.has_meta(&"nr_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	var real := Node3D.new()
	real.name = "Fit"
	real.set_meta(&"nr_part", true)
	real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
	_fill(real, root.kind, root.look, s)
	root.add_child(real)


static func _mesh(m: Mesh, called: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = m
	mi.set_meta(&"nr_part", true)
	mi.set_meta("no_grime", true)     # (weathered by its own shaders)
	mi.set_meta("no_collide", true)
	return mi


static func _fill(root: Node3D, kind: String, look: int, at: Vector3) -> void:
	var d := _data(kind, look, at)
	root.add_child(_mesh(d[0], "Mesh"))
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.set_meta(&"nr_part", true)
	root.add_child(body)
	for s: Array in d[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)


static func _data(kind: String, look: int, at: Vector3) -> Array:   # [mesh, solids]
	var unit := at.is_equal_approx(Vector3.ONE)
	var key := "%s:%d" % [kind, look] if unit else "%s:%d %.4f %.4f" % [kind, look, at.x, at.y]
	_guard.lock()
	if not _built.has(key):
		var k := Pen.new()
		match kind:
			"nr_tent": Canvas.tent(k, look)
			"nr_canvas": Canvas.wall(k, look, maxf(3.0 * at.x, 0.4), maxf(Canvas.TALL * at.y, 1.0))
			"nr_stage": Canvas.stage(k, look)
			"nr_stall": Stands.stall(k, look)
			"nr_kiosk": Stands.kiosk(k, look)
			"nr_striker": Stands.striker(k, look)
			"nr_wagon": Stands.wagon(k, look)
			"nr_gate": Stands.gate(k)
			"puck": Stands.puck(k)
		_built[key] = [k.mesh(), k.shapes]
		if not unit:
			_sized.append(key)
			if _sized.size() > KEPT:
				_built.erase(_sized.pop_front())
	var out: Array = _built[key]
	_guard.unlock()
	return out
